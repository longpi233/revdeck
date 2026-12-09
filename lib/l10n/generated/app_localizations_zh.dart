// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'RevDeck';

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
  String get clearDtcWarning =>
      '清除已存储和待确认的排放故障码可能会重置就绪监测状态并删除冻结帧数据。清除故障码无法修复故障。永久故障码会保留，直到车辆确认故障已修复。';

  @override
  String get cancel => '取消';

  @override
  String get confirm => '确认';

  @override
  String get profileImport => '导入配置';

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
  String get elmLoopbackAdapter => 'ELM327 回环适配器';

  @override
  String get elmLoopbackAdapterDescription =>
      '用脚本化适配器跑通 传输→ELM327→解码 全链路，供开发验证，无需真实硬件。';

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
  String get simulatorMode => '模拟器模式';

  @override
  String get noFaultCodes => '未报告故障码';

  @override
  String get clearDtcDisabled => '此连接不支持清除故障码。';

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
  String get diagnosticsConnect => '连接适配器后可读取故障码。';

  @override
  String get diagnosticsUnsupported => '此数据源不支持读取故障码。';

  @override
  String get diagnosticsNotRead => '尚未读取故障码。';

  @override
  String get diagnosticsReading => '正在读取故障码…';

  @override
  String get diagnosticsEmpty => '未报告故障码。';

  @override
  String get diagnosticsReadError => '读取故障码失败。';

  @override
  String diagnosticsCodeCount(int count) {
    return '$count 条故障码';
  }

  @override
  String get diagnosticsStored => '已存储';

  @override
  String get diagnosticsPending => '待确认';

  @override
  String get diagnosticsPermanent => '永久';

  @override
  String diagnosticsAdapter(String banner) {
    return '适配器：$banner';
  }

  @override
  String diagnosticsProtocol(String protocol) {
    return '协议：$protocol';
  }

  @override
  String get intakeManifoldPressure => '进气歧管压力';

  @override
  String get timingAdvance => '点火提前角';

  @override
  String get mafAirFlow => '进气质量流量';

  @override
  String get throttlePosition => '节气门开度';

  @override
  String get fuelTankLevel => '燃油液位';

  @override
  String get controlModuleVoltage => '控制模块电压';

  @override
  String get engineOilTemperature => '机油温度';

  @override
  String get shortTermFuelTrimB1 => '短期燃油修正（第 1 缸组）';

  @override
  String get longTermFuelTrimB1 => '长期燃油修正（第 1 缸组）';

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
  String get clusterTwinDial => '双炮筒组合仪表';

  @override
  String get clusterTwinDialDescription => '参考宝马/奔驰经典双圆盘布局，中间显示冷却液、负载等辅助读数。';

  @override
  String get clusterDigitalDash => '数字座舱';

  @override
  String get clusterDigitalDashDescription =>
      '参考特斯拉/大众 ID 数字座舱：中央大数字车速，两侧细长仪表条，底部状态信息条。';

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

  @override
  String get pressBackAgainToExit => '再按一次返回退出仪表盘';

  @override
  String get reorderPages => '调整页面顺序';

  @override
  String get importFromFile => '从文件导入';

  @override
  String get pasteJson => '粘贴 JSON';

  @override
  String get filePickerUnavailable => '此设备暂不支持文件选择。';

  @override
  String get keepSquare => '保持组件为正方形';

  @override
  String get statusNormalText => '正常文本';

  @override
  String get statusWarningText => '警告文本';

  @override
  String get statusCriticalText => '严重文本';

  @override
  String get statusWarningAt => '警告阈值';

  @override
  String get statusCriticalAt => '严重阈值';

  @override
  String get labelColor => '名称颜色';

  @override
  String get valueColor => '数值颜色';

  @override
  String get backgroundColor => '背景颜色';

  @override
  String get borderColor => '边框颜色';

  @override
  String get warningColor => '警告颜色';

  @override
  String get slotSettings => '槽位设置';

  @override
  String get editSlot => '编辑槽位';

  @override
  String get showSlotName => '显示槽位名称';

  @override
  String get showSlotValue => '显示槽位数值';

  @override
  String get showSlotUnit => '显示槽位单位';

  @override
  String get slotLabel => '槽位名称';

  @override
  String get slotUnit => '槽位单位';

  @override
  String get slotMin => '槽位最小值';

  @override
  String get slotMax => '槽位最大值';

  @override
  String get gaugeTicks => '指针刻度';

  @override
  String get needleStyle => '指针样式';

  @override
  String get needleOuter => '外半截指针';

  @override
  String get needleCenter => '中心指针';

  @override
  String get showChartAxis => '显示图表坐标轴';

  @override
  String get widgetAlign => '数值对齐';

  @override
  String get alignLeft => '靠左';

  @override
  String get alignCenter => '居中';

  @override
  String get alignRight => '靠右';

  @override
  String get turnDistance => '距转向距离';

  @override
  String get tripDuration => '行驶时长';

  @override
  String get tripDistance => '行驶距离';

  @override
  String get averageSpeed => '平均车速';

  @override
  String get maximumSpeed => '最高车速';

  @override
  String get sampleCount => '采样点';

  @override
  String get obdConnectionTitle => 'OBD 适配器连接';

  @override
  String get obdBluetoothSpp => '经典蓝牙 SPP';

  @override
  String get obdBluetoothLe => '低功耗蓝牙（BLE）';

  @override
  String get obdScanBle => '扫描 BLE 适配器';

  @override
  String get obdNoBle =>
      '未找到 BLE 适配器。请给 Vgate、OBDGate、ELM327 BLE 或使用 Nordic UART（NUS）的 OBD 适配器通电后扫描。仅支持有公开文档的 GATT 配置。';

  @override
  String get obdBlePermission =>
      '请允许附近设备权限以使用 BLE 适配器。Android 11 及更早版本扫描时需要位置权限。';

  @override
  String get obdBleDiscoveryFailed => '无法扫描 BLE 适配器。请检查蓝牙开关和权限。';

  @override
  String get obdSelectBle => '请先扫描并选择 BLE 适配器。';

  @override
  String get obdUnsupportedGattProfile => '此适配器未提供受支持的 BLE OBD GATT 配置。';

  @override
  String get obdWifiTcp => 'Wi-Fi TCP';

  @override
  String get obdBluetoothPermission => '请允许附近设备权限，以列出和连接已配对的适配器。';

  @override
  String get obdDiscoveryFailed => '无法读取已配对设备，请检查蓝牙开关与权限。';

  @override
  String get obdSelectPaired => '请先选择已配对的适配器。';

  @override
  String get obdInvalidEndpoint => '请输入有效的主机地址和 1–65535 范围内的端口。';

  @override
  String get obdSessionFailed => '连接中断或车辆未响应。请检查适配器、点火状态和网络，然后重新连接。';

  @override
  String get obdPairedHelp => '请先在安卓蓝牙设置中配对 ELM327。此列表不扫描新设备。';

  @override
  String get obdRefreshPaired => '刷新已配对设备';

  @override
  String get obdNoPaired => '尚未选择已配对的适配器。';

  @override
  String get obdWifiHelp => '请先连接适配器的 Wi-Fi，再输入其 TCP 地址。';

  @override
  String get obdHost => '主机 / IP 地址';

  @override
  String get obdPort => 'TCP 端口';

  @override
  String get obdTechnicalDetails => '技术详情';

  @override
  String get obdOpenSettings => '打开应用设置';

  @override
  String get obdReadOnlyNotice =>
      '收到车辆 PID 回复后才会显示就绪。请在车辆安全停稳时配置连接。可在诊断页面清除故障码。';

  @override
  String get obdUsbSerial => 'USB 串口';

  @override
  String get obdRefreshUsb => '刷新 USB 适配器';

  @override
  String get obdNoUsb => '未找到 USB 串口适配器。请接入适配器后刷新。';

  @override
  String get obdUsbDiscoveryFailed => '无法列出 USB 串口适配器。请检查 USB 连接后刷新。';

  @override
  String get obdSelectUsb => '请先选择已接入的 USB 串口适配器。';

  @override
  String get obdUsbPermission => '未获得 USB 访问权限。请点击连接以重新请求权限。';

  @override
  String get obdUsbBaudRate => 'USB 波特率';

  @override
  String get obdAdapterProfile => '适配器配置';

  @override
  String get obdProfileAuto => '自动';

  @override
  String get obdProfileStandard => 'ELM327 标准';

  @override
  String get obdProfileCloneSafe => 'ELM327 兼容模式';

  @override
  String get obdProfileObdGate => 'OBDGate / Vgate';

  @override
  String get obdProfileStn => 'STN / OBDLink';

  @override
  String get obdProtocol => 'OBD 协议';

  @override
  String get obdProtocolAuto => '自动 (ATSP0)';

  @override
  String get slotCenter => '中央读数';

  @override
  String get widgetDtcSummary => '故障码摘要';

  @override
  String get clusterTrackDigital => '赛道数字组合仪表';

  @override
  String get clusterTrackDigitalDescription => '顶部换挡灯风格转速条、大号数字车速与关键状态条。';

  @override
  String get inspectorDataTab => '数据';

  @override
  String get inspectorDisplayTab => '外观';

  @override
  String get inspectorAlertsTab => '警报';

  @override
  String get inspectorLayoutTab => '布局';

  @override
  String get inspectorPanel => '属性面板';

  @override
  String get snapToGrid => '网格吸附';

  @override
  String get alignmentGuides => '对齐辅助线';

  @override
  String get canvasSettings => '画布与网格';

  @override
  String get canvasBackground => '画布背景色';

  @override
  String get gridSizingMode => '网格尺寸模式';

  @override
  String get gridModeAdaptive => '自适应密度';

  @override
  String get gridModeFixed => '固定单元格尺寸';

  @override
  String get gridTargetDensity => '短边目标格数';

  @override
  String get gridGap => '单元格间距 (dp)';

  @override
  String get zoomIn => '放大画布';

  @override
  String get zoomOut => '缩小画布';

  @override
  String get zoomReset => '重置缩放';

  @override
  String get previewDataMode => '预览数据';

  @override
  String get previewLive => '实时遥测';

  @override
  String get previewNormal => '正常巡航';

  @override
  String get previewSport => '高转运动';

  @override
  String get previewWarning => '警告状态';

  @override
  String get previewCritical => '严重/红线';

  @override
  String get previewStale => '过期信号';

  @override
  String get previewNoData => '无数据';

  @override
  String get redlineThreshold => '红线值';

  @override
  String get warningThreshold => '警告阈值';

  @override
  String get criticalThreshold => '严重阈值';

  @override
  String get customText => '显示文本';

  @override
  String get positionX => '列位置 (X)';

  @override
  String get positionY => '行位置 (Y)';

  @override
  String get sizeWidth => '宽度 (列)';

  @override
  String get sizeHeight => '高度 (行)';

  @override
  String get centerHorizontally => '水平居中';

  @override
  String get centerVertically => '垂直居中';

  @override
  String get moveForward => '上移一层';

  @override
  String get moveBackward => '下移一层';

  @override
  String get unlockWidget => '解锁组件';

  @override
  String get duplicateDashboard => '复制仪表项目';

  @override
  String get duplicatePage => '复制页面';

  @override
  String get createFromTemplate => '初始模板';

  @override
  String get templateBlank => '空白画布';

  @override
  String get templateDefaultDriving => '默认驾驶仪表';

  @override
  String get templateSportCluster => '运动组合仪表';

  @override
  String get overlapWarning => '与其他组件重叠';

  @override
  String get widgetCategoriesGauges => '指针与进度条';

  @override
  String get widgetCategoriesInfo => '摘要与标签';

  @override
  String get drivingMode => '驾驶模式锁定';

  @override
  String get drivingModeDescription => '驾驶期间锁定仪表盘编辑和故障码清除。';

  @override
  String get drivingModeBlockedEdit => '驾驶模式下已锁定编辑，请在车辆安全停稳后关闭驾驶模式。';

  @override
  String get themeMode => '主题外观';

  @override
  String get themeDark => '深色';

  @override
  String get themeLight => '浅色';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get simulatorScenario => '模拟器场景';

  @override
  String get scenarioCruising => '日常巡航';

  @override
  String get scenarioSpirited => '高转运动';

  @override
  String get scenarioOverheating => '高温告警';

  @override
  String get scenarioDegraded => '信号异常/过期';

  @override
  String get recordingActive => '正在记录行程';

  @override
  String get recordingOperationFailed => '无法完成记录，请在行程记录中查看详情。';

  @override
  String get driveSessions => '历史行程记录';

  @override
  String get noDriveSessions => '暂无行程记录';

  @override
  String get exportCsvCopied => '行程 CSV 已复制到剪贴板。';

  @override
  String get exportJsonCopied => '行程 JSON 已复制到剪贴板。';

  @override
  String get deleteSessionTitle => '删除行程记录？';

  @override
  String get deleteSessionBody => '该行程记录及其全部遥测采样将被永久删除。';

  @override
  String get qualityEstimated => '估算';

  @override
  String get qualityTimeout => '超时';

  @override
  String get qualityOutOfRange => '超范围';

  @override
  String get alertActiveLabel => '警报';

  @override
  String get applyChanges => '应用';

  @override
  String get closeInspector => '收起属性面板';

  @override
  String get openInspector => '编辑属性';

  @override
  String get widgetPropertiesHint => '在画布上点选任意组件，即可配置数据绑定、外观样式、警报区间与精确网格位置。';

  @override
  String get localeSaveFailed => '语言偏好保存失败。';

  @override
  String get recordingSourceObd => 'OBD';

  @override
  String get recordingSourceSimulator => '模拟器';

  @override
  String get recordingSourceUnknown => '来源未知';

  @override
  String get sessionSummary => '行程摘要';

  @override
  String get sessionSummaryFailed => '无法加载行程摘要。';

  @override
  String sessionUsableSamples(int count) {
    return '$count 条有效采样';
  }

  @override
  String get sessionNoUsableSamples => '没有有效的测量值。';

  @override
  String sessionSignalStats(
    String min,
    String average,
    String max,
    String unit,
  ) {
    return '最小 $min · 平均 $average · 最大 $max $unit';
  }

  @override
  String get sessionExportPrivacy => '导出隐私';

  @override
  String get sessionExportPrivacyNotice =>
      '导出内容包含时间戳和驾驶数据。原始诊断报文可能包含车辆标识。请在分享前查看导出内容。';

  @override
  String get sessionExportRedact => '隐藏原始诊断数据和适配器名称';

  @override
  String get sessionExportSave => '保存到文件';

  @override
  String get sessionExportCopy => '复制到剪贴板';

  @override
  String get sessionExportSaved => '行程已保存到文件。';

  @override
  String get sessionExportFallback => '无法保存到文件，行程已复制到剪贴板。';

  @override
  String get sessionExportFailed => '无法导出行程。';

  @override
  String get sessionStorageCleanup => '存储与清理';

  @override
  String get sessionDeleteSimulator => '删除模拟器行程';

  @override
  String get sessionDeleteSimulatorConfirm => '要从此设备删除所有已结束的模拟器行程及其采样数据吗？';

  @override
  String get sessionDeleteOlder => '清理 30 天前的行程';

  @override
  String get sessionDeleteOlderConfirm => '要从此设备删除 30 天前开始且已结束的行程及其采样数据吗？';

  @override
  String get scenarioParked => '驻车';

  @override
  String get clearDtcConfirmStationary => '车辆已安全停放并保持静止';

  @override
  String get clearDtcConfirmWarning => '我明白清除故障码无法修复故障';

  @override
  String get clearDtcConfirmationsRequired => '必须勾选两项安全确认。';

  @override
  String get clearDtcDrivingLocked => '清除故障码前，请在车辆安全停稳后关闭驾驶模式锁定。';

  @override
  String get clearDtcMoving => '请将车辆安全停稳后再清除故障码。';

  @override
  String get clearDtcSpeedUnavailable => '需要实时车速读数才能清除故障码。';

  @override
  String get clearDtcRecordingActive => '请先结束行程记录，再清除故障码。';

  @override
  String get clearDtcConnect => 'OBD 连接就绪后才能清除故障码。';

  @override
  String get clearDtcBusy => '请等待当前诊断操作完成。';

  @override
  String get diagnosticsUnknownCode => '无法识别的故障码格式';

  @override
  String get diagnosticsAuditHistory => '审计历史';

  @override
  String get diagnosticsAuditEmpty => '暂无清除故障码的记录。';

  @override
  String get diagnosticsAuditUnavailable => '清除故障码的审计日志不可用。';

  @override
  String get diagnosticsAuditSuccess => '成功';

  @override
  String get diagnosticsAuditBlocked => '已阻止';

  @override
  String get diagnosticsAuditFailed => '失败';

  @override
  String get diagnosticsAuditUnconfirmed => '适配器未确认已清除故障码。';

  @override
  String get diagnosticsAuditRefreshFailed => '清除后无法刷新故障码列表。';

  @override
  String get diagnosticsAuditCountUnknown => '无法统计已清除的故障码数量。';

  @override
  String get vehicleProfiles => '车辆配置';

  @override
  String get profilePickFile => '选择 JSON 文件';

  @override
  String get profileRollback => '恢复上一个配置';

  @override
  String get profileLoadFailed => '无法加载车辆配置。';

  @override
  String profileSignalCount(int count) {
    return '$count 个信号';
  }

  @override
  String get profileBundled => '内置';

  @override
  String get profileImportedSource => '已导入';

  @override
  String get profileActive => '使用中';

  @override
  String get profileReadOnly => '只读 Mode 01';

  @override
  String get profileCompatibilityMatched => '适配器和协议匹配';

  @override
  String get profileCompatibilityUnconfirmed => '兼容性待确认';

  @override
  String get profileCompatibilityMismatch => '兼容性不匹配';

  @override
  String get profileMismatchWarning => '此配置的适配器或协议要求与当前连接不同。部分信号可能不可用或不准确。';

  @override
  String profileProtocols(String values) {
    return '协议：$values';
  }

  @override
  String profileAdapters(String values) {
    return '适配器系列：$values';
  }

  @override
  String profileVehicleHints(String values) {
    return '适用车辆提示：$values';
  }

  @override
  String get profileSignalSupported => '车辆支持';

  @override
  String get profileSignalUnsupported => '车辆不支持';

  @override
  String get profileManualSignal => '手动';

  @override
  String get profileActivate => '启用';

  @override
  String get profileSaveJson => '保存 JSON';

  @override
  String get profileCopyJson => '复制 JSON';

  @override
  String get profileJsonSaved => '已保存配置 JSON。';

  @override
  String get profileJsonCopied => '已复制配置 JSON。';

  @override
  String get profileImported => '已导入车辆配置。';

  @override
  String get profileJsonInput => '车辆配置 JSON';

  @override
  String get profileDeleteTitle => '删除车辆配置？';

  @override
  String profileDeleteBody(String name) {
    return '要删除“$name”吗？若正在使用此配置，应用将切换至内置配置。';
  }

  @override
  String get profileOperationFailed => '无法完成车辆配置操作。';

  @override
  String get profileDuplicate => '此 ID 的配置已存在。';

  @override
  String get profileBundledProtected => '此 ID 属于内置配置。';

  @override
  String get profileTooLarge => '配置超过 2 MiB 大小上限。';

  @override
  String get profileTooComplex => '配置超过 JSON 嵌套深度或节点数量上限。';

  @override
  String get profileInvalidJson => '请输入有效的 UTF-8 JSON 配置。';

  @override
  String profileInvalidField(String field) {
    return '$field 处的配置字段缺失或无效。';
  }

  @override
  String profileInvalidId(String field) {
    return '$field 处的 ID 无效或为保留值。';
  }

  @override
  String get profileInvalidVersion => '请输入有效的配置版本，例如 1.0.0。';

  @override
  String profileInvalidRequest(String field) {
    return '仅允许只读 Mode 01 信号 PID。请检查 $field。';
  }

  @override
  String profileInvalidUnit(String field) {
    return '$field 处的信号单位无效。';
  }

  @override
  String profileInvalidDecoder(String field) {
    return '$field 处的解码器或字节范围无效。';
  }

  @override
  String profileInvalidFormula(String field) {
    return '$field 处的算术公式无效或过于复杂。';
  }

  @override
  String profileInvalidRange(String field) {
    return '$field 处的数值范围无效。';
  }

  @override
  String profileDuplicateField(String field) {
    return '$field 处存在重复的字段或信号 ID。';
  }

  @override
  String diagnosticsAuditClearedCount(int count) {
    return '已清除 $count 个故障码';
  }

  @override
  String get recordedSignals => '选择记录的信号';

  @override
  String get allSignals => '全部信号';

  @override
  String get dynamicMonetColor => '莫奈动态取色';

  @override
  String get dynamicMonetColorDescription => '在 Android 12+ 上自动提取系统壁纸主题色';

  @override
  String get themeColorPreset => '预设主题色';

  @override
  String get widgetProgressBar => '进度条';

  @override
  String get barOrientation => '进度条方向';

  @override
  String get barOrientationAuto => '自动（随宽高切换）';

  @override
  String get barOrientationHorizontal => '水平';

  @override
  String get barOrientationVertical => '垂直';

  @override
  String get transparentOverlay => '透明预览开关';

  @override
  String get confirmRestoreTitle => '恢复到已保存的布局？';

  @override
  String get confirmRestoreBody => '确定放弃本次未保存的全部修改并恢复到上次保存的状态吗？';

  @override
  String get signalCategoryAll => '全部';

  @override
  String get signalCategoryPowertrain => '动力系统';

  @override
  String get signalCategorySpeedAndLoad => '车速与负载';

  @override
  String get signalCategoryThermal => '温度传感';

  @override
  String get signalCategoryIntakeAndFuel => '进气与燃油';

  @override
  String get signalCategoryElectrical => '电源电压';

  @override
  String get signalCategoryCustom => '自定义 / 车型扩展';

  @override
  String get searchSignalsHint => '按名称、ID 或单位搜索信号';

  @override
  String get selectSignal => '选择信号';

  @override
  String get addSignals => '添加信号';

  @override
  String addSignalCount(int count) {
    return '添加 ($count)';
  }

  @override
  String get noMatchingSignals => '没有匹配的信号';

  @override
  String get addSignalAction => '添加信号';

  @override
  String selectedSignalsCount(int count) {
    return '已添加 $count 项';
  }

  @override
  String get viewChart => '查看曲线图';

  @override
  String get sessionChartTitle => '行程数据曲线';

  @override
  String get chartZoomIn => '放大曲线';

  @override
  String get chartZoomOut => '缩小曲线';

  @override
  String get chartResetZoom => '重置视图';

  @override
  String get normalizedScaleHint => '多信号叠加采用归一化刻度 (0%–100%)，单选时显示真实刻度';

  @override
  String get chartInspectHint => '双指缩放、左右拖动平移，点击曲线查看具体数值';

  @override
  String get chartNoData => '所选信号暂无可用数值采样';

  @override
  String get diagnosticsAuditInterrupted => '已中断（结果未知）';

  @override
  String get diagnosticsSaveFailedWarning => '故障码已读取，但未能保存到本地。';

  @override
  String get themePresetCobalt => '钴蓝';

  @override
  String get themePresetEmerald => '翡翠绿';

  @override
  String get themePresetAmberSport => '琥珀运动';

  @override
  String get themePresetCrimsonTrack => '绯红赛道';

  @override
  String get themePresetViolet => '紫罗兰';

  @override
  String get themePresetCyan => '青蓝';
}

