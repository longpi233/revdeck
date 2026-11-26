# 可自定义多页面全屏仪表盘规格（Custom Dashboard Spec）

> **2026-09-05 实现校准：** 本文含长期目标；已实现范围、剩余缺口与本轮验证以 [项目审计](AUDIT_2026-09-05.md) 为准。未接入的 transport、导航和 CAN 能力不能视为已完成。

- **状态：** Draft / architecture-ready
- **版本：** 0.2.0
- **日期：** 2026-08-29
- **适用平台：** Android first；iOS 后续按全屏系统 UI、手势和硬件能力单独评估
- **关联文档：** `PROJECT_SPEC.md`、`ARCHITECTURE.md`、`PROFILE_SCHEMA.md`、`ROADMAP.md`

## 1. 目的

本规格定义类似 Torque、RealDash 的用户自定义仪表盘能力：用户可以把整个屏幕当作一块驾驶画布，在逻辑网格上自由组合多个仪表组件，配置每个组件的数据、单位、范围、颜色和显示样式，保存为多个可切换的仪表页面与布局预设。

本规格解决当前基础版本中“只显示固定 TelemetryCard”的不足，目标不是增加更多固定卡片，而是建立一个可扩展的 **Dashboard Deck + Widget Registry + Grid Renderer + Editor** 系统。

核心原则：

1. **运行时优先全屏。** 正常驾驶时隐藏 AppBar、底部导航和编辑控件，把可用屏幕全部交给仪表；
2. **逻辑网格而非像素布局。** 布局文件只保存网格坐标和组件配置，不保存绝对像素；
3. **正方形 cell 优先。** 默认只规定短边目标密度约为 `80` 个正方形 cell；实际 `columns` / `rows` 由设备 viewport 和网格策略运行时派生，`80 × 40` 不是固定运行时尺寸；
4. **组件声明式。** 内置组件和第三方组件都通过稳定类型、输入槽位、设置 schema 和渲染能力描述；
5. **组合优先。** 复杂仪表由多个子组件组成，而不是为每一种外观单独硬编码一个页面；
6. **数据与视觉解耦。** 组件只消费 `WidgetContext`，不直接访问 OBD transport、数据库、MethodChannel 或导航 SDK；
7. **驾驶安全默认保守。** 驾驶模式锁定编辑和危险操作；长按/明确操作只负责进入编辑，不会绕过安全策略；
8. **为第三方留出扩展位，但首版不执行任意代码。** 第三方以声明式组件包为主，动态 Dart/native 插件另行评审。

## 2. 目标用户体验

### 2.1 运行时默认状态

打开仪表盘后进入 `DashboardRuntimeScreen`：

- 全屏显示当前仪表页面；
- 不显示 AppBar、底部导航、抽屉或常驻设置面板；
- 车辆连接状态、数据质量和页面提示以低干扰的短暂 overlay 表示；
- 页面背景、颜色、字体和组件布局由当前预设决定；
- 组件数据持续由遥测/导航快照更新，不因页面切换而停止采集。

Android 侧优先采用 edge-to-edge + immersive system UI 策略，但必须保留系统级返回/退出路径，不能把用户锁死在全屏页面中。状态栏、导航栏是否临时显示由平台策略和用户设置决定，不写入仪表布局本身。

### 2.2 运行时手势与控制

推荐交互契约：

| 操作 | 默认行为 | 说明 |
|---|---|---|
| 左滑 | 切换到上一仪表页 | 到边界时不循环，或由用户设置为循环 |
| 右滑 | 切换到下一仪表页 | 切页动画短且可关闭 |
| 单击空白区域 | 显示短暂 HUD | 显示当前页名、页码、连接/质量状态，约数秒后自动隐藏 |
| 长按空白区域 | 显示运行时操作菜单 | 进入编辑、切换预设、锁定页面、退出全屏等 |
| 长按组件 | 显示组件上下文菜单 | 仅在编辑解锁且车辆安全静止时可编辑 |
| 系统返回 | 退出全屏或返回上一层 | 不能由布局组件拦截后失去退出能力 |

默认不使用常驻底部导航。设置、连接和诊断等传统页面仍保留在应用外壳中，但从全屏仪表的 HUD 或长按菜单进入。

### 2.3 多页面仪表 Deck

一个用户预设不是单个 layout，而是一个 `DashboardDeck`：

