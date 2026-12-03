# Foreground transport and diagnostic design

The software implements Bluetooth Classic SPP, BLE GATT, Android USB Serial, Wi-Fi TCP, ELM327 Loopback, and Simulator. Physical adapter and vehicle acceptance is pending. See the [hardware acceptance matrix](OBD_HARDWARE_ACCEPTANCE.md).

## Ownership and lifecycle

```text
ConnectionsPage → selected device + ELM settings
  ConnectionController → ObdTelemetrySource → Elm327ProtocolEngine
    TransportConnection (bytes / write / close)
      Bluetooth SPP, BLE GATT, and USB Serial → Android TransportPlugin
      Wi-Fi TCP → dart:io Socket / ConnectionTask
      ELM327 Loopback → SimulatorElmConnection
  Simulator → SimulatorTelemetrySource
```

- A connection attempt takes a snapshot of the selected adapter profile, vehicle protocol, and USB baud rate. Each attempt creates a fresh transport connection and ELM engine. Device selection holds configuration only.
- The lifecycle source publishes connecting, handshaking, ready, failed, and disconnected states. Generation checks prevent old probes or polls from publishing data after a stop or reconnect. Hardware stop can cancel an open or abort a handshake. Language changes retain the connection.
- The Flutter engine owns the Android plugin. SPP, BLE, and USB share one active native session. Session method calls and both EventChannels carry the session ID. SPP and USB open and write on a serial executor and read on a separate thread. BLE uses Android GATT callbacks and checks the active session before delivering bytes or completing an operation.
- The native and Dart Android open deadlines are 10 and 12 seconds. Native delivery is bounded to 32 queued chunks of up to 512 bytes. Dart buffers up to 16 KiB before its protocol consumer subscribes. Exceeding either bound closes the connection.

## Transport details

### Bluetooth Classic SPP

List bonded Android devices and use the SPP UUID `00001101-0000-1000-8000-00805F9B34FB`. Pairing happens in system settings. Android 12 and later require `BLUETOOTH_CONNECT`. The feature uses the bonded-device list and performs no Bluetooth scan.

### Bluetooth LE GATT