/// The translations for Chinese, using the Han script (`zh_Hans`).
class AppLocalizationsZhHans extends AppLocalizationsZh {
  AppLocalizationsZhHans() : super('zh_Hans');

  @override
  String get appTitle => 'RevDeck';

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
  String get clearDtcWarning =>
      '清除已存储和待确认的排放故障码可能会重置就绪监测状态并删除冻结帧数据。清除故障码无法修复故障。永久故障码会保留，直到车辆确认故障已修复。';

  @override
  String get cancel => '取消';

  @override
  String get confirm => '确认';

  @override
  String get profileImport => '导入配置';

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
  String get elmLoopbackAdapter => 'ELM327 回环适配器';

  @override
  String get elmLoopbackAdapterDescription =>
      '用脚本化适配器跑通 传输→ELM327→解码 全链路，供开发验证，无需真实硬件。';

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
  String get simulatorMode => '模拟器模式';

  @override
  String get noFaultCodes => '未报告故障码';

  @override
  String get clearDtcDisabled => '此连接不支持清除故障码。';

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
  String get diagnosticsConnect => '连接适配器后可读取故障码。';

  @override
  String get diagnosticsUnsupported => '此数据源不支持读取故障码。';

  @override
  String get diagnosticsNotRead => '尚未读取故障码。';

