# 开源依赖与组件选型建议

> **2026-09-05 实现校准：** 本文含长期目标；已实现范围、剩余缺口与本轮验证以 [项目审计](AUDIT_2026-09-05.md) 为准。未接入的 transport、导航和 CAN 能力不能视为已完成。

- **状态：** Recommendation / implementation baseline
- **检查日期：** 2026-08-29
- **适用项目：** RevDeck（obd_dashboard）Android-first Flutter

## 1. 结论先行

这个项目适合使用开源库，但不建议“所有功能都找一个 Flutter 插件解决”。最稳妥的分工是：

```text
Flutter 业务/UI/数据库/导出
    +
Kotlin Android 硬件 I/O 与前台服务
    +
Rust 纯协议/解析核心（稳定后引入）
```

推荐原则：

1. **优先使用官方 Flutter 插件或成熟基础库**：路由、数据库、权限、文件、图表；
2. **Android 硬件访问优先原生 Kotlin**：Bluetooth Classic RFCOMM、USB Host、前台服务；
3. **OBD/ELM327 核心不要直接绑定一个小众库**：可以参考现有项目，但必须保留自己的 transcript、quirks 和 decoder 测试；
4. **第三方包要审许可证、平台支持和 Flutter SDK 要求**，不能只看 pub.dev 下载量；
5. **所有依赖都通过项目自己的 provider/repository 接口接入**，方便替换、测试和处理设备差异。

## 2. 分层推荐表

### 2.1 建议直接采用

| 领域 | 推荐库/方案 | 建议 | 原因与边界 |
|---|---|---|---|
| 路由 | `go_router` | 采用 | 与当前 Spec 的多页面、深链接、ShellRoute 和嵌套路由匹配；页面路由不应继续手写 IndexedStack 状态 |
| 响应式状态 | Riverpod 3.x | 中期采用 | 适合异步状态、依赖注入、测试和 provider 生命周期；当前 scaffold 的 ChangeNotifier 可作为过渡 |
| 数据库 | `drift` + `drift_flutter` + `drift_dev` | 采用 | SQLite、类型安全查询、迁移、事务、批写入、stream 查询和 isolate/threading 能力适合行程遥测 |
| 数据模型 | `freezed` + `json_serializable` + `build_runner` | 采用 | 为领域模型、profile、layout、provider 状态生成不可变类、copyWith、联合类型和 JSON 转换 |
| Profile 校验 | `json_schema` 或自有受限 validator | 先评估 | 可用于 JSON Schema 校验；必须禁用远程 `$ref` 自动抓取，并先确认许可证和运行时安全性 |
| 权限 | `permission_handler` | 采用 | 统一 Android/iOS 权限请求、状态查询和打开系统设置；USB 设备授权仍需原生 USB 流程 |
| BLE | `flutter_reactive_ble` | 默认候选 | BSD-3-Clause，支持扫描、多设备连接、GATT 读写、通知和 MTU；只用于明确协议的 BLE 适配器 |
| 图表 | `fl_chart` | 采用 | 历史曲线、sparkline、统计图足够；RPM/水温仪表弧线仍建议 CustomPainter |
| 文件导入 | `file_picker` | 采用 | profile、layout、导入日志和导出选择 |
| 导出分享 | `share_plus` | 采用 | 通过 Android share intent / iOS share sheet 分享 CSV/JSON/ZIP |
| ZIP | `archive` | 采用 | 生成带元数据、CSV、profile 摘要的诊断/行程 ZIP |
| CSV | `csv` | 采用 | CSV 编解码与流式处理；导出时明确 UTF-8、行尾和 Excel 兼容策略 |
| 应用目录 | `path_provider` | 采用 | 数据库、临时导出、缓存和应用文档目录 |
| 简单偏好 | `shared_preferences` | 采用 | 只存主题、locale、采样开关等非关键小配置；优先 `SharedPreferencesAsync` 或 `WithCache`，不用旧的 legacy API |
| 日志 | `logging` | 采用 | 统一 logger、级别和日志流；另写 redacting sink，不能把原始 VIN/token/GPS 直接写入日志 |

