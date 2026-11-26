# OBD Dashboard 项目梳理报告（2026-09-07）

> 依据：全部 10 份 docs 文档、README.md、pubspec.yaml、lib/ 全部 57 个 Dart 源文件、android/ 原生代码（MainActivity.kt、AndroidManifest.xml）、assets/、test/ 22 个测试文件，并实际运行 `flutter test`（79 项全部通过）复核。

---

## 一、需求总结

### 1.1 产品定位

Android 优先的手机汽车仪表盘（对标 Torque / RealDash / AndrOBD）：通过 OBD-II 适配器采集车况，提供驾驶中可快速扫读的**全屏多页面自定义仪表**，并整合行程记录、故障码诊断与导航摘要。（`docs/PROJECT_SPEC.md` §1–2，`README.md`）

### 1.2 核心功能需求

| 编号 | 需求 | 要点 | 来源 |
|---|---|---|---|
| FR-CONN-001~004 | 连接与传输抽象 | `TransportProvider` 隔离 bluetooth_spp / wifi_tcp / usb_serial / ble_gatt / simulator 五种介质；8 态连接状态机；握手+能力探测；序列化命令队列、指数退避重连、权限先解释后请求 | PROJECT_SPEC §5.1 |
| FR-OBD-001~004 | OBD 实时数据 | Mode 01 常用 PID（转速 0C/车速 0D/水温 05/负载 04/进气温度 0F/油量 2F/节气门 11/电压）；fast(5Hz)/normal(1Hz)/slow(0.1-0.2Hz)/manual 分组采样与动态降采样；每个样本带 quality（good/stale/unsupported/timeout/decodeError/outOfRange/estimated）；`SignalResolver` 多源合并 | PROJECT_SPEC §5.2 |
| FR-PROFILE-001~003 | 车型 profile | UTF-8 JSON + schema 版本；导入完整校验、原子启用、可回滚；只允许内置 decoder 与受限公式 AST，禁止 eval；兼容性自动匹配 | PROJECT_SPEC §5.3、PROFILE_SCHEMA |
| FR-LOG-001~003 | 记录/查询/导出 | DriveSession 会话；批量写入 SQLite（Drift）；空间不足停止并告警；导出 CSV/JSON/ZIP；删除与保留策略 | PROJECT_SPEC §5.4 |
| FR-DTC-001~002 | 故障码 | 读取已存/待定/永久 DTC；清除需"不等于修复"提示 + 二次确认 + 安全静止确认 + 审计事件；禁止后台/profile 触发 | PROJECT_SPEC §5.5 |
| FR-NAV-001~004 | 导航 | `NavigationProvider` 抽象；高德车机版仅在有可验证正式契约时接入；失败显示"导航源不可用"，不伪造值；OSM 地图单独评审 | PROJECT_SPEC §5.6 |
| FR-UI-001~008 | 自定义仪表盘（最重） | 14 类内置组件；逻辑正方形 cell 网格（短边目标密度 80，运行时派生行列，居中对称裁切，禁止 X/Y 独立拉伸）；所见即所得编辑器 + 确定性命令（addItem/moveItem/undo/redo…）；Preset→Deck→Page 三级结构；全屏运行时（隐藏 chrome、左右滑页、单击 HUD、长按菜单、双击返回）；内置预设不可覆盖 | PROJECT_SPEC §5.7、CUSTOM_DASHBOARD_SPEC |
| FR-I18N-001~005 | 多语言 | 首发 en + zh_Hans；跟随系统/手动切换；gen_l10n + ARB；切换不重启连接/采集/记录；技术标识（PID、DTC 码）不翻译 | PROJECT_SPEC §17、LOCALIZATION |
| — | CAN 写入/控制 | **MVP 明确不做**，另立安全发布 | PROJECT_SPEC §5.8、ADR-005 |

### 1.3 非功能性需求

| 类别 | 要点 | 来源 |
|---|---|---|
| 性能 | 中端机 60 fps；只构建当前页+相邻页；组件 RepaintBoundary；采集/解析/写库与 UI 隔离；所有队列有界 | NFR-PERF-001、CUSTOM_DASHBOARD_SPEC §10.1 |
| 可靠性 | 类型化错误；parser 覆盖分包/粘包/畸形响应；损坏数据不阻塞启动、不静默覆盖 | NFR-RELIABILITY-001 |
| 隐私 | VIN/位置/行程按敏感数据处理，默认仅本地；日志/诊断包脱敏 | NFR-PRIVACY-001 |
| 安全 | profile/组件为非特权数据；导入限 2 MiB 且完整校验；清 DTC 进不可变审计；密钥用 Keystore | NFR-SECURITY-001 |
| 驾驶 UX | 高对比、动态字号、驾驶模式锁编辑、颜色不是唯一状态表达、常亮、横屏优先 | NFR-UX-001 |
| i18n 质量 | 双语 key/参数一致、CI 查缺失翻译、伪本地化/长文本/RTL 预留测试 | NFR-I18N-001~002 |
| 发布门禁 | parser/decoder 覆盖率 ≥90%；无 ANR/无界队列；DTC 清除有审计测试；MVP 无 CAN 写入入口 | PROJECT_SPEC §12.4 |

