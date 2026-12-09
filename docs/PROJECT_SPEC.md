# RevDeck（obd_dashboard）项目规格说明（Spec）

> **2026-09-05 实现校准：** 本文含长期目标；已实现范围、剩余缺口与本轮验证以 [项目审计](AUDIT_2026-09-05.md) 为准。未接入的 transport、导航和 CAN 能力不能视为已完成。

- **状态：** Draft / implementation-ready baseline
- **版本：** 0.1.0
- **日期：** 2026-08-29
- **平台：** Android first；iOS 后续按能力适配

## 1. 目的与原则

本文把“类似 Torque、AndrOBD、RealDash、Infocar 的手机汽车仪表盘”拆成可实现、可测试、可迭代的工程规格，定义产品边界、模块契约、数据流、持久化、验收标准、风险和发布路线。

核心原则：

1. **Android 先闭环。** 蓝牙 Classic、USB host、前台服务与目标导航集成在 Android 上更可控；
2. **协议与 UI 解耦。** 所有硬件、OBD、导航均经 provider/adapter 契约；
3. **能力驱动。** 不假设任意车辆、ELM327 克隆或高德车机版都具有相同能力；
4. **先读后写。** MVP 只做读取、记录和诊断；任意 CAN 控制另行安全立项；
5. **扩展声明化。** 车型 profile 和第三方组件首版不能执行任意代码；
6. **错误不是 0。** UI 必须表达数据来源、时效与质量。

## 2. 产品目标与非目标

### 2.1 目标

- 提供适合驾驶中快速扫读的车辆仪表盘；
- 经 OBD-II 适配器采集实时数据，支持多连接介质；
- 导入车型/ECU 数据定义，而非把所有 PID/公式硬编码到 UI；
- 记录、查询、回放、导出和删除行程时间序列；
- 读取故障码，并在明确确认后尝试清除；
- 把导航摘要与车辆数据放到同一可组合画布；
- 允许用户拖拽、缩放、绑定和保存组件；
- 为第三方提供安全的声明式组件包机制。

### 2.2 非目标（MVP）

- 不承诺覆盖所有厂商私有 PID、UDS 服务或车身控制器；
- 不承诺监听任意高德地图车机版的非公开广播；
- 不发送任意原始 CAN 帧或控制执行器；
- 不保证 iOS 与 Android 的蓝牙 Classic、USB、后台能力等价；
- 不把公共 OSM 瓦片服务器直接作为生产地图后端；
- 不下载并在应用进程内执行第三方 Dart/Rust/native 代码。

## 3. 用户故事

- **US-001 连接：** 用户选择蓝牙/Wi-Fi/USB 设备，看到配对、连接、握手、能力探测和失败原因。
- **US-002 实时车况：** 用户看到转速、车速、水温、电压、负载等值及数据质量。
- **US-003 行程记录：** 用户开始记录，切页后仍持续采集，停止后产生可命名会话。
- **US-004 车型导入：** 用户导入 JSON profile，应用完整校验、展示摘要，再原子启用。
- **US-005 诊断：** 用户读取 DTC；清除前看到风险说明与二次确认，结果写审计日志。
- **US-006 自定义仪表：** 用户复制默认页面、拖拽组件、改绑定/阈值并保存。
- **US-007 导航摘要：** 用户看到下一动作、距离、剩余里程/时间、道路与路线步骤。
- **US-008 回放/导出：** 用户按时间轴回放历史信号并导出 CSV/JSON/ZIP。
- **US-009 多页面仪表：** 用户在全屏运行时左右滑动切换多个仪表页面；单击显示临时 HUD，长按打开页面/预设操作。

## 4. 范围与优先级

| 能力 | MVP | 后续 | 说明 |
|---|---:|---:|---|
| Android 横屏仪表盘 | 必须 | 大屏适配 | 手机优先 |
| Bluetooth Classic SPP | 必须 | - | ELM327 常见链路 |
| Wi-Fi TCP | 必须 | 自动发现 | 地址/端口可配置 |
| USB serial | 应实现 | 热插拔增强 | 依赖手机 USB host |
| BLE GATT | 可选 | 应实现 | 仅公开 GATT 协议 |
| 通用 OBD-II PID | 必须 | 扩充 | 先覆盖 Mode 01 常用 PID |
| 车型 profile | 必须 | 在线仓库/签名 | JSON + Schema |
| 记录/导出/删除 | 必须 | 回放/压缩 | SQLite 主存储 |
| 读取/清除 DTC | 必须且受限 | UDS/厂商服务 | 清除需二次确认 |
| 可组合 dashboard | 必须 | 模板市场 | 声明式组件 |
| 高德导航摘要 | 条件性 MVP | 深度路线 | 仅官方/可验证契约 |
| OSM 详细地图 | 不做 | 离线地图 | 单独地图/授权评审 |
| CAN 写入/控制 | 不做 | 独立项目 | profile 不能开启 |
| iOS | 不做 | 能力审计后 | Android 稳定后评估 |