```text
DashboardDeck
├─ Page: Driving
├─ Page: Night
├─ Page: Track
└─ Page: Diagnostics
```

每一页有独立的组件列表、背景和可选页面设置。运行时通过水平分页容器切换页面：

- 页面切换只切换渲染内容，不断开 OBD、导航或记录服务；
- 默认保留当前页 ID；重启后恢复最近一次激活页；
- 页面数量建议上限为 12，防止编辑和预加载失控；
- 相邻页面可预加载，远端页面按需构建；
- 页面指示器默认隐藏，仅在单击 HUD 时显示；
- 可选择是否允许循环切换；默认不循环，避免滑动方向感丢失。

## 3. 逻辑网格和自适应布局

### 3.1 网格模型与策略

仪表盘使用二维整数 cell 坐标放置组件，但**运行时网格的行列数不再固定**。必须先确定正方形 cell 的实际逻辑尺寸，再根据 viewport 推导可见的 `columns` / `rows`。

`GridPolicy` 至少包含以下字段：

| 字段 | 含义 | 默认/约束 |
|---|---|---|
| `sizingMode` | cell 尺寸策略 | `adaptive_target_density` 或 `fixed_logical_cell` |
| `targetShortAxisCells` | 短边目标 cell 数，仅用于自适应计算 | 默认 `80`；这是目标密度，不是固定网格尺寸 |
| `cellSizeDp` | 固定逻辑 cell 边长，仅在 fixed 模式使用 | 例如 `6`、`8`、`10`、`12` dp |
| `minCellSizeDp` / `maxCellSizeDp` | 对极端屏幕和可用空间的保护 | 可选，必须满足 `min <= max` |
| `cellShape` | cell 形状 | 只能是 `square`，是硬约束 |
| `centering` | 网格居中和边缘处理方式 | 只能是 `symmetric_clip` |
| `gap` | 相邻 cell 之间的间距 | 默认 `0`；间距在 X/Y 方向必须一致 |

`columns` / `rows` 是运行时派生值，不应被当作设备无关的固定配置。布局文件保存 `GridPolicy` 与组件的逻辑设计坐标；如需保存编辑参考范围，应使用 `designSpace.columns` / `designSpace.rows`，但这两个字段只是坐标域元数据，不能被解释为当前设备的物理列数/行数。

### 3.2 正方形 cell 尺寸与居中裁切

先从系统 inset、刘海/挖孔和应用安全区中得到可用 viewport `W × H`，其中 `W`、`H` 使用 Flutter logical pixels / dp，不使用真实物理像素作为布局单位。然后执行以下解析：

#### 自适应目标密度模式

```text
shortAxis = min(W, H)
cellSize = shortAxis / targetShortAxisCells
cellSize = clamp(cellSize, minCellSizeDp, maxCellSizeDp)  // 若配置了上下限
```

#### 固定逻辑 cell 模式

```text
cellSize = clamp(cellSizeDp, minCellSizeDp, maxCellSizeDp)
```

两种模式都使用同一个 `cellSize` 标量，禁止分别计算 `cellWidth` 和 `cellHeight`。若启用间距，`gap` 也必须是 X/Y 共用的标量。随后推导运行时网格覆盖范围：

```text
cellPitch = cellSize + gap
columns = max(1, round((W + gap) / cellPitch))
rows    = max(1, round((H + gap) / cellPitch))

gridWidth  = columns * cellSize + max(0, columns - 1) * gap
gridHeight = rows * cellSize + max(0, rows - 1) * gap
originX = (W - gridWidth) / 2
originY = (H - gridHeight) / 2
```

`gap = 0` 时上述公式退化为 `round(W / cellSize)` 和 `round(H / cellSize)`。正式实现必须以 `originX` / `originY` 为网格原点，并保持以下变换对称：

```text
originX = (W - gridWidth) / 2
originY = (H - gridHeight) / 2
```

因此：

- `originX` / `originY` 为正时，表示两侧/上下对称留白；
- `originX` / `originY` 为负时，表示边缘 cell 被 viewport 对称裁切；
- 两侧或上下裁切长度始终相同，网格整体居中；
- cell 的宽和高始终等于同一个 `cellSize`，绝不能通过 X/Y 独立缩放来填满屏幕；
- 允许边缘显示不完整 cell，但不允许出现一侧多裁切、另一侧少裁切的非对称偏移；
- `gap` 若启用，必须作为统一的 cell 间距处理，不能改变 cell 的正方形几何。

