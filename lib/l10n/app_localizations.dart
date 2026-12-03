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