## 5. 功能需求

### 5.1 连接与适配器

#### FR-CONN-001 统一传输抽象

系统必须通过 `TransportProvider` 隔离连接介质，feature 不得直接依赖 socket/USB endpoint。初始类型：

- `bluetooth_spp`
- `wifi_tcp`
- `usb_serial`
- `ble_gatt`
- `simulator`

统一状态：`disconnected`、`discovering`、`connecting`、`handshaking`、`ready`、`degraded`、`reconnecting`、`failed`。

#### FR-CONN-002 握手与能力探测

连接后执行可取消流程：

1. 建立物理连接；
2. 配置读写超时、换行和回显策略；
3. 识别 ELM327/兼容固件或厂商设备；
4. 探测 OBD 协议、适配器电压、固件能力；
5. 读取支持 PID/服务；
6. 生成 `AdapterCapabilities`；
7. 达到 `ready` 后才进入轮询。

握手命令、耗时、固件与失败原因必须进入可导出的结构化诊断日志。

#### FR-CONN-003 可靠性

- 一个连接只有一个序列化命令/响应队列；
- 每个请求有 deadline、取消 token、重试策略；
- 断线、超时、乱码、忙状态使用类型化错误；
- 不支持 PID 进入缓存，避免反复请求；
- 自动重连使用有上限的指数退避，可由用户关闭；
- I/O 和解析不得阻塞 Flutter UI isolate。

#### FR-CONN-004 权限

应用在首次使用介质时解释权限目的、展示系统授权结果，并允许从设置重新授权。不得静默扫描、连接或写入车辆命令。

### 5.2 OBD 实时数据

#### FR-OBD-001 标准信号

MVP 至少支持：

- Engine RPM：Mode 01 PID 0C
- Vehicle speed：0D
- Coolant temperature：05
- Calculated engine load：04
- Intake air temperature：0F
- Fuel level：2F（ECU 支持时）
- Throttle position：11
- Control module / adapter voltage（可用时）
- OBD protocol、适配器状态与延迟

标准 PID 使用标准公式；profile 可覆盖标签、单位、精度、显示范围和轮询组，但不能绕过 decoder 安全校验。

#### FR-OBD-002 采样调度

- `fast`：目标 5 Hz，RPM/车速等；
- `normal`：目标 1 Hz，负载/节气门/温度/电压；
- `slow`：0.1–0.2 Hz，油量/VIN/低变化量；
- `manual`：DTC、冻结帧等用户请求。

调度器根据平均响应延迟、超时率和队列长度自动降采样。刷新率是目标而非保证，不允许请求队列无界增长。

#### FR-OBD-003 样本质量

每个 `TelemetryEvent` 包含：`signalId`、`value`、`unit`、`timestamp`、`source`、`quality`、可选 `rawResponse`、`sequence`。

质量至少有：`good`、`stale`、`unsupported`、`timeout`、`decodeError`、`outOfRange`、`estimated`。UI 必须区分“无数据”和数值 0。

#### FR-OBD-004 数据源合并

同一语义信号可来自 OBD、GPS、手机传感器、导航 provider；必须保留来源和优先级，由 `SignalResolver` 合并，组件不得自行猜测。

### 5.3 车型 profile

#### FR-PROFILE-001 格式

profile 使用 UTF-8 JSON，包含 schema 版本、元数据、兼容性、信号、请求、decoder、诊断定义和可选布局。详见 `PROFILE_SCHEMA.md`。

#### FR-PROFILE-002 导入

导入时：

1. 校验 JSON Schema；
2. 检查 ID、单位、公式、字节边界、范围和 decoder；
3. 展示名称、版本、来源、适用范围与启用能力；
4. 失败时不部分生效；
5. 保存原始文件、校验报告、导入时间；
6. 支持回滚到上一个 profile。

只允许内置 decoder 和受限公式 AST，严禁 `eval` 或任意脚本。

#### FR-PROFILE-003 兼容性

profile 声明协议、ECU/车辆识别提示和适配器要求。探测后计算“自动匹配/建议/不匹配”。允许用户手选，但必须显示风险。

### 5.4 记录、查询、导出

#### FR-LOG-001 会话

