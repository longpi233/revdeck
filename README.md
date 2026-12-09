# RevDeck

Android-first customizable OBD-II automotive dashboard (Android `com.revdeck.app`, `obd_dashboard` Dart package), built with Flutter, Material 3 visual primitives, a Fluent-inspired token layer, and a provider-based OBD/telemetry architecture.

The app supports configurable multi-page dashboards, OBD-II telemetry, local drive logs with interactive charts, offline fault-code diagnostics, and vehicle profiles. Physical adapter and vehicle acceptance is pending: see [Hardware acceptance matrix](docs/OBD_HARDWARE_ACCEPTANCE.md).

## Key features

- **Multi-transport OBD-II connectivity**: Bluetooth Classic SPP, Bluetooth LE (BLE GATT), Android USB Serial, Wi-Fi TCP, deterministic ELM327 Loopback, and a local driving Simulator.
- **Visual multi-page dashboard editor & fullscreen runtime**: Adaptive square-cell grid with drag/resize snapping, undo/redo, live semi-transparent property inspector, combination clusters, adaptive horizontal/vertical progress bars with ticks, Material 3 + Monet dynamic color and preset themes, double-back exit guard, and driving-mode lock.
- **Drive logging & interactive telemetry charts**: Drift schema v4 persistence with millisecond timestamps, custom per-signal selection via a categorized/searchable picker, smooth zoom/pan/inspect line charts, and redacted-by-default CSV/JSON export.
- **Offline SAE J2012 DTC diagnostics**: Modes `03`/`07`/`0A` fault-code reading and safety-gated Mode `04` clear backed by an immutable Drift audit trail.
- **Custom read-only vehicle profiles**: Declarative byte decoders and safe arithmetic formulas with atomic import and rollback.

## Connect and read data

| Connection | Setup |
|---|---|
| Bluetooth Classic SPP | Pair the adapter in Android settings, then refresh paired devices in Connections. |
| Bluetooth LE (BLE) | Power on the adapter, then scan and select it in Connections. The Android GATT driver accepts only the documented FFF0, FFE0, ISSC/Microchip, and Nordic UART profiles. |
| Android USB Serial | Use a USB host/OTG connection, refresh adapters, select the device and serial baud rate, then grant USB access. The driver recognizes supported FTDI, CP210x, CH340/CH341, PL2303, and CDC-ACM devices. |
| Wi-Fi TCP | Join the adapter’s Wi-Fi network and enter its host and port. |
| ELM327 Loopback | Run the full ELM command and decoder path with deterministic simulated responses. |
| Simulator | Generate local telemetry and use sample driving scenarios without opening an adapter. |

ELM connections offer **Auto**, **ELM327 Standard**, **ELM327 Clone-Safe**, **OBDGate/Vgate**, and **STN/OBDLink** profiles. Select **ATSP0** for automatic vehicle protocol search or **ATSP1–ATSP9** to select a specific protocol. The USB selector offers 38400, 115200, and 500000 baud. The adapter firmware determines which UART rate to use.

The app requires a valid Mode 01 capability bitmap before showing a vehicle connection as ready. It follows the advertised banks from `0100` through `01E0` and polls supported catalog and active-profile PIDs. `ATRV` reports adapter supply voltage. PID `0142` reports control-module voltage.

## Drive logs, diagnostics, and profiles

- **Drive logs.** Drift schema v4 preserves existing v1–v3 logs with millisecond sample timestamps. Interrupted sessions are recovered from committed samples, and summaries report duration, sample counts, and per-unit signal statistics. Select custom signals to record, inspect runs on interactive smooth zoom/pan line charts, and export CSV or JSON through Android’s document picker or clipboard. Redaction is on by default and strips raw responses and adapter names while keeping measurements and timestamps.
- **Diagnostics.** Modes `03`, `07`, and `0A` read stored, pending, and permanent codes. The offline SAE J2012 catalog covers selected generic codes and classifies unlisted codes. The Diagnostics page gates Mode `04` on both confirmations, a current ready connection, an unlocked driving mode, no active drive recording, and a fresh standard speed reading on hardware. It writes an append-only attempt before dispatch and records the outcome in Drift. CAN write/control, custom headers, and monitor commands are forbidden.
- **Vehicle profiles.** Import bounded read-only JSON with declarative byte decoders or safe arithmetic formulas. The app saves the original JSON and import audit atomically in Drift. The profile UI supports activation, rollback, original export, and deletion. Polling uses the active profile without reconnecting, respects the ECU bitmap, and keeps standard vehicle speed independent of profile formulas.

## Product direction

- **MVP platform:** Android phone/tablet, landscape dashboard first.
- **Vehicle link:** foreground Bluetooth Classic SPP, BLE GATT, Android USB Serial, and Wi-Fi TCP sessions.
- **UI:** Material 3 component/accessibility foundation with Fluent-like depth, acrylic surfaces, restrained motion, and high-contrast dashboard tokens.
- **Core:** connect, discover capabilities, display telemetry, record and export sessions, diagnose DTCs, and compose dashboards.
- **Navigation:** provider abstraction. Observe the official/validated AMap car-navigation integration when available; do not replace the external-app observation goal with embedded navigation in the MVP, and do not depend on undocumented broadcasts.
- **Advanced control:** CAN write/control is outside MVP and requires a separate safety/security review.

## Documentation

- [Project specification](docs/PROJECT_SPEC.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Transport and ELM design](docs/TRANSPORT_DESIGN.md)
- [Physical hardware acceptance](docs/OBD_HARDWARE_ACCEPTANCE.md)
- [Profile and dashboard schema](docs/PROFILE_SCHEMA.md)
- [Roadmap and release gates](docs/ROADMAP.md)
- [Migration status](docs/MIGRATION_STATUS.md)
- [Custom dashboard specification](docs/CUSTOM_DASHBOARD_SPEC.md)
- [Implementation audit and next steps (2026-09-05)](docs/AUDIT_2026-09-05.md)

## Localization

The localization baseline is now included in the repository:

- `l10n.yaml`
- `lib/l10n/app_en.arb`
- `lib/l10n/app_zh.arb` (base fallback)
- `lib/l10n/app_zh_Hans.arb`
- [Localization specification](docs/LOCALIZATION.md)

The app follows the system locale by default and offers in-app overrides for English and Simplified Chinese. User-visible labels use generated `AppLocalizations`. OBD protocol identifiers and raw diagnostic payloads remain verbatim.


- [Open-source dependency recommendations](docs/OPEN_SOURCE_STACK.md)
- [Build mirror configuration](docs/BUILD_MIRRORS.md)

## Local checks

Run `dart analyze` and `flutter test --no-pub` from the project root. Run `./gradlew testDebugUnitTest --no-daemon` from `android/`. Build the Debug APK with `flutter build apk --debug --no-pub --no-android-gradle-daemon`.

On Windows, keep the Pub cache and project on the same drive for Android unit tests. The Gradle test configuration runs the SharedPreferences dependency’s Robolectric tests at API 28 on Windows so DataStore uses atomic replacement.

## Safety disclaimer

RevDeck defaults to **read-only OBD-II telemetry and diagnostics**. Configure adapters, layouts, and vehicle profiles only while the vehicle is safely parked. Diagnostic trouble code clearing (Mode `04`) is restricted behind explicit user confirmations, a ready connection, unlocked driving mode, zero active recording, and a verified stationary vehicle speed; arbitrary CAN write/control commands are intentionally omitted. You are responsible for compliance with local road-safety laws and safe operation around vehicle electronics.

## License

Licensed under the MIT License — see [LICENSE](LICENSE).

