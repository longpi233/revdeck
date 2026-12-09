# HANDOFF.md — RevDeck (`obd_dashboard`) Session Handoff

Use this file to resume engineering work quickly in a fresh Orca worktree or developer shell.

## 1. Quick Verification Checklist

From the repository/worktree root:

```powershell
# Prepare fresh worktree (required because .dart_tool/, android/gradlew*, android/local.properties are gitignored)
flutter pub get
flutter gen-l10n
flutter build apk --config-only --no-pub

# Run full automated quality gates
dart analyze

$env:NO_PROXY = "127.0.0.1,localhost"
flutter test --no-pub

cd android
.\gradlew.bat testDebugUnitTest --no-daemon
```

> If Flutter engine artifacts download slowly in mainland China, temporarily set `$env:FLUTTER_STORAGE_BASE_URL = "https://storage.flutter-io.cn"` in the shell (see [docs/BUILD_MIRRORS.md](docs/BUILD_MIRRORS.md)). Do not modify global system environment variables.

## 2. Priority Backlog (Next Steps)

1. **P0 — Physical Android, Adapter & Vehicle Acceptance ([docs/OBD_HARDWARE_ACCEPTANCE.md](docs/OBD_HARDWARE_ACCEPTANCE.md))**
   - Execute the parked-vehicle acceptance matrix across target Android API levels (API 31–32 & 33+) and physical transports (SPP, BLE GATT profiles, USB FTDI/CP210x/CH340/PL2303/CDC-ACM, Wi-Fi TCP with cellular active).
   - Verify 30-minute foreground recording, crash/process-death recovery, SAF CSV/JSON export & redaction, and controlled bench acceptance of safety-gated Mode `04`.
   - Record device/adapter/protocol evidence in `docs/OBD_HARDWARE_ACCEPTANCE.md` (stripping VIN, MAC, and location).
2. **P1 — Navigation Provider Contract Evaluation**
   - Verify the official public AMap car-navigation integration contract on the target Android build/device before writing native bridge code.
   - Keep the navigation dashboard widget clearly degraded/unavailable until a validated public contract exists (never rely on undocumented broadcasts).
3. **P1 — Human Release Decisions (Do Not Automate Without Approval)**
   - **Package ID & Brand Identifiers:** Completed (`cda4883`) — Android `applicationId` and Kotlin namespace migrated to `com.revdeck.app` (`android/app/build.gradle.kts`, `android/app/src/*/kotlin/com/revdeck/app/`) with `revdeck/*` platform channels (Dart package name stays `obd_dashboard`).
   - **Release Signing:** Provision a production upload/release keystore and local `android/key.properties` outside Git, then wire release signing in `android/app/build.gradle.kts`.
   - **Brand Copy Alignment:** Completed — Android launcher label (`9727b2b`) and `lib/l10n/app_en.arb` / `app_zh*.arb` `appTitle` (`7a2ab02`) are aligned to `"RevDeck"` and merged into `master`.
4. **P2 — Deferred Post-MVP Roadmap ([docs/ROADMAP.md](docs/ROADMAP.md))**
   - Foreground service continuous background capture, ZIP archive export, Rust parser FFI spike (post-fixture parity), and OSM/MapLibre integration.

## 3. Operational Gotchas for Next Agent

- **Worktree Drive on Windows:** Keep worktrees on the same drive as `PUB_CACHE` (typically `C:`) when running Android Gradle unit tests.
- **Gitignored Gradle Wrapper:** `android/.gitignore` excludes `gradlew`, `gradlew.bat`, `gradle-wrapper.jar`, and `local.properties`. Always run `flutter build apk --config-only` before invoking `./gradlew` in a fresh checkout or CI runner.
- **Safety Boundaries:** Never connect to real adapters/vehicles without explicit human instruction, never weaken the ELM read-only allowlist or Mode `04` safety gates, and never `git push` without explicit approval.
- **Current Baseline & Decisions:** See [STATE.md](STATE.md) and [DECISIONS.md](DECISIONS.md).
