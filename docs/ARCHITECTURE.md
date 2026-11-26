# Architecture and implementation design

> **2026-09-05 实现校准：** 本文含长期目标；已实现范围、剩余缺口与本轮验证以 [项目审计](AUDIT_2026-09-05.md) 为准。未接入的 transport、导航和 CAN 能力不能视为已完成。

## 1. Recommended repository layout

```text
.
├─ android/                         # Kotlin transport, permissions, services, native nav bridges
├─ ios/                             # Future capability-based implementation
├─ lib/
│  ├─ app/                          # bootstrap, router, theme, dependency graph
│  ├─ core/                         # errors, units, time, result primitives
│  ├─ domain/
│  │  ├─ transport/                 # transport contracts
│  │  ├─ obd/                       # requests, responses, capabilities, decoder contracts
│  │  ├─ telemetry/                 # catalog, samples, quality, resolver
│  │  ├─ navigation/                # provider contracts and models
│  │  ├─ dashboard/                 # layout, widgets, editor operations
│  │  ├─ diagnostics/               # DTC models and use cases
│  │  └─ recording/                 # sessions and export contracts
│  ├─ data/
│  │  ├─ repositories/              # domain repository implementations
│  │  ├─ database/                  # Drift schema, migrations, DAOs
│  │  ├─ profiles/                  # JSON Schema validation/import
│  │  └─ export/                    # CSV/JSON/ZIP writers
│  ├─ features/                     # connection, dashboard, editor, nav, DTC, logs, settings
│  └─ platform/
│     ├─ android_bridge/            # Pigeon generated API/adapters
│     └─ simulator/                 # fake transport and nav fixtures
├─ rust/                            # optional pure protocol/decoder core, phase 2
├─ assets/                          # profiles, templates, icons
├─ docs/
└─ tool/                            # schema generation, fixtures, transcript tools
```

目标约束：`domain/` 不依赖 Flutter；`features/` 依赖 domain interface，不直接依赖 Kotlin 实现。已消除此前的例外：正方形网格几何与策略解析下沉至纯 Dart 的 `domain/dashboard/grid_policy_resolver.dart` 与 `grid_layout_math.dart`，Flutter `Size`/`Offset`/`Rect` 适配层位于 `features/dashboard/canvas/flutter_grid_transform.dart`；纯组件规格与默认属性/槽位目录位于 `domain/dashboard/dashboard_widget_spec.dart`，信号默认区间与阈值统一由 `domain/telemetry/telemetry_models.dart` 中的 `SignalCatalog` 提供。

## 2. Runtime components

### 2.1 Connection supervisor

负责设备发现、用户选择、连接/断线/重连状态机、适配器生命周期、传输指标和一个序列化命令队列。不应知道哪些 dashboard widget 可见。

### 2.2 Protocol engine

负责 ELM 初始化、行/帧规范化、提示符/EOF、回显抑制、十六进制 token 化、响应关联和 decoder 调用。输出稳定错误码：`timeout`、`adapterBusy`、`malformedFrame`、`negativeResponse`、`unsupported`、`transportClosed`。

### 2.3 Capability probe

探测顺序：适配器身份/版本 → 协议 → 支持 PID 位图 → DTC 服务 → 用户确认后的 profile 私有探测。不要在普通轮询中重复探测不支持服务。

### 2.4 Poll scheduler

```text
fast     目标 5 req/s，用户可见 gauge
normal   目标 1 req/s，次要值
slow     目标 1 req/5-10s，低变化值
manual   用户触发，串行、可取消
```

请求有优先级、deadline、超时、重试和质量 TTL。飞行中请求不能重复；队列必须有界。若队列压力升高，依次降低 raw-response 保留、非关键采样、再停止记录并报错。

### 2.5 Signal catalog/resolver

`SignalDefinition` 独立描述信号：`id`、名称、语义类型、单位、标准/自定义、请求、decoder、范围、精度、轮询组、来源优先级、隐私级别和显示提示。

`SignalResolver` 合并 OBD/GPS/手机传感器/导航来源，保留 source 和 quality。例如 OBD 质量良好时优先 OBD，失效时 GPS 可作为 `estimated` fallback。

### 2.6 Recording writer

消费有界队列，批量写入数据库。队列溢出策略必须可见：先减少 raw-response，随后降低非关键采样，仍不足则停止记录并产生持久化错误事件，不能静默丢关键数据。

## 3. Native bridge

### 3.1 Pigeon API groups

保持小而版本化：

- `DeviceDiscoveryApi`
- `TransportConnectionApi`
- `AndroidPermissionsApi`
- `BackgroundRecordingApi`
- `NavigationBridgeApi`

优先传输类型化记录；初始化诊断中包含 `apiVersion`。早期使用 MethodChannel 也必须遵守同一消息契约。