组件像素矩形由以下变换得到：

```text
left   = originX + x * (cellSize + gap)
top    = originY + y * (cellSize + gap)
width  = w * cellSize + max(0, w - 1) * gap
height = h * cellSize + max(0, h - 1) * gap
```

布局和运行时解析必须使用同一套变换，保证编辑器所见即所得。`columns` / `rows`、`cellSize`、`originX` / `originY` 都属于 runtime-only 派生数据，不能写回 preset 作为设备像素快照。

`80 × 40` 只可以作为某个横屏设计参考或文档示例；例如短边目标为 `80` 时，16:9 设备可能得到约 `142 × 80`，20:9 设备可能得到约 `160 × 80`。实际数量必须由当前 viewport 重新计算，而不是沿用示例数字。

### 3.3 编辑器网格

编辑模式显示可选网格 overlay：

- 默认开启吸附到整数 cell；
- overlay 使用解析后的正方形 cell 绘制，不能用非等比缩放的假网格；
- 支持显示/隐藏网格线；
- 选中组件显示边框、四角/四边 resize handles、坐标和尺寸；
- 拖动时显示占用区域和碰撞预览；
- 支持缩放到 25%–400%，并支持平移；
- 小于推荐触控尺寸的组件仍以逻辑网格保存，但编辑器必须提供放大后的可操作 hit target；
- 网格线、选择框和编辑器控件不得写入运行时布局。

### 3.4 布局约束

渲染前和保存前都要执行 validator：

- `x >= 0`、`y >= 0`、`w > 0`、`h > 0`；
- 保存的顶层 `rect` 使用逻辑 cell 坐标，`designSpace` 只描述编辑/迁移时的参考坐标域；
- 运行时先由 `GridPolicyResolver` 派生 `runtimeColumns` / `runtimeRows`，再检查 `x + w <= runtimeColumns`、`y + h <= runtimeRows`；无 viewport 的离线 schema 校验只做结构和正值检查；
- 跨设备导致 item 超出当前运行时覆盖范围时，必须按预设的 overflow/variant 策略处理并给出可见警告，不能静默删除或按当前像素永久改写坐标；
- ID 在同一页面内唯一；
- 组件类型存在且当前版本支持；
- 绑定槽位满足组件声明的 semantic type；
- 设置值满足 min/max、精度、颜色和枚举约束；
- 在基础页面布局策略下不得出现未处理的越界组件；
- 重叠策略必须明确：默认允许分层重叠，但编辑器在保存前显示冲突警告；需要独占区域的组件可以声明 `overlapPolicy: deny`；
- 不可信 profile/组件包不能通过布局指定文件路径、网络地址、权限或可执行代码。

## 4. 组件模型

### 4.1 统一组件契约

每个顶层组件建议具有以下结构：

```text
DashboardItem
├─ id: stable instance id
├─ type: registered widget type
├─ rect: grid rectangle
├─ zIndex: layer order
├─ bindings: named input slots
├─ settings: type-specific validated settings
├─ style: color/typography/decoration tokens
├─ visibility: optional safe expression
├─ locked: editor lock flag
└─ children: optional composite child nodes
```

组件不能通过 `settings` 绕过 schema。`settings` 允许扩展，但每个 `type` 必须有版本化 settings schema 和默认值。

### 4.2 首版内置组件

| 类型 | 用途 | 关键能力 |
|---|---|---|
| `numeric_value` | 纯数字 | 数值、单位、精度、前后缀、对齐方式、字体大小 |
| `arc_gauge` | 圆表/圆弧指针 | 起止角、刻度、指针、范围、红线、警告区、渐变 |
| `semi_gauge` | 半圆仪表 | 半圆/弧段、刻度、中心数字、红线、阈值 |
| `horizontal_bar` | 横向进度条 | 最小/最大、填充、背景、阈值段、方向 |
| `vertical_bar` | 纵向进度条 | 竖向填充、刻度、警告区、顶部/底部方向 |
| `sparkline` | 小型趋势图 | 时间窗口、采样点、平滑、最小/最大、填充 |
| `status_badge` | 状态灯/标签 | 文本、图标、颜色映射、质量状态 |
| `text_label` | 静态或动态文本 | 本地化文案、模板参数、对齐、换行 |
| `navigation_summary` | 导航摘要 | 下一动作、距离、剩余时间/里程、路线状态 |
| `trip_summary` | 行程摘要 | 时长、里程、平均值、样本数量 |
| `dtc_summary` | 故障摘要 | 故障数量、最高严重度、只读入口 |
| `container` | 布局容器 | 背景、边框、圆角、内边距、子组件 |
| `composite_gauge` | 复合真实仪表 | 多个子组件、局部坐标、共享刻度/阈值/绑定 |
| `spacer` | 占位/留白 | 页面排版和视觉分区 |