“开始记录”创建 `DriveSession`，包括时间、设备、profile、车辆别名、采样策略和应用版本。停止时写结束时间、统计和异常计数。

#### FR-LOG-002 写入

- 实时 UI 流与持久化解耦；
- 数据库 worker 批量写入；
- 进程被杀后保留已提交批次；
- 空间不足时停止记录并显示告警，不静默覆盖；
- 原始响应持久化默认关闭，用户可开启。

#### FR-LOG-003 导出/清除

支持 CSV、JSON、带元数据 ZIP；支持单会话删除、全部删除和保留策略。导出提示可能含 VIN、位置和时间。

### 5.5 故障码

#### FR-DTC-001 读取

能力探测后读取已存储/待定/永久 DTC（设备支持时），显示标准化代码、状态、来源、原始响应与时间。未知厂商码不得伪造解释。

#### FR-DTC-002 清除

清除必须：

- 提示“清故障灯不等于修复故障”；
- 二次确认；
- 默认要求车辆安全静止，并让用户确认点火状态；
- 写入审计事件；
- 显示 ECU 原始响应和结果；
- 不能由后台任务、profile 或第三方组件触发。

### 5.6 导航

#### FR-NAV-001 Provider 抽象

导航由 `NavigationProvider` 提供，初始候选：

- `embedded_amap_android`：可选的独立后续能力，需要再次确认产品范围；不能替代外部高德车机版观察；
- `external_app_bridge`：存在公开、稳定且可验证契约时；
- `simulator`：开发/测试；
- `none`：无导航数据。

#### FR-NAV-002 标准状态

至少表达：导航可用性、阶段、下一动作类型/文本、距下一动作、剩余距离、剩余时间/ETA、当前/下一道路、路线步骤摘要、坐标/精度/更新时间、provider ID 与权限状态。

#### FR-NAV-003 高德车机版边界

不得假设任意“高德地图车机版”会发送稳定广播。实现顺序：

1. 核验官方文档、授权、目标包名/版本和实际 intent/broadcast 契约；
2. 优先实现外部高德车机版观察；若目标版本无可验证的正式契约，将该 provider 标记为不支持，不以嵌入式 Navigation SDK 冒充完成监听需求；
3. Notification Listener 只可作为用户明确授权的实验性摘要，不作核心数据源；
4. 不使用 AccessibilityService 抓取/点击第三方导航应用；
5. provider 失效时显示“导航源不可用”，不得伪造值。

#### FR-NAV-004 OSM 后续能力

OSM 作为独立地图 provider 后续实现。矢量瓦片、离线包、路由、坐标系、缓存、归因与服务条款单独评审；核心导航模型不能依赖 AMap/OSM SDK 对象。

### 5.7 自定义 UI 与组件

#### FR-UI-001 组件注册表

组件按稳定 `WidgetType` 注册，只能读取 `WidgetContext` 中已经解析的 `SignalCatalog`、导航和记录快照，不能直接访问 Transport、数据库或平台 API。组件定义必须声明输入槽位、semantic type、settings/style schema、默认值、无数据状态和可访问性语义。

首版内置组件：

- `numeric_value`：纯数字；
- `arc_gauge`：圆表/圆弧指针；
- `semi_gauge`：半圆指针；
- `horizontal_bar`：横向进度条；
- `vertical_bar`：纵向进度条；
- `sparkline`：趋势线；
- `status_badge`、`text_label`、`navigation_summary`、`trip_summary`、`dtc_summary`；
- `container`、`composite_gauge`、`spacer`。

#### FR-UI-002 逻辑网格

整个仪表画布使用逻辑二维网格，但不固定为 `80 × 40`。默认策略只把短边目标密度设为约 `80` 个正方形 cell；实际 `columns` / `rows` 必须根据当前安全 viewport 和 `GridPolicy` 运行时派生。布局只保存网格策略、逻辑设计坐标、页面和组件配置，不保存设备相关绝对像素或 runtime 行列快照。

`cellWidth == cellHeight` 是硬约束。解析顺序必须是“先确定统一的 square `cellSize`，再计算 `columns` / `rows`，最后以对称方式居中网格”；允许屏幕边缘出现不完整 cell，但左右、上下裁切必须对称。禁止通过任何比例适配策略分别拉伸 X/Y cell 来填满屏幕。未来可增加 compact/normal/wide breakpoint 或页面变体，但不能把设备像素写回布局文件。

#### FR-UI-003 组件属性和数据绑定

用户可以为每个组件配置：