### 2.2 建议原生实现，不依赖 Flutter 硬件插件

| 能力 | 推荐实现 | 不建议的做法 |
|---|---|---|
| Bluetooth Classic SPP | Kotlin `BluetoothSocket` + RFCOMM + worker/Coroutine + Pigeon/typed bridge | 不把 `flutter_bluetooth_serial_plus` 作为核心生产依赖；其当前 pub.dev 元信息显示为 Android-only、unverified uploader，且功能定位仍较基础 |
| USB Serial | Kotlin + `usb-serial-for-android` | 不把串口库直接暴露给 feature；要在 native adapter 后统一成 raw byte stream |
| Wi-Fi TCP | Dart `dart:io` 的 `Socket`/`RawSocket` 或 Kotlin socket | 不为一个简单 TCP 字节流再引入重量级网络插件 |
| Android 前台采集服务 | Kotlin 原生 Foreground Service + Flutter bridge | 不把 WorkManager 当作高频实时采集机制 |
| Android 运行时/USB 授权 | Kotlin 原生 | `permission_handler` 不能替代 USB 设备授权、interface/endpoint 选择和热插拔处理 |
| ELM327 行解析 | 自有纯 Dart/Rust parser | 不把 transport、ELM echo/prompt 处理和 PID decoder 混在 UI 或第三方插件中 |
| 高德车机版监听 | 官方 SDK/公开契约的 native adapter | 不依赖非公开广播、AccessibilityService 或通知文本抓取作为核心能力 |

### 2.3 后续再引入

| 能力 | 推荐库/方案 | 引入条件 |
|---|---|---|
| Rust FFI | `flutter_rust_bridge` | Dart/Rust fixture parity 完成、协议 transcript 稳定、FFI 生成链进入 CI 后 |
| 更复杂流处理 | `rxdart` | 需要 combineLatest、buffer、throttle、window、replay 等操作时再引入；普通 Dart Stream 足够时不要增加抽象层 |
| 屏幕常亮 | `wakelock_plus` 或小型原生 bridge | 先升级 Flutter/Dart 或确认当前版本兼容；只在驾驶 dashboard 可见时启用 |
| 安全密钥 | `flutter_secure_storage` | 需要保存地图 token、账号凭据或签名材料时引入；不能用它存遥测数据库 |
| OSM/详细地图 | `maplibre_gl` | 导航 provider、瓦片来源、离线包、归因和路由服务决定后再引入 |
| OBD Rust 库 | `obd2-rs`、`obd2-core`、`libautomotive` 等 | 先做小型 spike 和真实硬件 transcript 对照；不满足稳定性/Android 构建/许可证条件就继续自研核心 |

## 3. 重点模块的选型理由

### 3.1 状态管理：Riverpod，但不要现在强行迁移全部代码

项目最终会同时存在：

- 连接状态；
- 适配器能力；
- 采样调度状态；
- 遥测快照；
- 记录会话；
- profile 导入状态；
- DTC 读取/清除状态；
- 导航 provider 状态；
- 语言/主题/驾驶模式。

Riverpod 的价值是把这些依赖和异步状态从 widget 中拆出来，并便于为 simulator、real transport 和测试 fixture 替换实现。当前 scaffold 使用 `InheritedWidget`/`ChangeNotifier` 是可接受的过渡，不改变 domain contracts；后续可以先迁移 `AppDependencies`，再逐个迁移 feature。

建议不要同时再加入 Bloc、GetX、Provider 等第二套状态体系。

### 3.2 数据库：Drift 是最匹配当前 Spec 的选择

遥测不是简单 key-value：需要 session、signal、timestamp、quality、source、批量写入、聚合查询、迁移和导出。Drift 建立在 SQLite 之上，能提供类型安全表/查询、事务、迁移、批量更新、复杂查询和 reactive stream。`drift_flutter` 可以减少 Flutter 项目的数据库打开配置。

建议：

- `drive_sessions`、`telemetry_samples`、`dtc_records` 等表用 Drift；
- raw response 单独可选列/表，并由设置控制；
- 用 transaction 批量提交样本；
- 为 `session_id + timestamp`、`session_id + signal_id + timestamp` 建索引；
- 不把 dashboard JSON、profile JSON 直接散落在 SharedPreferences；
- 数据库层独立于 widget 和 transport。