  @override
  String get diagnosticsReading => '正在读取故障码…';

  @override
  String get diagnosticsEmpty => '未报告故障码。';

  @override
  String get diagnosticsReadError => '读取故障码失败。';

  @override
  String diagnosticsCodeCount(int count) {
    return '$count 条故障码';
  }

  @override
  String get diagnosticsStored => '已存储';

  @override
  String get diagnosticsPending => '待确认';

  @override
  String get diagnosticsPermanent => '永久';

  @override
  String diagnosticsAdapter(String banner) {
    return '适配器：$banner';
  }

  @override
  String diagnosticsProtocol(String protocol) {
    return '协议：$protocol';
  }

  @override
  String get intakeManifoldPressure => '进气歧管压力';

  @override
  String get timingAdvance => '点火提前角';

  @override
  String get mafAirFlow => '进气质量流量';

  @override
  String get throttlePosition => '节气门开度';

  @override
  String get fuelTankLevel => '燃油液位';

  @override
  String get controlModuleVoltage => '控制模块电压';

  @override
  String get engineOilTemperature => '机油温度';

  @override
  String get shortTermFuelTrimB1 => '短期燃油修正（第 1 缸组）';

  @override
  String get longTermFuelTrimB1 => '长期燃油修正（第 1 缸组）';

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
  String get clusterTwinDial => '双炮筒组合仪表';