### 3.2 Kotlin adapters

统一生命周期：`create -> open -> configure -> read/write -> metrics -> close`。

- **SPP：** RFCOMM socket + 有界 read loop；
- **BLE：** GATT service/characteristic discovery + MTU 分帧；
- **USB：** `UsbManager`、用户授权、interface/endpoint、worker thread；
- **Wi-Fi：** TCP host/port、keep-alive、网络丢失处理。

适配器只输出 raw bytes；ELM 行解析在协议层，以便 simulator/Rust 复用。

## 4. Navigation integration

### 4.1 Provider contract

```dart
abstract interface class NavigationProvider {
  String get id;
  Future<NavigationAvailability> checkAvailability();
  Stream<NavigationState> get states;
  Future<void> start();
  Future<void> stop();
}
```

provider 必须声明隐私要求、权限、地图/许可证、可提供字段和 degraded 行为。

### 4.2 Official embedded SDK path

只有在 SDK 许可证和需求允许时才使用 Android platform view/native-owned view。Native adapter 把 SDK callback 归一化为 `NavigationState`，不把 SDK route class 泄漏到 Flutter domain。

仪表盘可只显示导航摘要，不强制渲染完整地图，这样在只有 turn metadata 的 provider 上仍可工作。

### 4.3 External app observation path

只作为实验性集成：记录目标包名/版本/设备，捕获公开且可验证的 intent/broadcast/notification 字段，增加契约测试，显示 last update/provider health，连续 schema mismatch 后自动禁用。不使用私有 API 或 Accessibility 自动化作为生产依赖。

## 5. Rust boundary

### 5.1 适合 Rust 的部分

等真实适配器与 simulator transcript 稳定后，再迁移：byte/frame normalization、OBD decoder、受限公式 AST、聚合/降采样、日志 replay。这些都应是纯函数，使用 JSON/CBOR fixture。

### 5.2 FFI rules

- Rust 不把 async runtime 直接暴露给 widget；
- 长阻塞调用不在 UI isolate；
- 明确 ownership/cancellation；
- 输入有界；
- FFI API 版本化；
- Dart/Rust golden parity tests；
- panic/FFI error 转成 typed failure；
- 保留 Dart fallback，便于分架构降级。

## 6. Flutter UI

### 6.1 Routes

```text
/boot
/dashboard                         # full-screen dashboard runtime
/dashboard/editor                  # visual editor for the active page
/dashboard/presets                 # preset/deck management
/connections
/diagnostics
/recordings
/recordings/:id
/profiles
/settings
```

### 6.2 Render pipeline

```text
DashboardPreset / DashboardDeck JSON
  -> schema migration (v1 -> v2)
  -> structural layout validator
  -> DashboardDeckController
  -> horizontal pager (current + adjacent page)
  -> GridPolicyResolver (viewport -> square cellSize -> derived columns/rows)
  -> runtime layout validator (bounds against derived grid)
  -> GridTransform (centered grid -> pixel rects with symmetric clipping)
  -> WidgetRegistry
  -> binding resolver -> WidgetContext
  -> WidgetRenderer / CustomPainter geometry
  -> transient HUD and gesture layer
```

每个 widget 接收 `WidgetContext`：telemetry snapshot、navigation snapshot、recording snapshot、resolved bindings、theme token、layout constraints、权限、`drivingMode`、clock 和本地化 formatter。Widget 不直接读取连接 provider/数据库，保证 preview、replay、截图测试可重复。

编辑器复用同一个 `DashboardPageCanvas`，但开启网格 overlay、选择框、拖拽/缩放 handles 和命令 reducer；编辑器的 grid/selection/tooling 不进入运行时渲染树。
### 6.3 Driving mode

作为 UI policy：锁编辑、隐藏危险操作、常亮、增大文字/触控区域、降低动画、突出连接和质量状态。它不是安全边界，不能用来开启 CAN 写入。

### 6.4 Dashboard runtime architecture

Dashboard 运行时与普通设置页面分离：

```text
/dashboard
  -> DashboardRuntimeScreen
     -> DashboardDeckController
        -> horizontal pager
           -> DashboardPageCanvas
               -> GridPolicyResolver
               -> runtime GridTransform
               -> LayoutValidator
              -> WidgetRegistry
              -> WidgetRenderer
     -> transient gesture HUD

/dashboard/editor
  -> DashboardEditorScreen
     -> same DashboardPageCanvas(editMode: true)
     -> grid overlay / selection / handles
     -> command reducer / undo / redo
     -> component palette / property sheet
```