`arc_gauge`、`semi_gauge`、`horizontal_bar`、`vertical_bar` 的几何部分优先采用 Flutter `CustomPainter`，数字、标签和语义层使用普通 Flutter widget，从而同时满足 60 fps 和无障碍语义。

### 4.3 显示配置

所有数值型组件至少支持：

```text
value binding
unit mode: profile/default/custom/hidden
min, max
precision
step or tick interval
warning thresholds
critical/redline thresholds
normal/warning/critical colors
background/foreground colors
font family/size/weight
label visibility and position
stale/unsupported/error rendering policy
```

建议支持的设置分组：

```text
value: min/max/precision/rounding
unit: auto/custom/hidden
scale: ticks/minorTicks/startAngle/sweepAngle
thresholds: warning/critical/redline
palette: background/foreground/accent/warning/critical
label: labelKey/customText/position
behavior: staleTimeout/showQuality/showLastValue
```

技术 ID、signal ID 和导出字段保持稳定；用户可见的 label、单位和状态文本在 presentation 层本地化。

## 5. 复合组件和组合能力

### 5.1 复合组件目标

用户不仅需要把多个独立组件摆在一起，还需要制作一个“真实仪表”：例如：

- 中央大号车速数字；
- 外圈 0–240 km/h 刻度；
- 当前速度指针；
- 内圈瞬时油耗或发动机负载；
- 底部档位/连接质量徽标；
- 红线区域和超速颜色切换。

因此需要支持 `composite_gauge` 或通用 `container`：顶层组件占用一个矩形，子组件使用父组件内部的局部网格或归一化坐标。

### 5.2 子组件坐标

子组件不能引用屏幕绝对坐标，使用以下任一种稳定坐标：

```text
localGrid: x/y/w/h in parent-local columns/rows
normalized: left/top/width/height in 0..1
anchor: center/top/bottom/left/right + offset
```

第一版建议 `localGrid` + `normalized` 二选一，并在组件 manifest 中声明。复合组件建议限制最大嵌套深度为 2，防止递归布局、过度 rebuild 和编辑器复杂度失控。

### 5.3 复合组件数据绑定

复合组件可以声明多个具名槽位：

```json
{
  "bindings": {
    "primary": "vehicle_speed",
    "secondary": "engine_rpm",
    "load": "engine_load",
    "coolant": "coolant_temperature"
  }
}
```

子组件通过局部 slot 引用父级输入，不直接依赖全局 provider。这样一个组件可以整体复制、替换或导出，而不会丢失内部绑定关系。

### 5.4 安全表达式

可见性、颜色映射和派生值可能需要简单条件，但不得使用 `eval` 或执行脚本。允许的形式：

- 已注册 derived signal；
- 受限表达式 AST；
- 比较、区间、布尔组合、四则运算和有限函数；
- 计算步数、输入数量和表达式长度有上限；
- 运行时异常返回 `unknown`，组件显示数据不可用，不得让整页崩溃。

## 6. 数据绑定和 WidgetContext

### 6.1 绑定语义

组件 binding 是“命名槽位 → 稳定数据 ID”，例如：

```json
"bindings": {
  "value": "engine_rpm",
  "temperature": "coolant_temperature"
}
```

绑定解析顺序：

1. 当前车型 profile 中的 signal；
2. 标准 `SignalCatalog`；
3. 注册的 derived signal；
4. navigation/recording 特殊 source；
5. 无法解析则显示绑定错误。

组件必须能处理：

```text
good
stale
unsupported
timeout
out_of_range
estimated
```

默认不把上一次的有效值伪装成实时值。若设置允许显示 last value，必须同时显示 stale/quality 状态。

### 6.2 WidgetContext

推荐上下文：

```text
WidgetContext
├─ telemetrySnapshot
├─ navigationSnapshot
├─ recordingSnapshot
├─ resolvedBindings
├─ localized formatter
├─ theme tokens
├─ layout constraints
├─ drivingMode
├─ clock
└─ capability/permission summary
```