  @override
  String get clusterTwinDialDescription => '参考宝马/奔驰经典双圆盘布局，中间显示冷却液、负载等辅助读数。';

  @override
  String get clusterDigitalDash => '数字座舱';

  @override
  String get clusterDigitalDashDescription =>
      '参考特斯拉/大众 ID 数字座舱：中央大数字车速，两侧细长仪表条，底部状态信息条。';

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

  @override
  String get pressBackAgainToExit => '再按一次返回退出仪表盘';

  @override
  String get reorderPages => '调整页面顺序';

  @override
  String get importFromFile => '从文件导入';

  @override
  String get pasteJson => '粘贴 JSON';

  @override
  String get filePickerUnavailable => '此设备暂不支持文件选择。';

  @override
  String get keepSquare => '保持组件为正方形';

  @override
  String get statusNormalText => '正常文本';

  @override
  String get statusWarningText => '警告文本';

  @override
  String get statusCriticalText => '严重文本';

  @override
  String get statusWarningAt => '警告阈值';

  @override
  String get statusCriticalAt => '严重阈值';

  @override
  String get labelColor => '名称颜色';

  @override
  String get valueColor => '数值颜色';

  @override
  String get backgroundColor => '背景颜色';

  @override
  String get borderColor => '边框颜色';

  @override
  String get warningColor => '警告颜色';

