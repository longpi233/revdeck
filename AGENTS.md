# AGENTS.md — RevDeck (`obd_dashboard`) Multi-Agent Collaboration Guide

> Pointer-driven operating guide for human developers and Orca/AI agents working on **RevDeck** (`obd_dashboard`), an Android-first customizable OBD-II automotive dashboard built with Flutter + native Android Kotlin. Keep detailed specifications in `docs/` to avoid drift.

## 1. Project Identity & Layout

- **Brand / Package:** RevDeck / Dart package `obd_dashboard` / Android `applicationId` `com.revdeck.app` (do not change `applicationId` without explicit human release sign-off).
- **Primary Platform:** Android phone/tablet (landscape dashboard first).
- **Code Layout:**
  - `lib/app/` — App bootstrap, Material 3 + Fluent token theme, `go_router` shell, Riverpod graph.
  - `lib/domain/` — Pure Dart domain contracts (OBD/ELM, telemetry, dashboard, diagnostics, recording, navigation). **Must have zero `package:flutter` or `dart:ui` imports.**
  - `lib/data/` — Drift database (`lib/data/database/app_database.dart`), transports, simulator, profiles, export.
  - `lib/platform/` — Typed Android platform bridge contracts (`MethodChannel` / `EventChannel`).
  - `lib/features/` — `connections`, `dashboard`, `dashboard_editor`, `diagnostics`, `profiles`, `recordings`, `settings`.
  - `android/app/src/main/kotlin/com/revdeck/app/` — Native Kotlin Bluetooth Classic SPP, BLE GATT, USB Serial, and Android SAF document I/O.
  - `android/app/src/test/` — Native JVM / Robolectric unit tests.
  - `test/` — Flutter unit & widget test suite.

## 2. Authoritative Documentation Index

Always consult the authoritative spec before changing behavior:

| Topic | Source of Truth |
|---|---|
| Product overview & features | [README.md](README.md) |
| Current status & verified baseline | [STATE.md](STATE.md) |
| Architectural & engineering decisions | [DECISIONS.md](DECISIONS.md) |
| Next-step priorities & handoff | [HANDOFF.md](HANDOFF.md) |
| Product & domain specification | [docs/PROJECT_SPEC.md](docs/PROJECT_SPEC.md) |
| Layered architecture | [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) |
| Transport, ELM327 & diagnostics boundary | [docs/TRANSPORT_DESIGN.md](docs/TRANSPORT_DESIGN.md) |
| Physical hardware acceptance matrix | [docs/OBD_HARDWARE_ACCEPTANCE.md](docs/OBD_HARDWARE_ACCEPTANCE.md) |
| Custom dashboard runtime & editor spec | [docs/CUSTOM_DASHBOARD_SPEC.md](docs/CUSTOM_DASHBOARD_SPEC.md) |
| Vehicle profile & dashboard schema | [docs/PROFILE_SCHEMA.md](docs/PROFILE_SCHEMA.md) |
| Localization (`en`, `zh`, `zh_Hans`) | [docs/LOCALIZATION.md](docs/LOCALIZATION.md) |
| Roadmap & release gates | [docs/ROADMAP.md](docs/ROADMAP.md) |
| Dependency governance & stack | [docs/OPEN_SOURCE_STACK.md](docs/OPEN_SOURCE_STACK.md) |
| China build mirrors & overrides | [docs/BUILD_MIRRORS.md](docs/BUILD_MIRRORS.md) |

## 3. Common Build, Analysis & Test Commands

Run from repository root unless noted:

```powershell
# 1. Dependencies & localization codegen (required in fresh worktrees)
flutter pub get
flutter gen-l10n

# 2. Static analysis
dart analyze

# 3. Flutter unit & widget tests (bypass local HTTP proxy interference on Windows)
$env:NO_PROXY = "127.0.0.1,localhost"
flutter test --no-pub

# 4. Android JVM/Robolectric unit tests
# Fresh worktrees lack gitignored android/gradlew & android/local.properties; generate them first:
flutter build apk --config-only --no-pub
cd android
.\gradlew.bat testDebugUnitTest --no-daemon

# 5. Debug APK build (optional)
flutter build apk --debug --no-pub --no-android-gradle-daemon

# 6. Drift / Freezed / JSON codegen (only when modifying @DriftDatabase / @freezed / @JsonSerializable models)
dart run build_runner build --delete-conflicting-outputs
```

