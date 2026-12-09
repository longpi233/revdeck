# DECISIONS.md — Key Architectural & Engineering Decisions

Concise record of durable technical decisions in RevDeck (`obd_dashboard`). Each entry points to the code and deeper design documentation.

## ADR-001: Pin `drift_flutter: 0.2.5` Exactly on Dart 3.9.2 / Drift 2.28.0

- **Decision:** Keep `drift_flutter: 0.2.5` pinned exactly alongside `drift: 2.28.0` and `drift_dev: 2.28.0` in [pubspec.yaml](pubspec.yaml).
- **Rationale:** On the validated Flutter 3.35.3 / Dart 3.9.2 toolchain, `drift_flutter 0.2.7+` invokes native APIs not present in Drift `2.28.0`.
- **Consequence:** Any future Drift upgrade must upgrade and verify `drift`, `drift_flutter`, and `drift_dev` together alongside `build_runner` and migration tests. See [docs/MIGRATION_STATUS.md](docs/MIGRATION_STATUS.md) and [docs/OPEN_SOURCE_STACK.md](docs/OPEN_SOURCE_STACK.md).

## ADR-002: Drift Schema v4 + Append-Only SQLite Triggers on `audit_events`

- **Decision:** Persist drive sessions, telemetry samples (with `timestamp_ms` millisecond precision added in v4), DTC reads, vehicle profiles, versioned `dashboard_libraries` atomic envelopes, and `audit_events` in Drift (`schemaVersion = 4` in [lib/data/database/app_database.dart](lib/data/database/app_database.dart)). Enforce append-only semantics on `audit_events` using SQLite `BEFORE UPDATE`, `BEFORE DELETE`, and `BEFORE INSERT` (anti-`REPLACE`/upsert) triggers installed on `onCreate`, `onUpgrade`, and `beforeOpen`.
- **Rationale:** Safety-sensitive operations (such as guarded Mode `04` DTC clear attempts/outcomes and vehicle profile imports) require tamper-resistant local audit trails, while interrupted drive recordings require transactional sample batching and lossless v1–v4 migration.
- **Consequence:** Corrupt persisted state must fail-stop rather than silently overwrite user data; audit rows can only be appended.

## ADR-003: Native Android Kotlin Hardware I/O + Flutter `CustomPainter` UI (No Third-Party BLE/USB/Chart/Builder Packages)

- **Decision:** Implement Bluetooth Classic SPP, BLE GATT, Android USB Serial (FTDI/CP210x/CH340/PL2303/CDC-ACM), and SAF UTF-8 document I/O directly in native Android Kotlin (`android/app/src/main/kotlin/com/obddashboard/obd_dashboard/`), and render dashboard gauges, bars, and interactive recording line charts with Flutter `CustomPainter` + semantic widgets rather than adopting third-party Flutter Bluetooth, USB, chart, or dashboard-builder plugins.
- **Rationale:**
  - Avoids unverified or commercially encumbered Flutter hardware plugins and preserves exact ownership over session generation, bounded queues, MTU/chunk framing, USB permission lifecycles, and FTDI status-byte stripping.
  - Preserves deterministic driving-screen frame rates, adaptive square-cell grid geometry (`cellWidth == cellHeight`), composite slot customization, and declarative-only widget extensibility without dynamic code loading.
- **Reference:** [docs/TRANSPORT_DESIGN.md](docs/TRANSPORT_DESIGN.md), [docs/OPEN_SOURCE_STACK.md](docs/OPEN_SOURCE_STACK.md), [docs/CUSTOM_DASHBOARD_SPEC.md](docs/CUSTOM_DASHBOARD_SPEC.md).

## ADR-004: Strict Read-Only OBD Allowlist & Safety-Gated Mode `04` Dispatch

- **Decision:** Restrict generic ELM327/OBD-II command dispatch to read-only Mode 01 PIDs, Modes `03`/`07`/`0A`, `ATRV`, and approved AT setup/ID commands (`ATSP0`–`ATSP9`). Explicitly forbid `ATSH`, `ATMA`, arbitrary CAN writes, and Mode `04` on generic paths. Route Mode `04` exclusively through the Diagnostics gate requiring dual confirmations, ready connection generation, unlocked driving mode, zero active recording, fresh standard PID `0D` stationary speed (<= 1 km/h on hardware), pre-dispatch `dtc_clear_attempt` commit, ECU `44` acknowledgment verification, and linked `dtc_clear` audit logging.
- **Rationale:** Protects vehicle safety and prevents profiles, widgets, or malformed payloads from issuing bus-mutating commands.
- **Reference:** [docs/TRANSPORT_DESIGN.md](docs/TRANSPORT_DESIGN.md), [docs/OBD_HARDWARE_ACCEPTANCE.md](docs/OBD_HARDWARE_ACCEPTANCE.md).

## ADR-005: Pure Dart Domain Layer & Decoupled Dashboard Controllers

- **Decision:** Keep `lib/domain/` completely free of `package:flutter` and `dart:ui` imports. Separate `DashboardLibraryController` (project list + FIFO Drift persistence) from `DashboardEditorController` (single-session draft driven by pure `DashboardEditorReducer` + undo/redo history), with scoped per-signal telemetry rendering.
- **Rationale:** Keeps protocol/domain logic unit-testable, eliminates whole-page repaints on single-PID updates, and prevents edit-during-save snapshot races.
- **Reference:** [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), [docs/AUDIT_2026-09-05.md](docs/AUDIT_2026-09-05.md).

## ADR-006: Windows Robolectric API 28 Override & Mirror-First Gradle Configuration

- **Decision:**
  - On Windows JVMs, prepend `android/test-config/robolectric-windows` (`sdk=28`) to `:shared_preferences_android` test classpaths in [android/build.gradle.kts](android/build.gradle.kts) so DataStore uses atomic file replacement instead of API 24 `File.renameTo`.
  - Configure China mirrors (Tencent Gradle Wrapper, Alibaba Cloud Maven, `storage.flutter-io.cn`) with official Google/Maven Central/Gradle Plugin Portal fallbacks so local builds remain fast while CI can run cleanly without private credentials.
- **Reference:** [docs/BUILD_MIRRORS.md](docs/BUILD_MIRRORS.md), [README.md](README.md).