  @override
  String get slotSettings => '槽位设置';

  @override
  String get editSlot => '编辑槽位';

  @override
  String get showSlotName => '显示槽位名称';

  @override
  String get showSlotValue => '显示槽位数值';

  @override
  String get showSlotUnit => '显示槽位单位';

  @override
  String get slotLabel => '槽位名称';

  @override
  String get slotUnit => '槽位单位';

  @override
  String get slotMin => '槽位最小值';

  @override
  String get slotMax => '槽位最大值';

  @override
  String get gaugeTicks => '指针刻度';

  @override
  String get needleStyle => '指针样式';

  @override
  String get needleOuter => '外半截指针';

  @override
  String get needleCenter => '中心指针';

  @override
  String get showChartAxis => '显示图表坐标轴';

  @override
  String get widgetAlign => '数值对齐';

  @override
  String get alignLeft => '靠左';

  @override
  String get alignCenter => '居中';

  @override
  String get alignRight => '靠右';

  @override
  String get turnDistance => '距转向距离';

  @override
  String get tripDuration => '行驶时长';

  @override
  String get tripDistance => '行驶距离';

  @override
  String get averageSpeed => '平均车速';

  @override
  String get maximumSpeed => '最高车速';

  @override
  String get sampleCount => '采样点';

  @override
  String get obdConnectionTitle => 'OBD 适配器连接';

  @override
  String get obdBluetoothSpp => '经典蓝牙 SPP';

  @override
  String get obdBluetoothLe => '低功耗蓝牙（BLE）';

  @override
  String get obdScanBle => '扫描 BLE 适配器';

  @override
  String get obdNoBle =>
      '未找到 BLE 适配器。请给 Vgate、OBDGate、ELM327 BLE 或使用 Nordic UART（NUS）的 OBD 适配器通电后扫描。仅支持有公开文档的 GATT 配置。';

  @override
  String get obdBlePermission =>
      '请允许附近设备权限以使用 BLE 适配器。Android 11 及更早版本扫描时需要位置权限。';

  @override
  String get obdBleDiscoveryFailed => '无法扫描 BLE 适配器。请检查蓝牙开关和权限。';