运行时画布使用 `GridPolicy` 驱动的正方形 cell 网格，不固定为逻辑 `80 × 40`。`GridPolicyResolver` 先根据安全区域内的 `W × H` 和目标密度/固定 dp 求出唯一的 `cellSize`，再派生 runtime `columns` / `rows`，并计算居中的 `originX` / `originY`。`GridTransform` 使用同一标量 cell size 将每个 `DashboardItem.rect` 转换为像素矩形；当网格总尺寸超过 viewport 时允许两侧/上下对称裁切，不能做 X/Y 独立缩放。布局文件绝不保存设备相关像素或 runtime 行列快照。

运行时使用水平 pager 管理同一 preset 的多个 page。只构建当前页和必要的相邻页，切换页面不停止遥测、记录或导航服务。AppShell 的连接、诊断和设置页面不嵌入运行时画布，运行时通过单击 HUD、长按菜单或系统返回进入/退出。

### 6.5 Widget registry and composite rendering

`WidgetRegistry` 返回不可变的 `WidgetDefinition`：

```text
id/version
accepted binding slots and semantic types
settings/style schema and defaults
render function or primitive composition
empty/stale/error semantics
accessibility label builder
```

圆弧、半圆、横向条、纵向条和趋势线的几何部分优先使用 `CustomPainter`；文本、语义和可交互部分使用 Flutter widget。复合组件只在声明的 local grid/normalized rect 中渲染子组件，建议限制嵌套深度为 2。

### 6.6 Dashboard editor state

编辑器不直接修改 widget tree，而是派发确定性 `DashboardCommand`：`addItem`、`moveItem`、`resizeItem`、`updateBinding`、`updateSettings`、`updateStyle`、`duplicateItem`、`groupItems`、`undo`、`redo`。命令 reducer 产出新的 `DashboardDeck`，并由 `DashboardPresetRepository` 持久化草稿/正式版本。

组件属性面板使用 bottom sheet/可收起 side sheet。编辑器需要 simulator snapshot 预览正常、警告、无数据、过期和超范围状态；任何预览或编辑操作都不能调用 DTC clear、CAN write 或原始 transport。


## 7. Error taxonomy

稳定错误码：

```text
permissionDenied
adapterNotFound
adapterUnsupported
connectTimeout
handshakeFailed
protocolNotDetected
pidUnsupported
responseTimeout
malformedResponse
databaseFull
profileInvalid
profileIncompatible
navigationUnavailable
dtcClearRejected
unsafeOperationBlocked
```

错误同时包含开发诊断 payload，但默认脱敏 raw data。

## 8. Observability

本地诊断包可包含 app build/OS/API、适配器类型/固件、传输指标、脱敏初始化 transcript、能力探测结果、profile ID/version、最近 typed errors、数据库迁移版本。默认不包含 API key、token、完整 VIN 或精确坐标。

## 9. Localization architecture

The repository now includes the localization baseline:

```text
l10n.yaml
lib/l10n/
├─ app_en.arb
└─ app_zh_Hans.arb
```

The Flutter app should use generated `AppLocalizations` from `gen_l10n`. A `LocaleController` owns the persisted `system`/`manual` preference and exposes the effective locale. Feature view models should expose domain values and semantic units; presentation widgets format them through localized services.

Recommended dependency flow:

```text
LocaleController -> MaterialApp.locale
AppLocalizations -> feature widgets
Telemetry value + unit -> localized formatter -> widget
Profile localizedLabels -> locale fallback resolver -> component
```

Do not put translated strings in domain entities, SQLite telemetry samples, or protocol transcripts. Keep stable technical identifiers for logs/export and attach localized display labels only at the presentation boundary.

The localization rules, ARB conventions, profile fallback chain, testing matrix, and translation workflow are documented in `docs/LOCALIZATION.md`.

### 当前框架实现状态与兼容点

- 已采用 Riverpod 作为第一阶段依赖注入和状态迁移边界；连接、遥测、Locale、数据库、权限和记录仓储均通过 provider graph 提供；
- 已采用 `go_router` 的 `StatefulShellRoute.indexedStack`，页面状态不会再由手写的整数索引管理；
- 语言偏好通过 `LocalePreferenceStore` 抽象实现，生产实现使用官方 `SharedPreferencesAsync`，测试/预览环境在插件未注册时使用内存 fallback；
- 已采用 Freezed/json_serializable 生成布局、遥测、导航、诊断和驾驶记录 DTO；schema version 仍由 profile/layout 数据显式携带；
- 已建立 Drift schema v2、dashboard library 原子存储与 session/sample 事务批写入；真实 RFCOMM、USB serial、OBD parser、导航监听和 CAN 写入仍必须通过独立平台/安全评审后接入；
- `app_zh.arb` 是 `zh_Hans` 的基础 fallback，生成文件位于 `lib/l10n/generated/`，不得手工编辑；
- simulator 继续产生规范化 `TelemetrySample`，可通过 Riverpod override 替换为真实传输 provider。
## 10. Open-source dependency policy