不要采用已经过时的 `sqlite3_flutter_libs` 作为新项目的主动依赖；当前包页面明确提示其已不再使用，sqlite3 3.x 应按 Drift 当前文档配置。

### 3.3 序列化：Freezed + json_serializable

本项目有大量版本化契约：

- `TransportEvent`；
- `AdapterCapabilities`；
- `TelemetrySample`；
- `NavigationState`；
- `DashboardLayout`；
- `VehicleProfile`；
- `DiagnosticTroubleCode`；
- 错误和审计事件。

Freezed 适合不可变数据类和 sealed union；json_serializable 适合 profile/layout/export DTO。建议将可持久化 DTO 与纯领域实体分开，避免数据库 schema、外部 JSON 和 UI view model 三者强耦合。

推荐生成命令：

```text
dart run build_runner build --delete-conflicting-outputs
```

生成的 `.g.dart`、`.freezed.dart` 不手工编辑；CI 加入生成后工作区无差异检查。

### 3.4 Bluetooth Classic：原生 Kotlin 优于 Flutter 插件

ELM327 蓝牙设备常见的是 Bluetooth Classic SPP/RFCOMM，而不是 BLE。Android 官方 `BluetoothSocket` 直接提供 RFCOMM socket、输入流和输出流；RFCOMM 就是 Android Bluetooth API 中最常见的串行连接路径。

建议实现：

```text
BluetoothDevice
  -> BluetoothSocket.createRfcommSocketToServiceRecord(UUID)
  -> InputStream / OutputStream
  -> SerialByteTransport
  -> ELM Protocol Engine
```

实现要求：

- 所有 socket I/O 在 worker/Coroutine；
- 连接、读取、写入、关闭由一个 owner 管理；
- Android 12+ `BLUETOOTH_CONNECT/SCAN` 权限由权限状态机管理；
- 记录设备地址/名称，但避免把完整设备信息写入普通日志；
- 断线时先关闭旧 socket，再建立新 socket；
- 以 raw bytes 交给共享协议层。

`flutter_bluetooth_serial_plus` 可以用于快速原型或串口终端实验，但当前规模、维护者验证度和生产边界不足以替代本项目的 Kotlin transport adapter。

### 3.5 BLE：默认选 flutter_reactive_ble，但注意 ELM 克隆兼容性

BLE provider 适合处理：

- service/characteristic discovery；
- read/write/notify；
- 多设备连接；
- MTU；
- Android/iOS capability 差异。

`flutter_reactive_ble` 的 API 与 BSD-3-Clause 许可证比较适合开放项目和未来 iOS 评估。具体 ELM BLE 克隆往往使用自定义 UART characteristic，因此必须由 adapter profile 声明 service UUID、write characteristic、notify characteristic 和 framing 规则。

`flutter_blue_plus` 也很成熟、功能丰富并支持 mocking，但其当前包页声明商业使用需要额外商业许可证。因此：

- 个人/非营利/教育项目可以先做许可证确认；
- 计划商业发布时，默认使用 `flutter_reactive_ble` 或直接实现原生 BLE adapter；
- 无论选哪个库，不能让 UI 直接依赖插件类型。

### 3.6 USB：使用 Android 原生库 `usb-serial-for-android`

USB 适配器的难点不是“读一个 stream”，而是：

- USB host 能力；
- 用户设备授权；
- VID/PID 和 driver；
- interface/endpoint；
- 热插拔；
- 工作线程；
- 释放 connection/interface。

`usb-serial-for-android` 是 Android 端成熟的开源 driver library，覆盖 FTDI、PL2303、CP210x、CH340/CH341、CDC/ACM 等常见串口设备，并输出 raw serial port。建议在 `android/` 作为原生依赖，经 Pigeon/typed bridge 只输出：

```text
UsbDeviceDescriptor
UsbPermissionState
UsbSerialTransportEvent
ByteStream
```

Flutter 侧保持与蓝牙/Wi-Fi 完全相同的 `TransportProvider`。