组件 renderer 不应持有连接 controller 或 database 实例。历史图表使用已经裁剪/降采样的数据序列，不在每次 build 中查询数据库。

## 7. 编辑器设计

### 7.1 进入方式

- 从设置或 Dashboard 菜单进入 `/dashboard/editor`；
- 运行时长按后选择“编辑当前页面”；
- 驾驶模式下默认拒绝进入编辑，并显示安全原因；
- 编辑入口需明确显示当前预设与页面名称。

### 7.2 编辑器布局

编辑器也是全屏画布，但允许在交互后显示工具面板：

```text
┌─────────────────────────────────────────────┐
│ top overlay: back / preset / page / undo     │
│                                             │
│        scalable grid canvas                 │
│                                             │
│ bottom/side sheet: component palette        │
│ property sheet: binding / style / settings  │
└─────────────────────────────────────────────┘
```

小屏使用 bottom sheet，大屏或横屏使用可收起 side sheet。面板默认收起，避免遮挡画布。

### 7.3 编辑操作

必须支持以下确定性命令：

```text
addItem
removeItem
moveItem
resizeItem
duplicateItem
updateBinding
updateSettings
updateStyle
reorderLayer
groupItems
ungroupItems
lockItem
hideItem
undo
redo
```

命令层与 widget renderer 分离，以便：

- 实现撤销/重做；
- 进行布局 migration；
- 做 reducer 单元测试；
- 保存草稿和恢复未完成编辑；
- 支持未来协作/导入差异比较。

### 7.4 属性面板

属性面板至少包括：

1. 组件类型和预览；
2. 数据绑定槽位选择器；
3. 最小值、最大值、精度和单位；
4. 正常/警告/严重颜色；
5. 标签和本地化文本；
6. 组件坐标与尺寸；
7. 质量/过期数据显示策略；
8. 锁定、隐藏、层级；
9. 删除、复制和恢复默认值。

复杂组件显示分组设置，不把所有 schema 属性一次性堆在面板中。

### 7.5 实时预览

编辑器默认使用 simulator snapshot 或当前实时数据预览：

- 可切换示例值、正常值、警告值、无数据和过期值；
- 不需要连接真实车辆即可编辑；
- 预览不能触发 DTC 清除、CAN 写入或其他危险操作；
- 预览状态不写入驾驶记录。

## 8. 预设保存、复制和导入导出

### 8.1 预设层级

```text
DashboardPreset
├─ id
├─ name
├─ description
├─ schemaVersion
├─ deck
├─ createdAt / updatedAt
├─ source: builtin/imported/user
└─ compatibility summary
```

一个 preset 包含一个 `DashboardDeck`，Deck 包含多个 `DashboardPage`。内置预设不可直接覆盖，用户编辑时复制为新的 user preset。

### 8.2 保存行为

- 新建、复制、重命名、删除预设；
- 页面新建、复制、重命名、删除、排序；
- 编辑过程中保存草稿；
- 显式点击保存后写入版本化 JSON；
- 崩溃/进程终止后尽量恢复最近草稿；
- 删除前要求确认，内置预设只能恢复默认；
- 保存前执行 schema validator；有错误不能启用，有警告可以由用户确认保存。

### 8.3 兼容和迁移

当前已有单页 `DashboardLayout` schema v1。迁移到多页时：

```text
DashboardLayout v1
      ↓ 1 -> 2 migration
DashboardPreset v2
  └─ DashboardDeck
      └─ one generated page containing old items
```

迁移必须是纯函数，保留原始 JSON 和迁移报告。旧的 `columns`、`rowHeight` 等字段转换为新的 grid 配置时，不得按当前屏幕像素重写组件坐标。

## 9. 第三方组件扩展

### 9.1 首版声明式扩展

第三方组件包由以下部分组成：

```text
manifest.json
schemas/
assets/
examples/
localizations/
```

manifest 声明：

- 组件类型和版本；
- 输入槽位及 semantic type；
- settings/style schema；
- 子组件/primitive allowlist；
- 需要的资源；
- 本地化名称和说明；
- 最低 app/schema 版本；
- 权限声明（首版必须为空或仅数据读取声明）。

### 9.2 扩展限制

MVP 不允许组件包：