### 1.4 明确的非目标（MVP）

厂商私有 PID/UDS、监听高德车机版非公开广播、发送 CAN 帧/控制执行器、iOS 等价能力、OSM 作为生产地图后端、下载执行第三方代码。（PROJECT_SPEC §2.2）

---

## 二、开发进度

### 2.1 总体结论（文档基线）

> "项目已经具备可继续演进的 Android-first Flutter 外壳……项目**还不是可连接真实 OBD 适配器的产品**。"
> —— `docs/AUDIT_2026-09-05.md` §1（文档体系自认的事实基线）

**实际完成度：仪表盘 UI/状态/持久化层 ≈ Phase 1 + Phase 4A-D 大部分；硬件链路（Phase 1 transport / Phase 2 OBD / Phase 3 记录闭环 / Phase 5 导航）尚未开始真实实现。**

### 2.2 已完成模块（代码验证 ✅）

| 模块 | 状态 | 代码依据 |
|---|---|---|
| 应用壳 + 路由 | ✅ go_router `StatefulShellRoute`，5 个分支 + dashboard 3 个子路由 | `lib/app/app_router.dart`、`app_shell.dart` |
| 主题 | ✅ Material 3 明暗双主题 + Fluent token | `lib/app/theme/app_theme.dart` |
| 仪表网格引擎 | ✅ GridPolicy/正方形 cell/居中对称裁切，公式与 spec §3.2 逐条一致 | `lib/domain/dashboard/grid_transform.dart`、`dashboard_preset_models.dart` |
| Preset/Deck/Page v2 模型 | ✅ 含 v1→v2 纯函数迁移（linear_bar 映射、designSpace 推导） | `dashboard_preset_models.dart` `migrateV1()` |
| 校验器 | ✅ 32 页/2048 item/深度 8/坐标≤10000/精度 0-6/设置值有限性，与落地合同数字一致 | `dashboard_preset_validator.dart`、`dashboard_settings_validator.dart` |
| 14 类组件注册表 | ✅（dtc_summary 除外，见 §2.5）含 classic_quad/audi_sport 组合模板、CustomPainter 弧表/条/趋势线/弯条 | `lib/features/dashboard/dashboard_widget_registry.dart`（1900+ 行） |
| 全屏运行时 | ✅ immersive、PageView 滑页、HUD、长按菜单、双击返回、编辑锁定分页 | `dashboard_page.dart` |
| 所见即所得编辑器 | ✅ 拖拽/缩放/撤销重做/复制/层级/锁定、按组件类型分组属性表单、组合槽位二级编辑、页面拖拽排序 | `dashboard_page_canvas.dart`、`dashboard_editor_sheets.dart`（1484 行） |
| 项目管理 | ✅ 新建/重命名/删除（二次确认）/导入（粘贴+文件选择）/导出（剪贴板） | `dashboard_presets_page.dart` |
| 持久化 | ✅ Drift schema v2 七张表；dashboard_libraries 单行信封原子存储；FIFO 串行保存队列 + 深拷贝快照 + 失败不覆盖原始数据；SharedPreferences 仅作迁移源 | `app_database.dart`、`drift_dashboard_preset_repository.dart`、`dashboard_preset_controller.dart` |
| 导入安全 | ✅ 2 MiB / 10 万节点 / 40 层预算；Android ACTION_OPEN_DOCUMENT 原生限 2 MiB、不申请存储权限 | `dashboard_preset_models.dart` `_checkJsonBudget()`、`MainActivity.kt` |
| 模拟遥测 | ✅ 确定性 Random(42) 6 信号 2Hz 流，经 provider 可替换 | `simulator_telemetry_source.dart`、`providers.dart` |
| 本地化 | ✅ en/zh/zh_Hans 三份 ARB 各 194 key 完全一致（实测）；LocaleController 串行化写入 + revision 防竞态 | `lib/l10n/*.arb`、`locale_controller.dart` |
| 权限服务 | ✅ 蓝牙 scan/connect、定位、通知统一映射；USB 留给原生；Manifest 权限基线齐全 | `permission_service.dart`、`AndroidManifest.xml` |
| 平台桥接口 | ✅ 类型化 MethodChannel 契约（transport/files）已建 | `android_transport_bridge.dart`、`dashboard_text_file_picker.dart` |
| 测试 | ✅ 22 个测试文件，**本轮实测 79 项全部通过** | `test/`（本轮 `flutter test` 输出） |