### 3.7 Wi-Fi TCP：不需要第三方 Flutter 网络库

Wi-Fi ELM 设备通常是一个用户配置的 IP/端口 TCP 服务。使用 Dart `Socket`/`RawSocket` 已足以实现：

- connect timeout；
- read/write timeout；
- keep-alive；
- network change handling；
- bounded byte buffer。

如果未来要访问 profile 仓库、在线更新或路由服务，再为 HTTP API 采用 `dio`；不要让 Dio 参与车辆实时链路。车辆链路和互联网 HTTP 的错误、重试和安全模型不同。

### 3.8 OBD-II/ELM327：现有库更适合参考和 spike

目前可以看到几类可参考项目：

- Flutter OBD2 类项目：提供 J1979/ELM327/BLE/Mode 01 的现代分层实现，但通常仍处于 stabilization/real-world validation 阶段，且不覆盖 UDS/厂商协议；
- `obd-java-api`：历史资料和命令模型有参考价值，但项目作者已声明告别维护，不适合作为新产品底座；
- Rust OBD crates：可以帮助评估 J1979、ELM protocol、ISO-TP/UDS 的拆分方式，但 Android/Flutter FFI、真实适配器 quirks、许可证和 API 稳定性仍需项目自己验证。

因此本项目应保持：

```text
Transport
  -> ELM line/frame normalizer
  -> OBD service/session
  -> Capability probe
  -> Decoder registry
  -> Telemetry resolver
```

建议先自己实现并测试这些最小能力：

- ATZ/ATE0/ATL0/ATS0/ATH0/ATSP0 等初始化变体；
- 回显、提示符、空响应、NO DATA、BUS INIT、ERROR；
- Mode 01 PID 00/01/04/05/0C/0D/0F/11/2F；
- Mode 03/07/0A DTC；
- ISO 15765-4 CAN 11/29-bit 常见响应；
- 超时、断线、重连、重复响应和克隆设备 quirks。

成熟 transcript suite 后，再尝试将纯 parser/decoder 迁移到 Rust。

### 3.9 Profile 校验：JSON Schema 库要限制使用方式

`json_schema` 可以验证已经解析的 Dart JSON，也支持 `$ref`，但本项目不能让用户导入的 profile 触发远程 schema 抓取。建议：

- schema 文件随 app 打包或从签名仓库获得；
- 只允许本地 `$ref`；
- 拒绝 URL、脚本、未知 decoder 和任意二进制资源；
- 在 schema 验证后继续执行业务级安全校验；
- 记录 schema/version/import report；
- 在锁定依赖前单独检查许可证元数据。

如果运行时 schema 库的许可证或行为不满足产品要求，可以保留 JSON Schema 作为开发工具，在 app 内实现针对本项目 profile v1 的小型、明确 allowlist validator。

### 3.10 日志、导出和诊断包

推荐组合：

```text
logging
  -> RedactingLogSink
  -> in-memory ring buffer
  -> optional local diagnostic export

Drift samples
  -> csv encoder
  -> archive ZIP
  -> path_provider temp file
  -> share_plus
```

`file_picker` 用于导入 profile/布局；不要把用户选择的路径直接当作可信路径，导入后复制到应用管理目录并重新命名。

CSV 导出必须保留稳定技术字段，例如 `timestamp`, `signal_id`, `value`, `unit`, `quality`, `source`；本地化显示名可以作为附加列或元数据，不能替换稳定字段。

### 3.11 Dashboard UI：图表库 + 自绘仪表

`fl_chart` 适合：

- 行程历史 line chart；
- RPM/水温/电压曲线；
- 统计 bar chart；
- 采样质量分布。

不建议用通用 chart library 绘制核心驾驶仪表的所有内容。以下组件建议自绘：

- arc gauge；
- redline zone；
- warning glow；
- sparkline；
- navigation maneuver icon；
- quality/stale badge。

这样可以控制驾驶场景下的帧率、文字布局、Material 3/Fluent token 和动态字号。

### 3.12 屏幕常亮与后台记录

屏幕常亮和后台持续采集是两个问题：

