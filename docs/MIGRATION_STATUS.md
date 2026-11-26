# Migration status

本文件记录本次架构迁移的可复现状态。适用日期：2026 年 9 月 5 日。早期迁移历史保留，当前审计见 `AUDIT_2026-09-05.md`。

## 1. Git 安全基线

迁移前已在本地初始化 Git 仓库，并将原始 Flutter scaffold 完整提交为：

```text
abd434b chore: initialize OBD dashboard scaffold
```

后续迁移均在该基线之上进行，未执行破坏性 reset 或覆盖式回滚。

## 2. 已完成的迁移顺序

| 顺序 | 模块 | 状态 | 结果 |
|---|---|---|---|
| 1 | `go_router` | 已完成 | 使用 `StatefulShellRoute.indexedStack`，支持 `/dashboard`、`/connections`、`/diagnostics`、`/recordings`、`/settings` 和 `/dashboard/editor` |
| 2 | `shared_preferences` | 已完成 | `LocalePreferenceStore` 改为官方 `SharedPreferencesAsync`，无插件环境有内存 fallback |
| 3 | `Freezed/json_serializable` | 已完成 | 布局、遥测、导航、DTC、驾驶记录模型支持不可变对象和 JSON 编解码 |
| 4 | `Drift` | 已完成基础层 | 建立 schema v2、session/sample 事务批写入、DTC/profile/layout/audit 表和驾驶记录仓储 |
| 5 | `permission_handler` | 已完成边界 | 统一蓝牙 scan/connect、定位、通知权限映射；USB 授权仍由 Android `UsbManager` 负责 |
| 6 | Riverpod | 已完成第一阶段 | `ProviderScope`、模拟遥测、连接控制器、LocaleController、数据库、权限和记录仓储进入 provider graph |
| 7 | Android transport bridge | 已完成接口 | 使用类型化 `MethodChannel` 边界；真实 RFCOMM/USB I/O 尚未接入 |

## 3. 当前依赖版本

已在 `pubspec.yaml` 和 `pubspec.lock` 中固定经过当前 Flutter/Dart 工具链验证的版本：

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

`drift_flutter` 使用精确版本 `0.2.5`，因为当前 Flutter/Dart 3.9.2 工具链下，较新的 `0.2.7` 会调用 Drift 2.28 尚不存在的 native API。

## 4. 当前架构

```text
main.dart
  -> ProviderScope
  -> ObdDashboardApp
     -> MaterialApp.router
        -> go_router StatefulShellRoute
           -> feature pages

Provider graph
  telemetrySourceProvider -> SimulatorTelemetrySource
  connectionControllerProvider -> ConnectionController
  telemetryControllerProvider -> TelemetryController
  localeControllerProvider -> LocaleController
  databaseProvider -> AppDatabase (Drift)
  recordingRepositoryProvider -> RecordingDatabaseRepository
  permissionServiceProvider -> PermissionService

Android bridge
  feature/repository
       -> AndroidTransportBridge
          -> MethodChannelAndroidTransportBridge
             -> Kotlin transport channel
```

页面不再直接依赖 `MethodChannel`、SQLite 或权限插件；这些能力只能通过 provider、repository 或 domain contract 注入。

## 5. Drift schema v2

当前数据库文件为 `lib/data/database/app_database.dart`，包括：

- `drive_sessions`：驾驶会话、开始/结束时间、样本计数；
- `telemetry_samples`：标准化信号值、单位、质量、来源、序列号和原始响应；
- `dtc_records`：故障码和读取上下文；
- `vehicle_profiles`：导入车型 profile 的版本化 JSON；
- `dashboard_layouts`：保留的布局表，目前不作为项目库主存储；
- `dashboard_libraries`：完整项目库与 active project 的版本化 JSON，原子存储；
- `audit_events`：清码、导入、权限和迁移等可审计事件。

当前已实现 session 创建、遥测批量插入、结束会话、会话列表和级联删除；DTC/profile/layout 的更高层 repository 仍按后续 feature slice 接入。

## 6. 平台边界和暂缓项

已保留但未伪装成“已实现”的边界：

- Bluetooth Classic SPP：下一步在 Kotlin 使用 `BluetoothSocket` 实现；
- USB serial：下一步在 Kotlin 使用 `UsbManager` 和 `usb-serial-for-android` 实现；
- Wi-Fi TCP：应使用 Dart `dart:io` provider；
- ELM/OBD parser：继续保持自研、byte-oriented，并先以 transcript fixture 固化行为；
- 高德车机版导航监听：需要在目标 Android 设备和版本上验证正式 SDK/广播契约；
- DTC 清除、CAN 写入：保留安全策略和审计边界，未开放真实控制；
- Rust：等 parser fixture parity 稳定后再引入 `flutter_rust_bridge`；
- OSM/MapLibre：等导航 provider 与瓦片/离线/归因政策确定后再加入。

## 7. 验证记录

已执行并通过：

```text
dart format lib test
flutter analyze
flutter test
flutter pub run build_runner build --delete-conflicting-outputs
```

当前测试覆盖：

- locale resolution；
- SharedPreferences 无插件环境 fallback；
- profile importer；
- simulator 信号目录；
- Drift session/sample 批量写入和删除；
- dashboard shell widget smoke test。

## 8. 后续提交建议

建议保持小步提交：

```text
refactor: migrate navigation and app bootstrap
refactor: migrate locale persistence
refactor: add typed domain serialization
feat: add drift database and recording repository
refactor: introduce permission service
feat: implement android bluetooth spp provider
feat: implement android usb serial provider
feat: add obd transcript fixtures
```
## 2026-09-05 追加迁移

生产仪表库从 SharedPreferences 切到 Drift `dashboard_libraries`，数据库从 1 升到 2。旧 `dashboard.library.v3`/`dashboard.preset.v2` 保留为迁移来源；新表存在后不再读取旧值。损坏数据禁止自动删除或 demo 回退覆盖。现有本地 Git 基线为 `7794391`，本轮修改在其上继续，没有执行 reset 或删除用户项目。

新增自动化覆盖：延迟保存及错误重试、保存中编辑、dispose 后完成、无效库拒绝修改、旧数据迁移/保留、v1 数据库升级保留会话、样本计数更新失败回滚、非法设置、有限数值和实际绘图区尺寸、连接/语言竞态、系统返回与页面恢复。

## 2026-09-09：真实 OBD 审计与下一切片

未提交的 SPP/TCP/ELM 初稿已经过审计修复，并继续接通已配对设备选择、Wi-Fi 输入、权限、取消、重连及掉线状态。当前是只读前台预览，不是硬件验收完成；旧章节的“真实连接尚未开始”属于历史状态。

实现契约见 [TRANSPORT_DESIGN.md](TRANSPORT_DESIGN.md)，问题与验证见 [OBD_AUDIT_2026-09-09.md](OBD_AUDIT_2026-09-09.md)。后续按 [OBD_HARDWARE_ACCEPTANCE.md](OBD_HARDWARE_ACCEPTANCE.md) 先固定真机只读基线，再接有界批量记录/Drift session/最后一批 flush 和错误恢复，随后只读 DTC。后台服务、USB/BLE、导航、CAN 不混入本切片。