- 显示的数据和具名输入槽位；
- 单位模式（profile/default/custom/hidden）；
- 最小值、最大值、精度、步进和刻度；
- 正常、警告、严重/红线阈值；
- 背景、前景、指针、刻度、阈值区颜色；
- 标签、字体、对齐、边距、装饰和 stale/unsupported 显示策略；
- 层级、可见性、锁定和隐藏。

`bindings` 是稳定数据 ID 到命名槽位的映射，例如 `value -> engine_rpm`。组件不得自行猜测单位或从全局 controller 读取数据。

#### FR-UI-004 复合组件

复杂真实仪表通过 `container`/`composite_gauge` 组合多个子组件。子组件使用父组件的 local grid 或 normalized rect，不引用屏幕绝对坐标。复合组件可以声明多个共享输入槽位，例如 `primary`、`secondary`、`load` 和 `coolant`，并将槽位传给子组件。

首版限制复合嵌套深度，禁止递归无限组合。复合组件中的每个子组件仍需经过类型、绑定、设置和边界校验。

#### FR-UI-005 全屏多页面运行时

运行时必须进入独立的全屏 Dashboard Runtime：

- 默认隐藏 AppBar、底部导航、抽屉和常驻工具栏；
- 左右滑动切换同一预设中的多个页面；
- 页面切换不得停止遥测、记录或导航 provider；
- 单击显示短暂页名、页码、连接和质量 HUD；
- 长按显示进入编辑、切换预设、锁定和退出全屏等菜单；
- 系统返回仍可退出全屏，布局不得拦截系统级退出路径；
- 驾驶模式下锁定编辑和危险操作。

#### FR-UI-006 布局编辑

编辑器必须支持可缩放/平移的网格画布、吸附、网格线、选择框、移动、缩放、复制、删除、层级、锁定、隐藏、分组、绑定、属性编辑和撤销/重做。小组件的逻辑尺寸可以小于触控推荐尺寸，但编辑器必须提供放大后的操作 hit target。

编辑操作采用确定性命令：`addItem`、`removeItem`、`moveItem`、`resizeItem`、`updateBinding`、`updateSettings`、`updateStyle`、`duplicateItem`、`reorderLayer`、`groupItems`、`undo`、`redo`。

#### FR-UI-007 预设和页面保存

一个 `DashboardPreset` 包含一个 `DashboardDeck`，Deck 包含多个 `DashboardPage`。用户可以新建、复制、重命名、排序和删除预设/页面，编辑后保存草稿和正式版本。内置预设不可直接覆盖，编辑内置预设必须复制为用户预设。

布局保存前必须经过 schema validator；有错误不能启用，有警告必须明确确认。损坏布局回退到安全内置预设，并保留原始 JSON 和迁移报告。

#### FR-UI-008 第三方扩展

MVP 仅允许声明式组件包：manifest + schema + 资源 + 本地化文本 + primitive/composite allowlist。第三方组件不能执行任意代码，不能访问数据库、文件、网络、MethodChannel、原始 OBD 连接、DTC clear 或 CAN write。未来动态 Dart/native 插件需要另行设计签名、审核、沙箱、权限和回滚。

详细网格、组件、复合组件、编辑器和预设规格见 `CUSTOM_DASHBOARD_SPEC.md`。
### 5.8 CAN 写入与控制（延期）

所有控制能力默认不可用，不能由 profile、组件或远程配置开启。未来必须另行设计：命令白名单、车型/ECU 精确匹配、测试台模式、静止检测、速率限制、二次确认、审计、急停、权限分级和故障回滚。MVP 不发送控制帧。

## 6. 非功能需求

### NFR-PERF-001 性能

- 中端 Android 设备目标 60 fps；
- 数据更新不能触发整页无差别 rebuild；
- 全屏仪表只构建当前页和必要的相邻页；
- 仪表几何绘制必须支持 60 fps 目标，不能因运行时网格解析或编辑器 overlay 导致持续开销；
- 采集、解析、数据库写入与 UI 分离；
- 连接异常必须快速显示明确状态；
- 所有队列有容量、指标和溢出策略。

### NFR-RELIABILITY-001 可靠性

- 断线后可取消、重连或回到设备页；
- parser 覆盖畸形响应、回显、提示符、分包、粘包、空响应；
- 外部输入有大小限制、超时和校验；
- 用户看到简洁错误，开发者可导出脱敏诊断包。

### NFR-PRIVACY-001 隐私

VIN、车辆别名、位置和行程按敏感数据处理。默认仅本地存储；云同步、分析、崩溃上传需另行同意。API key、证书与 token 不得写日志/profile。

### NFR-SECURITY-001 安全

