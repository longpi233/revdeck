import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
  ];

  /// Application title shown in the app bar and launcher context.
  ///
  /// In en, this message translates to:
  /// **'OBD Dashboard'**
  String get appTitle;

  /// Locale option that follows the operating system locale.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get systemDefault;

  /// English language name shown in the language picker.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// Simplified Chinese language name shown in the language picker.
  ///
  /// In en, this message translates to:
  /// **'Simplified Chinese'**
  String get simplifiedChinese;

  /// Settings label for language selection.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Main driving dashboard route label.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// Dashboard layout editor route label.
  ///
  /// In en, this message translates to:
  /// **'Dashboard editor'**
  String get dashboardEditor;

  /// Connection management route label.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get connections;

  /// Vehicle diagnostics route label.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics'**
  String get diagnostics;

  /// Drive recordings route label.
  ///
  /// In en, this message translates to:
  /// **'Recordings'**
  String get recordings;

  /// Application settings route label.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// Action to connect to an OBD adapter.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// Action to close the OBD adapter connection.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnect;

  /// Action to reconnect to the last adapter.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get reconnect;

  /// Action to start recording a drive session.
  ///
  /// In en, this message translates to:
  /// **'Start recording'**
  String get startRecording;

  /// Action to stop recording a drive session.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get stopRecording;

  /// Display label for engine speed.
  ///
  /// In en, this message translates to:
  /// **'Engine RPM'**
  String get engineRpm;

  /// Display label for vehicle speed.
  ///
  /// In en, this message translates to:
  /// **'Vehicle speed'**
  String get vehicleSpeed;

  /// Display label for engine coolant temperature.
  ///
  /// In en, this message translates to:
  /// **'Coolant temperature'**
  String get coolantTemperature;

  /// Display label for calculated engine load.
  ///
  /// In en, this message translates to:
  /// **'Engine load'**
  String get engineLoad;

  /// Display label for intake air temperature.
  ///
  /// In en, this message translates to:
  /// **'Intake air temperature'**
  String get intakeAirTemperature;

  /// Display label for control module or adapter voltage.
  ///
  /// In en, this message translates to:
  /// **'Control module voltage'**
  String get batteryVoltage;

  /// Navigation summary widget label.
  ///
  /// In en, this message translates to:
  /// **'Navigation'**
  String get navigation;

  /// Navigation label for the next maneuver.
  ///
  /// In en, this message translates to:
  /// **'Next turn'**
  String get nextTurn;

  /// Navigation label for remaining route distance.
  ///
  /// In en, this message translates to:
  /// **'Distance remaining'**
  String get distanceRemaining;

  /// Navigation label for remaining route duration.
  ///
  /// In en, this message translates to:
  /// **'Time remaining'**
  String get timeRemaining;

  /// Status shown when the last telemetry sample is older than its freshness threshold.
  ///
  /// In en, this message translates to:
  /// **'Data is stale'**
  String get dataStale;

  /// Status shown when no usable telemetry sample is available.
  ///
  /// In en, this message translates to:
  /// **'Data unavailable'**
  String get dataUnavailable;

  /// Status shown when the adapter or vehicle does not support a signal.
  ///
  /// In en, this message translates to:
  /// **'Unsupported'**
  String get unsupported;

  /// Action to read diagnostic trouble codes.
  ///
  /// In en, this message translates to:
  /// **'Read fault codes'**
  String get readDtc;

  /// Action to request clearing diagnostic trouble codes.
  ///
  /// In en, this message translates to:
  /// **'Clear fault codes'**
  String get clearDtc;

  /// Safety warning shown before a diagnostic trouble code clear operation.
  ///
  /// In en, this message translates to:
  /// **'Clearing codes may turn off the warning lamp, but it does not repair the underlying fault. Continue only when the vehicle is safely stopped.'**
  String get clearDtcWarning;

  /// Generic cancel action.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// Generic confirmation action.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// Action and page title for importing a vehicle profile.
  ///
  /// In en, this message translates to:
  /// **'Import vehicle profile'**
  String get profileImport;

  /// Message shown after an atomic profile import succeeds.
  ///
  /// In en, this message translates to:
  /// **'Profile imported successfully'**
  String get profileImportSuccess;

  /// Message shown when profile validation or installation fails.
  ///
  /// In en, this message translates to:
  /// **'Profile import failed'**
  String get profileImportFailed;

  /// Number of telemetry samples in a drive session.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0 {No samples} =1 {1 sample} other {{count} samples}}'**
  String samplesRecorded(int count);

  /// Connection status when the adapter is ready.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// Connection status when no adapter is connected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get disconnected;

  /// Connection status while opening the adapter.
  ///
  /// In en, this message translates to:
  /// **'Connecting'**
  String get connecting;

  /// Connection status while initializing the adapter.
  ///
  /// In en, this message translates to:
  /// **'Initializing adapter'**
  String get handshaking;

  /// Label for the development simulator adapter.
  ///
  /// In en, this message translates to:
  /// **'Simulator adapter'**
  String get simulatorAdapter;

  /// Label for the scripted ELM327 loopback adapter used to exercise the transport stack.
  ///
  /// In en, this message translates to:
  /// **'ELM327 loopback adapter'**
  String get elmLoopbackAdapter;

  /// Description of the ELM327 loopback adapter card.
  ///
  /// In en, this message translates to:
  /// **'Runs the full transport → ELM327 → decoder pipeline against a scripted adapter. Development aid, no hardware required.'**
  String get elmLoopbackAdapterDescription;

  /// Label before the last telemetry update time.
  ///
  /// In en, this message translates to:
  /// **'Last updated'**
  String get lastUpdated;

  /// Navigation provider has no usable state.
  ///
  /// In en, this message translates to:
  /// **'Navigation data unavailable'**
  String get navigationUnavailable;

  /// No production navigation provider is configured yet.
  ///
  /// In en, this message translates to:
  /// **'No navigation provider configured'**
  String get providerNotConfigured;

  /// Trip summary widget title.
  ///
  /// In en, this message translates to:
  /// **'Trip summary'**
  String get tripSummary;

  /// Empty state before recording begins.
  ///
  /// In en, this message translates to:
  /// **'Recording has not started'**
  String get recordingNotStarted;

  /// The simulator does not send vehicle commands.
  ///
  /// In en, this message translates to:
  /// **'Read-only simulator mode'**
  String get readOnlySimulator;

  /// Empty state when no DTCs are available.
  ///
  /// In en, this message translates to:
  /// **'No fault codes reported'**
  String get noFaultCodes;

  /// Clear DTC is intentionally disabled in this scaffold.
  ///
  /// In en, this message translates to:
  /// **'Clearing codes is disabled in the scaffold'**
  String get clearDtcDisabled;

  /// Short connection-ready status message.
  ///
  /// In en, this message translates to:
  /// **'Adapter ready'**
  String get connectionReady;

  /// Short connection-failed status message.
  ///
  /// In en, this message translates to:
  /// **'Connection failed'**
  String get connectionFailed;

  /// Language preference that follows the operating system.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get languageSystem;

  /// Language preference that uses a selected app locale.
  ///
  /// In en, this message translates to:
  /// **'Use app language'**
  String get languageManual;

  /// Current language setting label.
  ///
  /// In en, this message translates to:
  /// **'Current language'**
  String get currentLanguage;

  /// Architecture preview card title.
  ///
  /// In en, this message translates to:
  /// **'Architecture preview'**
  String get architecturePreview;

  /// Description of the current simulator-based scaffold.
  ///
  /// In en, this message translates to:
  /// **'This scaffold uses a simulator while Android transport and OBD protocol providers are implemented.'**
  String get architecturePreviewBody;

  /// Transport provider is not implemented in this scaffold.
  ///
  /// In en, this message translates to:
  /// **'Provider scaffold pending'**
  String get connectionNotImplemented;

  /// Description of the diagnostics scaffold boundary.
  ///
  /// In en, this message translates to:
  /// **'DTC read/clear use cases are isolated behind the diagnostics boundary.'**
  String get diagnosticsScaffoldBody;

  /// Description of the recordings scaffold boundary.
  ///
  /// In en, this message translates to:
  /// **'SQLite session storage and export writers are planned behind the recording boundary.'**
  String get recordingsScaffoldBody;

  /// Action to export recorded data.
  ///
  /// In en, this message translates to:
  /// **'Export data'**
  String get exportData;

  /// Theme implementation label.
  ///
  /// In en, this message translates to:
  /// **'Material 3 + Fluent-inspired theme'**
  String get materialFluentTheme;

  /// Description of the Material 3 and Fluent-inspired theme approach.
  ///
  /// In en, this message translates to:
  /// **'Material components provide the foundation; dashboard tokens add acrylic depth and glanceable contrast.'**
  String get materialFluentThemeBody;

  /// Description shown in the dashboard editor scaffold.
  ///
  /// In en, this message translates to:
  /// **'Layout editor boundary is ready for grid, drag, resize, binding, undo and redo operations.'**
  String get dashboardEditorScaffoldBody;

  /// Navigation preview label.
  ///
  /// In en, this message translates to:
  /// **'Navigation preview'**
  String get navigationPreview;

  /// Navigation preview explanation.
  ///
  /// In en, this message translates to:
  /// **'A future provider will show next-turn distance, remaining time, and route details.'**
  String get navigationPreviewBody;

  /// Status shown before the first telemetry sample.
  ///
  /// In en, this message translates to:
  /// **'Waiting for telemetry'**
  String get waitingForTelemetry;

  /// Lock or unlock widget editing.
  ///
  /// In en, this message translates to:
  /// **'Lock widget'**
  String get lockWidget;

  /// Show or hide a dashboard widget.
  ///
  /// In en, this message translates to:
  /// **'Show widget'**
  String get showWidget;

  /// Move the selected widget to the front layer.
  ///
  /// In en, this message translates to:
  /// **'Bring to front'**
  String get bringToFront;

  /// Move the selected widget to the back layer.
  ///
  /// In en, this message translates to:
  /// **'Send to back'**
  String get sendToBack;

  /// Copy the current dashboard preset JSON to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy dashboard JSON'**
  String get exportDashboard;

  /// Import a dashboard preset from pasted JSON.
  ///
  /// In en, this message translates to:
  /// **'Import dashboard JSON'**
  String get importDashboard;

  /// Rename the active dashboard page.
  ///
  /// In en, this message translates to:
  /// **'Rename page'**
  String get renameDashboardPage;

  /// Multiline dashboard JSON input field.
  ///
  /// In en, this message translates to:
  /// **'Dashboard JSON'**
  String get dashboardJsonInput;

  /// Grid cell size property label.
  ///
  /// In en, this message translates to:
  /// **'Cell size'**
  String get gridCellSize;

  /// Minimum widget value property label.
  ///
  /// In en, this message translates to:
  /// **'Minimum'**
  String get widgetMin;

  /// Maximum widget value property label.
  ///
  /// In en, this message translates to:
  /// **'Maximum'**
  String get widgetMax;

  /// Widget decimal precision property label.
  ///
  /// In en, this message translates to:
  /// **'Precision'**
  String get widgetPrecision;

  /// Widget accent color property label.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get widgetAccent;

  /// Enter the dashboard layout editor.
  ///
  /// In en, this message translates to:
  /// **'Edit dashboard'**
  String get editDashboard;

  /// Restore the bundled dashboard preset.
  ///
  /// In en, this message translates to:
  /// **'Reset dashboard'**
  String get resetDashboard;

  /// Leave immersive dashboard mode.
  ///
  /// In en, this message translates to:
  /// **'Exit fullscreen'**
  String get exitFullscreen;

  /// Runtime dashboard actions tooltip.
  ///
  /// In en, this message translates to:
  /// **'Dashboard actions'**
  String get dashboardRuntimeMenu;

  /// Save the current dashboard preset.
  ///
  /// In en, this message translates to:
  /// **'Save dashboard'**
  String get saveDashboard;

  /// Add a widget to the dashboard page.
  ///
  /// In en, this message translates to:
  /// **'Add widget'**
  String get addWidget;

  /// Remove the selected dashboard widget.
  ///
  /// In en, this message translates to:
  /// **'Remove widget'**
  String get removeWidget;

  /// Undo the last dashboard edit.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// Redo the last dashboard edit.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get redo;

  /// Create a dashboard page.
  ///
  /// In en, this message translates to:
  /// **'New page'**
  String get newDashboardPage;

  /// Delete the active dashboard page.
  ///
  /// In en, this message translates to:
  /// **'Delete page'**
  String get deleteDashboardPage;

  /// Prompt shown when no widget is selected.
  ///
  /// In en, this message translates to:
  /// **'Select a widget'**
  String get selectWidget;

  /// Widget type property label.
  ///
  /// In en, this message translates to:
  /// **'Widget type'**
  String get widgetType;

  /// Data binding property label.
  ///
  /// In en, this message translates to:
  /// **'Data binding'**
  String get binding;

  /// Toggle the editor grid overlay.
  ///
  /// In en, this message translates to:
  /// **'Grid overlay'**
  String get dashboardGridOverlay;

  /// Empty dashboard page message.
  ///
  /// In en, this message translates to:
  /// **'No widgets on this page'**
  String get dashboardNoWidgets;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Dashboard projects'**
  String get dashboardProjects;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Create and manage multiple dashboard projects, then start one in full-screen mode.'**
  String get dashboardProjectsDescription;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'New dashboard'**
  String get newDashboardProject;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Dashboard name'**
  String get projectName;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get startDashboard;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Rename dashboard'**
  String get renameDashboard;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Delete dashboard'**
  String get deleteDashboard;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Manage pages'**
  String get managePages;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'pages'**
  String get pagesLabel;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'widgets'**
  String get widgetsLabel;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get dashboardPage;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Delete dashboard?'**
  String get confirmDeleteDashboardTitle;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'This dashboard project and all of its pages will be permanently deleted.'**
  String get confirmDeleteDashboardBody;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Delete page?'**
  String get confirmDeletePageTitle;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'This page and all widgets on it will be permanently deleted.'**
  String get confirmDeletePageBody;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Dashboard JSON copied to the clipboard.'**
  String get dashboardCopied;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Dashboard project imported.'**
  String get dashboardImported;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Could not import this dashboard JSON.'**
  String get importFailed;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteAction;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Exit dashboard'**
  String get exitDashboard;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Exit editing'**
  String get exitEditing;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreChanges;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Unsaved dashboard changes'**
  String get unsavedChanges;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Save your changes before leaving the editor?'**
  String get unsavedChangesDescription;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardChanges;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Save and exit'**
  String get saveAndExit;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Dashboard saved.'**
  String get dashboardSaved;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Dashboard could not be saved.'**
  String get saveFailed;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Basic widgets'**
  String get basicWidgets;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Combination clusters'**
  String get combinationClusters;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Choose a complete vehicle cluster style in a second menu.'**
  String get combinationClustersDescription;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Choose a cluster style'**
  String get chooseClusterStyle;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Classic four-dial cluster'**
  String get clusterClassicQuad;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Two large dials, two small dials, and a central digital speed display.'**
  String get clusterClassicQuadDescription;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Audi-inspired sport cluster'**
  String get clusterAudiSport;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Two shaped side bars with central speed and engine RPM values.'**
  String get clusterAudiSportDescription;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Twin dial cluster'**
  String get clusterTwinDial;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Two full round dials inspired by classic BMW and Mercedes clusters, with auxiliary readings in the middle.'**
  String get clusterTwinDialDescription;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Digital cockpit'**
  String get clusterDigitalDash;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Tesla and VW ID inspired layout: a huge central speed readout, slim side gauges, and a bottom status strip.'**
  String get clusterDigitalDashDescription;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Cluster style'**
  String get clusterTemplate;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Digital value'**
  String get widgetNumericValue;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Round needle gauge'**
  String get widgetArcGauge;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Semicircle needle gauge'**
  String get widgetSemiGauge;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Horizontal bar'**
  String get widgetHorizontalBar;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Vertical bar'**
  String get widgetVerticalBar;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Trend chart'**
  String get widgetSparkline;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Status indicator'**
  String get widgetStatusBadge;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Navigation summary'**
  String get widgetNavigationSummary;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Trip summary'**
  String get widgetTripSummary;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Text label'**
  String get widgetTextLabel;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Combination cluster'**
  String get widgetCompositeGauge;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Container'**
  String get widgetContainer;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Spacer'**
  String get widgetSpacer;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Edit widget'**
  String get editWidget;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Duplicate widget'**
  String get duplicateWidget;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Custom display name'**
  String get customName;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Custom unit'**
  String get customUnit;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Show name'**
  String get showName;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Show value'**
  String get showValue;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Show unit'**
  String get showUnit;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Lock position'**
  String get lockPosition;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Automatically scale chart range'**
  String get chartAutoScale;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Out-of-range alert'**
  String get alertEnabled;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Use the warning color when the value is outside the configured interval.'**
  String get alertDescription;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Alert minimum'**
  String get alertMinimum;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Alert maximum'**
  String get alertMaximum;

  /// Dashboard validation and persistence error feedback.
  ///
  /// In en, this message translates to:
  /// **'Enter finite numbers, maximum greater than minimum, ordered alert bounds, and an integer precision from 0 to 6.'**
  String get invalidDashboardSettings;

  /// Dashboard validation and persistence error feedback.
  ///
  /// In en, this message translates to:
  /// **'Cannot read dashboard projects. Original data is preserved; editing is disabled. Retry after resolving the storage issue.'**
  String get dashboardLoadFailed;

  /// Dashboard validation and persistence error feedback.
  ///
  /// In en, this message translates to:
  /// **'Dashboard changes have not been saved. Retry before leaving the app.'**
  String get dashboardWriteFailed;

  /// Dashboard validation and persistence error feedback.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryDashboardStorage;

  /// Runtime double-back confirmation message.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit the dashboard'**
  String get pressBackAgainToExit;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Reorder pages'**
  String get reorderPages;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Import from file'**
  String get importFromFile;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Paste JSON'**
  String get pasteJson;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'The file picker is unavailable on this device.'**
  String get filePickerUnavailable;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Keep widget square'**
  String get keepSquare;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Normal text'**
  String get statusNormalText;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Warning text'**
  String get statusWarningText;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Critical text'**
  String get statusCriticalText;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Warning threshold'**
  String get statusWarningAt;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Critical threshold'**
  String get statusCriticalAt;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Label color'**
  String get labelColor;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Value color'**
  String get valueColor;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Background color'**
  String get backgroundColor;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Border color'**
  String get borderColor;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Warning color'**
  String get warningColor;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Slot settings'**
  String get slotSettings;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Edit slot'**
  String get editSlot;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Show slot name'**
  String get showSlotName;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Show slot value'**
  String get showSlotValue;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Show slot unit'**
  String get showSlotUnit;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Slot label'**
  String get slotLabel;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Slot unit'**
  String get slotUnit;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Slot minimum'**
  String get slotMin;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Slot maximum'**
  String get slotMax;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Gauge ticks'**
  String get gaugeTicks;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Needle style'**
  String get needleStyle;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Outer needle'**
  String get needleOuter;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Center needle'**
  String get needleCenter;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Show chart axis'**
  String get showChartAxis;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Value alignment'**
  String get widgetAlign;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get alignLeft;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get alignCenter;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get alignRight;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Distance to turn'**
  String get turnDistance;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Trip duration'**
  String get tripDuration;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Trip distance'**
  String get tripDistance;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Average speed'**
  String get averageSpeed;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Maximum speed'**
  String get maximumSpeed;

  /// Dashboard customization text.
  ///
  /// In en, this message translates to:
  /// **'Sample points'**
  String get sampleCount;

  /// OBD adapter connection interface: obdConnectionTitle
  ///
  /// In en, this message translates to:
  /// **'OBD adapter connection'**
  String get obdConnectionTitle;

  /// OBD adapter connection interface: obdBluetoothSpp
  ///
  /// In en, this message translates to:
  /// **'Bluetooth Classic SPP'**
  String get obdBluetoothSpp;

  /// OBD adapter connection interface: obdWifiTcp
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi TCP'**
  String get obdWifiTcp;

  /// OBD adapter connection interface: obdBluetoothPermission
  ///
  /// In en, this message translates to:
  /// **'Allow nearby-device access to list and connect paired adapters.'**
  String get obdBluetoothPermission;

  /// OBD adapter connection interface: obdDiscoveryFailed
  ///
  /// In en, this message translates to:
  /// **'Could not list paired adapters. Check Bluetooth and permissions.'**
  String get obdDiscoveryFailed;

  /// OBD adapter connection interface: obdSelectPaired
  ///
  /// In en, this message translates to:
  /// **'Select a paired adapter first.'**
  String get obdSelectPaired;

  /// OBD adapter connection interface: obdInvalidEndpoint
  ///
  /// In en, this message translates to:
  /// **'Enter a valid host and a port from 1 to 65535.'**
  String get obdInvalidEndpoint;

  /// OBD adapter connection interface: obdSessionFailed
  ///
  /// In en, this message translates to:
  /// **'Connection interrupted or vehicle did not respond. Check the adapter, ignition and network, then reconnect.'**
  String get obdSessionFailed;

  /// OBD adapter connection interface: obdPairedHelp
  ///
  /// In en, this message translates to:
  /// **'Pair your ELM327 in Android Bluetooth settings first. This list does not scan for new devices.'**
  String get obdPairedHelp;

  /// OBD adapter connection interface: obdRefreshPaired
  ///
  /// In en, this message translates to:
  /// **'Refresh paired devices'**
  String get obdRefreshPaired;

  /// OBD adapter connection interface: obdNoPaired
  ///
  /// In en, this message translates to:
  /// **'No paired adapter selected.'**
  String get obdNoPaired;

  /// OBD adapter connection interface: obdWifiHelp
  ///
  /// In en, this message translates to:
  /// **'Join the adapter’s Wi-Fi network first, then enter its TCP endpoint.'**
  String get obdWifiHelp;

  /// OBD adapter connection interface: obdHost
  ///
  /// In en, this message translates to:
  /// **'Host / IP address'**
  String get obdHost;

  /// OBD adapter connection interface: obdPort
  ///
  /// In en, this message translates to:
  /// **'TCP port'**
  String get obdPort;

  /// OBD adapter connection interface: obdTechnicalDetails
  ///
  /// In en, this message translates to:
  /// **'Technical details'**
  String get obdTechnicalDetails;

  /// OBD adapter connection interface: obdOpenSettings
  ///
  /// In en, this message translates to:
  /// **'Open app settings'**
  String get obdOpenSettings;

  /// OBD adapter connection interface: obdReadOnlyNotice
  ///
  /// In en, this message translates to:
  /// **'Read-only, foreground preview. Ready requires a vehicle PID response. Never configure while driving. No CAN control or DTC clearing is enabled.'**
  String get obdReadOnlyNotice;

  /// OBD adapter connection interface: obdPendingTransports
  ///
  /// In en, this message translates to:
  /// **'SPP and TCP are implemented but require hardware acceptance. USB, BLE and background collection are not enabled.'**
  String get obdPendingTransports;

  /// Center readout slot label for combination cluster widgets.
  ///
  /// In en, this message translates to:
  /// **'Center readout'**
  String get slotCenter;

  /// Read-only diagnostic trouble code summary widget label.
  ///
  /// In en, this message translates to:
  /// **'Fault code summary'**
  String get widgetDtcSummary;

  /// Track-focused digital combination cluster template name.
  ///
  /// In en, this message translates to:
  /// **'Track digital cluster'**
  String get clusterTrackDigital;

  /// Description of the track digital combination cluster template.
  ///
  /// In en, this message translates to:
  /// **'Top shift-style RPM bar, large digital speed, and compact vital bars.'**
  String get clusterTrackDigitalDescription;

  /// Data binding tab in the dashboard widget inspector.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get inspectorDataTab;

  /// Appearance and range tab in the dashboard widget inspector.
  ///
  /// In en, this message translates to:
  /// **'Display'**
  String get inspectorDisplayTab;

  /// Thresholds and alert bounds tab in the dashboard widget inspector.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get inspectorAlertsTab;

  /// Grid coordinates and layer tab in the dashboard widget inspector.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get inspectorLayoutTab;

  /// Title of the dashboard widget property inspector.
  ///
  /// In en, this message translates to:
  /// **'Inspector'**
  String get inspectorPanel;

  /// Toggle snapping widgets to grid cells and alignment guides.
  ///
  /// In en, this message translates to:
  /// **'Snap to grid'**
  String get snapToGrid;

  /// Toggle visual alignment snap guides while dragging widgets.
  ///
  /// In en, this message translates to:
  /// **'Alignment guides'**
  String get alignmentGuides;

  /// Open dashboard canvas theme and grid policy settings.
  ///
  /// In en, this message translates to:
  /// **'Canvas & grid'**
  String get canvasSettings;

  /// Dashboard canvas background color setting.
  ///
  /// In en, this message translates to:
  /// **'Background color'**
  String get canvasBackground;

  /// Grid cell sizing mode selector label.
  ///
  /// In en, this message translates to:
  /// **'Grid sizing mode'**
  String get gridSizingMode;

  /// Adaptive square-cell grid density policy.
  ///
  /// In en, this message translates to:
  /// **'Adaptive density'**
  String get gridModeAdaptive;

  /// Fixed logical dp square-cell grid policy.
  ///
  /// In en, this message translates to:
  /// **'Fixed cell size'**
  String get gridModeFixed;

  /// Target cell count along the shorter viewport axis.
  ///
  /// In en, this message translates to:
  /// **'Short-axis target cells'**
  String get gridTargetDensity;

  /// Uniform logical spacing between grid cells.
  ///
  /// In en, this message translates to:
  /// **'Cell gap (dp)'**
  String get gridGap;

  /// Zoom in on the dashboard editor canvas.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get zoomIn;

  /// Zoom out on the dashboard editor canvas.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get zoomOut;

  /// Reset dashboard editor canvas zoom to 100 percent.
  ///
  /// In en, this message translates to:
  /// **'Reset zoom'**
  String get zoomReset;

  /// Selector for preview telemetry state in the dashboard editor.
  ///
  /// In en, this message translates to:
  /// **'Preview data'**
  String get previewDataMode;

  /// Preview editor widgets using live telemetry stream.
  ///
  /// In en, this message translates to:
  /// **'Live telemetry'**
  String get previewLive;

  /// Preview editor widgets with normal cruising values.
  ///
  /// In en, this message translates to:
  /// **'Normal cruising'**
  String get previewNormal;

  /// Preview editor widgets with spirited driving values.
  ///
  /// In en, this message translates to:
  /// **'High RPM / Sport'**
  String get previewSport;

  /// Preview editor widgets near warning thresholds.
  ///
  /// In en, this message translates to:
  /// **'Warning state'**
  String get previewWarning;

  /// Preview editor widgets in critical or redline state.
  ///
  /// In en, this message translates to:
  /// **'Critical / Redline'**
  String get previewCritical;

  /// Preview editor widgets with stale telemetry quality.
  ///
  /// In en, this message translates to:
  /// **'Stale signal'**
  String get previewStale;

  /// Preview editor widgets with unavailable telemetry.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get previewNoData;

  /// Redline marker threshold for gauge widgets.
  ///
  /// In en, this message translates to:
  /// **'Redline value'**
  String get redlineThreshold;

  /// Value above which warning highlight color applies.
  ///
  /// In en, this message translates to:
  /// **'Warning threshold'**
  String get warningThreshold;

  /// Value above which critical highlight color applies.
  ///
  /// In en, this message translates to:
  /// **'Critical threshold'**
  String get criticalThreshold;

  /// Static text label content property.
  ///
  /// In en, this message translates to:
  /// **'Display text'**
  String get customText;

  /// Widget horizontal grid coordinate.
  ///
  /// In en, this message translates to:
  /// **'Column (X)'**
  String get positionX;

  /// Widget vertical grid coordinate.
  ///
  /// In en, this message translates to:
  /// **'Row (Y)'**
  String get positionY;

  /// Widget grid column span.
  ///
  /// In en, this message translates to:
  /// **'Width (cols)'**
  String get sizeWidth;

  /// Widget grid row span.
  ///
  /// In en, this message translates to:
  /// **'Height (rows)'**
  String get sizeHeight;

  /// Center widget horizontally on the derived grid.
  ///
  /// In en, this message translates to:
  /// **'Center H'**
  String get centerHorizontally;

  /// Center widget vertically on the derived grid.
  ///
  /// In en, this message translates to:
  /// **'Center V'**
  String get centerVertically;

  /// Move widget up one z-index layer.
  ///
  /// In en, this message translates to:
  /// **'Bring forward'**
  String get moveForward;

  /// Move widget down one z-index layer.
  ///
  /// In en, this message translates to:
  /// **'Send backward'**
  String get moveBackward;

  /// Unlock a locked widget for dragging and resizing.
  ///
  /// In en, this message translates to:
  /// **'Unlock widget'**
  String get unlockWidget;

  /// Create a copy of a dashboard project.
  ///
  /// In en, this message translates to:
  /// **'Duplicate dashboard'**
  String get duplicateDashboard;

  /// Create a copy of a dashboard page.
  ///
  /// In en, this message translates to:
  /// **'Duplicate page'**
  String get duplicatePage;

  /// Initial template choice when creating a dashboard project.
  ///
  /// In en, this message translates to:
  /// **'Starter template'**
  String get createFromTemplate;

  /// Empty dashboard project template.
  ///
  /// In en, this message translates to:
  /// **'Blank canvas'**
  String get templateBlank;

  /// Standard multi-widget driving dashboard template.
  ///
  /// In en, this message translates to:
  /// **'Default driving'**
  String get templateDefaultDriving;

  /// Combination sport cluster dashboard template.
  ///
  /// In en, this message translates to:
  /// **'Sport cluster'**
  String get templateSportCluster;

  /// Warning shown when a widget overlaps another widget on the grid.
  ///
  /// In en, this message translates to:
  /// **'Overlaps another widget'**
  String get overlapWarning;

  /// Widget palette category for gauges, bars, and charts.
  ///
  /// In en, this message translates to:
  /// **'Gauges & bars'**
  String get widgetCategoriesGauges;

  /// Widget palette category for summaries, badges, and text.
  ///
  /// In en, this message translates to:
  /// **'Info & labels'**
  String get widgetCategoriesInfo;

  /// Toggle safety lock that prevents entering layout editing while driving.
  ///
  /// In en, this message translates to:
  /// **'Driving mode lock'**
  String get drivingMode;

  /// Explanation of driving mode editor lock.
  ///
  /// In en, this message translates to:
  /// **'Lock dashboard editing while driving to reduce distraction.'**
  String get drivingModeDescription;

  /// Safety message when user attempts to edit while driving mode is active.
  ///
  /// In en, this message translates to:
  /// **'Editing is locked in driving mode. Disable driving mode when safely parked.'**
  String get drivingModeBlockedEdit;

  /// Theme mode setting label.
  ///
  /// In en, this message translates to:
  /// **'Theme appearance'**
  String get themeMode;

  /// Dark color theme option.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// Light color theme option.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// System color theme option.
  ///
  /// In en, this message translates to:
  /// **'Follow system'**
  String get themeSystem;

  /// Driving telemetry scenario for the development simulator.
  ///
  /// In en, this message translates to:
  /// **'Simulator scenario'**
  String get simulatorScenario;

  /// Normal cruising simulator telemetry profile.
  ///
  /// In en, this message translates to:
  /// **'Normal cruising'**
  String get scenarioCruising;

  /// Spirited high-RPM simulator telemetry profile.
  ///
  /// In en, this message translates to:
  /// **'High-RPM sport'**
  String get scenarioSpirited;

  /// High coolant temperature warning simulator profile.
  ///
  /// In en, this message translates to:
  /// **'Overheat warning'**
  String get scenarioOverheating;

  /// Intermittent and stale quality simulator profile.
  ///
  /// In en, this message translates to:
  /// **'Degraded / stale signal'**
  String get scenarioDegraded;

  /// Status shown while recording a drive session.
  ///
  /// In en, this message translates to:
  /// **'Recording in progress'**
  String get recordingActive;

  /// Heading for persisted drive sessions list.
  ///
  /// In en, this message translates to:
  /// **'Recorded sessions'**
  String get driveSessions;

  /// Empty state when no drive sessions exist in the database.
  ///
  /// In en, this message translates to:
  /// **'No recorded sessions yet'**
  String get noDriveSessions;

  /// Confirmation after exporting drive session as CSV.
  ///
  /// In en, this message translates to:
  /// **'Session CSV copied to clipboard.'**
  String get exportCsvCopied;

  /// Confirmation after exporting drive session as JSON.
  ///
  /// In en, this message translates to:
  /// **'Session JSON copied to clipboard.'**
  String get exportJsonCopied;

  /// Confirmation dialog title before deleting a drive session.
  ///
  /// In en, this message translates to:
  /// **'Delete drive session?'**
  String get deleteSessionTitle;

  /// Confirmation dialog message before deleting a drive session.
  ///
  /// In en, this message translates to:
  /// **'This recorded session and all its telemetry samples will be permanently deleted.'**
  String get deleteSessionBody;

  /// Short label for estimated telemetry quality.
  ///
  /// In en, this message translates to:
  /// **'Estimated'**
  String get qualityEstimated;

  /// Short label for timed-out telemetry quality.
  ///
  /// In en, this message translates to:
  /// **'Timeout'**
  String get qualityTimeout;

  /// Short label for out-of-range telemetry quality.
  ///
  /// In en, this message translates to:
  /// **'Out of range'**
  String get qualityOutOfRange;

  /// Short non-color alert status badge label.
  ///
  /// In en, this message translates to:
  /// **'Alert'**
  String get alertActiveLabel;

  /// Apply widget property changes.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get applyChanges;

  /// Tooltip to collapse the widget property inspector panel.
  ///
  /// In en, this message translates to:
  /// **'Close inspector'**
  String get closeInspector;

  /// Tooltip to open the widget property inspector.
  ///
  /// In en, this message translates to:
  /// **'Edit properties'**
  String get openInspector;

  /// Placeholder hint shown in the inspector when no widget is selected.
  ///
  /// In en, this message translates to:
  /// **'Select a widget on the canvas to configure its data, display, alerts, and layout.'**
  String get widgetPropertiesHint;

  /// Error message when saving locale preference fails.
  ///
  /// In en, this message translates to:
  /// **'Could not save language preference.'**
  String get localeSaveFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hans':
            return AppLocalizationsZhHans();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
