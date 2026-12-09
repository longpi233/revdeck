# 多语言与本地化设计（Localization Spec）

- **状态：** Draft / implementation-ready baseline
- **版本：** 0.1.0
- **更新日期：** 2026-08-29
- **首发语言：** 简体中文（`zh_Hans`）与英语（`en`）
- **默认策略：** 跟随系统语言；用户可以在应用内覆盖

## 1. 目标

为 RevDeck（obd_dashboard）建立可持续扩展的多语言、本地化和区域格式化能力，覆盖：

- Flutter 页面、按钮、错误、权限说明、诊断警告和空状态；
- 车辆信号、导航摘要、记录列表和设置页面；
- 日期、时间、数字、百分比、距离、速度、温度、电压和持续时间的区域化显示；
- 用户选择的语言持久化、系统语言跟随、回退和升级迁移；
- 车型 profile 与第三方声明式组件的可翻译标签；
- 自动化检查、伪本地化、动态字号、横屏布局和 RTL 预留。

本设计不翻译协议本身：PID、Mode、DTC 编码、原始响应和适配器型号保持稳定，便于诊断与导出。

## 2. 初始语言策略

### 2.1 首发支持

| Locale | 用途 | 状态 |
|---|---|---|
| `en` | 国际默认回退、开发模板语言 | MVP |
| `zh_Hans` | 简体中文 | MVP |

代码中使用 `Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans')` 表达简体中文，不把简体中文和繁体中文混成一个语言标签。未来可增加 `zh_Hant`、`ja`、`ko` 等语言，但每个语言必须拥有完整的核心翻译和测试。

### 2.2 语言选择优先级

```text
用户手动选择
  > 系统 locale 匹配
    > supportedLocales 中的语言回退
      > 英语模板
```

设置项：

- `跟随系统`；
- `English`；
- `简体中文`。

新安装默认选择“跟随系统”。升级时保留已有用户选择；若旧版本没有设置，则不强制改写为某一语言。

## 3. Flutter 实现规范

使用 Flutter 官方 `gen_l10n` 流程：

- `flutter_localizations`：Material/Cupertino 的平台本地化 delegate；
- `intl`：ICU message、复数、日期/时间/数字格式；
- ARB：源翻译资源和消息元数据；
- `l10n.yaml`：代码生成配置；
- `lib/l10n/generated/app_localizations.dart`：生成文件，不手工编辑。

当前仓库已准备：

```text
l10n.yaml
lib/l10n/app_en.arb
lib/l10n/app_zh.arb（基础 fallback）
lib/l10n/app_zh_Hans.arb
```

Flutter 工程初始化后，在 `pubspec.yaml` 加入：

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter
  intl: any
```

在应用根组件接入：

```dart
MaterialApp(
  locale: localeController.effectiveLocale,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  localeResolutionCallback: resolveSupportedLocale,
);
```

实际项目中必须由 `LocaleController` 提供 `system`/`manual` 模式、持久化和变更通知；widget 不直接读取 SharedPreferences。

## 4. 翻译资源规则

### 4.1 Key 命名

- 使用稳定、语义化、camelCase key，例如 `coolantTemperature`、`dataUnavailable`；
- 不使用页面位置命名，例如 `screen1Text3`；
- key 一旦发布不得为了改文案而重命名；
- 删除 key 前先检查旧布局、profile、导出和第三方 manifest 的引用；
- 业务代码只能使用生成的 `AppLocalizations` getter，不允许直接读取 ARB map。

### 4.2 文案边界

必须进入 ARB 的内容：

- 页面标题、按钮、菜单、错误、权限解释、帮助和安全警告；
- 内置 signal/widget 的显示标签；
- 连接状态、数据质量、DTC 状态和导航摘要文字；
- 记录日期/时间的辅助说明。

不直接翻译或不进入普通 UI 文案的内容：

- `RPM`、`PID 0C`、`Mode 01`、`P0133` 等技术标识；
- ECU/适配器原始响应；
- VIN、设备型号、品牌名和用户输入；
- 用户自定义 profile 中没有翻译的原文。

### 4.3 参数与复数

使用 ICU message，不拼接自然语言：

```json
"samplesRecorded": "{count, plural, =0 {No samples} =1 {1 sample} other {{count} samples}}"
```

对于距离、速度、温度、电压、日期和持续时间：

1. 领域层存储规范化数值和单位；
2. presentation 层根据 locale 格式化；
3. 单位选择由用户设置/车辆 profile 决定；
4. 千位分隔符、小数点、数字形状和日期顺序交给 `intl`/平台格式化；
5. 不把已经格式化的字符串写回数据库。

## 5. LocaleController 与持久化

建议领域模型：

```dart
enum LocaleMode { system, manual }