  @override
  String get obdSelectBle => '请先扫描并选择 BLE 适配器。';

  @override
  String get obdUnsupportedGattProfile => '此适配器未提供受支持的 BLE OBD GATT 配置。';

  @override
  String get obdWifiTcp => 'Wi-Fi TCP';

  @override
  String get obdBluetoothPermission => '请允许附近设备权限，以列出和连接已配对的适配器。';

  @override
  String get obdDiscoveryFailed => '无法读取已配对设备，请检查蓝牙开关与权限。';

  @override
  String get obdSelectPaired => '请先选择已配对的适配器。';

  @override
  String get obdInvalidEndpoint => '请输入有效的主机地址和 1–65535 范围内的端口。';

  @override
  String get obdSessionFailed => '连接中断或车辆未响应。请检查适配器、点火状态和网络，然后重新连接。';

  @override
  String get obdPairedHelp => '请先在安卓蓝牙设置中配对 ELM327。此列表不扫描新设备。';

  @override
  String get obdRefreshPaired => '刷新已配对设备';

  @override
  String get obdNoPaired => '尚未选择已配对的适配器。';

  @override
  String get obdWifiHelp => '请先连接适配器的 Wi-Fi，再输入其 TCP 地址。';

  @override
  String get obdHost => '主机 / IP 地址';

  @override
  String get obdPort => 'TCP 端口';

  @override
  String get obdTechnicalDetails => '技术详情';

  @override
  String get obdOpenSettings => '打开应用设置';

  @override
  String get obdReadOnlyNotice =>
      '收到车辆 PID 回复后才会显示就绪。请在车辆安全停稳时配置连接。可在诊断页面清除故障码。';

  @override
  String get obdUsbSerial => 'USB 串口';

  @override
  String get obdRefreshUsb => '刷新 USB 适配器';

  @override
  String get obdNoUsb => '未找到 USB 串口适配器。请接入适配器后刷新。';

  @override
  String get obdUsbDiscoveryFailed => '无法列出 USB 串口适配器。请检查 USB 连接后刷新。';

  @override
  String get obdSelectUsb => '请先选择已接入的 USB 串口适配器。';

  @override
  String get obdUsbPermission => '未获得 USB 访问权限。请点击连接以重新请求权限。';

  @override
  String get obdUsbBaudRate => 'USB 波特率';

  @override
  String get obdAdapterProfile => '适配器配置';

  @override
  String get obdProfileAuto => '自动';

  @override
  String get obdProfileStandard => 'ELM327 标准';

  @override
  String get obdProfileCloneSafe => 'ELM327 兼容模式';

  @override
  String get obdProfileObdGate => 'OBDGate / Vgate';

  @override
  String get obdProfileStn => 'STN / OBDLink';

  @override
  String get obdProtocol => 'OBD 协议';

  @override
  String get obdProtocolAuto => '自动 (ATSP0)';

  @override
  String get slotCenter => '中央读数';

  @override
  String get widgetDtcSummary => '故障码摘要';

  @override
  String get clusterTrackDigital => '赛道数字组合仪表';

  @override
  String get clusterTrackDigitalDescription => '顶部换挡灯风格转速条、大号数字车速与关键状态条。';

  @override
  String get inspectorDataTab => '数据';

  @override
  String get inspectorDisplayTab => '外观';

  @override
  String get inspectorAlertsTab => '警报';

  @override
  String get inspectorLayoutTab => '布局';

  @override
  String get inspectorPanel => '属性面板';

  @override
  String get snapToGrid => '网格吸附';

  @override
  String get alignmentGuides => '对齐辅助线';

  @override
  String get canvasSettings => '画布与网格';

  @override
  String get canvasBackground => '画布背景色';

  @override
  String get gridSizingMode => '网格尺寸模式';

  @override
  String get gridModeAdaptive => '自适应密度';

  @override
  String get gridModeFixed => '固定单元格尺寸';

  @override
  String get gridTargetDensity => '短边目标格数';

  @override
  String get gridGap => '单元格间距 (dp)';

  @override
  String get zoomIn => '放大画布';

  @override
  String get zoomOut => '缩小画布';

  @override
  String get zoomReset => '重置缩放';

  @override
  String get previewDataMode => '预览数据';

  @override
  String get previewLive => '实时遥测';

  @override
  String get previewNormal => '正常巡航';

  @override
  String get previewSport => '高转运动';

  @override
  String get previewWarning => '警告状态';

  @override
  String get previewCritical => '严重/红线';

  @override
  String get previewStale => '过期信号';

  @override
  String get previewNoData => '无数据';

  @override
  String get redlineThreshold => '红线值';

  @override
  String get warningThreshold => '警告阈值';

  @override
  String get criticalThreshold => '严重阈值';

  @override
  String get customText => '显示文本';

  @override
  String get positionX => '列位置 (X)';

  @override
  String get positionY => '行位置 (Y)';

  @override
  String get sizeWidth => '宽度 (列)';

  @override
  String get sizeHeight => '高度 (行)';

  @override
  String get centerHorizontally => '水平居中';

  @override
  String get centerVertically => '垂直居中';

  @override
  String get moveForward => '上移一层';

  @override
  String get moveBackward => '下移一层';

  @override
  String get unlockWidget => '解锁组件';

  @override
  String get duplicateDashboard => '复制仪表项目';

  @override
  String get duplicatePage => '复制页面';

  @override
  String get createFromTemplate => '初始模板';

  @override
  String get templateBlank => '空白画布';

  @override
  String get templateDefaultDriving => '默认驾驶仪表';

  @override
  String get templateSportCluster => '运动组合仪表';

  @override
  String get overlapWarning => '与其他组件重叠';

  @override
  String get widgetCategoriesGauges => '指针与进度条';

  @override
  String get widgetCategoriesInfo => '摘要与标签';

  @override
  String get drivingMode => '驾驶模式锁定';

  @override
  String get drivingModeDescription => '驾驶期间锁定仪表盘编辑和故障码清除。';

