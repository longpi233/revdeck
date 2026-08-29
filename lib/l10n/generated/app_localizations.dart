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