- The Android SDK scanner runs for four seconds, deduplicates by address, and returns up to 32 candidates. Advertisements with a known UART service are listed first. Bonded LE/dual-mode devices and connectable advertisements can appear without a profile hint. Scan cancellation and engine teardown stop the scanner. Android 12 and later require `BLUETOOTH_SCAN` and `BLUETOOTH_CONNECT`. Android 11 and earlier require foreground location access for scanning. [Android Bluetooth permissions](https://developer.android.com/develop/connectivity/bluetooth/bt-permissions)
- Connect verifies the service, both characteristic UUIDs, their properties, and the Client Characteristic Configuration Descriptor (CCCD). Devices without a usable allowlisted profile fail with `UNSUPPORTED_GATT_PROFILE`. UUIDs in four-digit form use the standard Bluetooth base UUID.

| Profile | Service | Notify | Write |
|---|---|---|---|
| FFF0 (ELM327, Vgate/OBDGate variants, OBDLink CX) | `fff0` | `fff1` | `fff2` |
| FFE0 (HM-10 / ELM327 variants) | `ffe0` | `ffe1` | `ffe1` |
| ISSC/Microchip (Vgate variants) | `e7810a71-73ae-499d-8c15-faa9aef0c3f2` | `bef8d6c9-9c21-4c9e-b632-bd58c1009f9f` | `bef8d6c9-9c21-4c9e-b632-bd58c1009f9f` |
| Nordic UART (NUS) | `6e400001-b5a3-f393-e0a9-e50e24dcca9e` | `6e400003-b5a3-f393-e0a9-e50e24dcca9e` | `6e400002-b5a3-f393-e0a9-e50e24dcca9e` |

Match by UUID because device names can cover multiple firmware variants. [OBDLink CX developer notes](https://support.obdlink.com/support/solutions/articles/43000746707-obdlink-cx-adapter-notes) · [Nordic UART documentation](https://nrfconnectdocs.nordicsemi.com/ncs/latest/nrf/libraries/bluetooth/services/nus.html)

- The client enables CCCD notifications, then requests MTU 247. The write size is negotiated MTU minus three bytes, capped at 512, with a 20-byte fallback if negotiation fails or times out. Each characteristic write waits for its Android completion callback before the next chunk. The app disconnects and closes the GATT client on failure, cancellation, disconnect, or engine teardown. [Android BluetoothGatt reference](https://developer.android.com/reference/android/bluetooth/BluetoothGatt)

### Android USB Serial

- USB host/OTG, bulk IN/OUT, and 8N1. Discovery recognizes supported FTDI, CP210x, CH340/CH341, and PL2303 VID/PID pairs and compatible CDC-ACM interfaces. A multi-UART vendor adapter opens the first serial interface. CDC uses a recognized control/data pair, including a CDC Union descriptor when available.
- The UI offers 38400, 115200, and 500000 baud. Select the UART rate specified by the adapter firmware. Chip setup programs FTDI divisors, a little-endian CP210x baud rate, CH340/CH341 prescaler and divisor, and PL2303 or CDC-ACM line coding with DTR and RTS.
- Every FTDI USB packet starts with two status bytes, including packets following the first boundary in a bulk read. The driver strips them using the endpoint packet size and publishes only UART bytes.
- A package-scoped, one-shot permission callback is mutable on API 31 and later so Android can attach the result. Dynamic receivers use `RECEIVER_NOT_EXPORTED` on API 33 and later. The app checks the requesting device, the grant flag, and the current USB permission. Timeout (15 seconds), detach, and engine teardown clean up outstanding permission requests. Unplug closes the matching active USB session.

### Wi-Fi TCP

Join the adapter Wi-Fi network in system settings and enter the host and port. The app accepts validated hostnames, IPv4, and IPv6 and ports 1–65535. The six-second deadline includes DNS and socket opening. Late sockets are destroyed after cancel or timeout. Android uses the system route, so the hardware matrix explicitly covers adapter access with cellular data enabled and a hotspot without internet access.

### ELM327 Loopback and Simulator

Loopback exercises the same command, framing, capability, PID, and DTC paths as hardware. Simulator emits samples directly and exposes optional development DTC fixtures. Both paths label their telemetry as simulated.

## ELM profiles, framing, and command boundary

- Profiles are **Auto**, **ELM327 Standard**, **ELM327 Clone-Safe**, **OBDGate/Vgate**, and **STN/OBDLink**. Auto uses recognized STN/OBDLink and OBDGate/Vgate banners to select a profile and defaults to Clone-Safe for generic ELM identities. The profiles use the same read-only ELM command family.
- Initialization uses `ATD`, `ATZ` (or `ATI` for identity when reset returns OK), `ATE0`, `ATL0`, `ATS0`, `ATH0`, `ATAT1`, `ATAL`, and the chosen `ATSP0`–`ATSP9`. The profile controls whether an explicit unsupported reply is accepted for `ATD` and `ATS0`. `ATAT1` and `ATAL` are optional. Space-separated hex remains valid. `ATDP` and `ATDPN` expose protocol details when available.
- Generic exchanges admit Mode 01 PID reads, `03`, `07`, `0A`, `ATRV`, and the listed ELM setup and identification commands. Both generic engine entry points reject Mode `04`. The allowlist also rejects `ATSH`, `ATMA`, protocol selectors outside `ATSP0`–`ATSP9`, arbitrary CAN writes, and line separators.
- Commands are serialized. The request queue is capped at 32 pending exchanges, including the active exchange. Replies terminate at `>` and are capped at 16 KiB before the prompt. Default deadlines cover write and reply together, with two seconds for normal OBD requests, three seconds for normal AT setup, and six seconds for reset. A missing prompt closes the session because a late response cannot be matched safely to a later command.
- Headerless responses accept plain hex lines and ELM-formatted numbered ISO-TP segments with or without a hexadecimal byte-count line. Sequence and announced length must match. DTC decoding also checks the service and code count or legacy pair length. ECU attribution is unavailable with headers off, and interleaved segments that cannot be assembled unambiguously fail validation.

## Telemetry, diagnostics, and recording

- AT setup leaves the connection handshaking until it receives a valid four-byte `0100` bitmap. The first vehicle probe allows up to 20 seconds. Each bank through `01E0` is queried only when the preceding bank advertises it. The probe combines valid bitmaps from multiple ECUs.
- Polling uses fast (250 ms), normal (1 s), and slow (5 s) intervals and skips ticks while busy. It polls only supported catalog and active-profile PIDs, sharing a response when signals request the same PID in a tick. A profile change discards pending output from the prior definition. The canonical speed signal uses the highest valid standard Mode 01 PID `0D` response. Other signals use the first decodable response. `ATRV` reports adapter supply voltage and PID `0142` reports control-module voltage.
- A scan waits for the current polling exchange and pauses polling while reading Modes `03`, `07`, and `0A`. Explicitly unsupported modes can be skipped. Drift saves completed reads in batches. An offline lookup annotates selected generic codes and classifies unlisted codes using the ISO/SAE, manufacturer, and reserved ranges. [ISO 15031-6:2015, tables 3–6](https://previewnorm.com/iso/ISO%2015031-6-2015%20PDF.pdf#page=18)
- Mode `04` has a dedicated Diagnostics dispatch path. It checks both confirmations, driving lock, drive recording state, and connection generation again at the wire queue. On hardware it requires a fresh standard PID `0D` result and blocks above 1 km/h. It waits for polling and any prior scan. Only a valid ECU `44` reply confirms the operation. Diagnostics re-reads codes after confirmation, and permanent codes remain ECU-managed.
- Drift commits a `dtc_clear_attempt` before dispatch and appends the linked `dtc_clear` outcome. An attempt without an outcome indicates an unconfirmed completion. SQLite guards reject update, delete, replacement, and upsert of existing audit rows on fresh and upgraded databases.
- Drive recordings write bounded batches to Drift. Interrupted logs recover from committed samples, including zero-sample logs. A failed final write retains the buffered rows for retry. Android uses the Storage Access Framework for UTF-8 JSON import and CSV/JSON export. Native I/O runs off the UI thread, with one request through picker and I/O completion. Redacted exports omit raw responses and adapter names. Continuous background capture and automatic reconnect remain future work.

References for the USB and ELM implementations are the [Android USB host guide](https://developer.android.com/develop/connectivity/usb/host), the [Linux FTDI driver](https://raw.githubusercontent.com/torvalds/linux/v6.12/drivers/usb/serial/ftdi_sio.c), the [Linux CH341 driver](https://raw.githubusercontent.com/torvalds/linux/master/drivers/usb/serial/ch341.c), the [Linux PL2303 driver](https://raw.githubusercontent.com/torvalds/linux/master/drivers/usb/serial/pl2303.c), and the [ELM327L data sheet](https://www.elmelectronics.com/wp-content/uploads/2017/04/ELM327L_DSB.pdf).