- `wakelock_plus` 只解决屏幕 wakelock，不等于让采集服务存活；
- 后台采集需要 Android Foreground Service、通知和正确的 foreground service type；
- WorkManager 适合延迟/周期任务，不适合 5 Hz OBD polling。

当前工程是 Flutter 3.35.3/Dart 3.9.2，而当前 `flutter_foreground_task` 和 `wakelock_plus` 页面列出的新版本要求更高的 Flutter/Dart/Gradle/Kotlin 组合。因此当前阶段建议先用原生 Kotlin service/`FLAG_KEEP_SCREEN_ON` 或留出 bridge，不要为了一个插件被迫升级整个 Android 构建链。升级 Flutter 后再重新评估。

### 3.13 Rust：flutter_rust_bridge 只负责桥，不负责架构

`flutter_rust_bridge` 适合生成 Dart/Rust 类型与调用胶水，但它不能替代：

- domain contract；
- transcript fixture；
- cancellation；
- bounded input；
- error taxonomy；
- Android transport owner。

推荐 Rust crate 边界：

```text
rust/
├─ obd_protocol/       # ELM frame normalization, service parsing
├─ obd_decoder/        # pure PID/DTC decoder
├─ formula_ast/        # restricted expression evaluator
└─ replay/             # deterministic transcript/log replay
```

不要让 Rust 直接持有 Android `BluetoothSocket` 或 Flutter widget；平台 I/O 留在 Kotlin，Rust 只接收有限大小的字节/结构化输入。

### 3.14 OSM/MapLibre：作为独立 feature provider

`maplibre_gl` 是 OSM/MapLibre 路线的优先候选，适合 MVT、PMTiles、GeoJSON、样式和离线区域。它是 platform view，Flutter widget 应通过 `Stack` 叠加，而不是试图把 Flutter widget 插入地图图层。

建议先实现：

```text
NavigationState -> NavigationSummaryWidget
```

后实现：

```text
NavigationState + GeoJSON/route geometry -> MapLibreMap
```

不要让地图 SDK 的 route/camera/layer 类型泄漏进核心 domain。瓦片服务、路由服务、离线包、归因和缓存政策必须单独评审。

## 4. 推荐的首批依赖组合

### 4.1 第一批（可以开始迁移）

```yaml
dependencies:
  go_router: <pinned-version>
  drift: <pinned-version>
  drift_flutter: <pinned-version>
  freezed_annotation: <pinned-version>
  json_annotation: <pinned-version>
  json_schema: <pinned-version>
  permission_handler: <pinned-version>
  flutter_reactive_ble: <pinned-version>
  fl_chart: <pinned-version>
  file_picker: <pinned-version>
  path_provider: <pinned-version>
  shared_preferences: <pinned-version>
  share_plus: <pinned-version>
  archive: <pinned-version>
  csv: <pinned-version>
  logging: <pinned-version>

  # Add only when profile import UI is implemented.
  # flutter_secure_storage: <pinned-version>

dev_dependencies:
  build_runner: <pinned-version>
  drift_dev: <pinned-version>
  freezed: <pinned-version>
  json_serializable: <pinned-version>
```

实际版本应由当前 Flutter/Dart SDK、Android Gradle Plugin 和许可证审查共同决定，不要无条件复制本文的版本号。

### 4.2 Native Android dependencies

```text
Kotlin standard library / coroutines
Android BluetoothSocket RFCOMM
Android UsbManager
usb-serial-for-android
Pigeon-generated Flutter bridge
Android Foreground Service
```

### 4.3 暂不加入

```text
flutter_bluetooth_serial_plus   # 仅原型，不作为生产核心
flutter_blue_plus               # 商业许可证需要单独确认
flutter_foreground_task         # 当前 Flutter/Dart/Gradle 版本可能不匹配
wakelock_plus                   # 当前 Flutter/Dart/Gradle 版本可能不匹配
sqlite3_flutter_libs            # 已过时的主动依赖
大型 OBD Flutter SDK             # 先做 spike/transcript parity
MapLibre                         # 地图 provider 独立阶段
Rust FFI                         # 协议 fixture 稳定后
```

## 5. 依赖治理规则

每一个新增依赖都要在 PR 中填写：

