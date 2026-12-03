# Roadmap, milestones, and release gates

## Current status — Wave 8, 2026-12-02

| Area | Implemented |
| --- | --- |
| Foreground transports | Bluetooth Classic SPP, Android BLE GATT for documented profiles, Android USB Serial, Wi-Fi TCP, ELM327 Loopback, and Simulator. ELM adapter profiles and vehicle protocol selection share the same transport boundary. |
| Telemetry | Capability discovery follows advertised Mode 01 banks through `01E0`. Polling uses supported catalog and active-profile PIDs. |
| Drive logs | Drift v1/v2 → v3 migration, bounded sample persistence, interrupted-session recovery, summaries, deletion, and redacted CSV/JSON through Android SAF or clipboard. |
| Diagnostics | Stored, pending, and permanent reads, an offline SAE J2012 catalog, safety-guarded Mode `04`, and an append-only local audit with pre-dispatch attempts and linked outcomes. |
| Vehicle profiles | Bounded JSON validation, a safe arithmetic evaluator, atomic Drift import and audit, and UI for activation, rollback, export, and deletion with bundled fallback. |

Physical Android, adapter, and vehicle acceptance remains pending. This includes controlled bench acceptance of guarded clearing. CAN write/control is forbidden. Continuous background capture, external navigation integration, and ZIP export remain future work. [Hardware acceptance matrix](OBD_HARDWARE_ACCEPTANCE.md)

## 1. Delivery strategy

Use vertical slices. Every milestone leaves the app runnable with `SimulatorTransport`; hardware work cannot be the only validation path. Estimates assume one Flutter/Android developer with occasional hardware testing.

## 2. Phases

### Phase 0 — Feasibility and hardware matrix（1 week）

- Choose representative Bluetooth SPP, Wi-Fi TCP and USB serial adapters;
- capture sanitized transcripts for connect, common PID, timeout, DTC;
- verify target phones' USB host and Bluetooth permissions;
- verify the exact target 高德/车机 integration path and what is public/documented;
- create decision log and sample profile.

**Exit gate:** simulator can reproduce the happy path and at least three failure paths.

### Phase 1 — App shell and transport（2–3 weeks）

- Flutter shell, Material 3 + Fluent tokens;
- dashboard/connections/diagnostics/recordings/settings routes;
- Kotlin transport bridge;
- Bluetooth SPP, Android USB Serial, Wi-Fi TCP, ELM327 Loopback, and Simulator;
- connection state machine and diagnostics page.

**Exit gate:** simulator and one real adapter connect without blocking UI.

### Phase 2 — OBD telemetry vertical slice（3–4 weeks）

- ELM initialization and response normalization;
- capability probe;
- Mode 01 common decoders;
- fast/normal/slow scheduler;
- quality states;
- speed/RPM/coolant/load/voltage widgets;
- transcript and decoder golden tests.

**Exit gate:** 20–30 minutes of simulated and real sampling with bounded queues, no unhandled parser errors, and visible stale/unsupported states.

### Phase 3 — Recording and diagnostics（2–3 weeks）

- SQLite/Drift migrations;
- session start/stop/recovery;
- batch writer;
- redacted CSV/JSON export through Android SAF and clipboard;
- DTC read/clear with confirmation and audit;
- retention and deletion settings.

**Exit gate:** kill/reopen preserves committed samples; DTC clear cannot be triggered by widget/profile.

### Phase 4 — Custom dashboard runtime and editor（5–7 weeks）

#### Phase 4A — Dashboard Deck and schema v2（1 week）

- `DashboardPreset` / `DashboardDeck` / `DashboardPage` model;
- v1 single-layout → v2 multi-page migration;
- adaptive square-cell grid with short-axis target density around `80`; runtime `columns` / `rows` are derived per viewport;
- validator, unknown-widget placeholder and compatibility report;
- preset/page repository and draft recovery contract.

#### Phase 4B — Full-screen runtime（1 week）

- immersive/edge-to-edge `DashboardRuntimeScreen`;
- current-page and adjacent-page lazy construction;
- horizontal swipe between pages;
- tap HUD and long-press runtime menu;
- page switching without stopping telemetry, recording or navigation;
- system back and safe exit behavior.

