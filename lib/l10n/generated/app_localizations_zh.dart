// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'OBD 仪表盘';

  @override
  String get systemDefault => '跟随系统';

  @override
  String get english => '英语';

  @override
  String get simplifiedChinese => '简体中文';

  @override
  String get language => '语言';

  @override
  String get dashboard => '仪表盘';

  @override
  String get dashboardEditor => '仪表盘编辑器';

  @override
  String get connections => '连接';

  @override
  String get diagnostics => '诊断';

  @override
  String get recordings => '记录';

  @override
  String get settings => '设置';

  @override
  String get connect => '连接';

  @override
  String get disconnect => '断开连接';

  @override
  String get reconnect => '重新连接';

  @override
  String get startRecording => '开始记录';

  @override
  String get stopRecording => '停止记录';

  @override
  String get engineRpm => '发动机转速';

  @override
  String get vehicleSpeed => '车速';

  @override
  String get coolantTemperature => '冷却液温度';

  @override
  String get engineLoad => '发动机负载';

  @override
  String get intakeAirTemperature => '进气温度';

  @override
  String get batteryVoltage => '控制模块电压';

  @override
  String get navigation => '导航';

  @override
  String get nextTurn => '下一个路口';

  @override
  String get distanceRemaining => '剩余距离';

  @override
  String get timeRemaining => '剩余时间';

  @override
  String get dataStale => '数据已过期';

  @override
  String get dataUnavailable => '数据不可用';

  @override
  String get unsupported => '不支持';

  @override
  String get readDtc => '读取故障码';

  @override
  String get clearDtc => '清除故障码';

  @override
  String get clearDtcWarning => '清除故障码可能会熄灭故障指示灯，但不会修复根本故障。请仅在车辆安全停稳后继续。';

  @override
  String get cancel => '取消';

  @override
  String get confirm => '确认';

  @override
  String get profileImport => '导入车型配置';

  @override
  String get profileImportSuccess => '车型配置导入成功';

  @override
  String get profileImportFailed => '车型配置导入失败';

  @override
  String samplesRecorded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已记录 $count 条采样',
      zero: '暂无采样',
    );
    return '$_temp0';
  }

  @override
  String get connected => '已连接';

  @override
  String get disconnected => '未连接';

  @override
  String get connecting => '正在连接';

  @override
  String get handshaking => '正在初始化适配器';

  @override
  String get simulatorAdapter => '模拟适配器';

  @override
  String get lastUpdated => '最后更新';

  @override
  String get navigationUnavailable => '导航数据不可用';

  @override
  String get providerNotConfigured => '尚未配置导航 provider';

  @override
  String get tripSummary => '行程摘要';

  @override
  String get recordingNotStarted => '尚未开始记录';

  @override
  String get readOnlySimulator => '只读模拟器模式';

  @override
  String get noFaultCodes => '未报告故障码';

  @override
  String get clearDtcDisabled => '当前框架暂未启用清除故障码';

  @override
  String get connectionReady => '适配器已就绪';

  @override
  String get connectionFailed => '连接失败';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get languageManual => '使用应用语言';

  @override
  String get currentLanguage => '当前语言';

  @override
  String get architecturePreview => '架构预览';

  @override
  String get architecturePreviewBody =>
      '当前框架使用模拟器，Android 传输层和 OBD 协议 provider 将在后续实现。';

  @override
  String get connectionNotImplemented => '传输 provider 待实现';

  @override
  String get diagnosticsScaffoldBody => 'DTC 读取/清除用例已隔离在诊断边界之后。';

  @override
  String get recordingsScaffoldBody => 'SQLite 行程存储和导出 writer 将在记录边界之后实现。';

  @override
  String get exportData => '导出数据';

  @override
  String get materialFluentTheme => 'Material 3 + Fluent-inspired 主题';

  @override
  String get materialFluentThemeBody =>
      'Material 组件提供基础能力，仪表盘 token 增加亚克力层次和适合扫读的高对比度。';

  @override
  String get dashboardEditorScaffoldBody =>
      '布局编辑器边界已准备好，后续接入网格、拖拽、缩放、绑定、撤销和重做操作。';

  @override
  String get navigationPreview => '导航预览';

  @override
  String get navigationPreviewBody => '后续导航提供方将显示下个路口距离、剩余时间和路线详情。';

  @override
  String get waitingForTelemetry => '等待遥测数据';

  @override
  String get exportDashboard => '复制仪表盘 JSON';

  @override
  String get importDashboard => '导入仪表盘 JSON';

  @override
  String get renameDashboardPage => '重命名页面';

  @override
  String get dashboardJsonInput => '仪表盘 JSON';

  @override
  String get gridCellSize => '网格单元格尺寸';

  @override
  String get widgetMin => '最小值';

  @override
  String get widgetMax => '最大值';

  @override
  String get widgetPrecision => '精度';

  @override
  String get widgetAccent => '强调色';

  @override
  String get editDashboard => '编辑仪表盘';

  @override
  String get resetDashboard => '重置仪表盘';

  @override
  String get exitFullscreen => '退出全屏';

  @override
  String get dashboardRuntimeMenu => '仪表盘操作';

  @override
  String get saveDashboard => '保存仪表盘';

  @override
  String get addWidget => '添加组件';

  @override
  String get removeWidget => '删除组件';

  @override
  String get undo => '撤销';

  @override
  String get redo => '重做';

  @override
  String get newDashboardPage => '新建页面';

  @override
  String get deleteDashboardPage => '删除页面';

  @override
  String get selectWidget => '请选择组件';

  @override
  String get widgetType => '组件类型';

  @override
  String get binding => '数据绑定';

  @override
  String get dashboardGridOverlay => '网格辅助线';

  @override
  String get dashboardNoWidgets => '此页面暂无组件';
}