- profile/组件为非特权数据；
- 导入文件限制大小并完整校验；
- 不可信输入不能指定任意文件路径；
- 秘钥使用 Android Keystore（未来 iOS Keychain）；
- 清 DTC 与未来写命令进入不可变审计事件。

### NFR-UX-001 驾驶场景

- 高对比、字号可调、关键值一眼可见；
- 驾驶中默认锁定编辑和危险操作；
- 触控区域符合平台建议；
- 颜色不是唯一状态表达；
- 支持夜间模式、常亮策略、横屏优先与动态字号。
- 运行时默认无常驻工具栏，HUD、编辑入口和页面指示器按手势临时出现；
- 页面切换、编辑和保存不应中断数据采集或记录服务。

## 7. 推荐实现形式

### 7.1 技术组合

**推荐 Android-first：Flutter + Kotlin 平台层 + 可选 Rust 纯逻辑核心。**

- **Flutter/Dart：** 页面、状态、布局编辑、use case、schema 校验编排、持久化接口；
- **Kotlin：** Bluetooth Classic SPP、BLE、USB host/serial、Android 权限、前台采集服务、intent/notification/导航 SDK 桥；
- **Rust：** 协议矩阵稳定后承接字节解析、受限公式、decoder、聚合与回放等可共享纯逻辑；
- **原则：** Rust 不直接管理 Android 权限/UI；不要在硬件协议尚不稳定时同时调试 FFI。

MVP 可先以 Dart/Kotlin 闭环，再使用相同 transcript/fixture 将纯逻辑迁移到 Rust并做结果一致性测试。

### 7.2 UI 语言

不要混用两套完整 Fluent 与 Material 组件库。建议：

- Material 3 负责可访问性、导航、表单、对话框和主题基础；
- `ThemeExtension` 提供 Fluent-inspired token：深度、半透明/亚克力、圆角、发光、焦点描边、紧凑间距；
- 仪表弧、刻度、sparkline 以少量 `CustomPainter` 实现；
- 设置/导入/诊断/编辑页保持 Material 3 交互；
- 所有组件支持 `Semantics`、深浅色、动态字号与横屏宽度。

### 7.3 状态与分层

推荐 feature-first + clean boundaries：

- Riverpod（或等价方案）做依赖注入和状态流；
- repository 只暴露领域模型；
- transport 输出字节/帧，不认识 Flutter widget；
- scheduler 输出 `TelemetryEvent`；
- `SignalResolver` 统一值、来源、质量；
- widget 仅订阅 view model，不能调用平台 channel/数据库。

## 8. 系统架构

```mermaid
flowchart LR
  UI[Flutter M3 + Fluent tokens\nDashboard / Editor / Logs / DTC] --> VM[Feature ViewModels]
  VM --> UC[Use Cases]
  UC --> SIG[Signal Catalog + Resolver]
  UC --> NAV[Navigation Provider]
  UC --> REC[Recording Service]
  SIG --> POLL[OBD Poll Scheduler]
  POLL --> PROTO[ELM/OBD Protocol Engine]
  PROTO --> TRANS[Transport Provider]
  TRANS --> BT[Android BT SPP]
  TRANS --> BLE[Android BLE]
  TRANS --> WIFI[Android Wi-Fi TCP]
  TRANS --> USB[Android USB Serial]
  UC --> DB[(SQLite / Drift)]
  UC --> EXP[CSV / JSON / ZIP]
  TRANS --> KOTLIN[Kotlin bridge]
  PROTO -. phase 2 .-> RUST[Rust core via FFI]
  NAV --> AMAP[Official navigation SDK]
  NAV --> EXT[Documented external bridge]
  NAV --> SIM[Simulator]
```

### 8.1 核心数据流

1. `TransportProvider` 建立 `AdapterSession`；
2. `ProtocolEngine` 初始化并规范化响应；
3. `CapabilityProbe` 产生 capabilities；
4. `ProfileResolver` 选择标准/用户 profile；
5. `PollScheduler` 分组请求；
6. decoder 转成 `TelemetryEvent`；
7. `SignalResolver` 合并来源/质量；
8. Dashboard view model 节流后推 UI；
9. Recording writer 批写 SQLite；
10. Navigation provider 独立注入状态；
11. 日志/诊断/UI 消费领域事件，不消费原始 socket。

## 9. 关键接口契约

```dart
abstract interface class TransportProvider {
  TransportType get type;
  Stream<TransportEvent> get events;
  Future<List<TransportDevice>> discover();
  Future<TransportConnection> connect(TransportDevice device);
}

abstract interface class TransportConnection {
  Stream<Uint8List> get bytes;
  Future<void> write(Uint8List data);
  Future<void> close();
}
```