#### Phase 4C — Built-in widget registry（1–2 weeks）

- numeric value;
- circular arc gauge and semi gauge;
- horizontal and vertical bars;
- sparkline/status/text/navigation/trip/DTC summaries;
- container and composite gauge;
- binding slots, min/max, precision, units, thresholds, colors and quality states;
- `CustomPainter` geometry with Flutter semantic layers.

#### Phase 4D — Visual editor（2 weeks）

- scalable/pannable grid canvas and snap-to-grid;
- add/move/resize/copy/delete/group/layer/lock/hide;
- binding picker and property bottom/side sheet;
- normal/warning/critical/stale/no-data preview;
- command reducer with undo/redo;
- page and preset management.

#### Phase 4E — Import/export and declarative extensions（1 week）

- layout/preset JSON import/export;
- migration report and rollback;
- declared third-party widget manifests and primitive allowlist;
- localization, resource validation and performance test fixtures.

**Exit gate:** user can create at least three swipeable full-screen pages without source edits; each page can contain numeric, gauge, horizontal/vertical bar and composite widgets; the preset survives restart; migration, validator, golden and gesture tests pass.

详细要求见 `CUSTOM_DASHBOARD_SPEC.md`。
### Phase 5 — Navigation provider（2–4 weeks）

- provider contract and simulator;
- preferred official Android embedded navigation path, if licensed/viable;
- navigation summary widget;
- external-app experiment only if a stable public contract is verified;
- permission/error/degraded states.

**Exit gate:** navigation data is never fabricated; provider failure is visible; vehicle telemetry works without navigation.

### Phase 6 — Hardware acceptance and release candidate（3–4 weeks）

- physical USB serial, hotplug, and permission verification;
- BLE only for documented adapter profiles;
- reconnection/network transition tests;
- battery/thermal profiling;
- accessibility, localization, privacy and license review;
- release checklist and crash/ANR monitoring.

**Exit gate:** hardware matrix and release gates are complete.

### Phase 7 — Rust core migration（可选，2–4 weeks）

- pure Rust protocol/decoder crate;
- versioned FFI boundary;
- Dart/Rust fixture parity;
- benchmark and failure containment;
- fallback for unsupported architectures.

**Exit gate:** Rust improves determinism/performance without changing observable domain results.

### Phase 8 — OSM map（独立项目）

Possible scope: MapLibre/OSM provider, offline region packages, route/turn geometry, track overlays, replay, attribution and tile/routing service agreements. This must not block core dashboard release.

### Phase 9 — CAN write/control（独立安全评估）

CAN write/control remains forbidden in this project scope. Any future proposal requires a separate written safety review and release gate.

## 3. Suggested issue labels

- `area:transport`, `area:protocol`, `area:telemetry`, `area:profile`
- `area:dashboard`, `area:navigation`, `area:diagnostics`, `area:recording`
- `area:android`, `area:rust`
- `risk:safety`, `risk:privacy`
- `type:contract`, `type:fixture`, `type:hardware`

## 4. First backlog

1. Add Flutter project shell and CI test command.
2. Define Dart domain contracts from `PROJECT_SPEC.md`.
3. Add simulator transcript format and fixtures.
4. Implement fake dashboard with generated telemetry.
5. Add Kotlin `DeviceDiscoveryApi` and `TransportConnectionApi`.
6. Implement Bluetooth SPP connect/read/write/close.
7. Implement ELM initialization transcript.
8. Implement Mode 01 RPM/speed/coolant/load decoders.
9. Add scheduler metrics and quality state.
10. Add first Drift migration and session writer.
11. Add profile JSON Schema and importer.
12. Add DTC read-only flow, then guarded clear.
13. Add Dashboard Deck v2 schema, migration and validator.
14. Add full-screen runtime, swipeable pages and built-in widget registry.
15. Add scalable editor, command reducer, preset persistence and declarative extension manifest.
16. Evaluate navigation provider on the exact target device/app build.

## 5. Release checklist

### Product

