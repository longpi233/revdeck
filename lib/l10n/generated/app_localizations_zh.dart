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
  String get lockWidget => '锁定组件';

  @override
  String get showWidget => '显示组件';

  @override
  String get bringToFront => '置于顶层';

  @override
  String get sendToBack => '置于底层';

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

  @override
  String get dashboardProjects => '仪表项目';

  @override
  String get dashboardProjectsDescription => '创建和管理多个仪表项目，选择项目后再进入全屏运行模式。';

  @override
  String get newDashboardProject => '新建仪表项目';

  @override
  String get projectName => '仪表项目名称';

  @override
  String get startDashboard => '启动';

  @override
  String get renameDashboard => '重命名仪表项目';

  @override
  String get deleteDashboard => '删除仪表项目';

  @override
  String get managePages => '管理页面';

  @override
  String get pagesLabel => '个页面';

  @override
  String get widgetsLabel => '个组件';

  @override
  String get dashboardPage => '页面';

  @override
  String get confirmDeleteDashboardTitle => '删除仪表项目？';

  @override
  String get confirmDeleteDashboardBody => '此仪表项目及其中的全部页面将被永久删除。';

  @override
  String get confirmDeletePageTitle => '删除页面？';

  @override
  String get confirmDeletePageBody => '此页面及其中的全部组件将被永久删除。';

  @override
  String get dashboardCopied => '仪表项目 JSON 已复制到剪贴板。';

  @override
  String get dashboardImported => '仪表项目已导入。';

  @override
  String get importFailed => '无法导入此仪表项目 JSON。';

  @override
  String get deleteAction => '删除';

  @override
  String get exitDashboard => '退出仪表';

  @override
  String get exitEditing => '退出编辑';

  @override
  String get restoreChanges => '恢复';

  @override
  String get unsavedChanges => '仪表修改尚未保存';

  @override
  String get unsavedChangesDescription => '退出编辑前是否保存当前修改？';

  @override
  String get discardChanges => '放弃修改';

  @override
  String get saveAndExit => '保存并退出';

  @override
  String get dashboardSaved => '仪表项目已保存。';

  @override
  String get saveFailed => '仪表项目保存失败。';

  @override
  String get basicWidgets => '基础组件';

  @override
  String get combinationClusters => '组合仪表';

  @override
  String get combinationClustersDescription => '进入二级菜单选择一套完整的车辆组合仪表样式。';

  @override
  String get chooseClusterStyle => '选择组合仪表样式';

  @override
  String get clusterClassicQuad => '经典四表组合仪表';

  @override
  String get clusterClassicQuadDescription => '两个大指针表、两个小指针表和中间数字车速。';

  @override
  String get clusterAudiSport => '奥迪风格运动仪表';

  @override
  String get clusterAudiSportDescription => '左右两个异形进度条，中间显示车速与转速。';

  @override
  String get clusterTemplate => '组合仪表样式';

  @override
  String get widgetNumericValue => '纯数字';

  @override
  String get widgetArcGauge => '圆形指针表';

  @override
  String get widgetSemiGauge => '半圆指针表';

  @override
  String get widgetHorizontalBar => '水平进度条';

  @override
  String get widgetVerticalBar => '垂直进度条';

  @override
  String get widgetSparkline => '趋势图表';

  @override
  String get widgetStatusBadge => '状态指示';

  @override
  String get widgetNavigationSummary => '导航摘要';

  @override
  String get widgetTripSummary => '行程摘要';

  @override
  String get widgetTextLabel => '文本标签';

  @override
  String get widgetCompositeGauge => '组合仪表';

  @override
  String get widgetContainer => '容器';

  @override
  String get widgetSpacer => '占位组件';

  @override
  String get editWidget => '编辑组件';

  @override
  String get duplicateWidget => '复制组件';

  @override
  String get customName => '自定义显示名称';

  @override
  String get customUnit => '自定义单位';

  @override
  String get showName => '显示名称';

  @override
  String get showValue => '显示数值';

  @override
  String get showUnit => '显示单位';

  @override
  String get lockPosition => '锁定位置';

  @override
  String get chartAutoScale => '自动调整图表范围';

  @override
  String get alertEnabled => '越界警报';

  @override
  String get alertDescription => '当数值超出设定区间时使用警告色提醒。';

  @override
  String get alertMinimum => '警报下限';

  @override
  String get alertMaximum => '警报上限';

  @override
  String get invalidDashboardSettings =>
      '请输入有限数值，确保最大值大于最小值、警报下限不大于上限，小数位数为 0–6 的整数。';

  @override
  String get dashboardLoadFailed => '无法读取仪表项目。原始数据已保留，暂时禁止修改；排除存储问题后请重试。';

  @override
  String get dashboardWriteFailed => '仪表修改尚未保存成功。请在关闭应用前重试。';

  @override
  String get retryDashboardStorage => '重试';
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
  String get lockWidget => '锁定组件';

  @override
  String get showWidget => '显示组件';

  @override
  String get bringToFront => '置于顶层';

  @override
  String get sendToBack => '置于底层';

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

  @override
  String get dashboardProjects => '仪表项目';

  @override
  String get dashboardProjectsDescription => '创建和管理多个仪表项目，选择项目后再进入全屏运行模式。';

  @override
  String get newDashboardProject => '新建仪表项目';

  @override
  String get projectName => '仪表项目名称';

  @override
  String get startDashboard => '启动';

  @override
  String get renameDashboard => '重命名仪表项目';

  @override
  String get deleteDashboard => '删除仪表项目';

  @override
  String get managePages => '管理页面';

  @override
  String get pagesLabel => '个页面';

  @override
  String get widgetsLabel => '个组件';

  @override
  String get dashboardPage => '页面';

  @override
  String get confirmDeleteDashboardTitle => '删除仪表项目？';

  @override
  String get confirmDeleteDashboardBody => '此仪表项目及其中的全部页面将被永久删除。';

  @override
  String get confirmDeletePageTitle => '删除页面？';

  @override
  String get confirmDeletePageBody => '此页面及其中的全部组件将被永久删除。';

  @override
  String get dashboardCopied => '仪表项目 JSON 已复制到剪贴板。';

  @override
  String get dashboardImported => '仪表项目已导入。';

  @override
  String get importFailed => '无法导入此仪表项目 JSON。';

  @override
  String get deleteAction => '删除';

  @override
  String get exitDashboard => '退出仪表';

  @override
  String get exitEditing => '退出编辑';

  @override
  String get restoreChanges => '恢复';

  @override
  String get unsavedChanges => '仪表修改尚未保存';

  @override
  String get unsavedChangesDescription => '退出编辑前是否保存当前修改？';

  @override
  String get discardChanges => '放弃修改';

  @override
  String get saveAndExit => '保存并退出';

  @override
  String get dashboardSaved => '仪表项目已保存。';

  @override
  String get saveFailed => '仪表项目保存失败。';

  @override
  String get basicWidgets => '基础组件';

  @override
  String get combinationClusters => '组合仪表';

  @override
  String get combinationClustersDescription => '进入二级菜单选择一套完整的车辆组合仪表样式。';

  @override
  String get chooseClusterStyle => '选择组合仪表样式';

  @override
  String get clusterClassicQuad => '经典四表组合仪表';

  @override
  String get clusterClassicQuadDescription => '两个大指针表、两个小指针表和中间数字车速。';

  @override
  String get clusterAudiSport => '奥迪风格运动仪表';

  @override
  String get clusterAudiSportDescription => '左右两个异形进度条，中间显示车速与转速。';

  @override
  String get clusterTemplate => '组合仪表样式';

  @override
  String get widgetNumericValue => '纯数字';

  @override
  String get widgetArcGauge => '圆形指针表';

  @override
  String get widgetSemiGauge => '半圆指针表';

  @override
  String get widgetHorizontalBar => '水平进度条';

  @override
  String get widgetVerticalBar => '垂直进度条';

  @override
  String get widgetSparkline => '趋势图表';

  @override
  String get widgetStatusBadge => '状态指示';

  @override
  String get widgetNavigationSummary => '导航摘要';

  @override
  String get widgetTripSummary => '行程摘要';

  @override
  String get widgetTextLabel => '文本标签';

  @override
  String get widgetCompositeGauge => '组合仪表';

  @override
  String get widgetContainer => '容器';

  @override
  String get widgetSpacer => '占位组件';

  @override
  String get editWidget => '编辑组件';

  @override
  String get duplicateWidget => '复制组件';

  @override
  String get customName => '自定义显示名称';

  @override
  String get customUnit => '自定义单位';

  @override
  String get showName => '显示名称';

  @override
  String get showValue => '显示数值';

  @override
  String get showUnit => '显示单位';

  @override
  String get lockPosition => '锁定位置';

  @override
  String get chartAutoScale => '自动调整图表范围';

  @override
  String get alertEnabled => '越界警报';

  @override
  String get alertDescription => '当数值超出设定区间时使用警告色提醒。';

  @override
  String get alertMinimum => '警报下限';

  @override
  String get alertMaximum => '警报上限';

  @override
  String get invalidDashboardSettings =>
      '请输入有限数值，确保最大值大于最小值、警报下限不大于上限，小数位数为 0–6 的整数。';

  @override
  String get dashboardLoadFailed => '无法读取仪表项目。原始数据已保留，暂时禁止修改；排除存储问题后请重试。';

  @override
  String get dashboardWriteFailed => '仪表修改尚未保存成功。请在关闭应用前重试。';

  @override
  String get retryDashboardStorage => '重试';
}