平台桥优先使用 Pigeon 生成类型安全接口；若早期用 MethodChannel，也要定义版本化消息契约。

```dart
class ObdRequest {
  final String requestId;
  final String service;
  final String? pid;
  final List<int>? rawBytes;
  final Duration timeout;
  final int priority;
  final bool userInitiated;
}

class ObdResponse {
  final String requestId;
  final List<int> payload;
  final String rawText;
  final Duration latency;
  final ResponseQuality quality;
}
```

规则：`rawBytes` 仅允许 profile 声明的读取请求；未来写操作不能复用 polling API；解析必须是纯函数以支持 Dart/Rust 一致性测试。

```dart
class TelemetryEvent {
  final String signalId;
  final num? value;
  final String unit;
  final DateTime timestamp;
  final SignalSource source;
  final SignalQuality quality;
  final String? rawResponse;
  final int sequence;
}
```

```dart
class NavigationState {
  final NavigationAvailability availability;
  final NavigationPhase phase;
  final Maneuver? nextManeuver;
  final Distance? distanceToNextManeuver;
  final Distance? remainingDistance;
  final Duration? remainingDuration;
  final DateTime? eta;
  final String? currentRoad;
  final String? nextRoad;
  final List<RouteStepSummary> steps;
  final GeoPoint? location;
  final double? accuracyMeters;
  final DateTime updatedAt;
  final String providerId;
}
```

## 10. 持久化模型

推荐 SQLite + Drift（或等价类型安全 ORM）：

- `adapter_devices`：指纹、传输、别名、最近连接；
- `vehicle_profiles`：原始 JSON、schema、来源、校验/启用状态；
- `dashboard_layouts`：布局 JSON、版本、主题、默认标记；
- `drive_sessions`：会话元数据、开始/结束、统计；
- `telemetry_samples`：session、signal、时间、value、unit、quality、source；
- `dtc_records`：code、status、raw、读取/清除结果；
- `audit_events`：清 DTC、权限、导入、删除与未来命令；
- `app_settings`：采样、保留、主题、隐私设置。

关键索引：`telemetry_samples(session_id,timestamp)`、`telemetry_samples(session_id,signal_id,timestamp)`、`dtc_records(session_id,code)`。

## 11. 平台要求

### 11.1 Android

- SPP：Kotlin 管理 RFCOMM socket、读写 worker、重连；
- BLE：仅匹配 profile 声明的 service/characteristic；
- USB：Android USB host 发现、授权、interface/endpoint 和 worker 传输；
- Wi-Fi：主机/端口、网络切换、超时与 keep-alive；
- 长时间采集：用户显式启动的前台服务和可见通知；
- 导航：native 侧处理 SDK 生命周期/intent，Flutter 只接收标准状态。

### 11.2 权限基线

按目标 SDK 维护权限矩阵，至少覆盖 Android 12+ 蓝牙扫描/连接、必要时的位置权限、USB host/设备授权、地图 SDK 定位/网络/隐私合规，以及通知监听的单独解释和系统授权。

### 11.3 iOS 评估

Android MVP 后审计：传输链路可访问性（特别是 Classic SPP/USB）、后台限制、地图/导航 SDK、Flutter UI/SQLite/profile 复用。不可用能力必须明确显示，不得伪装支持。

## 12. 测试规格

### 12.1 单元测试

- ELM 初始化命令序列、提示符、echo suppression；
- 分包/粘包、大小写、空响应、错误响应；
- Mode 01 RPM/车速/水温/负载等解码公式；
- profile schema、版本迁移、受限公式 AST；
- 调度、退避、unsupported 缓存和质量状态；
- Navigation provider normalization；
- 布局边界/碰撞/迁移/撤销重做；
- DTC 解析和清除审计事件。

### 12.2 模拟器与测试夹具

必须提供 `SimulatorTransport`，支持固定 transcript 或按时间生成：

- 正常启动；
- 慢响应/超时；
- 断线/重连；
- 非法响应；
- 不支持 PID；
- DTC 读取/清除；
- 导航路线变化；
- 高采样压力。

### 12.3 真机/硬件矩阵

至少记录：Android API、手机型号、横屏分辨率、Bluetooth SPP/Wi-Fi/USB 适配器、ISO 15765-4 CAN 车型/协议（设备支持时）、冷启动/怠速/行驶/断电重连、高德 SDK/目标车机版本、无导航/拒绝权限/网络切换、低电量/温升/后台限制。

### 12.4 发布门禁