### 2.3 已建边界但未接线（骨架存在、功能未闭环）

| 项 | 现状 | 依据 |
|---|---|---|
| RecordingRepository | Drift 读写/事务批写/级联删除完整，但**无任何 UI 或服务调用**（recordings 页是静态占位，无开始/停止记录按钮） | `app_database.dart` `RecordingDatabaseRepository` vs `recordings_page.dart` |
| AndroidTransportBridge | Dart 契约 + Kotlin channel 存在，但 Kotlin 端 `discoverDevices` 返回空列表、connect/write/disconnect 为 `notImplemented()`，且 Dart 侧无 feature 调用 | `MainActivity.kt` L20-31 |
| PermissionService | 服务完整但连接页未接入（模拟器无需权限） | `providers.dart` vs `connections_page.dart` |
| audit_events 表 | 表存在、`recordAuditEvent()` 无任何调用方（DTC 清除未实现，无可审计事件产生） | `app_database.dart` L224 |
| ObdProtocolEngine / ObdRequest / ObdResponse | 纯契约定义，无实现（ELM parser 未开始） | `lib/domain/obd/obd_models.dart` |
| NavigationProvider / NavigationState | 契约 + 简化模型，无 provider 实现；导航/行程摘要组件为占位文案 | `navigation_models.dart`、registry 中 `_NavigationSummaryWidget` |

### 2.4 待办（文档声明的下一优先队列）

依 `AUDIT_2026-09-05.md` §5 与 `ROADMAP.md` "2026-09-05/09-06 优先队列"：

1. **阶段 A 稳定性收尾**：signal catalog 默认值与组件显示配置分离；自动保存队列合并评估；真机/窄屏 golden 测试。
2. **阶段 B 真实 OBD 最小闭环**：Kotlin SPP provider → Wi-Fi/USB → ELM327 transcript 固化 → Mode 01 PID 解码 → 真实采样入库 + 导出。
3. **阶段 C 诊断与导航**：只读 DTC → 带确认审计的清除；高德兼容性 POC（先验证正式契约）；之后才评估 OSM/MapLibre。
4. **阶段 D 扩展生态**：组合模板参数化、声明式第三方组件 manifest；CAN 写入与 Rust 另设决策门槛。
5. 发布前真机回归清单（新建/重命名→键盘→返回→重启、旋转、字体放大等）——文档明确"单元/widget 测试不能代替此验收"。

### 2.5 已知问题与风险

| 问题/风险 | 来源 |
|---|---|
| 保存队列串行 FIFO 无合并，连续切页/项目管理会排队写整库 | AUDIT §4.1 |
| 无 ELM 能力协商、响应超时、PID 解码、单位换算、staleness TTL——组件的"单位覆盖只是文字替换，不做换算" | AUDIT §4.2、CUSTOM_DASHBOARD_SPEC 落地合同 |
| registry style map / 第三方 schema / 模板参数无版本化校验与插件安全模型 | AUDIT §4.3 |
| 缺 golden/performance 测试；极端屏幕比例、字体放大、低端机需真机验证 | AUDIT §4.4 |
| 本轮实测：终端代理（127.0.0.1:8081）会拦截 flutter_tester 本地 WebSocket 导致 `flutter test` 全红；需去代理运行（环境问题，非代码问题） | 本轮验证记录 |
| 本轮未验证项：APK 构建、真机手工回归、真实适配器、性能压测（与文档自述一致） | AUDIT §6 |

### 2.6 本轮独立验证结果

- `flutter test`（去代理后）：**79 项全部通过** —— 文档声称的"77 项通过"仍成立且略有新增（+2）。
- ARB key 一致性：en/zh/zh_Hans 各 194 key，差集为空 —— 满足 AC-I18N-001 §5。

---

## 三、文档 vs 代码一致性分析

### 3.1 总体结论

**文档体系自校准机制良好，不存在"虚假完成"类严重不一致。** 六份规格文档顶部均有"2026-09-05 实现校准"声明，明确"未接入的 transport、导航和 CAN 能力不能视为已完成"，AUDIT 文档作为事实基线，README 也直接声明"Real OBD and external navigation integration are not yet implemented"。文档声称"已落地"的每一项都能在代码中找到对应实现；声称"未完成"的项也确实未实现。

### 3.2 发现的具体差异点（按严重度排序）

