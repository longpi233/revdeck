# Roadmap, milestones, and release gates

> **2026-09-05 实现校准：** 本文含长期目标；已实现范围、剩余缺口与本轮验证以 [项目审计](AUDIT_2026-09-05.md) 为准。未接入的 transport、导航和 CAN 能力不能视为已完成。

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
- Bluetooth SPP, Wi-Fi TCP and simulator;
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
- CSV/JSON/ZIP export;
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

### Phase 6 — USB/BLE hardening and release candidate（3–4 weeks）

- USB serial, hotplug and permission UX;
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

### Phase 9 — CAN write/control（独立安全发布）

Only start after written safety review. Requires test bench, command allowlist, threat model, vehicle-state gating, audit design and controlled pilot. Never enable via profile import or remote flag.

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

- [ ] profile import is atomic and sandboxed
- [ ] exports redact or warn about sensitive data
- [ ] DTC clear has confirmation and audit
- [ ] no CAN write/control surface in MVP build

### Navigation

- [ ] SDK key/license/privacy configuration reviewed
- [ ] provider contract tests pass
- [ ] no undocumented broadcast is a release dependency
- [ ] unavailable state is usable

### Quality

- [ ] unit/integration/golden tests pass
- [ ] hardware matrix attached
- [ ] no known ANR or unbounded queue
- [ ] database migration and recovery tested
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

### 当前工程状态

已初始化 Flutter Android 工程并完成基础壳层、主题、本地化、模拟遥测、连接状态、诊断/记录占位页和测试夹具。第一阶段迁移已完成：`go_router`、`shared_preferences`、Freezed/json_serializable、Drift schema v2、`permission_handler` 和 Riverpod provider graph 已落地；SPP/TCP 与 ELM parser 已完成代码接线和自动化，尚待真机验收；USB/BLE、记录闭环、导航监听和 CAN 能力仍按后续门禁推进。详见 `docs/MIGRATION_STATUS.md`。

## Open-source dependency evaluation milestone

Before adding a production dependency, record its version, license, platform support, minimum SDK/toolchain, native transitive dependencies, security/privacy impact and replacement plan in `docs/OPEN_SOURCE_STACK.md`.

The first dependency migration order was adjusted after the baseline: go_router → shared_preferences → Freezed/json_serializable → Drift → permission_handler → Riverpod foundation → BLE/USB providers → charts/export → Rust bridge → MapLibre.

## 2026-09-05：从当前代码继续的优先队列

旧阶段与周数是产品目标，不是完成报告。以下按可验证交付推进：

1. **本轮稳定性补强**：保存队列/编辑快照、无损迁移、错误提示、数值约束、系统返回和分页同步；自动化结果见审计文档。
2. **仪表状态与展示边界收尾**：signal catalog 默认值与显示配置分离、质量/过期状态、单位真实换算、组合模板槽位配置；补 gesture cancellation、golden、字体缩放、持久化重开测试。编辑模式铺满组件时的横滑冲突需要明确手势设计。
3. **SPP + ELM 最小闭环**：一个实际适配器、固定手机/Android 版本、连接取消/掉线 fixture、逐条 ELM 命令、标准 PID。先完成 SPP，再逐步引入 Wi-Fi/USB，不能一次增加三个未经验证的 provider。
4. **记录与诊断**：有界采样队列、Drift session、日志导出、只读 DTC、最后添加带确认与审计的 DTC 清除。
5. **高德兼容性 POC**：可以在协议工作开始前独立做可行性验证；产品交付仍以目标高德车机版/包名/版本的正式契约为准。收集字段样本、权限、前后台限制、断流/退出行为；无接口则显示不支持，不替换用户的导航软件。
6. **声明式扩展与地图**：模板/插件 schema、资源预算、MapLibre/OSM 许可与坐标契约。Rust 与 CAN 控制另设决策门槛，不混入本阶段。

发布前必须在真实 Android 设备检查新建/重命名 -> 键盘关闭 -> 页面返回 -> 进程重启 -> 布局恢复；单元与 widget 测试不能代替此验收。
## 2026-09-06：下一步执行顺序调整

1. 为页面拖拽排序、编辑态分页锁定、空白长按新增、双返回和旋转尺寸不变补充 widget/golden 测试。
2. 将组件 palette/阈值/槽位 schema 纳入导入验证和版本迁移测试。
3. 在固定 Android 设备矩阵上完成 `ACTION_OPEN_DOCUMENT`、进程重启、横竖屏和字体放大回归。
4. 进入 SPP + ELM327 最小只读闭环，再接记录、只读 DTC 和导航 POC；CAN 写入继续禁止。


## 2026-09-09：真实 OBD 审计与下一切片

未提交的 SPP/TCP/ELM 初稿已经过审计修复，并继续接通已配对设备选择、Wi-Fi 输入、权限、取消、重连及掉线状态。当前是只读前台预览，不是硬件验收完成；旧章节的“真实连接尚未开始”属于历史状态。

实现契约见 [TRANSPORT_DESIGN.md](TRANSPORT_DESIGN.md)，问题与验证见 [OBD_AUDIT_2026-09-09.md](OBD_AUDIT_2026-09-09.md)。后续按 [OBD_HARDWARE_ACCEPTANCE.md](OBD_HARDWARE_ACCEPTANCE.md) 先固定真机只读基线，再接有界批量记录/Drift session/最后一批 flush 和错误恢复，随后只读 DTC。后台服务、USB/BLE、导航、CAN 不混入本切片。