Library selection is documented in `docs/OPEN_SOURCE_STACK.md`. The project intentionally separates:

- Flutter libraries for routing, state, SQLite, serialization, permissions, charts and file/export workflows;
- native Kotlin for Bluetooth Classic RFCOMM, USB Host/serial and Android foreground services;
- custom/protected domain boundaries for ELM/OBD parsing and navigation providers;
- Rust only for stable pure protocol/decoder logic after fixture parity.

Do not add a transport or OBD plugin directly to a feature widget. Every external library must pass platform compatibility, license, security, and replacement-path review.

## 2026-09-05：当前状态与持久化设计

当前生产装配为 `dashboardPresetControllerProvider -> DriftDashboardPresetRepository -> AppDatabase`；`LocalDashboardPresetRepository` 是迁移源，不再是仪表项目的主存储。数据库 schema 2 新增 `dashboard_libraries(id, payload_json, updated_at)`，一行 `main` 存储完整项目库。暂时不用多个 per-project row，避免项目删除与 active ID 分开写导致不一致；规模扩大后可迁到逐项目索引。

项目库 envelope schema 为 1，内部 dashboard preset schema 为 2，数据库 schema 为 2；它们是三个独立版本号，旧偏好 key `dashboard.library.v3` 不是数据库版本。

写入按 FIFO 串行，每次排队即复制快照，失败不破坏后续队列。编辑 dirty 比较忽略 activePageId/source，仅确认实际保存快照；保存期间的后续编辑不得被清除。数据库读取错误不得触发旧配置或 demo 的覆盖回退。v1 -> v2 数据库迁移只新增表，不删除旧 session/sample；迁移完成后保留原偏好字节，不自动双写。

本轮没有引入新依赖、Rust、事件总线或新的状态管理库；先通过 Riverpod 的替换边界验证真实 I/O，再决定是否需要进一步拆分 controller/reducer。

## 2026-11-19：仪表盘与编辑器架构重构

1. **纯 Dart 领域层边界（`lib/domain/` 零 Flutter 依赖）**
   - `grid_policy_resolver.dart` 与 `grid_layout_math.dart`：纯 Dart 正方形网格解析、8 方向缩放、对齐吸附辅助线、碰撞检测与智能空位布局；
   - `dashboard_widget_spec.dart`：纯 Dart 组件规格、输入槽位定义、编辑器能力掩码（`WidgetCapabilities`）与组合模板定义；
   - `dashboard_editor_commands.dart`、`dashboard_editor_reducer.dart` 与 `dashboard_editor_history.dart`：确定性命令集、纯函数 reducer 与带基线快照比对的撤销/重做历史；
   - `dashboard_preview_telemetry.dart`：编辑器多场景模拟预览快照（实时、巡航、运动、警告、严重/红线、信号过期、无数据）。
2. **职责解耦的控制器体系**
   - `DashboardLibraryController`：仅管理项目库 CRUD、导入/导出、运行态激活页与 Drift FIFO 串行持久化；不包含任何编辑会话或撤销栈状态；
   - `DashboardEditorController`：独立于项目库的编辑会话控制器，基于深拷贝草稿派发 `DashboardCommand`，支持拖拽/8 方向缩放临时预览、原子提交、并发保存脏状态保留及安全退出；
   - `TelemetryController` + `ScopedTelemetryWidget`：按 `signalId` 提供细粒度 `ValueListenable` 通道并对全局通知做事件循环合并，遥测更新仅重绘绑定了该信号的组件，彻底消除整页无差别 rebuild；
   - `RecordingController`：惰性连接 `RecordingRepository`（不在应用启动时抢先实例化 SQLite），支持批量写入、历史列表、删除与 CSV/JSON 导出；
   - `AppPreferencesController`：统一管理主题模式（深色/浅色/跟随系统）与驾驶模式编辑安全锁。
3. **模块化渲染与自适应编辑器界面**
   - 原本 1400+ 行的 `dashboard_widget_registry.dart` 拆分为 `rendering/dashboard_widget_context.dart`、`widget_surface.dart`、`scoped_telemetry_widget.dart`、`painters/*` 与 `widgets/*`，所有组件内置 WCAG `Semantics` 描述及非纯色警报/质量徽标；
   - `/dashboard/runtime` 与 `/dashboard/editor` 挂载于根 `Navigator`（完全脱离 `AppShell`），运行态不加载任何编辑器手势、网格画笔或控制栏；
   - 编辑器在画布前景层直接渲染 48×48dp 8 方向缩放手柄、实时坐标胶囊与上下文快捷操作栏，并在宽屏/横屏下停靠可折叠的分组属性侧边栏（数据、外观、警报、布局 ±1 格微调），窄屏下自动切换为底部面板。
