# Vehicle profile and dashboard schema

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
