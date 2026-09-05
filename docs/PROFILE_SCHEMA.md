# Vehicle profile and dashboard schema

> **2026-09-05 实现校准：** 本文含长期目标；已实现范围、剩余缺口与本轮验证以 [项目审计](AUDIT_2026-09-05.md) 为准。未接入的 transport、导航和 CAN 能力不能视为已完成。

## 1. Profile goals

Profile 描述如何发现、请求和解码车辆信号；它是数据，不是插件程序。

- 编码：UTF-8 JSON
- 扩展名：`.obdprofile.json`
- schema version：整数，目前为 `1`
- 导入：完整校验后原子安装
- 公式：内置 decoder + 受限表达式 AST
- 信任：不可信输入，不能启用 CAN 写入、改变权限或自动联网

## 2. 最小 profile 示例

```json
{
  "schemaVersion": 1,
  "id": "demo.generic-obd",
  "name": "Generic OBD-II demo",
  "version": "1.0.0",
  "publisher": "local",
  "compatibility": {
    "protocols": ["iso15765_4_can", "auto"],
    "adapterFamilies": ["elm327", "compatible"],
    "vehicleHints": []
  },
  "signals": [
    {
      "id": "engine_rpm",
      "label": "Engine RPM",
      "semanticType": "engine_speed",
      "unit": "rpm",
      "request": { "service": "01", "pid": "0C" },
      "decoder": { "type": "u16_divide", "bytes": [0, 1], "divisor": 4 },
      "range": { "min": 0, "max": 12000 },
      "updateGroup": "fast",
      "precision": 0
    },
    {
      "id": "vehicle_speed",
      "label": "Vehicle Speed",
      "semanticType": "speed",
      "unit": "km_h",
      "request": { "service": "01", "pid": "0D" },
      "decoder": { "type": "u8", "byte": 0 },
      "range": { "min": 0, "max": 300 },
      "updateGroup": "fast",
      "precision": 0
    },
    {
      "id": "coolant_temperature",
      "label": "Coolant Temperature",
      "semanticType": "temperature",
      "unit": "celsius",
      "request": { "service": "01", "pid": "05" },
      "decoder": { "type": "u8_minus", "byte": 0, "offset": 40 },
      "range": { "min": -40, "max": 215 },
      "updateGroup": "fast",
      "precision": 0,
      "thresholds": [
        { "op": "gte", "value": 105, "severity": "warning" },
        { "op": "gte", "value": 115, "severity": "critical" }
      ]
    }
  ],
  "diagnostics": {
    "readServices": ["03", "07", "0A"],
    "clearService": "04",
    "allowClear": true
  }
}
```

## 3. Decoder allowlist

首版：`u8`、`u16_be`、`u16_le`、`u16_divide`、`u8_minus`、`bit_field`、`scaled_range`、`ascii`、`raw_hex`、`formula_ast`。

每个 decoder 必须声明字节边界；runtime 拒绝越界、NaN/Infinity、超范围和超计算量。Decoder 只解释响应，不发请求。

## 4. Profile 校验规则

- `id` 匹配 `^[a-z0-9][a-z0-9._-]{2,63}$`；
- schema 必须支持或有迁移；
- signal ID 唯一；
- service/PID/原始请求使用大写十六进制；
- `range.min <= range.max`；
- update group 仅 `fast`/`normal`/`slow`/`manual`；
- 仅允许 decoder allowlist；
- `clearService` 不等于自动授权；
- 无可执行代码、自动抓取 URL、secret、CAN 控制命令；
- 文件大小与资源大小有上限，导入资源不进入可执行搜索路径。

## 5. Migration

`n -> n+1` 必须是纯函数。保留原文件和迁移报告，不静默重写用户 profile。

## 6. Dashboard schema