### Windows & Mirror Caveats

- **Local HTTP Proxy (`flutter_tester`):** Local proxy env vars can break `flutter_tester` loopback WebSockets on Windows. Temporarily set `NO_PROXY=127.0.0.1,localhost` in the test shell; do not permanently alter system environment variables.
- **Same-Drive `PUB_CACHE` for Android Tests:** On Windows, keep `PUB_CACHE` and the project/worktree on the same drive when running Gradle Android unit tests (e.g., both on `C:`), and note `android/build.gradle.kts` forces Robolectric API 28 for `:shared_preferences_android` on Windows.
- **Mirrors:** Gradle wrapper (`android/gradle/wrapper/gradle-wrapper.properties`) and Maven repositories (`android/settings.gradle.kts`, `android/build.gradle.kts`) default to China mirrors with official fallbacks. In fresh worktrees or mainland China networks, temporarily set `FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn` (or `https://storage.googleapis.com` to override). See [docs/BUILD_MIRRORS.md](docs/BUILD_MIRRORS.md).

## 4. Mandatory Safety & Security Red Lines

1. **No Unsupervised Hardware / Vehicle Operations:** Never connect to or operate a real vehicle or physical Bluetooth/USB/Wi-Fi OBD adapter from automated agent sessions without explicit human direction and physical safety supervision. Use `Simulator` or `ELM327 Loopback` for automated verification.
2. **Read-Only OBD Command Allowlist:** Preserve the strict ELM327/OBD-II read-only allowlist in the protocol engine. Arbitrary CAN write/control commands, custom headers (`ATSH`), monitor mode (`ATMA`), and protocol selectors outside `ATSP0`–`ATSP9` remain **strictly forbidden**.
3. **Mode `04` DTC Clear Gate & Audit Trail:** Mode `04` must remain blocked on generic engine paths and only dispatch through the dedicated Diagnostics gate enforcing dual user confirmation, ready connection generation, unlocked driving mode, zero active recording, fresh stationary standard PID `0D` speed (<= 1 km/h on hardware), and immutable Drift `audit_events` logging (`dtc_clear_attempt` before dispatch + linked `dtc_clear` outcome).
4. **No Secrets or Local State in Git:** Never commit keystores (`*.jks`, `*.keystore`), `android/key.properties`, `android/local.properties`, `.env*`, `.flutter`, `.flutter_tool_state`, or `.workbuddy/`. Never fabricate release signing configs or change `applicationId` without explicit human release approval.
5. **Privacy / Redaction:** Keep raw responses and adapter names redacted by default in exports; never log VIN, Bluetooth MAC, or raw tokens in shared artifacts.

## 5. Git Workflow & Multi-Worker Worktree Rules

- **Isolated Worktrees:** Parallel agents must work in isolated Git worktrees on dedicated feature/fix/chore branches—never edit `master` directly in parallel.
- **Atomic Conventional Commits:** Commit one self-contained logical change per commit using `<type>(<scope>): <description>` (keep implementation + matching tests + tightly coupled docs together). Inspect `git status --short` and `git diff --cached` before every commit.
- **No Unapproved Push or History Rewrite:** Never run `git push`, `git reset --hard`, `git rebase -i`, or force-push without explicit user authorization.
- **Native Git on Windows:** If MSYS2 `git` fails in a sandbox or emits POSIX `/e/...` worktree paths, use native Git for Windows (`C:\Program Files\Git\cmd\git.exe`).

## Minimal & Pragmatic Coding

- **Simplicity First:** Write the minimum code that solves demonstrated requirements. Three similar lines of code are better than a premature abstraction; do not create helpers, wrappers, or config knobs for one-time operations or hypothetical future needs.
- **Boundary-Only Defense:** Trust internal code, types, and framework guarantees. Validate and handle errors at system boundaries (external I/O, user/HTTP input, OS/FFI calls), not with speculative fallbacks or repeated null/exception checks inside trusted internals.
- **Surgical Changes:** Every changed line must trace directly to the task. Match the surrounding file's existing style; do not reformat, modernize, or refactor untouched code, and clean up only unused code introduced by your own edit.
- **Change Directly:** Avoid backwards-compatibility shims or feature flags when the code can simply be updated cleanly.
- **Diff Self-Check:** Before committing, review `git diff --stat`; if the diff grew disproportionately to the task, cut speculative branches and redundant wrappers rather than justifying them.