```text
package:
version:
license:
source/repository:
platforms:
minimum Flutter/Dart/Android:
transitive native dependencies:
security/privacy impact:
replacement plan:
```

CI 建议增加：

- `dart pub deps --style=compact` 快照；
- 许可证清单生成；
- 依赖漏洞扫描；
- `dart analyze`；
- `dart run build_runner build --delete-conflicting-outputs` 后无 diff；
- Android release/proguard 构建；
- simulator transcript、parser golden 和硬件集成测试。

## 6. 迁移顺序

1. `go_router`：替换手写页面索引和路由；
2. `shared_preferences`：替换当前自定义 locale MethodChannel store，使用 Async/WithCache API；
3. `freezed/json_serializable`：先迁移 profile/layout DTO，再迁移领域实体；
4. `drift`：建立数据库和 session/sample 批写入；
5. `permission_handler`：统一蓝牙/定位/通知权限说明；USB 仍保留 Kotlin；
6. `flutter_reactive_ble`：增加 BLE provider，不影响 SPP/Wi-Fi；
7. `usb-serial-for-android`：实现原生 USB provider；
8. `fl_chart`：实现历史图表和回放；
9. `share_plus/archive/csv/file_picker`：完成导入/导出/分享；
10. Riverpod：当 feature provider 数量增加后迁移状态层；
11. Rust bridge：协议纯逻辑通过 fixture parity 后再迁移；
12. MapLibre：导航 provider 和地图授权/数据源确定后再实现。

## 7.1 已落地版本（2026-08-29）

第一阶段已在当前 Flutter 3.35.3 / Dart 3.9.2 工具链上完成并锁定：

```yaml
drift: 2.28.0
drift_flutter: 0.2.5
flutter_riverpod: 2.6.1
freezed_annotation: 2.4.4
go_router: 16.3.0
json_annotation: 4.9.0
logging: 1.3.0
permission_handler: 12.0.3
shared_preferences: 2.5.5

build_runner: 2.5.4
drift_dev: 2.28.0
freezed: 2.5.8
json_serializable: 6.9.5
```

`drift_flutter` 暂时精确固定为 `0.2.5`，避免 `0.2.7` 使用当前 Drift 2.28.0 不具备的 native API。后续升级必须同步验证 `drift`、`drift_flutter` 和 `drift_dev` 三者的版本约束。

本轮已完成 `go_router`、`shared_preferences`、Freezed/json_serializable、Drift、permission_handler 和 Riverpod 的基础迁移；BLE、USB serial、图表/导出、Rust 和 MapLibre 仍按第 6 节顺序推进。
## 7. 选型决策摘要

- **采用成熟通用库，拒绝全家桶。**
- **硬件 I/O 原生化，领域接口 Flutter 化。**
- **标准 OBD parser 自有实现，第三方 OBD 库作为参考/spike。**
- **商用许可证未知或不友好的库不作为默认依赖。**
- **过时库不因下载量高而继续使用。**
- **版本锁定、许可证清单、transcript parity 和硬件矩阵比“能跑起来”更重要。**

## Custom dashboard rendering decision

自定义仪表盘的第一版不依赖大型 dashboard builder 或运行时代码插件。推荐组合：

- Flutter `CustomPainter`：圆弧/半圆指针、横向/纵向条、刻度和轻量 sparkline 的几何绘制；
- Flutter widgets + Semantics：数字、标签、状态、属性面板和无障碍语义；
- `go_router` / Riverpod：运行时、编辑器和预设页面状态；
- Freezed/json_serializable：Dashboard Deck v2、组件设置和第三方 manifest 的声明式模型；
- Drift：preset、草稿、页面和历史数据的持久化边界。

`fl_chart` 可以在后续历史回放/复杂趋势图阶段加入，但不是圆表、半圆表和进度条的基础依赖。避免使用仅提供固定 widget 集合的第三方 dashboard builder，以保留自适应正方形 cell 网格、复合组件、声明式扩展和页面迁移的控制权。

第三方组件首版只允许 primitive/composite 声明式描述；不因“插件化”引入动态执行代码、文件系统、网络或车辆控制权限。