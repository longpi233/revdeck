# Transport layer design — OBD 只读前台闭环

> 创建：2026-09-08；审计与接线修订：2026-09-09。
> 状态：SPP / Wi-Fi TCP 的代码、连接页和自动化测试已接通，**未完成真实车辆验收，不是量产能力声明**。

## 1. 边界与所有权

```text
ConnectionsPage（设备配置、权限、取消、手动重试）
  → selectedObdDeviceProvider（配置，不保存活动 socket）
  → ObdTelemetrySource（每次连接新引擎、PID 探测、轮询、质量、生命周期）
  → Elm327ProtocolEngine（只读白名单、有界串行队列、提示符分帧）
  → TransportConnection（bytes / write / close）
      SPP：Android TransportPlugin + 按 sessionId 隔离的 Method/EventChannel
      TCP：dart:io Socket / ConnectionTask
      回环：SimulatorElmConnection（标记 source=simulator）
```

- `obdTransportFactoriesProvider` 是传输工厂注入点；每个数据源拥有独立的 provider 实例，避免旧数据源取消新连接。
- `CancellableTransportProvider.cancelPendingConnect()` 可在引擎尚未创建时取消打开中的连接。DNS 尚未返回时无法取消系统解析，但迟到的连接任务/成功 socket 会被关闭，不会启动采样。
- `TelemetryLifecycleSource.events` 是应用连接状态来源，样本流只传数据，不用未处理的 stream error 代替状态机。
- `ConnectionController` 对传统 source 保留串行启停，对可取消硬件源立即 stop；generation 使旧操作不能复活连接。
- Flutter engine 拥有 Kotlin 插件实例；不使用全局 Activity/socket 单例。旋转不需要重建连接，engine detach 会清理连接与 channel。

## 2. SPP / TCP 平台契约

### SPP

- 只列出 Android **已配对**设备；要求用户先在系统设置配对，不扫描、不静默配对、不使用反射 RFCOMM 回退。
- Android 12+ 请求 `BLUETOOTH_CONNECT`；这个入口不需要 SCAN/location。旧系统权限行为以已安装 `permission_handler_android 13.0.1` 实现核对，仍须 API 级别真机回归。
- RFCOMM UUID `00001101-0000-1000-8000-00805F9B34FB`。
- 阻塞式 connect/write 在 writer executor；读取在独立线程。disconnect 从另一线程关闭 socket，不能排在 read 后面。
- connect 在进入阻塞调用前登记 socket；原生期限 10 秒，Dart 边界 12 秒。原生方法校验 transport 类型，USB/BLE 不会误用 SPP。
- 字节写入必须是 `Uint8List` → Kotlin `ByteArray`，而不是普通 Dart `List<int>`。
- `connect/write/disconnect` 均携带 `sessionId`；两个 EventChannel 的包也包含 sessionId。旧 socket 的 finally、迟到事件和旧 disconnect 不得影响新会话。
- 输入待投递 chunk 最多 32 个（每个最多 512 字节），引擎接管之前 Dart 缓冲上限 16 KiB。超限关闭，不创建无限队列。

### TCP

- 用户先加入适配器 Wi-Fi，手动输入 host / port；不扫描局域网、不修改用户网络。
- 支持 IPv4、主机名及带括号序列化的 IPv6；拒绝 URL、空白地址、非法端口，端口范围 1–65535。
- 6 秒连接期限包含 startConnect/DNS 等待。取消和超时后关闭迟到 socket，正常关闭幂等。
- 尚未实现 Android 指定 Wi-Fi Network 绑定、无互联网热点与蜂窝并存的路由保证；真机验收必须覆盖此项。

## 3. ELM 引擎契约