- 执行任意 Dart、Java/Kotlin、Rust 或 JavaScript；
- 访问文件系统、网络、MethodChannel、数据库或原始 OBD 连接；
- 发出 DTC clear、CAN write 或导航控制命令；
- 通过 manifest 开启危险权限；
- 读取未声明的 signal 或个人数据。

未来若支持代码插件，需要额外定义签名、审核、沙箱、权限、版本兼容、崩溃隔离和回滚机制。

## 10. 性能、稳定性和安全要求

### 10.1 性能

- 中端 Android 设备目标 60 fps；
- 运行时只构建当前页和必要的相邻页；
- 每个顶层组件尽可能使用 `RepaintBoundary`；
- gauge/bar/sparkline 的几何绘制使用 `CustomPainter`；
- 遥测更新只刷新受影响的组件；
- 不在 build 中做 JSON 解析、数据库查询或昂贵颜色/字体计算；
- 页面切换期间不暂停采集、记录和导航监听；
- 运行时默认不绘制网格线，编辑器才绘制解析后的正方形 cell overlay；
- 单页建议不超过 80 个顶层组件，超出时显示性能提示而不是直接拒绝。

### 10.2 数据和布局稳定性

- 损坏的预设不能阻止应用启动；
- 当前持久化项目库无法解析时显示错误与重试入口，阻止写入并保留原始字节；不得删除错误数据或自动覆盖为内置预设。只有首次无保存数据时才初始化内置项目；
- 未知 widget type 使用占位组件并保留原 JSON，不能静默删除；
- 导入前校验内置组件设置；不合法则整体拒绝本次导入，不部分覆盖旧项目。未知类型保留数据并使用占位；更细粒度的只读损坏项目隔离/修复是后续能力；
- 页面 validator 和 migration 必须有单元测试与 golden fixtures。

### 10.3 驾驶安全

- 驾驶运行时默认锁定编辑；
- 进入编辑/危险操作需明确用户动作；
- 颜色不是唯一状态表达，必须配合文字、图标或形态；
- 关键数值支持动态字号和高对比度；
- 自定义组件不能获得控制车辆的能力；
- 全屏不是安全边界，不能阻止系统返回、来电或权限提示。

## 11. 本地化和无障碍

- `labelKey`、组件名称、属性面板和 HUD 全部使用生成的 `AppLocalizations`；
- profile/组件包可提供 `localizedLabels`，遵循精确 locale → language code → 默认 label → 内置 catalog 回退；
- signal ID、widget type、schema 字段、原始响应和导出列名保持稳定技术标识；
- 数字、时间、距离和单位通过 presentation formatter 格式化；
- 每个仪表组件暴露语义标签，例如“发动机转速，当前 1500 rpm”；
- 指针、颜色和动画不得成为唯一信息来源；
- 编辑器属性面板支持键盘/辅助技术导航（在平台能力允许时）；
- 长文本、伪本地化和动态字号需要单独 golden/布局测试。

## 12. 推荐实现分层

```text
DashboardDeckRepository
        ↓
DashboardDeckController / Riverpod Notifier
        ↓
DashboardRuntimeScreen
  ├─ PageView / horizontal pager
  ├─ DashboardCanvas
  │    ├─ GridTransform
  │    ├─ LayoutValidator
  │    └─ WidgetRenderer
  └─ transient HUD / gesture layer

DashboardEditorScreen
  ├─ same DashboardCanvas in edit mode
  ├─ grid overlay / selection / handles
  ├─ command reducer + undo/redo
  ├─ component palette
  └─ property bottom/side sheet

WidgetRegistry
  ├─ built-in numeric/gauge/bar/sparkline
  ├─ composite/container renderer
  └─ validated declarative third-party packages
```

关键对象建议：

```text
DashboardDeck
DashboardPage
DashboardItem
WidgetDefinition
WidgetBinding
WidgetStyle
CompositeNode
DashboardPresetRepository
DashboardLayoutValidator
DashboardCommand
DashboardRuntimeController
DashboardEditorController
```

## 13. 分阶段实施计划

### Phase A：数据模型和迁移

1. 将现有单页 `DashboardLayout` 抽象为 `DashboardDeck` + `DashboardPage`；
2. 设计 schema v2 与 v1 → v2 migration；
3. 增加 `GridPolicy`（`sizingMode`、目标密度/固定 dp、`cellShape`、`centering`、`gap`）、`designSpace`、`zIndex`、`style`、`visibility` 字段；
4. 建立 validator、默认值和 unknown widget placeholder；
5. preset repository 已迁入 Drift schema 2；SharedPreferences 仅用于一次性迁移并保留原数据。