- [ ] MVP acceptance criteria complete
- [ ] supported adapters and vehicles documented
- [ ] unsupported capabilities visible
- [ ] default dashboard safe for glanceable use
- [ ] runtime dashboard is full-screen by default;
- [ ] at least three pages switch by horizontal swipe;
- [ ] custom preset and page edits survive restart;
- [ ] component states cover normal/warning/stale/unsupported/no-data;

### Android/platform

- [ ] permissions tested on supported API levels
- [ ] USB host and Bluetooth behavior verified on target phones
- [ ] foreground collection notification and stop path verified
- [ ] rotation/process death/reconnect tested

### Data/safety

- [x] profile import validates bounded data and commits with its audit atomically
- [x] exports redact raw responses and adapter names by default
- [x] DTC clear uses safety confirmations and an append-only audit
- [x] generic bus write/control commands are excluded
- [ ] guarded clear and export complete bench and physical acceptance

### Navigation

- [ ] SDK key/license/privacy configuration reviewed
- [ ] provider contract tests pass
- [ ] no undocumented broadcast is a release dependency
- [ ] unavailable state is usable

### Quality

- [ ] unit/integration/golden tests pass
- [ ] hardware matrix attached
- [ ] no known ANR or unbounded queue
- [x] database migration and recovery covered by automated tests
- [ ] grid transform, widget rendering and editor commands have unit/golden coverage;
- [ ] adaptive square-cell runtime/editor performance tested across portrait, landscape and multiple aspect ratios;
- [ ] `cellWidth == cellHeight`, centered origin and symmetric edge clipping covered by unit/golden tests;
- [ ] third-party licenses/attribution reviewed

## 6. Definition of done

- domain contract exists;
- simulator fixture exists;
- success and failure states represented;
- UI has loading/empty/error/stale states;
- logs and sensitive fields reviewed;
- unit/integration tests pass;
- docs and supported-version notes updated;
- feature does not bypass connection, profile, safety or permission boundaries.

## Localization workstream

Localization is part of the foundation, not a post-release copy-editing step.

### Phase 1 additions

- Keep `l10n.yaml` and initial ARB resources in source control;
- add `flutter_localizations` and `intl` when the Flutter shell is initialized;
- wire `MaterialApp` to generated `AppLocalizations`;
- add `LocaleController` with persisted system/manual preference;
- use localized strings for shell routes, connection states and dashboard labels.

### Phase 2 additions

- localize telemetry quality, units and diagnostic errors;
- add locale-aware number/date/duration formatters;
- add `en`/`zh_Hans` widget and golden tests;
- add CI key/placeholder completeness checks.

### Phase 3 additions

- localize recording/export/diagnostic flows;
- add profile `localizedLabels` and fallback tests;
- test locale changes while a drive session is recording;
- run pseudo-localization and long-text layout checks.

### Release gates

- [ ] English and Simplified Chinese resources have matching keys/placeholders
- [ ] generated localization code is reproducible in CI
- [ ] system/manual locale preference persists across restart
- [ ] runtime language switching does not interrupt OBD/recording services
- [ ] numbers, dates, durations and units are locale-aware
- [ ] dashboard and safety dialogs pass long-text/dynamic-type checks
- [ ] missing translations fall back deterministically

## Open-source dependency evaluation milestone

Before adding a production dependency, record its version, license, platform support, minimum SDK/toolchain, native transitive dependencies, security/privacy impact and replacement plan in `docs/OPEN_SOURCE_STACK.md`.

The first dependency migration order was adjusted after the baseline: go_router → shared_preferences → Freezed/json_serializable → Drift → permission_handler → Riverpod foundation → BLE/USB providers → charts/export → Rust bridge → MapLibre.

## Remaining release work

1. Run the device, adapter, and vehicle matrix, including physical SAF, recording recovery, and profile changes. [Acceptance matrix](OBD_HARDWARE_ACCEPTANCE.md)
2. Verify dashboard editing, keyboard dismissal, rotation, dynamic type, and layout restoration after Android process restart.
3. Evaluate AMap integration against the public contract for the target Android build and package.

Earlier implementation reviews are available for historical context. [September project audit](AUDIT_2026-09-05.md) · [September OBD audit](OBD_AUDIT_2026-09-09.md)