```json
{
  "schemaVersion": 1,
  "id": "default-driving",
  "name": "Driving",
  "canvas": { "columns": 12, "rowHeight": 72, "gap": 12, "aspectPolicy": "responsive" },
  "theme": "dark-fluent-m3",
  "items": [
    {
      "id": "rpm",
      "type": "arc_gauge",
      "rect": { "x": 4, "y": 0, "w": 8, "h": 5 },
      "bindings": { "value": "engine_rpm" },
      "settings": { "min": 0, "max": 8000, "redline": 6500 }
    },
    {
      "id": "nav",
      "type": "navigation_summary",
      "rect": { "x": 0, "y": 3, "w": 4, "h": 4 },
      "bindings": { "source": "navigation" },
      "settings": { "showRouteSteps": true }
    }
  ]
}
```

编辑操作必须可确定：`addItem`、`removeItem`、`moveItem`、`resizeItem`、`updateBinding`、`updateSettings`、`duplicateItem`、`undo`、`redo`。渲染器将 item 限制在画布内；异常时显示校验错误，不静默丢弃。

Dashboard v2 的 `grid` 规则如下：

- `sizingMode: adaptive_target_density` 先按安全 viewport 短边和 `targetShortAxisCells` 求唯一的 square `cellSize`，再运行时派生 `columns` / `rows`；
- `sizingMode: fixed_logical_cell` 使用 `cellSizeDp`，仍然只允许一个统一的 cell 边长；例如 `{ "sizingMode": "fixed_logical_cell", "cellSizeDp": 8, "cellShape": "square", "centering": "symmetric_clip" }`；
- `cellShape` 必须为 `square`，`centering` 必须为 `symmetric_clip`；
- `designSpace.columns` / `designSpace.rows` 仅表示编辑/迁移使用的逻辑坐标域，不能被当作设备 runtime 行列数；
- runtime `columns`、`rows`、`cellSize`、`originX` 和 `originY` 都是派生值，不写回 preset；
- 允许边缘出现不完整 cell，但裁切必须以网格中心为基准对称发生；禁止通过独立缩放 X/Y 填充屏幕。

## 6.1 Multi-page dashboard deck schema v2

单页 `DashboardLayout` v1 继续作为兼容输入；新的用户预设使用 `DashboardPreset`/`DashboardDeck`，一个 deck 可以包含多个左右滑动的页面。推荐结构：

```json
{
  "schemaVersion": 2,
  "type": "dashboard_preset",
  "id": "user.daily-driving",
  "name": "Daily driving",
  "source": "user",
  "grid": {
    "sizingMode": "adaptive_target_density",
    "targetShortAxisCells": 80,
    "cellShape": "square",
    "centering": "symmetric_clip",
    "gap": 0,
    "designSpace": { "columns": 80, "rows": 40 }
  },
  "theme": {
    "id": "dark-fluent-m3",
    "background": "#080B10"
  },
  "activePageId": "main",
  "pages": [
    {
      "id": "main",
      "name": "Main",
      "order": 0,
      "items": [
        {
          "id": "speed",
          "type": "numeric_value",
          "rect": { "x": 2, "y": 4, "w": 20, "h": 12 },
          "zIndex": 1,
          "bindings": { "value": "vehicle_speed" },
          "settings": {
            "labelKey": "vehicleSpeed",
            "unitMode": "profile",
            "min": 0,
            "max": 240,
            "precision": 0
          },
          "style": {
            "accent": "#6BD6FF",
            "warning": "#FFC857",
            "critical": "#FF5C70"
          }
        },
        {
          "id": "engine-composite",
          "type": "composite_gauge",
          "rect": { "x": 24, "y": 2, "w": 52, "h": 34 },
          "bindings": {
            "primary": "engine_rpm",
            "secondary": "engine_load",
            "coolant": "coolant_temperature"
          },
          "settings": {
            "localColumns": 100,
            "localRows": 100,
            "maxNestingDepth": 2
          },
          "children": [
            {
              "id": "rpm-arc",
              "type": "arc_gauge",
              "rect": { "left": 0.04, "top": 0.04, "width": 0.92, "height": 0.92 },
              "bindings": { "value": "$parent.primary" },
              "settings": { "min": 0, "max": 8000, "redline": 6500 }
            },
            {
              "id": "rpm-number",
              "type": "numeric_value",
              "rect": { "left": 0.28, "top": 0.38, "width": 0.44, "height": 0.20 },
              "bindings": { "value": "$parent.primary" },
              "settings": { "unitMode": "custom", "unit": "rpm", "precision": 0 }
            }
          ]
        }
      ]
    },
    {
      "id": "diagnostics",
      "name": "Diagnostics",
      "order": 1,
      "items": []
    }
  ]
}
```