  @override
  String get drivingModeBlockedEdit => '驾驶模式下已锁定编辑，请在车辆安全停稳后关闭驾驶模式。';

  @override
  String get themeMode => '主题外观';

  @override
  String get themeDark => '深色';

  @override
  String get themeLight => '浅色';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get simulatorScenario => '模拟器场景';

  @override
  String get scenarioCruising => '日常巡航';

  @override
  String get scenarioSpirited => '高转运动';

  @override
  String get scenarioOverheating => '高温告警';

  @override
  String get scenarioDegraded => '信号异常/过期';

  @override
  String get recordingActive => '正在记录行程';

  @override
  String get recordingOperationFailed => '无法完成记录，请在行程记录中查看详情。';

  @override
  String get driveSessions => '历史行程记录';

  @override
  String get noDriveSessions => '暂无行程记录';

  @override
  String get exportCsvCopied => '行程 CSV 已复制到剪贴板。';

  @override
  String get exportJsonCopied => '行程 JSON 已复制到剪贴板。';

  @override
  String get deleteSessionTitle => '删除行程记录？';

  @override
  String get deleteSessionBody => '该行程记录及其全部遥测采样将被永久删除。';

  @override
  String get qualityEstimated => '估算';

  @override
  String get qualityTimeout => '超时';

  @override
  String get qualityOutOfRange => '超范围';

  @override
  String get alertActiveLabel => '警报';

  @override
  String get applyChanges => '应用';

  @override
  String get closeInspector => '收起属性面板';

  @override
  String get openInspector => '编辑属性';

  @override
  String get widgetPropertiesHint => '在画布上点选任意组件，即可配置数据绑定、外观样式、警报区间与精确网格位置。';

  @override
  String get localeSaveFailed => '语言偏好保存失败。';

  @override
  String get recordingSourceObd => 'OBD';

  @override
  String get recordingSourceSimulator => '模拟器';

  @override
  String get recordingSourceUnknown => '来源未知';

  @override
  String get sessionSummary => '行程摘要';

  @override
  String get sessionSummaryFailed => '无法加载行程摘要。';

  @override
  String sessionUsableSamples(int count) {
    return '$count 条有效采样';
  }

  @override
  String get sessionNoUsableSamples => '没有有效的测量值。';

  @override
  String sessionSignalStats(
    String min,
    String average,
    String max,
    String unit,
  ) {
    return '最小 $min · 平均 $average · 最大 $max $unit';
  }

  @override
  String get sessionExportPrivacy => '导出隐私';

  @override
  String get sessionExportPrivacyNotice =>
      '导出内容包含时间戳和驾驶数据。原始诊断报文可能包含车辆标识。请在分享前查看导出内容。';

  @override
  String get sessionExportRedact => '隐藏原始诊断数据和适配器名称';

  @override
  String get sessionExportSave => '保存到文件';

  @override
  String get sessionExportCopy => '复制到剪贴板';

  @override
  String get sessionExportSaved => '行程已保存到文件。';

  @override
  String get sessionExportFallback => '无法保存到文件，行程已复制到剪贴板。';

  @override
  String get sessionExportFailed => '无法导出行程。';

  @override
  String get sessionStorageCleanup => '存储与清理';

  @override
  String get sessionDeleteSimulator => '删除模拟器行程';

  @override
  String get sessionDeleteSimulatorConfirm => '要从此设备删除所有已结束的模拟器行程及其采样数据吗？';

  @override
  String get sessionDeleteOlder => '清理 30 天前的行程';

  @override
  String get sessionDeleteOlderConfirm => '要从此设备删除 30 天前开始且已结束的行程及其采样数据吗？';

  @override
  String get scenarioParked => '驻车';

  @override
  String get clearDtcConfirmStationary => '车辆已安全停放并保持静止';

  @override
  String get clearDtcConfirmWarning => '我明白清除故障码无法修复故障';

  @override
  String get clearDtcConfirmationsRequired => '必须勾选两项安全确认。';

  @override
  String get clearDtcDrivingLocked => '清除故障码前，请在车辆安全停稳后关闭驾驶模式锁定。';

  @override
  String get clearDtcMoving => '请将车辆安全停稳后再清除故障码。';

  @override
  String get clearDtcSpeedUnavailable => '需要实时车速读数才能清除故障码。';

  @override
  String get clearDtcRecordingActive => '请先结束行程记录，再清除故障码。';

  @override
  String get clearDtcConnect => 'OBD 连接就绪后才能清除故障码。';

  @override
  String get clearDtcBusy => '请等待当前诊断操作完成。';

  @override
  String get diagnosticsUnknownCode => '无法识别的故障码格式';

  @override
  String get diagnosticsAuditHistory => '审计历史';

  @override
  String get diagnosticsAuditEmpty => '暂无清除故障码的记录。';

  @override
  String get diagnosticsAuditUnavailable => '清除故障码的审计日志不可用。';

  @override
  String get diagnosticsAuditSuccess => '成功';

  @override
  String get diagnosticsAuditBlocked => '已阻止';

  @override
  String get diagnosticsAuditFailed => '失败';

  @override
  String get diagnosticsAuditUnconfirmed => '适配器未确认已清除故障码。';

  @override
  String get diagnosticsAuditRefreshFailed => '清除后无法刷新故障码列表。';

  @override
  String get diagnosticsAuditCountUnknown => '无法统计已清除的故障码数量。';

  @override
  String get vehicleProfiles => '车辆配置';

  @override
  String get profilePickFile => '选择 JSON 文件';

  @override
  String get profileRollback => '恢复上一个配置';

  @override
  String get profileLoadFailed => '无法加载车辆配置。';

  @override
  String profileSignalCount(int count) {
    return '$count 个信号';
  }

  @override
  String get profileBundled => '内置';

  @override
  String get profileImportedSource => '已导入';

  @override
  String get profileActive => '使用中';

  @override
  String get profileReadOnly => '只读 Mode 01';

  @override
  String get profileCompatibilityMatched => '适配器和协议匹配';

