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
  /// **'Clearing stored and pending emissions codes may reset readiness monitors and erase freeze-frame data. Clearing codes does not repair the fault. Permanent codes stay until the vehicle verifies the repair.'**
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

  /// Import profile
  ///
  /// In en, this message translates to:
  /// **'Import profile'**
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
  /// **'Simulator mode'**
  String get simulatorMode;

  /// Empty state when no DTCs are available.
  ///
  /// In en, this message translates to:
  /// **'No fault codes reported'**
  String get noFaultCodes;

  /// Clear fault code support is unavailable on this connection.
  ///
  /// In en, this message translates to:
  /// **'This connection does not support clearing fault codes.'**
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

  /// Shown when no diagnostics source is connected.
  ///
  /// In en, this message translates to:
  /// **'Connect an adapter to read fault codes.'**
  String get diagnosticsConnect;

  /// Shown when diagnostics reads are unsupported.
  ///
  /// In en, this message translates to:
  /// **'Fault code reading is unavailable for this source.'**
  String get diagnosticsUnsupported;

  /// Shown before the first diagnostic scan.
  ///
  /// In en, this message translates to:
  /// **'Fault codes have not been read yet.'**
  String get diagnosticsNotRead;

  /// Shown during a read-only diagnostic scan.
  ///
  /// In en, this message translates to:
  /// **'Reading fault codes…'**
  String get diagnosticsReading;

  /// Shown when the scan returns no fault codes.
  ///
  /// In en, this message translates to:
  /// **'No fault codes reported.'**
  String get diagnosticsEmpty;

  /// Shown when a diagnostic scan or its save fails.
  ///
  /// In en, this message translates to:
  /// **'Could not read fault codes.'**
  String get diagnosticsReadError;

  /// Number of diagnostic fault code records returned in a scan.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{1 fault code} other{{count} fault codes}}'**
  String diagnosticsCodeCount(int count);

  /// Status of a stored fault code.
  ///
  /// In en, this message translates to:
  /// **'Stored'**
  String get diagnosticsStored;

  /// Status of a pending fault code.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get diagnosticsPending;

  /// Status of a permanent fault code.
  ///
  /// In en, this message translates to:
  /// **'Permanent'**
  String get diagnosticsPermanent;

  /// Adapter identity read from an ELM-compatible adapter.
  ///
  /// In en, this message translates to:
  /// **'Adapter: {banner}'**
  String diagnosticsAdapter(String banner);

  /// Vehicle protocol selected by the adapter.
  ///
  /// In en, this message translates to:
  /// **'Protocol: {protocol}'**
  String diagnosticsProtocol(String protocol);

  /// Signal label for manifold pressure.
  ///
  /// In en, this message translates to:
  /// **'Manifold pressure'**
  String get intakeManifoldPressure;

  /// Signal label for timing advance.
  ///
  /// In en, this message translates to:
  /// **'Timing advance'**
  String get timingAdvance;

  /// Signal label for mass air flow.
  ///
  /// In en, this message translates to:
  /// **'Mass air flow'**
  String get mafAirFlow;

  /// Signal label for throttle position.
  ///
  /// In en, this message translates to:
  /// **'Throttle position'**
  String get throttlePosition;

  /// Signal label for fuel tank level.
  ///
  /// In en, this message translates to:
  /// **'Fuel tank level'**
  String get fuelTankLevel;

  /// Signal label for control module voltage.
  ///
  /// In en, this message translates to:
  /// **'Control module voltage'**
  String get controlModuleVoltage;

  /// Signal label for engine oil temperature.
  ///
  /// In en, this message translates to:
  /// **'Engine oil temperature'**
  String get engineOilTemperature;

  /// Signal label for short-term fuel trim (bank 1).
  ///
  /// In en, this message translates to:
  /// **'Short-term fuel trim (bank 1)'**
  String get shortTermFuelTrimB1;

  /// Signal label for long-term fuel trim (bank 1).
  ///
  /// In en, this message translates to:
  /// **'Long-term fuel trim (bank 1)'**
  String get longTermFuelTrimB1;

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

  /// Toast/snackbar prompt shown on first back press in dashboard runtime.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit dashboard'**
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

  /// Bluetooth LE option in the OBD adapter selector
  ///
  /// In en, this message translates to:
  /// **'Bluetooth LE (BLE)'**
  String get obdBluetoothLe;

  /// Button that starts or repeats a Bluetooth LE scan
  ///
  /// In en, this message translates to:
  /// **'Scan for BLE adapters'**
  String get obdScanBle;

  /// Empty Bluetooth LE device list and supported profile hint
  ///
  /// In en, this message translates to:
  /// **'No BLE adapters found. Power on your Vgate, OBDGate, ELM327 BLE, or Nordic UART (NUS) OBD adapter and scan. Only documented GATT profiles are supported.'**
  String get obdNoBle;

  /// Runtime access required for Bluetooth LE on Android
  ///
  /// In en, this message translates to:
  /// **'Allow nearby-device access to use BLE adapters. On Android 11 and earlier, scanning requires location access.'**
  String get obdBlePermission;

  /// Bluetooth LE scan failure
  ///
  /// In en, this message translates to:
  /// **'Could not scan for BLE adapters. Check Bluetooth and permissions.'**
  String get obdBleDiscoveryFailed;

  /// Prompt when connecting without a Bluetooth LE device selected
  ///
  /// In en, this message translates to:
  /// **'Scan for and select a BLE adapter first.'**
  String get obdSelectBle;

  /// Selected device has no supported OBD GATT profile
  ///
  /// In en, this message translates to:
  /// **'This adapter does not expose a supported BLE OBD GATT profile.'**
  String get obdUnsupportedGattProfile;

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
  /// **'Ready requires a vehicle PID response. Configure the connection only while safely parked. Fault code clearing is available in Diagnostics.'**
  String get obdReadOnlyNotice;

  /// OBD adapter connection interface: obdUsbSerial
  ///
  /// In en, this message translates to:
  /// **'USB Serial'**
  String get obdUsbSerial;

  /// OBD adapter connection interface: obdRefreshUsb
  ///
  /// In en, this message translates to:
  /// **'Refresh USB adapters'**
  String get obdRefreshUsb;

  /// OBD adapter connection interface: obdNoUsb
  ///
  /// In en, this message translates to:
  /// **'No USB serial adapter found. Attach an adapter and refresh.'**
  String get obdNoUsb;

  /// OBD adapter connection interface: obdUsbDiscoveryFailed
  ///
  /// In en, this message translates to:
  /// **'Could not list USB serial adapters. Check the USB connection and refresh.'**
  String get obdUsbDiscoveryFailed;

  /// OBD adapter connection interface: obdSelectUsb
  ///
  /// In en, this message translates to:
  /// **'Select an attached USB serial adapter first.'**
  String get obdSelectUsb;

  /// OBD adapter connection interface: obdUsbPermission
  ///
  /// In en, this message translates to:
  /// **'USB access was not granted. Tap Connect to request access again.'**
  String get obdUsbPermission;

  /// OBD adapter connection interface: obdUsbBaudRate
  ///
  /// In en, this message translates to:
  /// **'USB baud rate'**
  String get obdUsbBaudRate;

  /// OBD adapter connection interface: obdAdapterProfile
  ///
  /// In en, this message translates to:
  /// **'Adapter profile'**
  String get obdAdapterProfile;

  /// OBD adapter connection interface: obdProfileAuto
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get obdProfileAuto;

  /// OBD adapter connection interface: obdProfileStandard
  ///
  /// In en, this message translates to:
  /// **'ELM327 Standard'**
  String get obdProfileStandard;

  /// OBD adapter connection interface: obdProfileCloneSafe
  ///
  /// In en, this message translates to:
  /// **'ELM327 Clone-Safe'**
  String get obdProfileCloneSafe;

  /// OBD adapter connection interface: obdProfileObdGate
  ///
  /// In en, this message translates to:
  /// **'OBDGate / Vgate'**
  String get obdProfileObdGate;

  /// OBD adapter connection interface: obdProfileStn
  ///
  /// In en, this message translates to:
  /// **'STN / OBDLink'**
  String get obdProfileStn;

  /// OBD adapter connection interface: obdProtocol
  ///
  /// In en, this message translates to:
  /// **'OBD protocol'**
  String get obdProtocol;

  /// OBD adapter connection interface: obdProtocolAuto
  ///
  /// In en, this message translates to:
  /// **'Auto (ATSP0)'**
  String get obdProtocolAuto;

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
  /// **'Lock dashboard editing and fault code clearing while driving.'**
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

  /// Shown when starting or stopping recording fails.
  ///
  /// In en, this message translates to:
  /// **'Could not finish recording. See Recordings for details.'**
  String get recordingOperationFailed;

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

  /// Source badge for vehicle OBD recordings.
  ///
  /// In en, this message translates to:
  /// **'OBD'**
  String get recordingSourceObd;

  /// Source badge for simulated recordings.
  ///
  /// In en, this message translates to:
  /// **'Simulator'**
  String get recordingSourceSimulator;

  /// Source badge when a legacy recording has no known source.
  ///
  /// In en, this message translates to:
  /// **'Unknown source'**
  String get recordingSourceUnknown;

  /// Title of the drive session summary sheet.
  ///
  /// In en, this message translates to:
  /// **'Session summary'**
  String get sessionSummary;

  /// Error shown when loading the drive session summary fails.
  ///
  /// In en, this message translates to:
  /// **'Could not load the session summary.'**
  String get sessionSummaryFailed;

  /// No description provided for @sessionUsableSamples.
  ///
  /// In en, this message translates to:
  /// **'{count} usable samples'**
  String sessionUsableSamples(int count);

  /// Empty state for session signal statistics.
  ///
  /// In en, this message translates to:
  /// **'No usable measurements.'**
  String get sessionNoUsableSamples;

  /// No description provided for @sessionSignalStats.
  ///
  /// In en, this message translates to:
  /// **'Min {min} · Avg {average} · Max {max} {unit}'**
  String sessionSignalStats(
    String min,
    String average,
    String max,
    String unit,
  );

  /// Title of the session export dialog.
  ///
  /// In en, this message translates to:
  /// **'Export privacy'**
  String get sessionExportPrivacy;

  /// Privacy notice before exporting the session.
  ///
  /// In en, this message translates to:
  /// **'Exports include timestamps and driving measurements. Raw diagnostic payloads may contain vehicle identifiers. Review the data before sharing.'**
  String get sessionExportPrivacyNotice;

  /// Label of the switch controlling session export redaction.
  ///
  /// In en, this message translates to:
  /// **'Redact raw diagnostic data and adapter name'**
  String get sessionExportRedact;

  /// Action to save a drive session export to a file.
  ///
  /// In en, this message translates to:
  /// **'Save to file'**
  String get sessionExportSave;

  /// Action to copy a drive session export.
  ///
  /// In en, this message translates to:
  /// **'Copy to clipboard'**
  String get sessionExportCopy;

  /// Confirmation after saving a drive session export.
  ///
  /// In en, this message translates to:
  /// **'Session saved to file.'**
  String get sessionExportSaved;

  /// Confirmation that an unsupported file save fell back to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'File saving is unavailable. Session copied to clipboard.'**
  String get sessionExportFallback;

  /// Error shown when exporting a drive session fails.
  ///
  /// In en, this message translates to:
  /// **'Could not export the session.'**
  String get sessionExportFailed;

  /// Tooltip for the drive session cleanup menu.
  ///
  /// In en, this message translates to:
  /// **'Storage & cleanup'**
  String get sessionStorageCleanup;

  /// Action to delete finished simulator sessions.
  ///
  /// In en, this message translates to:
  /// **'Delete simulator sessions'**
  String get sessionDeleteSimulator;

  /// Confirmation before deleting finished simulator sessions.
  ///
  /// In en, this message translates to:
  /// **'Delete all finished simulator sessions and their samples from this device?'**
  String get sessionDeleteSimulatorConfirm;

  /// Action to delete finished sessions from more than 30 days ago.
  ///
  /// In en, this message translates to:
  /// **'Clear older than 30 days'**
  String get sessionDeleteOlder;

  /// Confirmation before deleting older finished sessions.
  ///
  /// In en, this message translates to:
  /// **'Delete finished sessions that started more than 30 days ago and their samples from this device?'**
  String get sessionDeleteOlderConfirm;

  /// Simulator scenario with stationary vehicle speed.
  ///
  /// In en, this message translates to:
  /// **'Parked'**
  String get scenarioParked;

  /// Confirmation that the vehicle is parked.
  ///
  /// In en, this message translates to:
  /// **'Vehicle is safely parked and stationary'**
  String get clearDtcConfirmStationary;

  /// Acknowledgment of the fault code clear warning.
  ///
  /// In en, this message translates to:
  /// **'I understand clearing codes does not repair the fault'**
  String get clearDtcConfirmWarning;

  /// Reason for blocking an unconfirmed clear.
  ///
  /// In en, this message translates to:
  /// **'Both safety confirmations are required.'**
  String get clearDtcConfirmationsRequired;

  /// Reason for blocking a clear with driving mode on.
  ///
  /// In en, this message translates to:
  /// **'Turn off the driving mode lock when safely parked to clear codes.'**
  String get clearDtcDrivingLocked;

  /// Reason for blocking a clear while the vehicle is moving.
  ///
  /// In en, this message translates to:
  /// **'Stop and safely park the vehicle to clear codes.'**
  String get clearDtcMoving;

  /// Reason for blocking a clear when standard OBD vehicle speed cannot be verified.
  ///
  /// In en, this message translates to:
  /// **'A fresh vehicle speed reading is required to clear codes.'**
  String get clearDtcSpeedUnavailable;

  /// Reason for blocking a clear during an active drive recording.
  ///
  /// In en, this message translates to:
  /// **'Finish the drive recording before clearing codes.'**
  String get clearDtcRecordingActive;

  /// Reason for blocking a clear without a ready session.
  ///
  /// In en, this message translates to:
  /// **'Connect to a ready OBD session to clear codes.'**
  String get clearDtcConnect;

  /// Reason for blocking a clear during a diagnostic operation.
  ///
  /// In en, this message translates to:
  /// **'Wait for the current diagnostics operation to finish.'**
  String get clearDtcBusy;

  /// Description of an invalid DTC.
  ///
  /// In en, this message translates to:
  /// **'Unrecognized fault code format'**
  String get diagnosticsUnknownCode;

  /// Heading for recent fault code clear attempts.
  ///
  /// In en, this message translates to:
  /// **'Audit history'**
  String get diagnosticsAuditHistory;

  /// Empty audit history.
  ///
  /// In en, this message translates to:
  /// **'No fault code clear attempts recorded.'**
  String get diagnosticsAuditEmpty;

  /// Shown when the audit database cannot be read or written.
  ///
  /// In en, this message translates to:
  /// **'The clear audit log is unavailable.'**
  String get diagnosticsAuditUnavailable;

  /// Audit outcome after an acknowledged clear.
  ///
  /// In en, this message translates to:
  /// **'Succeeded'**
  String get diagnosticsAuditSuccess;

  /// Audit outcome when a safety gate prevented clearing.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get diagnosticsAuditBlocked;

  /// Audit outcome when the clear was unconfirmed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get diagnosticsAuditFailed;

  /// Audit detail when no valid clear acknowledgment was received.
  ///
  /// In en, this message translates to:
  /// **'The adapter did not confirm the clear.'**
  String get diagnosticsAuditUnconfirmed;

  /// Audit detail for a clear with a failed follow-up scan.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh fault codes after clearing.'**
  String get diagnosticsAuditRefreshFailed;

  /// Audit detail when the cleared count could not be measured.
  ///
  /// In en, this message translates to:
  /// **'Cleared code count unavailable.'**
  String get diagnosticsAuditCountUnknown;

  /// Vehicle profiles
  ///
  /// In en, this message translates to:
  /// **'Vehicle profiles'**
  String get vehicleProfiles;

  /// Pick JSON file
  ///
  /// In en, this message translates to:
  /// **'Pick JSON file'**
  String get profilePickFile;

  /// Restore previous profile
  ///
  /// In en, this message translates to:
  /// **'Restore previous profile'**
  String get profileRollback;

  /// Vehicle profiles could not be loaded.
  ///
  /// In en, this message translates to:
  /// **'Vehicle profiles could not be loaded.'**
  String get profileLoadFailed;

  /// Vehicle profile signal count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 signal} other{{count} signals}}'**
  String profileSignalCount(int count);

  /// Bundled
  ///
  /// In en, this message translates to:
  /// **'Bundled'**
  String get profileBundled;

  /// Imported
  ///
  /// In en, this message translates to:
  /// **'Imported'**
  String get profileImportedSource;

  /// Active
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get profileActive;

  /// Read-only Mode 01
  ///
  /// In en, this message translates to:
  /// **'Read-only Mode 01'**
  String get profileReadOnly;

  /// Adapter and protocol match
  ///
  /// In en, this message translates to:
  /// **'Adapter and protocol match'**
  String get profileCompatibilityMatched;

  /// Compatibility unconfirmed
  ///
  /// In en, this message translates to:
  /// **'Compatibility unconfirmed'**
  String get profileCompatibilityUnconfirmed;

  /// Compatibility mismatch
  ///
  /// In en, this message translates to:
  /// **'Compatibility mismatch'**
  String get profileCompatibilityMismatch;

  /// This profile's adapter or protocol requirements differ from the current connection. Signal values may be unavailable or inaccurate.
  ///
  /// In en, this message translates to:
  /// **'This profile\'s adapter or protocol requirements differ from the current connection. Signal values may be unavailable or inaccurate.'**
  String get profileMismatchWarning;

  /// Protocols:
  ///
  /// In en, this message translates to:
  /// **'Protocols: {values}'**
  String profileProtocols(String values);

  /// Adapter families:
  ///
  /// In en, this message translates to:
  /// **'Adapter families: {values}'**
  String profileAdapters(String values);

  /// Vehicle hints:
  ///
  /// In en, this message translates to:
  /// **'Vehicle hints: {values}'**
  String profileVehicleHints(String values);

  /// Supported by vehicle
  ///
  /// In en, this message translates to:
  /// **'Supported by vehicle'**
  String get profileSignalSupported;

  /// Unsupported by vehicle
  ///
  /// In en, this message translates to:
  /// **'Unsupported by vehicle'**
  String get profileSignalUnsupported;

  /// Manual
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get profileManualSignal;

  /// Activate
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get profileActivate;

  /// Save JSON
  ///
  /// In en, this message translates to:
  /// **'Save JSON'**
  String get profileSaveJson;

  /// Copy JSON
  ///
  /// In en, this message translates to:
  /// **'Copy JSON'**
  String get profileCopyJson;

  /// Profile JSON saved.
  ///
  /// In en, this message translates to:
  /// **'Profile JSON saved.'**
  String get profileJsonSaved;

  /// Profile JSON copied.
  ///
  /// In en, this message translates to:
  /// **'Profile JSON copied.'**
  String get profileJsonCopied;

  /// Vehicle profile imported.
  ///
  /// In en, this message translates to:
  /// **'Vehicle profile imported.'**
  String get profileImported;

  /// Vehicle profile JSON
  ///
  /// In en, this message translates to:
  /// **'Vehicle profile JSON'**
  String get profileJsonInput;

  /// Delete vehicle profile?
  ///
  /// In en, this message translates to:
  /// **'Delete vehicle profile?'**
  String get profileDeleteTitle;

  /// Delete
  ///
  /// In en, this message translates to:
  /// **'Delete {name}? If it is active, the app will switch to the bundled profile.'**
  String profileDeleteBody(String name);

  /// The profile operation could not be completed.
  ///
  /// In en, this message translates to:
  /// **'The profile operation could not be completed.'**
  String get profileOperationFailed;

  /// A profile with this ID already exists.
  ///
  /// In en, this message translates to:
  /// **'A profile with this ID already exists.'**
  String get profileDuplicate;

  /// This ID belongs to the bundled profile.
  ///
  /// In en, this message translates to:
  /// **'This ID belongs to the bundled profile.'**
  String get profileBundledProtected;

  /// The profile exceeds the 2 MiB limit.
  ///
  /// In en, this message translates to:
  /// **'The profile exceeds the 2 MiB limit.'**
  String get profileTooLarge;

  /// The profile exceeds the JSON nesting or node limit.
  ///
  /// In en, this message translates to:
  /// **'The profile exceeds the JSON nesting or node limit.'**
  String get profileTooComplex;

  /// Enter a valid UTF-8 JSON profile.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid UTF-8 JSON profile.'**
  String get profileInvalidJson;

  /// Missing or invalid profile field at
  ///
  /// In en, this message translates to:
  /// **'Missing or invalid profile field at {field}.'**
  String profileInvalidField(String field);

  /// Invalid or reserved ID at
  ///
  /// In en, this message translates to:
  /// **'Invalid or reserved ID at {field}.'**
  String profileInvalidId(String field);

  /// Enter a valid profile version, such as 1.0.0.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid profile version, such as 1.0.0.'**
  String get profileInvalidVersion;

  /// Only read-only Mode 01 signal PIDs are allowed. Check
  ///
  /// In en, this message translates to:
  /// **'Only read-only Mode 01 signal PIDs are allowed. Check {field}.'**
  String profileInvalidRequest(String field);

  /// Invalid signal unit at
  ///
  /// In en, this message translates to:
  /// **'Invalid signal unit at {field}.'**
  String profileInvalidUnit(String field);

  /// Invalid decoder or byte bounds at
  ///
  /// In en, this message translates to:
  /// **'Invalid decoder or byte bounds at {field}.'**
  String profileInvalidDecoder(String field);

  /// Invalid or overly complex arithmetic formula at
  ///
  /// In en, this message translates to:
  /// **'Invalid or overly complex arithmetic formula at {field}.'**
  String profileInvalidFormula(String field);

  /// Invalid numeric range at
  ///
  /// In en, this message translates to:
  /// **'Invalid numeric range at {field}.'**
  String profileInvalidRange(String field);

  /// Duplicate field or signal ID at
  ///
  /// In en, this message translates to:
  /// **'Duplicate field or signal ID at {field}.'**
  String profileDuplicateField(String field);

  /// Count of stored or pending codes absent from the follow-up scan.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 code cleared} other{{count} codes cleared}}'**
  String diagnosticsAuditClearedCount(int count);

  /// Heading for choosing which telemetry signals to record.
  ///
  /// In en, this message translates to:
  /// **'Recorded signals'**
  String get recordedSignals;

  /// Chip label to record all available telemetry signals.
  ///
  /// In en, this message translates to:
  /// **'All signals'**
  String get allSignals;

  /// Switch label to use Android 12+ wallpaper-derived accent color.
  ///
  /// In en, this message translates to:
  /// **'Dynamic Monet color'**
  String get dynamicMonetColor;

  /// Subtitle for dynamic Monet color switch.
  ///
  /// In en, this message translates to:
  /// **'Use Android 12+ system wallpaper accent colors when available'**
  String get dynamicMonetColorDescription;

  /// Heading for theme seed color preset swatches.
  ///
  /// In en, this message translates to:
  /// **'Theme color preset'**
  String get themeColorPreset;

  /// Unified progress bar widget name.
  ///
  /// In en, this message translates to:
  /// **'Progress bar'**
  String get widgetProgressBar;

  /// Orientation dropdown label for bar widgets.
  ///
  /// In en, this message translates to:
  /// **'Bar orientation'**
  String get barOrientation;

  /// Automatic bar orientation option.
  ///
  /// In en, this message translates to:
  /// **'Auto (by size)'**
  String get barOrientationAuto;

  /// Horizontal bar orientation option.
  ///
  /// In en, this message translates to:
  /// **'Horizontal'**
  String get barOrientationHorizontal;

  /// Vertical bar orientation option.
  ///
  /// In en, this message translates to:
  /// **'Vertical'**
  String get barOrientationVertical;

  /// Tooltip to toggle semi-transparent inspector sheet.
  ///
  /// In en, this message translates to:
  /// **'Toggle transparent preview'**
  String get transparentOverlay;

  /// Confirmation dialog title before restoring unsaved editor changes.
  ///
  /// In en, this message translates to:
  /// **'Restore saved dashboard?'**
  String get confirmRestoreTitle;

  /// Confirmation dialog message before restoring unsaved editor changes.
  ///
  /// In en, this message translates to:
  /// **'Discard all unsaved edits in this session and restore the last saved layout?'**
  String get confirmRestoreBody;

  /// Filter chip for all signal categories.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get signalCategoryAll;

  /// Signal category for RPM, throttle, ignition timing.
  ///
  /// In en, this message translates to:
  /// **'Powertrain'**
  String get signalCategoryPowertrain;

  /// Signal category for speed and engine load.
  ///
  /// In en, this message translates to:
  /// **'Speed & Load'**
  String get signalCategorySpeedAndLoad;

  /// Signal category for coolant, oil, intake temperatures.
  ///
  /// In en, this message translates to:
  /// **'Thermal'**
  String get signalCategoryThermal;

  /// Signal category for MAP, MAF, fuel tank and trims.
  ///
  /// In en, this message translates to:
  /// **'Intake & Fuel'**
  String get signalCategoryIntakeAndFuel;

  /// Signal category for battery and control module voltages.
  ///
  /// In en, this message translates to:
  /// **'Electrical'**
  String get signalCategoryElectrical;

  /// Signal category for custom vehicle profile signals.
  ///
  /// In en, this message translates to:
  /// **'Custom / Vehicle'**
  String get signalCategoryCustom;

  /// Hint text for signal search box.
  ///
  /// In en, this message translates to:
  /// **'Search signals by name, ID or unit'**
  String get searchSignalsHint;

  /// Title for single-signal picker sheet.
  ///
  /// In en, this message translates to:
  /// **'Select signal'**
  String get selectSignal;

  /// Title for multi-signal picker sheet.
  ///
  /// In en, this message translates to:
  /// **'Add signals'**
  String get addSignals;

  /// Confirm button label with selected signal count.
  ///
  /// In en, this message translates to:
  /// **'Add ({count})'**
  String addSignalCount(int count);

  /// Shown when search/category filters yield no signals.
  ///
  /// In en, this message translates to:
  /// **'No matching signals'**
  String get noMatchingSignals;

  /// Button label to add signals to the recording list.
  ///
  /// In en, this message translates to:
  /// **'Add signal'**
  String get addSignalAction;

  /// Summary badge of custom recorded signal count.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectedSignalsCount(int count);

  /// Action label to open the recorded session line chart.
  ///
  /// In en, this message translates to:
  /// **'View chart'**
  String get viewChart;

  /// AppBar title for recorded session line chart page.
  ///
  /// In en, this message translates to:
  /// **'Drive chart'**
  String get sessionChartTitle;

  /// Tooltip for zooming in on the session chart.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get chartZoomIn;

  /// Tooltip for zooming out on the session chart.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get chartZoomOut;

  /// Tooltip for resetting session chart zoom and pan.
  ///
  /// In en, this message translates to:
  /// **'Reset zoom'**
  String get chartResetZoom;

  /// Hint shown on multi-signal overlay chart.
  ///
  /// In en, this message translates to:
  /// **'Multi-signal normalized scale (0%–100%); select one signal for exact axis values'**
  String get normalizedScaleHint;

  /// Gesture instruction shown in session chart page.
  ///
  /// In en, this message translates to:
  /// **'Pinch or drag to pan & zoom · Tap curve to inspect values'**
  String get chartInspectHint;

  /// Empty chart placeholder when no usable samples match.
  ///
  /// In en, this message translates to:
  /// **'No numeric samples recorded for the selected signals'**
  String get chartNoData;

  /// Audit outcome label when a clear attempt was interrupted before completion.
  ///
  /// In en, this message translates to:
  /// **'Interrupted (outcome unknown)'**
  String get diagnosticsAuditInterrupted;

  /// Warning shown when DTCs are read successfully from the ECU but SQLite persistence fails.
  ///
  /// In en, this message translates to:
  /// **'Fault codes were read, but could not be saved locally.'**
  String get diagnosticsSaveFailedWarning;

  /// Theme preset color option: Cobalt blue.
  ///
  /// In en, this message translates to:
  /// **'Cobalt blue'**
  String get themePresetCobalt;

  /// Theme preset color option: Emerald green.
  ///
  /// In en, this message translates to:
  /// **'Emerald green'**
  String get themePresetEmerald;

  /// Theme preset color option: Amber sport.
  ///
  /// In en, this message translates to:
  /// **'Amber sport'**
  String get themePresetAmberSport;

  /// Theme preset color option: Crimson track.
  ///
  /// In en, this message translates to:
  /// **'Crimson track'**
  String get themePresetCrimsonTrack;

  /// Theme preset color option: Violet.
  ///
  /// In en, this message translates to:
  /// **'Violet'**
  String get themePresetViolet;

  /// Theme preset color option: Cyan.
  ///
  /// In en, this message translates to:
  /// **'Cyan'**
  String get themePresetCyan;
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