/// The translations for Chinese, using the Han script (`zh_Hans`).
class AppLocalizationsZhHans extends AppLocalizationsZh {
  AppLocalizationsZhHans() : super('zh_Hans');

  @override
  String get appTitle => 'OBD 仪表盘';

  @override
  String get systemDefault => '跟随系统';

  @override
  String get english => '英语';

  @override
  String get simplifiedChinese => '简体中文';

  @override
  String get language => '语言';

  @override
  String get dashboard => '仪表盘';

  @override
  String get dashboardEditor => '仪表盘编辑器';

  @override
  String get connections => '连接';

  @override
  String get diagnostics => '诊断';

  @override
  String get recordings => '记录';

  @override
  String get settings => '设置';

  @override
  String get connect => '连接';

  @override
  String get disconnect => '断开连接';

  @override
  String get reconnect => '重新连接';

  @override
  String get startRecording => '开始记录';

  @override
  String get stopRecording => '停止记录';

  @override
  String get engineRpm => '发动机转速';

  @override
  String get vehicleSpeed => '车速';

  @override
  String get coolantTemperature => '冷却液温度';

  @override
  String get engineLoad => '发动机负载';

  @override
  String get intakeAirTemperature => '进气温度';

  @override
  String get batteryVoltage => '控制模块电压';

  @override
  String get navigation => '导航';

  @override
  String get nextTurn => '下一个路口';

  @override
  String get distanceRemaining => '剩余距离';

  @override
  String get timeRemaining => '剩余时间';

  @override
  String get dataStale => '数据已过期';

  @override
  String get dataUnavailable => '数据不可用';

  @override
  String get unsupported => '不支持';

  @override
  String get readDtc => '读取故障码';

  @override
  String get clearDtc => '清除故障码';

  @override
  String get clearDtcWarning => '清除故障码可能会熄灭故障指示灯，但不会修复根本故障。请仅在车辆安全停稳后继续。';

  @override
  String get cancel => '取消';

  @override
  String get confirm => '确认';

  @override
  String get profileImport => '导入车型配置';