### Phase B：全屏运行时和多页面

1. 从普通 AppShell 进入独立 `DashboardRuntimeScreen`；
2. 实现 immersive/edge-to-edge policy；
3. 实现由 `GridPolicyResolver` 驱动的 square-cell `GridTransform`：先求 `cellSize`，再派生 `columns` / `rows`，最后计算居中 origin 与对称裁切；
4. 实现 PageView 水平切换和页码 HUD；
5. 从默认固定卡片迁移到 layout 驱动渲染；
6. 实现当前页/相邻页按需构建和数据质量显示。

### Phase C：内置组件

1. numeric value；
2. horizontal/vertical bar；
3. arc gauge；
4. semi gauge；
5. sparkline；
6. status/navigation/trip summary；
7. container/composite gauge；
8. 组件设置 schema、默认主题、空数据/过期/越界状态。

### Phase D：编辑器

1. 画布缩放、平移、网格线和吸附；
2. 添加/删除/复制/移动/缩放；
3. binding picker；
4. 属性面板；
5. undo/redo 命令 reducer；
6. layer、lock、hide、group/ungroup；
7. simulator value preview；
8. 页面和预设管理。

### Phase E：保存、导入导出和扩展

1. preset CRUD、草稿恢复和版本历史；
2. layout JSON 导入/导出；
3. schema migration 和兼容报告；
4. 声明式第三方 manifest；
5. 资源 allowlist、本地化和扩展测试；
6. 性能压测、golden、真机触控和旋转/进程恢复测试。

## 14. 验收标准

### 14.1 运行时

- [ ] 进入仪表后默认没有 AppBar、底部导航和常驻工具栏；
- [ ] 关键组件能占用完整屏幕并正确适配不同宽高比；
- [ ] 左右滑动可以切换至少 3 个仪表页面；
- [ ] 页面切换不停止遥测、记录或导航 provider；
- [ ] 单击可显示临时 HUD，长按可显示操作菜单；
- [ ] 系统返回仍然可以退出全屏/返回上一层。

### 14.2 网格和组件

- [ ] 默认策略使用短边约 80 个正方形 cell 的目标密度，而不是固定 `80 × 40` 运行时网格；
- [ ] 保存文件只含网格策略和逻辑设计坐标，不含设备相关绝对像素或 runtime `columns` / `rows` 快照；
- [ ] `cellWidth == cellHeight` 在不同分辨率、宽高比、横竖屏和 fractional cell 情况下都成立；
- [ ] 网格整体居中，边缘不完整 cell 的裁切在两侧/上下对称；
- [ ] 至少支持纯数字、圆弧指针、半圆指针、横向条、纵向条和趋势图；
- [ ] 组件支持数据、单位、精度、最小值、最大值、阈值和颜色配置；
- [ ] 复合组件能在一个组件中显示至少两组数据；
- [ ] 无数据、过期、超范围和不支持状态可见。

### 14.3 编辑和预设

- [ ] 无源代码修改即可添加、移动、缩放、绑定和删除组件；
- [ ] 编辑器支持撤销/重做、复制、锁定和层级调整；
- [ ] 用户可以保存、复制、重命名和删除多个预设；
- [ ] 一个预设可以管理多个可左右滑动的页面；
- [ ] 布局重启后可恢复；
- [ ] 旧版单页布局可以迁移到新 deck；
- [ ] 损坏或未知组件不会导致应用启动失败。

### 14.4 扩展和安全

- [ ] 第三方声明式组件只能访问声明的输入槽位；
- [ ] 第三方包不能执行任意代码、发 CAN 或清 DTC；
- [ ] 运行时编辑受驾驶模式限制；
- [ ] 中英文和长文本属性面板通过布局测试；
- [ ] 中端 Android 真机在目标组件数量下维持可接受帧率。

## 15. 待决策项