| # | 差异 | 文档侧 | 代码侧 | 评估 |
|---|---|---|---|---|
| 1 | **`dtc_summary` 组件未渲染** | FR-UI-001、CUSTOM_DASHBOARD_SPEC §4.2 将其列入"首版内置组件"；`DashboardWidgetType` 枚举含 `dtcSummary` | `DashboardWidgetRegistry.build` 的 switch **没有** `dtc_summary` 分支，会落入 `_UnknownWidget`；`DashboardWidgetCatalog.basic` 选择器也未提供 | 🟡 最实质的一处文档超前：声明为首版内置但未实现（仅落 unknown 占位，不崩溃） |
| 2 | **路由清单滞后** | ARCHITECTURE §6.1 列出 `/boot`、`/profiles`、`/recordings/:id` | 实际无 `/boot`（启动即进 `/dashboard`）、无 profiles 页、无 recordings 详情路由；多出 `/dashboard/runtime`（后者已被 CUSTOM_DASHBOARD_SPEC 落地合同确认） | 🟡 目标路由表未随落地合同更新 |
| 3 | **profile 导入校验深度** | README "Import a JSON vehicle profile with schema validation"、PROFILE_SCHEMA §4 列出十余条校验规则（id 正则、decoder allowlist、字节边界等） | `VehicleProfileImportService` 仅做 id/signals 形状检查；代码注释自认 "Minimal safe importer… Full JSON Schema validation… are next implementation slices" | 🟡 已知简化，但文档措辞（schema validation）强于实现（shape check） |
| 4 | **NavigationState 契约简化** | PROJECT_SPEC §9 契约有 14 字段（phase、eta、currentRoad、steps、location、accuracy…） | 实现仅 6 字段（available/providerId/nextManeuver/两距离/时长） | 🟢 文档已声明导航未完成，属目标契约 vs 阶段实现 |
| 5 | **连接状态机 8 态仅用 5 态** | FR-CONN-001 定义 8 态 | 枚举完整，但模拟器路径只走 disconnected/connecting/handshaking/ready/failed；discovering/degraded/reconnecting 无产生路径 | 🟢 随真实 transport 接入补齐，枚举本身已对齐 |
| 6 | **编辑器命令子集** | FR-UI-006 要求 groupItems/ungroupItems；"隐藏"也在 FR-UI-003 | `groupItems` 未实现；`updateItem` 强制 `visible: true`（隐藏不可用）。但 CUSTOM_DASHBOARD_SPEC 落地合同明确"不新增整个组件的显示/隐藏按钮" | 🟢 隐藏是有意裁剪（文档已修约）；分组属 Phase D 未完成 |
| 7 | **记录 UI 缺失但存储层完整** | MIGRATION_STATUS §5"已实现 session 创建、遥测批量插入…" | 属实，但极易让读者误以为记录功能可用；实际无入口，`RecordingRepository` 生产装配后零调用 | 🟢 AUDIT §2 有正确表述（"尚未完成真实 OBD 采集闭环和完整导出界面"） |
| 8 | **status_badge 默认文案硬编码英文** | LOCALIZATION 要求核心页面无硬编码用户可见文案 | `'OK' / 'Warning' / 'Critical'` 作为默认 settings 值（用户可覆盖），非 ARB | ⚪ 边界情形：是用户可编辑默认值而非 UI 常量，但严格按 NFR-I18N 可再打磨 |
| 9 | **测试数量 77 → 79** | AUDIT §6 记录"77 项全部通过"（2026-09-06） | 本轮实测 79 项通过 | ⚪ 文档略滞后，方向一致 |
| 10 | **v1 迁移丢弃 rowHeight** | PROFILE_SCHEMA §6.2 "rowHeight 仅作为旧版显示提示保留" | `migrateV1()` 未保留该字段 | ⚪ 无功能影响（该字段本就不参与 v2 布局），"保留"措辞与实现不符 |

### 3.3 值得肯定的一致性亮点

- ARCHITECTURE §1 明确记录了 `grid_transform.dart` 依赖 `dart:ui` 的分层例外，与实际代码吻合——罕见的"文档承认架构债"的做法。
- GridPolicy 字段、网格解析公式、导入预算数字（2 MiB/10 万节点/40 层/32 页/2048 item/深度 8/坐标 10000）在文档与代码间**逐字一致**。
- 依赖版本表（MIGRATION_STATUS §3）与 `pubspec.yaml` 完全一致，含 `drift_flutter 0.2.5` 钉版原因说明。
- CONNECTION/遥测接口契约（TransportProvider、TelemetrySample 字段）与 spec §9 逐字段一致。

### 3.4 建议

1. 补 `dtc_summary` 渲染分支或从"首版内置"清单中移出，消除文档-代码的唯一硬性缺口；
2. 更新 ARCHITECTURE §6.1 路由表为现状（/dashboard/runtime），把 /boot、/profiles 移入目标清单；
3. 在 README/MIGRATION_STATUS 中将 profile 导入措辞统一为"最小形状校验（完整 schema 校验待实现）"；
4. 顺手项：为 status_badge 默认文案接 ARB；在 README 记录 flutter_tester 需绕过代理的运行环境注意事项。