- parser/decoder 分支覆盖率目标 ≥ 90%；
- 关键 use case 有集成测试；
- 无未捕获异常和已知 ANR；
- DTC clear 有二次确认/审计测试；
- 任意 CAN 写入代码不得进入 MVP release；
- 超大/恶意 profile 测试通过；
- SDK key、隐私声明、许可证清单人工检查。

## 13. 风险与缓解

| 风险 | 影响 | 缓解 |
|---|---|---|
| ELM327 克隆实现差异 | 高 | capability probe、adapter quirks、可配置 timeout、硬件 transcript |
| OBD PID 不是私有车辆数据的完整入口 | 高 | 标准 PID + profile 扩展 + 明确 unsupported |
| 高德车机版无稳定公开广播 | 高 | NavigationProvider；优先官方嵌入 SDK；外部监听仅实验性 |
| USB/蓝牙权限与手机差异 | 中 | Kotlin 原生实现、设备矩阵、清晰权限引导 |
| 高采样导致发热/耗电/拥塞 | 中 | 分层轮询、动态降采样、前台服务、可见状态 |
| 第三方组件执行任意代码 | 高 | 首版声明式 manifest；代码插件另行审核/签名/隔离 |
| 清除 DTC 被误解为修故障 | 高 | 警告、二次确认、审计、禁止自动清除 |
| CAN 写入风险 | 极高 | MVP 禁止；未来独立设计、白名单、测试台 |
| OSM 瓦片/路由授权 | 中 | 地图 provider 单独评审归因、条款与缓存 |

## 14. MVP 验收标准

1. 支持的 Android 手机上可通过 Bluetooth Classic SPP 或 Wi-Fi TCP 连接测试适配器；
2. UI 显示握手、探测、ready、断线和重连状态；
3. 模拟器和至少一类真机能持续产生 RPM、车速、水温、负载、进气温度；
4. UI 区分 good/stale/timeout/unsupported，不把错误显示为 0；
5. 用户可开始/停止行程，重启应用后查看历史；
6. 行程可导出 CSV/JSON 并明确删除；
7. profile 校验失败不会部分生效；
8. 至少 5 类组件可移动/调整/绑定并保存；
9. 可读取 DTC，清除有警告、确认和审计；
10. 导航 provider 缺失时有明确降级界面；
11. MVP 没有任意 CAN 控制帧入口；
12. 测试和硬件矩阵结果写入 release checklist。

## 15. 决策记录

- **ADR-001 Android first：** 硬件访问、前台服务、目标导航集成先在 Android 闭环；
- **ADR-002 Kotlin transport：** Android 蓝牙/USB 权限和生命周期交给 Kotlin；
- **ADR-003 Rust deferred core：** Rust 只承接稳定纯逻辑，通过 fixture 做一致性测试；
- **ADR-004 Declarative extensions：** 首版第三方组件不执行动态代码；
- **ADR-005 No CAN write in MVP：** 先闭环读/记/诊断，控制功能需要独立安全发布。

- `CUSTOM_DASHBOARD_SPEC.md`：可自定义多页面全屏网格仪表盘设计。

## 16. 外部依据与实现前复核

- Android Bluetooth permissions：<https://developer.android.com/develop/connectivity/bluetooth/bt-permissions>
- Android USB host：<https://developer.android.com/develop/connectivity/usb/host>
- 高德 Android 地图 SDK 概述：<https://lbs.amap.com/api/android-sdk/summary>
- 高德 Android Navigation SDK 入门：<https://lbs.amap.com/api/navigation-sdk-for-android/gettingstarted>
- 高德 Android 导航 SDK 更新日志：<https://lbs.amap.com/api/android-navi-sdk/changelog>

上述页面可能随 Android/SDK 版本变化；实现时把依赖版本、key、隐私合规和授权写入 release checklist。若目标是特定高德地图车机版包，必须对该包、版本和设备做实测，不把未公开广播作为正式依赖。

## 17. 多语言与本地化规格

### FR-I18N-001 首发语言与回退

应用首发支持：

- 英语：`en`，作为开发模板和最终回退语言；
- 简体中文：`zh_Hans`，作为中文用户界面；
- 默认跟随系统语言；
- 设置中允许用户选择跟随系统、English、简体中文。

使用 `Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans')` 表达简体中文；不要使用模糊的 `zh` 作为简体中文的唯一标识。具体资源和实现约束见 `docs/LOCALIZATION.md`。

### FR-I18N-002 Flutter 集成

Flutter 工程必须使用官方 `gen_l10n`、ARB 资源、`flutter_localizations` 和 `intl`：

