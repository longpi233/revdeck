# STATE.md — RevDeck (`obd_dashboard`) Single Source of Truth

- **Last Verified:** 2026-12-10 (Android `applicationId` / namespace & `revdeck/*` platform channels migrated to RevDeck)
- **Baseline Commit (`master`):** `cda4883` (`refactor(android): migrate applicationId and package namespace to com.revdeck.app`, on top of `fca3b87`)
- **Current Phase:** **Wave 8 software loop complete** (milestone reached 2026-12-02) → **Phase 6 pending: physical Android/adapter/vehicle acceptance & human release sign-off**.

## 1. Implemented Software Scope

Detailed subsystem status is tracked in [docs/ROADMAP.md](docs/ROADMAP.md), [docs/TRANSPORT_DESIGN.md](docs/TRANSPORT_DESIGN.md), and [docs/MIGRATION_STATUS.md](docs/MIGRATION_STATUS.md).

- **Multi-transport OBD-II:** Bluetooth Classic SPP, Android BLE GATT (allowlisted `FFF0`, `FFE0`, ISSC/Microchip, Nordic UART), Android USB Serial (FTDI, CP210x, CH340/CH341, PL2303, CDC-ACM), Wi-Fi TCP, ELM327 Loopback, and Simulator.
- **Telemetry & Profiles:** Mode 01 capability bitmap discovery (`0100`–`01E0`), fast/normal/slow polling, bounded read-only JSON vehicle profiles with declarative decoders / safe arithmetic formulas, atomic Drift import, rollback, and bundled fallback.
- **Dashboard Runtime & Editor:** Adaptive square-cell multi-page fullscreen runtime, visual drag/resize editor with undo/redo, live inspector, composite gauge templates, Material 3 + Monet themes, driving-mode lock, double-back exit guard.
- **Drive Logging & Diagnostics:** Drift schema v4 with millisecond timestamps (`timestamp_ms`), interrupted-session recovery, interactive zoom/pan line charts, redacted-by-default SAF/clipboard CSV & JSON export, offline SAE J2012 DTC catalog (`03`/`07`/`0A`), and safety-gated Mode `04` clear with append-only SQLite audit triggers.
- **Localization:** `en`, `zh`, `zh_Hans` via `flutter gen-l10n` (`l10n.yaml`).

## 2. Verified Local Toolchain Baseline (2026-12-10)

Environment: Windows, Flutter `3.35.3` (stable), Dart `3.9.2`, JDK `21.0.8`, Gradle `8.12`, AGP `8.9.1`, Kotlin `2.1.0`.

| Check | Command | Exit | Result | Elapsed |
|---|---|---|---|---|
| Static analysis | `dart analyze` (after `flutter pub get` & `flutter gen-l10n`) | `0` | **0 issues** | `6.79s` |
| Flutter tests | `NO_PROXY=127.0.0.1,localhost` + `flutter test --no-pub` | `0` | **371 passed / 0 failed / 0 skipped** | `58.95s` |
| Android JVM/Robolectric tests | `flutter build apk --config-only --no-pub` + `cd android && .\gradlew.bat testDebugUnitTest --no-daemon` | `0` | **`:app` 34 passed (6 suites) / 0 failed / 0 skipped**; **73 passed total** incl. `:path_provider_android` (1) & `:shared_preferences_android` (38) | `87.48s` |

## 3. Known Open & Pending Items

1. **Physical Hardware & Vehicle Acceptance — Pending**
   - Every physical phone / adapter / vehicle matrix entry (SPP, BLE GATT profiles, USB FTDI/CP210x/CH340/PL2303/CDC-ACM, Wi-Fi TCP with cellular active, 30-min foreground recording/recovery/SAF export, and controlled bench acceptance of guarded Mode `04`) is **Pending**. See [docs/OBD_HARDWARE_ACCEPTANCE.md](docs/OBD_HARDWARE_ACCEPTANCE.md).
2. **External Navigation Integration — Placeholder / Contract Pending**
   - The navigation dashboard widget and provider abstraction exist, but AMap car-navigation integration requires verifying an official public SDK/Intent contract on target hardware before implementation. Undocumented broadcasts remain forbidden.
3. **Human Release Decisions — Deferred to Maintainer**
   - **Android `applicationId` & Brand Identifiers:** Completed — `applicationId` and Kotlin namespace migrated to `com.revdeck.app` (`android/app/build.gradle.kts`, `android/app/src/*/kotlin/com/revdeck/app/`), platform channels unified under `revdeck/*`, and bundled demo profile publisher aligned to `RevDeck` (Dart package name intentionally retained as `obd_dashboard`).
   - **Release Signing:** `release` build type currently falls back to `debug` signing keys; release keystore creation and `android/key.properties` remain human-managed outside Git.
   - **In-App Localized Title (`appTitle`):** Completed (`7a2ab02`) — `lib/l10n/app_en.arb`, `app_zh.arb`, and `app_zh_Hans.arb` (plus generated localizations) are aligned to `"RevDeck"`, matching the Android launcher label.
4. **Deferred Post-MVP Scope**
   - Continuous background foreground-service capture, ZIP archive export, Rust parser FFI migration, OSM/MapLibre maps, and CAN write/control (forbidden without separate safety review).
