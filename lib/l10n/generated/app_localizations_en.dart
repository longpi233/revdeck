// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'OBD Dashboard';

  @override
  String get systemDefault => 'System default';

  @override
  String get english => 'English';

  @override
  String get simplifiedChinese => 'Simplified Chinese';

  @override
  String get language => 'Language';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get dashboardEditor => 'Dashboard editor';

  @override
  String get connections => 'Connections';

  @override
  String get diagnostics => 'Diagnostics';

  @override
  String get recordings => 'Recordings';

  @override
  String get settings => 'Settings';

  @override
  String get connect => 'Connect';

  @override
  String get disconnect => 'Disconnect';

  @override
  String get reconnect => 'Reconnect';

  @override
  String get startRecording => 'Start recording';

  @override
  String get stopRecording => 'Stop recording';

  @override
  String get engineRpm => 'Engine RPM';

  @override
  String get vehicleSpeed => 'Vehicle speed';

  @override
  String get coolantTemperature => 'Coolant temperature';

  @override
  String get engineLoad => 'Engine load';

  @override
  String get intakeAirTemperature => 'Intake air temperature';

  @override
  String get batteryVoltage => 'Control module voltage';

  @override
  String get navigation => 'Navigation';

  @override
  String get nextTurn => 'Next turn';

  @override
  String get distanceRemaining => 'Distance remaining';

  @override
  String get timeRemaining => 'Time remaining';

  @override
  String get dataStale => 'Data is stale';

  @override
  String get dataUnavailable => 'Data unavailable';

  @override
  String get unsupported => 'Unsupported';

  @override
  String get readDtc => 'Read fault codes';

  @override
  String get clearDtc => 'Clear fault codes';

  @override
  String get clearDtcWarning =>
      'Clearing codes may turn off the warning lamp, but it does not repair the underlying fault. Continue only when the vehicle is safely stopped.';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get profileImport => 'Import vehicle profile';

  @override
  String get profileImportSuccess => 'Profile imported successfully';

  @override
  String get profileImportFailed => 'Profile import failed';

  @override
  String samplesRecorded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count samples',
      one: '1 sample',
      zero: 'No samples',
    );
    return '$_temp0';
  }

  @override
  String get connected => 'Connected';

  @override
  String get disconnected => 'Disconnected';

  @override
  String get connecting => 'Connecting';

  @override
  String get handshaking => 'Initializing adapter';

  @override
  String get simulatorAdapter => 'Simulator adapter';

  @override
  String get elmLoopbackAdapter => 'ELM327 loopback adapter';

  @override
  String get elmLoopbackAdapterDescription =>
      'Runs the full transport → ELM327 → decoder pipeline against a scripted adapter. Development aid, no hardware required.';

  @override
  String get lastUpdated => 'Last updated';

  @override
  String get navigationUnavailable => 'Navigation data unavailable';

  @override
  String get providerNotConfigured => 'No navigation provider configured';

  @override
  String get tripSummary => 'Trip summary';

  @override
  String get recordingNotStarted => 'Recording has not started';

  @override
  String get readOnlySimulator => 'Read-only simulator mode';

  @override
  String get noFaultCodes => 'No fault codes reported';

  @override
  String get clearDtcDisabled => 'Clearing codes is disabled in the scaffold';

  @override
  String get connectionReady => 'Adapter ready';

  @override
  String get connectionFailed => 'Connection failed';

  @override
  String get languageSystem => 'Follow system';

  @override
  String get languageManual => 'Use app language';

  @override
  String get currentLanguage => 'Current language';

  @override
  String get architecturePreview => 'Architecture preview';

  @override
  String get architecturePreviewBody =>
      'This scaffold uses a simulator while Android transport and OBD protocol providers are implemented.';

  @override
  String get connectionNotImplemented => 'Provider scaffold pending';

  @override
  String get diagnosticsScaffoldBody =>
      'DTC read/clear use cases are isolated behind the diagnostics boundary.';

  @override
  String get recordingsScaffoldBody =>
      'SQLite session storage and export writers are planned behind the recording boundary.';

  @override
  String get exportData => 'Export data';

  @override
  String get materialFluentTheme => 'Material 3 + Fluent-inspired theme';

  @override
  String get materialFluentThemeBody =>
      'Material components provide the foundation; dashboard tokens add acrylic depth and glanceable contrast.';

  @override
  String get dashboardEditorScaffoldBody =>
      'Layout editor boundary is ready for grid, drag, resize, binding, undo and redo operations.';

  @override
  String get navigationPreview => 'Navigation preview';

  @override
  String get navigationPreviewBody =>
      'A future provider will show next-turn distance, remaining time, and route details.';

  @override
  String get waitingForTelemetry => 'Waiting for telemetry';

  @override
  String get lockWidget => 'Lock widget';

  @override
  String get showWidget => 'Show widget';

  @override
  String get bringToFront => 'Bring to front';

  @override
  String get sendToBack => 'Send to back';

  @override
  String get exportDashboard => 'Copy dashboard JSON';

  @override
  String get importDashboard => 'Import dashboard JSON';

  @override
  String get renameDashboardPage => 'Rename page';

  @override
  String get dashboardJsonInput => 'Dashboard JSON';

  @override
  String get gridCellSize => 'Cell size';

  @override
  String get widgetMin => 'Minimum';

  @override
  String get widgetMax => 'Maximum';

  @override
  String get widgetPrecision => 'Precision';

  @override
  String get widgetAccent => 'Accent color';

  @override
  String get editDashboard => 'Edit dashboard';

  @override
  String get resetDashboard => 'Reset dashboard';

  @override
  String get exitFullscreen => 'Exit fullscreen';

  @override
  String get dashboardRuntimeMenu => 'Dashboard actions';

  @override
  String get saveDashboard => 'Save dashboard';

  @override
  String get addWidget => 'Add widget';

  @override
  String get removeWidget => 'Remove widget';

  @override
  String get undo => 'Undo';

  @override
  String get redo => 'Redo';

  @override
  String get newDashboardPage => 'New page';

  @override
  String get deleteDashboardPage => 'Delete page';

  @override
  String get selectWidget => 'Select a widget';

  @override
  String get widgetType => 'Widget type';

  @override
  String get binding => 'Data binding';

  @override
  String get dashboardGridOverlay => 'Grid overlay';

  @override
  String get dashboardNoWidgets => 'No widgets on this page';

  @override
  String get dashboardProjects => 'Dashboard projects';

  @override
  String get dashboardProjectsDescription =>
      'Create and manage multiple dashboard projects, then start one in full-screen mode.';

  @override
  String get newDashboardProject => 'New dashboard';

  @override
  String get projectName => 'Dashboard name';

  @override
  String get startDashboard => 'Start';

  @override
  String get renameDashboard => 'Rename dashboard';

  @override
  String get deleteDashboard => 'Delete dashboard';

  @override
  String get managePages => 'Manage pages';

  @override
  String get pagesLabel => 'pages';

  @override
  String get widgetsLabel => 'widgets';

  @override
  String get dashboardPage => 'Page';

  @override
  String get confirmDeleteDashboardTitle => 'Delete dashboard?';

  @override
  String get confirmDeleteDashboardBody =>
      'This dashboard project and all of its pages will be permanently deleted.';

  @override
  String get confirmDeletePageTitle => 'Delete page?';

  @override
  String get confirmDeletePageBody =>
      'This page and all widgets on it will be permanently deleted.';

  @override
  String get dashboardCopied => 'Dashboard JSON copied to the clipboard.';

  @override
  String get dashboardImported => 'Dashboard project imported.';

  @override
  String get importFailed => 'Could not import this dashboard JSON.';

  @override
  String get deleteAction => 'Delete';

  @override
  String get exitDashboard => 'Exit dashboard';

  @override
  String get exitEditing => 'Exit editing';

  @override
  String get restoreChanges => 'Restore';

  @override
  String get unsavedChanges => 'Unsaved dashboard changes';

  @override
  String get unsavedChangesDescription =>
      'Save your changes before leaving the editor?';

  @override
  String get discardChanges => 'Discard';

  @override
  String get saveAndExit => 'Save and exit';

  @override
  String get dashboardSaved => 'Dashboard saved.';

  @override
  String get saveFailed => 'Dashboard could not be saved.';

  @override
  String get basicWidgets => 'Basic widgets';

  @override
  String get combinationClusters => 'Combination clusters';

  @override
  String get combinationClustersDescription =>
      'Choose a complete vehicle cluster style in a second menu.';

  @override
  String get chooseClusterStyle => 'Choose a cluster style';

  @override
  String get clusterClassicQuad => 'Classic four-dial cluster';

  @override
  String get clusterClassicQuadDescription =>
      'Two large dials, two small dials, and a central digital speed display.';

  @override
  String get clusterAudiSport => 'Audi-inspired sport cluster';

  @override
  String get clusterAudiSportDescription =>
      'Two shaped side bars with central speed and engine RPM values.';

  @override
  String get clusterTwinDial => 'Twin dial cluster';

  @override
  String get clusterTwinDialDescription =>
      'Two full round dials inspired by classic BMW and Mercedes clusters, with auxiliary readings in the middle.';

  @override
  String get clusterDigitalDash => 'Digital cockpit';

  @override
  String get clusterDigitalDashDescription =>
      'Tesla and VW ID inspired layout: a huge central speed readout, slim side gauges, and a bottom status strip.';

  @override
  String get clusterTemplate => 'Cluster style';

  @override
  String get widgetNumericValue => 'Digital value';

  @override
  String get widgetArcGauge => 'Round needle gauge';

  @override
  String get widgetSemiGauge => 'Semicircle needle gauge';

  @override
  String get widgetHorizontalBar => 'Horizontal bar';

  @override
  String get widgetVerticalBar => 'Vertical bar';

  @override
  String get widgetSparkline => 'Trend chart';

  @override
  String get widgetStatusBadge => 'Status indicator';

  @override
  String get widgetNavigationSummary => 'Navigation summary';

  @override
  String get widgetTripSummary => 'Trip summary';

  @override
  String get widgetTextLabel => 'Text label';

  @override
  String get widgetCompositeGauge => 'Combination cluster';

  @override
  String get widgetContainer => 'Container';

  @override
  String get widgetSpacer => 'Spacer';

  @override
  String get editWidget => 'Edit widget';

  @override
  String get duplicateWidget => 'Duplicate widget';

  @override
  String get customName => 'Custom display name';

  @override
  String get customUnit => 'Custom unit';

  @override
  String get showName => 'Show name';

  @override
  String get showValue => 'Show value';

  @override
  String get showUnit => 'Show unit';

  @override
  String get lockPosition => 'Lock position';

  @override
  String get chartAutoScale => 'Automatically scale chart range';

  @override
  String get alertEnabled => 'Out-of-range alert';

  @override
  String get alertDescription =>
      'Use the warning color when the value is outside the configured interval.';

  @override
  String get alertMinimum => 'Alert minimum';

  @override
  String get alertMaximum => 'Alert maximum';

  @override
  String get invalidDashboardSettings =>
      'Enter finite numbers, maximum greater than minimum, ordered alert bounds, and an integer precision from 0 to 6.';

  @override
  String get dashboardLoadFailed =>
      'Cannot read dashboard projects. Original data is preserved; editing is disabled. Retry after resolving the storage issue.';

  @override
  String get dashboardWriteFailed =>
      'Dashboard changes have not been saved. Retry before leaving the app.';

  @override
  String get retryDashboardStorage => 'Retry';

  @override
  String get pressBackAgainToExit => 'Press back again to exit the dashboard';

  @override
  String get reorderPages => 'Reorder pages';

  @override
  String get importFromFile => 'Import from file';

  @override
  String get pasteJson => 'Paste JSON';

  @override
  String get filePickerUnavailable =>
      'The file picker is unavailable on this device.';

  @override
  String get keepSquare => 'Keep widget square';

  @override
  String get statusNormalText => 'Normal text';

  @override
  String get statusWarningText => 'Warning text';

  @override
  String get statusCriticalText => 'Critical text';

  @override
  String get statusWarningAt => 'Warning threshold';

  @override
  String get statusCriticalAt => 'Critical threshold';

  @override
  String get labelColor => 'Label color';

  @override
  String get valueColor => 'Value color';

  @override
  String get backgroundColor => 'Background color';

  @override
  String get borderColor => 'Border color';

  @override
  String get warningColor => 'Warning color';

  @override
  String get slotSettings => 'Slot settings';

  @override
  String get editSlot => 'Edit slot';

  @override
  String get showSlotName => 'Show slot name';

  @override
  String get showSlotValue => 'Show slot value';

  @override
  String get showSlotUnit => 'Show slot unit';

  @override
  String get slotLabel => 'Slot label';

  @override
  String get slotUnit => 'Slot unit';

  @override
  String get slotMin => 'Slot minimum';

  @override
  String get slotMax => 'Slot maximum';

  @override
  String get gaugeTicks => 'Gauge ticks';

  @override
  String get needleStyle => 'Needle style';

  @override
  String get needleOuter => 'Outer needle';

  @override
  String get needleCenter => 'Center needle';

  @override
  String get showChartAxis => 'Show chart axis';

  @override
  String get widgetAlign => 'Value alignment';

  @override
  String get alignLeft => 'Left';

  @override
  String get alignCenter => 'Center';

  @override
  String get alignRight => 'Right';

  @override
  String get turnDistance => 'Distance to turn';

  @override
  String get tripDuration => 'Trip duration';

  @override
  String get tripDistance => 'Trip distance';

  @override
  String get averageSpeed => 'Average speed';

  @override
  String get maximumSpeed => 'Maximum speed';

  @override
  String get sampleCount => 'Sample points';

  @override
  String get obdConnectionTitle => 'OBD adapter connection';

  @override
  String get obdBluetoothSpp => 'Bluetooth Classic SPP';

  @override
  String get obdWifiTcp => 'Wi-Fi TCP';

  @override
  String get obdBluetoothPermission =>
      'Allow nearby-device access to list and connect paired adapters.';

  @override
  String get obdDiscoveryFailed =>
      'Could not list paired adapters. Check Bluetooth and permissions.';

  @override
  String get obdSelectPaired => 'Select a paired adapter first.';

  @override
  String get obdInvalidEndpoint =>
      'Enter a valid host and a port from 1 to 65535.';

  @override
  String get obdSessionFailed =>
      'Connection interrupted or vehicle did not respond. Check the adapter, ignition and network, then reconnect.';

  @override
  String get obdPairedHelp =>
      'Pair your ELM327 in Android Bluetooth settings first. This list does not scan for new devices.';

  @override
  String get obdRefreshPaired => 'Refresh paired devices';

  @override
  String get obdNoPaired => 'No paired adapter selected.';

  @override
  String get obdWifiHelp =>
      'Join the adapter’s Wi-Fi network first, then enter its TCP endpoint.';

  @override
  String get obdHost => 'Host / IP address';

  @override
  String get obdPort => 'TCP port';

  @override
  String get obdTechnicalDetails => 'Technical details';

  @override
  String get obdOpenSettings => 'Open app settings';

  @override
  String get obdReadOnlyNotice =>
      'Read-only, foreground preview. Ready requires a vehicle PID response. Never configure while driving. No CAN control or DTC clearing is enabled.';

  @override
  String get obdPendingTransports =>
      'SPP and TCP are implemented but require hardware acceptance. USB, BLE and background collection are not enabled.';

  @override
  String get slotCenter => 'Center readout';

  @override
  String get widgetDtcSummary => 'Fault code summary';

  @override
  String get clusterTrackDigital => 'Track digital cluster';

  @override
  String get clusterTrackDigitalDescription =>
      'Top shift-style RPM bar, large digital speed, and compact vital bars.';

  @override
  String get inspectorDataTab => 'Data';

  @override
  String get inspectorDisplayTab => 'Display';

  @override
  String get inspectorAlertsTab => 'Alerts';

  @override
  String get inspectorLayoutTab => 'Layout';

  @override
  String get inspectorPanel => 'Inspector';

  @override
  String get snapToGrid => 'Snap to grid';

  @override
  String get alignmentGuides => 'Alignment guides';

  @override
  String get canvasSettings => 'Canvas & grid';

  @override
  String get canvasBackground => 'Background color';

  @override
  String get gridSizingMode => 'Grid sizing mode';

  @override
  String get gridModeAdaptive => 'Adaptive density';

  @override
  String get gridModeFixed => 'Fixed cell size';

  @override
  String get gridTargetDensity => 'Short-axis target cells';

  @override
  String get gridGap => 'Cell gap (dp)';

  @override
  String get zoomIn => 'Zoom in';

  @override
  String get zoomOut => 'Zoom out';

  @override
  String get zoomReset => 'Reset zoom';

  @override
  String get previewDataMode => 'Preview data';

  @override
  String get previewLive => 'Live telemetry';

  @override
  String get previewNormal => 'Normal cruising';

  @override
  String get previewSport => 'High RPM / Sport';

  @override
  String get previewWarning => 'Warning state';

  @override
  String get previewCritical => 'Critical / Redline';

  @override
  String get previewStale => 'Stale signal';

  @override
  String get previewNoData => 'No data';

  @override
  String get redlineThreshold => 'Redline value';

  @override
  String get warningThreshold => 'Warning threshold';

  @override
  String get criticalThreshold => 'Critical threshold';

  @override
  String get customText => 'Display text';

  @override
  String get positionX => 'Column (X)';

  @override
  String get positionY => 'Row (Y)';

  @override
  String get sizeWidth => 'Width (cols)';

  @override
  String get sizeHeight => 'Height (rows)';

  @override
  String get centerHorizontally => 'Center H';

  @override
  String get centerVertically => 'Center V';

  @override
  String get moveForward => 'Bring forward';

  @override
  String get moveBackward => 'Send backward';

  @override
  String get unlockWidget => 'Unlock widget';

  @override
  String get duplicateDashboard => 'Duplicate dashboard';

  @override
  String get duplicatePage => 'Duplicate page';

  @override
  String get createFromTemplate => 'Starter template';

  @override
  String get templateBlank => 'Blank canvas';

  @override
  String get templateDefaultDriving => 'Default driving';

  @override
  String get templateSportCluster => 'Sport cluster';

  @override
  String get overlapWarning => 'Overlaps another widget';

  @override
  String get widgetCategoriesGauges => 'Gauges & bars';

  @override
  String get widgetCategoriesInfo => 'Info & labels';

  @override
  String get drivingMode => 'Driving mode lock';

  @override
  String get drivingModeDescription =>
      'Lock dashboard editing while driving to reduce distraction.';

  @override
  String get drivingModeBlockedEdit =>
      'Editing is locked in driving mode. Disable driving mode when safely parked.';

  @override
  String get themeMode => 'Theme appearance';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get themeSystem => 'Follow system';

  @override
  String get simulatorScenario => 'Simulator scenario';

  @override
  String get scenarioCruising => 'Normal cruising';

  @override
  String get scenarioSpirited => 'High-RPM sport';

  @override
  String get scenarioOverheating => 'Overheat warning';

  @override
  String get scenarioDegraded => 'Degraded / stale signal';

  @override
  String get recordingActive => 'Recording in progress';

  @override
  String get driveSessions => 'Recorded sessions';

  @override
  String get noDriveSessions => 'No recorded sessions yet';

  @override
  String get exportCsvCopied => 'Session CSV copied to clipboard.';

  @override
  String get exportJsonCopied => 'Session JSON copied to clipboard.';

  @override
  String get deleteSessionTitle => 'Delete drive session?';

  @override
  String get deleteSessionBody =>
      'This recorded session and all its telemetry samples will be permanently deleted.';

  @override
  String get qualityEstimated => 'Estimated';

  @override
  String get qualityTimeout => 'Timeout';

  @override
  String get qualityOutOfRange => 'Out of range';

  @override
  String get alertActiveLabel => 'Alert';

  @override
  String get applyChanges => 'Apply';

  @override
  String get closeInspector => 'Close inspector';

  @override
  String get openInspector => 'Edit properties';

  @override
  String get widgetPropertiesHint =>
      'Select a widget on the canvas to configure its data, display, alerts, and layout.';

  @override
  String get localeSaveFailed => 'Could not save language preference.';
}