1. 初始化逐条执行 `ATD / ATZ / ATE0 / ATL0 / ATS0 / ATH0 / ATSP0`。ATZ 必须返回 ELM327 身份，其他设置必须明确 OK；`?`、空帧、静默、STOPPED、BUS INIT 错误都不能当成成功。
2. 只读命令白名单：上述初始化、`ATRV`、`01xx`。拒绝 CR/LF 注入、原始 CAN、ATSH/ATMA、Mode04、UDS 控制。未来 DTC 服务另行扩白名单与评审。
3. 一个活动请求，最多 32 个排队请求；响应帧最多 16 KiB。`>` 为结束符，可跨任意字节分包；无请求时丢弃主动输入。
4. 期限覆盖 write 和 response 两阶段；默认普通 PID 请求 2 秒，初始化普通 AT 3 秒、复位 6 秒。
5. **静默超时 fail-closed**：关闭该会话，失败掉剩余队列，要求重连。清空字符串缓冲无法区分迟到回复，不能宣称“清空后自动重新同步”。带提示符的 `NO DATA` 则仅是该次请求无数据，可以继续轮询。
6. 清理回显/SEARCHING/BUS INIT 成功进度，保留错误信息。ATH0 模式只接受完整十六进制且响应 service/PID 位于帧首，不从任意字符串内部搜索 hex。
7. 本切片按无头回复的第一条匹配正响应取值。**尚无 ECU 身份固定、ISO-TP 多帧重组、厂商私有 PID/UDS 或车型 profile 驱动的轮询**。带头回复明确拒绝，不能靠删除任意字符“兼容”。

## 4. 遥测与就绪判定

- ATSP0 只配置自动协议选择，不代表汽车已经回复。source 追加 `0100` 支持 PID 探测，给予 20 秒首次协议搜索期限；收到至少四个有效 bitmap 字节才进入 ready。
- 当前五个标准 PID：010C 转速、010D 车速、0105 水温、0104 负载、010F 进气温度；位图明确不支持的 PID 不发送请求，并输出 unsupported 样本。
- `ATRV` 是适配器电源端电压近似值（不是 ECU PID 电压），严格解析完整数字/单位，不会把 ELM327 版本号当电压。
- 默认快组 tick 250ms、普通组 1s、电压 5s；逐条采集、忙时跳过 tick，不承诺慢适配器一定达到该频率。
- 时间戳取响应接收后的时间，不使用整个批次开始时间冒充新鲜度。
- 停止/掉线会把所有已知正常读数标记为 stale；取消中的回复不再输出。图表历史仅收录 good + finite 数据，不能不断复制旧值伪造趋势。
- 每次重试使用新连接/新引擎；回环在生产 provider 中明确标记 simulator，不能混入真实 OBD 来源。

## 5. 本阶段交付与后续

已接通：连接方式选择、配对设备刷新、权限拒绝提示/设置入口、TCP 输入校验、取消、手动重连、技术错误详情、中英文、大字号窄屏回归。

未交付：自动重连、前台服务/后台持续采样、session 自动记录、导出、DTC 读/清、USB/BLE、真实高德监听、CAN 控制。不会在本阶段增加新的依赖或 Rust 层。

后续门禁：见 [OBD_HARDWARE_ACCEPTANCE.md](OBD_HARDWARE_ACCEPTANCE.md)。完成固定手机/适配器的只读稳定性基线后，下一代码阶段是有界记录管线和 Drift session 闭环，再做只读 DTC。不能跳过真机记录直接宣称协议通用兼容。

## 6. 验证依据

- 审计结果与测试记录：[OBD_AUDIT_2026-09-09.md](OBD_AUDIT_2026-09-09.md)。
- [Android 官方：传输蓝牙数据](https://developer.android.com/develop/connectivity/bluetooth/transfer-data)：阻塞读写与工作线程分离。
- [Android 官方：连接蓝牙设备](https://developer.android.com/develop/connectivity/bluetooth/connect-bluetooth-devices)：连接取消与 socket 生命周期。
- [ELM Electronics：ELM327 数据手册](https://www.elmelectronics.com/wp-content/uploads/2017/01/ELM327DS.pdf)：提示符、AT 初始化和协议搜索行为。

这些资料指导实现；自动化使用自有脚本夹具，不包含第三方项目代码。协议层仍需真实适配器 transcript 校验。
