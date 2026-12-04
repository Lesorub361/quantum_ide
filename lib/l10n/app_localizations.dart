import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_ru.dart';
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
/// import 'l10n/app_localizations.dart';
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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('es'),
    Locale('fr'),
    Locale('ru'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'QuantumIDE'**
  String get appTitle;

  /// No description provided for @explorer.
  ///
  /// In en, this message translates to:
  /// **'Explorer'**
  String get explorer;

  /// No description provided for @newFile.
  ///
  /// In en, this message translates to:
  /// **'New File'**
  String get newFile;

  /// No description provided for @newFolder.
  ///
  /// In en, this message translates to:
  /// **'New Folder'**
  String get newFolder;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @projectNotOpened.
  ///
  /// In en, this message translates to:
  /// **'Project not opened'**
  String get projectNotOpened;

  /// No description provided for @selectFileToStart.
  ///
  /// In en, this message translates to:
  /// **'Select a file in the explorer to start working'**
  String get selectFileToStart;

  /// No description provided for @openExplorer.
  ///
  /// In en, this message translates to:
  /// **'Open Explorer'**
  String get openExplorer;

  /// No description provided for @confirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Confirm Delete'**
  String get confirmDelete;

  /// No description provided for @areYouSureDelete.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete {name}?'**
  String areYouSureDelete(String name);

  /// No description provided for @terminal.
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get terminal;

  /// No description provided for @run.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get run;

  /// No description provided for @build.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get build;

  /// No description provided for @aiAgent.
  ///
  /// In en, this message translates to:
  /// **'AI Agent'**
  String get aiAgent;

  /// No description provided for @servers.
  ///
  /// In en, this message translates to:
  /// **'Servers'**
  String get servers;

  /// No description provided for @buildLogs.
  ///
  /// In en, this message translates to:
  /// **'Build logs'**
  String get buildLogs;

  /// No description provided for @appLogs.
  ///
  /// In en, this message translates to:
  /// **'App Logs'**
  String get appLogs;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @hotReload.
  ///
  /// In en, this message translates to:
  /// **'Hot Reload'**
  String get hotReload;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @runProject.
  ///
  /// In en, this message translates to:
  /// **'Run Project'**
  String get runProject;

  /// No description provided for @pubGet.
  ///
  /// In en, this message translates to:
  /// **'Pub Get'**
  String get pubGet;

  /// No description provided for @setupSdk.
  ///
  /// In en, this message translates to:
  /// **'Setup SDK'**
  String get setupSdk;

  /// No description provided for @clean.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get clean;

  /// No description provided for @buildApk.
  ///
  /// In en, this message translates to:
  /// **'Build APK'**
  String get buildApk;

  /// No description provided for @welcomeMessage.
  ///
  /// In en, this message translates to:
  /// **'Welcome to your premium environment.'**
  String get welcomeMessage;

  /// No description provided for @typeRunToStart.
  ///
  /// In en, this message translates to:
  /// **'Type run to start your project.'**
  String get typeRunToStart;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @interfaceAndLocalization.
  ///
  /// In en, this message translates to:
  /// **'Interface & Localization'**
  String get interfaceAndLocalization;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark Theme'**
  String get darkTheme;

  /// No description provided for @lightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light Theme'**
  String get lightTheme;

  /// No description provided for @colorPalette.
  ///
  /// In en, this message translates to:
  /// **'Color Palette'**
  String get colorPalette;

  /// No description provided for @customColor.
  ///
  /// In en, this message translates to:
  /// **'Custom Color'**
  String get customColor;

  /// No description provided for @accentColor.
  ///
  /// In en, this message translates to:
  /// **'Accent Color'**
  String get accentColor;

  /// No description provided for @projectIcon.
  ///
  /// In en, this message translates to:
  /// **'Project Icon'**
  String get projectIcon;

  /// No description provided for @defaultAccent.
  ///
  /// In en, this message translates to:
  /// **'Default'**
  String get defaultAccent;

  /// No description provided for @codeEditor.
  ///
  /// In en, this message translates to:
  /// **'Code Editor'**
  String get codeEditor;

  /// No description provided for @editorFontSize.
  ///
  /// In en, this message translates to:
  /// **'Editor Font Size'**
  String get editorFontSize;

  /// No description provided for @autoCompletion.
  ///
  /// In en, this message translates to:
  /// **'Auto-completion'**
  String get autoCompletion;

  /// No description provided for @showCodeHints.
  ///
  /// In en, this message translates to:
  /// **'Show code hints'**
  String get showCodeHints;

  /// No description provided for @aiAutoCompletion.
  ///
  /// In en, this message translates to:
  /// **'AI Auto-completion'**
  String get aiAutoCompletion;

  /// No description provided for @geminiCodeGeneration.
  ///
  /// In en, this message translates to:
  /// **'Gemini code generation'**
  String get geminiCodeGeneration;

  /// No description provided for @wordWrap.
  ///
  /// In en, this message translates to:
  /// **'Word Wrap'**
  String get wordWrap;

  /// No description provided for @wordWrapDescription.
  ///
  /// In en, this message translates to:
  /// **'Soft wrap lines in editor'**
  String get wordWrapDescription;

  /// No description provided for @lineNumbers.
  ///
  /// In en, this message translates to:
  /// **'Line Numbers'**
  String get lineNumbers;

  /// No description provided for @showLineNumbers.
  ///
  /// In en, this message translates to:
  /// **'Show line numbers'**
  String get showLineNumbers;

  /// No description provided for @minimap.
  ///
  /// In en, this message translates to:
  /// **'Minimap'**
  String get minimap;

  /// No description provided for @showMinimap.
  ///
  /// In en, this message translates to:
  /// **'Show editor minimap'**
  String get showMinimap;

  /// No description provided for @autoSave.
  ///
  /// In en, this message translates to:
  /// **'Auto-save'**
  String get autoSave;

  /// No description provided for @autoSaveDescription.
  ///
  /// In en, this message translates to:
  /// **'Save changes after 2s'**
  String get autoSaveDescription;

  /// No description provided for @terminalFontSize.
  ///
  /// In en, this message translates to:
  /// **'Terminal Font Size'**
  String get terminalFontSize;

  /// No description provided for @terminalTheme.
  ///
  /// In en, this message translates to:
  /// **'Terminal Theme'**
  String get terminalTheme;

  /// No description provided for @toolsAndAi.
  ///
  /// In en, this message translates to:
  /// **'Tools & AI'**
  String get toolsAndAi;

  /// No description provided for @aiProviders.
  ///
  /// In en, this message translates to:
  /// **'AI Providers'**
  String get aiProviders;

  /// No description provided for @aiProvidersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Gemini, OpenAI, Ollama etc.'**
  String get aiProvidersSubtitle;

  /// No description provided for @ubuntuPackages.
  ///
  /// In en, this message translates to:
  /// **'Ubuntu Packages'**
  String get ubuntuPackages;

  /// No description provided for @manageCliTools.
  ///
  /// In en, this message translates to:
  /// **'Manage CLI tools'**
  String get manageCliTools;

  /// No description provided for @hosts.
  ///
  /// In en, this message translates to:
  /// **'Hosts'**
  String get hosts;

  /// No description provided for @localRemoteHosts.
  ///
  /// In en, this message translates to:
  /// **'Local/remote hosts'**
  String get localRemoteHosts;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @showHiddenFiles.
  ///
  /// In en, this message translates to:
  /// **'Show Hidden Files'**
  String get showHiddenFiles;

  /// No description provided for @showHiddenFilesDescription.
  ///
  /// In en, this message translates to:
  /// **'Show .* files'**
  String get showHiddenFilesDescription;

  /// No description provided for @vibration.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get vibration;

  /// No description provided for @hapticFeedback.
  ///
  /// In en, this message translates to:
  /// **'Haptic feedback'**
  String get hapticFeedback;

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About App'**
  String get aboutApp;

  /// No description provided for @aboutAppSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Quantum IDE v1.0.0'**
  String get aboutAppSubtitle;

  /// No description provided for @selectPalette.
  ///
  /// In en, this message translates to:
  /// **'Select Palette'**
  String get selectPalette;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @resetToDefault.
  ///
  /// In en, this message translates to:
  /// **'Reset to Default'**
  String get resetToDefault;

  /// No description provided for @aboutDialogContent.
  ///
  /// In en, this message translates to:
  /// **'AI-powered mobile IDE built with Flutter.\n© 2026 Quantum IDE'**
  String get aboutDialogContent;

  /// No description provided for @ubuntuDarkPurple.
  ///
  /// In en, this message translates to:
  /// **'Ubuntu Dark Purple'**
  String get ubuntuDarkPurple;

  /// No description provided for @pureDark.
  ///
  /// In en, this message translates to:
  /// **'Pure Dark'**
  String get pureDark;

  /// No description provided for @searchProjects.
  ///
  /// In en, this message translates to:
  /// **'Search projects...'**
  String get searchProjects;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @market.
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get market;

  /// No description provided for @projectsHeader.
  ///
  /// In en, this message translates to:
  /// **'Projects ({count})'**
  String projectsHeader(int count);

  /// No description provided for @noProjects.
  ///
  /// In en, this message translates to:
  /// **'No projects'**
  String get noProjects;

  /// No description provided for @nothingFound.
  ///
  /// In en, this message translates to:
  /// **'Nothing found'**
  String get nothingFound;

  /// No description provided for @createFirstProject.
  ///
  /// In en, this message translates to:
  /// **'Create first project'**
  String get createFirstProject;

  /// No description provided for @projectActions.
  ///
  /// In en, this message translates to:
  /// **'Project Actions'**
  String get projectActions;

  /// No description provided for @fixAndroidBuild.
  ///
  /// In en, this message translates to:
  /// **'Fix Android Build (AGP + compileSdk)'**
  String get fixAndroidBuild;

  /// No description provided for @patchAndroidBuildDescription.
  ///
  /// In en, this message translates to:
  /// **'Patch android-36 / AGP 8.7.3 / compileSdk 35'**
  String get patchAndroidBuildDescription;

  /// No description provided for @buildApkDescription.
  ///
  /// In en, this message translates to:
  /// **'flutter build apk --debug'**
  String get buildApkDescription;

  /// No description provided for @apkBuildFixed.
  ///
  /// In en, this message translates to:
  /// **'✅ Android build files fixed for \"{name}\"'**
  String apkBuildFixed(String name);

  /// No description provided for @confirmDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Delete'**
  String confirmDeleteTitle(String name);

  /// No description provided for @confirmDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'Delete only from the list or delete files as well?'**
  String get confirmDeleteMessage;

  /// No description provided for @deleteFromListOnly.
  ///
  /// In en, this message translates to:
  /// **'From list'**
  String get deleteFromListOnly;

  /// No description provided for @deleteFromDisk.
  ///
  /// In en, this message translates to:
  /// **'From disk'**
  String get deleteFromDisk;

  /// No description provided for @projectSettings.
  ///
  /// In en, this message translates to:
  /// **'Project Settings'**
  String get projectSettings;

  /// No description provided for @createProject.
  ///
  /// In en, this message translates to:
  /// **'Create Project'**
  String get createProject;

  /// No description provided for @projectName.
  ///
  /// In en, this message translates to:
  /// **'Project Name'**
  String get projectName;

  /// No description provided for @projectType.
  ///
  /// In en, this message translates to:
  /// **'PROJECT TYPE'**
  String get projectType;

  /// No description provided for @androidCompileSdkVersion.
  ///
  /// In en, this message translates to:
  /// **'ANDROID compileSdk VERSION'**
  String get androidCompileSdkVersion;

  /// No description provided for @defaultSdkVersion.
  ///
  /// In en, this message translates to:
  /// **'Default: 35'**
  String get defaultSdkVersion;

  /// No description provided for @targetPlatforms.
  ///
  /// In en, this message translates to:
  /// **'TARGET DEVICES / PLATFORMS'**
  String get targetPlatforms;

  /// No description provided for @saveAction.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveAction;

  /// No description provided for @code.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get code;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @fastCommands.
  ///
  /// In en, this message translates to:
  /// **'QUICK COMMANDS'**
  String get fastCommands;

  /// No description provided for @serverAddress.
  ///
  /// In en, this message translates to:
  /// **'Server Address'**
  String get serverAddress;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied: {value}'**
  String copied(String value);

  /// No description provided for @stopServer.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stopServer;

  /// No description provided for @command.
  ///
  /// In en, this message translates to:
  /// **'COMMAND'**
  String get command;

  /// No description provided for @serverStarted.
  ///
  /// In en, this message translates to:
  /// **'Server Started'**
  String get serverStarted;

  /// No description provided for @openAddressInBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open this address in Android browser'**
  String get openAddressInBrowser;

  /// No description provided for @copyUrl.
  ///
  /// In en, this message translates to:
  /// **'Copy URL'**
  String get copyUrl;

  /// No description provided for @openProjectToSeeCommands.
  ///
  /// In en, this message translates to:
  /// **'Open a project to see run commands'**
  String get openProjectToSeeCommands;

  /// No description provided for @running.
  ///
  /// In en, this message translates to:
  /// **'Running...'**
  String get running;

  /// No description provided for @chat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chat;

  /// No description provided for @agents.
  ///
  /// In en, this message translates to:
  /// **'Agents'**
  String get agents;

  /// No description provided for @askAiHint.
  ///
  /// In en, this message translates to:
  /// **'Ask {provider}...'**
  String askAiHint(String provider);

  /// No description provided for @selectModel.
  ///
  /// In en, this message translates to:
  /// **'Select Model'**
  String get selectModel;

  /// No description provided for @clearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear History'**
  String get clearHistory;

  /// No description provided for @askAboutCode.
  ///
  /// In en, this message translates to:
  /// **'Ask about the code'**
  String get askAboutCode;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @workingOnFile.
  ///
  /// In en, this message translates to:
  /// **'I\'m working on the file: {file}. \nHere is its content:\n```\n{code}\n```\n\nMy question: {question}'**
  String workingOnFile(String file, String code, String question);

  /// No description provided for @aiAskDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Agent Query'**
  String get aiAskDialogTitle;

  /// No description provided for @aiAskFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder: {name}'**
  String aiAskFolder(String name);

  /// No description provided for @aiAskFile.
  ///
  /// In en, this message translates to:
  /// **'File: {name}'**
  String aiAskFile(String name);

  /// No description provided for @aiAskFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the task (e.g. \"create a controller\", \"add a data model\"...)'**
  String get aiAskFolderHint;

  /// No description provided for @aiAskFileHint.
  ///
  /// In en, this message translates to:
  /// **'What needs to be done? (e.g. \"add email validation\", \"optimize method\"...)'**
  String get aiAskFileHint;

  /// No description provided for @decline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get decline;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @showChanges.
  ///
  /// In en, this message translates to:
  /// **'Show changes'**
  String get showChanges;

  /// No description provided for @changesInFile.
  ///
  /// In en, this message translates to:
  /// **'Changes in {name}'**
  String changesInFile(String name);

  /// No description provided for @noFilesFound.
  ///
  /// In en, this message translates to:
  /// **'No files found'**
  String get noFilesFound;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @errorOccurred.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String errorOccurred(String error);

  /// No description provided for @aiProvidersInfo.
  ///
  /// In en, this message translates to:
  /// **'Add API keys for different AI providers. Local models (Ollama/LM Studio) do not require a key.'**
  String get aiProvidersInfo;

  /// No description provided for @activeProvider.
  ///
  /// In en, this message translates to:
  /// **'Active Provider'**
  String get activeProvider;

  /// No description provided for @requiresApiKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'Requires API Key'**
  String get requiresApiKeyLabel;

  /// No description provided for @localNoKey.
  ///
  /// In en, this message translates to:
  /// **'Local — no key'**
  String get localNoKey;

  /// No description provided for @activeCaps.
  ///
  /// In en, this message translates to:
  /// **'ACTIVE'**
  String get activeCaps;

  /// No description provided for @apiKeyLabel.
  ///
  /// In en, this message translates to:
  /// **'API Key'**
  String get apiKeyLabel;

  /// No description provided for @keySaved.
  ///
  /// In en, this message translates to:
  /// **'API key saved'**
  String get keySaved;

  /// No description provided for @urlSaved.
  ///
  /// In en, this message translates to:
  /// **'URL saved'**
  String get urlSaved;

  /// No description provided for @serverUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get serverUrlLabel;

  /// No description provided for @ollamaPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'💡 To connect from a phone, use your computer\'s IP (e.g. http://192.168.1.10:11434)'**
  String get ollamaPhoneHint;

  /// No description provided for @modelLabel.
  ///
  /// In en, this message translates to:
  /// **'MODEL'**
  String get modelLabel;

  /// No description provided for @searching.
  ///
  /// In en, this message translates to:
  /// **'Searching...'**
  String get searching;

  /// No description provided for @findModels.
  ///
  /// In en, this message translates to:
  /// **'Find Models'**
  String get findModels;

  /// No description provided for @searchModelHint.
  ///
  /// In en, this message translates to:
  /// **'Search model (qwen, gemini, free...)'**
  String get searchModelHint;

  /// No description provided for @customModelHint.
  ///
  /// In en, this message translates to:
  /// **'Or enter model name manually...'**
  String get customModelHint;

  /// No description provided for @modelInstalled.
  ///
  /// In en, this message translates to:
  /// **'Model set to {name}'**
  String modelInstalled(String name);

  /// No description provided for @modelsNotFound.
  ///
  /// In en, this message translates to:
  /// **'No models found. Click \"Find Models\".'**
  String get modelsNotFound;

  /// No description provided for @available.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get available;

  /// No description provided for @quotaLimit.
  ///
  /// In en, this message translates to:
  /// **'Quota limit / high load'**
  String get quotaLimit;

  /// No description provided for @unavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get unavailable;

  /// No description provided for @availableCaps.
  ///
  /// In en, this message translates to:
  /// **'AVAILABLE'**
  String get availableCaps;

  /// No description provided for @activateProvider.
  ///
  /// In en, this message translates to:
  /// **'Activate Provider'**
  String get activateProvider;

  /// No description provided for @providerActivated.
  ///
  /// In en, this message translates to:
  /// **'{name} activated'**
  String providerActivated(String name);

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @acceptAll.
  ///
  /// In en, this message translates to:
  /// **'Accept all'**
  String get acceptAll;

  /// No description provided for @rejectAll.
  ///
  /// In en, this message translates to:
  /// **'Reject all'**
  String get rejectAll;

  /// No description provided for @projectAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Project Analysis'**
  String get projectAnalysis;

  /// No description provided for @problemsFound.
  ///
  /// In en, this message translates to:
  /// **'Problems found: {count} ({errors} errors, {warnings} warnings)'**
  String problemsFound(int count, int errors, int warnings);

  /// No description provided for @fixWithAi.
  ///
  /// In en, this message translates to:
  /// **'Fix with AI'**
  String get fixWithAi;

  /// No description provided for @runningCommand.
  ///
  /// In en, this message translates to:
  /// **'RUNNING COMMAND'**
  String runningCommand(String command);

  /// No description provided for @applyingChange.
  ///
  /// In en, this message translates to:
  /// **'Applying change: {path}...'**
  String applyingChange(String path);

  /// No description provided for @fileSuccessfullyWritten.
  ///
  /// In en, this message translates to:
  /// **'File {path} successfully written.'**
  String fileSuccessfullyWritten(String path);

  /// No description provided for @fileSuccessfullyDeleted.
  ///
  /// In en, this message translates to:
  /// **'File {path} successfully deleted.'**
  String fileSuccessfullyDeleted(String path);

  /// No description provided for @commandExecutedResult.
  ///
  /// In en, this message translates to:
  /// **'Command \"{command}\" executed. Result:\n{result}'**
  String commandExecutedResult(String command, String result);

  /// No description provided for @commandSentToTerminal.
  ///
  /// In en, this message translates to:
  /// **'Command \"{command}\" sent to terminal.'**
  String commandSentToTerminal(String command);

  /// No description provided for @unknownActionType.
  ///
  /// In en, this message translates to:
  /// **'Unknown action type: {type}'**
  String unknownActionType(String type);

  /// No description provided for @failedToApplyAction.
  ///
  /// In en, this message translates to:
  /// **'Failed to apply action: {error}'**
  String failedToApplyAction(String error);

  /// No description provided for @noErrorsFound.
  ///
  /// In en, this message translates to:
  /// **'No errors found'**
  String get noErrorsFound;

  /// No description provided for @noErrorsDescription.
  ///
  /// In en, this message translates to:
  /// **'Code analyzer checked your project. No issues or warnings found.'**
  String get noErrorsDescription;

  /// No description provided for @closeProject.
  ///
  /// In en, this message translates to:
  /// **'Close Project'**
  String get closeProject;

  /// No description provided for @closeProjectConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to close this project?'**
  String get closeProjectConfirm;

  /// No description provided for @sortByName.
  ///
  /// In en, this message translates to:
  /// **'By Name'**
  String get sortByName;

  /// No description provided for @sortBySize.
  ///
  /// In en, this message translates to:
  /// **'By Size'**
  String get sortBySize;

  /// No description provided for @sortByDate.
  ///
  /// In en, this message translates to:
  /// **'By Date'**
  String get sortByDate;

  /// No description provided for @goToDefinition.
  ///
  /// In en, this message translates to:
  /// **'Go to Definition'**
  String get goToDefinition;

  /// No description provided for @documentation.
  ///
  /// In en, this message translates to:
  /// **'Documentation'**
  String get documentation;

  /// No description provided for @usages.
  ///
  /// In en, this message translates to:
  /// **'Usages'**
  String get usages;

  /// No description provided for @cut.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get cut;

  /// No description provided for @paste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get paste;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get selectAll;

  /// No description provided for @line.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get line;

  /// No description provided for @column.
  ///
  /// In en, this message translates to:
  /// **'Column'**
  String get column;

  /// No description provided for @info.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get info;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @problems.
  ///
  /// In en, this message translates to:
  /// **'Problems'**
  String get problems;

  /// No description provided for @packages.
  ///
  /// In en, this message translates to:
  /// **'Packages'**
  String get packages;

  /// No description provided for @tools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get tools;

  /// No description provided for @searchFiles.
  ///
  /// In en, this message translates to:
  /// **'Search files...'**
  String get searchFiles;

  /// No description provided for @imageLoadError.
  ///
  /// In en, this message translates to:
  /// **'Error loading image'**
  String get imageLoadError;

  /// No description provided for @unsaved.
  ///
  /// In en, this message translates to:
  /// **'Unsaved'**
  String get unsaved;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @lineCol.
  ///
  /// In en, this message translates to:
  /// **'Ln {line}, Col {col}'**
  String lineCol(int line, int col);

  /// No description provided for @noOpenFiles.
  ///
  /// In en, this message translates to:
  /// **'No open files in editor'**
  String get noOpenFiles;

  /// No description provided for @fileNotFoundOnDisk.
  ///
  /// In en, this message translates to:
  /// **'File not found on disk'**
  String get fileNotFoundOnDisk;

  /// No description provided for @parsingError.
  ///
  /// In en, this message translates to:
  /// **'Parsing error: {error}'**
  String parsingError(String error);

  /// No description provided for @outlineEmptyOrUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Outline empty or unsupported'**
  String get outlineEmptyOrUnsupported;

  /// No description provided for @outlineHeader.
  ///
  /// In en, this message translates to:
  /// **'Structure: {filename}'**
  String outlineHeader(String filename);

  /// No description provided for @projectFolderNotFound.
  ///
  /// In en, this message translates to:
  /// **'Project folder not found'**
  String get projectFolderNotFound;

  /// No description provided for @rootFiles.
  ///
  /// In en, this message translates to:
  /// **'[Files in root]'**
  String get rootFiles;

  /// No description provided for @scanningError.
  ///
  /// In en, this message translates to:
  /// **'Scanning error: {error}'**
  String scanningError(String error);

  /// No description provided for @deleteFileConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete File'**
  String get deleteFileConfirmTitle;

  /// No description provided for @deleteFileConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to permanently delete file:\n\n{name}\nSize: {size}?'**
  String deleteFileConfirmMessage(String name, String size);

  /// No description provided for @fileDeletedSuccess.
  ///
  /// In en, this message translates to:
  /// **'File deleted successfully'**
  String get fileDeletedSuccess;

  /// No description provided for @deleteFileError.
  ///
  /// In en, this message translates to:
  /// **'Delete error: {error}'**
  String deleteFileError(String error);

  /// No description provided for @diskSpaceAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Disk space analysis...'**
  String get diskSpaceAnalysis;

  /// No description provided for @projectFolderEmpty.
  ///
  /// In en, this message translates to:
  /// **'Project folder empty'**
  String get projectFolderEmpty;

  /// No description provided for @projectSize.
  ///
  /// In en, this message translates to:
  /// **'Project size:'**
  String get projectSize;

  /// No description provided for @folderDistribution.
  ///
  /// In en, this message translates to:
  /// **'Folder Distribution'**
  String get folderDistribution;

  /// No description provided for @topHeavyFiles.
  ///
  /// In en, this message translates to:
  /// **'Top 10 Heavy Files'**
  String get topHeavyFiles;

  /// No description provided for @noHeavyFiles.
  ///
  /// In en, this message translates to:
  /// **'No heavy files'**
  String get noHeavyFiles;

  /// No description provided for @searchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search contents...'**
  String get searchPlaceholder;

  /// No description provided for @searchCaseSensitive.
  ///
  /// In en, this message translates to:
  /// **'Case sensitive'**
  String get searchCaseSensitive;

  /// No description provided for @searchWholeWord.
  ///
  /// In en, this message translates to:
  /// **'Whole word'**
  String get searchWholeWord;

  /// No description provided for @searchRegex.
  ///
  /// In en, this message translates to:
  /// **'Regular expression'**
  String get searchRegex;

  /// No description provided for @searchInvalidRegex.
  ///
  /// In en, this message translates to:
  /// **'Invalid regular expression'**
  String get searchInvalidRegex;

  /// No description provided for @searchNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches found'**
  String get searchNoMatches;

  /// No description provided for @searchMatchesFound.
  ///
  /// In en, this message translates to:
  /// **'Found {matches} matches in {files} files'**
  String searchMatchesFound(int matches, int files);

  /// No description provided for @searchError.
  ///
  /// In en, this message translates to:
  /// **'Search error: {error}'**
  String searchError(String error);

  /// No description provided for @searchingInProgress.
  ///
  /// In en, this message translates to:
  /// **'Searching...'**
  String get searchingInProgress;

  /// No description provided for @searchPrompt.
  ///
  /// In en, this message translates to:
  /// **'Enter query to search'**
  String get searchPrompt;

  /// No description provided for @apkSigner.
  ///
  /// In en, this message translates to:
  /// **'APK Signer'**
  String get apkSigner;

  /// No description provided for @createKeystore.
  ///
  /// In en, this message translates to:
  /// **'Create Keystore'**
  String get createKeystore;

  /// No description provided for @stepSelectApk.
  ///
  /// In en, this message translates to:
  /// **'Step 1: Select APK to sign'**
  String get stepSelectApk;

  /// No description provided for @selectApk.
  ///
  /// In en, this message translates to:
  /// **'Select APK'**
  String get selectApk;

  /// No description provided for @selectCustomPath.
  ///
  /// In en, this message translates to:
  /// **'Specify custom path...'**
  String get selectCustomPath;

  /// No description provided for @apkPathHint.
  ///
  /// In en, this message translates to:
  /// **'Full path to APK file on device'**
  String get apkPathHint;

  /// No description provided for @stepSelectKeystore.
  ///
  /// In en, this message translates to:
  /// **'Step 2: Select Keystore'**
  String get stepSelectKeystore;

  /// No description provided for @selectKeystore.
  ///
  /// In en, this message translates to:
  /// **'Select Keystore'**
  String get selectKeystore;

  /// No description provided for @keystorePathHint.
  ///
  /// In en, this message translates to:
  /// **'Full path to .jks/.keystore file'**
  String get keystorePathHint;

  /// No description provided for @stepSignSettings.
  ///
  /// In en, this message translates to:
  /// **'Step 3: Signing settings'**
  String get stepSignSettings;

  /// No description provided for @keystorePassword.
  ///
  /// In en, this message translates to:
  /// **'Keystore password'**
  String get keystorePassword;

  /// No description provided for @keyAlias.
  ///
  /// In en, this message translates to:
  /// **'Key Alias'**
  String get keyAlias;

  /// No description provided for @keyAliasPassword.
  ///
  /// In en, this message translates to:
  /// **'Key Alias password'**
  String get keyAliasPassword;

  /// No description provided for @outputApkName.
  ///
  /// In en, this message translates to:
  /// **'Output APK filename'**
  String get outputApkName;

  /// No description provided for @signApkButton.
  ///
  /// In en, this message translates to:
  /// **'Sign APK'**
  String get signApkButton;

  /// No description provided for @install.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get install;

  /// No description provided for @refreshProjectFiles.
  ///
  /// In en, this message translates to:
  /// **'Refresh project files list'**
  String get refreshProjectFiles;

  /// No description provided for @newKeystoreParams.
  ///
  /// In en, this message translates to:
  /// **'New Keystore parameters'**
  String get newKeystoreParams;

  /// No description provided for @keystoreFilenameHint.
  ///
  /// In en, this message translates to:
  /// **'Filename (e.g. release.jks)'**
  String get keystoreFilenameHint;

  /// No description provided for @storePasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Keystore password (min 6 chars)'**
  String get storePasswordHint;

  /// No description provided for @keyAliasHint.
  ///
  /// In en, this message translates to:
  /// **'Key alias (e.g. key)'**
  String get keyAliasHint;

  /// No description provided for @developerInfoDn.
  ///
  /// In en, this message translates to:
  /// **'Developer Info (DN)'**
  String get developerInfoDn;

  /// No description provided for @devNameCn.
  ///
  /// In en, this message translates to:
  /// **'First and last name (CN)'**
  String get devNameCn;

  /// No description provided for @devUnitOu.
  ///
  /// In en, this message translates to:
  /// **'Organizational Unit (OU)'**
  String get devUnitOu;

  /// No description provided for @devOrgO.
  ///
  /// In en, this message translates to:
  /// **'Organization (O)'**
  String get devOrgO;

  /// No description provided for @devCityL.
  ///
  /// In en, this message translates to:
  /// **'City or Locality (L)'**
  String get devCityL;

  /// No description provided for @devStateS.
  ///
  /// In en, this message translates to:
  /// **'State or Province (S)'**
  String get devStateS;

  /// No description provided for @devCountryC.
  ///
  /// In en, this message translates to:
  /// **'Country Code (C)'**
  String get devCountryC;

  /// No description provided for @genKeystoreButton.
  ///
  /// In en, this message translates to:
  /// **'Generate Keystore'**
  String get genKeystoreButton;

  /// No description provided for @logSignGen.
  ///
  /// In en, this message translates to:
  /// **'SIGNING & GENERATION LOG'**
  String get logSignGen;

  /// No description provided for @clearLog.
  ///
  /// In en, this message translates to:
  /// **'Clear Log'**
  String get clearLog;

  /// No description provided for @logPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Signing and generation log will be displayed here.'**
  String get logPlaceholder;

  /// No description provided for @signProjectScanError.
  ///
  /// In en, this message translates to:
  /// **'Project scan error: {error}'**
  String signProjectScanError(String error);

  /// No description provided for @signKeystoreSelected.
  ///
  /// In en, this message translates to:
  /// **'Keystore selected: {path}'**
  String signKeystoreSelected(String path);

  /// No description provided for @signFilePickError.
  ///
  /// In en, this message translates to:
  /// **'File pick error: {error}'**
  String signFilePickError(String error);

  /// No description provided for @signNoOpenProject.
  ///
  /// In en, this message translates to:
  /// **'No open project'**
  String get signNoOpenProject;

  /// No description provided for @signNoApkSelected.
  ///
  /// In en, this message translates to:
  /// **'No APK selected'**
  String get signNoApkSelected;

  /// No description provided for @signNoKeystoreSelected.
  ///
  /// In en, this message translates to:
  /// **'No Keystore selected'**
  String get signNoKeystoreSelected;

  /// No description provided for @signFillAllFields.
  ///
  /// In en, this message translates to:
  /// **'Fill all signing fields'**
  String get signFillAllFields;

  /// No description provided for @signApkProgress.
  ///
  /// In en, this message translates to:
  /// **'Signing APK: {apk}...'**
  String signApkProgress(String apk);

  /// No description provided for @signKeyFile.
  ///
  /// In en, this message translates to:
  /// **'Key file: {key} (alias: {alias})'**
  String signKeyFile(String key, String alias);

  /// No description provided for @signRunningApksigner.
  ///
  /// In en, this message translates to:
  /// **'Running apksigner...'**
  String get signRunningApksigner;

  /// No description provided for @signVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying signature...'**
  String get signVerifying;

  /// No description provided for @signSuccess.
  ///
  /// In en, this message translates to:
  /// **'APK signed and verified successfully!'**
  String get signSuccess;

  /// No description provided for @signVerifyFailed.
  ///
  /// In en, this message translates to:
  /// **'Signature verification failed or error occurred.'**
  String get signVerifyFailed;

  /// No description provided for @signError.
  ///
  /// In en, this message translates to:
  /// **'Error signing APK: {error}'**
  String signError(String error);

  /// No description provided for @genKeystoreFillFields.
  ///
  /// In en, this message translates to:
  /// **'Fill key generation fields'**
  String get genKeystoreFillFields;

  /// No description provided for @genKeystoreProgress.
  ///
  /// In en, this message translates to:
  /// **'Generating Keystore: {name}...'**
  String genKeystoreProgress(String name);

  /// No description provided for @genKeystoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Keystore created successfully at: {name}'**
  String genKeystoreSuccess(String name);

  /// No description provided for @genKeystoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to create Keystore.'**
  String get genKeystoreFailed;

  /// No description provided for @genKeystoreError.
  ///
  /// In en, this message translates to:
  /// **'Error generating Keystore: {error}'**
  String genKeystoreError(String error);

  /// No description provided for @installApkProgress.
  ///
  /// In en, this message translates to:
  /// **'Starting APK installation: {apk}'**
  String installApkProgress(String apk);

  /// No description provided for @installApkResult.
  ///
  /// In en, this message translates to:
  /// **'Installation result: {msg}'**
  String installApkResult(String msg);

  /// No description provided for @installApkNotFound.
  ///
  /// In en, this message translates to:
  /// **'APK file not found: {path}'**
  String installApkNotFound(String path);

  /// No description provided for @installApkError.
  ///
  /// In en, this message translates to:
  /// **'Installation error: {error}'**
  String installApkError(String error);

  /// No description provided for @glassmorphismEffects.
  ///
  /// In en, this message translates to:
  /// **'Glassmorphism Effects'**
  String get glassmorphismEffects;

  /// No description provided for @glassOpacity.
  ///
  /// In en, this message translates to:
  /// **'Glass Opacity'**
  String get glassOpacity;

  /// No description provided for @backdropBlur.
  ///
  /// In en, this message translates to:
  /// **'Backdrop Blur'**
  String get backdropBlur;

  /// No description provided for @editorFontFamily.
  ///
  /// In en, this message translates to:
  /// **'Editor Font Family'**
  String get editorFontFamily;

  /// No description provided for @fontLigatures.
  ///
  /// In en, this message translates to:
  /// **'Font Ligatures'**
  String get fontLigatures;

  /// No description provided for @fontLigaturesDescription.
  ///
  /// In en, this message translates to:
  /// **'Enable font ligatures in code (e.g., -> or !=)'**
  String get fontLigaturesDescription;

  /// No description provided for @selectFontFamily.
  ///
  /// In en, this message translates to:
  /// **'Select Font Family'**
  String get selectFontFamily;

  /// No description provided for @selectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get selectLanguage;

  /// No description provided for @format.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get format;

  /// No description provided for @liveShare.
  ///
  /// In en, this message translates to:
  /// **'Live Share'**
  String get liveShare;

  /// No description provided for @hostSession.
  ///
  /// In en, this message translates to:
  /// **'Host Session'**
  String get hostSession;

  /// No description provided for @joinSession.
  ///
  /// In en, this message translates to:
  /// **'Join Session'**
  String get joinSession;

  /// No description provided for @stopSession.
  ///
  /// In en, this message translates to:
  /// **'Stop Session'**
  String get stopSession;

  /// No description provided for @disconnectSession.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get disconnectSession;

  /// No description provided for @sessionActive.
  ///
  /// In en, this message translates to:
  /// **'Session Active'**
  String get sessionActive;

  /// No description provided for @hostingAt.
  ///
  /// In en, this message translates to:
  /// **'Hosting at:'**
  String get hostingAt;

  /// No description provided for @connectedTo.
  ///
  /// In en, this message translates to:
  /// **'Connected to:'**
  String get connectedTo;

  /// No description provided for @userName.
  ///
  /// In en, this message translates to:
  /// **'Your Name'**
  String get userName;

  /// No description provided for @usersList.
  ///
  /// In en, this message translates to:
  /// **'Participants'**
  String get usersList;

  /// No description provided for @messagePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Type a message...'**
  String get messagePlaceholder;

  /// No description provided for @connectError.
  ///
  /// In en, this message translates to:
  /// **'Connection error'**
  String get connectError;

  /// No description provided for @invalidAddress.
  ///
  /// In en, this message translates to:
  /// **'Invalid address'**
  String get invalidAddress;

  /// No description provided for @joinLink.
  ///
  /// In en, this message translates to:
  /// **'Session IP address'**
  String get joinLink;

  /// No description provided for @localIps.
  ///
  /// In en, this message translates to:
  /// **'Local IPs:'**
  String get localIps;

  /// No description provided for @wasmPlugins.
  ///
  /// In en, this message translates to:
  /// **'WASM Plugins'**
  String get wasmPlugins;

  /// No description provided for @installPlugin.
  ///
  /// In en, this message translates to:
  /// **'Install Plugin (.wasm)'**
  String get installPlugin;

  /// No description provided for @noPluginsInstalled.
  ///
  /// In en, this message translates to:
  /// **'No WASM plugins installed'**
  String get noPluginsInstalled;

  /// No description provided for @pluginEnabled.
  ///
  /// In en, this message translates to:
  /// **'Plugin enabled'**
  String get pluginEnabled;

  /// No description provided for @pluginDisabled.
  ///
  /// In en, this message translates to:
  /// **'Plugin disabled'**
  String get pluginDisabled;

  /// No description provided for @runWasmAction.
  ///
  /// In en, this message translates to:
  /// **'Run WASM Action'**
  String get runWasmAction;

  /// No description provided for @noActiveSelection.
  ///
  /// In en, this message translates to:
  /// **'No text selected. Apply to the entire file?'**
  String get noActiveSelection;

  /// No description provided for @applyToSelection.
  ///
  /// In en, this message translates to:
  /// **'Apply to Selection'**
  String get applyToSelection;

  /// No description provided for @applyToDocument.
  ///
  /// In en, this message translates to:
  /// **'Apply to Document'**
  String get applyToDocument;

  /// No description provided for @logs.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get logs;

  /// No description provided for @clearLogs.
  ///
  /// In en, this message translates to:
  /// **'Clear Logs'**
  String get clearLogs;

  /// No description provided for @deletePlugin.
  ///
  /// In en, this message translates to:
  /// **'Delete Plugin'**
  String get deletePlugin;

  /// No description provided for @resetToDefaults.
  ///
  /// In en, this message translates to:
  /// **'Reset to Defaults'**
  String get resetToDefaults;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome!'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a project to work on or create a new one'**
  String get welcomeSubtitle;

  /// No description provided for @lastActiveProject.
  ///
  /// In en, this message translates to:
  /// **'Last Active Project'**
  String get lastActiveProject;

  /// No description provided for @runTooltip.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get runTooltip;

  /// No description provided for @actionsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get actionsTooltip;

  /// No description provided for @packagesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Packages'**
  String get packagesTooltip;

  /// No description provided for @extensionsAndTools.
  ///
  /// In en, this message translates to:
  /// **'Extensions & Tools'**
  String get extensionsAndTools;

  /// No description provided for @searchExtensionsHint.
  ///
  /// In en, this message translates to:
  /// **'Search extensions...'**
  String get searchExtensionsHint;

  /// No description provided for @searchPubdevHint.
  ///
  /// In en, this message translates to:
  /// **'Search libraries on pub.dev (e.g., dio)...'**
  String get searchPubdevHint;

  /// No description provided for @tabAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tabAll;

  /// No description provided for @tabInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get tabInstalled;

  /// No description provided for @tabLanguagesAndAi.
  ///
  /// In en, this message translates to:
  /// **'Languages & AI'**
  String get tabLanguagesAndAi;

  /// No description provided for @tabTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get tabTools;

  /// No description provided for @tabBuild.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get tabBuild;

  /// No description provided for @tabSdkPlatforms.
  ///
  /// In en, this message translates to:
  /// **'SDK Platforms'**
  String get tabSdkPlatforms;

  /// No description provided for @tabPubLibraries.
  ///
  /// In en, this message translates to:
  /// **'Pub Libraries'**
  String get tabPubLibraries;

  /// No description provided for @readyToBuildApk.
  ///
  /// In en, this message translates to:
  /// **'Ready to build APK?'**
  String get readyToBuildApk;

  /// No description provided for @installAndroidSdkJava.
  ///
  /// In en, this message translates to:
  /// **'Install Android SDK & Java 17'**
  String get installAndroidSdkJava;

  /// No description provided for @sdkSetupDescription.
  ///
  /// In en, this message translates to:
  /// **'This will setup SDK, compilers, zipalign, apksigner, optimize Gradle network settings and prepare your environment for compiling projects.'**
  String get sdkSetupDescription;

  /// No description provided for @initializingDevEnvironment.
  ///
  /// In en, this message translates to:
  /// **'Initializing development environment...'**
  String get initializingDevEnvironment;

  /// No description provided for @viewAction.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get viewAction;

  /// No description provided for @startSdkSetup.
  ///
  /// In en, this message translates to:
  /// **'Start environment setup'**
  String get startSdkSetup;

  /// No description provided for @buildIssues.
  ///
  /// In en, this message translates to:
  /// **'Build issues?'**
  String get buildIssues;

  /// No description provided for @restoreAndroidGradleEnv.
  ///
  /// In en, this message translates to:
  /// **'Restore Android & Gradle environment'**
  String get restoreAndroidGradleEnv;

  /// No description provided for @wrenchFixDescription.
  ///
  /// In en, this message translates to:
  /// **'Automatically fixes AAPT2 daemon errors, sets correct project permissions, restores the resource compiler binary, and configures Gradle threads.'**
  String get wrenchFixDescription;

  /// No description provided for @runningWrenchFix.
  ///
  /// In en, this message translates to:
  /// **'Running build environment fix...'**
  String get runningWrenchFix;

  /// No description provided for @startWrenchFix.
  ///
  /// In en, this message translates to:
  /// **'Run fix (Wrench Fix)'**
  String get startWrenchFix;

  /// No description provided for @statusInstalledCaps.
  ///
  /// In en, this message translates to:
  /// **'INSTALLED'**
  String get statusInstalledCaps;

  /// No description provided for @reinstallOrUpdateTooltip.
  ///
  /// In en, this message translates to:
  /// **'Reinstall / Update'**
  String get reinstallOrUpdateTooltip;

  /// No description provided for @updatingPackage.
  ///
  /// In en, this message translates to:
  /// **'Updating {name}...'**
  String updatingPackage(String name);

  /// No description provided for @installingPackage.
  ///
  /// In en, this message translates to:
  /// **'Installing {name}...'**
  String installingPackage(String name);

  /// No description provided for @installAction.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get installAction;

  /// No description provided for @searchPubdevTitle.
  ///
  /// In en, this message translates to:
  /// **'Search Flutter libraries'**
  String get searchPubdevTitle;

  /// No description provided for @searchPubdevDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter a library name (e.g. dio, bloc, riverpod) in the search field above and press Enter'**
  String get searchPubdevDescription;

  /// No description provided for @loadError.
  ///
  /// In en, this message translates to:
  /// **'Load error: {error}'**
  String loadError(String error);

  /// No description provided for @addAction.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get addAction;

  /// No description provided for @openProjectToInstallLibraries.
  ///
  /// In en, this message translates to:
  /// **'Please open a project first to add libraries.'**
  String get openProjectToInstallLibraries;

  /// No description provided for @installingLibrary.
  ///
  /// In en, this message translates to:
  /// **'Installing library {name}...'**
  String installingLibrary(String name);

  /// No description provided for @importError.
  ///
  /// In en, this message translates to:
  /// **'Import error: {error}'**
  String importError(String error);

  /// No description provided for @filesImportedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Files successfully imported'**
  String get filesImportedSuccessfully;

  /// No description provided for @dragFilesHereToImport.
  ///
  /// In en, this message translates to:
  /// **'Drag files here to import'**
  String get dragFilesHereToImport;

  /// No description provided for @selectedCount.
  ///
  /// In en, this message translates to:
  /// **'Selected: {count}'**
  String selectedCount(int count);

  /// No description provided for @selectAllTooltip.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get selectAllTooltip;

  /// No description provided for @copyTooltip.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyTooltip;

  /// No description provided for @copiedCount.
  ///
  /// In en, this message translates to:
  /// **'Copied objects: {count}'**
  String copiedCount(int count);

  /// No description provided for @cutTooltip.
  ///
  /// In en, this message translates to:
  /// **'Cut'**
  String get cutTooltip;

  /// No description provided for @cutCount.
  ///
  /// In en, this message translates to:
  /// **'Cut objects: {count}'**
  String cutCount(int count);

  /// No description provided for @zipTooltip.
  ///
  /// In en, this message translates to:
  /// **'Compress to ZIP'**
  String get zipTooltip;

  /// No description provided for @deleteTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteTooltip;

  /// No description provided for @foldersCount.
  ///
  /// In en, this message translates to:
  /// **'Folders: {count}'**
  String foldersCount(int count);

  /// No description provided for @askAiAction.
  ///
  /// In en, this message translates to:
  /// **'Ask AI'**
  String get askAiAction;

  /// No description provided for @explainAiAction.
  ///
  /// In en, this message translates to:
  /// **'AI: Explain'**
  String get explainAiAction;

  /// No description provided for @documentAiAction.
  ///
  /// In en, this message translates to:
  /// **'AI: Document'**
  String get documentAiAction;

  /// No description provided for @testAiAction.
  ///
  /// In en, this message translates to:
  /// **'AI: Generate Tests'**
  String get testAiAction;

  /// No description provided for @optimizeAiAction.
  ///
  /// In en, this message translates to:
  /// **'AI: Optimize'**
  String get optimizeAiAction;

  /// No description provided for @pasteCount.
  ///
  /// In en, this message translates to:
  /// **'Paste ({count})'**
  String pasteCount(int count);

  /// No description provided for @archiveNameHint.
  ///
  /// In en, this message translates to:
  /// **'Archive name'**
  String get archiveNameHint;

  /// No description provided for @compressAction.
  ///
  /// In en, this message translates to:
  /// **'Compress'**
  String get compressAction;

  /// No description provided for @archiveCreatedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Archive successfully created!'**
  String get archiveCreatedSuccessfully;

  /// No description provided for @compressionError.
  ///
  /// In en, this message translates to:
  /// **'Compression error: {error}'**
  String compressionError(String error);

  /// No description provided for @archiveExtractedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Archive successfully extracted!'**
  String get archiveExtractedSuccessfully;

  /// No description provided for @extractionError.
  ///
  /// In en, this message translates to:
  /// **'Extraction error: {error}'**
  String extractionError(String error);

  /// No description provided for @deleteSelectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete selected?'**
  String get deleteSelectedTitle;

  /// No description provided for @deleteSelectedConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete {count} items?'**
  String deleteSelectedConfirmation(int count);

  /// No description provided for @selectedElementsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Selected items deleted!'**
  String get selectedElementsDeleted;

  /// No description provided for @deleteError.
  ///
  /// In en, this message translates to:
  /// **'Delete error: {error}'**
  String deleteError(String error);

  /// No description provided for @filesPastedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Files successfully pasted!'**
  String get filesPastedSuccessfully;

  /// No description provided for @pasteError.
  ///
  /// In en, this message translates to:
  /// **'Paste error: {error}'**
  String pasteError(String error);

  /// No description provided for @repositoryNotFound.
  ///
  /// In en, this message translates to:
  /// **'Repository not found'**
  String get repositoryNotFound;

  /// No description provided for @initGitRepoDescription.
  ///
  /// In en, this message translates to:
  /// **'Initialize a local Git repository to track changes.'**
  String get initGitRepoDescription;

  /// No description provided for @initGitAction.
  ///
  /// In en, this message translates to:
  /// **'Initialize Git'**
  String get initGitAction;

  /// No description provided for @gitConflicted.
  ///
  /// In en, this message translates to:
  /// **'CONFLICTS'**
  String get gitConflicted;

  /// No description provided for @gitStaged.
  ///
  /// In en, this message translates to:
  /// **'STAGED'**
  String get gitStaged;

  /// No description provided for @gitModified.
  ///
  /// In en, this message translates to:
  /// **'MODIFIED'**
  String get gitModified;

  /// No description provided for @gitUntracked.
  ///
  /// In en, this message translates to:
  /// **'UNTRACKED'**
  String get gitUntracked;

  /// No description provided for @commitMessageHint.
  ///
  /// In en, this message translates to:
  /// **'Commit message...'**
  String get commitMessageHint;

  /// No description provided for @resetChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset changes?'**
  String get resetChangesTitle;

  /// No description provided for @resetChangesConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to permanently reset all uncommitted changes in this file?'**
  String get resetChangesConfirmation;

  /// No description provided for @resetAction.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get resetAction;

  /// No description provided for @changesReset.
  ///
  /// In en, this message translates to:
  /// **'Changes reset'**
  String get changesReset;

  /// No description provided for @resetError.
  ///
  /// In en, this message translates to:
  /// **'Reset error: {error}'**
  String resetError(String error);

  /// No description provided for @normalView.
  ///
  /// In en, this message translates to:
  /// **'Normal view'**
  String get normalView;

  /// No description provided for @splitView.
  ///
  /// In en, this message translates to:
  /// **'Split view (Side-by-Side)'**
  String get splitView;

  /// No description provided for @stagedMessage.
  ///
  /// In en, this message translates to:
  /// **'File staged'**
  String get stagedMessage;

  /// No description provided for @unstagedMessage.
  ///
  /// In en, this message translates to:
  /// **'File unstaged'**
  String get unstagedMessage;

  /// No description provided for @stageError.
  ///
  /// In en, this message translates to:
  /// **'Staging error: {error}'**
  String stageError(String error);

  /// No description provided for @failedToLoadChanges.
  ///
  /// In en, this message translates to:
  /// **'Failed to load changes'**
  String get failedToLoadChanges;

  /// No description provided for @noChanges.
  ///
  /// In en, this message translates to:
  /// **'No changes'**
  String get noChanges;

  /// No description provided for @fileIdenticalToHead.
  ///
  /// In en, this message translates to:
  /// **'This file is identical to HEAD'**
  String get fileIdenticalToHead;

  /// No description provided for @runTerminalTooltip.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get runTerminalTooltip;

  /// No description provided for @restartTerminalTooltip.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get restartTerminalTooltip;

  /// No description provided for @consoleSubTab.
  ///
  /// In en, this message translates to:
  /// **'Console'**
  String get consoleSubTab;

  /// No description provided for @signApkSubTab.
  ///
  /// In en, this message translates to:
  /// **'Sign APK'**
  String get signApkSubTab;

  /// No description provided for @copiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copiedToClipboard;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @tryChangingSearchQuery.
  ///
  /// In en, this message translates to:
  /// **'Try changing search query'**
  String get tryChangingSearchQuery;

  /// No description provided for @incomingBranch.
  ///
  /// In en, this message translates to:
  /// **'Incoming branch'**
  String get incomingBranch;

  /// No description provided for @resolveConflictsBeforeSaving.
  ///
  /// In en, this message translates to:
  /// **'Please resolve all conflicts before saving!'**
  String get resolveConflictsBeforeSaving;

  /// No description provided for @fileSavedAndStaged.
  ///
  /// In en, this message translates to:
  /// **'File successfully saved and staged to Git index'**
  String get fileSavedAndStaged;

  /// No description provided for @saveError.
  ///
  /// In en, this message translates to:
  /// **'Error saving: {error}'**
  String saveError(String error);

  /// No description provided for @acceptMerge.
  ///
  /// In en, this message translates to:
  /// **'Accept Merge'**
  String get acceptMerge;

  /// No description provided for @errorLoadingConflictFile.
  ///
  /// In en, this message translates to:
  /// **'Error loading conflict file'**
  String get errorLoadingConflictFile;

  /// No description provided for @conflictsNotFound.
  ///
  /// In en, this message translates to:
  /// **'Conflicts not found'**
  String get conflictsNotFound;

  /// No description provided for @noConflictMarkersFound.
  ///
  /// In en, this message translates to:
  /// **'No standard Git merge markers found in this file.'**
  String get noConflictMarkersFound;

  /// No description provided for @backToGit.
  ///
  /// In en, this message translates to:
  /// **'Back to Git'**
  String get backToGit;

  /// No description provided for @conflictBlock.
  ///
  /// In en, this message translates to:
  /// **'Conflict block'**
  String get conflictBlock;

  /// No description provided for @currentChangesOurs.
  ///
  /// In en, this message translates to:
  /// **'Current changes (Ours / HEAD)'**
  String get currentChangesOurs;

  /// No description provided for @incomingChanges.
  ///
  /// In en, this message translates to:
  /// **'Incoming changes ({branch})'**
  String incomingChanges(String branch);

  /// No description provided for @useThisVersion.
  ///
  /// In en, this message translates to:
  /// **'Use this version'**
  String get useThisVersion;

  /// No description provided for @mergeResultEditable.
  ///
  /// In en, this message translates to:
  /// **'Merge result (Editable)'**
  String get mergeResultEditable;

  /// No description provided for @chooseVersionOrWriteHint.
  ///
  /// In en, this message translates to:
  /// **'Choose one of the versions above or write your own merge resolution...'**
  String get chooseVersionOrWriteHint;

  /// No description provided for @markAsResolvedHint.
  ///
  /// In en, this message translates to:
  /// **'* To mark this block as resolved, enter or choose text.'**
  String get markAsResolvedHint;

  /// No description provided for @emptyLabel.
  ///
  /// In en, this message translates to:
  /// **'(Empty)'**
  String get emptyLabel;

  /// No description provided for @stageAction.
  ///
  /// In en, this message translates to:
  /// **'Stage'**
  String get stageAction;

  /// No description provided for @unstageAction.
  ///
  /// In en, this message translates to:
  /// **'Unstage'**
  String get unstageAction;

  /// No description provided for @cursorColor.
  ///
  /// In en, this message translates to:
  /// **'CURSOR COLOR'**
  String get cursorColor;

  /// No description provided for @or.
  ///
  /// In en, this message translates to:
  /// **'OR'**
  String get or;

  /// No description provided for @ipCopiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'IP copied to clipboard'**
  String get ipCopiedToClipboard;

  /// No description provided for @editingFile.
  ///
  /// In en, this message translates to:
  /// **'Editing: {file}'**
  String editingFile(String file);

  /// No description provided for @viewingProject.
  ///
  /// In en, this message translates to:
  /// **'Viewing project'**
  String get viewingProject;

  /// No description provided for @noProblemsFound.
  ///
  /// In en, this message translates to:
  /// **'No problems found in workspace'**
  String get noProblemsFound;

  /// No description provided for @problemsList.
  ///
  /// In en, this message translates to:
  /// **'Problems List'**
  String get problemsList;

  /// No description provided for @sendToAi.
  ///
  /// In en, this message translates to:
  /// **'Send to AI'**
  String get sendToAi;

  /// No description provided for @helpMeFixErrors.
  ///
  /// In en, this message translates to:
  /// **'Please help me fix the following compilation errors in my project:'**
  String get helpMeFixErrors;

  /// No description provided for @lineColumn.
  ///
  /// In en, this message translates to:
  /// **'Line {line}, Column {col}'**
  String lineColumn(int line, int col);

  /// No description provided for @decreaseFontSize.
  ///
  /// In en, this message translates to:
  /// **'Decrease Font Size'**
  String get decreaseFontSize;

  /// No description provided for @increaseFontSize.
  ///
  /// In en, this message translates to:
  /// **'Increase Font Size'**
  String get increaseFontSize;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @redo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get redo;

  /// No description provided for @moveLeft.
  ///
  /// In en, this message translates to:
  /// **'Move Left'**
  String get moveLeft;

  /// No description provided for @moveUp.
  ///
  /// In en, this message translates to:
  /// **'Move Up'**
  String get moveUp;

  /// No description provided for @moveDown.
  ///
  /// In en, this message translates to:
  /// **'Move Down'**
  String get moveDown;

  /// No description provided for @moveRight.
  ///
  /// In en, this message translates to:
  /// **'Move Right'**
  String get moveRight;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @packagesAndEnv.
  ///
  /// In en, this message translates to:
  /// **'Packages & Env'**
  String get packagesAndEnv;

  /// No description provided for @packagesInstalledCount.
  ///
  /// In en, this message translates to:
  /// **'Installed: {count}/{total}'**
  String packagesInstalledCount(int count, int total);

  /// No description provided for @flutterProject.
  ///
  /// In en, this message translates to:
  /// **'Flutter Project'**
  String get flutterProject;

  /// No description provided for @pythonProject.
  ///
  /// In en, this message translates to:
  /// **'Python Project'**
  String get pythonProject;

  /// No description provided for @nodejsProject.
  ///
  /// In en, this message translates to:
  /// **'Node.js Project'**
  String get nodejsProject;

  /// No description provided for @dartProject.
  ///
  /// In en, this message translates to:
  /// **'Dart Project'**
  String get dartProject;

  /// No description provided for @webProject.
  ///
  /// In en, this message translates to:
  /// **'Web Project'**
  String get webProject;

  /// No description provided for @androidProject.
  ///
  /// In en, this message translates to:
  /// **'Android Project'**
  String get androidProject;

  /// No description provided for @rustProject.
  ///
  /// In en, this message translates to:
  /// **'Rust Project'**
  String get rustProject;

  /// No description provided for @genericProject.
  ///
  /// In en, this message translates to:
  /// **'Project'**
  String get genericProject;

  /// No description provided for @runPC.
  ///
  /// In en, this message translates to:
  /// **'Run (PC)'**
  String get runPC;

  /// No description provided for @runMob.
  ///
  /// In en, this message translates to:
  /// **'Run (Mob)'**
  String get runMob;

  /// No description provided for @startServer.
  ///
  /// In en, this message translates to:
  /// **'Start Server'**
  String get startServer;

  /// No description provided for @buildAPK.
  ///
  /// In en, this message translates to:
  /// **'Build APK'**
  String get buildAPK;

  /// No description provided for @startTheProject.
  ///
  /// In en, this message translates to:
  /// **'Start the project'**
  String get startTheProject;

  /// No description provided for @outputCopied.
  ///
  /// In en, this message translates to:
  /// **'Output copied'**
  String get outputCopied;

  /// No description provided for @console.
  ///
  /// In en, this message translates to:
  /// **'Console'**
  String get console;

  /// No description provided for @signApk.
  ///
  /// In en, this message translates to:
  /// **'Sign APK'**
  String get signApk;

  /// No description provided for @buildPC.
  ///
  /// In en, this message translates to:
  /// **'Build (PC)'**
  String get buildPC;

  /// No description provided for @resetPlugins.
  ///
  /// In en, this message translates to:
  /// **'Reset Plugins'**
  String get resetPlugins;

  /// No description provided for @resetPluginsConfirmation.
  ///
  /// In en, this message translates to:
  /// **'This will remove all installed custom plugins and restore default plugins. Continue?'**
  String get resetPluginsConfirmation;

  /// No description provided for @resetPluginsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Plugins?'**
  String get resetPluginsTitle;

  /// No description provided for @installWasm.
  ///
  /// In en, this message translates to:
  /// **'Install .wasm'**
  String get installWasm;

  /// No description provided for @availableActions.
  ///
  /// In en, this message translates to:
  /// **'Available Actions:'**
  String get availableActions;

  /// No description provided for @logsTerminal.
  ///
  /// In en, this message translates to:
  /// **'Logs Terminal'**
  String get logsTerminal;

  /// No description provided for @noLogsCaptured.
  ///
  /// In en, this message translates to:
  /// **'No logs captured yet'**
  String get noLogsCaptured;

  /// No description provided for @installWasmPluginTitle.
  ///
  /// In en, this message translates to:
  /// **'Install WASM Plugin'**
  String get installWasmPluginTitle;

  /// No description provided for @selectWasmFile.
  ///
  /// In en, this message translates to:
  /// **'Select .wasm file'**
  String get selectWasmFile;

  /// No description provided for @pluginName.
  ///
  /// In en, this message translates to:
  /// **'Plugin Name'**
  String get pluginName;

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name is required'**
  String get nameRequired;

  /// No description provided for @pluginDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get pluginDescription;

  /// No description provided for @descriptionRequired.
  ///
  /// In en, this message translates to:
  /// **'Description is required'**
  String get descriptionRequired;

  /// No description provided for @exposedActions.
  ///
  /// In en, this message translates to:
  /// **'Exposed Actions'**
  String get exposedActions;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @pickWasmFileFirst.
  ///
  /// In en, this message translates to:
  /// **'Please pick a .wasm file first'**
  String get pickWasmFileFirst;

  /// No description provided for @pluginInstalledSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Plugin installed successfully'**
  String get pluginInstalledSuccessfully;

  /// No description provided for @failedToInstall.
  ///
  /// In en, this message translates to:
  /// **'Failed to install: {error}'**
  String failedToInstall(String error);

  /// No description provided for @mcpServersTitle.
  ///
  /// In en, this message translates to:
  /// **'AI Modules: MCP Servers'**
  String get mcpServersTitle;

  /// No description provided for @activeServers.
  ///
  /// In en, this message translates to:
  /// **'Active Servers ({count})'**
  String activeServers(int count);

  /// No description provided for @repository.
  ///
  /// In en, this message translates to:
  /// **'Repository'**
  String get repository;

  /// No description provided for @noMcpServers.
  ///
  /// In en, this message translates to:
  /// **'No MCP servers added'**
  String get noMcpServers;

  /// No description provided for @goToRepository.
  ///
  /// In en, this message translates to:
  /// **'Go to Repository'**
  String get goToRepository;

  /// No description provided for @addManually.
  ///
  /// In en, this message translates to:
  /// **'Add Manually'**
  String get addManually;

  /// No description provided for @addServerManually.
  ///
  /// In en, this message translates to:
  /// **'Add Server Manually'**
  String get addServerManually;

  /// No description provided for @installed.
  ///
  /// In en, this message translates to:
  /// **'INSTALLED'**
  String get installed;

  /// No description provided for @packageDetail.
  ///
  /// In en, this message translates to:
  /// **'Package: {detail}'**
  String packageDetail(String detail);

  /// No description provided for @authParam.
  ///
  /// In en, this message translates to:
  /// **'Auth parameter: {key}'**
  String authParam(String key);

  /// No description provided for @enterValueFor.
  ///
  /// In en, this message translates to:
  /// **'Enter value for {key}'**
  String enterValueFor(String key);

  /// No description provided for @enterLabel.
  ///
  /// In en, this message translates to:
  /// **'Enter {label}'**
  String enterLabel(String label);

  /// No description provided for @installPreset.
  ///
  /// In en, this message translates to:
  /// **'Install: {name}'**
  String installPreset(String name);

  /// No description provided for @serverName.
  ///
  /// In en, this message translates to:
  /// **'Server Name'**
  String get serverName;

  /// No description provided for @exampleLocalSearch.
  ///
  /// In en, this message translates to:
  /// **'For example: local-search'**
  String get exampleLocalSearch;

  /// No description provided for @connectionType.
  ///
  /// In en, this message translates to:
  /// **'Connection Type'**
  String get connectionType;

  /// No description provided for @stdioLocal.
  ///
  /// In en, this message translates to:
  /// **'Stdio (Local process)'**
  String get stdioLocal;

  /// No description provided for @sseHttp.
  ///
  /// In en, this message translates to:
  /// **'SSE (HTTP stream)'**
  String get sseHttp;

  /// No description provided for @startCommand.
  ///
  /// In en, this message translates to:
  /// **'Start Command'**
  String get startCommand;

  /// No description provided for @exampleStartCommand.
  ///
  /// In en, this message translates to:
  /// **'For example: node or npx or python3'**
  String get exampleStartCommand;

  /// No description provided for @argsSpace.
  ///
  /// In en, this message translates to:
  /// **'Arguments (separated by space)'**
  String get argsSpace;

  /// No description provided for @searchFilesHint.
  ///
  /// In en, this message translates to:
  /// **'Search files... (type \"#\" for symbols)'**
  String get searchFilesHint;

  /// No description provided for @searchSymbolsHint.
  ///
  /// In en, this message translates to:
  /// **'Search symbols in code...'**
  String get searchSymbolsHint;

  /// No description provided for @modeFiles.
  ///
  /// In en, this message translates to:
  /// **'MODE: FILES'**
  String get modeFiles;

  /// No description provided for @modeSymbols.
  ///
  /// In en, this message translates to:
  /// **'MODE: SYMBOLS'**
  String get modeSymbols;

  /// No description provided for @resultsCount.
  ///
  /// In en, this message translates to:
  /// **'Results: {count}'**
  String resultsCount(int count);

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results found'**
  String get noResults;

  /// No description provided for @confirmDeleteMultiple.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete {count} items?'**
  String confirmDeleteMultiple(int count);

  /// No description provided for @archiveExtracted.
  ///
  /// In en, this message translates to:
  /// **'Archive successfully extracted!'**
  String get archiveExtracted;

  /// No description provided for @archiveCreated.
  ///
  /// In en, this message translates to:
  /// **'Archive successfully created!'**
  String get archiveCreated;

  /// No description provided for @compressToZip.
  ///
  /// In en, this message translates to:
  /// **'Compress to ZIP'**
  String get compressToZip;

  /// No description provided for @folderLabel.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String folderLabel(String name);

  /// No description provided for @fileLabel.
  ///
  /// In en, this message translates to:
  /// **'File: {name}'**
  String fileLabel(String name);

  /// No description provided for @whatShouldAiDoFolder.
  ///
  /// In en, this message translates to:
  /// **'What should AI do with this folder?'**
  String get whatShouldAiDoFolder;

  /// No description provided for @whatShouldAiDoFile.
  ///
  /// In en, this message translates to:
  /// **'What should AI do with this file?'**
  String get whatShouldAiDoFile;

  /// No description provided for @askAi.
  ///
  /// In en, this message translates to:
  /// **'Ask AI'**
  String get askAi;

  /// No description provided for @askAiDesc.
  ///
  /// In en, this message translates to:
  /// **'Interactive chat with AI assistant'**
  String get askAiDesc;

  /// No description provided for @explainStructure.
  ///
  /// In en, this message translates to:
  /// **'AI: Explain Structure'**
  String get explainStructure;

  /// No description provided for @explainStructureDesc.
  ///
  /// In en, this message translates to:
  /// **'Detailed summary of code or folders'**
  String get explainStructureDesc;

  /// No description provided for @addDoc.
  ///
  /// In en, this message translates to:
  /// **'AI: Add Documentation'**
  String get addDoc;

  /// No description provided for @addDocDesc.
  ///
  /// In en, this message translates to:
  /// **'Generate docstrings and comments'**
  String get addDocDesc;

  /// No description provided for @generateTests.
  ///
  /// In en, this message translates to:
  /// **'AI: Generate Tests'**
  String get generateTests;

  /// No description provided for @generateTestsDesc.
  ///
  /// In en, this message translates to:
  /// **'Write unit tests for the code'**
  String get generateTestsDesc;

  /// No description provided for @optimizeCode.
  ///
  /// In en, this message translates to:
  /// **'AI: Optimize'**
  String get optimizeCode;

  /// No description provided for @optimizeCodeDesc.
  ///
  /// In en, this message translates to:
  /// **'Suggest performance improvements'**
  String get optimizeCodeDesc;

  /// No description provided for @newFileDesc.
  ///
  /// In en, this message translates to:
  /// **'Create a file in this folder'**
  String get newFileDesc;

  /// No description provided for @newFolderDesc.
  ///
  /// In en, this message translates to:
  /// **'Create a subfolder'**
  String get newFolderDesc;

  /// No description provided for @removeFromBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Remove from Bookmarks'**
  String get removeFromBookmarks;

  /// No description provided for @removeFromBookmarksDesc.
  ///
  /// In en, this message translates to:
  /// **'Remove file from quick access'**
  String get removeFromBookmarksDesc;

  /// No description provided for @addToBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Add to Bookmarks'**
  String get addToBookmarks;

  /// No description provided for @addToBookmarksDesc.
  ///
  /// In en, this message translates to:
  /// **'Pin file for quick access'**
  String get addToBookmarksDesc;

  /// No description provided for @copyDesc.
  ///
  /// In en, this message translates to:
  /// **'Add to clipboard'**
  String get copyDesc;

  /// No description provided for @cutDesc.
  ///
  /// In en, this message translates to:
  /// **'Move files'**
  String get cutDesc;

  /// No description provided for @pasteDesc.
  ///
  /// In en, this message translates to:
  /// **'Paste copied items'**
  String get pasteDesc;

  /// No description provided for @renameDesc.
  ///
  /// In en, this message translates to:
  /// **'Change item name'**
  String get renameDesc;

  /// No description provided for @extractZip.
  ///
  /// In en, this message translates to:
  /// **'Extract ZIP'**
  String get extractZip;

  /// No description provided for @extractZipDesc.
  ///
  /// In en, this message translates to:
  /// **'Extract files from archive'**
  String get extractZipDesc;

  /// No description provided for @compressZip.
  ///
  /// In en, this message translates to:
  /// **'Compress to ZIP'**
  String get compressZip;

  /// No description provided for @compressZipDesc.
  ///
  /// In en, this message translates to:
  /// **'Create ZIP archive'**
  String get compressZipDesc;

  /// No description provided for @compressSelectedZip.
  ///
  /// In en, this message translates to:
  /// **'Compress selected to ZIP'**
  String get compressSelectedZip;

  /// No description provided for @compressSelectedZipDesc.
  ///
  /// In en, this message translates to:
  /// **'Create archive from selected items'**
  String get compressSelectedZipDesc;

  /// No description provided for @deleteDesc.
  ///
  /// In en, this message translates to:
  /// **'Permanent delete'**
  String get deleteDesc;

  /// No description provided for @empty.
  ///
  /// In en, this message translates to:
  /// **'empty'**
  String get empty;

  /// No description provided for @nameFolderHint.
  ///
  /// In en, this message translates to:
  /// **'folder_name'**
  String get nameFolderHint;

  /// No description provided for @nameFileHint.
  ///
  /// In en, this message translates to:
  /// **'file_name.txt'**
  String get nameFileHint;

  /// No description provided for @itemMoved.
  ///
  /// In en, this message translates to:
  /// **'Item successfully moved'**
  String get itemMoved;

  /// No description provided for @moveError.
  ///
  /// In en, this message translates to:
  /// **'Move error: {error}'**
  String moveError(String error);

  /// No description provided for @image.
  ///
  /// In en, this message translates to:
  /// **'IMAGE'**
  String get image;

  /// No description provided for @document.
  ///
  /// In en, this message translates to:
  /// **'DOCUMENT'**
  String get document;

  /// No description provided for @failedToLoadImage.
  ///
  /// In en, this message translates to:
  /// **'Failed to load image'**
  String get failedToLoadImage;

  /// No description provided for @failedToReadFile.
  ///
  /// In en, this message translates to:
  /// **'Failed to read file: {error}'**
  String failedToReadFile(String error);

  /// No description provided for @aiSettings.
  ///
  /// In en, this message translates to:
  /// **'AI Settings'**
  String get aiSettings;

  /// No description provided for @provider.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get provider;

  /// No description provided for @model.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get model;

  /// No description provided for @apiKey.
  ///
  /// In en, this message translates to:
  /// **'API Key'**
  String get apiKey;

  /// No description provided for @customBaseUrl.
  ///
  /// In en, this message translates to:
  /// **'Custom Base URL'**
  String get customBaseUrl;

  /// No description provided for @defaultHint.
  ///
  /// In en, this message translates to:
  /// **'Default: {url}'**
  String defaultHint(String url);

  /// No description provided for @chatWithAi.
  ///
  /// In en, this message translates to:
  /// **'CHAT WITH AI'**
  String get chatWithAi;

  /// No description provided for @chatHistory.
  ///
  /// In en, this message translates to:
  /// **'Chat History'**
  String get chatHistory;

  /// No description provided for @newChat.
  ///
  /// In en, this message translates to:
  /// **'New Chat'**
  String get newChat;

  /// No description provided for @internetAccess.
  ///
  /// In en, this message translates to:
  /// **'Internet Access'**
  String get internetAccess;

  /// No description provided for @mcpServers.
  ///
  /// In en, this message translates to:
  /// **'MCP Servers'**
  String get mcpServers;

  /// No description provided for @manualMode.
  ///
  /// In en, this message translates to:
  /// **'Manual Mode'**
  String get manualMode;

  /// No description provided for @safeAutopilot.
  ///
  /// In en, this message translates to:
  /// **'Safe Autopilot'**
  String get safeAutopilot;

  /// No description provided for @fullAutonomy.
  ///
  /// In en, this message translates to:
  /// **'Full Autonomy'**
  String get fullAutonomy;

  /// No description provided for @agentsNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Agents not installed'**
  String get agentsNotInstalled;

  /// No description provided for @installGeminiCliInSettings.
  ///
  /// In en, this message translates to:
  /// **'Install gemini-cli in settings'**
  String get installGeminiCliInSettings;

  /// No description provided for @stopAgent.
  ///
  /// In en, this message translates to:
  /// **'STOP AGENT'**
  String get stopAgent;

  /// No description provided for @withChanges.
  ///
  /// In en, this message translates to:
  /// **'with changes'**
  String get withChanges;

  /// No description provided for @attachOpenFile.
  ///
  /// In en, this message translates to:
  /// **'Attach open file'**
  String get attachOpenFile;

  /// No description provided for @noHistoryFound.
  ///
  /// In en, this message translates to:
  /// **'No history found'**
  String get noHistoryFound;

  /// No description provided for @untitled.
  ///
  /// In en, this message translates to:
  /// **'Untitled'**
  String get untitled;

  /// No description provided for @messagesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} messages'**
  String messagesCount(int count);

  /// No description provided for @systemEnv.
  ///
  /// In en, this message translates to:
  /// **'System Environment'**
  String get systemEnv;

  /// No description provided for @fixEnvironmentArm64.
  ///
  /// In en, this message translates to:
  /// **'Fix Environment (ARM64)'**
  String get fixEnvironmentArm64;

  /// No description provided for @environment.
  ///
  /// In en, this message translates to:
  /// **'Environment'**
  String get environment;

  /// No description provided for @collapseAll.
  ///
  /// In en, this message translates to:
  /// **'Collapse All'**
  String get collapseAll;

  /// No description provided for @elementMovedToRoot.
  ///
  /// In en, this message translates to:
  /// **'Element moved to root'**
  String get elementMovedToRoot;

  /// No description provided for @bookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get bookmarks;

  /// No description provided for @noActiveWasmPlugins.
  ///
  /// In en, this message translates to:
  /// **'No active WASM plugins'**
  String get noActiveWasmPlugins;

  /// No description provided for @selectPluginAction.
  ///
  /// In en, this message translates to:
  /// **'Select Plugin Action'**
  String get selectPluginAction;

  /// No description provided for @noSelection.
  ///
  /// In en, this message translates to:
  /// **'No selection'**
  String get noSelection;

  /// No description provided for @applyPluginToFile.
  ///
  /// In en, this message translates to:
  /// **'Apply plugin action to the entire file?'**
  String get applyPluginToFile;

  /// No description provided for @pluginExecutedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Plugin executed successfully'**
  String get pluginExecutedSuccess;

  /// No description provided for @executionError.
  ///
  /// In en, this message translates to:
  /// **'Execution error: {error}'**
  String executionError(String error);

  /// No description provided for @quickSearch.
  ///
  /// In en, this message translates to:
  /// **'Quick Search (Ctrl+P)'**
  String get quickSearch;

  /// No description provided for @saveTooltip.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveTooltip;

  /// No description provided for @runWasmPlugin.
  ///
  /// In en, this message translates to:
  /// **'Run WASM Plugin'**
  String get runWasmPlugin;

  /// No description provided for @aiChat.
  ///
  /// In en, this message translates to:
  /// **'AI Chat'**
  String get aiChat;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @pendingDiff.
  ///
  /// In en, this message translates to:
  /// **'Pending Diff'**
  String get pendingDiff;

  /// No description provided for @keep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get keep;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @keepAll.
  ///
  /// In en, this message translates to:
  /// **'Keep all'**
  String get keepAll;

  /// No description provided for @ranAction.
  ///
  /// In en, this message translates to:
  /// **'Ran: {content}'**
  String ranAction(String content);

  /// No description provided for @created.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get created;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleted;

  /// No description provided for @edited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get edited;

  /// No description provided for @taskExecution.
  ///
  /// In en, this message translates to:
  /// **'Task Execution'**
  String get taskExecution;

  /// No description provided for @stepNumber.
  ///
  /// In en, this message translates to:
  /// **'Step {step}/{total}'**
  String stepNumber(int step, int total);

  /// No description provided for @filesChangedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} file(s)'**
  String filesChangedCount(int count);

  /// No description provided for @commandsExecutedCount.
  ///
  /// In en, this message translates to:
  /// **'Executed {count} commands'**
  String commandsExecutedCount(int count);

  /// No description provided for @changesAccepted.
  ///
  /// In en, this message translates to:
  /// **'Changes accepted and stashed'**
  String get changesAccepted;

  /// No description provided for @undoneChanges.
  ///
  /// In en, this message translates to:
  /// **'Undid {count} file changes'**
  String undoneChanges(int count);

  /// No description provided for @discardedFileChanges.
  ///
  /// In en, this message translates to:
  /// **'Discarded changes in {file}'**
  String discardedFileChanges(String file);

  /// No description provided for @thinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking...'**
  String get thinking;

  /// No description provided for @planner.
  ///
  /// In en, this message translates to:
  /// **'PLANNER'**
  String get planner;

  /// No description provided for @coder.
  ///
  /// In en, this message translates to:
  /// **'CODER'**
  String get coder;

  /// No description provided for @validator.
  ///
  /// In en, this message translates to:
  /// **'VALIDATOR'**
  String get validator;

  /// No description provided for @aiAgentRole.
  ///
  /// In en, this message translates to:
  /// **'AI-AGENT'**
  String get aiAgentRole;

  /// No description provided for @resubmit.
  ///
  /// In en, this message translates to:
  /// **'Resubmit'**
  String get resubmit;

  /// No description provided for @rollbackHistoryToStep.
  ///
  /// In en, this message translates to:
  /// **'Rollback history and code to this step'**
  String get rollbackHistoryToStep;

  /// No description provided for @confirmRollback.
  ///
  /// In en, this message translates to:
  /// **'Confirm Rollback'**
  String get confirmRollback;

  /// No description provided for @rollbackConfirmationText.
  ///
  /// In en, this message translates to:
  /// **'All code changes made after this message will be reverted, and subsequent messages deleted. Continue?'**
  String get rollbackConfirmationText;

  /// No description provided for @yesRollback.
  ///
  /// In en, this message translates to:
  /// **'Yes, rollback'**
  String get yesRollback;

  /// No description provided for @changesApplied.
  ///
  /// In en, this message translates to:
  /// **'Changes applied'**
  String get changesApplied;

  /// No description provided for @codeCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied to clipboard'**
  String get codeCopied;

  /// No description provided for @outOfScope.
  ///
  /// In en, this message translates to:
  /// **'Out of scope!'**
  String get outOfScope;

  /// No description provided for @low.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get low;

  /// No description provided for @medium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get medium;

  /// No description provided for @high.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get high;

  /// No description provided for @applied.
  ///
  /// In en, this message translates to:
  /// **'Applied'**
  String get applied;

  /// No description provided for @resolveConflictTooltip.
  ///
  /// In en, this message translates to:
  /// **'Resolve conflict'**
  String get resolveConflictTooltip;

  /// No description provided for @panel1.
  ///
  /// In en, this message translates to:
  /// **'PANEL 1'**
  String get panel1;

  /// No description provided for @panel2.
  ///
  /// In en, this message translates to:
  /// **'PANEL 2'**
  String get panel2;

  /// No description provided for @localWebServer.
  ///
  /// In en, this message translates to:
  /// **'Local Web Server'**
  String get localWebServer;

  /// No description provided for @webServerDesc.
  ///
  /// In en, this message translates to:
  /// **'Start web server to preview your project\'s build results right inside the IDE.'**
  String get webServerDesc;

  /// No description provided for @startWebServer.
  ///
  /// In en, this message translates to:
  /// **'Start Web Server'**
  String get startWebServer;

  /// No description provided for @stopWebServer.
  ///
  /// In en, this message translates to:
  /// **'Stop Web Server'**
  String get stopWebServer;

  /// No description provided for @copyAll.
  ///
  /// In en, this message translates to:
  /// **'Copy All'**
  String get copyAll;

  /// No description provided for @clearTerminal.
  ///
  /// In en, this message translates to:
  /// **'Clear Terminal'**
  String get clearTerminal;

  /// No description provided for @openInExternalBrowser.
  ///
  /// In en, this message translates to:
  /// **'Open in external browser'**
  String get openInExternalBrowser;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @structure.
  ///
  /// In en, this message translates to:
  /// **'Structure'**
  String get structure;

  /// No description provided for @disk.
  ///
  /// In en, this message translates to:
  /// **'Disk'**
  String get disk;

  /// No description provided for @plugins.
  ///
  /// In en, this message translates to:
  /// **'Plugins'**
  String get plugins;

  /// No description provided for @added.
  ///
  /// In en, this message translates to:
  /// **'added'**
  String get added;

  /// No description provided for @removed.
  ///
  /// In en, this message translates to:
  /// **'removed'**
  String get removed;

  /// No description provided for @modified.
  ///
  /// In en, this message translates to:
  /// **'modified'**
  String get modified;

  /// No description provided for @selectedObjectsCount.
  ///
  /// In en, this message translates to:
  /// **'Selected objects: {count}'**
  String selectedObjectsCount(int count);

  /// No description provided for @explainFolderPreset.
  ///
  /// In en, this message translates to:
  /// **'Explain the purpose and structure of this folder.'**
  String get explainFolderPreset;

  /// No description provided for @explainFilePreset.
  ///
  /// In en, this message translates to:
  /// **'Explain in detail the purpose and operational logic of this file.'**
  String get explainFilePreset;

  /// No description provided for @addDocFolderPreset.
  ///
  /// In en, this message translates to:
  /// **'Add documentation, docstrings, and detailed comments to the code in all files of this folder.'**
  String get addDocFolderPreset;

  /// No description provided for @addDocFilePreset.
  ///
  /// In en, this message translates to:
  /// **'Add clear documentation, docstrings, and detailed comments to the code in this file.'**
  String get addDocFilePreset;

  /// No description provided for @generateTestsFolderPreset.
  ///
  /// In en, this message translates to:
  /// **'Write unit tests for the files in this folder.'**
  String get generateTestsFolderPreset;

  /// No description provided for @generateTestsFilePreset.
  ///
  /// In en, this message translates to:
  /// **'Write comprehensive unit tests for the code in this file.'**
  String get generateTestsFilePreset;

  /// No description provided for @optimizeFolderPreset.
  ///
  /// In en, this message translates to:
  /// **'Analyze the code in this folder and suggest optimizations for performance and readability.'**
  String get optimizeFolderPreset;

  /// No description provided for @optimizeFilePreset.
  ///
  /// In en, this message translates to:
  /// **'Analyze the code in this file and suggest options for optimizing performance, readability, and architecture.'**
  String get optimizeFilePreset;

  /// No description provided for @deleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete Selected'**
  String get deleteSelected;

  /// No description provided for @manual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get manual;

  /// No description provided for @autoSafe.
  ///
  /// In en, this message translates to:
  /// **'Auto:Safe'**
  String get autoSafe;

  /// No description provided for @autoFull.
  ///
  /// In en, this message translates to:
  /// **'Auto:Full'**
  String get autoFull;

  /// No description provided for @filesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} {count, plural, =1{file} other{files}}'**
  String filesCount(int count);

  /// No description provided for @localAiEngineTitle.
  ///
  /// In en, this message translates to:
  /// **'LOCAL AI ENGINE'**
  String get localAiEngineTitle;

  /// No description provided for @ollamaRunningLocally.
  ///
  /// In en, this message translates to:
  /// **'Ollama is running locally'**
  String get ollamaRunningLocally;

  /// No description provided for @ollamaRunningLocallyDesc.
  ///
  /// In en, this message translates to:
  /// **'Make sure Ollama is running on your system. You can start it with \"ollama serve\" and pull models with \"ollama pull <model>\".'**
  String get ollamaRunningLocallyDesc;

  /// No description provided for @lmStudioRunningLocally.
  ///
  /// In en, this message translates to:
  /// **'LM Studio is running locally'**
  String get lmStudioRunningLocally;

  /// No description provided for @lmStudioRunningLocallyDesc.
  ///
  /// In en, this message translates to:
  /// **'Make sure LM Studio server is running. You can enable Local Server in the LM Studio application and load the required model.'**
  String get lmStudioRunningLocallyDesc;

  /// No description provided for @ollamaNotDetected.
  ///
  /// In en, this message translates to:
  /// **'Ollama not detected'**
  String get ollamaNotDetected;

  /// No description provided for @ollamaNotDetectedDesc.
  ///
  /// In en, this message translates to:
  /// **'Install Ollama on your device and make sure it is running. The URL can be modified above.'**
  String get ollamaNotDetectedDesc;

  /// No description provided for @checkConnection.
  ///
  /// In en, this message translates to:
  /// **'Check Connection'**
  String get checkConnection;

  /// No description provided for @availableOllamaModels.
  ///
  /// In en, this message translates to:
  /// **'AVAILABLE OLLAMA MODELS'**
  String get availableOllamaModels;

  /// No description provided for @llamaServerInstallRequired.
  ///
  /// In en, this message translates to:
  /// **'llama-server Installation Required'**
  String get llamaServerInstallRequired;

  /// No description provided for @llamaServerInstallRequiredDesc.
  ///
  /// In en, this message translates to:
  /// **'Llama-server engine is required to run local AI models. Click the button below to install it automatically.'**
  String get llamaServerInstallRequiredDesc;

  /// No description provided for @installing.
  ///
  /// In en, this message translates to:
  /// **'Installing...'**
  String get installing;

  /// No description provided for @installLlamaServerRuntime.
  ///
  /// In en, this message translates to:
  /// **'Install Llama Server Runtime'**
  String get installLlamaServerRuntime;

  /// No description provided for @ollamaModelsTitle.
  ///
  /// In en, this message translates to:
  /// **'OLLAMA MODELS'**
  String get ollamaModelsTitle;

  /// No description provided for @localAiModelsTitle.
  ///
  /// In en, this message translates to:
  /// **'LOCAL AI MODELS'**
  String get localAiModelsTitle;

  /// No description provided for @serverStatusAndControl.
  ///
  /// In en, this message translates to:
  /// **'SERVER STATUS & CONTROL'**
  String get serverStatusAndControl;

  /// No description provided for @downloadOllamaModelPrompt.
  ///
  /// In en, this message translates to:
  /// **'Download at least one Ollama model to get started.'**
  String get downloadOllamaModelPrompt;

  /// No description provided for @downloadModelToStartServerPrompt.
  ///
  /// In en, this message translates to:
  /// **'Download at least one model above to launch the local server.'**
  String get downloadModelToStartServerPrompt;

  /// No description provided for @localLlamaServerLabel.
  ///
  /// In en, this message translates to:
  /// **'Local llama-server'**
  String get localLlamaServerLabel;

  /// No description provided for @connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// No description provided for @runningPort8080.
  ///
  /// In en, this message translates to:
  /// **'Running (port 8080)'**
  String get runningPort8080;

  /// No description provided for @starting.
  ///
  /// In en, this message translates to:
  /// **'Starting...'**
  String get starting;

  /// No description provided for @stopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get stopped;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @gbFormat.
  ///
  /// In en, this message translates to:
  /// **'{size} GB'**
  String gbFormat(String size);

  /// No description provided for @ramGbFormat.
  ///
  /// In en, this message translates to:
  /// **'~{size} GB RAM'**
  String ramGbFormat(String size);

  /// No description provided for @select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get select;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @refreshPreview.
  ///
  /// In en, this message translates to:
  /// **'Refresh Preview'**
  String get refreshPreview;

  /// No description provided for @inFolder.
  ///
  /// In en, this message translates to:
  /// **'in {folder}'**
  String inFolder(String folder);

  /// No description provided for @llamaServerBuiltIn.
  ///
  /// In en, this message translates to:
  /// **'llama-server (built-in)'**
  String get llamaServerBuiltIn;

  /// No description provided for @localAiDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Local AI'**
  String get localAiDisplayName;

  /// No description provided for @notRequired.
  ///
  /// In en, this message translates to:
  /// **'not required'**
  String get notRequired;

  /// No description provided for @mcpGithubDesc.
  ///
  /// In en, this message translates to:
  /// **'Integration with GitHub repositories, issues, and PRs.'**
  String get mcpGithubDesc;

  /// No description provided for @mcpGoogleSearchDesc.
  ///
  /// In en, this message translates to:
  /// **'Allows the AI agent to perform live Google searches.'**
  String get mcpGoogleSearchDesc;

  /// No description provided for @mcpFetchDesc.
  ///
  /// In en, this message translates to:
  /// **'Download web pages and automatically translate them to Markdown.'**
  String get mcpFetchDesc;

  /// No description provided for @mcpPostgresDesc.
  ///
  /// In en, this message translates to:
  /// **'Connect, read table structure, and run SQL queries on PostgreSQL.'**
  String get mcpPostgresDesc;

  /// No description provided for @mcpPostgresArg.
  ///
  /// In en, this message translates to:
  /// **'Connection string (postgresql://...)'**
  String get mcpPostgresArg;

  /// No description provided for @mcpSqliteDesc.
  ///
  /// In en, this message translates to:
  /// **'Connect and inspect SQLite databases in your project.'**
  String get mcpSqliteDesc;

  /// No description provided for @mcpSqliteArg.
  ///
  /// In en, this message translates to:
  /// **'Path to SQLite DB file (e.g. db.sqlite)'**
  String get mcpSqliteArg;

  /// No description provided for @mcpMemoryDesc.
  ///
  /// In en, this message translates to:
  /// **'Semantic long-term memory storage for your AI agent.'**
  String get mcpMemoryDesc;

  /// No description provided for @mcpBraveSearchDesc.
  ///
  /// In en, this message translates to:
  /// **'Allows the AI agent to perform web searches using the Brave API.'**
  String get mcpBraveSearchDesc;

  /// No description provided for @mcpPuppeteerDesc.
  ///
  /// In en, this message translates to:
  /// **'Browser automation, screenshot generation, element clicking, and web scraping.'**
  String get mcpPuppeteerDesc;

  /// No description provided for @mcpFirecrawlDesc.
  ///
  /// In en, this message translates to:
  /// **'Convert any website into clean Markdown or structured JSON.'**
  String get mcpFirecrawlDesc;

  /// No description provided for @mcpNotionDesc.
  ///
  /// In en, this message translates to:
  /// **'Read and modify Notion pages, databases, and comments.'**
  String get mcpNotionDesc;

  /// No description provided for @mcpSlackDesc.
  ///
  /// In en, this message translates to:
  /// **'Provides the ability to read channels, chat, and send notifications in Slack.'**
  String get mcpSlackDesc;

  /// No description provided for @mcpGitDesc.
  ///
  /// In en, this message translates to:
  /// **'View commits, compare versions, search commits, and inspect files locally via Git.'**
  String get mcpGitDesc;

  /// No description provided for @mcpGitlabDesc.
  ///
  /// In en, this message translates to:
  /// **'Manage GitLab projects, issues, PRs, and CI/CD pipelines.'**
  String get mcpGitlabDesc;

  /// No description provided for @mcpSentryDesc.
  ///
  /// In en, this message translates to:
  /// **'Retrieve error logs and inspect crashes of your application on Sentry.'**
  String get mcpSentryDesc;

  /// No description provided for @mcpAirtableDesc.
  ///
  /// In en, this message translates to:
  /// **'Read, create, and update records in Airtable databases and tables.'**
  String get mcpAirtableDesc;

  /// No description provided for @mcpSequentialThinkingDesc.
  ///
  /// In en, this message translates to:
  /// **'Organize AI agent thoughts for structured problem solving.'**
  String get mcpSequentialThinkingDesc;

  /// No description provided for @phantomProcessesTitle.
  ///
  /// In en, this message translates to:
  /// **'Phantom Processes (Android 12/13+)'**
  String get phantomProcessesTitle;

  /// No description provided for @phantomProcessesVersion.
  ///
  /// In en, this message translates to:
  /// **'ADB configuration required for stable compilation'**
  String get phantomProcessesVersion;

  /// No description provided for @phantomProcessesError.
  ///
  /// In en, this message translates to:
  /// **'In Android 12+, the system process killer (Phantom Process Killer) terminates builds (Gradle/Java/Node/Dart) if the limit exceeds 32 active processes.\n\nTo disable, run via ADB on your PC:\n\nadb shell \"/system/bin/device_config put activity_manager max_phantom_processes 2147483647\"\n\nadb shell \"/system/bin/settings put global settings_enable_monitor_phantom_procs false\"'**
  String get phantomProcessesError;

  /// No description provided for @androidJarCorruptError.
  ///
  /// In en, this message translates to:
  /// **'android.jar is corrupt ({api}). Click \"Fix Environment\" to reinstall.'**
  String androidJarCorruptError(String api);

  /// No description provided for @androidSdkPlatformsHealthy.
  ///
  /// In en, this message translates to:
  /// **'android-35 / android-36 — healthy'**
  String get androidSdkPlatformsHealthy;

  /// No description provided for @checkFailed.
  ///
  /// In en, this message translates to:
  /// **'Check failed: {error}'**
  String checkFailed(String error);

  /// No description provided for @analyzingTaskAndPlanning.
  ///
  /// In en, this message translates to:
  /// **'Analyzing task & planning...'**
  String get analyzingTaskAndPlanning;

  /// No description provided for @agentStepLimitExceeded.
  ///
  /// In en, this message translates to:
  /// **'🤖 Agent step limit ({limit}) exceeded. Autopilot stopped.'**
  String agentStepLimitExceeded(int limit);

  /// No description provided for @generatingCodeChanges.
  ///
  /// In en, this message translates to:
  /// **'Generating code changes...'**
  String get generatingCodeChanges;

  /// No description provided for @executionPlanConstructed.
  ///
  /// In en, this message translates to:
  /// **'📝 Execution plan constructed. Transitioning to Coder role...'**
  String get executionPlanConstructed;

  /// No description provided for @verifyingImplementation.
  ///
  /// In en, this message translates to:
  /// **'Verifying implementation correctness...'**
  String get verifyingImplementation;

  /// No description provided for @blockedUnsafeActions.
  ///
  /// In en, this message translates to:
  /// **'❌ Blocked unsafe actions outside workspace scope:\n{blockedText}'**
  String blockedUnsafeActions(String blockedText);

  /// No description provided for @awaitingApprovalHighRisk.
  ///
  /// In en, this message translates to:
  /// **'⚠️ Awaiting approval: High-risk actions detected or autopilot is restricted. Please approve them in the AI panel.'**
  String get awaitingApprovalHighRisk;

  /// No description provided for @autopilotStepSummary.
  ///
  /// In en, this message translates to:
  /// **'🤖 Autopilot (step {step}): Auto-Approval of actions:\n{actionsListText}\n\nResults:\n{results}'**
  String autopilotStepSummary(int step, String actionsListText, String results);

  /// No description provided for @runningStaticAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Running project static analysis (dart analyze)...'**
  String get runningStaticAnalysis;

  /// No description provided for @agentFailedToFixErrors.
  ///
  /// In en, this message translates to:
  /// **'⚠️ Agent failed to fix errors after {maxAttempts} attempts.\n\n**Remaining errors:**\n{errorReport}\n\nPlease describe the issue or fix manually.'**
  String agentFailedToFixErrors(int maxAttempts, String errorReport);

  /// No description provided for @fixingCompilationErrors.
  ///
  /// In en, this message translates to:
  /// **'Fixing compilation errors...'**
  String get fixingCompilationErrors;

  /// No description provided for @readingFile.
  ///
  /// In en, this message translates to:
  /// **'Reading file {path}...'**
  String readingFile(String path);

  /// No description provided for @savingFile.
  ///
  /// In en, this message translates to:
  /// **'Saving file {path}...'**
  String savingFile(String path);

  /// No description provided for @deletingFile.
  ///
  /// In en, this message translates to:
  /// **'Deleting file {path}...'**
  String deletingFile(String path);

  /// No description provided for @runningCommandStatus.
  ///
  /// In en, this message translates to:
  /// **'Running command \"{command}\"...'**
  String runningCommandStatus(String command);

  /// No description provided for @searchingCode.
  ///
  /// In en, this message translates to:
  /// **'Searching code: \"{query}\"...'**
  String searchingCode(String query);

  /// No description provided for @listingDirectory.
  ///
  /// In en, this message translates to:
  /// **'Listing directory {path}...'**
  String listingDirectory(String path);

  /// No description provided for @findingSymbols.
  ///
  /// In en, this message translates to:
  /// **'Finding symbols: \"{query}\"...'**
  String findingSymbols(String query);

  /// No description provided for @searchingWeb.
  ///
  /// In en, this message translates to:
  /// **'Searching web: \"{query}\"...'**
  String searchingWeb(String query);

  /// No description provided for @fetchingWebPage.
  ///
  /// In en, this message translates to:
  /// **'Fetching web page: {path}...'**
  String fetchingWebPage(String path);

  /// No description provided for @executingAction.
  ///
  /// In en, this message translates to:
  /// **'Executing action...'**
  String get executingAction;

  /// No description provided for @runningCommandLabel.
  ///
  /// In en, this message translates to:
  /// **'🤖 Running command: {command}...'**
  String runningCommandLabel(String command);

  /// No description provided for @applyingChangeLabel.
  ///
  /// In en, this message translates to:
  /// **'🤖 Applying change: {path}...'**
  String applyingChangeLabel(String path);

  /// No description provided for @commandSentToTerminalLabel.
  ///
  /// In en, this message translates to:
  /// **'🤖 Command \"{command}\" sent to terminal.'**
  String commandSentToTerminalLabel(String command);

  /// No description provided for @runningCommandResultLabel.
  ///
  /// In en, this message translates to:
  /// **'Command \"{command}\" executed. Result:\n{result}'**
  String runningCommandResultLabel(String command, String result);

  /// No description provided for @fileNotFound.
  ///
  /// In en, this message translates to:
  /// **'File not found: {path}'**
  String fileNotFound(String path);

  /// No description provided for @fileContentsHeader.
  ///
  /// In en, this message translates to:
  /// **'File contents of `{path}` ({lineCount} lines):\n\n```\n{truncated}\n```'**
  String fileContentsHeader(String path, int lineCount, String truncated);

  /// No description provided for @fileTruncatedSuffix.
  ///
  /// In en, this message translates to:
  /// **'... [truncated to 8000 chars from {lineCount} lines]'**
  String fileTruncatedSuffix(int lineCount);

  /// No description provided for @safetyGuardFileOutsideWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Error: Attempted file modification outside the project scope.'**
  String get safetyGuardFileOutsideWorkspace;

  /// No description provided for @commandRefPathOutsideWorkspace.
  ///
  /// In en, this message translates to:
  /// **'Security error: Command references path outside project scope.'**
  String get commandRefPathOutsideWorkspace;

  /// No description provided for @commandBlockedUnsafe.
  ///
  /// In en, this message translates to:
  /// **'Security error: Command contains blocked instruction \"{blocked}\".'**
  String commandBlockedUnsafe(String blocked);

  /// No description provided for @aiSearchNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matches found for \"{query}\".'**
  String aiSearchNoMatches(String query);

  /// No description provided for @aiSearchMatchesFound.
  ///
  /// In en, this message translates to:
  /// **'Found {matchCount} matches for \"{query}\":\n\n{results}'**
  String aiSearchMatchesFound(int matchCount, String query, String results);

  /// No description provided for @searchSymbolsNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No symbols found matching \"{query}\".'**
  String searchSymbolsNoMatches(String query);

  /// No description provided for @searchSymbolsMatchesFound.
  ///
  /// In en, this message translates to:
  /// **'Found {count} symbols matching \"{query}\":\n\n{results}'**
  String searchSymbolsMatchesFound(int count, String query, String results);

  /// No description provided for @searchSymbolsItem.
  ///
  /// In en, this message translates to:
  /// **'- [{type}] {name} (file: {path}, line: {line})'**
  String searchSymbolsItem(String type, String name, String path, int line);

  /// No description provided for @directoryNotFound.
  ///
  /// In en, this message translates to:
  /// **'Directory not found: {path}'**
  String directoryNotFound(String path);

  /// No description provided for @directoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Directory is empty.'**
  String get directoryEmpty;

  /// No description provided for @directoryContentsHeader.
  ///
  /// In en, this message translates to:
  /// **'Directory contents:\n\n{items}'**
  String directoryContentsHeader(String items);

  /// No description provided for @mcpMissingParams.
  ///
  /// In en, this message translates to:
  /// **'Error: MCP server or tool name is not specified.'**
  String get mcpMissingParams;

  /// No description provided for @unknownAction.
  ///
  /// In en, this message translates to:
  /// **'Unknown action type: {type}'**
  String unknownAction(String type);

  /// No description provided for @failedToApplyActionWithError.
  ///
  /// In en, this message translates to:
  /// **'Failed to apply action: {error}'**
  String failedToApplyActionWithError(String error);

  /// No description provided for @searchQueryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Error: Search query is empty.'**
  String get searchQueryEmpty;

  /// No description provided for @workspaceNotFound.
  ///
  /// In en, this message translates to:
  /// **'Error: Workspace not found.'**
  String get workspaceNotFound;

  /// No description provided for @webPreviewStopped.
  ///
  /// In en, this message translates to:
  /// **'Web Preview Stopped'**
  String get webPreviewStopped;

  /// No description provided for @webPreviewStartInstructions.
  ///
  /// In en, this message translates to:
  /// **'Start server and click Play button.'**
  String get webPreviewStartInstructions;

  /// No description provided for @modelDescQwen1_5b.
  ///
  /// In en, this message translates to:
  /// **'Optimized model for coding. Very fast, suitable for all devices.'**
  String get modelDescQwen1_5b;

  /// No description provided for @modelDescQwen7b.
  ///
  /// In en, this message translates to:
  /// **'Powerful model for complex coding tasks. Requires a high-performance device.'**
  String get modelDescQwen7b;

  /// No description provided for @modelDescLlama1b.
  ///
  /// In en, this message translates to:
  /// **'Lightweight language model from Meta. High operational speed.'**
  String get modelDescLlama1b;

  /// No description provided for @modelDescLlama3b.
  ///
  /// In en, this message translates to:
  /// **'Balanced model from Meta. Good context understanding.'**
  String get modelDescLlama3b;

  /// No description provided for @modelDescOllamaQwen1_5b.
  ///
  /// In en, this message translates to:
  /// **'Lightweight and fast coding model from Alibaba.'**
  String get modelDescOllamaQwen1_5b;

  /// No description provided for @modelDescOllamaQwen7b.
  ///
  /// In en, this message translates to:
  /// **'Powerful model for a wide range of programming tasks.'**
  String get modelDescOllamaQwen7b;

  /// No description provided for @modelDescOllamaLlama1b.
  ///
  /// In en, this message translates to:
  /// **'Compact model from Meta, great for light tasks.'**
  String get modelDescOllamaLlama1b;

  /// No description provided for @modelDescOllamaLlama3b.
  ///
  /// In en, this message translates to:
  /// **'Balanced model from Meta for general tasks and dialogues.'**
  String get modelDescOllamaLlama3b;

  /// No description provided for @modelDescOllamaDeepseek1_3b.
  ///
  /// In en, this message translates to:
  /// **'Specialized coding model from DeepSeek.'**
  String get modelDescOllamaDeepseek1_3b;

  /// No description provided for @modelDescOllamaDeepseek6_7b.
  ///
  /// In en, this message translates to:
  /// **'Highly efficient coding model from DeepSeek.'**
  String get modelDescOllamaDeepseek6_7b;

  /// No description provided for @modelDescOllamaMistral7b.
  ///
  /// In en, this message translates to:
  /// **'Versatile general-purpose model with good understanding of code.'**
  String get modelDescOllamaMistral7b;

  /// No description provided for @modelDescOllamaGemma2b.
  ///
  /// In en, this message translates to:
  /// **'Efficient and accurate compact model from Google.'**
  String get modelDescOllamaGemma2b;

  /// No description provided for @modelDescOllamaGemma9b.
  ///
  /// In en, this message translates to:
  /// **'Powerful general-purpose language model from Google.'**
  String get modelDescOllamaGemma9b;

  /// No description provided for @collabSessionCreated.
  ///
  /// In en, this message translates to:
  /// **'Session created on port {port}.'**
  String collabSessionCreated(int port);

  /// No description provided for @collabSessionCreateError.
  ///
  /// In en, this message translates to:
  /// **'Error creating session: {error}'**
  String collabSessionCreateError(String error);

  /// No description provided for @collabUserDisconnected.
  ///
  /// In en, this message translates to:
  /// **'User {name} disconnected.'**
  String collabUserDisconnected(String name);

  /// No description provided for @collabConnectError.
  ///
  /// In en, this message translates to:
  /// **'Error connecting to {url}: {error}'**
  String collabConnectError(String url, String error);

  /// No description provided for @collabConnectionLost.
  ///
  /// In en, this message translates to:
  /// **'Connection to session lost.'**
  String get collabConnectionLost;

  /// No description provided for @collabUserJoined.
  ///
  /// In en, this message translates to:
  /// **'User {name} joined.'**
  String collabUserJoined(String name);

  /// No description provided for @collabJoinedAsGuest.
  ///
  /// In en, this message translates to:
  /// **'You joined the session as a guest.'**
  String get collabJoinedAsGuest;

  /// No description provided for @collabUserLeft.
  ///
  /// In en, this message translates to:
  /// **'User {name} left the session.'**
  String collabUserLeft(String name);

  /// No description provided for @webPreviewNotSupported.
  ///
  /// In en, this message translates to:
  /// **'Web preview is not supported on this platform'**
  String get webPreviewNotSupported;

  /// No description provided for @webPreviewNotSupportedDesc.
  ///
  /// In en, this message translates to:
  /// **'Embedded WebView is not supported on this platform. Use the top right button to open in an external browser.'**
  String get webPreviewNotSupportedDesc;

  /// No description provided for @debugger.
  ///
  /// In en, this message translates to:
  /// **'Debugger'**
  String get debugger;

  /// No description provided for @startDebugging.
  ///
  /// In en, this message translates to:
  /// **'Start Debugging'**
  String get startDebugging;

  /// No description provided for @stopDebugging.
  ///
  /// In en, this message translates to:
  /// **'Stop Debugging'**
  String get stopDebugging;

  /// No description provided for @continue_.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continue_;

  /// No description provided for @stepOver.
  ///
  /// In en, this message translates to:
  /// **'Step Over'**
  String get stepOver;

  /// No description provided for @stepIn.
  ///
  /// In en, this message translates to:
  /// **'Step In'**
  String get stepIn;

  /// No description provided for @stepOut.
  ///
  /// In en, this message translates to:
  /// **'Step Out'**
  String get stepOut;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @restart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get restart;

  /// No description provided for @callStack.
  ///
  /// In en, this message translates to:
  /// **'Call Stack'**
  String get callStack;

  /// No description provided for @variables.
  ///
  /// In en, this message translates to:
  /// **'Variables'**
  String get variables;

  /// No description provided for @breakpoints.
  ///
  /// In en, this message translates to:
  /// **'Breakpoints'**
  String get breakpoints;

  /// No description provided for @output.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get output;

  /// No description provided for @launchConfiguration.
  ///
  /// In en, this message translates to:
  /// **'Launch Configuration'**
  String get launchConfiguration;

  /// No description provided for @programToDebug.
  ///
  /// In en, this message translates to:
  /// **'Program to debug'**
  String get programToDebug;

  /// No description provided for @noStackFrames.
  ///
  /// In en, this message translates to:
  /// **'No stack frames'**
  String get noStackFrames;

  /// No description provided for @noVariables.
  ///
  /// In en, this message translates to:
  /// **'No variables'**
  String get noVariables;

  /// No description provided for @noOutput.
  ///
  /// In en, this message translates to:
  /// **'No output'**
  String get noOutput;

  /// No description provided for @localModels.
  ///
  /// In en, this message translates to:
  /// **'Local Models'**
  String get localModels;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @downloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get downloaded;

  /// No description provided for @vision.
  ///
  /// In en, this message translates to:
  /// **'Vision'**
  String get vision;

  /// No description provided for @uncensored.
  ///
  /// In en, this message translates to:
  /// **'Uncensored'**
  String get uncensored;

  /// No description provided for @noModelsFound.
  ///
  /// In en, this message translates to:
  /// **'No models found'**
  String get noModelsFound;

  /// No description provided for @unload.
  ///
  /// In en, this message translates to:
  /// **'Unload'**
  String get unload;

  /// No description provided for @load.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get load;

  /// No description provided for @attachImage.
  ///
  /// In en, this message translates to:
  /// **'Attach Image'**
  String get attachImage;

  /// No description provided for @modeChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get modeChat;

  /// No description provided for @modeRefactor.
  ///
  /// In en, this message translates to:
  /// **'Refactor'**
  String get modeRefactor;

  /// No description provided for @modeAutopilot.
  ///
  /// In en, this message translates to:
  /// **'Autopilot'**
  String get modeAutopilot;

  /// No description provided for @quickPromptRefactor.
  ///
  /// In en, this message translates to:
  /// **'Refactor'**
  String get quickPromptRefactor;

  /// No description provided for @quickPromptRefactorText.
  ///
  /// In en, this message translates to:
  /// **'Refactor this code'**
  String get quickPromptRefactorText;

  /// No description provided for @quickPromptExplain.
  ///
  /// In en, this message translates to:
  /// **'Explain'**
  String get quickPromptExplain;

  /// No description provided for @quickPromptExplainText.
  ///
  /// In en, this message translates to:
  /// **'Explain how this code works'**
  String get quickPromptExplainText;

  /// No description provided for @quickPromptFixErrors.
  ///
  /// In en, this message translates to:
  /// **'Fix Errors'**
  String get quickPromptFixErrors;

  /// No description provided for @quickPromptFixErrorsText.
  ///
  /// In en, this message translates to:
  /// **'Find and fix errors in this code'**
  String get quickPromptFixErrorsText;

  /// No description provided for @quickPromptOptimize.
  ///
  /// In en, this message translates to:
  /// **'Optimize'**
  String get quickPromptOptimize;

  /// No description provided for @quickPromptOptimizeText.
  ///
  /// In en, this message translates to:
  /// **'Optimize performance of this code'**
  String get quickPromptOptimizeText;

  /// No description provided for @quickPromptWriteTests.
  ///
  /// In en, this message translates to:
  /// **'Write Tests'**
  String get quickPromptWriteTests;

  /// No description provided for @quickPromptWriteTestsText.
  ///
  /// In en, this message translates to:
  /// **'Write unit tests for this code'**
  String get quickPromptWriteTestsText;

  /// No description provided for @actionReadingFile.
  ///
  /// In en, this message translates to:
  /// **'Reading file'**
  String get actionReadingFile;

  /// No description provided for @actionViewingFolder.
  ///
  /// In en, this message translates to:
  /// **'Viewing folder'**
  String get actionViewingFolder;

  /// No description provided for @actionSearchingCode.
  ///
  /// In en, this message translates to:
  /// **'Searching code'**
  String get actionSearchingCode;

  /// No description provided for @actionFindingSymbol.
  ///
  /// In en, this message translates to:
  /// **'Finding symbol'**
  String get actionFindingSymbol;

  /// No description provided for @actionCreatingFile.
  ///
  /// In en, this message translates to:
  /// **'Creating file'**
  String get actionCreatingFile;

  /// No description provided for @actionEditingFile.
  ///
  /// In en, this message translates to:
  /// **'Editing file'**
  String get actionEditingFile;

  /// No description provided for @actionDeletingFile.
  ///
  /// In en, this message translates to:
  /// **'Deleting file'**
  String get actionDeletingFile;

  /// No description provided for @actionRunningCommand.
  ///
  /// In en, this message translates to:
  /// **'Running command'**
  String get actionRunningCommand;

  /// No description provided for @actionWebSearch.
  ///
  /// In en, this message translates to:
  /// **'Searching the web'**
  String get actionWebSearch;

  /// No description provided for @actionFetchingPage.
  ///
  /// In en, this message translates to:
  /// **'Fetching page'**
  String get actionFetchingPage;

  /// No description provided for @actionMcpTool.
  ///
  /// In en, this message translates to:
  /// **'MCP tool'**
  String get actionMcpTool;

  /// No description provided for @actionExecuting.
  ///
  /// In en, this message translates to:
  /// **'Executing action'**
  String get actionExecuting;

  /// No description provided for @sessionRestored.
  ///
  /// In en, this message translates to:
  /// **'Session restored'**
  String get sessionRestored;

  /// No description provided for @sessionRestoredDetail.
  ///
  /// In en, this message translates to:
  /// **'Loaded {count} messages from `.quantum/chat_history.json`.\nAgent memory: {files} files in context.\nContinue where you left off.'**
  String sessionRestoredDetail(int count, int files);

  /// No description provided for @signInWithGitHub.
  ///
  /// In en, this message translates to:
  /// **'Sign in with GitHub'**
  String get signInWithGitHub;

  /// No description provided for @gitHubToken.
  ///
  /// In en, this message translates to:
  /// **'GitHub Personal Access Token'**
  String get gitHubToken;

  /// No description provided for @gitHubTokenHint.
  ///
  /// In en, this message translates to:
  /// **'Paste GitHub Personal Access Token (classic or fine-grained with repo scope)'**
  String get gitHubTokenHint;

  /// No description provided for @connectGitHubDesc.
  ///
  /// In en, this message translates to:
  /// **'Log in to browse your repositories, clone projects, and trigger automated cloud builds.'**
  String get connectGitHubDesc;

  /// No description provided for @cloneAndOpen.
  ///
  /// In en, this message translates to:
  /// **'Clone & Open'**
  String get cloneAndOpen;

  /// No description provided for @cloningRepository.
  ///
  /// In en, this message translates to:
  /// **'Cloning repository...'**
  String get cloningRepository;

  /// No description provided for @repoClonedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Repository cloned successfully to {path}'**
  String repoClonedSuccess(String path);

  /// No description provided for @cloneFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to clone repository. Check connection or token permissions.'**
  String get cloneFailed;

  /// No description provided for @cloudBuildApk.
  ///
  /// In en, this message translates to:
  /// **'Release & Cloud Build APK'**
  String get cloudBuildApk;

  /// No description provided for @cloudBuildApkDesc.
  ///
  /// In en, this message translates to:
  /// **'Tag this version, push changes, and trigger GitHub Actions to build an APK and publish a release.'**
  String get cloudBuildApkDesc;

  /// No description provided for @releaseTagName.
  ///
  /// In en, this message translates to:
  /// **'Release Tag'**
  String get releaseTagName;

  /// No description provided for @releaseTagNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. v1.0.0'**
  String get releaseTagNameHint;

  /// No description provided for @releaseCommitMsg.
  ///
  /// In en, this message translates to:
  /// **'Commit Message'**
  String get releaseCommitMsg;

  /// No description provided for @releaseCommitMsgHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. chore: prepare release v1.0.0'**
  String get releaseCommitMsgHint;

  /// No description provided for @releaseNotes.
  ///
  /// In en, this message translates to:
  /// **'Release Notes / What\'s New'**
  String get releaseNotes;

  /// No description provided for @releaseNotesHint.
  ///
  /// In en, this message translates to:
  /// **'Describe what was added, fixed or improved...'**
  String get releaseNotesHint;

  /// No description provided for @publishReleaseBtn.
  ///
  /// In en, this message translates to:
  /// **'Publish Release & Build APK'**
  String get publishReleaseBtn;

  /// No description provided for @releasingAndPushing.
  ///
  /// In en, this message translates to:
  /// **'Creating release tag & pushing to GitHub Actions...'**
  String get releasingAndPushing;

  /// No description provided for @releaseTriggeredSuccess.
  ///
  /// In en, this message translates to:
  /// **'Release {tag} created and pushed! Cloud APK build started on GitHub Actions.'**
  String releaseTriggeredSuccess(String tag);

  /// No description provided for @releaseTriggerFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to push release: {error}'**
  String releaseTriggerFailed(String error);

  /// No description provided for @setupCiCdWorkflow.
  ///
  /// In en, this message translates to:
  /// **'Add Cloud Build CI/CD Workflow'**
  String get setupCiCdWorkflow;

  /// No description provided for @setupCiCdWorkflowSuccess.
  ///
  /// In en, this message translates to:
  /// **'GitHub Actions APK workflow added (.github/workflows/build-apk.yml)!'**
  String get setupCiCdWorkflowSuccess;

  /// No description provided for @sessionsTitle.
  ///
  /// In en, this message translates to:
  /// **'SESSIONS'**
  String get sessionsTitle;

  /// No description provided for @sessionRunning.
  ///
  /// In en, this message translates to:
  /// **'Running'**
  String get sessionRunning;

  /// No description provided for @sessionExited.
  ///
  /// In en, this message translates to:
  /// **'Exited'**
  String get sessionExited;

  /// No description provided for @newSession.
  ///
  /// In en, this message translates to:
  /// **'New Session'**
  String get newSession;

  /// No description provided for @terminalMenu.
  ///
  /// In en, this message translates to:
  /// **'Terminal Menu'**
  String get terminalMenu;

  /// No description provided for @splitScreen.
  ///
  /// In en, this message translates to:
  /// **'Split Screen'**
  String get splitScreen;

  /// No description provided for @mergeScreen.
  ///
  /// In en, this message translates to:
  /// **'Merge Screen'**
  String get mergeScreen;

  /// No description provided for @keepScreenOn.
  ///
  /// In en, this message translates to:
  /// **'Keep Screen On (Wakelock)'**
  String get keepScreenOn;

  /// No description provided for @keepScreenOnActive.
  ///
  /// In en, this message translates to:
  /// **'Keep Screen On (Active)'**
  String get keepScreenOnActive;

  /// No description provided for @interruptProcess.
  ///
  /// In en, this message translates to:
  /// **'Interrupt (Ctrl+C)'**
  String get interruptProcess;

  /// No description provided for @selectTextInTerminal.
  ///
  /// In en, this message translates to:
  /// **'Select Text in Terminal'**
  String get selectTextInTerminal;

  /// No description provided for @closeSelection.
  ///
  /// In en, this message translates to:
  /// **'Close ✕'**
  String get closeSelection;

  /// No description provided for @keypadKb.
  ///
  /// In en, this message translates to:
  /// **'KB'**
  String get keypadKb;

  /// No description provided for @keypadMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get keypadMore;

  /// No description provided for @installApk.
  ///
  /// In en, this message translates to:
  /// **'Install APK'**
  String get installApk;

  /// No description provided for @projectSync.
  ///
  /// In en, this message translates to:
  /// **'Project Sync'**
  String get projectSync;

  /// No description provided for @projectSynced.
  ///
  /// In en, this message translates to:
  /// **'Project Synced'**
  String get projectSynced;

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync Failed'**
  String get syncFailed;

  /// No description provided for @syncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing...'**
  String get syncing;

  /// No description provided for @shareProjectSyncLogs.
  ///
  /// In en, this message translates to:
  /// **'Quantum IDE - Project sync log'**
  String get shareProjectSyncLogs;

  /// No description provided for @files.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get files;

  /// No description provided for @editor.
  ///
  /// In en, this message translates to:
  /// **'Editor'**
  String get editor;

  /// No description provided for @closeOthers.
  ///
  /// In en, this message translates to:
  /// **'Close Others'**
  String get closeOthers;

  /// No description provided for @closeToRight.
  ///
  /// In en, this message translates to:
  /// **'Close to the Right'**
  String get closeToRight;

  /// No description provided for @copyPath.
  ///
  /// In en, this message translates to:
  /// **'Copy Path'**
  String get copyPath;

  /// No description provided for @insert.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get insert;

  /// No description provided for @addCustomMcp.
  ///
  /// In en, this message translates to:
  /// **'Add Custom MCP'**
  String get addCustomMcp;

  /// No description provided for @unifiedThemeTitle.
  ///
  /// In en, this message translates to:
  /// **'Unified Theme (Terminal + Editor + IDE)'**
  String get unifiedThemeTitle;

  /// No description provided for @unifiedThemeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Apply terminal palette colors to editor & app UI'**
  String get unifiedThemeSubtitle;

  /// No description provided for @palettesAndPresets.
  ///
  /// In en, this message translates to:
  /// **'Palettes, Background & Presets (Conduit)'**
  String get palettesAndPresets;

  /// No description provided for @codeCrafterEngine.
  ///
  /// In en, this message translates to:
  /// **'Flutter CodeCrafter Engine'**
  String get codeCrafterEngine;

  /// No description provided for @codeCrafterEngineSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use flutter_code_crafter editor widget (LSP, folding, breakpoints, AI)'**
  String get codeCrafterEngineSubtitle;

  /// No description provided for @thinkingAgent.
  ///
  /// In en, this message translates to:
  /// **'Agent Thoughts'**
  String get thinkingAgent;

  /// No description provided for @thinkingNow.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get thinkingNow;

  /// No description provided for @generatingResponse.
  ///
  /// In en, this message translates to:
  /// **'Generating response…'**
  String get generatingResponse;

  /// No description provided for @runningAgentStep.
  ///
  /// In en, this message translates to:
  /// **'Running agent step…'**
  String get runningAgentStep;

  /// No description provided for @exploredLabel.
  ///
  /// In en, this message translates to:
  /// **'Explored'**
  String get exploredLabel;

  /// No description provided for @acceptFile.
  ///
  /// In en, this message translates to:
  /// **'Accept File'**
  String get acceptFile;

  /// No description provided for @revertFile.
  ///
  /// In en, this message translates to:
  /// **'Revert File'**
  String get revertFile;

  /// No description provided for @conduitPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Preview: {label}'**
  String conduitPreviewTitle(String label);

  /// No description provided for @conduitTabTerminal.
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get conduitTabTerminal;

  /// No description provided for @conduitTabCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get conduitTabCode;

  /// No description provided for @conduitTabApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get conduitTabApp;

  /// No description provided for @conduitAppearanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Terminal Appearance (Conduit)'**
  String get conduitAppearanceTitle;

  /// No description provided for @conduitAppearanceSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose background palette, font, and text size. Two-finger pinch zoom is also supported.'**
  String get conduitAppearanceSubtitle;

  /// No description provided for @conduitQuickPresets.
  ///
  /// In en, this message translates to:
  /// **'Quick Presets (1 click)'**
  String get conduitQuickPresets;

  /// No description provided for @conduitFontSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Font Size: {size}'**
  String conduitFontSizeLabel(String size);

  /// No description provided for @conduitFontLabel.
  ///
  /// In en, this message translates to:
  /// **'Font'**
  String get conduitFontLabel;

  /// No description provided for @conduitHardwareKeyboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Hardware Keyboard (hide on-screen)'**
  String get conduitHardwareKeyboardTitle;

  /// No description provided for @conduitHardwareKeyboardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For USB / Bluetooth keyboards: don\'t raise Android virtual keyboard on tap'**
  String get conduitHardwareKeyboardSubtitle;

  /// No description provided for @conduitPaletteAndBg.
  ///
  /// In en, this message translates to:
  /// **'Terminal Palette & Background ({count})'**
  String conduitPaletteAndBg(int count);

  /// No description provided for @keyboardSoundAndHaptic.
  ///
  /// In en, this message translates to:
  /// **'Sound & Haptics'**
  String get keyboardSoundAndHaptic;

  /// No description provided for @keyboardHapticTitle.
  ///
  /// In en, this message translates to:
  /// **'Haptic Feedback'**
  String get keyboardHapticTitle;

  /// No description provided for @keyboardHapticSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Micro-vibration on every key press'**
  String get keyboardHapticSubtitle;

  /// No description provided for @keyboardSwitchProfileHeader.
  ///
  /// In en, this message translates to:
  /// **'KEYBOARD SWITCH PROFILE'**
  String get keyboardSwitchProfileHeader;

  /// No description provided for @keyboardSwitchOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get keyboardSwitchOffTitle;

  /// No description provided for @keyboardSwitchOffDesc.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get keyboardSwitchOffDesc;

  /// No description provided for @keyboardSwitchCherryDesc.
  ///
  /// In en, this message translates to:
  /// **'Crisp click and tactile snap'**
  String get keyboardSwitchCherryDesc;

  /// No description provided for @keyboardSwitchPandaDesc.
  ///
  /// In en, this message translates to:
  /// **'Deep tactile thock'**
  String get keyboardSwitchPandaDesc;

  /// No description provided for @keyboardSwitchLinearDesc.
  ///
  /// In en, this message translates to:
  /// **'Soft and quiet keystroke'**
  String get keyboardSwitchLinearDesc;

  /// No description provided for @keyboardDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get keyboardDone;

  /// No description provided for @networkInspectorTitle.
  ///
  /// In en, this message translates to:
  /// **'Network Inspector'**
  String get networkInspectorTitle;

  /// No description provided for @networkClearRequests.
  ///
  /// In en, this message translates to:
  /// **'Clear requests'**
  String get networkClearRequests;

  /// No description provided for @networkHistoryCleared.
  ///
  /// In en, this message translates to:
  /// **'Network history cleared'**
  String get networkHistoryCleared;

  /// No description provided for @networkSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by URL or path...'**
  String get networkSearchHint;

  /// No description provided for @networkNoRequests.
  ///
  /// In en, this message translates to:
  /// **'No recorded HTTP requests'**
  String get networkNoRequests;

  /// No description provided for @networkNoRequestsHint.
  ///
  /// In en, this message translates to:
  /// **'Requests made via the HTTP client will appear here'**
  String get networkNoRequestsHint;

  /// No description provided for @networkCurlCopied.
  ///
  /// In en, this message translates to:
  /// **'cURL command copied to clipboard'**
  String get networkCurlCopied;

  /// No description provided for @networkOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get networkOverview;

  /// No description provided for @networkStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get networkStatusLabel;

  /// No description provided for @networkDurationLabel.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get networkDurationLabel;

  /// No description provided for @networkTimestampLabel.
  ///
  /// In en, this message translates to:
  /// **'Timestamp'**
  String get networkTimestampLabel;

  /// No description provided for @networkErrorLabel.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get networkErrorLabel;

  /// No description provided for @networkRequestHeaders.
  ///
  /// In en, this message translates to:
  /// **'Request Headers'**
  String get networkRequestHeaders;

  /// No description provided for @networkRequestBody.
  ///
  /// In en, this message translates to:
  /// **'Request Body'**
  String get networkRequestBody;

  /// No description provided for @networkResponseHeaders.
  ///
  /// In en, this message translates to:
  /// **'Response Headers'**
  String get networkResponseHeaders;

  /// No description provided for @networkResponseBody.
  ///
  /// In en, this message translates to:
  /// **'Response Body'**
  String get networkResponseBody;

  /// No description provided for @networkNoBody.
  ///
  /// In en, this message translates to:
  /// **'No body'**
  String get networkNoBody;

  /// No description provided for @networkEmpty.
  ///
  /// In en, this message translates to:
  /// **'Empty'**
  String get networkEmpty;

  /// No description provided for @adbUsbCheckDone.
  ///
  /// In en, this message translates to:
  /// **'USB check complete'**
  String get adbUsbCheckDone;

  /// No description provided for @adbNoUsbDevices.
  ///
  /// In en, this message translates to:
  /// **'No physical USB devices found. Check your Type-C cable and enable OTG in settings.'**
  String get adbNoUsbDevices;

  /// No description provided for @adbUsbDebuggingDisabled.
  ///
  /// In en, this message translates to:
  /// **'Phone connected via USB, but USB Debugging is disabled on the target device (charging/MTP mode only).'**
  String get adbUsbDebuggingDisabled;

  /// No description provided for @adbUsbConfirmPermission.
  ///
  /// In en, this message translates to:
  /// **'Approve the Android \'Allow USB device access\' dialog and tap \'Connect USB\' again.'**
  String get adbUsbConfirmPermission;

  /// No description provided for @adbUsbOtgActive.
  ///
  /// In en, this message translates to:
  /// **'USB-OTG bridge active! Confirm debugging (RSA key) on the second phone\'s screen.'**
  String get adbUsbOtgActive;

  /// No description provided for @adbUsbOtgError.
  ///
  /// In en, this message translates to:
  /// **'USB OTG error: {error}'**
  String adbUsbOtgError(String error);

  /// No description provided for @adbProtocolFault.
  ///
  /// In en, this message translates to:
  /// **'ADB protocol fault:\n1. Disable VPN on your phone (VPN intercepts local Wi-Fi traffic).\n2. For Android 11+, run \'2. Pair by code\' first (6-digit code).\n3. ADB server was restarted automatically.'**
  String get adbProtocolFault;

  /// No description provided for @adbConnectFailedDetail.
  ///
  /// In en, this message translates to:
  /// **'Failed to connect to {target}:\n1. Disable VPN.\n2. Ensure both phones are on the same Wi-Fi network.\n3. Ensure Wireless Debugging is active and the screen is on.'**
  String adbConnectFailedDetail(String target);

  /// No description provided for @adbOutdatedNoPair.
  ///
  /// In en, this message translates to:
  /// **'Outdated ADB installed (lacks \'pair\' command for Android 11+). Update ADB using the button below.'**
  String get adbOutdatedNoPair;

  /// No description provided for @adbUpgradeSuccess.
  ///
  /// In en, this message translates to:
  /// **'✅ ADB updated to modern version:\n{version}'**
  String adbUpgradeSuccess(String version);

  /// No description provided for @adbUpgradeError.
  ///
  /// In en, this message translates to:
  /// **'ADB update error: {error}'**
  String adbUpgradeError(String error);

  /// No description provided for @adbEnterIpPort.
  ///
  /// In en, this message translates to:
  /// **'Enter IP and port (e.g. 192.168.1.15:5555)'**
  String get adbEnterIpPort;

  /// No description provided for @adbWifiTimeout.
  ///
  /// In en, this message translates to:
  /// **'Connection timeout to {target}. Check IP, main Wi-Fi debugging port, and AP Isolation.'**
  String adbWifiTimeout(String target);

  /// No description provided for @adbResponsePrefix.
  ///
  /// In en, this message translates to:
  /// **'ADB response: {res}'**
  String adbResponsePrefix(String res);

  /// No description provided for @adbEnterIpPortAndCode.
  ///
  /// In en, this message translates to:
  /// **'Enter IP:port and 6-digit pairing code'**
  String get adbEnterIpPortAndCode;

  /// No description provided for @adbPairedSuccess.
  ///
  /// In en, this message translates to:
  /// **'✅ Device paired! Switch mode to \'Direct Connect\' and enter the main Wireless Debugging port.'**
  String get adbPairedSuccess;

  /// No description provided for @adbPairTimeout.
  ///
  /// In en, this message translates to:
  /// **'No response from {target} while pairing. Keep the 6-digit code dialog open and disable AP Isolation.'**
  String adbPairTimeout(String target);

  /// No description provided for @adbReconnectDone.
  ///
  /// In en, this message translates to:
  /// **'Reset and reconnected {id}'**
  String adbReconnectDone(String id);

  /// No description provided for @adbServerRestarted.
  ///
  /// In en, this message translates to:
  /// **'ADB server restarted successfully'**
  String get adbServerRestarted;

  /// No description provided for @adbNoTargetDevice.
  ///
  /// In en, this message translates to:
  /// **'No target device selected or connected'**
  String get adbNoTargetDevice;

  /// No description provided for @adbXiaomiRestricted.
  ///
  /// In en, this message translates to:
  /// **'Xiaomi error: enable \'Install via USB\' in Developer Options on the target phone.'**
  String get adbXiaomiRestricted;

  /// No description provided for @adbHostInstallAndroidOnly.
  ///
  /// In en, this message translates to:
  /// **'Local APK installation is only supported on Android'**
  String get adbHostInstallAndroidOnly;

  /// No description provided for @adbHostInstallLaunched.
  ///
  /// In en, this message translates to:
  /// **'Android system installer launched for {path}'**
  String adbHostInstallLaunched(String path);

  /// No description provided for @adbEnvChecked.
  ///
  /// In en, this message translates to:
  /// **'✅ ADB verified and ready:\n{version}'**
  String adbEnvChecked(String version);

  /// No description provided for @devtoolsMatchesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} matches'**
  String devtoolsMatchesCount(int count);

  /// No description provided for @devtoolsMatchesFound.
  ///
  /// In en, this message translates to:
  /// **'Matches found:'**
  String get devtoolsMatchesFound;

  /// No description provided for @devtoolsCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied!'**
  String get devtoolsCopied;

  /// No description provided for @devtoolsJsonFormatted.
  ///
  /// In en, this message translates to:
  /// **'✅ Valid JSON formatted successfully'**
  String get devtoolsJsonFormatted;

  /// No description provided for @devtoolsJsonMinified.
  ///
  /// In en, this message translates to:
  /// **'⚡ JSON minified to a single line'**
  String get devtoolsJsonMinified;

  /// No description provided for @devtoolsJsonSyntaxError.
  ///
  /// In en, this message translates to:
  /// **'❌ JSON syntax error: {error}'**
  String devtoolsJsonSyntaxError(String error);

  /// No description provided for @devtoolsJwtInvalidFormat.
  ///
  /// In en, this message translates to:
  /// **'Invalid JWT format (expected 3 dot-separated parts).'**
  String get devtoolsJwtInvalidFormat;

  /// No description provided for @devtoolsJwtDecodeError.
  ///
  /// In en, this message translates to:
  /// **'Token decode error: {error}'**
  String devtoolsJwtDecodeError(String error);

  /// No description provided for @devtoolsJwtPasteHint.
  ///
  /// In en, this message translates to:
  /// **'Paste JWT Token'**
  String get devtoolsJwtPasteHint;

  /// No description provided for @devtoolsJwtExpired.
  ///
  /// In en, this message translates to:
  /// **'Token EXPIRED: {date}'**
  String devtoolsJwtExpired(String date);

  /// No description provided for @devtoolsJwtActiveUntil.
  ///
  /// In en, this message translates to:
  /// **'Token ACTIVE until: {date}'**
  String devtoolsJwtActiveUntil(String date);

  /// No description provided for @devtoolsSourceText.
  ///
  /// In en, this message translates to:
  /// **'Source text'**
  String get devtoolsSourceText;

  /// No description provided for @serversAndRun.
  ///
  /// In en, this message translates to:
  /// **'Servers & Run'**
  String get serversAndRun;

  /// No description provided for @sftpEnterHost.
  ///
  /// In en, this message translates to:
  /// **'Enter server address (Host / IP)'**
  String get sftpEnterHost;

  /// No description provided for @sftpConnectError.
  ///
  /// In en, this message translates to:
  /// **'SSH/SFTP connection error: {error}'**
  String sftpConnectError(String error);

  /// No description provided for @sftpNavigateError.
  ///
  /// In en, this message translates to:
  /// **'Navigation error: {error}'**
  String sftpNavigateError(String error);

  /// No description provided for @sftpDisconnect.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get sftpDisconnect;

  /// No description provided for @sftpConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'SFTP Connection'**
  String get sftpConnectTitle;

  /// No description provided for @sftpConnectSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Remote server file management'**
  String get sftpConnectSubtitle;

  /// No description provided for @sftpConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting...'**
  String get sftpConnecting;

  /// No description provided for @sftpConnectButton.
  ///
  /// In en, this message translates to:
  /// **'Connect to Server'**
  String get sftpConnectButton;

  /// No description provided for @sftpFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get sftpFolder;

  /// No description provided for @sftpFileInfo.
  ///
  /// In en, this message translates to:
  /// **'File: {name} ({size})'**
  String sftpFileInfo(String name, String size);

  /// No description provided for @commandPalette.
  ///
  /// In en, this message translates to:
  /// **'Command Palette'**
  String get commandPalette;

  /// No description provided for @formatCode.
  ///
  /// In en, this message translates to:
  /// **'Format Code'**
  String get formatCode;

  /// No description provided for @zenMode.
  ///
  /// In en, this message translates to:
  /// **'Zen Mode'**
  String get zenMode;

  /// No description provided for @exitZenMode.
  ///
  /// In en, this message translates to:
  /// **'Exit Zen'**
  String get exitZenMode;

  /// No description provided for @editorCodeMode.
  ///
  /// In en, this message translates to:
  /// **'Editor Mode (Code)'**
  String get editorCodeMode;

  /// No description provided for @markdownPreview.
  ///
  /// In en, this message translates to:
  /// **'Markdown Preview'**
  String get markdownPreview;

  /// No description provided for @aiChatAgent.
  ///
  /// In en, this message translates to:
  /// **'AI Chat Agent'**
  String get aiChatAgent;

  /// No description provided for @saveCloseGoHome.
  ///
  /// In en, this message translates to:
  /// **'Save, close project and go home'**
  String get saveCloseGoHome;

  /// No description provided for @screenAndUsb.
  ///
  /// In en, this message translates to:
  /// **'Screen & USB'**
  String get screenAndUsb;

  /// No description provided for @nextGenIdeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Next-generation development environment'**
  String get nextGenIdeSubtitle;

  /// No description provided for @systemMonitoring.
  ///
  /// In en, this message translates to:
  /// **'SYSTEM MONITORING'**
  String get systemMonitoring;

  /// No description provided for @recentProjectsHeader.
  ///
  /// In en, this message translates to:
  /// **'RECENT PROJECTS'**
  String get recentProjectsHeader;

  /// No description provided for @noRecentProjects.
  ///
  /// In en, this message translates to:
  /// **'No recent projects'**
  String get noRecentProjects;

  /// No description provided for @gitStatusHeader.
  ///
  /// In en, this message translates to:
  /// **'GIT STATUS'**
  String get gitStatusHeader;

  /// No description provided for @branchLabel.
  ///
  /// In en, this message translates to:
  /// **'Branch: {branch}'**
  String branchLabel(String branch);

  /// No description provided for @changedFilesCount.
  ///
  /// In en, this message translates to:
  /// **'Changed files: {count}'**
  String changedFilesCount(int count);

  /// No description provided for @pathCopied.
  ///
  /// In en, this message translates to:
  /// **'Path copied: {name}'**
  String pathCopied(String name);

  /// No description provided for @quickSnippets.
  ///
  /// In en, this message translates to:
  /// **'Quick Code Snippets'**
  String get quickSnippets;

  /// No description provided for @goToLineRange.
  ///
  /// In en, this message translates to:
  /// **'Go to line (1–{total})'**
  String goToLineRange(int total);

  /// No description provided for @lineNumberHint.
  ///
  /// In en, this message translates to:
  /// **'Line number...'**
  String get lineNumberHint;

  /// No description provided for @goToAction.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get goToAction;

  /// No description provided for @cursorLeft.
  ///
  /// In en, this message translates to:
  /// **'Cursor left'**
  String get cursorLeft;

  /// No description provided for @cursorRight.
  ///
  /// In en, this message translates to:
  /// **'Cursor right'**
  String get cursorRight;

  /// No description provided for @findInFileShortcut.
  ///
  /// In en, this message translates to:
  /// **'Find in file (Ctrl+F)'**
  String get findInFileShortcut;

  /// No description provided for @colorPickerTooltip.
  ///
  /// In en, this message translates to:
  /// **'Color Picker'**
  String get colorPickerTooltip;

  /// No description provided for @keyboardSoundTooltip.
  ///
  /// In en, this message translates to:
  /// **'Keyboard Sound (ASMR)'**
  String get keyboardSoundTooltip;

  /// No description provided for @cleanBuildCache.
  ///
  /// In en, this message translates to:
  /// **'Clean Build Cache'**
  String get cleanBuildCache;

  /// No description provided for @buildCacheAlreadyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Build cache is already empty'**
  String get buildCacheAlreadyEmpty;

  /// No description provided for @cleanBuildCacheTitle.
  ///
  /// In en, this message translates to:
  /// **'Clean build cache?'**
  String get cleanBuildCacheTitle;

  /// No description provided for @cleanBuildCacheConfirm.
  ///
  /// In en, this message translates to:
  /// **'Only temporary folders (build, .dart_tool, android/.gradle, android/app/build) will be deleted.\n\nSpace to free: {size}\nProject source code will not be affected.'**
  String cleanBuildCacheConfirm(String size);

  /// No description provided for @cleanBuildCacheDone.
  ///
  /// In en, this message translates to:
  /// **'Build cache cleaned ({size})'**
  String cleanBuildCacheDone(String size);

  /// No description provided for @downloadFromGitMenu.
  ///
  /// In en, this message translates to:
  /// **'Download from Git (file/folder)'**
  String get downloadFromGitMenu;

  /// No description provided for @insertAction.
  ///
  /// In en, this message translates to:
  /// **'Insert'**
  String get insertAction;

  /// No description provided for @minimizeWindow.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get minimizeWindow;

  /// No description provided for @restoreWindow.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreWindow;

  /// No description provided for @fullscreenWindow.
  ///
  /// In en, this message translates to:
  /// **'Fullscreen'**
  String get fullscreenWindow;

  /// No description provided for @previewScreenMode.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get previewScreenMode;

  /// No description provided for @previewPhoneMode.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get previewPhoneMode;

  /// No description provided for @previewTabletMode.
  ///
  /// In en, this message translates to:
  /// **'Tablet'**
  String get previewTabletMode;

  /// No description provided for @previewRotate.
  ///
  /// In en, this message translates to:
  /// **'Rotate'**
  String get previewRotate;

  /// No description provided for @previewAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get previewAuto;

  /// No description provided for @wakelockEnabledMsg.
  ///
  /// In en, this message translates to:
  /// **'Wake lock active (screen stays on during builds/commands)'**
  String get wakelockEnabledMsg;

  /// No description provided for @wakelockDisabledMsg.
  ///
  /// In en, this message translates to:
  /// **'Wake lock disabled'**
  String get wakelockDisabledMsg;

  /// No description provided for @terminalAppearanceTooltip.
  ///
  /// In en, this message translates to:
  /// **'Background, palette and font'**
  String get terminalAppearanceTooltip;

  /// No description provided for @terminalHubTooltip.
  ///
  /// In en, this message translates to:
  /// **'Quantum Terminal Hub (AI, Paths, Processes)'**
  String get terminalHubTooltip;

  /// No description provided for @selectedCharsCount.
  ///
  /// In en, this message translates to:
  /// **'Selected chars: {count}'**
  String selectedCharsCount(int count);

  /// No description provided for @selectTextHint.
  ///
  /// In en, this message translates to:
  /// **'Select text directly in terminal (long press or drag)'**
  String get selectTextHint;

  /// No description provided for @emptyTerminalOutput.
  ///
  /// In en, this message translates to:
  /// **'(Empty terminal output)'**
  String get emptyTerminalOutput;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterErrors.
  ///
  /// In en, this message translates to:
  /// **'Errors'**
  String get filterErrors;

  /// No description provided for @filterWarnings.
  ///
  /// In en, this message translates to:
  /// **'Warnings'**
  String get filterWarnings;

  /// No description provided for @filterInfo.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get filterInfo;

  /// No description provided for @errorCopied.
  ///
  /// In en, this message translates to:
  /// **'Error copied'**
  String get errorCopied;

  /// No description provided for @webStatic.
  ///
  /// In en, this message translates to:
  /// **'Web (Static)'**
  String get webStatic;

  /// No description provided for @autoReloadLabel.
  ///
  /// In en, this message translates to:
  /// **'Auto-Reload'**
  String get autoReloadLabel;

  /// No description provided for @browserLabel.
  ///
  /// In en, this message translates to:
  /// **'Browser'**
  String get browserLabel;

  /// No description provided for @apkNotBuiltYet.
  ///
  /// In en, this message translates to:
  /// **'APK is not built yet. Click Build APK first.'**
  String get apkNotBuiltYet;

  /// No description provided for @apkOutdatedTitle.
  ///
  /// In en, this message translates to:
  /// **'APK Outdated'**
  String get apkOutdatedTitle;

  /// No description provided for @apkOutdatedMessage.
  ///
  /// In en, this message translates to:
  /// **'Project files were modified since the last APK build ({fileName}).\n\nRebuilding is recommended. Install existing APK anyway?'**
  String apkOutdatedMessage(String fileName);

  /// No description provided for @installAnyway.
  ///
  /// In en, this message translates to:
  /// **'Install anyway'**
  String get installAnyway;

  /// No description provided for @installingApkWithoutAdb.
  ///
  /// In en, this message translates to:
  /// **'Installing {fileName} ({size})...'**
  String installingApkWithoutAdb(String fileName, String size);

  /// No description provided for @installStartedNatively.
  ///
  /// In en, this message translates to:
  /// **'Installation started natively ({method})'**
  String installStartedNatively(String method);

  /// No description provided for @installErrorMsg.
  ///
  /// In en, this message translates to:
  /// **'Installation error: {message}'**
  String installErrorMsg(String message);

  /// No description provided for @buildDoctorLabel.
  ///
  /// In en, this message translates to:
  /// **'Build Doctor'**
  String get buildDoctorLabel;

  /// No description provided for @acceleratorsLabel.
  ///
  /// In en, this message translates to:
  /// **'Accelerators'**
  String get acceleratorsLabel;

  /// No description provided for @selectBuildLabel.
  ///
  /// In en, this message translates to:
  /// **'Build Commands ▾'**
  String get selectBuildLabel;

  /// No description provided for @buildCommandsTitle.
  ///
  /// In en, this message translates to:
  /// **'Build Commands'**
  String get buildCommandsTitle;

  /// No description provided for @buildProfileTooltip.
  ///
  /// In en, this message translates to:
  /// **'Build profile'**
  String get buildProfileTooltip;

  /// No description provided for @buildProfileTurbo.
  ///
  /// In en, this message translates to:
  /// **'Turbo'**
  String get buildProfileTurbo;

  /// No description provided for @buildProfileSafe.
  ///
  /// In en, this message translates to:
  /// **'Safe'**
  String get buildProfileSafe;

  /// No description provided for @buildProfileTurboDesc.
  ///
  /// In en, this message translates to:
  /// **'Turbo (ccache+mold)'**
  String get buildProfileTurboDesc;

  /// No description provided for @buildProfileSafeDesc.
  ///
  /// In en, this message translates to:
  /// **'Safe (Anti-Crash)'**
  String get buildProfileSafeDesc;

  /// No description provided for @buildWebToApk.
  ///
  /// In en, this message translates to:
  /// **'Build APK (Web→APK)'**
  String get buildWebToApk;

  /// No description provided for @errorDiagnosticsCount.
  ///
  /// In en, this message translates to:
  /// **'Error diagnostics ({count})'**
  String errorDiagnosticsCount(int count);

  /// No description provided for @tipPrefix.
  ///
  /// In en, this message translates to:
  /// **'💡 Tip: {tip}'**
  String tipPrefix(String tip);

  /// No description provided for @sendTextToPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Send text to phone'**
  String get sendTextToPhoneTitle;

  /// No description provided for @enterTextToSendHint.
  ///
  /// In en, this message translates to:
  /// **'Enter text to send...'**
  String get enterTextToSendHint;

  /// No description provided for @sendAction.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get sendAction;

  /// No description provided for @noCompiledApksFound.
  ///
  /// In en, this message translates to:
  /// **'No compiled APK files found.\nBuild the project first using \"Build APK\" in the terminal.'**
  String get noCompiledApksFound;

  /// No description provided for @installApkOnPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Install APK on phone'**
  String get installApkOnPhoneTitle;

  /// No description provided for @selectApkToInstallViaAdb.
  ///
  /// In en, this message translates to:
  /// **'Select a file to install via USB/ADB:'**
  String get selectApkToInstallViaAdb;

  /// No description provided for @installingApkOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Installing {name} on {device}...'**
  String installingApkOnDevice(String name, String device);

  /// No description provided for @noLogcatEntriesForFilter.
  ///
  /// In en, this message translates to:
  /// **'No logcat entries for filter {level}'**
  String noLogcatEntriesForFilter(String level);

  /// No description provided for @logcatFetchError.
  ///
  /// In en, this message translates to:
  /// **'Error fetching logcat: {error}'**
  String logcatFetchError(String error);

  /// No description provided for @wifiAdbConnectTitle.
  ///
  /// In en, this message translates to:
  /// **'ADB Wi-Fi Connection'**
  String get wifiAdbConnectTitle;

  /// No description provided for @directConnection.
  ///
  /// In en, this message translates to:
  /// **'Direct connection'**
  String get directConnection;

  /// No description provided for @pairingAndroid11.
  ///
  /// In en, this message translates to:
  /// **'Pairing (Android 11+)'**
  String get pairingAndroid11;

  /// No description provided for @ipAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'IP address'**
  String get ipAddressLabel;

  /// No description provided for @pairingPortLabel.
  ///
  /// In en, this message translates to:
  /// **'Pairing port'**
  String get pairingPortLabel;

  /// No description provided for @portLabel.
  ///
  /// In en, this message translates to:
  /// **'Port'**
  String get portLabel;

  /// No description provided for @pairingCode6Digits.
  ///
  /// In en, this message translates to:
  /// **'Pairing code (6 digits)'**
  String get pairingCode6Digits;

  /// No description provided for @enterIpPortCodeError.
  ///
  /// In en, this message translates to:
  /// **'Enter IP, pairing port, and 6-digit code'**
  String get enterIpPortCodeError;

  /// No description provided for @enterIpPortError.
  ///
  /// In en, this message translates to:
  /// **'Enter IP address and port'**
  String get enterIpPortError;

  /// No description provided for @pairingInProgress.
  ///
  /// In en, this message translates to:
  /// **'Pairing...'**
  String get pairingInProgress;

  /// No description provided for @connectingToTarget.
  ///
  /// In en, this message translates to:
  /// **'Connecting to {target}...'**
  String connectingToTarget(String target);

  /// No description provided for @pairingNextStepHint.
  ///
  /// In en, this message translates to:
  /// **'{result}\nNow enter the main Wi-Fi debugging port and tap \"Connect\".'**
  String pairingNextStepHint(String result);

  /// No description provided for @pairAction.
  ///
  /// In en, this message translates to:
  /// **'Pair'**
  String get pairAction;

  /// No description provided for @connectAction.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connectAction;

  /// No description provided for @noDevicesConnected.
  ///
  /// In en, this message translates to:
  /// **'No devices connected'**
  String get noDevicesConnected;

  /// No description provided for @selectDevice.
  ///
  /// In en, this message translates to:
  /// **'Select device'**
  String get selectDevice;

  /// No description provided for @connectUsbOtgTooltip.
  ///
  /// In en, this message translates to:
  /// **'Connect USB (OTG cable)'**
  String get connectUsbOtgTooltip;

  /// No description provided for @connectWifiTooltip.
  ///
  /// In en, this message translates to:
  /// **'Connect via Wi-Fi'**
  String get connectWifiTooltip;

  /// No description provided for @installBuiltApkTooltip.
  ///
  /// In en, this message translates to:
  /// **'Install built APK on phone'**
  String get installBuiltApkTooltip;

  /// No description provided for @fixAdbTooltip.
  ///
  /// In en, this message translates to:
  /// **'Fix and check ADB'**
  String get fixAdbTooltip;

  /// No description provided for @refreshDevicesTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh device list'**
  String get refreshDevicesTooltip;

  /// No description provided for @connectPhoneInstructionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect your phone via USB or Wi-Fi'**
  String get connectPhoneInstructionsTitle;

  /// No description provided for @connectPhoneInstructionsBody.
  ///
  /// In en, this message translates to:
  /// **'To mirror the screen, send taps, and install APKs on a second phone:\n\n1. Connect phones with a Type-C (OTG) cable.\n2. Confirm the Android prompt \"Allow access to USB device\".\n3. Enable \"USB debugging\" in Developer Options on the target phone.\n4. Or connect over the same Wi-Fi network.'**
  String get connectPhoneInstructionsBody;

  /// No description provided for @connectViaUsbOtg.
  ///
  /// In en, this message translates to:
  /// **'Connect via USB (OTG)'**
  String get connectViaUsbOtg;

  /// No description provided for @viaWifiAction.
  ///
  /// In en, this message translates to:
  /// **'Via Wi-Fi'**
  String get viaWifiAction;

  /// No description provided for @rsaConfirmationRequired.
  ///
  /// In en, this message translates to:
  /// **'RSA key confirmation required'**
  String get rsaConfirmationRequired;

  /// No description provided for @rsaConfirmationInstructions.
  ///
  /// In en, this message translates to:
  /// **'Unlock the second phone\'s screen.\nIn the Android prompt, check \"Always allow from this computer\" and tap OK.'**
  String get rsaConfirmationInstructions;

  /// No description provided for @checkStatusAction.
  ///
  /// In en, this message translates to:
  /// **'Check status'**
  String get checkStatusAction;

  /// No description provided for @deviceOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Phone is Offline ({id})'**
  String deviceOfflineTitle(String id);

  /// No description provided for @deviceOfflineInstructions.
  ///
  /// In en, this message translates to:
  /// **'Reconnect the Type-C cable or tap Reconnect USB.'**
  String get deviceOfflineInstructions;

  /// No description provided for @reconnectUsbAction.
  ///
  /// In en, this message translates to:
  /// **'Reconnect USB'**
  String get reconnectUsbAction;

  /// No description provided for @capturingScreen.
  ///
  /// In en, this message translates to:
  /// **'Capturing screen {title}...'**
  String capturingScreen(String title);

  /// No description provided for @pauseStreamTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pause stream'**
  String get pauseStreamTooltip;

  /// No description provided for @resumeStreamTooltip.
  ///
  /// In en, this message translates to:
  /// **'Resume stream'**
  String get resumeStreamTooltip;

  /// No description provided for @takeScreenshotTooltip.
  ///
  /// In en, this message translates to:
  /// **'Save screenshot to project'**
  String get takeScreenshotTooltip;

  /// No description provided for @screenshotSaved.
  ///
  /// In en, this message translates to:
  /// **'Screenshot saved:\n{path}'**
  String screenshotSaved(String path);

  /// No description provided for @screenshotError.
  ///
  /// In en, this message translates to:
  /// **'Screenshot error: {error}'**
  String screenshotError(String error);

  /// No description provided for @refreshRateTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh rate'**
  String get refreshRateTooltip;

  /// No description provided for @fpsFast.
  ///
  /// In en, this message translates to:
  /// **'5 FPS (fast)'**
  String get fpsFast;

  /// No description provided for @fpsStandard.
  ///
  /// In en, this message translates to:
  /// **'2 FPS (standard)'**
  String get fpsStandard;

  /// No description provided for @fpsEco.
  ///
  /// In en, this message translates to:
  /// **'1 FPS (eco)'**
  String get fpsEco;

  /// No description provided for @navBackTooltip.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get navBackTooltip;

  /// No description provided for @navHomeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHomeTooltip;

  /// No description provided for @navRecentsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Recents'**
  String get navRecentsTooltip;

  /// No description provided for @navTextInputTooltip.
  ///
  /// In en, this message translates to:
  /// **'Text input'**
  String get navTextInputTooltip;

  /// No description provided for @navVolumeDownTooltip.
  ///
  /// In en, this message translates to:
  /// **'Volume -'**
  String get navVolumeDownTooltip;

  /// No description provided for @navVolumeUpTooltip.
  ///
  /// In en, this message translates to:
  /// **'Volume +'**
  String get navVolumeUpTooltip;

  /// No description provided for @navPowerTooltip.
  ///
  /// In en, this message translates to:
  /// **'Power (Screen On/Off)'**
  String get navPowerTooltip;

  /// No description provided for @logcatFilterHint.
  ///
  /// In en, this message translates to:
  /// **'Filter by text, tag, or PID...'**
  String get logcatFilterHint;

  /// No description provided for @logcatAllLevels.
  ///
  /// In en, this message translates to:
  /// **'All levels'**
  String get logcatAllLevels;

  /// No description provided for @logcatErrorsLevel.
  ///
  /// In en, this message translates to:
  /// **'Errors (E)'**
  String get logcatErrorsLevel;

  /// No description provided for @logcatWarningsLevel.
  ///
  /// In en, this message translates to:
  /// **'Warnings (W)'**
  String get logcatWarningsLevel;

  /// No description provided for @logcatInfoLevel.
  ///
  /// In en, this message translates to:
  /// **'Info (I)'**
  String get logcatInfoLevel;

  /// No description provided for @logcatDebugLevel.
  ///
  /// In en, this message translates to:
  /// **'Debug (D)'**
  String get logcatDebugLevel;

  /// No description provided for @stopLiveStreamTooltip.
  ///
  /// In en, this message translates to:
  /// **'Stop live stream'**
  String get stopLiveStreamTooltip;

  /// No description provided for @startLiveStreamTooltip.
  ///
  /// In en, this message translates to:
  /// **'Start live stream'**
  String get startLiveStreamTooltip;

  /// No description provided for @clearDeviceLogsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear device logs (adb logcat -c)'**
  String get clearDeviceLogsTooltip;

  /// No description provided for @copyAllLogsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Copy all logs'**
  String get copyAllLogsTooltip;

  /// No description provided for @logsCopiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Logs copied to clipboard'**
  String get logsCopiedToClipboard;

  /// No description provided for @waitingForNewLogs.
  ///
  /// In en, this message translates to:
  /// **'Waiting for new logs...'**
  String get waitingForNewLogs;

  /// No description provided for @logsEmptyTapPlay.
  ///
  /// In en, this message translates to:
  /// **'Logs are empty. Press Play to start.'**
  String get logsEmptyTapPlay;

  /// No description provided for @buildFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Build failed'**
  String get buildFailedTitle;

  /// No description provided for @buildSucceededTitle.
  ///
  /// In en, this message translates to:
  /// **'Build ready'**
  String get buildSucceededTitle;

  /// No description provided for @buildInProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Building…'**
  String get buildInProgressTitle;

  /// No description provided for @gradleQuietHeartbeat.
  ///
  /// In en, this message translates to:
  /// **'Gradle is working, no output for {seconds}s — normal for long stages'**
  String gradleQuietHeartbeat(int seconds);

  /// No description provided for @sizeInspectorLabel.
  ///
  /// In en, this message translates to:
  /// **'Size Inspector'**
  String get sizeInspectorLabel;

  /// No description provided for @workspaceDirNotSelected.
  ///
  /// In en, this message translates to:
  /// **'Workspace directory not selected'**
  String get workspaceDirNotSelected;

  /// No description provided for @selectValidKeystoreFile.
  ///
  /// In en, this message translates to:
  /// **'Select a valid keystore file (.jks)'**
  String get selectValidKeystoreFile;

  /// No description provided for @keyCopiedToAndroid.
  ///
  /// In en, this message translates to:
  /// **'✓ Key {fileName} copied to android/ and android/app/'**
  String keyCopiedToAndroid(String fileName);

  /// No description provided for @keyPropertiesCreated.
  ///
  /// In en, this message translates to:
  /// **'✓ Created android/key.properties with your passwords'**
  String get keyPropertiesCreated;

  /// No description provided for @projectReadyForReleaseApk.
  ///
  /// In en, this message translates to:
  /// **'✓ Project is ready for automatic Release APK builds!'**
  String get projectReadyForReleaseApk;

  /// No description provided for @keyConfiguredInProject.
  ///
  /// In en, this message translates to:
  /// **'✓ Key {fileName} configured in project!'**
  String keyConfiguredInProject(String fileName);

  /// No description provided for @keyConfigError.
  ///
  /// In en, this message translates to:
  /// **'Key configuration error: {error}'**
  String keyConfigError(String error);

  /// No description provided for @applyKeyToProjectButton.
  ///
  /// In en, this message translates to:
  /// **'Apply key to project (Configure key.properties)'**
  String get applyKeyToProjectButton;

  /// No description provided for @buildTargetDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Build Target & Resources'**
  String get buildTargetDialogTitle;

  /// No description provided for @projectLabel.
  ///
  /// In en, this message translates to:
  /// **'Project: {name}'**
  String projectLabel(String name);

  /// No description provided for @buildTargetDialogSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Configure target architecture and core optimization'**
  String get buildTargetDialogSubtitle;

  /// No description provided for @deviceHardwareResources.
  ///
  /// In en, this message translates to:
  /// **'Device Hardware Resources'**
  String get deviceHardwareResources;

  /// No description provided for @cpuCoresCount.
  ///
  /// In en, this message translates to:
  /// **'{count} CPU cores'**
  String cpuCoresCount(int count);

  /// No description provided for @memoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get memoryLabel;

  /// No description provided for @memoryFreeOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{free} MB free / {total} MB'**
  String memoryFreeOfTotal(int free, int total);

  /// No description provided for @gradleWorkersLabel.
  ///
  /// In en, this message translates to:
  /// **'Gradle Workers'**
  String get gradleWorkersLabel;

  /// No description provided for @workersOfCoresJvm.
  ///
  /// In en, this message translates to:
  /// **'{workers} of {cores} cores (JVM {heapMb}M)'**
  String workersOfCoresJvm(int workers, int cores, int heapMb);

  /// No description provided for @performanceProfileLabel.
  ///
  /// In en, this message translates to:
  /// **'Performance profile:'**
  String get performanceProfileLabel;

  /// No description provided for @build4xFaster.
  ///
  /// In en, this message translates to:
  /// **'4x faster build'**
  String get build4xFaster;

  /// No description provided for @workersCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} workers'**
  String workersCountLabel(int count);

  /// No description provided for @modeTurboMax.
  ///
  /// In en, this message translates to:
  /// **'Turbo (Max)'**
  String get modeTurboMax;

  /// No description provided for @modeAutoBalanced.
  ///
  /// In en, this message translates to:
  /// **'Auto (Balanced)'**
  String get modeAutoBalanced;

  /// No description provided for @modeEco2Cores.
  ///
  /// In en, this message translates to:
  /// **'Eco (2 cores)'**
  String get modeEco2Cores;

  /// No description provided for @targetArchAndFormat.
  ///
  /// In en, this message translates to:
  /// **'Target architecture and format:'**
  String get targetArchAndFormat;

  /// No description provided for @commandCopiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Command copied to clipboard'**
  String get commandCopiedToClipboard;

  /// No description provided for @startBuildButton.
  ///
  /// In en, this message translates to:
  /// **'Start Build'**
  String get startBuildButton;

  /// No description provided for @targetArm64D8Title.
  ///
  /// In en, this message translates to:
  /// **'APK ARM64 with D8 (Fast · no R8)'**
  String get targetArm64D8Title;

  /// No description provided for @targetArm64D8Desc.
  ///
  /// In en, this message translates to:
  /// **'Ultra-fast release APK build using pure D8 without R8 shrinking (2x faster, less RAM).'**
  String get targetArm64D8Desc;

  /// No description provided for @targetArm64D8Badge.
  ///
  /// In en, this message translates to:
  /// **'⚡ D8 Fast · 2.5 min'**
  String get targetArm64D8Badge;

  /// No description provided for @targetArm64R8Title.
  ///
  /// In en, this message translates to:
  /// **'APK ARM64 with R8 (64-bit · shrink)'**
  String get targetArm64R8Title;

  /// No description provided for @targetArm64R8Desc.
  ///
  /// In en, this message translates to:
  /// **'Release APK with full R8 code and resource shrinking for modern Android devices.'**
  String get targetArm64R8Desc;

  /// No description provided for @targetArm64R8Badge.
  ///
  /// In en, this message translates to:
  /// **'R8 Release · 4-8 min'**
  String get targetArm64R8Badge;

  /// No description provided for @targetAabD8Title.
  ///
  /// In en, this message translates to:
  /// **'AppBundle AAB with D8 (Fast · no R8)'**
  String get targetAabD8Title;

  /// No description provided for @targetAabD8Desc.
  ///
  /// In en, this message translates to:
  /// **'Fast AAB build for Google Play using pure D8 without waiting for R8 (2x faster).'**
  String get targetAabD8Desc;

  /// No description provided for @targetAabD8Badge.
  ///
  /// In en, this message translates to:
  /// **'⚡ Google Play D8 · 4 min'**
  String get targetAabD8Badge;

  /// No description provided for @targetAabR8Title.
  ///
  /// In en, this message translates to:
  /// **'AppBundle AAB with R8 (Google Play · shrink)'**
  String get targetAabR8Title;

  /// No description provided for @targetAabR8Desc.
  ///
  /// In en, this message translates to:
  /// **'Google Play Store bundle with full R8 shrinking and minification.'**
  String get targetAabR8Desc;

  /// No description provided for @targetArm32Title.
  ///
  /// In en, this message translates to:
  /// **'APK ARMv7 (32-bit)'**
  String get targetArm32Title;

  /// No description provided for @targetArm32Desc.
  ///
  /// In en, this message translates to:
  /// **'For older smartphones and 32-bit ARM devices.'**
  String get targetArm32Desc;

  /// No description provided for @targetX8664Desc.
  ///
  /// In en, this message translates to:
  /// **'For Android Studio emulators, Genymotion, and x86 tablets/PCs.'**
  String get targetX8664Desc;

  /// No description provided for @targetX8664Badge.
  ///
  /// In en, this message translates to:
  /// **'Emulators'**
  String get targetX8664Badge;

  /// No description provided for @targetSplitTitle.
  ///
  /// In en, this message translates to:
  /// **'Split APKs (all architectures)'**
  String get targetSplitTitle;

  /// No description provided for @targetSplitDesc.
  ///
  /// In en, this message translates to:
  /// **'Generates 3 separate APKs (arm64, armv7, x86_64) in the project root.'**
  String get targetSplitDesc;

  /// No description provided for @targetSplitBadge.
  ///
  /// In en, this message translates to:
  /// **'3 APK files'**
  String get targetSplitBadge;

  /// No description provided for @targetDebugDesc.
  ///
  /// In en, this message translates to:
  /// **'Debug build for quick testing with hot reload.'**
  String get targetDebugDesc;

  /// No description provided for @targetDebugBadge.
  ///
  /// In en, this message translates to:
  /// **'Debug'**
  String get targetDebugBadge;

  /// No description provided for @hubTabAiAssistant.
  ///
  /// In en, this message translates to:
  /// **'AI Assistant'**
  String get hubTabAiAssistant;

  /// No description provided for @hubTabInsertPath.
  ///
  /// In en, this message translates to:
  /// **'Insert Path'**
  String get hubTabInsertPath;

  /// No description provided for @hubTabHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get hubTabHistory;

  /// No description provided for @hubTabProcesses.
  ///
  /// In en, this message translates to:
  /// **'Processes'**
  String get hubTabProcesses;

  /// No description provided for @terminalErrorDetected.
  ///
  /// In en, this message translates to:
  /// **'Terminal error detected!'**
  String get terminalErrorDetected;

  /// No description provided for @analyzeWithAi.
  ///
  /// In en, this message translates to:
  /// **'Analyze with AI'**
  String get analyzeWithAi;

  /// No description provided for @naturalLangCmdGen.
  ///
  /// In en, this message translates to:
  /// **'Natural language command generator:'**
  String get naturalLangCmdGen;

  /// No description provided for @cmdGenHint.
  ///
  /// In en, this message translates to:
  /// **'e.g.: build apk for all architectures or clean cache...'**
  String get cmdGenHint;

  /// No description provided for @quickSmartScenarios.
  ///
  /// In en, this message translates to:
  /// **'Quick smart scenarios:'**
  String get quickSmartScenarios;

  /// No description provided for @searchProjectFilesHint.
  ///
  /// In en, this message translates to:
  /// **'Search project files...'**
  String get searchProjectFilesHint;

  /// No description provided for @insertIntoTerminal.
  ///
  /// In en, this message translates to:
  /// **'Insert into terminal'**
  String get insertIntoTerminal;

  /// No description provided for @editInMicro.
  ///
  /// In en, this message translates to:
  /// **'Edit in Micro'**
  String get editInMicro;

  /// No description provided for @searchCmdHistoryHint.
  ///
  /// In en, this message translates to:
  /// **'Search command history...'**
  String get searchCmdHistoryHint;

  /// No description provided for @executeCmd.
  ///
  /// In en, this message translates to:
  /// **'Execute'**
  String get executeCmd;

  /// No description provided for @emergencyKillBgTasks.
  ///
  /// In en, this message translates to:
  /// **'Emergency kill background tasks:'**
  String get emergencyKillBgTasks;

  /// No description provided for @killGradleDaemons.
  ///
  /// In en, this message translates to:
  /// **'Kill Gradle daemons'**
  String get killGradleDaemons;

  /// No description provided for @killGradleDaemonsDesc.
  ///
  /// In en, this message translates to:
  /// **'Frees 1.5–3 GB RAM from stuck Gradle Daemons'**
  String get killGradleDaemonsDesc;

  /// No description provided for @killNodeProcesses.
  ///
  /// In en, this message translates to:
  /// **'Kill Node.js processes'**
  String get killNodeProcesses;

  /// No description provided for @killNodeProcessesDesc.
  ///
  /// In en, this message translates to:
  /// **'Kills stuck local servers and background scripts'**
  String get killNodeProcessesDesc;

  /// No description provided for @cleanRamAndDiskCache.
  ///
  /// In en, this message translates to:
  /// **'Clean RAM & disk cache'**
  String get cleanRamAndDiskCache;

  /// No description provided for @cleanRamAndDiskCacheDesc.
  ///
  /// In en, this message translates to:
  /// **'Runs sync, drop_caches and apt-get clean'**
  String get cleanRamAndDiskCacheDesc;

  /// No description provided for @interactiveTuiTools.
  ///
  /// In en, this message translates to:
  /// **'Interactive TUI tools:'**
  String get interactiveTuiTools;

  /// No description provided for @touchEditor.
  ///
  /// In en, this message translates to:
  /// **'Touch editor'**
  String get touchEditor;

  /// No description provided for @cpuMonitor.
  ///
  /// In en, this message translates to:
  /// **'CPU monitor'**
  String get cpuMonitor;

  /// No description provided for @buildApkArm64Chip.
  ///
  /// In en, this message translates to:
  /// **'Build APK ARM64 ⚡ (64-bit)'**
  String get buildApkArm64Chip;

  /// No description provided for @buildApkArmv7Chip.
  ///
  /// In en, this message translates to:
  /// **'Build APK ARMv7 (32-bit)'**
  String get buildApkArmv7Chip;

  /// No description provided for @buildApkX8664Chip.
  ///
  /// In en, this message translates to:
  /// **'Build APK x86_64'**
  String get buildApkX8664Chip;

  /// No description provided for @buildAabChip.
  ///
  /// In en, this message translates to:
  /// **'Build AppBundle (AAB Google Play)'**
  String get buildAabChip;

  /// No description provided for @buildSplitApksChip.
  ///
  /// In en, this message translates to:
  /// **'Build Split APKs (v7/v8/x64)'**
  String get buildSplitApksChip;

  /// No description provided for @visualGitLazygit.
  ///
  /// In en, this message translates to:
  /// **'Visual Git (Lazygit)'**
  String get visualGitLazygit;

  /// No description provided for @touchEditorMicro.
  ///
  /// In en, this message translates to:
  /// **'Touch Editor (Micro)'**
  String get touchEditorMicro;

  /// No description provided for @systemDoctorChip.
  ///
  /// In en, this message translates to:
  /// **'System Doctor'**
  String get systemDoctorChip;

  /// No description provided for @openProjectFilesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open project files'**
  String get openProjectFilesSubtitle;

  /// No description provided for @addFileToProjectSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a file to project'**
  String get addFileToProjectSubtitle;

  /// No description provided for @phoneControlMirrorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Phone control & screen mirror'**
  String get phoneControlMirrorSubtitle;

  /// No description provided for @cliAndBuildSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Command line & build'**
  String get cliAndBuildSubtitle;

  /// No description provided for @installingApkEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Installing APK...'**
  String get installingApkEllipsis;

  /// No description provided for @installedSuccessCheck.
  ///
  /// In en, this message translates to:
  /// **'✓ Installed successfully'**
  String get installedSuccessCheck;

  /// No description provided for @installErrorWithMsg.
  ///
  /// In en, this message translates to:
  /// **'Installation error: {message}'**
  String installErrorWithMsg(String message);

  /// No description provided for @shareBuildText.
  ///
  /// In en, this message translates to:
  /// **'QuantumIDE Build: {fileName}'**
  String shareBuildText(String fileName);

  /// No description provided for @shareFileError.
  ///
  /// In en, this message translates to:
  /// **'Failed to share file: {error}'**
  String shareFileError(String error);

  /// No description provided for @appBundleReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Google Play AppBundle Ready'**
  String get appBundleReadyTitle;

  /// No description provided for @apkBuildFinishedTitle.
  ///
  /// In en, this message translates to:
  /// **'APK Build Finished'**
  String get apkBuildFinishedTitle;

  /// No description provided for @sizeStatLabel.
  ///
  /// In en, this message translates to:
  /// **'Size: {size}'**
  String sizeStatLabel(String size);

  /// No description provided for @timeStatLabel.
  ///
  /// In en, this message translates to:
  /// **'Time: {duration}'**
  String timeStatLabel(String duration);

  /// No description provided for @pathCopiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Path copied to clipboard'**
  String get pathCopiedToClipboard;

  /// No description provided for @installingEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Installing...'**
  String get installingEllipsis;

  /// No description provided for @shareAction.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareAction;

  /// No description provided for @appSizeInspectorTitle.
  ///
  /// In en, this message translates to:
  /// **'App Size Inspector'**
  String get appSizeInspectorTitle;

  /// No description provided for @analyzingArchive.
  ///
  /// In en, this message translates to:
  /// **'Analyzing archive contents...'**
  String get analyzingArchive;

  /// No description provided for @failedToAnalyzePackage.
  ///
  /// In en, this message translates to:
  /// **'Failed to analyze package structure'**
  String get failedToAnalyzePackage;

  /// No description provided for @nativeLibsSo.
  ///
  /// In en, this message translates to:
  /// **'Native libraries (.so)'**
  String get nativeLibsSo;

  /// No description provided for @dexBytecode.
  ///
  /// In en, this message translates to:
  /// **'DEX code (bytecode)'**
  String get dexBytecode;

  /// No description provided for @assetsAndAiModels.
  ///
  /// In en, this message translates to:
  /// **'Assets & AI models'**
  String get assetsAndAiModels;

  /// No description provided for @resourcesUiImages.
  ///
  /// In en, this message translates to:
  /// **'Resources (UI & images)'**
  String get resourcesUiImages;

  /// No description provided for @manifestAndSignature.
  ///
  /// In en, this message translates to:
  /// **'Manifest & signature'**
  String get manifestAndSignature;

  /// No description provided for @largestFilesInArchive.
  ///
  /// In en, this message translates to:
  /// **'Largest files inside archive:'**
  String get largestFilesInArchive;

  /// No description provided for @tipSplitPerAbi.
  ///
  /// In en, this message translates to:
  /// **'Split APK by ABI (`flutter build apk --split-per-abi`). This reduces each APK size by 50–65% by excluding unused CPU architectures.'**
  String get tipSplitPerAbi;

  /// No description provided for @tipR8Minify.
  ///
  /// In en, this message translates to:
  /// **'Enable R8 minification (`minifyEnabled true`, `shrinkResources true`) in `build.gradle` to strip unused plugin code.'**
  String get tipR8Minify;

  /// No description provided for @tipHeavyAssets.
  ///
  /// In en, this message translates to:
  /// **'Heavy models or assets detected in assets/. Consider downloading neural networks on demand or quantizing weights to INT8.'**
  String get tipHeavyAssets;

  /// No description provided for @tipBuildSizeOptimal.
  ///
  /// In en, this message translates to:
  /// **'Build size is within optimal limits.'**
  String get tipBuildSizeOptimal;

  /// No description provided for @sizeOptimizationTips.
  ///
  /// In en, this message translates to:
  /// **'Size optimization tips:'**
  String get sizeOptimizationTips;

  /// No description provided for @enterRepoOwnerRepoError.
  ///
  /// In en, this message translates to:
  /// **'Enter repository in «owner/repo» format'**
  String get enterRepoOwnerRepoError;

  /// No description provided for @pathIsFileNotFolder.
  ///
  /// In en, this message translates to:
  /// **'The specified path is a file, not a folder'**
  String get pathIsFileNotFolder;

  /// No description provided for @failedToLoadRepoContents.
  ///
  /// In en, this message translates to:
  /// **'Failed to load repository contents'**
  String get failedToLoadRepoContents;

  /// No description provided for @downloadingFileProgress.
  ///
  /// In en, this message translates to:
  /// **'Downloading {fileName}...'**
  String downloadingFileProgress(String fileName);

  /// No description provided for @fileSavedInSubdir.
  ///
  /// In en, this message translates to:
  /// **'✓ File {fileName} saved to {subDir}/!'**
  String fileSavedInSubdir(String fileName, String subDir);

  /// No description provided for @downloadErrorMsg.
  ///
  /// In en, this message translates to:
  /// **'Download error: {error}'**
  String downloadErrorMsg(String error);

  /// No description provided for @couldNotDownload.
  ///
  /// In en, this message translates to:
  /// **'Could not download'**
  String get couldNotDownload;

  /// No description provided for @downloadingFolderProgress.
  ///
  /// In en, this message translates to:
  /// **'Downloading folder {folderName}...'**
  String downloadingFolderProgress(String folderName);

  /// No description provided for @downloadedFilesProgress.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {count} files ({current})...'**
  String downloadedFilesProgress(int count, String current);

  /// No description provided for @folderSavedSuccess.
  ///
  /// In en, this message translates to:
  /// **'✓ Folder {folderName} ({count} files) saved successfully!'**
  String folderSavedSuccess(String folderName, int count);

  /// No description provided for @folderDownloadError.
  ///
  /// In en, this message translates to:
  /// **'Folder download error: {error}'**
  String folderDownloadError(String error);

  /// No description provided for @folderEmptyOrNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Folder is empty or network error'**
  String get folderEmptyOrNetworkError;

  /// No description provided for @downloadFromGitTitle.
  ///
  /// In en, this message translates to:
  /// **'Download from Git (file or folder)'**
  String get downloadFromGitTitle;

  /// No description provided for @repoOwnerRepoLabel.
  ///
  /// In en, this message translates to:
  /// **'Repository (owner/repo):'**
  String get repoOwnerRepoLabel;

  /// No description provided for @repoHintExample.
  ///
  /// In en, this message translates to:
  /// **'e.g. flutter/flutter or user/repo'**
  String get repoHintExample;

  /// No description provided for @branchFieldLabel.
  ///
  /// In en, this message translates to:
  /// **'Branch:'**
  String get branchFieldLabel;

  /// No description provided for @openAction.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openAction;

  /// No description provided for @myReposLabel.
  ///
  /// In en, this message translates to:
  /// **'My repositories: '**
  String get myReposLabel;

  /// No description provided for @saveToProjectFolderLabel.
  ///
  /// In en, this message translates to:
  /// **'Save to project folder: '**
  String get saveToProjectFolderLabel;

  /// No description provided for @projectRootSubdirHint.
  ///
  /// In en, this message translates to:
  /// **'project root (or enter subfolder, e.g. lib/models)'**
  String get projectRootSubdirHint;

  /// No description provided for @backAction.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backAction;

  /// No description provided for @loadingGithubFiles.
  ///
  /// In en, this message translates to:
  /// **'Loading files from GitHub...'**
  String get loadingGithubFiles;

  /// No description provided for @enterRepoAndTapOpen.
  ///
  /// In en, this message translates to:
  /// **'Enter a repository and tap «Open»'**
  String get enterRepoAndTapOpen;

  /// No description provided for @folderEmptyOrNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'Folder is empty or files not loaded yet'**
  String get folderEmptyOrNotLoaded;

  /// No description provided for @downloadFolderBtn.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get downloadFolderBtn;

  /// No description provided for @downloadFileBtn.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get downloadFileBtn;

  /// No description provided for @chatExportedCopied.
  ///
  /// In en, this message translates to:
  /// **'Full chat, reasoning, and tool logs copied'**
  String get chatExportedCopied;

  /// No description provided for @attachFileFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to attach file: {error}'**
  String attachFileFailed(String error);

  /// No description provided for @scrollToBottomLabel.
  ///
  /// In en, this message translates to:
  /// **'Bottom'**
  String get scrollToBottomLabel;

  /// No description provided for @newChatTooltip.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get newChatTooltip;

  /// No description provided for @chatHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat History'**
  String get chatHistoryTitle;

  /// No description provided for @moreTooltip.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreTooltip;

  /// No description provided for @copyFullChatTooltip.
  ///
  /// In en, this message translates to:
  /// **'Copy full chat & logs'**
  String get copyFullChatTooltip;

  /// No description provided for @mcpServersLabel.
  ///
  /// In en, this message translates to:
  /// **'MCP servers'**
  String get mcpServersLabel;

  /// No description provided for @apiProvidersLabel.
  ///
  /// In en, this message translates to:
  /// **'API providers'**
  String get apiProvidersLabel;

  /// No description provided for @clearChatTooltip.
  ///
  /// In en, this message translates to:
  /// **'Clear chat'**
  String get clearChatTooltip;

  /// No description provided for @collapseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get collapseTooltip;

  /// No description provided for @expandTooltip.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get expandTooltip;

  /// No description provided for @editingMessageBanner.
  ///
  /// In en, this message translates to:
  /// **'Editing message'**
  String get editingMessageBanner;

  /// No description provided for @hideFileFromContext.
  ///
  /// In en, this message translates to:
  /// **'Hide file from context'**
  String get hideFileFromContext;

  /// No description provided for @describeTaskForAgentHint.
  ///
  /// In en, this message translates to:
  /// **'Describe a task for the agent...'**
  String get describeTaskForAgentHint;

  /// No description provided for @askAboutCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Ask about code or project...'**
  String get askAboutCodeHint;

  /// No description provided for @attachFileTooltip.
  ///
  /// In en, this message translates to:
  /// **'Attach file'**
  String get attachFileTooltip;

  /// No description provided for @attachPhotoTooltip.
  ///
  /// In en, this message translates to:
  /// **'Attach photo'**
  String get attachPhotoTooltip;

  /// No description provided for @stopGenerationTooltip.
  ///
  /// In en, this message translates to:
  /// **'Stop generation'**
  String get stopGenerationTooltip;

  /// No description provided for @agentModeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Agent mode (edits files & runs commands)'**
  String get agentModeTooltip;

  /// No description provided for @askModeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Ask mode (answers only without editing files)'**
  String get askModeTooltip;

  /// No description provided for @connectApiLabel.
  ///
  /// In en, this message translates to:
  /// **'Connect API'**
  String get connectApiLabel;

  /// No description provided for @tokenUsageAndLimitsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Token usage & limits'**
  String get tokenUsageAndLimitsTooltip;

  /// No description provided for @tokenTelemetryTitle.
  ///
  /// In en, this message translates to:
  /// **'Token Telemetry & Limits'**
  String get tokenTelemetryTitle;

  /// No description provided for @refreshOpenRouterLimits.
  ///
  /// In en, this message translates to:
  /// **'Refresh OpenRouter limits'**
  String get refreshOpenRouterLimits;

  /// No description provided for @promptTokensLabel.
  ///
  /// In en, this message translates to:
  /// **'Input tokens (Prompt)'**
  String get promptTokensLabel;

  /// No description provided for @completionTokensLabel.
  ///
  /// In en, this message translates to:
  /// **'Output tokens (Completion)'**
  String get completionTokensLabel;

  /// No description provided for @totalSessionTokensLabel.
  ///
  /// In en, this message translates to:
  /// **'Session total'**
  String get totalSessionTokensLabel;

  /// No description provided for @sessionCostLabel.
  ///
  /// In en, this message translates to:
  /// **'Session cost'**
  String get sessionCostLabel;

  /// No description provided for @spentTotalAndToday.
  ///
  /// In en, this message translates to:
  /// **'Spent total: \${total} • Today: \${daily}'**
  String spentTotalAndToday(String total, String daily);

  /// No description provided for @remainingLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Remaining limit: \${remaining}'**
  String remainingLimitLabel(String remaining);

  /// No description provided for @freeRequestsTodayLabel.
  ///
  /// In en, this message translates to:
  /// **'Free requests today: {remaining} / {limit}'**
  String freeRequestsTodayLabel(int remaining, int limit);

  /// No description provided for @selectModelTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Model'**
  String get selectModelTitle;

  /// No description provided for @refreshModelsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh models list'**
  String get refreshModelsTooltip;

  /// No description provided for @allModelsCount.
  ///
  /// In en, this message translates to:
  /// **'All ({count})'**
  String allModelsCount(int count);

  /// No description provided for @freeModelsCount.
  ///
  /// In en, this message translates to:
  /// **'Free ({count})'**
  String freeModelsCount(int count);

  /// No description provided for @configureApiButton.
  ///
  /// In en, this message translates to:
  /// **'Configure API'**
  String get configureApiButton;

  /// No description provided for @undoAction.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undoAction;

  /// No description provided for @acceptAction.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get acceptAction;

  /// No description provided for @undoFileTooltip.
  ///
  /// In en, this message translates to:
  /// **'Undo file'**
  String get undoFileTooltip;

  /// No description provided for @acceptFileTooltip.
  ///
  /// In en, this message translates to:
  /// **'Accept file'**
  String get acceptFileTooltip;

  /// No description provided for @connectAiProviderTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect an AI Provider'**
  String get connectAiProviderTitle;

  /// No description provided for @connectAiProviderDesc.
  ///
  /// In en, this message translates to:
  /// **'Add an OpenRouter, Gemini, OpenAI, Anthropic API key, or a local OpenAI-compatible server to start using Roxum AI.'**
  String get connectAiProviderDesc;

  /// No description provided for @configureApiOpenRouterBtn.
  ///
  /// In en, this message translates to:
  /// **'Configure API / OpenRouter'**
  String get configureApiOpenRouterBtn;

  /// No description provided for @roxumAgentEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'Reads files, edits code with diff preview, checks diagnostics, and runs commands.'**
  String get roxumAgentEmptyDesc;

  /// No description provided for @roxumAskEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'Answers questions about code and architecture without modifying files.'**
  String get roxumAskEmptyDesc;

  /// No description provided for @copyAction.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copyAction;

  /// No description provided for @editAction.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editAction;

  /// No description provided for @retryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retryAction;

  /// No description provided for @appliedToFile.
  ///
  /// In en, this message translates to:
  /// **'Applied to {fileName}'**
  String appliedToFile(String fileName);

  /// No description provided for @continueExecutionPrompt.
  ///
  /// In en, this message translates to:
  /// **'Continue executing the task from where you left off and finish it.'**
  String get continueExecutionPrompt;

  /// No description provided for @continueExecutionBtn.
  ///
  /// In en, this message translates to:
  /// **'Continue execution'**
  String get continueExecutionBtn;

  /// No description provided for @retryResponseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Retry response'**
  String get retryResponseTooltip;

  /// No description provided for @copyResponseTooltip.
  ///
  /// In en, this message translates to:
  /// **'Copy response'**
  String get copyResponseTooltip;

  /// No description provided for @responseCopied.
  ///
  /// In en, this message translates to:
  /// **'Response copied'**
  String get responseCopied;

  /// No description provided for @editAndSendAction.
  ///
  /// In en, this message translates to:
  /// **'Edit and send'**
  String get editAndSendAction;

  /// No description provided for @retryRequestAction.
  ///
  /// In en, this message translates to:
  /// **'Retry request'**
  String get retryRequestAction;

  /// No description provided for @roxumToolsAndKernelTitle.
  ///
  /// In en, this message translates to:
  /// **'Roxum Agent Tools & Kernel'**
  String get roxumToolsAndKernelTitle;

  /// No description provided for @rootAccessNotFoundWarning.
  ///
  /// In en, this message translates to:
  /// **'Root access (su) not detected, but Custom Kernel mode is enabled.'**
  String get rootAccessNotFoundWarning;

  /// No description provided for @customKernelRootTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom Kernel (Root — no Ubuntu download)'**
  String get customKernelRootTitle;

  /// No description provided for @customKernelActiveDesc.
  ///
  /// In en, this message translates to:
  /// **'Active: commands and terminal run directly on the device kernel (Root/su)'**
  String get customKernelActiveDesc;

  /// No description provided for @customKernelDisabledDesc.
  ///
  /// In en, this message translates to:
  /// **'Disabled: using Ubuntu 24.04 sandbox (PRoot)'**
  String get customKernelDisabledDesc;

  /// No description provided for @coreIdeToolsHeader.
  ///
  /// In en, this message translates to:
  /// **'CORE IDE TOOLS'**
  String get coreIdeToolsHeader;

  /// No description provided for @extraToolsHeader.
  ///
  /// In en, this message translates to:
  /// **'EXTRA TOOLS'**
  String get extraToolsHeader;

  /// No description provided for @messagesCountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count} messages'**
  String messagesCountSubtitle(int count);

  /// No description provided for @deleteChatTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete chat'**
  String get deleteChatTooltip;

  /// No description provided for @providersAndApiTitle.
  ///
  /// In en, this message translates to:
  /// **'Providers & API'**
  String get providersAndApiTitle;

  /// No description provided for @checkLimitsBtn.
  ///
  /// In en, this message translates to:
  /// **'Check limits'**
  String get checkLimitsBtn;

  /// No description provided for @keyLabel.
  ///
  /// In en, this message translates to:
  /// **'Key: {label}'**
  String keyLabel(String label);

  /// No description provided for @localAiCustomOpenAiTitle.
  ///
  /// In en, this message translates to:
  /// **'Local AI / Custom OpenAI'**
  String get localAiCustomOpenAiTitle;

  /// No description provided for @serverUrlHintLabel.
  ///
  /// In en, this message translates to:
  /// **'Server URL (e.g. http://10.61.156.225:8080/v1)'**
  String get serverUrlHintLabel;

  /// No description provided for @bearerTokenLabel.
  ///
  /// In en, this message translates to:
  /// **'Bearer Token / API Key (if needed)'**
  String get bearerTokenLabel;

  /// No description provided for @autoFindModelsBtn.
  ///
  /// In en, this message translates to:
  /// **'Auto-discover models'**
  String get autoFindModelsBtn;

  /// No description provided for @otherCloudProvidersTitle.
  ///
  /// In en, this message translates to:
  /// **'Other cloud providers'**
  String get otherCloudProvidersTitle;

  /// No description provided for @noChangedFilesToAnalyze.
  ///
  /// In en, this message translates to:
  /// **'No changed files to analyze'**
  String get noChangedFilesToAnalyze;

  /// No description provided for @tokenRemoteBtn.
  ///
  /// In en, this message translates to:
  /// **'Token / Remote'**
  String get tokenRemoteBtn;

  /// No description provided for @runningGitOperation.
  ///
  /// In en, this message translates to:
  /// **'Running Git operation...'**
  String get runningGitOperation;

  /// No description provided for @connectGithubBtn.
  ///
  /// In en, this message translates to:
  /// **'Connect GitHub'**
  String get connectGithubBtn;

  /// No description provided for @gitAndVersionControlTitle.
  ///
  /// In en, this message translates to:
  /// **'GIT & VERSION CONTROL'**
  String get gitAndVersionControlTitle;

  /// No description provided for @createNewBranchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Create new branch'**
  String get createNewBranchTooltip;

  /// No description provided for @openCommitGraphTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open commit & branch graph'**
  String get openCommitGraphTooltip;

  /// No description provided for @refreshGitStatusTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh Git status'**
  String get refreshGitStatusTooltip;

  /// No description provided for @moreGitCommandsTooltip.
  ///
  /// In en, this message translates to:
  /// **'More Git commands'**
  String get moreGitCommandsTooltip;

  /// No description provided for @stashChangesAction.
  ///
  /// In en, this message translates to:
  /// **'Stash changes'**
  String get stashChangesAction;

  /// No description provided for @downloadFromGithubAction.
  ///
  /// In en, this message translates to:
  /// **'Download from GitHub'**
  String get downloadFromGithubAction;

  /// No description provided for @gitSettingsTokenAction.
  ///
  /// In en, this message translates to:
  /// **'Git Settings / Token'**
  String get gitSettingsTokenAction;

  /// No description provided for @gitCheatsheetAction.
  ///
  /// In en, this message translates to:
  /// **'Git Cheatsheet'**
  String get gitCheatsheetAction;

  /// No description provided for @syncActionTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pull + Push in one action'**
  String get syncActionTooltip;

  /// No description provided for @fetchActionTooltip.
  ///
  /// In en, this message translates to:
  /// **'Check remote updates (git fetch)'**
  String get fetchActionTooltip;

  /// No description provided for @pullActionTooltip.
  ///
  /// In en, this message translates to:
  /// **'Pull changes (long press — Pull --rebase)'**
  String get pullActionTooltip;

  /// No description provided for @pushActionTooltip.
  ///
  /// In en, this message translates to:
  /// **'Push commits (long press — Force Push)'**
  String get pushActionTooltip;

  /// No description provided for @gitTabChanges.
  ///
  /// In en, this message translates to:
  /// **'Changes'**
  String get gitTabChanges;

  /// No description provided for @gitTabHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get gitTabHistory;

  /// No description provided for @gitTabBranches.
  ///
  /// In en, this message translates to:
  /// **'Branches'**
  String get gitTabBranches;

  /// No description provided for @gitTabReleases.
  ///
  /// In en, this message translates to:
  /// **'Releases'**
  String get gitTabReleases;

  /// No description provided for @commitMsgStagedHint.
  ///
  /// In en, this message translates to:
  /// **'Commit message ({count} staged)...'**
  String commitMsgStagedHint(int count);

  /// No description provided for @commitMsgAutoHint.
  ///
  /// In en, this message translates to:
  /// **'Commit message (or leave for auto-message)...'**
  String get commitMsgAutoHint;

  /// No description provided for @generateCommitMsgTooltip.
  ///
  /// In en, this message translates to:
  /// **'Generate commit message from changes'**
  String get generateCommitMsgTooltip;

  /// No description provided for @commitStagedBtn.
  ///
  /// In en, this message translates to:
  /// **'Commit ({count})'**
  String commitStagedBtn(int count);

  /// No description provided for @commitAllBtn.
  ///
  /// In en, this message translates to:
  /// **'Commit all ({count})'**
  String commitAllBtn(int count);

  /// No description provided for @commitAndPushBtn.
  ///
  /// In en, this message translates to:
  /// **'Commit + Push'**
  String get commitAndPushBtn;

  /// No description provided for @filterChangedFilesHint.
  ///
  /// In en, this message translates to:
  /// **'Filter changed files...'**
  String get filterChangedFilesHint;

  /// No description provided for @mergeConflictsHeader.
  ///
  /// In en, this message translates to:
  /// **'MERGE CONFLICTS ({count})'**
  String mergeConflictsHeader(int count);

  /// No description provided for @markResolvedTooltip.
  ///
  /// In en, this message translates to:
  /// **'Mark resolved (git add)'**
  String get markResolvedTooltip;

  /// No description provided for @stagedHeader.
  ///
  /// In en, this message translates to:
  /// **'STAGED ({count})'**
  String stagedHeader(int count);

  /// No description provided for @unstageAllBtn.
  ///
  /// In en, this message translates to:
  /// **'Unstage all'**
  String get unstageAllBtn;

  /// No description provided for @stagedEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Stage is empty — tap «+» below or tap «Commit all».'**
  String get stagedEmptyHint;

  /// No description provided for @openFileInEditorTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open file in editor'**
  String get openFileInEditorTooltip;

  /// No description provided for @unstageTooltip.
  ///
  /// In en, this message translates to:
  /// **'Unstage'**
  String get unstageTooltip;

  /// No description provided for @workingChangesHeader.
  ///
  /// In en, this message translates to:
  /// **'CHANGES ({count})'**
  String workingChangesHeader(int count);

  /// No description provided for @discardAllTooltip.
  ///
  /// In en, this message translates to:
  /// **'Discard all changes'**
  String get discardAllTooltip;

  /// No description provided for @stageAllBtn.
  ///
  /// In en, this message translates to:
  /// **'Stage all'**
  String get stageAllBtn;

  /// No description provided for @addToGitignoreTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add to .gitignore'**
  String get addToGitignoreTooltip;

  /// No description provided for @discardFileTooltip.
  ///
  /// In en, this message translates to:
  /// **'Discard file changes'**
  String get discardFileTooltip;

  /// No description provided for @stageFileTooltip.
  ///
  /// In en, this message translates to:
  /// **'Stage file'**
  String get stageFileTooltip;

  /// No description provided for @showing150OfFiles.
  ///
  /// In en, this message translates to:
  /// **'Showing 150 of {count} files. Add build/ and .dart_tool/ to .gitignore'**
  String showing150OfFiles(int count);

  /// No description provided for @workingTreeCleanTitle.
  ///
  /// In en, this message translates to:
  /// **'Working tree clean'**
  String get workingTreeCleanTitle;

  /// No description provided for @noUncommittedChangesOnBranch.
  ///
  /// In en, this message translates to:
  /// **'No uncommitted changes on branch «{branch}».'**
  String noUncommittedChangesOnBranch(String branch);

  /// No description provided for @pushCommitsCount.
  ///
  /// In en, this message translates to:
  /// **'Push {count} commit(s)'**
  String pushCommitsCount(int count);

  /// No description provided for @pullCommitsCount.
  ///
  /// In en, this message translates to:
  /// **'Pull {count} commit(s)'**
  String pullCommitsCount(int count);

  /// No description provided for @popStashCount.
  ///
  /// In en, this message translates to:
  /// **'Pop Stash ({count})'**
  String popStashCount(int count);

  /// No description provided for @newBranchBtn.
  ///
  /// In en, this message translates to:
  /// **'New branch'**
  String get newBranchBtn;

  /// No description provided for @viewDiffAction.
  ///
  /// In en, this message translates to:
  /// **'View diff'**
  String get viewDiffAction;

  /// No description provided for @openInCodeEditorAction.
  ///
  /// In en, this message translates to:
  /// **'Open in code editor'**
  String get openInCodeEditorAction;

  /// No description provided for @discardChangesAction.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get discardChangesAction;

  /// No description provided for @resetFileToLastCommitSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reset file to last commit state'**
  String get resetFileToLastCommitSubtitle;

  /// No description provided for @copyRelativePathAction.
  ///
  /// In en, this message translates to:
  /// **'Copy relative path'**
  String get copyRelativePathAction;

  /// No description provided for @pathCopiedValue.
  ///
  /// In en, this message translates to:
  /// **'Path copied: {path}'**
  String pathCopiedValue(String path);

  /// No description provided for @searchCommitsHint.
  ///
  /// In en, this message translates to:
  /// **'Search commits, SHA, author, tags...'**
  String get searchCommitsHint;

  /// No description provided for @graphBtnLabel.
  ///
  /// In en, this message translates to:
  /// **'Graph'**
  String get graphBtnLabel;

  /// No description provided for @commitsNotFound.
  ///
  /// In en, this message translates to:
  /// **'No commits found'**
  String get commitsNotFound;

  /// No description provided for @copyFullShaTooltip.
  ///
  /// In en, this message translates to:
  /// **'Copy full SHA'**
  String get copyFullShaTooltip;

  /// No description provided for @shaCopiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'SHA copied to clipboard'**
  String get shaCopiedToClipboard;

  /// No description provided for @revertActionLabel.
  ///
  /// In en, this message translates to:
  /// **'Revert'**
  String get revertActionLabel;

  /// No description provided for @branchFromHereLabel.
  ///
  /// In en, this message translates to:
  /// **'Branch from here'**
  String get branchFromHereLabel;

  /// No description provided for @tagCommitLabel.
  ///
  /// In en, this message translates to:
  /// **'Tag commit'**
  String get tagCommitLabel;

  /// No description provided for @resetToCommitLabel.
  ///
  /// In en, this message translates to:
  /// **'Reset to commit...'**
  String get resetToCommitLabel;

  /// No description provided for @affectedFilesHeader.
  ///
  /// In en, this message translates to:
  /// **'AFFECTED FILES ({count})'**
  String affectedFilesHeader(int count);

  /// No description provided for @fullCommitDiffHeader.
  ///
  /// In en, this message translates to:
  /// **'FULL COMMIT DIFF'**
  String get fullCommitDiffHeader;

  /// No description provided for @loadingDiffEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Loading diff...'**
  String get loadingDiffEllipsis;

  /// No description provided for @searchBranchesHint.
  ///
  /// In en, this message translates to:
  /// **'Search branches...'**
  String get searchBranchesHint;

  /// No description provided for @newShortBtn.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get newShortBtn;

  /// No description provided for @remoteRepoNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Remote repository not connected'**
  String get remoteRepoNotConnected;

  /// No description provided for @renameCurrentBranchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Rename current branch'**
  String get renameCurrentBranchTooltip;

  /// No description provided for @pushCountBtn.
  ///
  /// In en, this message translates to:
  /// **'Push ({count})'**
  String pushCountBtn(int count);

  /// No description provided for @pushBranchBtn.
  ///
  /// In en, this message translates to:
  /// **'Push branch'**
  String get pushBranchBtn;

  /// No description provided for @branchTreeBtn.
  ///
  /// In en, this message translates to:
  /// **'Branch tree'**
  String get branchTreeBtn;

  /// No description provided for @localBranchesHeader.
  ///
  /// In en, this message translates to:
  /// **'LOCAL BRANCHES ({count})'**
  String localBranchesHeader(int count);

  /// No description provided for @branchesNotFound.
  ///
  /// In en, this message translates to:
  /// **'No branches found'**
  String get branchesNotFound;

  /// No description provided for @currentBranchHeadSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Current branch (HEAD)'**
  String get currentBranchHeadSubtitle;

  /// No description provided for @tapToSwitchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap to switch'**
  String get tapToSwitchSubtitle;

  /// No description provided for @switchBranchBtn.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get switchBranchBtn;

  /// No description provided for @mergeIntoCurrentTooltip.
  ///
  /// In en, this message translates to:
  /// **'Merge {branch} into current branch ({current})'**
  String mergeIntoCurrentTooltip(String branch, String current);

  /// No description provided for @deleteBranchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete branch {branch}'**
  String deleteBranchTooltip(String branch);

  /// No description provided for @remoteBranchesHeader.
  ///
  /// In en, this message translates to:
  /// **'REMOTE BRANCHES ({count})'**
  String remoteBranchesHeader(int count);

  /// No description provided for @stashStorageHeader.
  ///
  /// In en, this message translates to:
  /// **'STASH ({count})'**
  String stashStorageHeader(int count);

  /// No description provided for @stashEmptyDesc.
  ///
  /// In en, this message translates to:
  /// **'Stash is empty. Temporary storage lets you shelve edits before switching branches.'**
  String get stashEmptyDesc;

  /// No description provided for @onBranchLabel.
  ///
  /// In en, this message translates to:
  /// **'on {branch}'**
  String onBranchLabel(String branch);

  /// No description provided for @remoteOriginTitle.
  ///
  /// In en, this message translates to:
  /// **'Remote Repository (Origin)'**
  String get remoteOriginTitle;

  /// No description provided for @changeActionBtn.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get changeActionBtn;

  /// No description provided for @remoteOriginNotSet.
  ///
  /// In en, this message translates to:
  /// **'Remote origin not set. Tap «Edit» to connect GitHub.'**
  String get remoteOriginNotSet;

  /// No description provided for @authorLabel.
  ///
  /// In en, this message translates to:
  /// **'Author: {name} <{email}>'**
  String authorLabel(String name, String email);

  /// No description provided for @githubConnectedUser.
  ///
  /// In en, this message translates to:
  /// **'GitHub connected{user}'**
  String githubConnectedUser(String user);

  /// No description provided for @githubTokenNotConnected.
  ///
  /// In en, this message translates to:
  /// **'GitHub token not connected'**
  String get githubTokenNotConnected;

  /// No description provided for @signInBtn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInBtn;

  /// No description provided for @releaseAndCloudBuildTitle.
  ///
  /// In en, this message translates to:
  /// **'Release & Cloud APK Build'**
  String get releaseAndCloudBuildTitle;

  /// No description provided for @releaseAndCloudBuildDesc.
  ///
  /// In en, this message translates to:
  /// **'Creates a semantic Git tag (vX.Y.Z) and pushes to GitHub to trigger GitHub Actions.'**
  String get releaseAndCloudBuildDesc;

  /// No description provided for @releaseAndApkBtn.
  ///
  /// In en, this message translates to:
  /// **'Release + APK'**
  String get releaseAndApkBtn;

  /// No description provided for @addTagBtn.
  ///
  /// In en, this message translates to:
  /// **'+ Tag'**
  String get addTagBtn;

  /// No description provided for @versionTagsHeader.
  ///
  /// In en, this message translates to:
  /// **'VERSION TAGS ({count})'**
  String versionTagsHeader(int count);

  /// No description provided for @noTagsCreatedYet.
  ///
  /// In en, this message translates to:
  /// **'No tags created yet'**
  String get noTagsCreatedYet;

  /// No description provided for @deleteTagTooltip.
  ///
  /// In en, this message translates to:
  /// **'Delete tag {tag}'**
  String deleteTagTooltip(String tag);

  /// No description provided for @switchAndMergeBranchesTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch & Merge Branches'**
  String get switchAndMergeBranchesTitle;

  /// No description provided for @createBranchBtn.
  ///
  /// In en, this message translates to:
  /// **'Create branch'**
  String get createBranchBtn;

  /// No description provided for @mergeIntoCurrentBtn.
  ///
  /// In en, this message translates to:
  /// **'Merge into current'**
  String get mergeIntoCurrentBtn;

  /// No description provided for @newBranchFromRefTitle.
  ///
  /// In en, this message translates to:
  /// **'New branch from {ref}'**
  String newBranchFromRefTitle(String ref);

  /// No description provided for @createNewBranchTitle.
  ///
  /// In en, this message translates to:
  /// **'Create new branch'**
  String get createNewBranchTitle;

  /// No description provided for @branchNameExampleHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. feat/new-ui or fix/auth'**
  String get branchNameExampleHint;

  /// No description provided for @createAndSwitchBtn.
  ///
  /// In en, this message translates to:
  /// **'Create & switch'**
  String get createAndSwitchBtn;

  /// No description provided for @renameBranchTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename branch'**
  String get renameBranchTitle;

  /// No description provided for @renameBtn.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get renameBtn;

  /// No description provided for @deleteBranchQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete branch {branch}?'**
  String deleteBranchQuestion(String branch);

  /// No description provided for @localBranchWillBeDeleted.
  ///
  /// In en, this message translates to:
  /// **'The local branch will be deleted.'**
  String get localBranchWillBeDeleted;

  /// No description provided for @deleteBtn.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get deleteBtn;

  /// No description provided for @resetToCommitTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset to commit {hash}'**
  String resetToCommitTitle(String hash);

  /// No description provided for @resetSoftSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Move HEAD, keeping all changes in Staged'**
  String get resetSoftSubtitle;

  /// No description provided for @resetMixedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Move HEAD, keeping modified files in Working Tree'**
  String get resetMixedSubtitle;

  /// No description provided for @resetHardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Completely reset code to this commit (unsaved edits will be lost!)'**
  String get resetHardSubtitle;

  /// No description provided for @stashChangesDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Stash Changes'**
  String get stashChangesDialogTitle;

  /// No description provided for @stashDescOptionalHint.
  ///
  /// In en, this message translates to:
  /// **'Stash description (optional)...'**
  String get stashDescOptionalHint;

  /// No description provided for @toStashBtn.
  ///
  /// In en, this message translates to:
  /// **'Stash'**
  String get toStashBtn;

  /// No description provided for @noDiffData.
  ///
  /// In en, this message translates to:
  /// **'No diff data'**
  String get noDiffData;

  /// No description provided for @gitAndGithubSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Git & GitHub Settings'**
  String get gitAndGithubSettingsTitle;

  /// No description provided for @createOnGithubTab.
  ///
  /// In en, this message translates to:
  /// **'Create on GitHub'**
  String get createOnGithubTab;

  /// No description provided for @existingUrlTab.
  ///
  /// In en, this message translates to:
  /// **'Existing URL'**
  String get existingUrlTab;

  /// No description provided for @githubPatLabel.
  ///
  /// In en, this message translates to:
  /// **'GitHub Personal Access Token (PAT):'**
  String get githubPatLabel;

  /// No description provided for @githubPatDesc.
  ///
  /// In en, this message translates to:
  /// **'Required to push code and create repositories (repo & workflow scopes).'**
  String get githubPatDesc;

  /// No description provided for @pasteFromClipboardTooltip.
  ///
  /// In en, this message translates to:
  /// **'Paste from clipboard'**
  String get pasteFromClipboardTooltip;

  /// No description provided for @tokenValidMsg.
  ///
  /// In en, this message translates to:
  /// **'✓ Token valid (@{login})'**
  String tokenValidMsg(String login);

  /// No description provided for @tokenCheckWarning.
  ///
  /// In en, this message translates to:
  /// **'⚠ Token verification failed'**
  String get tokenCheckWarning;

  /// No description provided for @checkTokenBtn.
  ///
  /// In en, this message translates to:
  /// **'Verify token'**
  String get checkTokenBtn;

  /// No description provided for @newGithubRepoNameLabel.
  ///
  /// In en, this message translates to:
  /// **'New GitHub repository name:'**
  String get newGithubRepoNameLabel;

  /// No description provided for @repoDescOptionalLabel.
  ///
  /// In en, this message translates to:
  /// **'Repository description (optional):'**
  String get repoDescOptionalLabel;

  /// No description provided for @shortProjectDescHint.
  ///
  /// In en, this message translates to:
  /// **'Short project description...'**
  String get shortProjectDescHint;

  /// No description provided for @repoPrivacyLabel.
  ///
  /// In en, this message translates to:
  /// **'Repository visibility:'**
  String get repoPrivacyLabel;

  /// No description provided for @privateRepoLabel.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get privateRepoLabel;

  /// No description provided for @privateRepoDesc.
  ///
  /// In en, this message translates to:
  /// **'Hidden from everyone. Only you can see the code.'**
  String get privateRepoDesc;

  /// No description provided for @publicRepoLabel.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get publicRepoLabel;

  /// No description provided for @publicRepoDesc.
  ///
  /// In en, this message translates to:
  /// **'Open to everyone on the internet.'**
  String get publicRepoDesc;

  /// No description provided for @remoteUrlOriginLabel.
  ///
  /// In en, this message translates to:
  /// **'Remote repository (Remote URL origin):'**
  String get remoteUrlOriginLabel;

  /// No description provided for @remoteUrlHint.
  ///
  /// In en, this message translates to:
  /// **'https://github.com/user/repository.git'**
  String get remoteUrlHint;

  /// No description provided for @commitAuthorNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Commit author name (user.name):'**
  String get commitAuthorNameLabel;

  /// No description provided for @commitAuthorEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Commit author email (user.email):'**
  String get commitAuthorEmailLabel;

  /// No description provided for @enterValidPatForRepo.
  ///
  /// In en, this message translates to:
  /// **'Enter and verify a GitHub token (PAT) to create a repository'**
  String get enterValidPatForRepo;

  /// No description provided for @enterRepoNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter repository name'**
  String get enterRepoNameError;

  /// No description provided for @repoCreatedAndPushed.
  ///
  /// In en, this message translates to:
  /// **'✓ Repository «{name}» ({visibility}) created and pushed to GitHub!'**
  String repoCreatedAndPushed(String name, String visibility);

  /// No description provided for @failedToCreateGithubRepo.
  ///
  /// In en, this message translates to:
  /// **'Failed to create repository on GitHub'**
  String get failedToCreateGithubRepo;

  /// No description provided for @creatingEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Creating...'**
  String get creatingEllipsis;

  /// No description provided for @createAndPushBtn.
  ///
  /// In en, this message translates to:
  /// **'Create & Push ({visibility})'**
  String createAndPushBtn(String visibility);

  /// No description provided for @saveBtn.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get saveBtn;

  /// No description provided for @saveAndPushBtn.
  ///
  /// In en, this message translates to:
  /// **'Save & Push'**
  String get saveAndPushBtn;

  /// No description provided for @forcePushQuestion.
  ///
  /// In en, this message translates to:
  /// **'Run Force Push?'**
  String get forcePushQuestion;

  /// No description provided for @forcePushDesc.
  ///
  /// In en, this message translates to:
  /// **'Runs safe git push --force-with-lease (useful after Amend or Reset).'**
  String get forcePushDesc;

  /// No description provided for @discardFileQuestion.
  ///
  /// In en, this message translates to:
  /// **'Discard file changes?'**
  String get discardFileQuestion;

  /// No description provided for @discardFileDesc.
  ///
  /// In en, this message translates to:
  /// **'All unsaved edits in «{file}» will be reverted to the last commit.'**
  String discardFileDesc(String file);

  /// No description provided for @discardBtn.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discardBtn;

  /// No description provided for @discardAllQuestion.
  ///
  /// In en, this message translates to:
  /// **'Discard ALL changes?'**
  String get discardAllQuestion;

  /// No description provided for @discardAllDesc.
  ///
  /// In en, this message translates to:
  /// **'Runs git reset --hard HEAD && git clean -fd. All uncommitted edits will be deleted.'**
  String get discardAllDesc;

  /// No description provided for @discardAllBtn.
  ///
  /// In en, this message translates to:
  /// **'Discard all'**
  String get discardAllBtn;

  /// No description provided for @createVersionTagTitle.
  ///
  /// In en, this message translates to:
  /// **'Create version tag'**
  String get createVersionTagTitle;

  /// No description provided for @tagNameExampleLabel.
  ///
  /// In en, this message translates to:
  /// **'Tag name (e.g. v1.0.1)'**
  String get tagNameExampleLabel;

  /// No description provided for @descriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get descriptionLabel;

  /// No description provided for @pushTagToGithubLabel.
  ///
  /// In en, this message translates to:
  /// **'Push tag to GitHub (git push --tags)'**
  String get pushTagToGithubLabel;

  /// No description provided for @createTagBtn.
  ///
  /// In en, this message translates to:
  /// **'Create tag'**
  String get createTagBtn;

  /// No description provided for @releaseAndBuildModalTitle.
  ///
  /// In en, this message translates to:
  /// **'Release & Build APK on GitHub Actions'**
  String get releaseAndBuildModalTitle;

  /// No description provided for @releaseTagLabel.
  ///
  /// In en, this message translates to:
  /// **'Release tag (vX.Y.Z)'**
  String get releaseTagLabel;

  /// No description provided for @releaseNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Release notes'**
  String get releaseNotesLabel;

  /// No description provided for @pushingToGithubEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Pushing to GitHub...'**
  String get pushingToGithubEllipsis;

  /// No description provided for @commitTagAndBuildBtn.
  ///
  /// In en, this message translates to:
  /// **'Commit, tag & start build'**
  String get commitTagAndBuildBtn;

  /// No description provided for @gitGuideModalTitle.
  ///
  /// In en, this message translates to:
  /// **'How Git Works in Quantum IDE'**
  String get gitGuideModalTitle;

  /// No description provided for @gitGuideModalBody.
  ///
  /// In en, this message translates to:
  /// **'1. Working Tree → Staged:\n   • Modified (M) and untracked (U) files appear in the «Changes» tab.\n   • Tap a file to view Diff or «+» to stage it.\n\n2. Commit & Conventional Commits:\n   • Pick a prefix (feat:, fix:, refactor:) or tap «✨ AI» to auto-describe.\n   • «Amend» updates the previous commit without creating a new one.\n\n3. History & Branch Graph:\n   • Tap a commit in History to inspect patch, Cherry-pick, Revert, or Reset.\n\n4. Branches & Stash:\n   • Switch local/remote branches, Merge, and manage Stash in the «Branches» tab.'**
  String get gitGuideModalBody;

  /// No description provided for @gitRepoNotInitialized.
  ///
  /// In en, this message translates to:
  /// **'Git repository not initialized'**
  String get gitRepoNotInitialized;

  /// No description provided for @gitRepoNotInitializedDesc.
  ///
  /// In en, this message translates to:
  /// **'Initialize Git in this project to track changes, manage branches, and push to GitHub.'**
  String get gitRepoNotInitializedDesc;

  /// No description provided for @gitInitBtn.
  ///
  /// In en, this message translates to:
  /// **'Initialize Git (git init)'**
  String get gitInitBtn;

  /// No description provided for @selectedPathIsDirectoryError.
  ///
  /// In en, this message translates to:
  /// **'The selected path is a directory. Please select a file inside the folder.'**
  String get selectedPathIsDirectoryError;

  /// No description provided for @mcpCatAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get mcpCatAll;

  /// No description provided for @mcpCatReasoning.
  ///
  /// In en, this message translates to:
  /// **'Reasoning'**
  String get mcpCatReasoning;

  /// No description provided for @mcpCatSearchWeb.
  ///
  /// In en, this message translates to:
  /// **'Search & Web'**
  String get mcpCatSearchWeb;

  /// No description provided for @mcpCatDev.
  ///
  /// In en, this message translates to:
  /// **'Development'**
  String get mcpCatDev;

  /// No description provided for @mcpCatFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get mcpCatFiles;

  /// No description provided for @mcpCatCloud.
  ///
  /// In en, this message translates to:
  /// **'Cloud'**
  String get mcpCatCloud;

  /// No description provided for @mcpDescDartFlutter.
  ///
  /// In en, this message translates to:
  /// **'Official Dart/Flutter MCP server: code analysis, tests, pub.dev, symbols, and formatting (PRoot / Desktop).'**
  String get mcpDescDartFlutter;

  /// No description provided for @mcpDescContext7.
  ///
  /// In en, this message translates to:
  /// **'Up-to-date documentation and API examples for Flutter, Dart, Riverpod, JS, Python, and other libraries.'**
  String get mcpDescContext7;

  /// No description provided for @mcpDescFlutterSdk.
  ///
  /// In en, this message translates to:
  /// **'Direct access to flutter/flutter documentation and source code: widgets, APIs, issues.'**
  String get mcpDescFlutterSdk;

  /// No description provided for @mcpDescDartSdk.
  ///
  /// In en, this message translates to:
  /// **'Documentation and source code for dart-lang/sdk: Dart language, core libraries, and analyzer.'**
  String get mcpDescDartSdk;

  /// No description provided for @mcpDescFlutterPackages.
  ///
  /// In en, this message translates to:
  /// **'Official flutter/packages: go_router, webview, camera, path_provider, etc.'**
  String get mcpDescFlutterPackages;

  /// No description provided for @mcpDescRiverpod.
  ///
  /// In en, this message translates to:
  /// **'Documentation and source code for Riverpod — state management for Flutter.'**
  String get mcpDescRiverpod;

  /// No description provided for @mcpDescSeqThinking.
  ///
  /// In en, this message translates to:
  /// **'Local server for deep step-by-step logical reasoning, decomposition, and complex task planning.'**
  String get mcpDescSeqThinking;

  /// No description provided for @mcpDescMemoryGraph.
  ///
  /// In en, this message translates to:
  /// **'Knowledge graph for long-term persistence of facts, entities, and architectural decisions across sessions.'**
  String get mcpDescMemoryGraph;

  /// No description provided for @mcpDescExa.
  ///
  /// In en, this message translates to:
  /// **'Live neural search across the web, documentation, and code examples without local setup.'**
  String get mcpDescExa;

  /// No description provided for @mcpDescDeepWiki.
  ///
  /// In en, this message translates to:
  /// **'Explore architecture, modules, and documentation of any public GitHub repository.'**
  String get mcpDescDeepWiki;

  /// No description provided for @mcpNameGitMcpAny.
  ///
  /// In en, this message translates to:
  /// **'GitMCP: Any Repository'**
  String get mcpNameGitMcpAny;

  /// No description provided for @mcpDescGitMcpAny.
  ///
  /// In en, this message translates to:
  /// **'Dynamic access to documentation and source code of any GitHub repository on demand.'**
  String get mcpDescGitMcpAny;

  /// No description provided for @mcpNameGithubToken.
  ///
  /// In en, this message translates to:
  /// **'GitHub MCP (Token)'**
  String get mcpNameGithubToken;

  /// No description provided for @mcpDescGithubToken.
  ///
  /// In en, this message translates to:
  /// **'Work with PRs, issues, branches, and GitHub code search (requires GITHUB_PERSONAL_ACCESS_TOKEN).'**
  String get mcpDescGithubToken;

  /// No description provided for @mcpDescFilesystem.
  ///
  /// In en, this message translates to:
  /// **'Standard local MCP access to project files in /root/projects.'**
  String get mcpDescFilesystem;

  /// No description provided for @mcpDescFirebase.
  ///
  /// In en, this message translates to:
  /// **'Manage Firestore, Authentication, Remote Config, Hosting, and Crashlytics via Firebase CLI.'**
  String get mcpDescFirebase;

  /// No description provided for @mcpNameStitchUi.
  ///
  /// In en, this message translates to:
  /// **'Stitch UI MCP (API Key)'**
  String get mcpNameStitchUi;

  /// No description provided for @mcpDescStitchUi.
  ///
  /// In en, this message translates to:
  /// **'Generate modern UI screens and design mockups via Google Stitch (requires X-Goog-Api-Key).'**
  String get mcpDescStitchUi;

  /// No description provided for @mcpDescMsLearn.
  ///
  /// In en, this message translates to:
  /// **'Official Microsoft documentation: Azure, .NET, TypeScript, Windows, and dev tools.'**
  String get mcpDescMsLearn;

  /// No description provided for @mcpDescCloudflare.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare Workers, Pages, R2, and D1 documentation for deploying web apps and APIs.'**
  String get mcpDescCloudflare;

  /// No description provided for @mcpDartBuiltInPkg.
  ///
  /// In en, this message translates to:
  /// **'dart mcp-server (built into Flutter SDK)'**
  String get mcpDartBuiltInPkg;

  /// No description provided for @mcpCheckComponentsFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to check components: {error}'**
  String mcpCheckComponentsFailed(String error);

  /// No description provided for @mcpInstallingStack.
  ///
  /// In en, this message translates to:
  /// **'Installing MCP stack via npm (may take 1-2 min)…'**
  String get mcpInstallingStack;

  /// No description provided for @mcpStackInstalled.
  ///
  /// In en, this message translates to:
  /// **'MCP stack installed successfully ✓'**
  String get mcpStackInstalled;

  /// No description provided for @mcpInstallErrorCode.
  ///
  /// In en, this message translates to:
  /// **'Install error (code {code}): {output}'**
  String mcpInstallErrorCode(int code, String output);

  /// No description provided for @mcpInstallError.
  ///
  /// In en, this message translates to:
  /// **'Install error: {error}'**
  String mcpInstallError(String error);

  /// No description provided for @mcpInstallingSingle.
  ///
  /// In en, this message translates to:
  /// **'Installing {name}…'**
  String mcpInstallingSingle(String name);

  /// No description provided for @mcpSingleInstalled.
  ///
  /// In en, this message translates to:
  /// **'{name} installed ✓'**
  String mcpSingleInstalled(String name);

  /// No description provided for @mcpSingleInstallErrorCode.
  ///
  /// In en, this message translates to:
  /// **'Error installing {name} (code {code}): {output}'**
  String mcpSingleInstallErrorCode(String name, int code, String output);

  /// No description provided for @mcpSingleInstallError.
  ///
  /// In en, this message translates to:
  /// **'Error installing {name}: {error}'**
  String mcpSingleInstallError(String name, String error);

  /// No description provided for @mcpKeyForTitle.
  ///
  /// In en, this message translates to:
  /// **'Key for {name}'**
  String mcpKeyForTitle(String name);

  /// No description provided for @mcpSpecifyEnvVar.
  ///
  /// In en, this message translates to:
  /// **'Specify environment variable {key}:'**
  String mcpSpecifyEnvVar(String key);

  /// No description provided for @mcpSpecifyHttpHeader.
  ///
  /// In en, this message translates to:
  /// **'Specify HTTP header {key}:'**
  String mcpSpecifyHttpHeader(String key);

  /// No description provided for @mcpConnectBtn.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get mcpConnectBtn;

  /// No description provided for @mcpAddCustomServerTitle.
  ///
  /// In en, this message translates to:
  /// **'Add custom MCP server'**
  String get mcpAddCustomServerTitle;

  /// No description provided for @mcpServerNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Server name'**
  String get mcpServerNameLabel;

  /// No description provided for @mcpStdioCommandLabel.
  ///
  /// In en, this message translates to:
  /// **'Command (e.g. dart mcp-server or npx -y ...)'**
  String get mcpStdioCommandLabel;

  /// No description provided for @mcpHttpUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'URL (Streamable HTTP / SSE)'**
  String get mcpHttpUrlLabel;

  /// No description provided for @mcpEnvVarsLabel.
  ///
  /// In en, this message translates to:
  /// **'Environment variables (KEY=VALUE, optional)'**
  String get mcpEnvVarsLabel;

  /// No description provided for @mcpAuthHeadersLabel.
  ///
  /// In en, this message translates to:
  /// **'Auth headers (Header: Value, optional)'**
  String get mcpAuthHeadersLabel;

  /// No description provided for @mcpAddAndConnectBtn.
  ///
  /// In en, this message translates to:
  /// **'Add & connect'**
  String get mcpAddAndConnectBtn;

  /// No description provided for @mcpCatalogAndServersTitle.
  ///
  /// In en, this message translates to:
  /// **'MCP Catalog & Servers'**
  String get mcpCatalogAndServersTitle;

  /// No description provided for @mcpActiveToolsSummary.
  ///
  /// In en, this message translates to:
  /// **'{connected} active • {tools} tools'**
  String mcpActiveToolsSummary(int connected, int tools);

  /// No description provided for @mcpNotConnectedBadge.
  ///
  /// In en, this message translates to:
  /// **'Not connected'**
  String get mcpNotConnectedBadge;

  /// No description provided for @mcpEcosystemSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage the Model Context Protocol ecosystem: server catalog for Flutter & dev, local components, and custom connections.'**
  String get mcpEcosystemSubtitle;

  /// No description provided for @mcpServersTab.
  ///
  /// In en, this message translates to:
  /// **'MCP Servers'**
  String get mcpServersTab;

  /// No description provided for @mcpComponentsTab.
  ///
  /// In en, this message translates to:
  /// **'Components'**
  String get mcpComponentsTab;

  /// No description provided for @mcpSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search MCP servers (name, tags, description)…'**
  String get mcpSearchHint;

  /// No description provided for @mcpAddCustomCardTitle.
  ///
  /// In en, this message translates to:
  /// **'+ Add custom MCP server'**
  String get mcpAddCustomCardTitle;

  /// No description provided for @mcpAddCustomCardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Connect any local script (Dart / Node.js / Python) or remote HTTP / SSE server.'**
  String get mcpAddCustomCardSubtitle;

  /// No description provided for @mcpCustomServersHeader.
  ///
  /// In en, this message translates to:
  /// **'CUSTOM SERVERS'**
  String get mcpCustomServersHeader;

  /// No description provided for @mcpStatusDisconnected.
  ///
  /// In en, this message translates to:
  /// **'Disconnected'**
  String get mcpStatusDisconnected;

  /// No description provided for @mcpStatusConnectedTools.
  ///
  /// In en, this message translates to:
  /// **'Enabled • {count} tools'**
  String mcpStatusConnectedTools(int count);

  /// No description provided for @mcpStatusConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get mcpStatusConnecting;

  /// No description provided for @mcpStatusError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get mcpStatusError;

  /// No description provided for @mcpStatusEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get mcpStatusEnabled;

  /// No description provided for @mcpReconnectTooltip.
  ///
  /// In en, this message translates to:
  /// **'Reconnect'**
  String get mcpReconnectTooltip;

  /// No description provided for @mcpInstallAllBtn.
  ///
  /// In en, this message translates to:
  /// **'Install full MCP stack in 1 click'**
  String get mcpInstallAllBtn;

  /// No description provided for @mcpRefreshStatusBtn.
  ///
  /// In en, this message translates to:
  /// **'Refresh status'**
  String get mcpRefreshStatusBtn;

  /// No description provided for @mcpCheckingStatus.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get mcpCheckingStatus;

  /// No description provided for @mcpInstalledStatus.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get mcpInstalledStatus;

  /// No description provided for @mcpMissingStatus.
  ///
  /// In en, this message translates to:
  /// **'Missing'**
  String get mcpMissingStatus;

  /// No description provided for @mcpReadyBtn.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get mcpReadyBtn;

  /// No description provided for @mcpInstallBtn.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get mcpInstallBtn;

  /// No description provided for @roxumThinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking...'**
  String get roxumThinking;

  /// No description provided for @roxumThoughtFor.
  ///
  /// In en, this message translates to:
  /// **'Thought for {duration}'**
  String roxumThoughtFor(String duration);

  /// No description provided for @roxumThought.
  ///
  /// In en, this message translates to:
  /// **'Thought'**
  String get roxumThought;

  /// No description provided for @roxumGroupAnalyzed.
  ///
  /// In en, this message translates to:
  /// **'Analyzed {count} files'**
  String roxumGroupAnalyzed(int count);

  /// No description provided for @roxumGroupSearched.
  ///
  /// In en, this message translates to:
  /// **'Ran {count} searches'**
  String roxumGroupSearched(int count);

  /// No description provided for @roxumGroupExplored.
  ///
  /// In en, this message translates to:
  /// **'Explored {count} paths'**
  String roxumGroupExplored(int count);

  /// No description provided for @roxumCompletedSteps.
  ///
  /// In en, this message translates to:
  /// **'Completed {total} steps'**
  String roxumCompletedSteps(int total);

  /// No description provided for @roxumCompletedStepsFailed.
  ///
  /// In en, this message translates to:
  /// **'Completed {total} steps · {failed} failed'**
  String roxumCompletedStepsFailed(int total, int failed);

  /// No description provided for @roxumOutputTruncated.
  ///
  /// In en, this message translates to:
  /// **'[… truncated …]'**
  String get roxumOutputTruncated;

  /// No description provided for @roxumRunningEllipsis.
  ///
  /// In en, this message translates to:
  /// **'running…'**
  String get roxumRunningEllipsis;

  /// No description provided for @roxumVerbAnalyzed.
  ///
  /// In en, this message translates to:
  /// **'Analyzed'**
  String get roxumVerbAnalyzed;

  /// No description provided for @roxumVerbCreated.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get roxumVerbCreated;

  /// No description provided for @roxumVerbEdited.
  ///
  /// In en, this message translates to:
  /// **'Edited'**
  String get roxumVerbEdited;

  /// No description provided for @roxumVerbSearched.
  ///
  /// In en, this message translates to:
  /// **'Searched'**
  String get roxumVerbSearched;

  /// No description provided for @roxumVerbExplored.
  ///
  /// In en, this message translates to:
  /// **'Explored'**
  String get roxumVerbExplored;

  /// No description provided for @roxumVerbCheckedDiagnostics.
  ///
  /// In en, this message translates to:
  /// **'Checked diagnostics'**
  String get roxumVerbCheckedDiagnostics;

  /// No description provided for @roxumVerbCheckedEnvironment.
  ///
  /// In en, this message translates to:
  /// **'Checked environment'**
  String get roxumVerbCheckedEnvironment;

  /// No description provided for @roxumVerbInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get roxumVerbInstalled;

  /// No description provided for @roxumVerbRan.
  ///
  /// In en, this message translates to:
  /// **'Ran'**
  String get roxumVerbRan;

  /// No description provided for @roxumVerbExecuted.
  ///
  /// In en, this message translates to:
  /// **'Executed'**
  String get roxumVerbExecuted;

  /// No description provided for @roxumFileUpdatedNoDiff.
  ///
  /// In en, this message translates to:
  /// **'File updated with no text diff'**
  String get roxumFileUpdatedNoDiff;

  /// No description provided for @roxumNewFileCreated.
  ///
  /// In en, this message translates to:
  /// **'New file created'**
  String get roxumNewFileCreated;

  /// No description provided for @roxumShowMoreLines.
  ///
  /// In en, this message translates to:
  /// **'Show {count} more lines'**
  String roxumShowMoreLines(int count);

  /// No description provided for @roxumCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get roxumCollapse;

  /// No description provided for @roxumCopiedCheck.
  ///
  /// In en, this message translates to:
  /// **'Copied ✓'**
  String get roxumCopiedCheck;

  /// No description provided for @cpuLoadWithBuild.
  ///
  /// In en, this message translates to:
  /// **'CPU {total}% · build {build}% · IDE {ide}%'**
  String cpuLoadWithBuild(String total, String build, String ide);

  /// No description provided for @cpuLoadIdle.
  ///
  /// In en, this message translates to:
  /// **'CPU {total}% · IDE {ide}%'**
  String cpuLoadIdle(String total, String ide);

  /// No description provided for @buildCoresAndRam.
  ///
  /// In en, this message translates to:
  /// **'Build using {cores} of {totalCores} cores · RAM {ram}'**
  String buildCoresAndRam(String cores, int totalCores, String ram);

  /// No description provided for @requiredComponentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Required Components'**
  String get requiredComponentsTitle;

  /// No description provided for @projectNameTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Project: {name} ({type})'**
  String projectNameTypeLabel(String name, String type);

  /// No description provided for @missingComponentsDesc.
  ///
  /// In en, this message translates to:
  /// **'Missing components detected for full operation and building of this project ({count}):'**
  String missingComponentsDesc(int count);

  /// No description provided for @notInstalledLabel.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get notInstalledLabel;

  /// No description provided for @installAllOneClick.
  ///
  /// In en, this message translates to:
  /// **'Install All in 1 Click'**
  String get installAllOneClick;

  /// No description provided for @installingComponentsTerminal.
  ///
  /// In en, this message translates to:
  /// **'Component installation started in terminal ({count})'**
  String installingComponentsTerminal(int count);

  /// No description provided for @laterAction.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get laterAction;

  /// No description provided for @allSettingsCategory.
  ///
  /// In en, this message translates to:
  /// **'All Settings'**
  String get allSettingsCategory;

  /// No description provided for @terminalAndBuildCategory.
  ///
  /// In en, this message translates to:
  /// **'Terminal & Build'**
  String get terminalAndBuildCategory;

  /// No description provided for @editorSyntaxThemeTitle.
  ///
  /// In en, this message translates to:
  /// **'Editor Syntax Theme'**
  String get editorSyntaxThemeTitle;

  /// No description provided for @formatOnSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Format on Save'**
  String get formatOnSaveTitle;

  /// No description provided for @formatOnSaveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Automatically format code with LSP when saving a file'**
  String get formatOnSaveSubtitle;

  /// No description provided for @keyboardSoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Keyboard Sound (ASMR Switches)'**
  String get keyboardSoundTitle;

  /// No description provided for @keyboardSoundSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose mechanical switches (Cherry Blue, Holy Panda) and feedback'**
  String get keyboardSoundSubtitle;

  /// No description provided for @terminalApkSdkHeader.
  ///
  /// In en, this message translates to:
  /// **'Terminal, APK Build & SDK'**
  String get terminalApkSdkHeader;

  /// No description provided for @customizeUiVirtualKeysTitle.
  ///
  /// In en, this message translates to:
  /// **'Customize UI & Virtual Keys'**
  String get customizeUiVirtualKeysTitle;

  /// No description provided for @customizeUiVirtualKeysSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Configure button height, font, order, and tabs'**
  String get customizeUiVirtualKeysSubtitle;

  /// No description provided for @terminalFontFamilyTitle.
  ///
  /// In en, this message translates to:
  /// **'Terminal Font Family'**
  String get terminalFontFamilyTitle;

  /// No description provided for @deviceScreenSimulatorTitle.
  ///
  /// In en, this message translates to:
  /// **'Device Screen Simulator'**
  String get deviceScreenSimulatorTitle;

  /// No description provided for @deviceScreenSimulatorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Preview UI across phone and tablet screen sizes'**
  String get deviceScreenSimulatorSubtitle;

  /// No description provided for @aiAgentApiKeysHeader.
  ///
  /// In en, this message translates to:
  /// **'AI Agent & API Keys'**
  String get aiAgentApiKeysHeader;

  /// No description provided for @apiKeyNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set'**
  String get apiKeyNotSet;

  /// No description provided for @apiKeyNotSetAllModels.
  ///
  /// In en, this message translates to:
  /// **'Not set (all models access)'**
  String get apiKeyNotSetAllModels;

  /// No description provided for @freeBackgroundRamTitle.
  ///
  /// In en, this message translates to:
  /// **'Free Background RAM (Gradle / LSP)'**
  String get freeBackgroundRamTitle;

  /// No description provided for @freeBackgroundRamSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Quantum IDE uses {appRam} • Device free: {freeGb} of {totalGb} GB'**
  String freeBackgroundRamSubtitle(
    String appRam,
    String freeGb,
    String totalGb,
  );

  /// No description provided for @freeRamBadge.
  ///
  /// In en, this message translates to:
  /// **'FREE RAM'**
  String get freeRamBadge;

  /// No description provided for @backgroundDaemonsStoppedMsg.
  ///
  /// In en, this message translates to:
  /// **'Background Gradle/Kotlin daemons stopped, memory freed'**
  String get backgroundDaemonsStoppedMsg;

  /// No description provided for @networkInspectorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Inspect HTTP/REST requests and export cURL'**
  String get networkInspectorSubtitle;

  /// No description provided for @systemLogsTitle.
  ///
  /// In en, this message translates to:
  /// **'System Logs (Talker)'**
  String get systemLogsTitle;

  /// No description provided for @systemLogsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'IDE diagnostics and runtime logs'**
  String get systemLogsSubtitle;

  /// No description provided for @stackWebSummary.
  ///
  /// In en, this message translates to:
  /// **'Preinstalled: Node.js, npm, Git'**
  String get stackWebSummary;

  /// No description provided for @stackPythonSummary.
  ///
  /// In en, this message translates to:
  /// **'Python 3 preinstalled; installs: pip, venv'**
  String get stackPythonSummary;

  /// No description provided for @stackAndroidSummary.
  ///
  /// In en, this message translates to:
  /// **'JDK 17 and Flutter preinstalled; installs if needed'**
  String get stackAndroidSummary;

  /// No description provided for @stackJava21Summary.
  ///
  /// In en, this message translates to:
  /// **'Installs: openjdk-21-jdk-headless'**
  String get stackJava21Summary;

  /// No description provided for @stackCppSummary.
  ///
  /// In en, this message translates to:
  /// **'Clang/CMake preinstalled; installs: gcc, g++, make, gdb'**
  String get stackCppSummary;

  /// No description provided for @stackGoSummary.
  ///
  /// In en, this message translates to:
  /// **'Installs: golang-go'**
  String get stackGoSummary;

  /// No description provided for @stackRustSummary.
  ///
  /// In en, this message translates to:
  /// **'Installs: rustc, cargo'**
  String get stackRustSummary;

  /// No description provided for @stackPhpSummary.
  ///
  /// In en, this message translates to:
  /// **'Installs: php-cli, composer'**
  String get stackPhpSummary;

  /// No description provided for @enablingNativeRootLog.
  ///
  /// In en, this message translates to:
  /// **'Enabling direct device kernel execution (Root Mode)...'**
  String get enablingNativeRootLog;

  /// No description provided for @nativeRootReadyLog.
  ///
  /// In en, this message translates to:
  /// **'✓ Native kernel environment ready without downloading Ubuntu.'**
  String get nativeRootReadyLog;

  /// No description provided for @linuxEnvUpdateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Linux environment update available'**
  String get linuxEnvUpdateAvailable;

  /// No description provided for @ubuntu2404UpdateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'New Ubuntu 24.04 LTS + Flutter 3.50.0 image'**
  String get ubuntu2404UpdateSubtitle;

  /// No description provided for @currentEnvSummary.
  ///
  /// In en, this message translates to:
  /// **'Current environment: {os} · GLIBC {glibc} · Flutter {flutter}'**
  String currentEnvSummary(String os, String glibc, String flutter);

  /// No description provided for @glibcUpgradeNote.
  ///
  /// In en, this message translates to:
  /// **'• GLIBC 2.31 → GLIBC 2.39 (required for Dart 3.14 / Flutter 3.50+)'**
  String get glibcUpgradeNote;

  /// No description provided for @includedToolsNote.
  ///
  /// In en, this message translates to:
  /// **'• Included: Git, Node.js, Python 3, Clang/CMake, JDK 17, Flutter 3.50'**
  String get includedToolsNote;

  /// No description provided for @projectsPreservedNote.
  ///
  /// In en, this message translates to:
  /// **'Your projects (/root/projects), .ssh, .gitconfig, .gemini and settings will be preserved automatically.'**
  String get projectsPreservedNote;

  /// No description provided for @updateToUbuntu2404Btn.
  ///
  /// In en, this message translates to:
  /// **'Update to Ubuntu 24.04'**
  String get updateToUbuntu2404Btn;

  /// No description provided for @nativeRootModeStatus.
  ///
  /// In en, this message translates to:
  /// **'Mode: Direct execution on device kernel (Root / Without Ubuntu)'**
  String get nativeRootModeStatus;

  /// No description provided for @executionModeHeader.
  ///
  /// In en, this message translates to:
  /// **'Execution Mode'**
  String get executionModeHeader;

  /// No description provided for @ubuntuProotSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Download Ubuntu container (no Root required)'**
  String get ubuntuProotSubtitle;

  /// No description provided for @nativeKernelRootTitle.
  ///
  /// In en, this message translates to:
  /// **'Device Kernel (Root)'**
  String get nativeKernelRootTitle;

  /// No description provided for @nativeKernelRootActive.
  ///
  /// In en, this message translates to:
  /// **'✓ Root active: run without downloading Ubuntu'**
  String get nativeKernelRootActive;

  /// No description provided for @nativeKernelRootSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Directly on device kernel without downloading Ubuntu'**
  String get nativeKernelRootSubtitle;

  /// No description provided for @preinstalledStacksNote.
  ///
  /// In en, this message translates to:
  /// **'Already included in image: Git, Node.js, Python 3, Clang/CMake, JDK 17, and Flutter. Select any extras to install (already installed items are skipped automatically):'**
  String get preinstalledStacksNote;

  /// No description provided for @launchOnNativeKernelBtn.
  ///
  /// In en, this message translates to:
  /// **'Launch on Device Kernel (Without Ubuntu)'**
  String get launchOnNativeKernelBtn;

  /// No description provided for @inImageBadge.
  ///
  /// In en, this message translates to:
  /// **'Included'**
  String get inImageBadge;

  /// No description provided for @sdExportError.
  ///
  /// In en, this message translates to:
  /// **'SD card export error'**
  String get sdExportError;

  /// No description provided for @sdProjectUpdated.
  ///
  /// In en, this message translates to:
  /// **'Project \"{name}\" updated on SD: {files} files{apkPart} ({dest})'**
  String sdProjectUpdated(String name, int files, String apkPart, String dest);

  /// No description provided for @sdAllUpdated.
  ///
  /// In en, this message translates to:
  /// **'Updated on SD: {projects} projects, {files} files{apkPart} ({dest})'**
  String sdAllUpdated(int projects, int files, String apkPart, String dest);

  /// No description provided for @projectOpenedPath.
  ///
  /// In en, this message translates to:
  /// **'Project opened: {path}'**
  String projectOpenedPath(String path);

  /// No description provided for @gitAndGithubTooltip.
  ///
  /// In en, this message translates to:
  /// **'Git & GitHub (Clone / Repositories)'**
  String get gitAndGithubTooltip;

  /// No description provided for @gitAndGithubLabel.
  ///
  /// In en, this message translates to:
  /// **'Git & GitHub'**
  String get gitAndGithubLabel;

  /// No description provided for @packagesAndSdkLabel.
  ///
  /// In en, this message translates to:
  /// **'Packages & SDK'**
  String get packagesAndSdkLabel;

  /// No description provided for @devToolsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Developer Tools (SQLite, SFTP, Servers, DevTools)'**
  String get devToolsTooltip;

  /// No description provided for @devToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Developer Tools'**
  String get devToolsTitle;

  /// No description provided for @updateOnSdTooltip.
  ///
  /// In en, this message translates to:
  /// **'Update on SD'**
  String get updateOnSdTooltip;

  /// No description provided for @openFolderInManagerWithPath.
  ///
  /// In en, this message translates to:
  /// **'Open folder in file manager ({path})'**
  String openFolderInManagerWithPath(String path);

  /// No description provided for @openFolderInManagerTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open folder in file manager'**
  String get openFolderInManagerTooltip;

  /// No description provided for @showInFileManagerLabel.
  ///
  /// In en, this message translates to:
  /// **'Show in File Manager'**
  String get showInFileManagerLabel;

  /// No description provided for @checkingUpdatesMsg.
  ///
  /// In en, this message translates to:
  /// **'Checking for QuantumIDE updates...'**
  String get checkingUpdatesMsg;

  /// No description provided for @upToDateVersionMsg.
  ///
  /// In en, this message translates to:
  /// **'QuantumIDE v{version} • Up to date'**
  String upToDateVersionMsg(String version);

  /// No description provided for @updateAvailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailableTitle;

  /// No description provided for @currentVersionOneClick.
  ///
  /// In en, this message translates to:
  /// **'Current version: v{version} • 1-click update'**
  String currentVersionOneClick(String version);

  /// No description provided for @hideTooltip.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hideTooltip;

  /// No description provided for @downloadingEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Downloading...'**
  String get downloadingEllipsis;

  /// No description provided for @updateAppBtn.
  ///
  /// In en, this message translates to:
  /// **'Update app'**
  String get updateAppBtn;

  /// No description provided for @detailsBtn.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get detailsBtn;

  /// No description provided for @recommendedComponentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Recommended Components'**
  String get recommendedComponentsTitle;

  /// No description provided for @recommendedComponentsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Vulkan 3D, Box64 & APK Build'**
  String get recommendedComponentsSubtitle;

  /// No description provided for @recommendedComponentsDesc.
  ///
  /// In en, this message translates to:
  /// **'For maximum speed, hardware Vulkan 3D acceleration, x86_64 emulation, and reliable APK builds, installing these packages is recommended:'**
  String get recommendedComponentsDesc;

  /// No description provided for @requiredBadge.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get requiredBadge;

  /// No description provided for @doNotShowOnStartup.
  ///
  /// In en, this message translates to:
  /// **'Do not show again on startup'**
  String get doNotShowOnStartup;

  /// No description provided for @openPackageManagerBtn.
  ///
  /// In en, this message translates to:
  /// **'Open Package Manager'**
  String get openPackageManagerBtn;

  /// No description provided for @recommendedEnvComponentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Recommended Environment Components'**
  String get recommendedEnvComponentsTitle;

  /// No description provided for @availableCountBadge.
  ///
  /// In en, this message translates to:
  /// **'{count} available'**
  String availableCountBadge(int count);

  /// No description provided for @recommendedEnvComponentsDesc.
  ///
  /// In en, this message translates to:
  /// **'Vulkan 3D, Box64, Build Environment Fix, and APK signing tools for Android.'**
  String get recommendedEnvComponentsDesc;

  /// No description provided for @configurePackagesBtn.
  ///
  /// In en, this message translates to:
  /// **'Configure packages'**
  String get configurePackagesBtn;

  /// No description provided for @quantumIdeUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'QuantumIDE Update'**
  String get quantumIdeUpdateTitle;

  /// No description provided for @versionLabel.
  ///
  /// In en, this message translates to:
  /// **'Version: v{version}{size}'**
  String versionLabel(String version, String size);

  /// No description provided for @whatsNewLabel.
  ///
  /// In en, this message translates to:
  /// **'What\'s new:'**
  String get whatsNewLabel;

  /// No description provided for @downloadAndInstallBtn.
  ///
  /// In en, this message translates to:
  /// **'Download & Install'**
  String get downloadAndInstallBtn;

  /// No description provided for @filterAllProjects.
  ///
  /// In en, this message translates to:
  /// **'All projects'**
  String get filterAllProjects;

  /// No description provided for @filterRustScripts.
  ///
  /// In en, this message translates to:
  /// **'Rust / Scripts'**
  String get filterRustScripts;

  /// No description provided for @devToolPackagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Packages & SDK (Market)'**
  String get devToolPackagesTitle;

  /// No description provided for @devToolPackagesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Install compilers, libraries, and Linux tools'**
  String get devToolPackagesSubtitle;

  /// No description provided for @devToolServersTitle.
  ///
  /// In en, this message translates to:
  /// **'Local Servers'**
  String get devToolServersTitle;

  /// No description provided for @devToolServersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage running web servers and ports'**
  String get devToolServersSubtitle;

  /// No description provided for @devToolSqliteTitle.
  ///
  /// In en, this message translates to:
  /// **'Database Inspector (SQLite)'**
  String get devToolSqliteTitle;

  /// No description provided for @devToolSqliteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Browse tables and run SQL queries'**
  String get devToolSqliteSubtitle;

  /// No description provided for @devToolSftpTitle.
  ///
  /// In en, this message translates to:
  /// **'Remote Access (SFTP / SSH)'**
  String get devToolSftpTitle;

  /// No description provided for @devToolSftpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Connect to remote servers and transfer files'**
  String get devToolSftpSubtitle;

  /// No description provided for @devToolUtilsTitle.
  ///
  /// In en, this message translates to:
  /// **'Engineering Utilities (DevTools)'**
  String get devToolUtilsTitle;

  /// No description provided for @devToolUtilsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'JSON formatter, Regex tester, hash & color generator'**
  String get devToolUtilsSubtitle;

  /// No description provided for @devToolRestTitle.
  ///
  /// In en, this message translates to:
  /// **'REST API Client'**
  String get devToolRestTitle;

  /// No description provided for @devToolRestSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Send HTTP requests (GET/POST/PUT/DELETE) and inspect responses'**
  String get devToolRestSubtitle;

  /// No description provided for @devToolNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Network Inspector'**
  String get devToolNetworkTitle;

  /// No description provided for @devToolNetworkSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Monitor HTTP/API requests, statuses, headers, and latency'**
  String get devToolNetworkSubtitle;

  /// No description provided for @devToolFilesTitle.
  ///
  /// In en, this message translates to:
  /// **'File Explorer'**
  String get devToolFilesTitle;

  /// No description provided for @devToolFilesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Browse directories and quick-access device files'**
  String get devToolFilesSubtitle;

  /// No description provided for @devToolsSheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Extra utilities are grouped here to keep the workspace clean.'**
  String get devToolsSheetSubtitle;

  /// No description provided for @updateProjectsOnSdTooltip.
  ///
  /// In en, this message translates to:
  /// **'Update projects on SD card'**
  String get updateProjectsOnSdTooltip;

  /// No description provided for @sortByNameTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sort: by name'**
  String get sortByNameTooltip;

  /// No description provided for @sortByDateTooltip.
  ///
  /// In en, this message translates to:
  /// **'Sort: by date'**
  String get sortByDateTooltip;

  /// No description provided for @tplFlutterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Android, iOS, Web & Desktop with Dart'**
  String get tplFlutterSubtitle;

  /// No description provided for @tplAndroidKotlinSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Native Android app (Kotlin + Gradle)'**
  String get tplAndroidKotlinSubtitle;

  /// No description provided for @tplAndroidJavaSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Native Android app (Java + Gradle)'**
  String get tplAndroidJavaSubtitle;

  /// No description provided for @tplNodeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'REST API, Express & npm'**
  String get tplNodeSubtitle;

  /// No description provided for @tplPythonSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scripts, FastAPI, automation & AI'**
  String get tplPythonSubtitle;

  /// No description provided for @tplRustSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Systems code with Cargo / Rust'**
  String get tplRustSubtitle;

  /// No description provided for @enterProjectNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a project name'**
  String get enterProjectNameError;

  /// No description provided for @projectTypeSection.
  ///
  /// In en, this message translates to:
  /// **'PROJECT TYPE'**
  String get projectTypeSection;

  /// No description provided for @projectNameSection.
  ///
  /// In en, this message translates to:
  /// **'PROJECT NAME'**
  String get projectNameSection;

  /// No description provided for @projectLocationSection.
  ///
  /// In en, this message translates to:
  /// **'LOCATION FOLDER'**
  String get projectLocationSection;

  /// No description provided for @chooseFolderTooltip.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get chooseFolderTooltip;

  /// No description provided for @domainOrgSection.
  ///
  /// In en, this message translates to:
  /// **'DOMAIN (ORG)'**
  String get domainOrgSection;

  /// No description provided for @targetPlatformsSection.
  ///
  /// In en, this message translates to:
  /// **'TARGET PLATFORMS'**
  String get targetPlatformsSection;

  /// Fallback label for unknown value
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// Prefix for error messages
  ///
  /// In en, this message translates to:
  /// **'Error: {message}'**
  String errorPrefix(String message);

  /// Localized description for optional package flutter
  ///
  /// In en, this message translates to:
  /// **'Google\'s UI toolkit for building natively compiled Dart and Flutter applications. Automatically selects 3.50.0 on Ubuntu 24.04 (GLIBC 2.34+) or 3.47.8 on older rootfs.'**
  String get packageDescriptionFlutter;

  /// Localized description for optional package nodejs
  ///
  /// In en, this message translates to:
  /// **'JavaScript runtime and npm package manager for modern tools, servers and CLI'**
  String get packageDescriptionNodejs;

  /// Localized description for optional package python
  ///
  /// In en, this message translates to:
  /// **'General-purpose programming language (python3, pip, venv)'**
  String get packageDescriptionPython;

  /// Localized description for optional package rust-arm64
  ///
  /// In en, this message translates to:
  /// **'Rust compiler, Cargo package manager, and rust-analyzer with Android cross-compilation targets'**
  String get packageDescriptionRustArm64;

  /// Localized description for optional package build-essential
  ///
  /// In en, this message translates to:
  /// **'GCC, G++, Make, and essential headers for C/C++ and native plugin compilation'**
  String get packageDescriptionBuildEssential;

  /// Localized description for optional package go-lsp
  ///
  /// In en, this message translates to:
  /// **'Google Go compiler and official gopls language server for full Go language support'**
  String get packageDescriptionGoLsp;

  /// Localized description for optional package antigravity-cli
  ///
  /// In en, this message translates to:
  /// **'Official Google Antigravity CLI for autonomous code generation and agent orchestration.'**
  String get packageDescriptionAntigravityCli;

  /// Localized description for optional package claude-code
  ///
  /// In en, this message translates to:
  /// **'Official Anthropic CLI assistant for editing projects and running terminal commands.'**
  String get packageDescriptionClaudeCode;

  /// Localized description for optional package deepseek-harness
  ///
  /// In en, this message translates to:
  /// **'DeepSeek autonomous agent runner for complex refactoring, reasoning, and test generation'**
  String get packageDescriptionDeepseekHarness;

  /// Localized description for optional package android-sdk
  ///
  /// In en, this message translates to:
  /// **'Essential base for Android builds (Java 17, cmdline-tools, platform-tools, Android 34)'**
  String get packageDescriptionAndroidSdk;

  /// Localized description for optional package android-sdk-tools-arm64
  ///
  /// In en, this message translates to:
  /// **'Complete native ARM64 Android Build-Tools suite (34.0.0, 35.0.0, 35.0.1, 36.0.0), aapt2, aapt, zipalign, aidl, and ADB'**
  String get packageDescriptionAndroidSdkToolsArm64;

  /// Localized description for optional package openjdk-17
  ///
  /// In en, this message translates to:
  /// **'Standard Java 17 JDK for Android/Flutter Gradle builds (pre-installed in Ubuntu 24.04 image; can be switched as default)'**
  String get packageDescriptionOpenjdk17;

  /// Localized description for optional package openjdk-21
  ///
  /// In en, this message translates to:
  /// **'Modern Java 21 JDK required for Android Gradle Plugin 8.5+, Gradle 8.10+, and modern Flutter builds'**
  String get packageDescriptionOpenjdk21;

  /// Localized description for optional package apk-signing-tools
  ///
  /// In en, this message translates to:
  /// **'Tools for signing release APKs, aligning binaries, and converting AAB App Bundles to universal APK'**
  String get packageDescriptionApkSigningTools;

  /// Localized description for optional package build-fix
  ///
  /// In en, this message translates to:
  /// **'Fixes AAPT2 daemon errors, repairs AAPT/zipalign binaries, cleans legacy VM flags, enables AndroidX/Jetifier, and applies NDK & IPv4 Gradle patches'**
  String get packageDescriptionBuildFix;

  /// Localized description for optional package flutter-release-engine
  ///
  /// In en, this message translates to:
  /// **'Enables Flutter Release APK builds on ARM64 by running gen_snapshot through QEMU x86_64 emulator and x64 GLIBC runtime. Prevents app.so missing errors.'**
  String get packageDescriptionFlutterReleaseEngine;

  /// Localized description for optional package ndk-r27b
  ///
  /// In en, this message translates to:
  /// **'Android Native Development Kit with ARM64 Clang/LLVM and ndk-build (Flutter Default)'**
  String get packageDescriptionNdkR27b;

  /// Localized description for optional package ndk-r28b
  ///
  /// In en, this message translates to:
  /// **'Android Native Development Kit r28b with 16KB page alignment. Required by Speech-to-Text, Camera, and modern Flutter plugins.'**
  String get packageDescriptionNdkR28b;

  /// Localized description for optional package mold-linker
  ///
  /// In en, this message translates to:
  /// **'High-performance linker (up to 4x faster than LLD) for rapid C/C++ compilation on ARM'**
  String get packageDescriptionMoldLinker;

  /// Localized description for optional package desktop-build-tools
  ///
  /// In en, this message translates to:
  /// **'Essential C++ libraries and tools (clang, cmake, ninja, GTK 3, libsecret) required to compile Flutter Desktop apps'**
  String get packageDescriptionDesktopBuildTools;

  /// Localized description for optional package platform-android-36
  ///
  /// In en, this message translates to:
  /// **'Android 16.0 API Level 36 (Latest Stable)'**
  String get packageDescriptionPlatformAndroid36;

  /// Localized description for optional package platform-android-35
  ///
  /// In en, this message translates to:
  /// **'Android 15.0 API Level 35'**
  String get packageDescriptionPlatformAndroid35;

  /// Localized description for optional package platform-android-34
  ///
  /// In en, this message translates to:
  /// **'Android 14.0 API Level 34 (Recommended)'**
  String get packageDescriptionPlatformAndroid34;

  /// Localized description for optional package typescript-lsp
  ///
  /// In en, this message translates to:
  /// **'Provides autocomplete, hover, diagnostics, and code outline for JavaScript and TypeScript projects'**
  String get packageDescriptionTypescriptLsp;

  /// Localized description for optional package html-css-lsp
  ///
  /// In en, this message translates to:
  /// **'Provides autocomplete, tags helper, and CSS validation for HTML and CSS files'**
  String get packageDescriptionHtmlCssLsp;

  /// Localized description for optional package yaml-json-lsp
  ///
  /// In en, this message translates to:
  /// **'Provides autocomplete, validation, and schema support for configuration files (YAML, JSON, Pubspec)'**
  String get packageDescriptionYamlJsonLsp;

  /// Localized description for optional package markdown-lsp
  ///
  /// In en, this message translates to:
  /// **'Provides smart autocomplete, link tracking, wiki-link support, and formatting for Markdown documents'**
  String get packageDescriptionMarkdownLsp;

  /// Localized description for optional package vue-lsp
  ///
  /// In en, this message translates to:
  /// **'Provides Vue 3 autocomplete, formatting, diagnostics, and template checking (Volar language server)'**
  String get packageDescriptionVueLsp;

  /// Localized description for optional package php-lsp
  ///
  /// In en, this message translates to:
  /// **'Provides PHP autocomplete, signature help, code diagnostics, and formatting (Intelephense)'**
  String get packageDescriptionPhpLsp;

  /// Localized description for optional package python-lsp
  ///
  /// In en, this message translates to:
  /// **'Provides type checking, auto-imports, autocompletions, and diagnostics for Python projects (Pyright)'**
  String get packageDescriptionPythonLsp;

  /// Localized description for optional package clangd-lsp
  ///
  /// In en, this message translates to:
  /// **'Provides fast autocompletion, compile errors, goto definition, and refactoring for C and C++'**
  String get packageDescriptionClangdLsp;

  /// Localized description for optional package java-lsp
  ///
  /// In en, this message translates to:
  /// **'Eclipse JDT Language Server for Java code completion, errors, and analysis'**
  String get packageDescriptionJavaLsp;

  /// Localized description for optional package kotlin-lsp
  ///
  /// In en, this message translates to:
  /// **'Kotlin Language Server for code autocompletion, diagnostics, and hover information'**
  String get packageDescriptionKotlinLsp;

  /// Localized description for optional package git
  ///
  /// In en, this message translates to:
  /// **'Distributed version control system'**
  String get packageDescriptionGit;

  /// Localized description for optional package git-lfs
  ///
  /// In en, this message translates to:
  /// **'Git extension for versioning large assets, APKs, and AI model weights'**
  String get packageDescriptionGitLfs;

  /// Localized description for optional package gh-cli
  ///
  /// In en, this message translates to:
  /// **'Official command-line tool for GitHub issues, pull requests, and repository cloning'**
  String get packageDescriptionGhCli;

  /// Localized description for optional package ripgrep
  ///
  /// In en, this message translates to:
  /// **'Ultra-fast recursive search utility for instant workspace symbol and text search'**
  String get packageDescriptionRipgrep;

  /// Localized description for optional package bun
  ///
  /// In en, this message translates to:
  /// **'Incredibly fast all-in-one JavaScript and TypeScript runtime, bundler, and package manager'**
  String get packageDescriptionBun;

  /// Localized description for optional package pnpm
  ///
  /// In en, this message translates to:
  /// **'Fast, disk space efficient package manager for modern web projects'**
  String get packageDescriptionPnpm;

  /// Localized description for optional package uv
  ///
  /// In en, this message translates to:
  /// **'Extremely fast Python package installer and resolver written in Rust'**
  String get packageDescriptionUv;

  /// Localized description for optional package protobuf-compiler
  ///
  /// In en, this message translates to:
  /// **'Protocol Buffers compiler and headers for gRPC and binary serialization builds'**
  String get packageDescriptionProtobufCompiler;

  /// Localized description for optional package sqlite-dev
  ///
  /// In en, this message translates to:
  /// **'Native headers and libraries (libsqlite3-dev, libssl-dev, libffi-dev) for Drift, SQLite, and FFI builds'**
  String get packageDescriptionSqliteDev;

  /// Localized description for optional package box64-emulator
  ///
  /// In en, this message translates to:
  /// **'Enables running x86_64 Linux executables with full Vulkan 1.4 and OpenGL hardware acceleration on ARM64 Android'**
  String get packageDescriptionBox64Emulator;

  /// Localized description for optional package vulkan-graphics
  ///
  /// In en, this message translates to:
  /// **'Hardware GPU 3D acceleration for ARM64 Android. Installs Vulkan loader, tools, Turnip Adreno drivers, and Zink'**
  String get packageDescriptionVulkanGraphics;

  /// Localized description for optional package build-clean
  ///
  /// In en, this message translates to:
  /// **'Runs flutter clean, removes gradle caches, and resets build state'**
  String get packageDescriptionBuildClean;

  /// Localized description for optional package quantum-ide-update
  ///
  /// In en, this message translates to:
  /// **'One-click Quantum IDE updater that fetches the latest GitHub release, repairs dependencies, and checks the development environment.'**
  String get packageDescriptionQuantumIdeUpdate;

  /// Localized description for optional package gradle-8.13
  ///
  /// In en, this message translates to:
  /// **'Installs Gradle 8.13 distribution and pre-caches wrapper for fast offline/online APK builds'**
  String get packageDescriptionGradle813;

  /// Localized description for optional package cmake-3.31
  ///
  /// In en, this message translates to:
  /// **'Native ARM64 build tool for modern C++ and Android NDK'**
  String get packageDescriptionCmake331;

  /// Localized display name of package flutter
  ///
  /// In en, this message translates to:
  /// **'Flutter & Dart SDK (3.47.8 / 3.50.0)'**
  String get packageNameFlutter;

  /// Localized display name of package nodejs
  ///
  /// In en, this message translates to:
  /// **'Node.js & npm (LTS)'**
  String get packageNameNodejs;

  /// Localized display name of package python
  ///
  /// In en, this message translates to:
  /// **'Python 3'**
  String get packageNamePython;

  /// Localized display name of package rust-arm64
  ///
  /// In en, this message translates to:
  /// **'Rust & Cargo (Android ARM64)'**
  String get packageNameRustArm64;

  /// Localized display name of package build-essential
  ///
  /// In en, this message translates to:
  /// **'C++ Build Tools (GCC / Clang)'**
  String get packageNameBuildEssential;

  /// Localized display name of package go-lsp
  ///
  /// In en, this message translates to:
  /// **'Go & Gopls Language Server'**
  String get packageNameGoLsp;

  /// Localized display name of package antigravity-cli
  ///
  /// In en, this message translates to:
  /// **'Antigravity CLI (agy)'**
  String get packageNameAntigravityCli;

  /// Localized display name of package claude-code
  ///
  /// In en, this message translates to:
  /// **'Claude Code CLI (claude)'**
  String get packageNameClaudeCode;

  /// Localized display name of package deepseek-harness
  ///
  /// In en, this message translates to:
  /// **'DeepSeek Harness CLI (dsh)'**
  String get packageNameDeepseekHarness;

  /// Localized display name of package android-sdk
  ///
  /// In en, this message translates to:
  /// **'Android SDK & Java 17'**
  String get packageNameAndroidSdk;

  /// Localized display name of package android-sdk-tools-arm64
  ///
  /// In en, this message translates to:
  /// **'SDK Build-Tools Suite (ARM64)'**
  String get packageNameAndroidSdkToolsArm64;

  /// Localized display name of package openjdk-17
  ///
  /// In en, this message translates to:
  /// **'Java OpenJDK 17 (LTS)'**
  String get packageNameOpenjdk17;

  /// Localized display name of package openjdk-21
  ///
  /// In en, this message translates to:
  /// **'Java OpenJDK 21 (LTS)'**
  String get packageNameOpenjdk21;

  /// Localized display name of package apk-signing-tools
  ///
  /// In en, this message translates to:
  /// **'APK Signer, Zipalign & Bundletool'**
  String get packageNameApkSigningTools;

  /// Localized display name of package build-fix
  ///
  /// In en, this message translates to:
  /// **'Build Environment Fix'**
  String get packageNameBuildFix;

  /// Localized display name of package flutter-release-engine
  ///
  /// In en, this message translates to:
  /// **'Flutter Release Build Engine (QEMU x86_64)'**
  String get packageNameFlutterReleaseEngine;

  /// Localized display name of package ndk-r27b
  ///
  /// In en, this message translates to:
  /// **'NDK r27b (ARM64 LTS)'**
  String get packageNameNdkR27b;

  /// Localized display name of package ndk-r28b
  ///
  /// In en, this message translates to:
  /// **'NDK r28b (28.2.13676358 LTS)'**
  String get packageNameNdkR28b;

  /// Localized display name of package mold-linker
  ///
  /// In en, this message translates to:
  /// **'Mold High-Speed Linker'**
  String get packageNameMoldLinker;

  /// Localized display name of package desktop-build-tools
  ///
  /// In en, this message translates to:
  /// **'Linux Desktop (PC) Build Tools'**
  String get packageNameDesktopBuildTools;

  /// Localized display name of package platform-android-36
  ///
  /// In en, this message translates to:
  /// **'Android SDK Platform 36'**
  String get packageNamePlatformAndroid36;

  /// Localized display name of package platform-android-35
  ///
  /// In en, this message translates to:
  /// **'Android SDK Platform 35'**
  String get packageNamePlatformAndroid35;

  /// Localized display name of package platform-android-34
  ///
  /// In en, this message translates to:
  /// **'Android SDK Platform 34'**
  String get packageNamePlatformAndroid34;

  /// Localized display name of package typescript-lsp
  ///
  /// In en, this message translates to:
  /// **'JavaScript & TypeScript IDE Plugin'**
  String get packageNameTypescriptLsp;

  /// Localized display name of package html-css-lsp
  ///
  /// In en, this message translates to:
  /// **'HTML & CSS IDE Plugin'**
  String get packageNameHtmlCssLsp;

  /// Localized display name of package yaml-json-lsp
  ///
  /// In en, this message translates to:
  /// **'YAML & JSON IDE Plugin'**
  String get packageNameYamlJsonLsp;

  /// Localized display name of package markdown-lsp
  ///
  /// In en, this message translates to:
  /// **'Markdown IDE Plugin (Marksman)'**
  String get packageNameMarkdownLsp;

  /// Localized display name of package vue-lsp
  ///
  /// In en, this message translates to:
  /// **'Vue.js IDE Plugin'**
  String get packageNameVueLsp;

  /// Localized display name of package php-lsp
  ///
  /// In en, this message translates to:
  /// **'PHP IDE Plugin'**
  String get packageNamePhpLsp;

  /// Localized display name of package python-lsp
  ///
  /// In en, this message translates to:
  /// **'Python IDE Plugin'**
  String get packageNamePythonLsp;

  /// Localized display name of package clangd-lsp
  ///
  /// In en, this message translates to:
  /// **'C/C++ Language Server (Clangd)'**
  String get packageNameClangdLsp;

  /// Localized display name of package java-lsp
  ///
  /// In en, this message translates to:
  /// **'Java Language Server (JDTLS)'**
  String get packageNameJavaLsp;

  /// Localized display name of package kotlin-lsp
  ///
  /// In en, this message translates to:
  /// **'Kotlin Language Server'**
  String get packageNameKotlinLsp;

  /// Localized display name of package git
  ///
  /// In en, this message translates to:
  /// **'Git'**
  String get packageNameGit;

  /// Localized display name of package git-lfs
  ///
  /// In en, this message translates to:
  /// **'Git LFS (Large File Storage)'**
  String get packageNameGitLfs;

  /// Localized display name of package gh-cli
  ///
  /// In en, this message translates to:
  /// **'GitHub CLI (gh)'**
  String get packageNameGhCli;

  /// Localized display name of package ripgrep
  ///
  /// In en, this message translates to:
  /// **'Ripgrep (rg)'**
  String get packageNameRipgrep;

  /// Localized display name of package bun
  ///
  /// In en, this message translates to:
  /// **'Bun (Fast JS/TS Runtime)'**
  String get packageNameBun;

  /// Localized display name of package pnpm
  ///
  /// In en, this message translates to:
  /// **'pnpm (Fast Package Manager)'**
  String get packageNamePnpm;

  /// Localized display name of package uv
  ///
  /// In en, this message translates to:
  /// **'uv (Fast Python Toolchain)'**
  String get packageNameUv;

  /// Localized display name of package protobuf-compiler
  ///
  /// In en, this message translates to:
  /// **'Protobuf & gRPC Compiler (protoc)'**
  String get packageNameProtobufCompiler;

  /// Localized display name of package sqlite-dev
  ///
  /// In en, this message translates to:
  /// **'SQLite3, OpenSSL & FFI Dev Libraries'**
  String get packageNameSqliteDev;

  /// Localized display name of package box64-emulator
  ///
  /// In en, this message translates to:
  /// **'Box64 (x86_64 Emulator)'**
  String get packageNameBox64Emulator;

  /// Localized display name of package vulkan-graphics
  ///
  /// In en, this message translates to:
  /// **'Vulkan 3D & Mesa Turnip Drivers'**
  String get packageNameVulkanGraphics;

  /// Localized display name of package build-clean
  ///
  /// In en, this message translates to:
  /// **'Clean & Repair Build'**
  String get packageNameBuildClean;

  /// Localized display name of package quantum-ide-update
  ///
  /// In en, this message translates to:
  /// **'Quantum IDE: Auto Update & SDK Repair'**
  String get packageNameQuantumIdeUpdate;

  /// No description provided for @packageGroupAndroidPlatform.
  ///
  /// In en, this message translates to:
  /// **'Android SDK Platform'**
  String get packageGroupAndroidPlatform;

  /// No description provided for @packageGroupAndroidNdk.
  ///
  /// In en, this message translates to:
  /// **'Android NDK'**
  String get packageGroupAndroidNdk;

  /// No description provided for @packageGroupJavaOpenjdk.
  ///
  /// In en, this message translates to:
  /// **'Java OpenJDK'**
  String get packageGroupJavaOpenjdk;

  /// No description provided for @packageCategoryBuildTools.
  ///
  /// In en, this message translates to:
  /// **'Build Tools'**
  String get packageCategoryBuildTools;

  /// No description provided for @packageCategoryLanguages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get packageCategoryLanguages;

  /// No description provided for @packageCategoryAiTools.
  ///
  /// In en, this message translates to:
  /// **'AI Tools'**
  String get packageCategoryAiTools;

  /// No description provided for @packageCategoryIdePlugins.
  ///
  /// In en, this message translates to:
  /// **'IDE Plugins'**
  String get packageCategoryIdePlugins;

  /// No description provided for @packageCategorySdkPlatforms.
  ///
  /// In en, this message translates to:
  /// **'SDK Platforms'**
  String get packageCategorySdkPlatforms;

  /// No description provided for @packageCategorySystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get packageCategorySystem;

  /// No description provided for @packageCategoryWeb.
  ///
  /// In en, this message translates to:
  /// **'Web'**
  String get packageCategoryWeb;

  /// No description provided for @packageCategoryTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get packageCategoryTools;

  /// No description provided for @packagesSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search packages…'**
  String get packagesSearchHint;

  /// No description provided for @noPackagesFound.
  ///
  /// In en, this message translates to:
  /// **'No packages found'**
  String get noPackagesFound;

  /// Count of installable package versions
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No versions} one{# version} other{# versions}}'**
  String packageVersionsCount(int count);

  /// No description provided for @installedStatus.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get installedStatus;

  /// Localized display name of package gradle-8.13
  ///
  /// In en, this message translates to:
  /// **'Gradle 8.13 & Build Accelerator'**
  String get packageNameGradle813;

  /// Localized display name of package cmake-3.31
  ///
  /// In en, this message translates to:
  /// **'CMake 3.31.0 & Ninja (ARM64 Native)'**
  String get packageNameCmake331;

  /// No description provided for @packageStatusInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get packageStatusInstalled;

  /// No description provided for @packageStatusNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get packageStatusNotInstalled;

  /// No description provided for @packageSectionAbout.
  ///
  /// In en, this message translates to:
  /// **'ABOUT THIS PACKAGE'**
  String get packageSectionAbout;

  /// No description provided for @packageSectionBinaries.
  ///
  /// In en, this message translates to:
  /// **'PROVIDED COMMANDS AND BINARIES'**
  String get packageSectionBinaries;

  /// No description provided for @packageSectionSystemPath.
  ///
  /// In en, this message translates to:
  /// **'SYSTEM LOCATION'**
  String get packageSectionSystemPath;

  /// No description provided for @packageSectionInstallCommand.
  ///
  /// In en, this message translates to:
  /// **'INSTALL COMMAND'**
  String get packageSectionInstallCommand;

  /// No description provided for @packageCopiedCommand.
  ///
  /// In en, this message translates to:
  /// **'Install command copied to clipboard.'**
  String get packageCopiedCommand;

  /// No description provided for @packageUpdateReinstallAction.
  ///
  /// In en, this message translates to:
  /// **'Update / reinstall package'**
  String get packageUpdateReinstallAction;

  /// No description provided for @packageInstallNotDetected.
  ///
  /// In en, this message translates to:
  /// **'The command succeeded, but the installed package was not detected. Check the log and installation paths.'**
  String get packageInstallNotDetected;

  /// No description provided for @packageRequiresUbuntu.
  ///
  /// In en, this message translates to:
  /// **'This package requires Ubuntu/apt, but the Ubuntu rootfs with root access is not ready. Start or repair Ubuntu PRoot in Environment settings.'**
  String get packageRequiresUbuntu;

  /// Package installer UI string: packageInstallStarted
  ///
  /// In en, this message translates to:
  /// **'Starting installation: {name}…'**
  String packageInstallStarted(String name);

  /// Package installer UI string: packageInstallSucceeded
  ///
  /// In en, this message translates to:
  /// **'Package {name} installed successfully.'**
  String packageInstallSucceeded(String name);

  /// Package installer UI string: packageInstallExitCode
  ///
  /// In en, this message translates to:
  /// **'The process exited with code {code}.'**
  String packageInstallExitCode(int code);

  /// Package installer UI string: packageInstallingName
  ///
  /// In en, this message translates to:
  /// **'Installing: {name}'**
  String packageInstallingName(String name);

  /// Package installer UI string: packageUpdatingName
  ///
  /// In en, this message translates to:
  /// **'Updating: {name}'**
  String packageUpdatingName(String name);

  /// No description provided for @packageRunningStatus.
  ///
  /// In en, this message translates to:
  /// **'Running…'**
  String get packageRunningStatus;

  /// No description provided for @packageErrorStatus.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get packageErrorStatus;

  /// No description provided for @packageStopAction.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get packageStopAction;

  /// No description provided for @packageRetryAction.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get packageRetryAction;

  /// No description provided for @packageEnvironmentRootfs.
  ///
  /// In en, this message translates to:
  /// **'Environment: Native Root + Ubuntu (apt installation)'**
  String get packageEnvironmentRootfs;

  /// No description provided for @packageEnvironmentNative.
  ///
  /// In en, this message translates to:
  /// **'Environment: Android Native Root Kernel (without Ubuntu)'**
  String get packageEnvironmentNative;

  /// No description provided for @packageEnvironmentProot.
  ///
  /// In en, this message translates to:
  /// **'Environment: Android PRoot'**
  String get packageEnvironmentProot;

  /// Localized package manager UI string: packageCheckUpdatesTooltip
  ///
  /// In en, this message translates to:
  /// **'Check for package and CLI updates'**
  String get packageCheckUpdatesTooltip;

  /// Localized package manager UI string: packageCheckingUpdates
  ///
  /// In en, this message translates to:
  /// **'Checking packages and CLI agents for updates…'**
  String get packageCheckingUpdates;

  /// Localized package manager UI string: packageCheckUpdatesComplete
  ///
  /// In en, this message translates to:
  /// **'Package inventory and update check complete.'**
  String get packageCheckUpdatesComplete;

  /// Localized package manager UI string: packageEnvCurrent
  ///
  /// In en, this message translates to:
  /// **'Linux environment is current (Ubuntu 24.04 / GLIBC {glibc})'**
  String packageEnvCurrent(String glibc);

  /// Localized package manager UI string: packageEnvSummary
  ///
  /// In en, this message translates to:
  /// **'OS: {os} · GLIBC: {glibc} · Flutter: {flutter}'**
  String packageEnvSummary(String os, String glibc, String flutter);

  /// Localized package manager UI string: packageBaseImageIncludes
  ///
  /// In en, this message translates to:
  /// **'The base image includes Git, Node.js, Python 3, Clang/CMake, JDK 17, and Flutter.'**
  String get packageBaseImageIncludes;

  /// Localized package manager UI string: packageMigrationToUbuntuTitle
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Ubuntu 24.04 + Flutter 3.50'**
  String get packageMigrationToUbuntuTitle;

  /// Localized package manager UI string: packageMigrationStartedTitle
  ///
  /// In en, this message translates to:
  /// **'Updating Linux environment'**
  String get packageMigrationStartedTitle;

  /// Localized package manager UI string: packageMigrationWhatChanges
  ///
  /// In en, this message translates to:
  /// **'What will change:'**
  String get packageMigrationWhatChanges;

  /// Localized package manager UI string: packageMigrationUbuntu
  ///
  /// In en, this message translates to:
  /// **'Ubuntu 20.04 → Ubuntu 24.04 LTS'**
  String get packageMigrationUbuntu;

  /// Localized package manager UI string: packageMigrationGlibc
  ///
  /// In en, this message translates to:
  /// **'GLIBC 2.31 → GLIBC 2.39 (required by Dart 3.14)'**
  String get packageMigrationGlibc;

  /// Localized package manager UI string: packageMigrationFlutter
  ///
  /// In en, this message translates to:
  /// **'Flutter 3.47.8 → Flutter 3.50.0'**
  String get packageMigrationFlutter;

  /// Localized package manager UI string: packageMigrationWhatPreserved
  ///
  /// In en, this message translates to:
  /// **'What will be preserved:'**
  String get packageMigrationWhatPreserved;

  /// Localized package manager UI string: packageMigrationProjectFiles
  ///
  /// In en, this message translates to:
  /// **'Projects (/root/projects), .ssh, .gitconfig, and .gemini'**
  String get packageMigrationProjectFiles;

  /// Localized package manager UI string: packageMigrationIdeSettings
  ///
  /// In en, this message translates to:
  /// **'IDE settings and open workspace folders'**
  String get packageMigrationIdeSettings;

  /// Localized package manager UI string: systemCleanerTitle
  ///
  /// In en, this message translates to:
  /// **'Remove system junk'**
  String get systemCleanerTitle;

  /// Localized package manager UI string: systemCleanerSubtitle
  ///
  /// In en, this message translates to:
  /// **'Gradle, Dart, npm and APT caches, plus temporary files'**
  String get systemCleanerSubtitle;

  /// Localized package manager UI string: systemCleanAction
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get systemCleanAction;

  /// Localized package manager UI string: systemCleanerDialogTitle
  ///
  /// In en, this message translates to:
  /// **'System cleanup'**
  String get systemCleanerDialogTitle;

  /// Localized package manager UI string: systemCleanerScanProgress
  ///
  /// In en, this message translates to:
  /// **'Scanning caches and temporary files…'**
  String get systemCleanerScanProgress;

  /// Localized package manager UI string: systemCleanerScanError
  ///
  /// In en, this message translates to:
  /// **'Scan failed: {error}'**
  String systemCleanerScanError(String error);

  /// Localized package manager UI string: systemCleanerFreedSpace
  ///
  /// In en, this message translates to:
  /// **'Freed {size}'**
  String systemCleanerFreedSpace(String size);

  /// Localized package manager UI string: systemCleanerDeleteSelected
  ///
  /// In en, this message translates to:
  /// **'Delete ({size})'**
  String systemCleanerDeleteSelected(String size);

  /// Localized package manager UI string: systemCleanerNothingSelected
  ///
  /// In en, this message translates to:
  /// **'Nothing to delete'**
  String get systemCleanerNothingSelected;

  /// Localized package manager UI string: packageCliAgentsSubtitle
  ///
  /// In en, this message translates to:
  /// **'Autonomous terminal agents: Antigravity CLI, Claude Code, and DeepSeek Harness'**
  String get packageCliAgentsSubtitle;

  /// Localized package manager UI string: packageCheckingOfficialCliUpdates
  ///
  /// In en, this message translates to:
  /// **'Checking for official CLI agent updates…'**
  String get packageCheckingOfficialCliUpdates;

  /// Localized package manager UI string: packageCliChecking
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get packageCliChecking;

  /// Localized package manager UI string: packageCliUpdates
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get packageCliUpdates;

  /// Localized package manager UI string: packageCliUpdateAvailable
  ///
  /// In en, this message translates to:
  /// **'Version v{version} is available. Tap to update.'**
  String packageCliUpdateAvailable(String version);

  /// Localized package manager UI string: packageCliUpdate
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get packageCliUpdate;

  /// Localized package manager UI string: packageCliUpToDate
  ///
  /// In en, this message translates to:
  /// **'Up to date'**
  String get packageCliUpToDate;

  /// Localized package manager UI string: packageCliUpdateToVersion
  ///
  /// In en, this message translates to:
  /// **'Update to v{version}'**
  String packageCliUpdateToVersion(String version);

  /// Localized package manager UI string: packageImageBadge
  ///
  /// In en, this message translates to:
  /// **'In image'**
  String get packageImageBadge;

  /// Localized package manager UI string: packageDetailsAction
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get packageDetailsAction;

  /// Localized package manager UI string: packageMegabytesFormat
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String packageMegabytesFormat(String size);

  /// Localized package manager UI string: packageKilobytesFormat
  ///
  /// In en, this message translates to:
  /// **'{size} KB'**
  String packageKilobytesFormat(String size);

  /// No description provided for @packageCliAgentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Development CLI Agents'**
  String get packageCliAgentsTitle;

  /// No description provided for @packageInstallStopped.
  ///
  /// In en, this message translates to:
  /// **'Installation cancelled by user.'**
  String get packageInstallStopped;

  /// Localized UI string previously gated by isRu (uiKeyboard62384)
  ///
  /// In en, this message translates to:
  /// **'Keyboard'**
  String get uiKeyboard62384;

  /// Localized UI string previously gated by isRu (uiMoreCommandsPanelSettings8759b)
  ///
  /// In en, this message translates to:
  /// **'More commands & panel settings'**
  String get uiMoreCommandsPanelSettings8759b;

  /// Localized UI string previously gated by isRu (uiConfigureButtons9a374)
  ///
  /// In en, this message translates to:
  /// **'Configure buttons'**
  String get uiConfigureButtons9a374;

  /// Localized UI string previously gated by isRu (uiAddTerminalButton47a06)
  ///
  /// In en, this message translates to:
  /// **'Add Terminal Button'**
  String get uiAddTerminalButton47a06;

  /// Localized UI string previously gated by isRu (uiButtonLabel0195c)
  ///
  /// In en, this message translates to:
  /// **'Button Label'**
  String get uiButtonLabel0195c;

  /// Localized UI string previously gated by isRu (uiCommand2e689)
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get uiCommand2e689;

  /// Localized UI string previously gated by isRu (uiCanceldc4f0)
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get uiCanceldc4f0;

  /// Localized UI string previously gated by isRu (uiAdd9f176)
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get uiAdd9f176;

  /// Localized UI string previously gated by isRu (uiTerminalActionBarSetup17a1f)
  ///
  /// In en, this message translates to:
  /// **'Terminal Action Bar Setup'**
  String get uiTerminalActionBarSetup17a1f;

  /// Localized UI string previously gated by isRu (uiResetDefaults665e5)
  ///
  /// In en, this message translates to:
  /// **'Reset defaults'**
  String get uiResetDefaults665e5;

  /// Localized UI string previously gated by isRu (uiShowMoreGridButtona2edf)
  ///
  /// In en, this message translates to:
  /// **'Show \"More\" (Grid) button'**
  String get uiShowMoreGridButtona2edf;

  /// Localized UI string previously gated by isRu (uiSingleRowCompactMode92ca3)
  ///
  /// In en, this message translates to:
  /// **'Single-row compact mode'**
  String get uiSingleRowCompactMode92ca3;

  /// Localized UI string previously gated by isRu (uiSingleHorizontalScrollStrip5e672)
  ///
  /// In en, this message translates to:
  /// **'Single horizontal scroll strip'**
  String get uiSingleHorizontalScrollStrip5e672;

  /// Localized UI string previously gated by isRu (uiAddCustomCommandScript6db3f)
  ///
  /// In en, this message translates to:
  /// **'Add Custom Command / Script'**
  String get uiAddCustomCommandScript6db3f;

  /// Localized UI string previously gated by isRu (uiKeysListToggleVisibilityDeleteabd7a)
  ///
  /// In en, this message translates to:
  /// **'Keys List (Toggle visibility / Delete):'**
  String get uiKeysListToggleVisibilityDeleteabd7a;

  /// Localized UI string previously gated by isRu (uiDelete1da4c)
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get uiDelete1da4c;

  /// Localized UI string previously gated by isRu (uiTabAutocomplete12f43)
  ///
  /// In en, this message translates to:
  /// **'Tab / Autocomplete'**
  String get uiTabAutocomplete12f43;

  /// Localized UI string previously gated by isRu (uiToggleCtrl33dbb)
  ///
  /// In en, this message translates to:
  /// **'Toggle Ctrl'**
  String get uiToggleCtrl33dbb;

  /// Localized UI string previously gated by isRu (uiToggleAltc76a1)
  ///
  /// In en, this message translates to:
  /// **'Toggle Alt'**
  String get uiToggleAltc76a1;

  /// Localized UI string previously gated by isRu (uiEnterConfirm5ac42)
  ///
  /// In en, this message translates to:
  /// **'Enter / Confirm'**
  String get uiEnterConfirm5ac42;

  /// Localized UI string previously gated by isRu (uiInterruptProcessCtrlC56fb7)
  ///
  /// In en, this message translates to:
  /// **'Interrupt process (Ctrl+C)'**
  String get uiInterruptProcessCtrlC56fb7;

  /// Localized UI string previously gated by isRu (uiToolsAiHubb6905)
  ///
  /// In en, this message translates to:
  /// **'Tools & AI Hub'**
  String get uiToolsAiHubb6905;

  /// Localized UI string previously gated by isRu (uiInsertFilePathf0308)
  ///
  /// In en, this message translates to:
  /// **'Insert File Path'**
  String get uiInsertFilePathf0308;

  /// Localized UI string previously gated by isRu (uiPasteFromClipboard2b29e)
  ///
  /// In en, this message translates to:
  /// **'Paste from clipboard'**
  String get uiPasteFromClipboard2b29e;

  /// Localized UI string previously gated by isRu (uiLeft89404)
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get uiLeft89404;

  /// Localized UI string previously gated by isRu (uiUpa7dd0)
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get uiUpa7dd0;

  /// Localized UI string previously gated by isRu (uiDowna7bb5)
  ///
  /// In en, this message translates to:
  /// **'Down'**
  String get uiDowna7bb5;

  /// Localized UI string previously gated by isRu (uiRightb91a5)
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get uiRightb91a5;

  /// Localized UI string previously gated by isRu (uiToggleShift32db6)
  ///
  /// In en, this message translates to:
  /// **'Toggle Shift'**
  String get uiToggleShift32db6;

  /// Localized UI string previously gated by isRu (uiKeyboardHoldToConfigureButtons8f18c)
  ///
  /// In en, this message translates to:
  /// **'Keyboard (Hold to configure buttons)'**
  String get uiKeyboardHoldToConfigureButtons8f18c;

  /// Localized UI string previously gated by isRu (uiAllCommandsShortcutsSymbolsb9ee8)
  ///
  /// In en, this message translates to:
  /// **'All commands, shortcuts & symbols'**
  String get uiAllCommandsShortcutsSymbolsb9ee8;

  /// Localized UI string previously gated by isRu (uiDeleteCharacterBackspaceDelete705cc)
  ///
  /// In en, this message translates to:
  /// **'Delete character (Backspace / Delete)'**
  String get uiDeleteCharacterBackspaceDelete705cc;

  /// Localized UI string previously gated by isRu (uiUpCommandHistoryeb8c9)
  ///
  /// In en, this message translates to:
  /// **'Up (Command history)'**
  String get uiUpCommandHistoryeb8c9;

  /// Localized UI string previously gated by isRu (uiEndOfLineEnd71bb5)
  ///
  /// In en, this message translates to:
  /// **'End of line (End)'**
  String get uiEndOfLineEnd71bb5;

  /// Localized UI string previously gated by isRu (uiToggleKeyboard18f57)
  ///
  /// In en, this message translates to:
  /// **'Toggle keyboard'**
  String get uiToggleKeyboard18f57;

  /// Localized UI string previously gated by isRu (uiSelectAll10b05)
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get uiSelectAll10b05;

  /// Localized UI string previously gated by isRu (uiCopyAll506de)
  ///
  /// In en, this message translates to:
  /// **'Copy All'**
  String get uiCopyAll506de;

  /// Localized UI string previously gated by isRu (uiTextSelectione6353)
  ///
  /// In en, this message translates to:
  /// **'Text Selection'**
  String get uiTextSelectione6353;

  /// Localized UI string previously gated by isRu (uiClearCL03c75)
  ///
  /// In en, this message translates to:
  /// **'Clear (C-L)'**
  String get uiClearCL03c75;

  /// Localized UI string previously gated by isRu (uiCZSuspendd0ad6)
  ///
  /// In en, this message translates to:
  /// **'C-Z (Suspend)'**
  String get uiCZSuspendd0ad6;

  /// Localized UI string previously gated by isRu (uiCALineStartc4d32)
  ///
  /// In en, this message translates to:
  /// **'C-A (Line Start)'**
  String get uiCALineStartc4d32;

  /// Localized UI string previously gated by isRu (uiCELineEnd324f3)
  ///
  /// In en, this message translates to:
  /// **'C-E (Line End)'**
  String get uiCELineEnd324f3;

  /// Localized UI string previously gated by isRu (uiCUEraseLine3c811)
  ///
  /// In en, this message translates to:
  /// **'C-U (Erase Line)'**
  String get uiCUEraseLine3c811;

  /// Localized UI string previously gated by isRu (uiCWEraseWord685aa)
  ///
  /// In en, this message translates to:
  /// **'C-W (Erase Word)'**
  String get uiCWEraseWord685aa;

  /// Localized UI string previously gated by isRu (uiGitLogGraph84767)
  ///
  /// In en, this message translates to:
  /// **'git log (graph)'**
  String get uiGitLogGraph84767;

  /// Localized UI string previously gated by isRu (uiAdditionalKeysCommands1a7e8)
  ///
  /// In en, this message translates to:
  /// **'Additional Keys & Commands'**
  String get uiAdditionalKeysCommands1a7e8;

  /// Localized UI string previously gated by isRu (uiConfigureTerminalKeysPluginsd5e7d)
  ///
  /// In en, this message translates to:
  /// **'Configure Terminal Keys & Plugins'**
  String get uiConfigureTerminalKeysPluginsd5e7d;

  /// Localized UI string previously gated by isRu (uiToggleMoreButtonAddCustomCommandsd8427)
  ///
  /// In en, this message translates to:
  /// **'Toggle \"More\" button, add custom commands, manage plugin keys'**
  String get uiToggleMoreButtonAddCustomCommandsd8427;

  /// Localized UI string previously gated by isRu (uiNavigationSelectioned302)
  ///
  /// In en, this message translates to:
  /// **'NAVIGATION & SELECTION'**
  String get uiNavigationSelectioned302;

  /// Localized UI string previously gated by isRu (uiQuickCommandsf08e6)
  ///
  /// In en, this message translates to:
  /// **'QUICK COMMANDS'**
  String get uiQuickCommandsf08e6;

  /// Localized UI string previously gated by isRu (uiSpecialSymbolsff833)
  ///
  /// In en, this message translates to:
  /// **'SPECIAL SYMBOLS'**
  String get uiSpecialSymbolsff833;

  /// Localized UI string previously gated by isRu (uiSaveFiledbfef)
  ///
  /// In en, this message translates to:
  /// **'Save File'**
  String get uiSaveFiledbfef;

  /// Localized UI string previously gated by isRu (uiSaveCurrentActiveFileChangesTod8990)
  ///
  /// In en, this message translates to:
  /// **'Save current active file changes to disk'**
  String get uiSaveCurrentActiveFileChangesTod8990;

  /// Localized UI string previously gated by isRu (uiFormatDocument1a258)
  ///
  /// In en, this message translates to:
  /// **'Format Document'**
  String get uiFormatDocument1a258;

  /// Localized UI string previously gated by isRu (uiFormatCodeInTheCurrentActiveb5bb7)
  ///
  /// In en, this message translates to:
  /// **'Format code in the current active document using LSP'**
  String get uiFormatCodeInTheCurrentActiveb5bb7;

  /// Localized UI string previously gated by isRu (uiToggleWordWrap7d3fb)
  ///
  /// In en, this message translates to:
  /// **'Toggle Word Wrap'**
  String get uiToggleWordWrap7d3fb;

  /// Localized UI string previously gated by isRu (uiToggleLineWrappingInTheEditor56e99)
  ///
  /// In en, this message translates to:
  /// **'Toggle line wrapping in the editor viewport'**
  String get uiToggleLineWrappingInTheEditor56e99;

  /// Localized UI string previously gated by isRu (uiToggleLineNumbers5e54e)
  ///
  /// In en, this message translates to:
  /// **'Toggle Line Numbers'**
  String get uiToggleLineNumbers5e54e;

  /// Localized UI string previously gated by isRu (uiShowOrHideEditorLineNumbers4cb24)
  ///
  /// In en, this message translates to:
  /// **'Show or hide editor line numbers column'**
  String get uiShowOrHideEditorLineNumbers4cb24;

  /// Localized UI string previously gated by isRu (uiToggleMinimap38a12)
  ///
  /// In en, this message translates to:
  /// **'Toggle Minimap'**
  String get uiToggleMinimap38a12;

  /// Localized UI string previously gated by isRu (uiShowOrHideTheVisualEditor8467e)
  ///
  /// In en, this message translates to:
  /// **'Show or hide the visual editor code map preview'**
  String get uiShowOrHideTheVisualEditor8467e;

  /// Localized UI string previously gated by isRu (uiToggleFormatOnSave7f677)
  ///
  /// In en, this message translates to:
  /// **'Toggle Format on Save'**
  String get uiToggleFormatOnSave7f677;

  /// Localized UI string previously gated by isRu (uiAutomaticallyFormatFilesWheneverTheyAre74794)
  ///
  /// In en, this message translates to:
  /// **'Automatically format files whenever they are saved'**
  String get uiAutomaticallyFormatFilesWheneverTheyAre74794;

  /// Localized UI string previously gated by isRu (uiRunProject29d45)
  ///
  /// In en, this message translates to:
  /// **'Run Project'**
  String get uiRunProject29d45;

  /// Localized UI string previously gated by isRu (uiBuildAndRunTheCurrentFlutter2f5f7)
  ///
  /// In en, this message translates to:
  /// **'Build and run the current Flutter/Dart project'**
  String get uiBuildAndRunTheCurrentFlutter2f5f7;

  /// Localized UI string previously gated by isRu (uiStopRunningProjecta1132)
  ///
  /// In en, this message translates to:
  /// **'Stop Running Project'**
  String get uiStopRunningProjecta1132;

  /// Localized UI string previously gated by isRu (uiStopTheCurrentlyRunningProjectProcess066a2)
  ///
  /// In en, this message translates to:
  /// **'Stop the currently running project process'**
  String get uiStopTheCurrentlyRunningProjectProcess066a2;

  /// Localized UI string previously gated by isRu (uiOpenSettingsb138c)
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get uiOpenSettingsb138c;

  /// Localized UI string previously gated by isRu (uiGoToTheGlobalApplicationSettingsd5510)
  ///
  /// In en, this message translates to:
  /// **'Go to the global application settings screen'**
  String get uiGoToTheGlobalApplicationSettingsd5510;

  /// Localized UI string previously gated by isRu (uiShowTerminalPanel131cb)
  ///
  /// In en, this message translates to:
  /// **'Show Terminal Panel'**
  String get uiShowTerminalPanel131cb;

  /// Localized UI string previously gated by isRu (uiOpenTheBottomPanelWithThe2724a)
  ///
  /// In en, this message translates to:
  /// **'Open the bottom panel with the terminal view'**
  String get uiOpenTheBottomPanelWithThe2724a;

  /// Localized UI string previously gated by isRu (uiCloseCurrentEditorTab12f57)
  ///
  /// In en, this message translates to:
  /// **'Close Current Editor Tab'**
  String get uiCloseCurrentEditorTab12f57;

  /// Localized UI string previously gated by isRu (uiCloseTheActiveFileAndTab26f3a)
  ///
  /// In en, this message translates to:
  /// **'Close the active file and tab panel'**
  String get uiCloseTheActiveFileAndTab26f3a;

  /// Localized UI string previously gated by isRu (uiToggleThemeMode537f5)
  ///
  /// In en, this message translates to:
  /// **'Toggle Theme Mode'**
  String get uiToggleThemeMode537f5;

  /// Localized UI string previously gated by isRu (uiSwitchBetweenLightAndDarkVisual03aec)
  ///
  /// In en, this message translates to:
  /// **'Switch between light and dark visual themes'**
  String get uiSwitchBetweenLightAndDarkVisual03aec;

  /// Localized UI string previously gated by isRu (uiFindAndReplace06715)
  ///
  /// In en, this message translates to:
  /// **'Find and Replace'**
  String get uiFindAndReplace06715;

  /// Localized UI string previously gated by isRu (uiOpenFindAndReplacePanelCtrl64b41)
  ///
  /// In en, this message translates to:
  /// **'Open find and replace panel (Ctrl+H)'**
  String get uiOpenFindAndReplacePanelCtrl64b41;

  /// Localized UI string previously gated by isRu (uiFindInFile1eeed)
  ///
  /// In en, this message translates to:
  /// **'Find in File'**
  String get uiFindInFile1eeed;

  /// Localized UI string previously gated by isRu (uiOpenFindPanelCtrlF7e5fe)
  ///
  /// In en, this message translates to:
  /// **'Open find panel (Ctrl+F)'**
  String get uiOpenFindPanelCtrlF7e5fe;

  /// Localized UI string previously gated by isRu (uiCutLine15cab)
  ///
  /// In en, this message translates to:
  /// **'Cut Line'**
  String get uiCutLine15cab;

  /// Localized UI string previously gated by isRu (uiCutTheCurrentLine334fa)
  ///
  /// In en, this message translates to:
  /// **'Cut the current line'**
  String get uiCutTheCurrentLine334fa;

  /// Localized UI string previously gated by isRu (uiDuplicateLineaa8ff)
  ///
  /// In en, this message translates to:
  /// **'Duplicate Line'**
  String get uiDuplicateLineaa8ff;

  /// Localized UI string previously gated by isRu (uiDuplicateTheCurrentLineBelowd1f09)
  ///
  /// In en, this message translates to:
  /// **'Duplicate the current line below'**
  String get uiDuplicateTheCurrentLineBelowd1f09;

  /// Localized UI string previously gated by isRu (uiDeleteLine7f02d)
  ///
  /// In en, this message translates to:
  /// **'Delete Line'**
  String get uiDeleteLine7f02d;

  /// Localized UI string previously gated by isRu (uiDeleteTheCurrentLinef4b3a)
  ///
  /// In en, this message translates to:
  /// **'Delete the current line'**
  String get uiDeleteTheCurrentLinef4b3a;

  /// Localized UI string previously gated by isRu (uiMoveLineUpc6ad9)
  ///
  /// In en, this message translates to:
  /// **'Move Line Up'**
  String get uiMoveLineUpc6ad9;

  /// Localized UI string previously gated by isRu (uiMoveTheCurrentLineUpceaab)
  ///
  /// In en, this message translates to:
  /// **'Move the current line up'**
  String get uiMoveTheCurrentLineUpceaab;

  /// Localized UI string previously gated by isRu (uiMoveLineDown01fee)
  ///
  /// In en, this message translates to:
  /// **'Move Line Down'**
  String get uiMoveLineDown01fee;

  /// Localized UI string previously gated by isRu (uiMoveTheCurrentLineDownd3235)
  ///
  /// In en, this message translates to:
  /// **'Move the current line down'**
  String get uiMoveTheCurrentLineDownd3235;

  /// Localized UI string previously gated by isRu (uiSelectAll4a529)
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get uiSelectAll4a529;

  /// Localized UI string previously gated by isRu (uiSelectAllTextInFileaa7c5)
  ///
  /// In en, this message translates to:
  /// **'Select all text in file'**
  String get uiSelectAllTextInFileaa7c5;

  /// Localized UI string previously gated by isRu (uiMultiCursorAllOccurrences883f5)
  ///
  /// In en, this message translates to:
  /// **'Multi-cursor: All Occurrences'**
  String get uiMultiCursorAllOccurrences883f5;

  /// Localized UI string previously gated by isRu (uiAddCursorToAllOccurrencesOf9f787)
  ///
  /// In en, this message translates to:
  /// **'Add cursor to all occurrences of selected text'**
  String get uiAddCursorToAllOccurrencesOf9f787;

  /// Localized UI string previously gated by isRu (uiFoldAll650bc)
  ///
  /// In en, this message translates to:
  /// **'Fold All'**
  String get uiFoldAll650bc;

  /// Localized UI string previously gated by isRu (uiFoldAllCodeBlocksInFile82e26)
  ///
  /// In en, this message translates to:
  /// **'Fold all code blocks in file'**
  String get uiFoldAllCodeBlocksInFile82e26;

  /// Localized UI string previously gated by isRu (uiUnfoldAllfc26c)
  ///
  /// In en, this message translates to:
  /// **'Unfold All'**
  String get uiUnfoldAllfc26c;

  /// Localized UI string previously gated by isRu (uiUnfoldAllFoldedCodeBlocks6a4c5)
  ///
  /// In en, this message translates to:
  /// **'Unfold all folded code blocks'**
  String get uiUnfoldAllFoldedCodeBlocks6a4c5;

  /// Localized UI string previously gated by isRu (uiRunTests052c8)
  ///
  /// In en, this message translates to:
  /// **'Run Tests'**
  String get uiRunTests052c8;

  /// Localized UI string previously gated by isRu (uiRunTestsForTheCurrentProjectefe70)
  ///
  /// In en, this message translates to:
  /// **'Run tests for the current project'**
  String get uiRunTestsForTheCurrentProjectefe70;

  /// Localized UI string previously gated by isRu (uiClearTerminal9f2c2)
  ///
  /// In en, this message translates to:
  /// **'Clear Terminal'**
  String get uiClearTerminal9f2c2;

  /// Localized UI string previously gated by isRu (uiClearTerminalOutput33d3e)
  ///
  /// In en, this message translates to:
  /// **'Clear terminal output'**
  String get uiClearTerminalOutput33d3e;

  /// Localized UI string previously gated by isRu (uiTogglePanele75e6)
  ///
  /// In en, this message translates to:
  /// **'Toggle Panel'**
  String get uiTogglePanele75e6;

  /// Localized UI string previously gated by isRu (uiHideShowBottomPanel99368)
  ///
  /// In en, this message translates to:
  /// **'Hide/show bottom panel'**
  String get uiHideShowBottomPanel99368;

  /// Localized UI string previously gated by isRu (uiShowProblems5f204)
  ///
  /// In en, this message translates to:
  /// **'Show Problems'**
  String get uiShowProblems5f204;

  /// Localized UI string previously gated by isRu (uiOpenProblemsPanelErrorsAndWarningse89fc)
  ///
  /// In en, this message translates to:
  /// **'Open problems panel (errors and warnings)'**
  String get uiOpenProblemsPanelErrorsAndWarningse89fc;

  /// Localized UI string previously gated by isRu (uiTypeACommandc4b0f)
  ///
  /// In en, this message translates to:
  /// **'Type a command...'**
  String get uiTypeACommandc4b0f;

  /// Localized UI string previously gated by isRu (uiCommandsafff5)
  ///
  /// In en, this message translates to:
  /// **'COMMANDS'**
  String get uiCommandsafff5;

  /// Localized UI string previously gated by isRu (uiCopyPath9ffa1)
  ///
  /// In en, this message translates to:
  /// **'Copy Path'**
  String get uiCopyPath9ffa1;

  /// Localized UI string previously gated by isRu (uiShareFile54019)
  ///
  /// In en, this message translates to:
  /// **'Share file'**
  String get uiShareFile54019;

  /// Localized UI string previously gated by isRu (uiAddTerminalKey0d160)
  ///
  /// In en, this message translates to:
  /// **'Add Terminal Key'**
  String get uiAddTerminalKey0d160;

  /// Localized UI string previously gated by isRu (uiKeyLabelEGGitRun9cda2)
  ///
  /// In en, this message translates to:
  /// **'Key Label (e.g. Git, Run)'**
  String get uiKeyLabelEGGitRun9cda2;

  /// Localized UI string previously gated by isRu (uiCommandOrSymbolc316d)
  ///
  /// In en, this message translates to:
  /// **'Command or symbol'**
  String get uiCommandOrSymbolc316d;

  /// Localized UI string previously gated by isRu (uiRow9f8a4)
  ///
  /// In en, this message translates to:
  /// **'Row:'**
  String get uiRow9f8a4;

  /// Localized UI string previously gated by isRu (uiRow105c7e)
  ///
  /// In en, this message translates to:
  /// **'Row 1'**
  String get uiRow105c7e;

  /// Localized UI string previously gated by isRu (uiRow27982b)
  ///
  /// In en, this message translates to:
  /// **'Row 2'**
  String get uiRow27982b;

  /// Localized UI string previously gated by isRu (uiUiKeypadCustomizer6655b)
  ///
  /// In en, this message translates to:
  /// **'UI & Keypad Customizer'**
  String get uiUiKeypadCustomizer6655b;

  /// Localized UI string previously gated by isRu (uiResetDefaults384cd)
  ///
  /// In en, this message translates to:
  /// **'Reset defaults'**
  String get uiResetDefaults384cd;

  /// Localized UI string previously gated by isRu (uiSave0d1a0)
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get uiSave0d1a0;

  /// Localized UI string previously gated by isRu (uiVirtualKeysc3b8c)
  ///
  /// In en, this message translates to:
  /// **'Virtual Keys'**
  String get uiVirtualKeysc3b8c;

  /// Localized UI string previously gated by isRu (uiTerminalTabsef0e0)
  ///
  /// In en, this message translates to:
  /// **'Terminal Tabs'**
  String get uiTerminalTabsef0e0;

  /// Localized UI string previously gated by isRu (uiSidebar055e3)
  ///
  /// In en, this message translates to:
  /// **'Sidebar'**
  String get uiSidebar055e3;

  /// Localized UI string previously gated by isRu (uiBottomNav94f09)
  ///
  /// In en, this message translates to:
  /// **'Bottom Nav'**
  String get uiBottomNav94f09;

  /// Localized UI string previously gated by isRu (uiAiPromptJson4f27f)
  ///
  /// In en, this message translates to:
  /// **'AI Prompt & JSON'**
  String get uiAiPromptJson4f27f;

  /// Localized UI string previously gated by isRu (uiLiveKeypadPreviewf1975)
  ///
  /// In en, this message translates to:
  /// **'LIVE KEYPAD PREVIEW:'**
  String get uiLiveKeypadPreviewf1975;

  /// Localized UI string previously gated by isRu (uiButtonHeight2342f)
  ///
  /// In en, this message translates to:
  /// **'Button Height'**
  String get uiButtonHeight2342f;

  /// Localized UI string previously gated by isRu (uiFontSize8ed0a)
  ///
  /// In en, this message translates to:
  /// **'Font Size'**
  String get uiFontSize8ed0a;

  /// Localized UI string previously gated by isRu (uiCompact1RowModebef73)
  ///
  /// In en, this message translates to:
  /// **'Compact 1-row mode'**
  String get uiCompact1RowModebef73;

  /// Localized UI string previously gated by isRu (uiShowMoreGridButton281ad)
  ///
  /// In en, this message translates to:
  /// **'Show \"More\" (Grid) button'**
  String get uiShowMoreGridButton281ad;

  /// Localized UI string previously gated by isRu (uiAddCustomKeyCommandb7ac6)
  ///
  /// In en, this message translates to:
  /// **'Add Custom Key / Command'**
  String get uiAddCustomKeyCommandb7ac6;

  /// Localized UI string previously gated by isRu (uiTerminal04873)
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get uiTerminal04873;

  /// Localized UI string previously gated by isRu (uiRun495ff)
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get uiRun495ff;

  /// Localized UI string previously gated by isRu (uiBuildLogs62f5a)
  ///
  /// In en, this message translates to:
  /// **'Build Logs'**
  String get uiBuildLogs62f5a;

  /// Localized UI string previously gated by isRu (uiAppLogsAdb6bf9c)
  ///
  /// In en, this message translates to:
  /// **'App Logs & ADB'**
  String get uiAppLogsAdb6bf9c;

  /// Localized UI string previously gated by isRu (uiProblemsa6e96)
  ///
  /// In en, this message translates to:
  /// **'Problems'**
  String get uiProblemsa6e96;

  /// Localized UI string previously gated by isRu (uiDebugger320c7)
  ///
  /// In en, this message translates to:
  /// **'Debugger'**
  String get uiDebugger320c7;

  /// Localized UI string previously gated by isRu (uiScreenUsbeb3a8)
  ///
  /// In en, this message translates to:
  /// **'Screen & USB'**
  String get uiScreenUsbeb3a8;

  /// Localized UI string previously gated by isRu (uiExplorer13140)
  ///
  /// In en, this message translates to:
  /// **'Explorer'**
  String get uiExplorer13140;

  /// Localized UI string previously gated by isRu (uiSearchc3592)
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get uiSearchc3592;

  /// Localized UI string previously gated by isRu (uiStructure3acc1)
  ///
  /// In en, this message translates to:
  /// **'Structure'**
  String get uiStructure3acc1;

  /// Localized UI string previously gated by isRu (uiDiskAnalyzere7b49)
  ///
  /// In en, this message translates to:
  /// **'Disk Analyzer'**
  String get uiDiskAnalyzere7b49;

  /// Localized UI string previously gated by isRu (uiProblems475df)
  ///
  /// In en, this message translates to:
  /// **'Problems'**
  String get uiProblems475df;

  /// Localized UI string previously gated by isRu (uiPreview2379f)
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get uiPreview2379f;

  /// Localized UI string previously gated by isRu (uiPackages44da3)
  ///
  /// In en, this message translates to:
  /// **'Packages'**
  String get uiPackages44da3;

  /// Localized UI string previously gated by isRu (uiRun77b4f)
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get uiRun77b4f;

  /// Localized UI string previously gated by isRu (uiBuildApk81122)
  ///
  /// In en, this message translates to:
  /// **'Build APK'**
  String get uiBuildApk81122;

  /// Localized UI string previously gated by isRu (uiLiveShare69662)
  ///
  /// In en, this message translates to:
  /// **'Live Share'**
  String get uiLiveShare69662;

  /// Localized UI string previously gated by isRu (uiPlugins14dda)
  ///
  /// In en, this message translates to:
  /// **'Plugins'**
  String get uiPlugins14dda;

  /// Localized UI string previously gated by isRu (uiIdeLogsa8477)
  ///
  /// In en, this message translates to:
  /// **'IDE Logs'**
  String get uiIdeLogsa8477;

  /// Localized UI string previously gated by isRu (uiShowMobileBottomNavigationd7bd8)
  ///
  /// In en, this message translates to:
  /// **'Show Mobile Bottom Navigation'**
  String get uiShowMobileBottomNavigationd7bd8;

  /// Localized UI string previously gated by isRu (uiButtonFilesdabbe)
  ///
  /// In en, this message translates to:
  /// **'Button \"Files\"'**
  String get uiButtonFilesdabbe;

  /// Localized UI string previously gated by isRu (uiButtonEditora3327)
  ///
  /// In en, this message translates to:
  /// **'Button \"Editor\"'**
  String get uiButtonEditora3327;

  /// Localized UI string previously gated by isRu (uiButtonTerminale0a43)
  ///
  /// In en, this message translates to:
  /// **'Button \"Terminal\"'**
  String get uiButtonTerminale0a43;

  /// Localized UI string previously gated by isRu (uiCopyPromptForAiAgentdc01b)
  ///
  /// In en, this message translates to:
  /// **'Copy Prompt for AI Agent'**
  String get uiCopyPromptForAiAgentdc01b;

  /// Localized UI string previously gated by isRu (uiSort3f40d)
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get uiSort3f40d;

  /// Localized UI string previously gated by locale (uiFullUiCustomizerTabsCodeForAi7289f)
  ///
  /// In en, this message translates to:
  /// **'🎨 Full UI customizer, tabs & code for AI'**
  String get uiFullUiCustomizerTabsCodeForAi7289f;

  /// Localized UI string previously gated by locale (uiHideToLeaveMoreSpaceForCustom9fa67)
  ///
  /// In en, this message translates to:
  /// **'Hide to leave more space for custom command keys'**
  String get uiHideToLeaveMoreSpaceForCustom9fa67;

  /// Localized UI string previously gated by locale (uiUiLayoutSavedToQuantumPluginsUic1bc3)
  ///
  /// In en, this message translates to:
  /// **'UI Layout saved to .quantum/plugins/ui_layout.json!'**
  String get uiUiLayoutSavedToQuantumPluginsUic1bc3;

  /// Localized UI string previously gated by locale (uiPromptAndJsonCopiedPasteIntoInf87e6)
  ///
  /// In en, this message translates to:
  /// **'📋 Prompt and JSON copied! Paste into in-terminal agent.'**
  String get uiPromptAndJsonCopiedPasteIntoInf87e6;

  /// Localized UI string previously gated by locale (uiLiveTweakUiExportLayoutForAi9b7b3)
  ///
  /// In en, this message translates to:
  /// **'Live tweak UI & export layout for AI agent'**
  String get uiLiveTweakUiExportLayoutForAi9b7b3;

  /// Localized UI string previously gated by locale (uiReorderToggleKeysDragHandleToReorderc1c30)
  ///
  /// In en, this message translates to:
  /// **'REORDER & TOGGLE KEYS (Drag handle to reorder):'**
  String get uiReorderToggleKeysDragHandleToReorderc1c30;

  /// Localized UI string previously gated by locale (uiTerminalPanelTabsToggleVisibilityDragTo20305)
  ///
  /// In en, this message translates to:
  /// **'TERMINAL PANEL TABS (Toggle visibility & drag to reorder):'**
  String get uiTerminalPanelTabsToggleVisibilityDragTo20305;

  /// Localized UI string previously gated by locale (uiSidebarActivityBarToggleVisibilityDragToa0a51)
  ///
  /// In en, this message translates to:
  /// **'SIDEBAR ACTIVITY BAR (Toggle visibility & drag to reorder):'**
  String get uiSidebarActivityBarToggleVisibilityDragToa0a51;

  /// Localized UI string previously gated by locale (uiQuickSwitcherBarAtTheBottomOf700dd)
  ///
  /// In en, this message translates to:
  /// **'Quick switcher bar at the bottom of the screen'**
  String get uiQuickSwitcherBarAtTheBottomOf700dd;

  /// Localized UI string previously gated by locale (uiRunAnAgentAgyClaudeInThe65167)
  ///
  /// In en, this message translates to:
  /// **'Run an agent (agy / Claude) in the QuantumIDE terminal and ask it to change the UI — it edits the JSON plugin directly and updates live!'**
  String get uiRunAnAgentAgyClaudeInThe65167;

  /// Localized UI string previously gated by locale (uiCustomizeButtonsTabs4f9c2)
  ///
  /// In en, this message translates to:
  /// **'Customize buttons & tabs'**
  String get uiCustomizeButtonsTabs4f9c2;

  /// Localized UI string: uiAgentLayoutPrompt
  ///
  /// In en, this message translates to:
  /// **'# Instruction for In-Terminal AI Agent (agy / Antigravity):\nSave the following JSON UI layout configuration to:\n`.quantum/plugins/ui_layout.json`\n(or to `/root/.quantum/plugins/ui_layout.json`)\n\nQuantumIDE will instantly apply the layout in real time!\n\n```json\n{json}\n```\n'**
  String uiAgentLayoutPrompt(String json);

  /// Localized UI string: uiLayoutKeyHeightFont
  ///
  /// In en, this message translates to:
  /// **'Height: {height}px | Font: {font}px'**
  String uiLayoutKeyHeightFont(String height, String font);

  /// Localized UI string: uiActiveKeysCount
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No active keys} one{# active key} other{# active keys}}'**
  String uiActiveKeysCount(int count);

  /// Localized screen string (scrBackToQuantumide799b18)
  ///
  /// In en, this message translates to:
  /// **'Back to QuantumIDE'**
  String get scrBackToQuantumide799b18;

  /// Localized screen string (scrBranchConversation681a60)
  ///
  /// In en, this message translates to:
  /// **'Branch conversation'**
  String get scrBranchConversation681a60;

  /// Localized screen string (scrViewAgentRun2ffcd0)
  ///
  /// In en, this message translates to:
  /// **'View agent run'**
  String get scrViewAgentRun2ffcd0;

  /// Localized screen string (scrOpenSidebar24d219)
  ///
  /// In en, this message translates to:
  /// **'Open sidebar'**
  String get scrOpenSidebar24d219;

  /// Localized screen string (scrNewChat364e70)
  ///
  /// In en, this message translates to:
  /// **'New Chat'**
  String get scrNewChat364e70;

  /// Localized screen string (scrListeningSpeakYourMessage9f5f5f)
  ///
  /// In en, this message translates to:
  /// **'🎙️ Listening... Speak your message'**
  String get scrListeningSpeakYourMessage9f5f5f;

  /// Localized screen string (scrAttachFiles137135)
  ///
  /// In en, this message translates to:
  /// **'Attach files'**
  String get scrAttachFiles137135;

  /// Localized screen string (scrSearchChats9ad51d)
  ///
  /// In en, this message translates to:
  /// **'Search chats'**
  String get scrSearchChats9ad51d;

  /// Localized screen string (scrRenameChat3c1a5c)
  ///
  /// In en, this message translates to:
  /// **'Rename chat'**
  String get scrRenameChat3c1a5c;

  /// Localized screen string (scrChatTitleebf6ab)
  ///
  /// In en, this message translates to:
  /// **'Chat title'**
  String get scrChatTitleebf6ab;

  /// Localized screen string (scrTableMarkdownCopiedToClipboardab1079)
  ///
  /// In en, this message translates to:
  /// **'Table markdown copied to clipboard'**
  String get scrTableMarkdownCopiedToClipboardab1079;

  /// Localized screen string (scrTableCopiedAsCsvExcelFormat5b8991)
  ///
  /// In en, this message translates to:
  /// **'Table copied as CSV (Excel format)'**
  String get scrTableCopiedAsCsvExcelFormat5b8991;

  /// Localized screen string (scrShareImageeed2ce)
  ///
  /// In en, this message translates to:
  /// **'Share Image'**
  String get scrShareImageeed2ce;

  /// Localized screen string (scrSaveImage26b59e)
  ///
  /// In en, this message translates to:
  /// **'Save Image'**
  String get scrSaveImage26b59e;

  /// Localized screen string (scrExpandTable2bc101)
  ///
  /// In en, this message translates to:
  /// **'Expand Table'**
  String get scrExpandTable2bc101;

  /// Localized screen string (scrCopyTableff4bcd)
  ///
  /// In en, this message translates to:
  /// **'Copy Table'**
  String get scrCopyTableff4bcd;

  /// Localized screen string (scrSearchWithinTable32a106)
  ///
  /// In en, this message translates to:
  /// **'Search within table…'**
  String get scrSearchWithinTable32a106;

  /// Localized screen string (scrEditMessage96116a)
  ///
  /// In en, this message translates to:
  /// **'Edit message'**
  String get scrEditMessage96116a;

  /// Localized screen string (scrMessageCopiedToClipboard06eaef)
  ///
  /// In en, this message translates to:
  /// **'Message copied to clipboard'**
  String get scrMessageCopiedToClipboard06eaef;

  /// Localized screen string (scrCopyResponse462164)
  ///
  /// In en, this message translates to:
  /// **'Copy Response'**
  String get scrCopyResponse462164;

  /// Localized screen string (scrParametersCopied1560cd)
  ///
  /// In en, this message translates to:
  /// **'Parameters copied'**
  String get scrParametersCopied1560cd;

  /// Localized screen string (scrOutputCopied4f221e)
  ///
  /// In en, this message translates to:
  /// **'Output copied'**
  String get scrOutputCopied4f221e;

  /// Localized screen string (scrEditResend7e7f2d)
  ///
  /// In en, this message translates to:
  /// **'Edit & resend'**
  String get scrEditResend7e7f2d;

  /// Localized screen string (scrImageDeletedSuccessfullyddd079)
  ///
  /// In en, this message translates to:
  /// **'Image deleted successfully'**
  String get scrImageDeletedSuccessfullyddd079;

  /// Localized screen string (scrRefreshGallery876b9a)
  ///
  /// In en, this message translates to:
  /// **'Refresh Gallery'**
  String get scrRefreshGallery876b9a;

  /// Localized screen string (scrQrPreviewbb98ca)
  ///
  /// In en, this message translates to:
  /// **'QR Preview'**
  String get scrQrPreviewbb98ca;

  /// Localized screen string (scrReloadPage6e41ee)
  ///
  /// In en, this message translates to:
  /// **'Reload Page'**
  String get scrReloadPage6e41ee;

  /// Localized screen string (scrMobileLivePreviewQre25d8e)
  ///
  /// In en, this message translates to:
  /// **'Mobile Live Preview (QR)'**
  String get scrMobileLivePreviewQre25d8e;

  /// Localized screen string (scrOpenInBrowser56c8f9)
  ///
  /// In en, this message translates to:
  /// **'Open in Browser'**
  String get scrOpenInBrowser56c8f9;

  /// Localized screen string (scrNoFileSelectedf76f1c)
  ///
  /// In en, this message translates to:
  /// **'No file selected'**
  String get scrNoFileSelectedf76f1c;

  /// Localized screen string (scrCopiedUrlToClipboard12c5db)
  ///
  /// In en, this message translates to:
  /// **'Copied URL to clipboard'**
  String get scrCopiedUrlToClipboard12c5db;

  /// Localized screen string (scrNetworkAdapter79a3f5)
  ///
  /// In en, this message translates to:
  /// **'Network Adapter'**
  String get scrNetworkAdapter79a3f5;

  /// Localized screen string (scrCopyUrl1ad646)
  ///
  /// In en, this message translates to:
  /// **'Copy URL'**
  String get scrCopyUrl1ad646;

  /// Localized screen string (scrNoFilesOpenToPreview231b60)
  ///
  /// In en, this message translates to:
  /// **'No files open to preview'**
  String get scrNoFilesOpenToPreview231b60;

  /// Localized screen string (scrLivePreviewa62da9)
  ///
  /// In en, this message translates to:
  /// **'Live Preview'**
  String get scrLivePreviewa62da9;

  /// Localized screen string (scrDeviceSimulatorIphoneGalaxyIpada43ef6)
  ///
  /// In en, this message translates to:
  /// **'Device Simulator (iPhone, Galaxy, iPad)'**
  String get scrDeviceSimulatorIphoneGalaxyIpada43ef6;

  /// Localized screen string (scrGhpXxxxxxxxxxxxGithubPatXxxx888987)
  ///
  /// In en, this message translates to:
  /// **'ghp_xxxxxxxxxxxx / github_pat_xxxx'**
  String get scrGhpXxxxxxxxxxxxGithubPatXxxx888987;

  /// Localized screen string (scrOpenrouterApiKeySkOrV14cb859)
  ///
  /// In en, this message translates to:
  /// **'OpenRouter API Key (sk-or-v1-...)'**
  String get scrOpenrouterApiKeySkOrV14cb859;

  /// Localized screen string (scrGoogleGeminiApiKey8b5435)
  ///
  /// In en, this message translates to:
  /// **'Google Gemini API Key'**
  String get scrGoogleGeminiApiKey8b5435;

  /// Localized screen string (scrDeepseekApiKeyce51a0)
  ///
  /// In en, this message translates to:
  /// **'DeepSeek API Key'**
  String get scrDeepseekApiKeyce51a0;

  /// Localized screen string (scrOpenaiApiKeyed0504)
  ///
  /// In en, this message translates to:
  /// **'OpenAI API Key'**
  String get scrOpenaiApiKeyed0504;

  /// Localized screen string (scrAnthropicClaudeApiKeye0b9b6)
  ///
  /// In en, this message translates to:
  /// **'Anthropic Claude API Key'**
  String get scrAnthropicClaudeApiKeye0b9b6;

  /// Localized screen string (scrGroqApiKey1edb3d)
  ///
  /// In en, this message translates to:
  /// **'Groq API Key'**
  String get scrGroqApiKey1edb3d;

  /// Localized screen string (scrXaiGrokApiKey055efa)
  ///
  /// In en, this message translates to:
  /// **'xAI (Grok) API Key'**
  String get scrXaiGrokApiKey055efa;

  /// Localized screen string (scrMistralApiKey81c3ad)
  ///
  /// In en, this message translates to:
  /// **'Mistral API Key'**
  String get scrMistralApiKey81c3ad;

  /// Localized screen string (scrTabAutocompletef85f02)
  ///
  /// In en, this message translates to:
  /// **'Tab / Autocomplete'**
  String get scrTabAutocompletef85f02;

  /// Localized screen string (scrHoldCtrl0c459a)
  ///
  /// In en, this message translates to:
  /// **'Hold Ctrl'**
  String get scrHoldCtrl0c459a;

  /// Localized screen string (scrHoldAlt9544e9)
  ///
  /// In en, this message translates to:
  /// **'Hold Alt'**
  String get scrHoldAlt9544e9;

  /// Localized screen string (scrHoldShift2f4dec)
  ///
  /// In en, this message translates to:
  /// **'Hold Shift'**
  String get scrHoldShift2f4dec;

  /// Localized screen string (scrEnterConfirma7e58b)
  ///
  /// In en, this message translates to:
  /// **'Enter / Confirm'**
  String get scrEnterConfirma7e58b;

  /// Localized screen string (scrPasteFromClipboard361c71)
  ///
  /// In en, this message translates to:
  /// **'Paste from clipboard'**
  String get scrPasteFromClipboard361c71;

  /// Localized screen string (scrInterruptProcessCtrlC046af5)
  ///
  /// In en, this message translates to:
  /// **'Interrupt process (Ctrl+C)'**
  String get scrInterruptProcessCtrlC046af5;

  /// Localized screen string (scrUpHistory76d36e)
  ///
  /// In en, this message translates to:
  /// **'Up (History)'**
  String get scrUpHistory76d36e;

  /// Localized screen string (scrSearchLogs1b1751)
  ///
  /// In en, this message translates to:
  /// **'Search logs...'**
  String get scrSearchLogs1b1751;

  /// Localized screen string (scrNewTaskCronJob2ce82a)
  ///
  /// In en, this message translates to:
  /// **'New Task / Cron Job'**
  String get scrNewTaskCronJob2ce82a;

  /// Localized screen string (scrRecurringDailyCronJob06610e)
  ///
  /// In en, this message translates to:
  /// **'Recurring Daily Cron Job'**
  String get scrRecurringDailyCronJob06610e;

  /// Localized screen string (scrAddTask44e578)
  ///
  /// In en, this message translates to:
  /// **'Add Task'**
  String get scrAddTask44e578;

  /// Localized screen string (scrNoActiveTasksOrReminders9e9616)
  ///
  /// In en, this message translates to:
  /// **'No Active Tasks or Reminders'**
  String get scrNoActiveTasksOrReminders9e9616;

  /// Localized screen string (scrTaskTitleEGDrinkWaterbc0391)
  ///
  /// In en, this message translates to:
  /// **'Task Title (e.g. Drink Water)'**
  String get scrTaskTitleEGDrinkWaterbc0391;

  /// Localized screen string (scrPromptInstructionEGRemindMe42bd2d)
  ///
  /// In en, this message translates to:
  /// **'Prompt / Instruction (e.g. Remind me to drink water)'**
  String get scrPromptInstructionEGRemindMe42bd2d;

  /// Localized screen string (scrTelegramBridgeConfiguredc1f885)
  ///
  /// In en, this message translates to:
  /// **'Telegram bridge configured!'**
  String get scrTelegramBridgeConfiguredc1f885;

  /// Localized screen string (scrBotTokenFromBotfather7028e0)
  ///
  /// In en, this message translates to:
  /// **'Bot Token (from @BotFather)'**
  String get scrBotTokenFromBotfather7028e0;

  /// Localized screen string (scrAllowedChatIdOptionalFilter79d0a1)
  ///
  /// In en, this message translates to:
  /// **'Allowed Chat ID (optional filter)'**
  String get scrAllowedChatIdOptionalFilter79d0a1;

  /// Localized screen string (scrLeaveBlankToAllowAnyChat92a58a)
  ///
  /// In en, this message translates to:
  /// **'Leave blank to allow any chat, or restrict to your Telegram ID.'**
  String get scrLeaveBlankToAllowAnyChat92a58a;

  /// Localized screen string (scrMcpMarketplace3cd9c7)
  ///
  /// In en, this message translates to:
  /// **'MCP Marketplace'**
  String get scrMcpMarketplace3cd9c7;

  /// Localized screen string (scrReconnectAllc27d36)
  ///
  /// In en, this message translates to:
  /// **'Reconnect all'**
  String get scrReconnectAllc27d36;

  /// Localized screen string (scrStorageAccessFrameworkSaf50ac11)
  ///
  /// In en, this message translates to:
  /// **'Storage Access Framework (SAF)'**
  String get scrStorageAccessFrameworkSaf50ac11;

  /// Localized screen string (scrAgentMemoryRecall2bfa1b)
  ///
  /// In en, this message translates to:
  /// **'Agent Memory & Recall'**
  String get scrAgentMemoryRecall2bfa1b;

  /// Localized screen string (scrEnableLongTermRagMemoryStore73f349)
  ///
  /// In en, this message translates to:
  /// **'Enable Long-Term RAG Memory Store'**
  String get scrEnableLongTermRagMemoryStore73f349;

  /// Localized screen string (scr2Threadsf113dd)
  ///
  /// In en, this message translates to:
  /// **'2 threads'**
  String get scr2Threadsf113dd;

  /// Localized screen string (scr4Threadsa924fa)
  ///
  /// In en, this message translates to:
  /// **'4 threads'**
  String get scr4Threadsa924fa;

  /// Localized screen string (scr6Threadsf8fb37)
  ///
  /// In en, this message translates to:
  /// **'6 threads'**
  String get scr6Threadsf8fb37;

  /// Localized screen string (scr8Threads5795d5)
  ///
  /// In en, this message translates to:
  /// **'8 threads'**
  String get scr8Threads5795d5;

  /// Localized screen string (scrCpu0aa1cde)
  ///
  /// In en, this message translates to:
  /// **'CPU (0)'**
  String get scrCpu0aa1cde;

  /// Localized screen string (scr8Layers4c8ecb)
  ///
  /// In en, this message translates to:
  /// **'8 Layers'**
  String get scr8Layers4c8ecb;

  /// Localized screen string (scr16Layers09879c)
  ///
  /// In en, this message translates to:
  /// **'16 Layers'**
  String get scr16Layers09879c;

  /// Localized screen string (scr24Layers3619b2)
  ///
  /// In en, this message translates to:
  /// **'24 Layers'**
  String get scr24Layers3619b2;

  /// Localized screen string (scr32Layers81c43f)
  ///
  /// In en, this message translates to:
  /// **'32 Layers'**
  String get scr32Layers81c43f;

  /// Localized screen string (scr10Fast09026f)
  ///
  /// In en, this message translates to:
  /// **'10 (Fast)'**
  String get scr10Fast09026f;

  /// Localized screen string (scr20Balancedb48e84)
  ///
  /// In en, this message translates to:
  /// **'20 (Balanced)'**
  String get scr20Balancedb48e84;

  /// Localized screen string (scr30High257fd3)
  ///
  /// In en, this message translates to:
  /// **'30 (High)'**
  String get scr30High257fd3;

  /// Localized screen string (scr50Ultra377fcc)
  ///
  /// In en, this message translates to:
  /// **'50 (Ultra)'**
  String get scr50Ultra377fcc;

  /// Localized screen string (scr11Squarefb20a9)
  ///
  /// In en, this message translates to:
  /// **'1:1 Square'**
  String get scr11Squarefb20a9;

  /// Localized screen string (scr169Landscapecbee15)
  ///
  /// In en, this message translates to:
  /// **'16:9 Landscape'**
  String get scr169Landscapecbee15;

  /// Localized screen string (scr916Portrait9942b6)
  ///
  /// In en, this message translates to:
  /// **'9:16 Portrait'**
  String get scr916Portrait9942b6;

  /// Localized screen string (scrEulerA1c4180)
  ///
  /// In en, this message translates to:
  /// **'Euler A'**
  String get scrEulerA1c4180;

  /// Localized screen string (scrDpm2m9fb4d2)
  ///
  /// In en, this message translates to:
  /// **'DPM++ 2M'**
  String get scrDpm2m9fb4d2;

  /// Localized screen string (scrImportGgufModel49311e)
  ///
  /// In en, this message translates to:
  /// **'Import GGUF / Model'**
  String get scrImportGgufModel49311e;

  /// Localized screen string (scrPersonaName4a8baf)
  ///
  /// In en, this message translates to:
  /// **'Persona Name'**
  String get scrPersonaName4a8baf;

  /// Localized screen string (scrEGPythonExpert4fca29)
  ///
  /// In en, this message translates to:
  /// **'e.g. Python Expert'**
  String get scrEGPythonExpert4fca29;

  /// Localized screen string (scrSystemPromptInstructions6f7595)
  ///
  /// In en, this message translates to:
  /// **'System Prompt Instructions'**
  String get scrSystemPromptInstructions6f7595;

  /// Localized screen string (scrYouAreAnExpertPythonEngineerc7c260)
  ///
  /// In en, this message translates to:
  /// **'You are an expert Python engineer...'**
  String get scrYouAreAnExpertPythonEngineerc7c260;

  /// Localized screen string (scrWipeAllAppDataa3403e)
  ///
  /// In en, this message translates to:
  /// **'Wipe All App Data?'**
  String get scrWipeAllAppDataa3403e;

  /// Localized screen string (scrWipeEverything68c59b)
  ///
  /// In en, this message translates to:
  /// **'Wipe Everything'**
  String get scrWipeEverything68c59b;

  /// Localized screen string (scrAllChatHistoryWipedCleanly0d53ed)
  ///
  /// In en, this message translates to:
  /// **'All chat history wiped cleanly.'**
  String get scrAllChatHistoryWipedCleanly0d53ed;

  /// Localized screen string (scrVersion100Build19ef9ff)
  ///
  /// In en, this message translates to:
  /// **'Version 1.0.0 (Build 1)'**
  String get scrVersion100Build19ef9ff;

  /// Localized screen string (scrWipeAllLocalData4d16fb)
  ///
  /// In en, this message translates to:
  /// **'Wipe All Local Data'**
  String get scrWipeAllLocalData4d16fb;

  /// Localized screen string (scrHermesMemoryUpdatedSuccessfully843899)
  ///
  /// In en, this message translates to:
  /// **'Hermes memory updated successfully!'**
  String get scrHermesMemoryUpdatedSuccessfully843899;

  /// Localized screen string (scrResetEvolutionMemory3ece62)
  ///
  /// In en, this message translates to:
  /// **'Reset Evolution Memory?'**
  String get scrResetEvolutionMemory3ece62;

  /// Localized screen string (scrMemoryResetToCleanDefaults07ce20)
  ///
  /// In en, this message translates to:
  /// **'Memory reset to clean defaults.'**
  String get scrMemoryResetToCleanDefaults07ce20;

  /// Localized screen string (scrResetMemoryToDefaultsf56fd0)
  ///
  /// In en, this message translates to:
  /// **'Reset Memory to Defaults'**
  String get scrResetMemoryToDefaultsf56fd0;

  /// Localized screen string (scrSystemPersonas7d1565)
  ///
  /// In en, this message translates to:
  /// **'System Personas'**
  String get scrSystemPersonas7d1565;

  /// Localized screen string (scrMakeDefault99e945)
  ///
  /// In en, this message translates to:
  /// **'Make Default'**
  String get scrMakeDefault99e945;

  /// Localized screen string (scrGenerationParametersSaved461ab5)
  ///
  /// In en, this message translates to:
  /// **'Generation parameters saved!'**
  String get scrGenerationParametersSaved461ab5;

  /// Localized screen string (scrGlobalSystemPromptOptionalbe8e4d)
  ///
  /// In en, this message translates to:
  /// **'Global System Prompt (optional)'**
  String get scrGlobalSystemPromptOptionalbe8e4d;

  /// Localized screen string (scrDefaultGlobalInstructionsPrependedToAll00ce2d)
  ///
  /// In en, this message translates to:
  /// **'Default global instructions prepended to all chats...'**
  String get scrDefaultGlobalInstructionsPrependedToAll00ce2d;

  /// Localized screen string (scrMakeDefaultProvideraed357)
  ///
  /// In en, this message translates to:
  /// **'Make Default Provider'**
  String get scrMakeDefaultProvideraed357;

  /// Localized screen string (scrProviderTyped67c82)
  ///
  /// In en, this message translates to:
  /// **'Provider Type'**
  String get scrProviderTyped67c82;

  /// Localized screen string (scrDisplayName8d6b34)
  ///
  /// In en, this message translates to:
  /// **'Display Name'**
  String get scrDisplayName8d6b34;

  /// Localized screen string (scrBaseUrl1dbd61)
  ///
  /// In en, this message translates to:
  /// **'Base URL'**
  String get scrBaseUrl1dbd61;

  /// Localized screen string (scrModelNameId66e1ea)
  ///
  /// In en, this message translates to:
  /// **'Model Name / ID'**
  String get scrModelNameId66e1ea;

  /// Localized screen string (scrEGGpt4oOpencodeZenbf7902)
  ///
  /// In en, this message translates to:
  /// **'e.g. gpt-4o, opencode-zen'**
  String get scrEGGpt4oOpencodeZenbf7902;

  /// Localized screen string (scrAutoExtractedAccessTokenFromCallback773cab)
  ///
  /// In en, this message translates to:
  /// **'✨ Auto-extracted access token from callback URL!'**
  String get scrAutoExtractedAccessTokenFromCallback773cab;

  /// Localized screen string (scrFastmcpCalcfa794d)
  ///
  /// In en, this message translates to:
  /// **'FastMCP Calc'**
  String get scrFastmcpCalcfa794d;

  /// Localized screen string (scrPcToolsSse983c70)
  ///
  /// In en, this message translates to:
  /// **'PC Tools (SSE)'**
  String get scrPcToolsSse983c70;

  /// Localized screen string (scrNotionMcpfddf9b)
  ///
  /// In en, this message translates to:
  /// **'Notion MCP'**
  String get scrNotionMcpfddf9b;

  /// Localized screen string (scrGithubMcp8d959f)
  ///
  /// In en, this message translates to:
  /// **'GitHub MCP'**
  String get scrGithubMcp8d959f;

  /// Localized screen string (scrLinearMcp548d2e)
  ///
  /// In en, this message translates to:
  /// **'Linear MCP'**
  String get scrLinearMcp548d2e;

  /// Localized screen string (scrLocalMemory1c25a1)
  ///
  /// In en, this message translates to:
  /// **'Local Memory'**
  String get scrLocalMemory1c25a1;

  /// Localized screen string (scrServerNameOptional44927d)
  ///
  /// In en, this message translates to:
  /// **'Server Name (optional)'**
  String get scrServerNameOptional44927d;

  /// Localized screen string (scrEGLinearMcpNotionMcp27e6f7)
  ///
  /// In en, this message translates to:
  /// **'e.g. Linear MCP / Notion MCP / GitHub MCP'**
  String get scrEGLinearMcpNotionMcp27e6f7;

  /// Localized screen string (scrServerUrl1d5d1e)
  ///
  /// In en, this message translates to:
  /// **'Server URL'**
  String get scrServerUrl1d5d1e;

  /// Localized screen string (scrHeaderKeyName981a3b)
  ///
  /// In en, this message translates to:
  /// **'Header Key Name'**
  String get scrHeaderKeyName981a3b;

  /// Localized screen string (scrEGXApiKeyNotion114800)
  ///
  /// In en, this message translates to:
  /// **'e.g. X-API-Key, Notion-Version'**
  String get scrEGXApiKeyNotion114800;

  /// Localized screen string (scrPasteTokene4e79a)
  ///
  /// In en, this message translates to:
  /// **'Paste Token'**
  String get scrPasteTokene4e79a;

  /// Localized screen string (scrOauthAuthorizationUrlPortal502dee)
  ///
  /// In en, this message translates to:
  /// **'OAuth Authorization URL / Portal'**
  String get scrOauthAuthorizationUrlPortal502dee;

  /// Localized screen string (scrAccessTokenOrRedirectCallbackUrl27da2d)
  ///
  /// In en, this message translates to:
  /// **'Access Token OR Redirect Callback URL'**
  String get scrAccessTokenOrRedirectCallbackUrl27da2d;

  /// Localized screen string (scrPasteAutoExtractToken52b272)
  ///
  /// In en, this message translates to:
  /// **'Paste & Auto-Extract Token'**
  String get scrPasteAutoExtractToken52b272;

  /// Localized screen string (scrToggleMcpServers51b281)
  ///
  /// In en, this message translates to:
  /// **'Toggle MCP servers'**
  String get scrToggleMcpServers51b281;

  /// Localized screen string (scrOpenInEditore7f612)
  ///
  /// In en, this message translates to:
  /// **'Open in Editor'**
  String get scrOpenInEditore7f612;

  /// Localized screen string (scrFileDoesNotExist45372e)
  ///
  /// In en, this message translates to:
  /// **'File does not exist'**
  String get scrFileDoesNotExist45372e;

  /// Localized screen string (scrExtractZipe03f9b)
  ///
  /// In en, this message translates to:
  /// **'Extract ZIP'**
  String get scrExtractZipe03f9b;

  /// Localized screen string (scrCompressToZiped33ff)
  ///
  /// In en, this message translates to:
  /// **'Compress to ZIP'**
  String get scrCompressToZiped33ff;

  /// Localized screen string (scrClosePreviewed326d)
  ///
  /// In en, this message translates to:
  /// **'Close Preview'**
  String get scrClosePreviewed326d;

  /// Localized screen string (scrSortFiles0251b8)
  ///
  /// In en, this message translates to:
  /// **'Sort Files'**
  String get scrSortFiles0251b8;

  /// Localized screen string (scrSearchInFolder463d56)
  ///
  /// In en, this message translates to:
  /// **'Search in folder...'**
  String get scrSearchInFolder463d56;

  /// Localized screen string (scrScanProject997f01)
  ///
  /// In en, this message translates to:
  /// **'Scan Project'**
  String get scrScanProject997f01;

  /// Localized screen string (scrPreviousMatch2504a1)
  ///
  /// In en, this message translates to:
  /// **'Previous Match'**
  String get scrPreviousMatch2504a1;

  /// Localized screen string (scrNextMatch7b9643)
  ///
  /// In en, this message translates to:
  /// **'Next Match'**
  String get scrNextMatch7b9643;

  /// Localized screen string (scrToggleReplacebcfb9c)
  ///
  /// In en, this message translates to:
  /// **'Toggle Replace'**
  String get scrToggleReplacebcfb9c;

  /// Localized screen string (scrReplaceCurrentae13d7)
  ///
  /// In en, this message translates to:
  /// **'Replace Current'**
  String get scrReplaceCurrentae13d7;

  /// Localized screen string (scrReplaceAll9bc1c6)
  ///
  /// In en, this message translates to:
  /// **'Replace All'**
  String get scrReplaceAll9bc1c6;

  /// Localized screen string (scrOpenAtLeast2FilesTo71f9ee)
  ///
  /// In en, this message translates to:
  /// **'Open at least 2 files to use split view'**
  String get scrOpenAtLeast2FilesTo71f9ee;

  /// Localized screen string (scrForcePush87477f)
  ///
  /// In en, this message translates to:
  /// **'Force Push'**
  String get scrForcePush87477f;

  /// Localized screen string (scrOpenASqliteDatabase26ac1f)
  ///
  /// In en, this message translates to:
  /// **'Open a SQLite database'**
  String get scrOpenASqliteDatabase26ac1f;

  /// Localized screen string (scrBrowseFiles91b808)
  ///
  /// In en, this message translates to:
  /// **'Browse Files'**
  String get scrBrowseFiles91b808;

  /// Localized screen string (scrSelectFromTableName9c24ea)
  ///
  /// In en, this message translates to:
  /// **'SELECT * FROM table_name'**
  String get scrSelectFromTableName9c24ea;

  /// Localized screen string (scrRegularExpression469415)
  ///
  /// In en, this message translates to:
  /// **'Regular Expression'**
  String get scrRegularExpression469415;

  /// Localized screen string (scrICaseInsensitive618b07)
  ///
  /// In en, this message translates to:
  /// **'i (Case-Insensitive)'**
  String get scrICaseInsensitive618b07;

  /// Localized screen string (scrMMultiLine4c31cd)
  ///
  /// In en, this message translates to:
  /// **'m (Multi-Line)'**
  String get scrMMultiLine4c31cd;

  /// Localized screen string (scrSDotAll6c8dc6)
  ///
  /// In en, this message translates to:
  /// **'s (Dot-All)'**
  String get scrSDotAll6c8dc6;

  /// Localized screen string (scrTestStringa5103f)
  ///
  /// In en, this message translates to:
  /// **'Test String'**
  String get scrTestStringa5103f;

  /// Localized screen string (scrEnterRegexPattern4f16a7)
  ///
  /// In en, this message translates to:
  /// **'Enter regex pattern...'**
  String get scrEnterRegexPattern4f16a7;

  /// Localized screen string (scrEnterTestStringcc7e1a)
  ///
  /// In en, this message translates to:
  /// **'Enter test string...'**
  String get scrEnterTestStringcc7e1a;

  /// Localized screen string (scrEnterTextf211cc)
  ///
  /// In en, this message translates to:
  /// **'Enter text...'**
  String get scrEnterTextf211cc;

  /// Localized screen string (scrRetrySetupbdcb0f)
  ///
  /// In en, this message translates to:
  /// **'Retry Setup'**
  String get scrRetrySetupbdcb0f;

  /// Localized screen string (scrCopiedToClipboard0e7383)
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get scrCopiedToClipboard0e7383;

  /// Localized screen string (scrSendRequest590b37)
  ///
  /// In en, this message translates to:
  /// **'Send Request'**
  String get scrSendRequest590b37;

  /// Localized screen string (scrRequestBodyJsonf8d74a)
  ///
  /// In en, this message translates to:
  /// **'Request body (JSON)'**
  String get scrRequestBodyJsonf8d74a;

  /// Localized screen string (scrCopyResponsefab0fa)
  ///
  /// In en, this message translates to:
  /// **'Copy response'**
  String get scrCopyResponsefab0fa;

  /// Localized screen string (scrCodeCopiedToClipboard7b46fa)
  ///
  /// In en, this message translates to:
  /// **'Code copied to clipboard'**
  String get scrCodeCopiedToClipboard7b46fa;

  /// Localized screen string (scrОбновитьСтраницу30278b)
  ///
  /// In en, this message translates to:
  /// **'Refresh page'**
  String get scrAuto30278b;

  /// Localized screen string (scrКлонироватьПоUrlef590d)
  ///
  /// In en, this message translates to:
  /// **'Clone by URL'**
  String get scrAutoef590d;

  /// Localized screen string (scrСоздатьТокенВБраузере1Кликb3fd71)
  ///
  /// In en, this message translates to:
  /// **'Create token in browser (1 click)'**
  String get scrAutob3fd71;

  /// Localized screen string (scrКлонироватьПубличныйРепозиторийПоСсылкеa3cf8d)
  ///
  /// In en, this message translates to:
  /// **'Clone public repository by link'**
  String get scrAutoa3cf8d;

  /// Localized screen string (scrКлонироватьПоUrlOwnerRepo90edc1)
  ///
  /// In en, this message translates to:
  /// **'Clone by URL / owner/repo'**
  String get scrAuto90edc1;

  /// Localized screen string (scrСкачатьПолностью9da8b4)
  ///
  /// In en, this message translates to:
  /// **'Download all'**
  String get scrAuto9da8b4;

  /// Localized screen string (scrПоискРепозиториевИлиВставьтеUrl8051f2)
  ///
  /// In en, this message translates to:
  /// **'Search repositories or paste URL…'**
  String get scrAuto8051f2;

  /// Localized screen string (scrВеткаНеобязательноНапримерMain9b55d0)
  ///
  /// In en, this message translates to:
  /// **'Branch (optional, e.g. main)'**
  String get scrAuto9b55d0;

  /// Localized screen string (scrВставитьИзБуфераОбменаcb2447)
  ///
  /// In en, this message translates to:
  /// **'Paste from clipboard'**
  String get scrAutocb2447;

  /// Localized screen string (scrПроверитьОбновленияПакетовaf4603)
  ///
  /// In en, this message translates to:
  /// **'Check for package updates'**
  String get scrAutoaf4603;

  /// Localized screen string (scrОбновитьПакет22b8b5)
  ///
  /// In en, this message translates to:
  /// **'Update package'**
  String get scrAuto22b8b5;

  /// Localized screen string (scrСоздатьПлагин35b97b)
  ///
  /// In en, this message translates to:
  /// **'Create plugin'**
  String get scrAuto35b97b;

  /// Localized screen string (scrРедактироватьКодbd829e)
  ///
  /// In en, this message translates to:
  /// **'Edit code'**
  String get scrAutobd829e;

  /// Localized screen string (scrУдалитьПлагин3aac83)
  ///
  /// In en, this message translates to:
  /// **'Delete plugin?'**
  String get scrAuto3aac83;

  /// Localized screen string (scrУдалитьПлагин6331bf)
  ///
  /// In en, this message translates to:
  /// **'Delete plugin'**
  String get scrAuto6331bf;

  /// Localized screen string (scrНазваниеПлагина5f6218)
  ///
  /// In en, this message translates to:
  /// **'Plugin name'**
  String get scrAuto5f6218;

  /// Localized screen string (scrMarkdownСкопированВБуферОбменаcf8a38)
  ///
  /// In en, this message translates to:
  /// **'Markdown copied to clipboard'**
  String get scrAutocf8a38;

  /// Localized screen string (scrОткрытьРедакторf5f69b)
  ///
  /// In en, this message translates to:
  /// **'Open editor'**
  String get scrAutof5f69b;

  /// Localized screen string (scrКопироватьMarkdownedd9ba)
  ///
  /// In en, this message translates to:
  /// **'Copy Markdown'**
  String get scrAutoedd9ba;

  /// Localized screen string (scrТекстОшибкиСкопирован780f33)
  ///
  /// In en, this message translates to:
  /// **'Error text copied'**
  String get scrAuto780f33;

  /// Localized screen string (scrЗаписьСкопирована7f8ef7)
  ///
  /// In en, this message translates to:
  /// **'Entry copied'**
  String get scrAuto7f8ef7;

  /// Localized screen string (scrФоноваяПамятьОчищена042814)
  ///
  /// In en, this message translates to:
  /// **'Background memory cleared'**
  String get scrAuto042814;

  /// Localized screen string (scrЛогиСкопированыВБуфер86485c)
  ///
  /// In en, this message translates to:
  /// **'Logs copied to clipboard'**
  String get scrAuto86485c;

  /// Localized screen string (scrПоискПоЛогамa51b48)
  ///
  /// In en, this message translates to:
  /// **'Search logs…'**
  String get scrAutoa51b48;

  /// Localized screen string (scrHexСкопированe0dd3d)
  ///
  /// In en, this message translates to:
  /// **'HEX copied'**
  String get scrAutoe0dd3d;

  /// Localized screen string (scrВставитьHex8341cd)
  ///
  /// In en, this message translates to:
  /// **'Paste HEX'**
  String get scrAuto8341cd;

  /// Localized screen string (scrВставитьColor051263)
  ///
  /// In en, this message translates to:
  /// **'Paste Color()'**
  String get scrAuto051263;

  /// Localized screen string (scrСкопироватьHexb9a1cb)
  ///
  /// In en, this message translates to:
  /// **'Copy HEX'**
  String get scrAutob9a1cb;

  /// Localized screen string (scrShaКоммитаСкопирован1d8f49)
  ///
  /// In en, this message translates to:
  /// **'Commit SHA copied!'**
  String get scrAuto1d8f49;

  /// Localized screen string (scrDiffИИзмененияВФайлахf671df)
  ///
  /// In en, this message translates to:
  /// **'DIFF AND FILE CHANGES:'**
  String get scrAutof671df;

  /// Localized screen string (scrGitGraphВсеВеткиcee413)
  ///
  /// In en, this message translates to:
  /// **'Git Graph (All branches)'**
  String get scrAutocee413;

  /// Localized screen string (scrКоммитыНеНайдены181337)
  ///
  /// In en, this message translates to:
  /// **'No commits found'**
  String get scrAuto181337;

  /// Localized screen string (scrСкопироватьSha10a0b9)
  ///
  /// In en, this message translates to:
  /// **'Copy SHA'**
  String get scrAuto10a0b9;

  /// Localized screen string (scrОбновитьДеревоGit6c9b40)
  ///
  /// In en, this message translates to:
  /// **'Refresh Git tree'**
  String get scrAuto6c9b40;

  /// Localized screen string (scrПоискПоСообщениямАвторуShaИли80a8ba)
  ///
  /// In en, this message translates to:
  /// **'Search by message, author, SHA or branch…'**
  String get scrAuto80a8ba;

  /// Localized screen string (scrОбновитьДанные198429)
  ///
  /// In en, this message translates to:
  /// **'Refresh data'**
  String get scrAuto198429;

  /// No description provided for @apkBuildTab.
  ///
  /// In en, this message translates to:
  /// **'APK Build'**
  String get apkBuildTab;

  /// No description provided for @apkBuildSetTitle.
  ///
  /// In en, this message translates to:
  /// **'Flutter APK build set'**
  String get apkBuildSetTitle;

  /// No description provided for @apkBuildSetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Only the tools required to build a Flutter release APK on this device.'**
  String get apkBuildSetSubtitle;

  /// No description provided for @apkBuildCheckAction.
  ///
  /// In en, this message translates to:
  /// **'Check set'**
  String get apkBuildCheckAction;

  /// No description provided for @apkBuildAllReady.
  ///
  /// In en, this message translates to:
  /// **'All build tools are installed.'**
  String get apkBuildAllReady;

  /// Count of missing APK build tools
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{All build tools are installed} one{# tool missing} other{# tools missing}}'**
  String apkBuildMissingCount(int count);

  /// No description provided for @apkBuildInstallAndCheck.
  ///
  /// In en, this message translates to:
  /// **'Install and check'**
  String get apkBuildInstallAndCheck;

  /// No description provided for @apkBuildLogToggle.
  ///
  /// In en, this message translates to:
  /// **'Show raw build log'**
  String get apkBuildLogToggle;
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
      <String>['en', 'es', 'fr', 'ru', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'ru':
      return AppLocalizationsRu();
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