1. 初版是否只开放 `adaptive_target_density`，还是同时开放 `fixed_logical_cell` 的 fine/normal/coarse 三档；默认采用短边目标约 `80` 个正方形 cell；
2. 页面切换是否支持循环；
3. 是否允许顶层组件重叠，以及默认 z-index 规则；
4. 复合组件的局部坐标采用 local grid 还是 normalized rect；
5. 第三方组件是否只允许 primitive composition，还是首版就支持签名代码插件；
6. 全屏状态下是否允许屏幕边缘手势呼出系统栏；
7. preset 是否同时存储页面背景/主题，还是主题独立为全局设置；
8. 是否在 Phase D 同时加入 fl_chart，还是先实现轻量 sparkline CustomPainter。

在这些问题没有明确决定前，建议默认采用：`adaptive_target_density`、短边目标约 `80` 个正方形 cell、`symmetric_clip` 居中策略、不循环、允许显式分层重叠、local grid、声明式 primitive-only、系统返回可用、preset 自带页面级主题、sparkline 使用自绘轻量实现。`columns` / `rows` 只在运行时派生，不能再把 `80 × 40` 当作固定设备网格。
## 2026-09-05：本轮落地合同与边界

- `/dashboard` 是项目管理入口；`/dashboard/runtime` 是运行界面；`/dashboard/editor` 为直接进入编辑模式的兼容路由，与运行界面共用 `DashboardRuntimeScreen`/`DashboardPageCanvas`，不是独立缩放预览。
- 系统返回和工具栏退出均走同一未保存确认流程；不允许退出后残留全局编辑状态。保存失败或保存期间产生新修改时不退出。页面删除/撤销后同步实际可见页与 activePageId，标题页码不能写死为 1。
- 编辑中对组件的显示名称/数值/单位可以独立配置；名称与数据绑定不同，单位覆盖只是文字覆盖，不做自动换算。不新增整个组件的显示/隐藏按钮，也不提供“重置仪表盘”；“恢复”专指回到本次编辑最后一次成功保存的快照。
- 格子尺寸使用逻辑像素 dp，横纵方向共享同一个 cellSize；运行时行列由视口派生，居中余量或裁切左右/上下分别相等。`designSpace` 的 80 x 40 仅用于历史迁移描述，绝不是设备实际网格。视口小于一个完整单元时，只能保留居中的单元并裁切，不承诺不可能的完全可见。
- JSON 文本导入最多 2 MiB；解析后检查最多 100000 个节点、40 层 JSON 嵌套；每个 preset 最多 32 页、2048 个含子组件的 item、组合深度 8，坐标/跨度每个分量不超过 10000。设置数值须有限、max > min、precision 为 0..6 整数、警报上下界有序。文本导入限制不是整个数据库文件容量限制。
- 本轮只约束已知 settings 字段、几何和结构；扩展字段不被删除。完整 style schema、第三方包资源预算、签名与加载器尚未实现。
- 组合仪表当前是模板选择，不是无限嵌套编辑器。下一步先引入“模板 -> 数据槽位 -> 样式参数”二级编辑，保留用户选择成套仪表样式的交互；不要先要求用户理解 children JSON。
- 布局错误不应阻止应用其他模块打开；错误库禁止写入。后续应提供原始错误数据的显式导出/修复界面，本轮仅保留存储字节与重试，不声称可自动修复。
## 2026-09-06：交互与组件实现约束补充

1. **页面排序**：管理页和编辑页页面条带使用拖拽排序，排序结果重算 `order` 并进入同一 undo/save 队列。
2. **空白长按**：编辑态长按画布空白触发组件选择器；运行态长按仍打开运行菜单。
3. **手势优先级**：编辑态选中组件后暂停 `PageView` 横向分页，组件拖动/缩放优先；取消选择后恢复分页。
4. **返回与方向**：运行态 Android 返回需在 2 秒内连续按两次；旋转仅重新计算方形 cell 和居中裁切，不改写逻辑网格坐标，也不强制交换横/竖条方向。
5. **组件专属编辑模型**：导航摘要/行程摘要使用专用展示开关；状态指示使用阈值文案；复合仪表使用 `settings.slots.<slot>` 独立配置；普通数值组件使用 `lockAspect` 和 palette 覆盖。
6. **视觉约束**：所有外层 surface 与选中边框必须调用同一 `dashboardWidgetBorderRadiusForSize`；指针默认外半截，刻度在空间足够时绘制；趋势图在宽至少 160dp、高至少 90dp 时绘制 y 轴标签；条形组件按尺寸切换纯条、单行和上下分区布局。
7. **导入安全**：Android 文件选择仅返回受限大小的 UTF-8 文本，取消/不可用/过大均不得改动已有项目。