  @override
  String get profileCompatibilityUnconfirmed => '兼容性待确认';

  @override
  String get profileCompatibilityMismatch => '兼容性不匹配';

  @override
  String get profileMismatchWarning => '此配置的适配器或协议要求与当前连接不同。部分信号可能不可用或不准确。';

  @override
  String profileProtocols(String values) {
    return '协议：$values';
  }

  @override
  String profileAdapters(String values) {
    return '适配器系列：$values';
  }

  @override
  String profileVehicleHints(String values) {
    return '适用车辆提示：$values';
  }

  @override
  String get profileSignalSupported => '车辆支持';

  @override
  String get profileSignalUnsupported => '车辆不支持';

  @override
  String get profileManualSignal => '手动';

  @override
  String get profileActivate => '启用';

  @override
  String get profileSaveJson => '保存 JSON';

  @override
  String get profileCopyJson => '复制 JSON';

  @override
  String get profileJsonSaved => '已保存配置 JSON。';

  @override
  String get profileJsonCopied => '已复制配置 JSON。';

  @override
  String get profileImported => '已导入车辆配置。';

  @override
  String get profileJsonInput => '车辆配置 JSON';

  @override
  String get profileDeleteTitle => '删除车辆配置？';

  @override
  String profileDeleteBody(String name) {
    return '要删除“$name”吗？若正在使用此配置，应用将切换至内置配置。';
  }

  @override
  String get profileOperationFailed => '无法完成车辆配置操作。';

  @override
  String get profileDuplicate => '此 ID 的配置已存在。';

  @override
  String get profileBundledProtected => '此 ID 属于内置配置。';

  @override
  String get profileTooLarge => '配置超过 2 MiB 大小上限。';

  @override
  String get profileTooComplex => '配置超过 JSON 嵌套深度或节点数量上限。';

  @override
  String get profileInvalidJson => '请输入有效的 UTF-8 JSON 配置。';

  @override
  String profileInvalidField(String field) {
    return '$field 处的配置字段缺失或无效。';
  }

  @override
  String profileInvalidId(String field) {
    return '$field 处的 ID 无效或为保留值。';
  }

  @override
  String get profileInvalidVersion => '请输入有效的配置版本，例如 1.0.0。';

  @override
  String profileInvalidRequest(String field) {
    return '仅允许只读 Mode 01 信号 PID。请检查 $field。';
  }

  @override
  String profileInvalidUnit(String field) {
    return '$field 处的信号单位无效。';
  }

  @override
  String profileInvalidDecoder(String field) {
    return '$field 处的解码器或字节范围无效。';
  }

  @override
  String profileInvalidFormula(String field) {
    return '$field 处的算术公式无效或过于复杂。';
  }

  @override
  String profileInvalidRange(String field) {
    return '$field 处的数值范围无效。';
  }

  @override
  String profileDuplicateField(String field) {
    return '$field 处存在重复的字段或信号 ID。';
  }

  @override
  String diagnosticsAuditClearedCount(int count) {
    return '已清除 $count 个故障码';
  }

  @override
  String get recordedSignals => '选择记录的信号';

  @override
  String get allSignals => '全部信号';

  @override
  String get dynamicMonetColor => '莫奈动态取色';

  @override
  String get dynamicMonetColorDescription => '在 Android 12+ 上自动提取系统壁纸主题色';

  @override
  String get themeColorPreset => '预设主题色';

  @override
  String get widgetProgressBar => '进度条';

  @override
  String get barOrientation => '进度条方向';

  @override
  String get barOrientationAuto => '自动（随宽高切换）';

  @override
  String get barOrientationHorizontal => '水平';

  @override
  String get barOrientationVertical => '垂直';

  @override
  String get transparentOverlay => '透明预览开关';

  @override
  String get confirmRestoreTitle => '恢复到已保存的布局？';

  @override
  String get confirmRestoreBody => '确定放弃本次未保存的全部修改并恢复到上次保存的状态吗？';

  @override
  String get signalCategoryAll => '全部';

  @override
  String get signalCategoryPowertrain => '动力系统';

  @override
  String get signalCategorySpeedAndLoad => '车速与负载';

  @override
  String get signalCategoryThermal => '温度传感';

  @override
  String get signalCategoryIntakeAndFuel => '进气与燃油';

  @override
  String get signalCategoryElectrical => '电源电压';

  @override
  String get signalCategoryCustom => '自定义 / 车型扩展';

  @override
  String get searchSignalsHint => '按名称、ID 或单位搜索信号';

  @override
  String get selectSignal => '选择信号';

  @override
  String get addSignals => '添加信号';

  @override
  String addSignalCount(int count) {
    return '添加 ($count)';
  }

  @override
  String get noMatchingSignals => '没有匹配的信号';

  @override
  String get addSignalAction => '添加信号';

  @override
  String selectedSignalsCount(int count) {
    return '已添加 $count 项';
  }

  @override
  String get viewChart => '查看曲线图';

  @override
  String get sessionChartTitle => '行程数据曲线';

  @override
  String get chartZoomIn => '放大曲线';

  @override
  String get chartZoomOut => '缩小曲线';

  @override
  String get chartResetZoom => '重置视图';

  @override
  String get normalizedScaleHint => '多信号叠加采用归一化刻度 (0%–100%)，单选时显示真实刻度';

  @override
  String get chartInspectHint => '双指缩放、左右拖动平移，点击曲线查看具体数值';

  @override
  String get chartNoData => '所选信号暂无可用数值采样';

  @override
  String get diagnosticsAuditInterrupted => '已中断（结果未知）';

  @override
  String get diagnosticsSaveFailedWarning => '故障码已读取，但未能保存到本地。';

  @override
  String get themePresetCobalt => '钴蓝';

  @override
  String get themePresetEmerald => '翡翠绿';

  @override
  String get themePresetAmberSport => '琥珀运动';

  @override
  String get themePresetCrimsonTrack => '绯红赛道';

  @override
  String get themePresetViolet => '紫罗兰';

  @override
  String get themePresetCyan => '青蓝';
}