class LocalePreference {
  final LocaleMode mode;
  final String? languageTag; // e.g. "en" or "zh-Hans"
}
```

持久化键：

```text
locale.mode       = system | manual
locale.language   = en | zh-Hans | ...
```

要求：

- 仅允许选择 `supportedLocales` 中的语言；
- 非法或已移除的语言回退到系统匹配，再回退英语；
- 切换语言不重启采集服务、不重置连接、不修改数据库数据；
- 切换语言后页面、导航栏、错误提示和设置即时刷新；
- 生成日志中记录 locale tag，但不记录用户的其他敏感信息。

## 6. Profile 与第三方组件本地化

车型 profile 的技术 ID 保持稳定，面向用户的 label 可采用语言 map：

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

解析优先级：

```text
profile.localizedLabels[effectiveLocale]
  > profile.localizedLabels[languageCode]
    > profile.label
      > signal catalog fallback
```

第三方组件 manifest 也可以提供 `localizedNames` 和 `localizedDescriptions`，但：

- 必须有默认英文或 manifest 原文；
- 不能覆盖系统危险操作、安全警告和权限文案；
- 不能通过翻译资源注入 HTML、脚本或任意 URL；
- 导入后仍由应用 host 负责显示和权限边界。

## 7. 本地化与驾驶场景 UX

- 关键数值优先于长文案，翻译变长时不得遮挡数值；
- 仪表盘组件需要为中英文分别做最小/最大宽度测试；
- 设置、诊断、安全确认页使用完整可读文案；
- 驾驶模式下保持状态图标、文字和数值同时可用，不能只靠颜色；
- 动态字号增大时允许卡片增高或出现滚动，不得截断安全警告；
- 未来 RTL 语言必须在布局引擎中使用逻辑起止方向，而不是固定 left/right；
- OBD 原始十六进制、数字、单位和代码默认使用可复制文本。

## 8. 测试与质量门禁

### 8.1 自动测试

- 每个核心 ARB key 在首发 locale 都存在；
- `flutter gen-l10n` 无 untranslated message；
- locale resolution 覆盖 `en-US`、`en-GB`、`zh-CN`、`zh-TW` 和未知 locale；
- 复数、日期、时间、数字、百分比和单位格式测试；
- 非法 locale preference 的回退测试；
- profile/widget 的 localized label 回退测试；
- 生成代码不可被业务代码手工修改。

### 8.2 Widget/Golden 测试

至少为 `en` 和 `zh_Hans` 覆盖：

- 首页仪表盘；
- 连接状态和错误；
- DTC 清除确认；
- profile 导入结果；
- 记录列表和导出；
- 设置中的语言选择器；
- 数据过期/不可用/不支持状态。

使用长文案和伪本地化字符串检查溢出、截断、按钮宽度和横屏布局。后续加入 RTL golden 测试，即使首发语言没有 RTL。

### 8.3 翻译流程

1. 开发者新增 key、描述、参数类型和示例；
2. 英语模板先完成；
3. 简体中文必须在合并前完成核心页面翻译；
4. CI 检查 key 集合、参数集合和未翻译消息；
5. 翻译变更由产品/母语审阅者检查；
6. 删除 key 前更新代码、fixture、profile 和文档。

## 9. 隐私、地区与内容合规

- locale 不等于用户所在地，不据此推断驾驶区域或上传位置；
- 地图、导航和单位制可以独立配置；
- 语言切换不改变 OBD 原始数据、记录格式或导出字段名的稳定性；
- 导出文件可包含稳定的技术字段名，另附本地化显示名；
- 第三方翻译资源按不可信输入处理并进行大小/字符校验。

## 10. 验收标准

1. 新安装应用能默认跟随系统语言；
2. 设置中可以在跟随系统、English、简体中文之间切换；
3. 切换后无需重启连接、采集或记录服务；
4. 核心页面没有硬编码用户可见英文/中文字符串；
5. 首发两个 locale 的 ARB key 和参数集合一致；
6. 数字、日期、时间和复数显示符合 locale；
7. 中英文仪表盘均不出现关键数值/安全按钮溢出；
8. profile/component 的本地化标签有确定的回退链；
9. 导出和原始诊断数据仍保留稳定技术字段；
10. CI 能在生成代码前发现缺失翻译。

## 11. 参考文档

- Flutter internationalization：<https://docs.flutter.dev/ui/accessibility-and-internationalization/internationalization>
- Flutter `Localizations` API：<https://api.flutter.dev/flutter/widgets/Localizations-class.html>
- Flutter `MaterialApp` API：<https://api.flutter.dev/flutter/material/MaterialApp-class.html>

## Scaffold implementation notes

当前工程已经初始化为可运行的 Flutter Android 应用。语言偏好通过 `LocalePreferenceStore` 抽象和官方 `shared_preferences` 实现，生产路径使用 `SharedPreferencesAsync`；在没有注册平台插件的测试/预览环境自动回退到内存存储。

`app_zh.arb` 是 Flutter `gen_l10n` 对 `zh_Hans` 要求的基础 fallback 资源；`app_zh_Hans.arb` 提供简体中文脚本变体。两个资源必须保持 key 和 ICU placeholder 一致，生成文件不得手工编辑。

自定义仪表盘的页面名、preset 名、组件名称、编辑器属性、HUD 和错误状态均属于 presentation 文案，不能写入 domain 的稳定技术标识。详细规则见 `CUSTOM_DASHBOARD_SPEC.md`。
## Custom dashboard localization

自定义仪表盘新增以下本地化边界：

- `widget type`、`signal ID`、schema 字段和导出列名保持稳定，不翻译；
- 用户可见的组件名称、属性面板、HUD、页面名和 preset 名称允许本地化；
- profile/第三方 manifest 使用 `localizedLabels` / `localizedNames`，回退顺序为精确 locale → language code → 默认 label → 内置 catalog；
- 单位和数字不直接拼接字符串，由 presentation formatter 根据 locale 与用户单位制生成；
- 复合组件的子组件语义标签也必须本地化，例如“发动机转速，当前 1500 rpm”；
- editor 的 warning、stale、unsupported、binding error 和 migration report 必须使用生成的 `AppLocalizations`；
- 全屏运行时的 HUD 和页面指示器默认短文本，长文本说明放到长按菜单或编辑器面板；
- 第三方翻译资源按不可信输入校验长度、字符和 placeholder，不能改变稳定技术标识。

新增语言时必须为内置 widget 类型、属性枚举和错误状态补齐资源，并通过长文本、动态字号和伪本地化布局测试。

## 2026-09-05 实现补充

- `LocaleController` 的读取结果受 revision 约束，启动期的旧值不能覆盖用户刚选择的语言；mode/language 成对写入按队列排序，dispose 后不通知监听者。
- 新增英语/简体中文错误文案：仪表库加载失败、写入失败、重试、非法范围/精度。组件属性默认使用本地化信号名，用户输入的 label/unit 原样保留而不翻译。
- 当前字符串本地化不代表所有数值/日期/单位换算均已区域化；`toStringAsFixed` 等展示还需后续替换为统一 formatter。系统 RTL、伪本地化和字体缩放压力测试仍属发布门槛。
- 偏好写入失败已在 controller 暴露 error，但设置页专门的错误/重试提示与双字段原子存储仍待实现；不把无插件预览内存 fallback 当作生产持久化保证。