- `l10n.yaml` 保存生成配置；
- `lib/l10n/app_en.arb` 是模板语言；
- `lib/l10n/app_zh.arb` 是中文基础 fallback；
- `lib/l10n/app_zh_Hans.arb` 是首发简体中文脚本资源；
- 生成的 `AppLocalizations` 不手工编辑；
- `MaterialApp` 配置 `locale`、`supportedLocales` 和 `localizationsDelegates`；
- `LocaleController` 负责系统/手动模式、持久化、回退和变更通知。

业务 widget 不得硬编码用户可见字符串，也不得直接读 ARB map 或 SharedPreferences。

### FR-I18N-003 区域格式化

领域层保存规范化数值、单位、时间戳和技术标识；presentation 层按 locale 格式化日期、时间、数字、百分比、距离、速度、温度、电压和持续时间。不得把已格式化字符串写入遥测数据库。

使用 ICU message 处理复数和带参数文案，禁止通过字符串拼接生成自然语言。`RPM`、`PID 0C`、`Mode 01`、DTC 编码、VIN、适配器型号和原始响应默认保持稳定，不翻译。

### FR-I18N-004 Profile/组件文案

车型 profile 和第三方声明式组件可以提供 `localizedLabels`、`localizedNames`、`localizedDescriptions`，但必须有默认文本。回退顺序为：精确 locale → language code → profile 原文 → 内置 signal catalog 文案。翻译资源不能改变权限、危险操作或 CAN 控制策略。

### FR-I18N-005 设置与运行时切换

持久化：

```text
locale.mode = system | manual
locale.language = en | zh-Hans | ...
```

切换语言必须即时更新 UI，但不能重启 OBD 连接、采集、前台服务或记录会话。非法/已移除的语言回退到系统匹配，再回退英语。

### NFR-I18N-001 本地化质量

- 核心 ARB key 在首发 locale 中完整存在；
- CI 检查未翻译消息、参数集合和生成错误；
- 中英文都通过动态字号、横屏、长文案和伪本地化测试；
- 颜色不是唯一状态表达；
- 文案变长不能遮挡关键车辆数值或安全按钮；
- 未来 RTL 支持使用逻辑起止方向，而不是固定 left/right；
- locale 不用于推断用户位置或驾驶区域。

### NFR-I18N-002 测试

至少对 `en` 和 `zh_Hans` 做首页、连接错误、DTC 清除确认、profile 导入、记录列表、设置语言选择器、数据过期/不可用/不支持状态的 widget/golden 测试。覆盖 `en-US`、`en-GB`、`zh-CN`、`zh-TW` 和未知 locale 的 resolution/fallback 测试。

### AC-I18N-001 验收

1. 新安装跟随系统语言；
2. 设置可切换跟随系统、英语和简体中文；
3. 切换无需重启连接/记录服务；
4. 核心页面没有硬编码用户可见文本；
5. 两个 locale 的 key/参数集合一致；
6. 数字、日期、时间和复数符合 locale；
7. 中英文布局无关键溢出；
8. profile/component 有确定的本地化回退；
9. 导出与原始诊断数据保留稳定技术字段；
10. CI 能发现缺失翻译。
## 2026-09-06：仪表盘实现契约修订

交互实现采用“项目管理 → 全屏运行/所见即所得编辑 → 多页面 deck”的三级结构。运行时隐藏常驻 chrome；编辑时共用同一画布，选中组件锁定分页手势，长按空白新增组件，页面条带可排序。

组件设置必须按能力分组，而不是给所有类型强行显示同一表单：导航/行程摘要没有 OBD binding 和 min/max；状态组件有阈值与三态文案；组合仪表有可扩展的 `slots` 二级编辑；普通数值/条/表/图使用绑定、范围、显隐、颜色和警报配置。任何真实 OBD、导航或 CAN 能力仍须以独立 provider/安全评审为完成条件。


## 2026-09-09：真实 OBD 审计与下一切片

未提交的 SPP/TCP/ELM 初稿已经过审计修复，并继续接通已配对设备选择、Wi-Fi 输入、权限、取消、重连及掉线状态。当前是只读前台预览，不是硬件验收完成；旧章节的“真实连接尚未开始”属于历史状态。

实现契约见 [TRANSPORT_DESIGN.md](TRANSPORT_DESIGN.md)，问题与验证见 [OBD_AUDIT_2026-09-09.md](OBD_AUDIT_2026-09-09.md)。后续按 [OBD_HARDWARE_ACCEPTANCE.md](OBD_HARDWARE_ACCEPTANCE.md) 先固定真机只读基线，再接有界批量记录/Drift session/最后一批 flush 和错误恢复，随后只读 DTC。后台服务、USB/BLE、导航、CAN 不混入本切片。