  @override
  String get profileImportSuccess => '车型配置导入成功';

  @override
  String get profileImportFailed => '车型配置导入失败';

  @override
  String samplesRecorded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已记录 $count 条采样',
      zero: '暂无采样',
    );
    return '$_temp0';
  }

  @override
  String get connected => '已连接';

  @override
  String get disconnected => '未连接';

  @override
  String get connecting => '正在连接';

  @override
  String get handshaking => '正在初始化适配器';

  @override
  String get simulatorAdapter => '模拟适配器';

  @override
  String get lastUpdated => '最后更新';

  @override
  String get navigationUnavailable => '导航数据不可用';

  @override
  String get providerNotConfigured => '尚未配置导航 provider';

  @override
  String get tripSummary => '行程摘要';

  @override
  String get recordingNotStarted => '尚未开始记录';

  @override
  String get readOnlySimulator => '只读模拟器模式';

  @override
  String get noFaultCodes => '未报告故障码';

  @override
  String get clearDtcDisabled => '当前框架暂未启用清除故障码';

  @override
  String get connectionReady => '适配器已就绪';

  @override
  String get connectionFailed => '连接失败';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get languageManual => '使用应用语言';

  @override
  String get currentLanguage => '当前语言';

  @override
  String get architecturePreview => '架构预览';

  @override
  String get architecturePreviewBody =>
      '当前框架使用模拟器，Android 传输层和 OBD 协议 provider 将在后续实现。';

  @override
  String get connectionNotImplemented => '传输 provider 待实现';

  @override
  String get diagnosticsScaffoldBody => 'DTC 读取/清除用例已隔离在诊断边界之后。';

  @override
  String get recordingsScaffoldBody => 'SQLite 行程存储和导出 writer 将在记录边界之后实现。';

  @override
  String get exportData => '导出数据';

  @override
  String get materialFluentTheme => 'Material 3 + Fluent-inspired 主题';

  @override
  String get materialFluentThemeBody =>
      'Material 组件提供基础能力，仪表盘 token 增加亚克力层次和适合扫读的高对比度。';

  @override
  String get dashboardEditorScaffoldBody =>
      '布局编辑器边界已准备好，后续接入网格、拖拽、缩放、绑定、撤销和重做操作。';

  @override
  String get navigationPreview => '导航预览';

  @override
  String get navigationPreviewBody => '后续导航提供方将显示下个路口距离、剩余时间和路线详情。';

  @override
  String get waitingForTelemetry => '等待遥测数据';

  @override
  String get exportDashboard => '复制仪表盘 JSON';

  @override
  String get importDashboard => '导入仪表盘 JSON';

  @override
  String get renameDashboardPage => '重命名页面';

  @override
  String get dashboardJsonInput => '仪表盘 JSON';

  @override
  String get gridCellSize => '网格单元格尺寸';

  @override
  String get widgetMin => '最小值';

  @override
  String get widgetMax => '最大值';

  @override
  String get widgetPrecision => '精度';

  @override
  String get widgetAccent => '强调色';

  @override
  String get editDashboard => '编辑仪表盘';

  @override
  String get resetDashboard => '重置仪表盘';

  @override
  String get exitFullscreen => '退出全屏';

  @override
  String get dashboardRuntimeMenu => '仪表盘操作';

  @override
  String get saveDashboard => '保存仪表盘';

  @override
  String get addWidget => '添加组件';

  @override
  String get removeWidget => '删除组件';

  @override
  String get undo => '撤销';

  @override
  String get redo => '重做';

  @override
  String get newDashboardPage => '新建页面';

  @override
  String get deleteDashboardPage => '删除页面';

  @override
  String get selectWidget => '请选择组件';

  @override
  String get widgetType => '组件类型';

  @override
  String get binding => '数据绑定';

  @override
  String get dashboardGridOverlay => '网格辅助线';

  @override
  String get dashboardNoWidgets => '此页面暂无组件';
}
