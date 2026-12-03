# Physical OBD adapter and vehicle acceptance

**Status: pending for every physical adapter and vehicle combination.** Flutter fixtures, native JVM tests, and a debug APK build verify software behavior. Record results on each physical configuration before claiming compatibility.

Run the vehicle matrix while safely parked with the parking brake applied and the vehicle supervised. The matrix uses read-only commands. Guarded Mode `04` is implemented and has separate acceptance criteria below. Arbitrary CAN writes, custom headers (`ATSH`), and monitor mode (`ATMA`) are forbidden.

## A. Record the configuration

Record the app build or commit, phone model, Android version/API, adapter model and firmware, transport, and vehicle model year/powertrain and detected vehicle protocol. For USB, include chip family, VID/PID, host/OTG and cabling, selected UART baud, and device USB speed or endpoint packet size where available. Omit VIN, Bluetooth MAC, and location from shared evidence.

For BLE, record the discovered service and characteristic UUIDs, negotiated MTU or 20-byte fallback, and whether writes used a GATT response.

ELM settings to exercise are **Auto**, **ELM327 Standard**, **ELM327 Clone-Safe**, **OBDGate/Vgate**, and **STN/OBDLink**. `ATSP0` enables automatic vehicle protocol search. For fixed selection use the vehicle-appropriate `ATSP1`–`ATSP9`. Select the adapter’s UART baud separately for USB (38400, 115200, or 500000).

## B. Transport acceptance matrix

| Scenario | Pass condition | Status |
|---|---|---|
| Bluetooth Classic SPP | Lists bonded devices. Permission denied, Bluetooth off, or no paired adapter yields a clear outcome. With access and a powered ECU, receives real PID samples. | Pending |
| BLE GATT documented profiles | Exercise FFF0, FFE0, ISSC/Microchip, and Nordic UART using an OBD adapter or serial fixture for each layout. Verify CCCD notifications, fragmented writes and replies, MTU fallback, and ELM handshake. Confirm an unrelated BLE device fails with `UNSUPPORTED_GATT_PROFILE`. [Profile UUIDs](TRANSPORT_DESIGN.md#bluetooth-le-gatt) | Pending |
| BLE permission, scan, and lifecycle | Exercise Android 11 location permission, Android 12+ Nearby Devices permission, pre-33 and 33+ GATT calls, scan cancel, Bluetooth off, connect timeout, adapter power loss, and engine teardown. Confirm a cancelled attempt cannot affect the next connection. | Pending |
| Android USB Serial with FTDI | Discovers chip, opens at the adapter’s baud, and exchanges complete ELM replies. For sufficiently large reads, capture full and short packets and verify the UART payload across 64-byte or 512-byte boundaries where supported. | Pending |
| Android USB Serial with CP210x | Discovers chip and exchanges ELM replies at the adapter’s supported baud. Include a composite/interface-indexed device if available. | Pending |
| Android USB Serial with CH340/CH341 | Confirm response stability at the available adapter rates. Use a serial fixture for 38400, 115200, and 500000 baud where a real adapter exposes only one rate. | Pending |
| Android USB Serial with PL2303 | Confirm that the tested revision responds at its UART rate, including 500000 baud when supported. Record the revision. | Pending |
| Android USB Serial with CDC-ACM | Confirms control/data interface selection, 8N1, and expected communication with DTR/RTS asserted. | Pending |
| USB permission, timeout, and unplug | Exercise grant, deny, retry, prompt timeout, unplug during permission/open/read, and engine teardown. Unplugging a different USB device leaves the active session running. Include API 31–32 and API 33+ coverage. | Pending |
| Wi-Fi TCP | Validates IPv4, IPv6 where supported, and port entry. Reaches the adapter on its Wi-Fi network, including an internet-free hotspot with cellular active. Invalid endpoints fail before opening. | Pending |
| SPP ↔ BLE ↔ USB ↔ Wi-Fi switching and 20 reconnects | Old session bytes, events, cancellation, and disconnects do not affect the next connection. Confirm cleanup of sockets, GATT clients, and receivers, with no reader-thread growth. | Pending |

Use **ELM327 Loopback** for software checks of framing, mode and capability handling, and diagnostics. Use **Simulator** for UI, telemetry, and recording checks without an adapter. Neither produces vehicle telemetry.

## C. Vehicle and foreground acceptance matrix

| Scenario | Pass condition |
|---|---|
| Adapter connected with ECU absent or ignition off | No ready state without a valid Mode 01 capability response. |
| Auto and fixed protocols | Confirm banner, handshake, and detected protocol against the reference adapter or scan tool. Cover both a legacy ISO/KWP/J1850 vehicle when available and an ISO 15765 CAN vehicle. |
| Mode 01 capability and polling | Confirm `0100` and each advertised bank through `01E0`. Compare enabled RPM, speed, temperature, and extended values against a reference. Verify unsupported readings remain unavailable and distinguish `ATRV` adapter supply from `0142` ECU voltage. |
| Vehicle profiles | Import and activate a profile with one supported and one unsupported PID. Verify live changes without a reconnect, standard speed, and bundled fallback after deleting the active profile. |
| Read-only DTCs while polling | Compare Mode 03 stored, Mode 07 pending, and Mode 0A permanent results against a reference scanner. Exercise no codes, unsupported modes, multi-ECU replies, and numbered CAN responses. Polling resumes after the scan. Capture mismatches without clearing codes. |
| Cancel during connect, ATZ, probe, or scan | Returns to disconnected and does not publish late samples or DTC results. |
| Drop transport or lose a prompt | Leaves ready, marks prior samples stale, and requires reconnect on lost framing. A prompt-terminated PID `NO DATA` leaves the connection available. |
| Rotate, switch language, and navigate between app tabs | No duplicate open or split recording. Status and selected device stay coherent. |
| Foreground recording, recovery, and export | Capture at least 30 minutes. Compare persisted counts and source/quality with summaries and CSV/JSON. Terminate a recording process and verify committed samples and empty-session recovery. Exercise storage failure and retry. Check SAF save, picker cancellation, provider I/O failures, UTF-8, large exports, and redaction of adapter names and raw responses. Record PID latency, availability, UI responsiveness, dropped samples, and power/temperature. |
| Screen off, background, process termination | Record observed behavior for this configuration. Continuous background capture is outside the current release scope. |

Keep anonymized command/response transcripts with timing and prompt boundaries when diagnosing failures. Include profile, selected/detected protocol, and USB details where relevant.

## D. Guarded clear acceptance — pending

Verify the two confirmations, driving lock, active recording, missing or moving standard speed, and connection changes with simulated or controlled bench fixtures. A permitted bench operation must produce an ECU `44` acknowledgment and a linked attempt and outcome in the local audit history. Compare the subsequent stored, pending, and permanent scan with the reference scanner. Track readiness and freeze-frame side effects separately. Physical Mode `04` acceptance remains pending.

Persistent background capture, external navigation integration, and CAN control remain outside this matrix.