### 6.2 v1 到 v2 迁移规则

- v1 单页 layout 自动包装为一个 preset、一个 deck 和一个 page；
- v1 的 `canvas.columns` 转为 v2 的 `grid.designSpace.columns`，表示旧布局的设计坐标域，不表示当前设备的 runtime 列数；
- v1 没有 `rows` 时，根据最大 item 的 `y + h` 与默认最小值 `40` 推导 `grid.designSpace.rows`，不能根据当前设备像素推导；
- v2 默认新增 `sizingMode: adaptive_target_density`、`targetShortAxisCells: 80`、`cellShape: square` 和 `centering: symmetric_clip`；
- v1 `rowHeight` 仅作为旧版显示提示保留，不参与 v2 的物理像素布局，也不能转换为 `cellWidth` 或 `cellHeight`；
- `linear_bar` 映射为 `horizontal_bar`，若旧配置声明方向则按方向映射为 `vertical_bar`；
- 旧组件没有 `zIndex/style/visibility` 时使用默认值；
- 未知旧组件迁移为 `unknown` placeholder，保留原始 `type` 和 `settings`；
- 迁移结果先校验再启用，原始 JSON、迁移报告和失败原因都要保留。

### 6.3 Dashboard item 通用字段

```text
id             页面内唯一的实例 ID
type           WidgetRegistry 中的稳定组件类型
rect           顶层逻辑网格坐标
zIndex         绘制/命中顺序
bindings       命名输入槽位到 signal/source ID
settings       经组件 schema 校验的类型配置
style          颜色、字体和装饰 token
visibility     受限表达式，可选
locked/hidden  编辑器状态
children       仅 container/composite 使用
```

`children` 使用父级局部坐标。顶层组件和子组件都必须通过 validator；禁止组件通过 JSON 直接引用数据库、文件路径、网络地址、权限或可执行代码。


## 7. 第三方组件 manifest

```json
{
  "manifestVersion": 1,
  "id": "example.tire-temperature-card",
  "name": "Tire temperature card",
  "version": "1.0.0",
  "minAppVersion": "0.1.0",
  "widgetTypes": [
    {
      "type": "tire_temperature_card",
      "bindings": {
        "frontLeft": { "semanticType": "tire_temperature" },
        "frontRight": { "semanticType": "tire_temperature" }
      },
      "settingsSchema": {
        "type": "object",
        "properties": { "precision": { "type": "integer" } }
      }
    }
  ],
  "assets": ["icon.svg"],
  "permissions": [],
  "signature": null
}
```

MVP 由内置 host 按安全 schema/资源 allowlist 渲染。原生或动态代码插件需要另行定义签名、审核、权限、隔离与回滚。

## 8. 本地化字段（可选）

profile 中的 `label` 保留默认/兼容文本；可选 `localizedLabels` 为界面提供不同语言的显示名称：

```json
{
  "id": "coolant_temperature",
  "label": "Coolant temperature",
  "localizedLabels": {
    "en": "Coolant temperature",
    "zh-Hans": "冷却液温度"
  }
}
```

解析回退顺序：精确 locale → language code → `label` → 内置 signal catalog。翻译字段只影响显示，不得改变 signal ID、请求、decoder、单位、权限或任何写入能力。第三方组件 manifest 可采用同等的 `localizedNames`/`localizedDescriptions` 结构。
