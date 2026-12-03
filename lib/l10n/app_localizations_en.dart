// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'QuantumIDE';

  @override
  String get explorer => 'Explorer';

  @override
  String get newFile => 'New File';

  @override
  String get newFolder => 'New Folder';

  @override
  String get refresh => 'Refresh';

  @override
  String get rename => 'Rename';

  @override
  String get delete => 'Delete';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get create => 'Create';

  @override
  String get projectNotOpened => 'Project not opened';

  @override
  String get selectFileToStart =>
      'Select a file in the explorer to start working';

  @override
  String get openExplorer => 'Open Explorer';

  @override
  String get confirmDelete => 'Confirm Delete';

  @override
  String areYouSureDelete(String name) {
    return 'Are you sure you want to delete $name?';
  }

  @override
  String get terminal => 'Terminal';

  @override
  String get run => 'Run';

  @override
  String get build => 'Build';

  @override
  String get aiAgent => 'AI Agent';

  @override
  String get servers => 'Servers';

  @override
  String get buildLogs => 'Build logs';

  @override
  String get appLogs => 'App Logs';

  @override
  String get copy => 'Copy';

  @override
  String get stop => 'Stop';

  @override
  String get hotReload => 'Hot Reload';

  @override
  String get clear => 'Clear';

  @override
  String get runProject => 'Run Project';

  @override
  String get pubGet => 'Pub Get';

  @override
  String get setupSdk => 'Setup SDK';

  @override
  String get clean => 'Clean';

  @override
  String get buildApk => 'Build APK';

  @override
  String get welcomeMessage => 'Welcome to your premium environment.';

  @override
  String get typeRunToStart => 'Type run to start your project.';

  @override
  String get settings => 'Settings';

  @override
  String get interfaceAndLocalization => 'Interface & Localization';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get darkTheme => 'Dark Theme';

  @override
  String get lightTheme => 'Light Theme';

  @override
  String get colorPalette => 'Color Palette';

  @override
  String get customColor => 'Custom Color';

  @override
  String get accentColor => 'Accent Color';

  @override
  String get projectIcon => 'Project Icon';

  @override
  String get defaultAccent => 'Default';

  @override
  String get codeEditor => 'Code Editor';

  @override
  String get editorFontSize => 'Editor Font Size';

  @override
  String get autoCompletion => 'Auto-completion';

  @override
  String get showCodeHints => 'Show code hints';

  @override
  String get aiAutoCompletion => 'AI Auto-completion';

  @override
  String get geminiCodeGeneration => 'Gemini code generation';

  @override
  String get wordWrap => 'Word Wrap';

  @override
  String get wordWrapDescription => 'Soft wrap lines in editor';

  @override
  String get lineNumbers => 'Line Numbers';

  @override
  String get showLineNumbers => 'Show line numbers';

  @override
  String get minimap => 'Minimap';

  @override
  String get showMinimap => 'Show editor minimap';

  @override
  String get autoSave => 'Auto-save';

  @override
  String get autoSaveDescription => 'Save changes after 2s';

  @override
  String get terminalFontSize => 'Terminal Font Size';

  @override
  String get terminalTheme => 'Terminal Theme';

  @override
  String get toolsAndAi => 'Tools & AI';

  @override
  String get aiProviders => 'AI Providers';

  @override
  String get aiProvidersSubtitle => 'Gemini, OpenAI, Ollama etc.';

  @override
  String get ubuntuPackages => 'Ubuntu Packages';

  @override
  String get manageCliTools => 'Manage CLI tools';

  @override
  String get hosts => 'Hosts';

  @override
  String get localRemoteHosts => 'Local/remote hosts';

  @override
  String get system => 'System';

  @override
  String get showHiddenFiles => 'Show Hidden Files';

  @override
  String get showHiddenFilesDescription => 'Show .* files';

  @override
  String get vibration => 'Vibration';

  @override
  String get hapticFeedback => 'Haptic feedback';

  @override
  String get aboutApp => 'About App';

  @override
  String get aboutAppSubtitle => 'Quantum IDE v1.0.0';

  @override
  String get selectPalette => 'Select Palette';

  @override
  String get close => 'Close';

  @override
  String get resetToDefault => 'Reset to Default';

  @override
  String get aboutDialogContent =>
      'AI-powered mobile IDE built with Flutter.\n© 2026 Quantum IDE';

  @override
  String get ubuntuDarkPurple => 'Ubuntu Dark Purple';

  @override
  String get pureDark => 'Pure Dark';

  @override
  String get searchProjects => 'Search projects...';

  @override
  String get open => 'Open';

  @override
  String get market => 'Market';

  @override
  String projectsHeader(int count) {
    return 'Projects ($count)';
  }

  @override
  String get noProjects => 'No projects';

  @override
  String get nothingFound => 'Nothing found';

  @override
  String get createFirstProject => 'Create first project';

  @override
  String get projectActions => 'Project Actions';

  @override
  String get fixAndroidBuild => 'Fix Android Build (AGP + compileSdk)';

  @override
  String get patchAndroidBuildDescription =>
      'Patch android-36 / AGP 8.7.3 / compileSdk 35';

  @override
  String get buildApkDescription => 'flutter build apk --debug';

  @override
  String apkBuildFixed(String name) {
    return '✅ Android build files fixed for \"$name\"';
  }

  @override
  String confirmDeleteTitle(String name) {
    return 'Confirm Delete';
  }

  @override
  String get confirmDeleteMessage =>
      'Delete only from the list or delete files as well?';

  @override
  String get deleteFromListOnly => 'From list';

  @override
  String get deleteFromDisk => 'From disk';

  @override
  String get projectSettings => 'Project Settings';

  @override
  String get createProject => 'Create Project';

  @override
  String get projectName => 'Project Name';

  @override
  String get projectType => 'PROJECT TYPE';

  @override
  String get androidCompileSdkVersion => 'ANDROID compileSdk VERSION';

  @override
  String get defaultSdkVersion => 'Default: 35';

  @override
  String get targetPlatforms => 'TARGET DEVICES / PLATFORMS';

  @override
  String get saveAction => 'Save';

  @override
  String get code => 'Code';

  @override
  String get preview => 'Preview';

  @override
  String get fastCommands => 'QUICK COMMANDS';

  @override
  String get serverAddress => 'Server Address';

  @override
  String copied(String value) {
    return 'Copied: $value';
  }

  @override
  String get stopServer => 'Stop';

  @override
  String get command => 'COMMAND';

  @override
  String get serverStarted => 'Server Started';

  @override
  String get openAddressInBrowser => 'Open this address in Android browser';

  @override
  String get copyUrl => 'Copy URL';

  @override
  String get openProjectToSeeCommands => 'Open a project to see run commands';

  @override
  String get running => 'Running...';

  @override
  String get chat => 'Chat';

  @override
  String get agents => 'Agents';

  @override
  String askAiHint(String provider) {
    return 'Ask $provider...';
  }

  @override
  String get selectModel => 'Select Model';

  @override
  String get clearHistory => 'Clear History';

  @override
  String get askAboutCode => 'Ask about the code';

  @override
  String get you => 'You';

  @override
  String workingOnFile(String file, String code, String question) {
    return 'I\'m working on the file: $file. \nHere is its content:\n```\n$code\n```\n\nMy question: $question';
  }

  @override
  String get aiAskDialogTitle => 'AI Agent Query';

  @override
  String aiAskFolder(String name) {
    return 'Folder: $name';
  }

  @override
  String aiAskFile(String name) {
    return 'File: $name';
  }

  @override
  String get aiAskFolderHint =>
      'Describe the task (e.g. \"create a controller\", \"add a data model\"...)';

  @override
  String get aiAskFileHint =>
      'What needs to be done? (e.g. \"add email validation\", \"optimize method\"...)';

  @override
  String get decline => 'Decline';

  @override
  String get apply => 'Apply';

  @override
  String get showChanges => 'Show changes';

  @override
  String changesInFile(String name) {
    return 'Changes in $name';
  }

  @override
  String get noFilesFound => 'No files found';

  @override
  String get retry => 'Retry';

  @override
  String errorOccurred(String error) {
    return 'Error: $error';
  }

  @override
  String get aiProvidersInfo =>
      'Add API keys for different AI providers. Local models (Ollama/LM Studio) do not require a key.';

  @override
  String get activeProvider => 'Active Provider';

  @override
  String get requiresApiKeyLabel => 'Requires API Key';

  @override
  String get localNoKey => 'Local — no key';

  @override
  String get activeCaps => 'ACTIVE';

  @override
  String get apiKeyLabel => 'API Key';

  @override
  String get keySaved => 'API key saved';

  @override
  String get urlSaved => 'URL saved';

  @override
  String get serverUrlLabel => 'Server URL';

  @override
  String get ollamaPhoneHint =>
      '💡 To connect from a phone, use your computer\'s IP (e.g. http://192.168.1.10:11434)';

  @override
  String get modelLabel => 'MODEL';

  @override
  String get searching => 'Searching...';

  @override
  String get findModels => 'Find Models';

  @override
  String get searchModelHint => 'Search model (qwen, gemini, free...)';

  @override
  String get customModelHint => 'Or enter model name manually...';

  @override
  String modelInstalled(String name) {
    return 'Model set to $name';
  }

  @override
  String get modelsNotFound => 'No models found. Click \"Find Models\".';

  @override
  String get available => 'Available';

  @override
  String get quotaLimit => 'Quota limit / high load';

  @override
  String get unavailable => 'Unavailable';

  @override
  String get availableCaps => 'AVAILABLE';

  @override
  String get activateProvider => 'Activate Provider';

  @override
  String providerActivated(String name) {
    return '$name activated';
  }

  @override
  String get send => 'Send';

  @override
  String get acceptAll => 'Accept all';

  @override
  String get rejectAll => 'Reject all';

  @override
  String get projectAnalysis => 'Project Analysis';

  @override
  String problemsFound(int count, int errors, int warnings) {
    return 'Problems found: $count ($errors errors, $warnings warnings)';
  }

  @override
  String get fixWithAi => 'Fix with AI';

  @override
  String runningCommand(String command) {
    return 'RUNNING COMMAND';
  }

  @override
  String applyingChange(String path) {
    return 'Applying change: $path...';
  }

  @override
  String fileSuccessfullyWritten(String path) {
    return 'File $path successfully written.';
  }

  @override
  String fileSuccessfullyDeleted(String path) {
    return 'File $path successfully deleted.';
  }

  @override
  String commandExecutedResult(String command, String result) {
    return 'Command \"$command\" executed. Result:\n$result';
  }

  @override
  String commandSentToTerminal(String command) {
    return 'Command \"$command\" sent to terminal.';
  }

  @override
  String unknownActionType(String type) {
    return 'Unknown action type: $type';
  }

  @override
  String failedToApplyAction(String error) {
    return 'Failed to apply action: $error';
  }

  @override
  String get noErrorsFound => 'No errors found';

  @override
  String get noErrorsDescription =>
      'Code analyzer checked your project. No issues or warnings found.';

  @override
  String get closeProject => 'Close Project';

  @override
  String get closeProjectConfirm =>
      'Are you sure you want to close this project?';

  @override
  String get sortByName => 'By Name';

  @override
  String get sortBySize => 'By Size';

  @override
  String get sortByDate => 'By Date';

  @override
  String get goToDefinition => 'Go to Definition';

  @override
  String get documentation => 'Documentation';

  @override
  String get usages => 'Usages';

  @override
  String get cut => 'Cut';

  @override
  String get paste => 'Paste';

  @override
  String get selectAll => 'Select All';

  @override
  String get line => 'Line';

  @override
  String get column => 'Column';

  @override
  String get info => 'Info';

  @override
  String get ok => 'OK';

  @override
  String get problems => 'Problems';

  @override
  String get packages => 'Packages';

  @override
  String get tools => 'Tools';

  @override
  String get searchFiles => 'Search files...';

  @override
  String get imageLoadError => 'Error loading image';

  @override
  String get unsaved => 'Unsaved';

  @override
  String get saved => 'Saved';

  @override
  String lineCol(int line, int col) {
    return 'Ln $line, Col $col';
  }

  @override
  String get noOpenFiles => 'No open files in editor';

  @override
  String get fileNotFoundOnDisk => 'File not found on disk';

  @override
  String parsingError(String error) {
    return 'Parsing error: $error';
  }

  @override
  String get outlineEmptyOrUnsupported => 'Outline empty or unsupported';

  @override
  String outlineHeader(String filename) {
    return 'Structure: $filename';
  }

  @override
  String get projectFolderNotFound => 'Project folder not found';

  @override
  String get rootFiles => '[Files in root]';

  @override
  String scanningError(String error) {
    return 'Scanning error: $error';
  }

  @override
  String get deleteFileConfirmTitle => 'Delete File';

  @override
  String deleteFileConfirmMessage(String name, String size) {
    return 'Are you sure you want to permanently delete file:\n\n$name\nSize: $size?';
  }

  @override
  String get fileDeletedSuccess => 'File deleted successfully';

  @override
  String deleteFileError(String error) {
    return 'Delete error: $error';
  }

  @override
  String get diskSpaceAnalysis => 'Disk space analysis...';

  @override
  String get projectFolderEmpty => 'Project folder empty';

  @override
  String get projectSize => 'Project size:';

  @override
  String get folderDistribution => 'Folder Distribution';

  @override
  String get topHeavyFiles => 'Top 10 Heavy Files';

  @override
  String get noHeavyFiles => 'No heavy files';

  @override
  String get searchPlaceholder => 'Search contents...';

  @override
  String get searchCaseSensitive => 'Case sensitive';

  @override
  String get searchWholeWord => 'Whole word';

  @override
  String get searchRegex => 'Regular expression';

  @override
  String get searchInvalidRegex => 'Invalid regular expression';

  @override
  String get searchNoMatches => 'No matches found';

  @override
  String searchMatchesFound(int matches, int files) {
    return 'Found $matches matches in $files files';
  }

  @override
  String searchError(String error) {
    return 'Search error: $error';
  }

  @override
  String get searchingInProgress => 'Searching...';

  @override
  String get searchPrompt => 'Enter query to search';

  @override
  String get apkSigner => 'APK Signer';

  @override
  String get createKeystore => 'Create Keystore';

  @override
  String get stepSelectApk => 'Step 1: Select APK to sign';

  @override
  String get selectApk => 'Select APK';

  @override
  String get selectCustomPath => 'Specify custom path...';

  @override
  String get apkPathHint => 'Full path to APK file on device';

  @override
  String get stepSelectKeystore => 'Step 2: Select Keystore';

  @override
  String get selectKeystore => 'Select Keystore';

  @override
  String get keystorePathHint => 'Full path to .jks/.keystore file';

  @override
  String get stepSignSettings => 'Step 3: Signing settings';

  @override
  String get keystorePassword => 'Keystore password';

  @override
  String get keyAlias => 'Key Alias';

  @override
  String get keyAliasPassword => 'Key Alias password';

  @override
  String get outputApkName => 'Output APK filename';

  @override
  String get signApkButton => 'Sign APK';

  @override
  String get install => 'Install';

  @override
  String get refreshProjectFiles => 'Refresh project files list';

  @override
  String get newKeystoreParams => 'New Keystore parameters';

  @override
  String get keystoreFilenameHint => 'Filename (e.g. release.jks)';

  @override
  String get storePasswordHint => 'Keystore password (min 6 chars)';

  @override
  String get keyAliasHint => 'Key alias (e.g. key)';

  @override
  String get developerInfoDn => 'Developer Info (DN)';

  @override
  String get devNameCn => 'First and last name (CN)';

  @override
  String get devUnitOu => 'Organizational Unit (OU)';

  @override
  String get devOrgO => 'Organization (O)';

  @override
  String get devCityL => 'City or Locality (L)';

  @override
  String get devStateS => 'State or Province (S)';

  @override
  String get devCountryC => 'Country Code (C)';

  @override
  String get genKeystoreButton => 'Generate Keystore';

  @override
  String get logSignGen => 'SIGNING & GENERATION LOG';

  @override
  String get clearLog => 'Clear Log';

  @override
  String get logPlaceholder =>
      'Signing and generation log will be displayed here.';

  @override
  String signProjectScanError(String error) {
    return 'Project scan error: $error';
  }

  @override
  String signKeystoreSelected(String path) {
    return 'Keystore selected: $path';
  }

  @override
  String signFilePickError(String error) {
    return 'File pick error: $error';
  }

  @override
  String get signNoOpenProject => 'No open project';

  @override
  String get signNoApkSelected => 'No APK selected';

  @override
  String get signNoKeystoreSelected => 'No Keystore selected';

  @override
  String get signFillAllFields => 'Fill all signing fields';

  @override
  String signApkProgress(String apk) {
    return 'Signing APK: $apk...';
  }

  @override
  String signKeyFile(String key, String alias) {
    return 'Key file: $key (alias: $alias)';
  }

  @override
  String get signRunningApksigner => 'Running apksigner...';

  @override
  String get signVerifying => 'Verifying signature...';

  @override
  String get signSuccess => 'APK signed and verified successfully!';

  @override
  String get signVerifyFailed =>
      'Signature verification failed or error occurred.';

  @override
  String signError(String error) {
    return 'Error signing APK: $error';
  }

  @override
  String get genKeystoreFillFields => 'Fill key generation fields';

  @override
  String genKeystoreProgress(String name) {
    return 'Generating Keystore: $name...';
  }

  @override
  String genKeystoreSuccess(String name) {
    return 'Keystore created successfully at: $name';
  }

  @override
  String get genKeystoreFailed => 'Failed to create Keystore.';

  @override
  String genKeystoreError(String error) {
    return 'Error generating Keystore: $error';
  }

  @override
  String installApkProgress(String apk) {
    return 'Starting APK installation: $apk';
  }

  @override
  String installApkResult(String msg) {
    return 'Installation result: $msg';
  }

  @override
  String installApkNotFound(String path) {
    return 'APK file not found: $path';
  }

  @override
  String installApkError(String error) {
    return 'Installation error: $error';
  }

  @override
  String get glassmorphismEffects => 'Glassmorphism Effects';

  @override
  String get glassOpacity => 'Glass Opacity';

  @override
  String get backdropBlur => 'Backdrop Blur';

  @override
  String get editorFontFamily => 'Editor Font Family';

  @override
  String get fontLigatures => 'Font Ligatures';

  @override
  String get fontLigaturesDescription =>
      'Enable font ligatures in code (e.g., -> or !=)';

  @override
  String get selectFontFamily => 'Select Font Family';

  @override
  String get selectLanguage => 'Select Language';

  @override
  String get format => 'Format';

  @override
  String get liveShare => 'Live Share';

  @override
  String get hostSession => 'Host Session';

  @override
  String get joinSession => 'Join Session';

  @override
  String get stopSession => 'Stop Session';

  @override
  String get disconnectSession => 'Disconnect';

  @override
  String get sessionActive => 'Session Active';

  @override
  String get hostingAt => 'Hosting at:';

  @override
  String get connectedTo => 'Connected to:';

  @override
  String get userName => 'Your Name';

  @override
  String get usersList => 'Participants';

  @override
  String get messagePlaceholder => 'Type a message...';

  @override
  String get connectError => 'Connection error';

  @override
  String get invalidAddress => 'Invalid address';

  @override
  String get joinLink => 'Session IP address';

  @override
  String get localIps => 'Local IPs:';

  @override
  String get wasmPlugins => 'WASM Plugins';

  @override
  String get installPlugin => 'Install Plugin (.wasm)';

  @override
  String get noPluginsInstalled => 'No WASM plugins installed';

  @override
  String get pluginEnabled => 'Plugin enabled';

  @override
  String get pluginDisabled => 'Plugin disabled';

  @override
  String get runWasmAction => 'Run WASM Action';

  @override
  String get noActiveSelection => 'No text selected. Apply to the entire file?';

  @override
  String get applyToSelection => 'Apply to Selection';

  @override
  String get applyToDocument => 'Apply to Document';

  @override
  String get logs => 'Logs';

  @override
  String get clearLogs => 'Clear Logs';

  @override
  String get deletePlugin => 'Delete Plugin';

  @override
  String get resetToDefaults => 'Reset to Defaults';

  @override
  String get welcomeTitle => 'Welcome!';

  @override
  String get welcomeSubtitle =>
      'Choose a project to work on or create a new one';

  @override
  String get lastActiveProject => 'Last Active Project';

  @override
  String get runTooltip => 'Run';

  @override
  String get actionsTooltip => 'Actions';

  @override
  String get packagesTooltip => 'Packages';

  @override
  String get extensionsAndTools => 'Extensions & Tools';

  @override
  String get searchExtensionsHint => 'Search extensions...';

  @override
  String get searchPubdevHint => 'Search libraries on pub.dev (e.g., dio)...';

  @override
  String get tabAll => 'All';

  @override
  String get tabInstalled => 'Installed';

  @override
  String get tabLanguagesAndAi => 'Languages & AI';

  @override
  String get tabTools => 'Tools';

  @override
  String get tabBuild => 'Build';

  @override
  String get tabSdkPlatforms => 'SDK Platforms';

  @override
  String get tabPubLibraries => 'Pub Libraries';

  @override
  String get readyToBuildApk => 'Ready to build APK?';

  @override
  String get installAndroidSdkJava => 'Install Android SDK & Java 17';

  @override
  String get sdkSetupDescription =>
      'This will setup SDK, compilers, zipalign, apksigner, optimize Gradle network settings and prepare your environment for compiling projects.';

  @override
  String get initializingDevEnvironment =>
      'Initializing development environment...';

  @override
  String get viewAction => 'View';

  @override
  String get startSdkSetup => 'Start environment setup';

  @override
  String get buildIssues => 'Build issues?';

  @override
  String get restoreAndroidGradleEnv => 'Restore Android & Gradle environment';

  @override
  String get wrenchFixDescription =>
      'Automatically fixes AAPT2 daemon errors, sets correct project permissions, restores the resource compiler binary, and configures Gradle threads.';

  @override
  String get runningWrenchFix => 'Running build environment fix...';

  @override
  String get startWrenchFix => 'Run fix (Wrench Fix)';

  @override
  String get statusInstalledCaps => 'INSTALLED';

  @override
  String get reinstallOrUpdateTooltip => 'Reinstall / Update';

  @override
  String updatingPackage(String name) {
    return 'Updating $name...';
  }

  @override
  String installingPackage(String name) {
    return 'Installing $name...';
  }

  @override
  String get installAction => 'Install';

  @override
  String get searchPubdevTitle => 'Search Flutter libraries';

  @override
  String get searchPubdevDescription =>
      'Enter a library name (e.g. dio, bloc, riverpod) in the search field above and press Enter';

  @override
  String loadError(String error) {
    return 'Load error: $error';
  }

  @override
  String get addAction => 'Add';

  @override
  String get openProjectToInstallLibraries =>
      'Please open a project first to add libraries.';

  @override
  String installingLibrary(String name) {
    return 'Installing library $name...';
  }

  @override
  String importError(String error) {
    return 'Import error: $error';
  }

  @override
  String get filesImportedSuccessfully => 'Files successfully imported';

  @override
  String get dragFilesHereToImport => 'Drag files here to import';

  @override
  String selectedCount(int count) {
    return 'Selected: $count';
  }

  @override
  String get selectAllTooltip => 'Select All';

  @override
  String get copyTooltip => 'Copy';

  @override
  String copiedCount(int count) {
    return 'Copied objects: $count';
  }

  @override
  String get cutTooltip => 'Cut';

  @override
  String cutCount(int count) {
    return 'Cut objects: $count';
  }

  @override
  String get zipTooltip => 'Compress to ZIP';

  @override
  String get deleteTooltip => 'Delete';

  @override
  String foldersCount(int count) {
    return 'Folders: $count';
  }

  @override
  String get askAiAction => 'Ask AI';

  @override
  String get explainAiAction => 'AI: Explain';

  @override
  String get documentAiAction => 'AI: Document';

  @override
  String get testAiAction => 'AI: Generate Tests';

  @override
  String get optimizeAiAction => 'AI: Optimize';

  @override
  String pasteCount(int count) {
    return 'Paste ($count)';
  }

  @override
  String get archiveNameHint => 'Archive name';

  @override
  String get compressAction => 'Compress';

  @override
  String get archiveCreatedSuccessfully => 'Archive successfully created!';

  @override
  String compressionError(String error) {
    return 'Compression error: $error';
  }

  @override
  String get archiveExtractedSuccessfully => 'Archive successfully extracted!';

  @override
  String extractionError(String error) {
    return 'Extraction error: $error';
  }

  @override
  String get deleteSelectedTitle => 'Delete selected?';

  @override
  String deleteSelectedConfirmation(int count) {
    return 'Are you sure you want to delete $count items?';
  }

  @override
  String get selectedElementsDeleted => 'Selected items deleted!';

  @override
  String deleteError(String error) {
    return 'Delete error: $error';
  }

  @override
  String get filesPastedSuccessfully => 'Files successfully pasted!';

  @override
  String pasteError(String error) {
    return 'Paste error: $error';
  }

  @override
  String get repositoryNotFound => 'Repository not found';

  @override
  String get initGitRepoDescription =>
      'Initialize a local Git repository to track changes.';

  @override
  String get initGitAction => 'Initialize Git';

  @override
  String get gitConflicted => 'CONFLICTS';

  @override
  String get gitStaged => 'STAGED';

  @override
  String get gitModified => 'MODIFIED';

  @override
  String get gitUntracked => 'UNTRACKED';

  @override
  String get commitMessageHint => 'Commit message...';

  @override
  String get resetChangesTitle => 'Reset changes?';

  @override
  String get resetChangesConfirmation =>
      'Are you sure you want to permanently reset all uncommitted changes in this file?';

  @override
  String get resetAction => 'Reset';

  @override
  String get changesReset => 'Changes reset';

  @override
  String resetError(String error) {
    return 'Reset error: $error';
  }

  @override
  String get normalView => 'Normal view';

  @override
  String get splitView => 'Split view (Side-by-Side)';

  @override
  String get stagedMessage => 'File staged';

  @override
  String get unstagedMessage => 'File unstaged';

  @override
  String stageError(String error) {
    return 'Staging error: $error';
  }

  @override
  String get failedToLoadChanges => 'Failed to load changes';

  @override
  String get noChanges => 'No changes';

  @override
  String get fileIdenticalToHead => 'This file is identical to HEAD';

  @override
  String get runTerminalTooltip => 'Run';

  @override
  String get restartTerminalTooltip => 'Restart';

  @override
  String get consoleSubTab => 'Console';

  @override
  String get signApkSubTab => 'Sign APK';

  @override
  String get copiedToClipboard => 'Copied to clipboard';

  @override
  String get back => 'Back';

  @override
  String get tryChangingSearchQuery => 'Try changing search query';

  @override
  String get incomingBranch => 'Incoming branch';

  @override
  String get resolveConflictsBeforeSaving =>
      'Please resolve all conflicts before saving!';

  @override
  String get fileSavedAndStaged =>
      'File successfully saved and staged to Git index';

  @override
  String saveError(String error) {
    return 'Error saving: $error';
  }

  @override
  String get acceptMerge => 'Accept Merge';

  @override
  String get errorLoadingConflictFile => 'Error loading conflict file';

  @override
  String get conflictsNotFound => 'Conflicts not found';

  @override
  String get noConflictMarkersFound =>
      'No standard Git merge markers found in this file.';

  @override
  String get backToGit => 'Back to Git';

  @override
  String get conflictBlock => 'Conflict block';

  @override
  String get currentChangesOurs => 'Current changes (Ours / HEAD)';

  @override
  String incomingChanges(String branch) {
    return 'Incoming changes ($branch)';
  }

  @override
  String get useThisVersion => 'Use this version';

  @override
  String get mergeResultEditable => 'Merge result (Editable)';

  @override
  String get chooseVersionOrWriteHint =>
      'Choose one of the versions above or write your own merge resolution...';

  @override
  String get markAsResolvedHint =>
      '* To mark this block as resolved, enter or choose text.';

  @override
  String get emptyLabel => '(Empty)';

  @override
  String get stageAction => 'Stage';

  @override
  String get unstageAction => 'Unstage';

  @override
  String get cursorColor => 'CURSOR COLOR';

  @override
  String get or => 'OR';

  @override
  String get ipCopiedToClipboard => 'IP copied to clipboard';

  @override
  String editingFile(String file) {
    return 'Editing: $file';
  }

  @override
  String get viewingProject => 'Viewing project';

  @override
  String get noProblemsFound => 'No problems found in workspace';

  @override
  String get problemsList => 'Problems List';

  @override
  String get sendToAi => 'Send to AI';

  @override
  String get helpMeFixErrors =>
      'Please help me fix the following compilation errors in my project:';

  @override
  String lineColumn(int line, int col) {
    return 'Line $line, Column $col';
  }

  @override
  String get decreaseFontSize => 'Decrease Font Size';

  @override
  String get increaseFontSize => 'Increase Font Size';

  @override
  String get undo => 'Undo';

  @override
  String get redo => 'Redo';

  @override
  String get moveLeft => 'Move Left';

  @override
  String get moveUp => 'Move Up';

  @override
  String get moveDown => 'Move Down';

  @override
  String get moveRight => 'Move Right';

  @override
  String get edit => 'Edit';

  @override
  String get packagesAndEnv => 'Packages & Env';

  @override
  String packagesInstalledCount(int count, int total) {
    return 'Installed: $count/$total';
  }

  @override
  String get flutterProject => 'Flutter Project';

  @override
  String get pythonProject => 'Python Project';

  @override
  String get nodejsProject => 'Node.js Project';

  @override
  String get dartProject => 'Dart Project';

  @override
  String get webProject => 'Web Project';

  @override
  String get androidProject => 'Android Project';

  @override
  String get rustProject => 'Rust Project';

  @override
  String get genericProject => 'Project';

  @override
  String get runPC => 'Run (PC)';

  @override
  String get runMob => 'Run (Mob)';

  @override
  String get startServer => 'Start Server';

  @override
  String get buildAPK => 'Build APK';

  @override
  String get startTheProject => 'Start the project';

  @override
  String get outputCopied => 'Output copied';

  @override
  String get console => 'Console';

  @override
  String get signApk => 'Sign APK';

  @override
  String get buildPC => 'Build (PC)';

  @override
  String get resetPlugins => 'Reset Plugins';

  @override
  String get resetPluginsConfirmation =>
      'This will remove all installed custom plugins and restore default plugins. Continue?';

  @override
  String get resetPluginsTitle => 'Reset Plugins?';

  @override
  String get installWasm => 'Install .wasm';

  @override
  String get availableActions => 'Available Actions:';

  @override
  String get logsTerminal => 'Logs Terminal';

  @override
  String get noLogsCaptured => 'No logs captured yet';

  @override
  String get installWasmPluginTitle => 'Install WASM Plugin';

  @override
  String get selectWasmFile => 'Select .wasm file';

  @override
  String get pluginName => 'Plugin Name';

  @override
  String get nameRequired => 'Name is required';

  @override
  String get pluginDescription => 'Description';

  @override
  String get descriptionRequired => 'Description is required';

  @override
  String get exposedActions => 'Exposed Actions';

  @override
  String get add => 'Add';

  @override
  String get pickWasmFileFirst => 'Please pick a .wasm file first';

  @override
  String get pluginInstalledSuccessfully => 'Plugin installed successfully';

  @override
  String failedToInstall(String error) {
    return 'Failed to install: $error';
  }

  @override
  String get mcpServersTitle => 'AI Modules: MCP Servers';

  @override
  String activeServers(int count) {
    return 'Active Servers ($count)';
  }

  @override
  String get repository => 'Repository';

  @override
  String get noMcpServers => 'No MCP servers added';

  @override
  String get goToRepository => 'Go to Repository';

  @override
  String get addManually => 'Add Manually';

  @override
  String get addServerManually => 'Add Server Manually';

  @override
  String get installed => 'INSTALLED';

  @override
  String packageDetail(String detail) {
    return 'Package: $detail';
  }

  @override
  String authParam(String key) {
    return 'Auth parameter: $key';
  }

  @override
  String enterValueFor(String key) {
    return 'Enter value for $key';
  }

  @override
  String enterLabel(String label) {
    return 'Enter $label';
  }

  @override
  String installPreset(String name) {
    return 'Install: $name';
  }

  @override
  String get serverName => 'Server Name';

  @override
  String get exampleLocalSearch => 'For example: local-search';

  @override
  String get connectionType => 'Connection Type';

  @override
  String get stdioLocal => 'Stdio (Local process)';

  @override
  String get sseHttp => 'SSE (HTTP stream)';

  @override
  String get startCommand => 'Start Command';

  @override
  String get exampleStartCommand => 'For example: node or npx or python3';

  @override
  String get argsSpace => 'Arguments (separated by space)';

  @override
  String get searchFilesHint => 'Search files... (type \"#\" for symbols)';

  @override
  String get searchSymbolsHint => 'Search symbols in code...';

  @override
  String get modeFiles => 'MODE: FILES';

  @override
  String get modeSymbols => 'MODE: SYMBOLS';

  @override
  String resultsCount(int count) {
    return 'Results: $count';
  }

  @override
  String get noResults => 'No results found';

  @override
  String confirmDeleteMultiple(int count) {
    return 'Are you sure you want to delete $count items?';
  }

  @override
  String get archiveExtracted => 'Archive successfully extracted!';

  @override
  String get archiveCreated => 'Archive successfully created!';

  @override
  String get compressToZip => 'Compress to ZIP';

  @override
  String folderLabel(String name) {
    return 'Folder';
  }

  @override
  String fileLabel(String name) {
    return 'File: $name';
  }

  @override
  String get whatShouldAiDoFolder => 'What should AI do with this folder?';

  @override
  String get whatShouldAiDoFile => 'What should AI do with this file?';

  @override
  String get askAi => 'Ask AI';

  @override
  String get askAiDesc => 'Interactive chat with AI assistant';

  @override
  String get explainStructure => 'AI: Explain Structure';

  @override
  String get explainStructureDesc => 'Detailed summary of code or folders';

  @override
  String get addDoc => 'AI: Add Documentation';

  @override
  String get addDocDesc => 'Generate docstrings and comments';

  @override
  String get generateTests => 'AI: Generate Tests';

  @override
  String get generateTestsDesc => 'Write unit tests for the code';

  @override
  String get optimizeCode => 'AI: Optimize';

  @override
  String get optimizeCodeDesc => 'Suggest performance improvements';

  @override
  String get newFileDesc => 'Create a file in this folder';

  @override
  String get newFolderDesc => 'Create a subfolder';

  @override
  String get removeFromBookmarks => 'Remove from Bookmarks';

  @override
  String get removeFromBookmarksDesc => 'Remove file from quick access';

  @override
  String get addToBookmarks => 'Add to Bookmarks';

  @override
  String get addToBookmarksDesc => 'Pin file for quick access';

  @override
  String get copyDesc => 'Add to clipboard';

  @override
  String get cutDesc => 'Move files';

  @override
  String get pasteDesc => 'Paste copied items';

  @override
  String get renameDesc => 'Change item name';

  @override
  String get extractZip => 'Extract ZIP';

  @override
  String get extractZipDesc => 'Extract files from archive';

  @override
  String get compressZip => 'Compress to ZIP';

  @override
  String get compressZipDesc => 'Create ZIP archive';

  @override
  String get compressSelectedZip => 'Compress selected to ZIP';

  @override
  String get compressSelectedZipDesc => 'Create archive from selected items';

  @override
  String get deleteDesc => 'Permanent delete';

  @override
  String get empty => 'empty';

  @override
  String get nameFolderHint => 'folder_name';

  @override
  String get nameFileHint => 'file_name.txt';

  @override
  String get itemMoved => 'Item successfully moved';

  @override
  String moveError(String error) {
    return 'Move error: $error';
  }

  @override
  String get image => 'IMAGE';

  @override
  String get document => 'DOCUMENT';

  @override
  String get failedToLoadImage => 'Failed to load image';

  @override
  String failedToReadFile(String error) {
    return 'Failed to read file: $error';
  }

  @override
  String get aiSettings => 'AI Settings';

  @override
  String get provider => 'Provider';

  @override
  String get model => 'Model';

  @override
  String get apiKey => 'API Key';

  @override
  String get customBaseUrl => 'Custom Base URL';

  @override
  String defaultHint(String url) {
    return 'Default: $url';
  }

  @override
  String get chatWithAi => 'CHAT WITH AI';

  @override
  String get chatHistory => 'Chat History';

  @override
  String get newChat => 'New Chat';

  @override
  String get internetAccess => 'Internet Access';

  @override
  String get mcpServers => 'MCP Servers';

  @override
  String get manualMode => 'Manual Mode';

  @override
  String get safeAutopilot => 'Safe Autopilot';

  @override
  String get fullAutonomy => 'Full Autonomy';

  @override
  String get agentsNotInstalled => 'Agents not installed';

  @override
  String get installGeminiCliInSettings => 'Install gemini-cli in settings';

  @override
  String get stopAgent => 'STOP AGENT';

  @override
  String get withChanges => 'with changes';

  @override
  String get attachOpenFile => 'Attach open file';

  @override
  String get noHistoryFound => 'No history found';

  @override
  String get untitled => 'Untitled';

  @override
  String messagesCount(int count) {
    return '$count messages';
  }

  @override
  String get systemEnv => 'System Environment';

  @override
  String get fixEnvironmentArm64 => 'Fix Environment (ARM64)';

  @override
  String get environment => 'Environment';

  @override
  String get collapseAll => 'Collapse All';

  @override
  String get elementMovedToRoot => 'Element moved to root';

  @override
  String get bookmarks => 'Bookmarks';

  @override
  String get noActiveWasmPlugins => 'No active WASM plugins';

  @override
  String get selectPluginAction => 'Select Plugin Action';

  @override
  String get noSelection => 'No selection';

  @override
  String get applyPluginToFile => 'Apply plugin action to the entire file?';

  @override
  String get pluginExecutedSuccess => 'Plugin executed successfully';

  @override
  String executionError(String error) {
    return 'Execution error: $error';
  }

  @override
  String get quickSearch => 'Quick Search (Ctrl+P)';

  @override
  String get saveTooltip => 'Save';

  @override
  String get runWasmPlugin => 'Run WASM Plugin';

  @override
  String get aiChat => 'AI Chat';

  @override
  String get home => 'Home';

  @override
  String get pendingDiff => 'Pending Diff';

  @override
  String get keep => 'Keep';

  @override
  String get reject => 'Reject';

  @override
  String get keepAll => 'Keep all';

  @override
  String ranAction(String content) {
    return 'Ran: $content';
  }

  @override
  String get created => 'Created';

  @override
  String get deleted => 'Deleted';

  @override
  String get edited => 'Edited';

  @override
  String get taskExecution => 'Task Execution';

  @override
  String stepNumber(int step, int total) {
    return 'Step $step/$total';
  }

  @override
  String filesChangedCount(int count) {
    return '$count file(s)';
  }

  @override
  String commandsExecutedCount(int count) {
    return 'Executed $count commands';
  }

  @override
  String get changesAccepted => 'Changes accepted and stashed';

  @override
  String undoneChanges(int count) {
    return 'Undid $count file changes';
  }

  @override
  String discardedFileChanges(String file) {
    return 'Discarded changes in $file';
  }

  @override
  String get thinking => 'Thinking...';

  @override
  String get planner => 'PLANNER';

  @override
  String get coder => 'CODER';

  @override
  String get validator => 'VALIDATOR';

  @override
  String get aiAgentRole => 'AI-AGENT';

  @override
  String get resubmit => 'Resubmit';

  @override
  String get rollbackHistoryToStep => 'Rollback history and code to this step';

  @override
  String get confirmRollback => 'Confirm Rollback';

  @override
  String get rollbackConfirmationText =>
      'All code changes made after this message will be reverted, and subsequent messages deleted. Continue?';

  @override
  String get yesRollback => 'Yes, rollback';

  @override
  String get changesApplied => 'Changes applied';

  @override
  String get codeCopied => 'Code copied to clipboard';

  @override
  String get outOfScope => 'Out of scope!';

  @override
  String get low => 'Low';

  @override
  String get medium => 'Medium';

  @override
  String get high => 'High';

  @override
  String get applied => 'Applied';

  @override
  String get resolveConflictTooltip => 'Resolve conflict';

  @override
  String get panel1 => 'PANEL 1';

  @override
  String get panel2 => 'PANEL 2';

  @override
  String get localWebServer => 'Local Web Server';

  @override
  String get webServerDesc =>
      'Start web server to preview your project\'s build results right inside the IDE.';

  @override
  String get startWebServer => 'Start Web Server';

  @override
  String get stopWebServer => 'Stop Web Server';

  @override
  String get copyAll => 'Copy All';

  @override
  String get clearTerminal => 'Clear Terminal';

  @override
  String get openInExternalBrowser => 'Open in external browser';

  @override
  String get search => 'Search';

  @override
  String get structure => 'Structure';

  @override
  String get disk => 'Disk';

  @override
  String get plugins => 'Plugins';

  @override
  String get added => 'added';

  @override
  String get removed => 'removed';

  @override
  String get modified => 'modified';

  @override
  String selectedObjectsCount(int count) {
    return 'Selected objects: $count';
  }

  @override
  String get explainFolderPreset =>
      'Explain the purpose and structure of this folder.';

  @override
  String get explainFilePreset =>
      'Explain in detail the purpose and operational logic of this file.';

  @override
  String get addDocFolderPreset =>
      'Add documentation, docstrings, and detailed comments to the code in all files of this folder.';

  @override
  String get addDocFilePreset =>
      'Add clear documentation, docstrings, and detailed comments to the code in this file.';

  @override
  String get generateTestsFolderPreset =>
      'Write unit tests for the files in this folder.';

  @override
  String get generateTestsFilePreset =>
      'Write comprehensive unit tests for the code in this file.';

  @override
  String get optimizeFolderPreset =>
      'Analyze the code in this folder and suggest optimizations for performance and readability.';

  @override
  String get optimizeFilePreset =>
      'Analyze the code in this file and suggest options for optimizing performance, readability, and architecture.';

  @override
  String get deleteSelected => 'Delete Selected';

  @override
  String get manual => 'Manual';

  @override
  String get autoSafe => 'Auto:Safe';

  @override
  String get autoFull => 'Auto:Full';

  @override
  String filesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'files',
      one: 'file',
    );
    return '$count $_temp0';
  }

  @override
  String get localAiEngineTitle => 'LOCAL AI ENGINE';

  @override
  String get ollamaRunningLocally => 'Ollama is running locally';

  @override
  String get ollamaRunningLocallyDesc =>
      'Make sure Ollama is running on your system. You can start it with \"ollama serve\" and pull models with \"ollama pull <model>\".';

  @override
  String get lmStudioRunningLocally => 'LM Studio is running locally';

  @override
  String get lmStudioRunningLocallyDesc =>
      'Make sure LM Studio server is running. You can enable Local Server in the LM Studio application and load the required model.';

  @override
  String get ollamaNotDetected => 'Ollama not detected';

  @override
  String get ollamaNotDetectedDesc =>
      'Install Ollama on your device and make sure it is running. The URL can be modified above.';

  @override
  String get checkConnection => 'Check Connection';

  @override
  String get availableOllamaModels => 'AVAILABLE OLLAMA MODELS';

  @override
  String get llamaServerInstallRequired => 'llama-server Installation Required';

  @override
  String get llamaServerInstallRequiredDesc =>
      'Llama-server engine is required to run local AI models. Click the button below to install it automatically.';

  @override
  String get installing => 'Installing...';

  @override
  String get installLlamaServerRuntime => 'Install Llama Server Runtime';

  @override
  String get ollamaModelsTitle => 'OLLAMA MODELS';

  @override
  String get localAiModelsTitle => 'LOCAL AI MODELS';

  @override
  String get serverStatusAndControl => 'SERVER STATUS & CONTROL';

  @override
  String get downloadOllamaModelPrompt =>
      'Download at least one Ollama model to get started.';

  @override
  String get downloadModelToStartServerPrompt =>
      'Download at least one model above to launch the local server.';

  @override
  String get localLlamaServerLabel => 'Local llama-server';

  @override
  String get connected => 'Connected';

  @override
  String get runningPort8080 => 'Running (port 8080)';

  @override
  String get starting => 'Starting...';

  @override
  String get stopped => 'Stopped';

  @override
  String get start => 'Start';

  @override
  String gbFormat(String size) {
    return '$size GB';
  }

  @override
  String ramGbFormat(String size) {
    return '~$size GB RAM';
  }

  @override
  String get select => 'Select';

  @override
  String get download => 'Download';

  @override
  String get refreshPreview => 'Refresh Preview';

  @override
  String inFolder(String folder) {
    return 'in $folder';
  }

  @override
  String get llamaServerBuiltIn => 'llama-server (built-in)';

  @override
  String get localAiDisplayName => 'Local AI';

  @override
  String get notRequired => 'not required';

  @override
  String get mcpGithubDesc =>
      'Integration with GitHub repositories, issues, and PRs.';

  @override
  String get mcpGoogleSearchDesc =>
      'Allows the AI agent to perform live Google searches.';

  @override
  String get mcpFetchDesc =>
      'Download web pages and automatically translate them to Markdown.';

  @override
  String get mcpPostgresDesc =>
      'Connect, read table structure, and run SQL queries on PostgreSQL.';

  @override
  String get mcpPostgresArg => 'Connection string (postgresql://...)';

  @override
  String get mcpSqliteDesc =>
      'Connect and inspect SQLite databases in your project.';

  @override
  String get mcpSqliteArg => 'Path to SQLite DB file (e.g. db.sqlite)';

  @override
  String get mcpMemoryDesc =>
      'Semantic long-term memory storage for your AI agent.';

  @override
  String get mcpBraveSearchDesc =>
      'Allows the AI agent to perform web searches using the Brave API.';

  @override
  String get mcpPuppeteerDesc =>
      'Browser automation, screenshot generation, element clicking, and web scraping.';

  @override
  String get mcpFirecrawlDesc =>
      'Convert any website into clean Markdown or structured JSON.';

  @override
  String get mcpNotionDesc =>
      'Read and modify Notion pages, databases, and comments.';

  @override
  String get mcpSlackDesc =>
      'Provides the ability to read channels, chat, and send notifications in Slack.';

  @override
  String get mcpGitDesc =>
      'View commits, compare versions, search commits, and inspect files locally via Git.';

  @override
  String get mcpGitlabDesc =>
      'Manage GitLab projects, issues, PRs, and CI/CD pipelines.';

  @override
  String get mcpSentryDesc =>
      'Retrieve error logs and inspect crashes of your application on Sentry.';

  @override
  String get mcpAirtableDesc =>
      'Read, create, and update records in Airtable databases and tables.';

  @override
  String get mcpSequentialThinkingDesc =>
      'Organize AI agent thoughts for structured problem solving.';

  @override
  String get phantomProcessesTitle => 'Phantom Processes (Android 12/13+)';

  @override
  String get phantomProcessesVersion =>
      'ADB configuration required for stable compilation';

  @override
  String get phantomProcessesError =>
      'In Android 12+, the system process killer (Phantom Process Killer) terminates builds (Gradle/Java/Node/Dart) if the limit exceeds 32 active processes.\n\nTo disable, run via ADB on your PC:\n\nadb shell \"/system/bin/device_config put activity_manager max_phantom_processes 2147483647\"\n\nadb shell \"/system/bin/settings put global settings_enable_monitor_phantom_procs false\"';

  @override
  String androidJarCorruptError(String api) {
    return 'android.jar is corrupt ($api). Click \"Fix Environment\" to reinstall.';
  }

  @override
  String get androidSdkPlatformsHealthy => 'android-35 / android-36 — healthy';

  @override
  String checkFailed(String error) {
    return 'Check failed: $error';
  }

  @override
  String get analyzingTaskAndPlanning => 'Analyzing task & planning...';

  @override
  String agentStepLimitExceeded(int limit) {
    return '🤖 Agent step limit ($limit) exceeded. Autopilot stopped.';
  }

  @override
  String get generatingCodeChanges => 'Generating code changes...';

  @override
  String get executionPlanConstructed =>
      '📝 Execution plan constructed. Transitioning to Coder role...';

  @override
  String get verifyingImplementation =>
      'Verifying implementation correctness...';

  @override
  String blockedUnsafeActions(String blockedText) {
    return '❌ Blocked unsafe actions outside workspace scope:\n$blockedText';
  }

  @override
  String get awaitingApprovalHighRisk =>
      '⚠️ Awaiting approval: High-risk actions detected or autopilot is restricted. Please approve them in the AI panel.';

  @override
  String autopilotStepSummary(
    int step,
    String actionsListText,
    String results,
  ) {
    return '🤖 Autopilot (step $step): Auto-Approval of actions:\n$actionsListText\n\nResults:\n$results';
  }

  @override
  String get runningStaticAnalysis =>
      'Running project static analysis (dart analyze)...';

  @override
  String agentFailedToFixErrors(int maxAttempts, String errorReport) {
    return '⚠️ Agent failed to fix errors after $maxAttempts attempts.\n\n**Remaining errors:**\n$errorReport\n\nPlease describe the issue or fix manually.';
  }

  @override
  String get fixingCompilationErrors => 'Fixing compilation errors...';

  @override
  String readingFile(String path) {
    return 'Reading file $path...';
  }

  @override
  String savingFile(String path) {
    return 'Saving file $path...';
  }

  @override
  String deletingFile(String path) {
    return 'Deleting file $path...';
  }

  @override
  String runningCommandStatus(String command) {
    return 'Running command \"$command\"...';
  }

  @override
  String searchingCode(String query) {
    return 'Searching code: \"$query\"...';
  }

  @override
  String listingDirectory(String path) {
    return 'Listing directory $path...';
  }

  @override
  String findingSymbols(String query) {
    return 'Finding symbols: \"$query\"...';
  }

  @override
  String searchingWeb(String query) {
    return 'Searching web: \"$query\"...';
  }

  @override
  String fetchingWebPage(String path) {
    return 'Fetching web page: $path...';
  }

  @override
  String get executingAction => 'Executing action...';

  @override
  String runningCommandLabel(String command) {
    return '🤖 Running command: $command...';
  }

  @override
  String applyingChangeLabel(String path) {
    return '🤖 Applying change: $path...';
  }

  @override
  String commandSentToTerminalLabel(String command) {
    return '🤖 Command \"$command\" sent to terminal.';
  }

  @override
  String runningCommandResultLabel(String command, String result) {
    return 'Command \"$command\" executed. Result:\n$result';
  }

  @override
  String fileNotFound(String path) {
    return 'File not found: $path';
  }

  @override
  String fileContentsHeader(String path, int lineCount, String truncated) {
    return 'File contents of `$path` ($lineCount lines):\n\n```\n$truncated\n```';
  }

  @override
  String fileTruncatedSuffix(int lineCount) {
    return '... [truncated to 8000 chars from $lineCount lines]';
  }

  @override
  String get safetyGuardFileOutsideWorkspace =>
      'Error: Attempted file modification outside the project scope.';

  @override
  String get commandRefPathOutsideWorkspace =>
      'Security error: Command references path outside project scope.';

  @override
  String commandBlockedUnsafe(String blocked) {
    return 'Security error: Command contains blocked instruction \"$blocked\".';
  }

  @override
  String aiSearchNoMatches(String query) {
    return 'No matches found for \"$query\".';
  }

  @override
  String aiSearchMatchesFound(int matchCount, String query, String results) {
    return 'Found $matchCount matches for \"$query\":\n\n$results';
  }

  @override
  String searchSymbolsNoMatches(String query) {
    return 'No symbols found matching \"$query\".';
  }

  @override
  String searchSymbolsMatchesFound(int count, String query, String results) {
    return 'Found $count symbols matching \"$query\":\n\n$results';
  }

  @override
  String searchSymbolsItem(String type, String name, String path, int line) {
    return '- [$type] $name (file: $path, line: $line)';
  }

  @override
  String directoryNotFound(String path) {
    return 'Directory not found: $path';
  }

  @override
  String get directoryEmpty => 'Directory is empty.';

  @override
  String directoryContentsHeader(String items) {
    return 'Directory contents:\n\n$items';
  }

  @override
  String get mcpMissingParams =>
      'Error: MCP server or tool name is not specified.';

  @override
  String unknownAction(String type) {
    return 'Unknown action type: $type';
  }

  @override
  String failedToApplyActionWithError(String error) {
    return 'Failed to apply action: $error';
  }

  @override
  String get searchQueryEmpty => 'Error: Search query is empty.';

  @override
  String get workspaceNotFound => 'Error: Workspace not found.';

  @override
  String get webPreviewStopped => 'Web Preview Stopped';

  @override
  String get webPreviewStartInstructions =>
      'Start server and click Play button.';

  @override
  String get modelDescQwen1_5b =>
      'Optimized model for coding. Very fast, suitable for all devices.';

  @override
  String get modelDescQwen7b =>
      'Powerful model for complex coding tasks. Requires a high-performance device.';

  @override
  String get modelDescLlama1b =>
      'Lightweight language model from Meta. High operational speed.';

  @override
  String get modelDescLlama3b =>
      'Balanced model from Meta. Good context understanding.';

  @override
  String get modelDescOllamaQwen1_5b =>
      'Lightweight and fast coding model from Alibaba.';

  @override
  String get modelDescOllamaQwen7b =>
      'Powerful model for a wide range of programming tasks.';

  @override
  String get modelDescOllamaLlama1b =>
      'Compact model from Meta, great for light tasks.';

  @override
  String get modelDescOllamaLlama3b =>
      'Balanced model from Meta for general tasks and dialogues.';

  @override
  String get modelDescOllamaDeepseek1_3b =>
      'Specialized coding model from DeepSeek.';

  @override
  String get modelDescOllamaDeepseek6_7b =>
      'Highly efficient coding model from DeepSeek.';

  @override
  String get modelDescOllamaMistral7b =>
      'Versatile general-purpose model with good understanding of code.';

  @override
  String get modelDescOllamaGemma2b =>
      'Efficient and accurate compact model from Google.';

  @override
  String get modelDescOllamaGemma9b =>
      'Powerful general-purpose language model from Google.';

  @override
  String collabSessionCreated(int port) {
    return 'Session created on port $port.';
  }

  @override
  String collabSessionCreateError(String error) {
    return 'Error creating session: $error';
  }

  @override
  String collabUserDisconnected(String name) {
    return 'User $name disconnected.';
  }

  @override
  String collabConnectError(String url, String error) {
    return 'Error connecting to $url: $error';
  }

  @override
  String get collabConnectionLost => 'Connection to session lost.';

  @override
  String collabUserJoined(String name) {
    return 'User $name joined.';
  }

  @override
  String get collabJoinedAsGuest => 'You joined the session as a guest.';

  @override
  String collabUserLeft(String name) {
    return 'User $name left the session.';
  }

  @override
  String get webPreviewNotSupported =>
      'Web preview is not supported on this platform';

  @override
  String get webPreviewNotSupportedDesc =>
      'Embedded WebView is not supported on this platform. Use the top right button to open in an external browser.';

  @override
  String get debugger => 'Debugger';

  @override
  String get startDebugging => 'Start Debugging';

  @override
  String get stopDebugging => 'Stop Debugging';

  @override
  String get continue_ => 'Continue';

  @override
  String get stepOver => 'Step Over';

  @override
  String get stepIn => 'Step In';

  @override
  String get stepOut => 'Step Out';

  @override
  String get pause => 'Pause';

  @override
  String get restart => 'Restart';

  @override
  String get callStack => 'Call Stack';

  @override
  String get variables => 'Variables';

  @override
  String get breakpoints => 'Breakpoints';

  @override
  String get output => 'Output';

  @override
  String get launchConfiguration => 'Launch Configuration';

  @override
  String get programToDebug => 'Program to debug';

  @override
  String get noStackFrames => 'No stack frames';

  @override
  String get noVariables => 'No variables';

  @override
  String get noOutput => 'No output';

  @override
  String get localModels => 'Local Models';

  @override
  String get all => 'All';

  @override
  String get downloaded => 'Downloaded';

  @override
  String get vision => 'Vision';

  @override
  String get uncensored => 'Uncensored';

  @override
  String get noModelsFound => 'No models found';

  @override
  String get unload => 'Unload';

  @override
  String get load => 'Load';

  @override
  String get attachImage => 'Attach Image';

  @override
  String get modeChat => 'Chat';

  @override
  String get modeRefactor => 'Refactor';

  @override
  String get modeAutopilot => 'Autopilot';

  @override
  String get quickPromptRefactor => 'Refactor';

  @override
  String get quickPromptRefactorText => 'Refactor this code';

  @override
  String get quickPromptExplain => 'Explain';

  @override
  String get quickPromptExplainText => 'Explain how this code works';

  @override
  String get quickPromptFixErrors => 'Fix Errors';

  @override
  String get quickPromptFixErrorsText => 'Find and fix errors in this code';

  @override
  String get quickPromptOptimize => 'Optimize';

  @override
  String get quickPromptOptimizeText => 'Optimize performance of this code';

  @override
  String get quickPromptWriteTests => 'Write Tests';

  @override
  String get quickPromptWriteTestsText => 'Write unit tests for this code';

  @override
  String get actionReadingFile => 'Reading file';

  @override
  String get actionViewingFolder => 'Viewing folder';

  @override
  String get actionSearchingCode => 'Searching code';

  @override
  String get actionFindingSymbol => 'Finding symbol';

  @override
  String get actionCreatingFile => 'Creating file';

  @override
  String get actionEditingFile => 'Editing file';

  @override
  String get actionDeletingFile => 'Deleting file';

  @override
  String get actionRunningCommand => 'Running command';

  @override
  String get actionWebSearch => 'Searching the web';

  @override
  String get actionFetchingPage => 'Fetching page';

  @override
  String get actionMcpTool => 'MCP tool';

  @override
  String get actionExecuting => 'Executing action';

  @override
  String get sessionRestored => 'Session restored';

  @override
  String sessionRestoredDetail(int count, int files) {
    return 'Loaded $count messages from `.quantum/chat_history.json`.\nAgent memory: $files files in context.\nContinue where you left off.';
  }

  @override
  String get signInWithGitHub => 'Sign in with GitHub';

  @override
  String get gitHubToken => 'GitHub Personal Access Token';

  @override
  String get gitHubTokenHint =>
      'Paste GitHub Personal Access Token (classic or fine-grained with repo scope)';

  @override
  String get connectGitHubDesc =>
      'Log in to browse your repositories, clone projects, and trigger automated cloud builds.';

  @override
  String get cloneAndOpen => 'Clone & Open';

  @override
  String get cloningRepository => 'Cloning repository...';

  @override
  String repoClonedSuccess(String path) {
    return 'Repository cloned successfully to $path';
  }

  @override
  String get cloneFailed =>
      'Failed to clone repository. Check connection or token permissions.';

  @override
  String get cloudBuildApk => 'Release & Cloud Build APK';

  @override
  String get cloudBuildApkDesc =>
      'Tag this version, push changes, and trigger GitHub Actions to build an APK and publish a release.';

  @override
  String get releaseTagName => 'Release Tag';

  @override
  String get releaseTagNameHint => 'e.g. v1.0.0';

  @override
  String get releaseCommitMsg => 'Commit Message';

  @override
  String get releaseCommitMsgHint => 'e.g. chore: prepare release v1.0.0';

  @override
  String get releaseNotes => 'Release Notes / What\'s New';

  @override
  String get releaseNotesHint =>
      'Describe what was added, fixed or improved...';

  @override
  String get publishReleaseBtn => 'Publish Release & Build APK';

  @override
  String get releasingAndPushing =>
      'Creating release tag & pushing to GitHub Actions...';

  @override
  String releaseTriggeredSuccess(String tag) {
    return 'Release $tag created and pushed! Cloud APK build started on GitHub Actions.';
  }

  @override
  String releaseTriggerFailed(String error) {
    return 'Failed to push release: $error';
  }

  @override
  String get setupCiCdWorkflow => 'Add Cloud Build CI/CD Workflow';

  @override
  String get setupCiCdWorkflowSuccess =>
      'GitHub Actions APK workflow added (.github/workflows/build-apk.yml)!';

  @override
  String get sessionsTitle => 'SESSIONS';

  @override
  String get sessionRunning => 'Running';

  @override
  String get sessionExited => 'Exited';

  @override
  String get newSession => 'New Session';

  @override
  String get terminalMenu => 'Terminal Menu';

  @override
  String get splitScreen => 'Split Screen';

  @override
  String get mergeScreen => 'Merge Screen';

  @override
  String get keepScreenOn => 'Keep Screen On (Wakelock)';

  @override
  String get keepScreenOnActive => 'Keep Screen On (Active)';

  @override
  String get interruptProcess => 'Interrupt (Ctrl+C)';

  @override
  String get selectTextInTerminal => 'Select Text in Terminal';

  @override
  String get closeSelection => 'Close ✕';

  @override
  String get keypadKb => 'KB';

  @override
  String get keypadMore => 'More';

  @override
  String get installApk => 'Install APK';

  @override
  String get projectSync => 'Project Sync';

  @override
  String get projectSynced => 'Project Synced';

  @override
  String get syncFailed => 'Sync Failed';

  @override
  String get syncing => 'Syncing...';

  @override
  String get shareProjectSyncLogs => 'Quantum IDE - Project sync log';

  @override
  String get files => 'Files';

  @override
  String get editor => 'Editor';

  @override
  String get closeOthers => 'Close Others';

  @override
  String get closeToRight => 'Close to the Right';

  @override
  String get copyPath => 'Copy Path';

  @override
  String get insert => 'Insert';

  @override
  String get addCustomMcp => 'Add Custom MCP';

  @override
  String get unifiedThemeTitle => 'Unified Theme (Terminal + Editor + IDE)';

  @override
  String get unifiedThemeSubtitle =>
      'Apply terminal palette colors to editor & app UI';

  @override
  String get palettesAndPresets => 'Palettes, Background & Presets (Conduit)';

  @override
  String get codeCrafterEngine => 'Flutter CodeCrafter Engine';

  @override
  String get codeCrafterEngineSubtitle =>
      'Use flutter_code_crafter editor widget (LSP, folding, breakpoints, AI)';

  @override
  String get thinkingAgent => 'Agent Thoughts';

  @override
  String get thinkingNow => 'Thinking…';

  @override
  String get generatingResponse => 'Generating response…';

  @override
  String get runningAgentStep => 'Running agent step…';

  @override
  String get exploredLabel => 'Explored';

  @override
  String get acceptFile => 'Accept File';

  @override
  String get revertFile => 'Revert File';

  @override
  String conduitPreviewTitle(String label) {
    return 'Preview: $label';
  }

  @override
  String get conduitTabTerminal => 'Terminal';

  @override
  String get conduitTabCode => 'Code';

  @override
  String get conduitTabApp => 'App';

  @override
  String get conduitAppearanceTitle => 'Terminal Appearance (Conduit)';

  @override
  String get conduitAppearanceSubtitle =>
      'Choose background palette, font, and text size. Two-finger pinch zoom is also supported.';

  @override
  String get conduitQuickPresets => 'Quick Presets (1 click)';

  @override
  String conduitFontSizeLabel(String size) {
    return 'Font Size: $size';
  }

  @override
  String get conduitFontLabel => 'Font';

  @override
  String get conduitHardwareKeyboardTitle =>
      'Hardware Keyboard (hide on-screen)';

  @override
  String get conduitHardwareKeyboardSubtitle =>
      'For USB / Bluetooth keyboards: don\'t raise Android virtual keyboard on tap';

  @override
  String conduitPaletteAndBg(int count) {
    return 'Terminal Palette & Background ($count)';
  }

  @override
  String get keyboardSoundAndHaptic => 'Sound & Haptics';

  @override
  String get keyboardHapticTitle => 'Haptic Feedback';

  @override
  String get keyboardHapticSubtitle => 'Micro-vibration on every key press';

  @override
  String get keyboardSwitchProfileHeader => 'KEYBOARD SWITCH PROFILE';

  @override
  String get keyboardSwitchOffTitle => 'Off';

  @override
  String get keyboardSwitchOffDesc => 'Silent';

  @override
  String get keyboardSwitchCherryDesc => 'Crisp click and tactile snap';

  @override
  String get keyboardSwitchPandaDesc => 'Deep tactile thock';

  @override
  String get keyboardSwitchLinearDesc => 'Soft and quiet keystroke';

  @override
  String get keyboardDone => 'Done';

  @override
  String get networkInspectorTitle => 'Network Inspector';

  @override
  String get networkClearRequests => 'Clear requests';

  @override
  String get networkHistoryCleared => 'Network history cleared';

  @override
  String get networkSearchHint => 'Search by URL or path...';

  @override
  String get networkNoRequests => 'No recorded HTTP requests';

  @override
  String get networkNoRequestsHint =>
      'Requests made via the HTTP client will appear here';

  @override
  String get networkCurlCopied => 'cURL command copied to clipboard';

  @override
  String get networkOverview => 'Overview';

  @override
  String get networkStatusLabel => 'Status';

  @override
  String get networkDurationLabel => 'Duration';

  @override
  String get networkTimestampLabel => 'Timestamp';

  @override
  String get networkErrorLabel => 'Error';

  @override
  String get networkRequestHeaders => 'Request Headers';

  @override
  String get networkRequestBody => 'Request Body';

  @override
  String get networkResponseHeaders => 'Response Headers';

  @override
  String get networkResponseBody => 'Response Body';

  @override
  String get networkNoBody => 'No body';

  @override
  String get networkEmpty => 'Empty';

  @override
  String get adbUsbCheckDone => 'USB check complete';

  @override
  String get adbNoUsbDevices =>
      'No physical USB devices found. Check your Type-C cable and enable OTG in settings.';

  @override
  String get adbUsbDebuggingDisabled =>
      'Phone connected via USB, but USB Debugging is disabled on the target device (charging/MTP mode only).';

  @override
  String get adbUsbConfirmPermission =>
      'Approve the Android \'Allow USB device access\' dialog and tap \'Connect USB\' again.';

  @override
  String get adbUsbOtgActive =>
      'USB-OTG bridge active! Confirm debugging (RSA key) on the second phone\'s screen.';

  @override
  String adbUsbOtgError(String error) {
    return 'USB OTG error: $error';
  }

  @override
  String get adbProtocolFault =>
      'ADB protocol fault:\n1. Disable VPN on your phone (VPN intercepts local Wi-Fi traffic).\n2. For Android 11+, run \'2. Pair by code\' first (6-digit code).\n3. ADB server was restarted automatically.';

  @override
  String adbConnectFailedDetail(String target) {
    return 'Failed to connect to $target:\n1. Disable VPN.\n2. Ensure both phones are on the same Wi-Fi network.\n3. Ensure Wireless Debugging is active and the screen is on.';
  }

  @override
  String get adbOutdatedNoPair =>
      'Outdated ADB installed (lacks \'pair\' command for Android 11+). Update ADB using the button below.';

  @override
  String adbUpgradeSuccess(String version) {
    return '✅ ADB updated to modern version:\n$version';
  }

  @override
  String adbUpgradeError(String error) {
    return 'ADB update error: $error';
  }

  @override
  String get adbEnterIpPort => 'Enter IP and port (e.g. 192.168.1.15:5555)';

  @override
  String adbWifiTimeout(String target) {
    return 'Connection timeout to $target. Check IP, main Wi-Fi debugging port, and AP Isolation.';
  }

  @override
  String adbResponsePrefix(String res) {
    return 'ADB response: $res';
  }

  @override
  String get adbEnterIpPortAndCode => 'Enter IP:port and 6-digit pairing code';

  @override
  String get adbPairedSuccess =>
      '✅ Device paired! Switch mode to \'Direct Connect\' and enter the main Wireless Debugging port.';

  @override
  String adbPairTimeout(String target) {
    return 'No response from $target while pairing. Keep the 6-digit code dialog open and disable AP Isolation.';
  }

  @override
  String adbReconnectDone(String id) {
    return 'Reset and reconnected $id';
  }

  @override
  String get adbServerRestarted => 'ADB server restarted successfully';

  @override
  String get adbNoTargetDevice => 'No target device selected or connected';

  @override
  String get adbXiaomiRestricted =>
      'Xiaomi error: enable \'Install via USB\' in Developer Options on the target phone.';

  @override
  String get adbHostInstallAndroidOnly =>
      'Local APK installation is only supported on Android';

  @override
  String adbHostInstallLaunched(String path) {
    return 'Android system installer launched for $path';
  }

  @override
  String adbEnvChecked(String version) {
    return '✅ ADB verified and ready:\n$version';
  }

  @override
  String devtoolsMatchesCount(int count) {
    return '$count matches';
  }

  @override
  String get devtoolsMatchesFound => 'Matches found:';

  @override
  String get devtoolsCopied => 'Copied!';

  @override
  String get devtoolsJsonFormatted => '✅ Valid JSON formatted successfully';

  @override
  String get devtoolsJsonMinified => '⚡ JSON minified to a single line';

  @override
  String devtoolsJsonSyntaxError(String error) {
    return '❌ JSON syntax error: $error';
  }

  @override
  String get devtoolsJwtInvalidFormat =>
      'Invalid JWT format (expected 3 dot-separated parts).';

  @override
  String devtoolsJwtDecodeError(String error) {
    return 'Token decode error: $error';
  }

  @override
  String get devtoolsJwtPasteHint => 'Paste JWT Token';

  @override
  String devtoolsJwtExpired(String date) {
    return 'Token EXPIRED: $date';
  }

  @override
  String devtoolsJwtActiveUntil(String date) {
    return 'Token ACTIVE until: $date';
  }

  @override
  String get devtoolsSourceText => 'Source text';

  @override
  String get serversAndRun => 'Servers & Run';

  @override
  String get sftpEnterHost => 'Enter server address (Host / IP)';

  @override
  String sftpConnectError(String error) {
    return 'SSH/SFTP connection error: $error';
  }

  @override
  String sftpNavigateError(String error) {
    return 'Navigation error: $error';
  }

  @override
  String get sftpDisconnect => 'Disconnect';

  @override
  String get sftpConnectTitle => 'SFTP Connection';

  @override
  String get sftpConnectSubtitle => 'Remote server file management';

  @override
  String get sftpConnecting => 'Connecting...';

  @override
  String get sftpConnectButton => 'Connect to Server';

  @override
  String get sftpFolder => 'Folder';

  @override
  String sftpFileInfo(String name, String size) {
    return 'File: $name ($size)';
  }

  @override
  String get commandPalette => 'Command Palette';

  @override
  String get formatCode => 'Format Code';

  @override
  String get zenMode => 'Zen Mode';

  @override
  String get exitZenMode => 'Exit Zen';

  @override
  String get editorCodeMode => 'Editor Mode (Code)';

  @override
  String get markdownPreview => 'Markdown Preview';

  @override
  String get aiChatAgent => 'AI Chat Agent';

  @override
  String get saveCloseGoHome => 'Save, close project and go home';

  @override
  String get screenAndUsb => 'Screen & USB';

  @override
  String get nextGenIdeSubtitle => 'Next-generation development environment';

  @override
  String get systemMonitoring => 'SYSTEM MONITORING';

  @override
  String get recentProjectsHeader => 'RECENT PROJECTS';

  @override
  String get noRecentProjects => 'No recent projects';

  @override
  String get gitStatusHeader => 'GIT STATUS';

  @override
  String branchLabel(String branch) {
    return 'Branch: $branch';
  }

  @override
  String changedFilesCount(int count) {
    return 'Changed files: $count';
  }

  @override
  String pathCopied(String name) {
    return 'Path copied: $name';
  }

  @override
  String get quickSnippets => 'Quick Code Snippets';

  @override
  String goToLineRange(int total) {
    return 'Go to line (1–$total)';
  }

  @override
  String get lineNumberHint => 'Line number...';

  @override
  String get goToAction => 'Go';

  @override
  String get cursorLeft => 'Cursor left';

  @override
  String get cursorRight => 'Cursor right';

  @override
  String get findInFileShortcut => 'Find in file (Ctrl+F)';

  @override
  String get colorPickerTooltip => 'Color Picker';

  @override
  String get keyboardSoundTooltip => 'Keyboard Sound (ASMR)';

  @override
  String get cleanBuildCache => 'Clean Build Cache';

  @override
  String get buildCacheAlreadyEmpty => 'Build cache is already empty';

  @override
  String get cleanBuildCacheTitle => 'Clean build cache?';

  @override
  String cleanBuildCacheConfirm(String size) {
    return 'Only temporary folders (build, .dart_tool, android/.gradle, android/app/build) will be deleted.\n\nSpace to free: $size\nProject source code will not be affected.';
  }

  @override
  String cleanBuildCacheDone(String size) {
    return 'Build cache cleaned ($size)';
  }

  @override
  String get downloadFromGitMenu => 'Download from Git (file/folder)';

  @override
  String get insertAction => 'Insert';

  @override
  String get minimizeWindow => 'Minimize';

  @override
  String get restoreWindow => 'Restore';

  @override
  String get fullscreenWindow => 'Fullscreen';

  @override
  String get previewScreenMode => 'Full';

  @override
  String get previewPhoneMode => 'Phone';

  @override
  String get previewTabletMode => 'Tablet';

  @override
  String get previewRotate => 'Rotate';

  @override
  String get previewAuto => 'Auto';

  @override
  String get wakelockEnabledMsg =>
      'Wake lock active (screen stays on during builds/commands)';

  @override
  String get wakelockDisabledMsg => 'Wake lock disabled';

  @override
  String get terminalAppearanceTooltip => 'Background, palette and font';

  @override
  String get terminalHubTooltip =>
      'Quantum Terminal Hub (AI, Paths, Processes)';

  @override
  String selectedCharsCount(int count) {
    return 'Selected chars: $count';
  }

  @override
  String get selectTextHint =>
      'Select text directly in terminal (long press or drag)';

  @override
  String get emptyTerminalOutput => '(Empty terminal output)';

  @override
  String get filterAll => 'All';

  @override
  String get filterErrors => 'Errors';

  @override
  String get filterWarnings => 'Warnings';

  @override
  String get filterInfo => 'Info';

  @override
  String get errorCopied => 'Error copied';

  @override
  String get webStatic => 'Web (Static)';

  @override
  String get autoReloadLabel => 'Auto-Reload';

  @override
  String get browserLabel => 'Browser';

  @override
  String get apkNotBuiltYet => 'APK is not built yet. Click Build APK first.';

  @override
  String get apkOutdatedTitle => 'APK Outdated';

  @override
  String apkOutdatedMessage(String fileName) {
    return 'Project files were modified since the last APK build ($fileName).\n\nRebuilding is recommended. Install existing APK anyway?';
  }

  @override
  String get installAnyway => 'Install anyway';

  @override
  String installingApkWithoutAdb(String fileName, String size) {
    return 'Installing $fileName ($size)...';
  }

  @override
  String installStartedNatively(String method) {
    return 'Installation started natively ($method)';
  }

  @override
  String installErrorMsg(String message) {
    return 'Installation error: $message';
  }

  @override
  String get buildDoctorLabel => 'Build Doctor';

  @override
  String get acceleratorsLabel => 'Accelerators';

  @override
  String get selectBuildLabel => 'Build Commands ▾';

  @override
  String get buildCommandsTitle => 'Build Commands';

  @override
  String get buildProfileTooltip => 'Build profile';

  @override
  String get buildProfileTurbo => 'Turbo';

  @override
  String get buildProfileSafe => 'Safe';

  @override
  String get buildProfileTurboDesc => 'Turbo (ccache+mold)';

  @override
  String get buildProfileSafeDesc => 'Safe (Anti-Crash)';

  @override
  String get buildWebToApk => 'Build APK (Web→APK)';

  @override
  String errorDiagnosticsCount(int count) {
    return 'Error diagnostics ($count)';
  }

  @override
  String tipPrefix(String tip) {
    return '💡 Tip: $tip';
  }

  @override
  String get sendTextToPhoneTitle => 'Send text to phone';

  @override
  String get enterTextToSendHint => 'Enter text to send...';

  @override
  String get sendAction => 'Send';

  @override
  String get noCompiledApksFound =>
      'No compiled APK files found.\nBuild the project first using \"Build APK\" in the terminal.';

  @override
  String get installApkOnPhoneTitle => 'Install APK on phone';

  @override
  String get selectApkToInstallViaAdb =>
      'Select a file to install via USB/ADB:';

  @override
  String installingApkOnDevice(String name, String device) {
    return 'Installing $name on $device...';
  }

  @override
  String noLogcatEntriesForFilter(String level) {
    return 'No logcat entries for filter $level';
  }

  @override
  String logcatFetchError(String error) {
    return 'Error fetching logcat: $error';
  }

  @override
  String get wifiAdbConnectTitle => 'ADB Wi-Fi Connection';

  @override
  String get directConnection => 'Direct connection';

  @override
  String get pairingAndroid11 => 'Pairing (Android 11+)';

  @override
  String get ipAddressLabel => 'IP address';

  @override
  String get pairingPortLabel => 'Pairing port';

  @override
  String get portLabel => 'Port';

  @override
  String get pairingCode6Digits => 'Pairing code (6 digits)';

  @override
  String get enterIpPortCodeError => 'Enter IP, pairing port, and 6-digit code';

  @override
  String get enterIpPortError => 'Enter IP address and port';

  @override
  String get pairingInProgress => 'Pairing...';

  @override
  String connectingToTarget(String target) {
    return 'Connecting to $target...';
  }

  @override
  String pairingNextStepHint(String result) {
    return '$result\nNow enter the main Wi-Fi debugging port and tap \"Connect\".';
  }

  @override
  String get pairAction => 'Pair';

  @override
  String get connectAction => 'Connect';

  @override
  String get noDevicesConnected => 'No devices connected';

  @override
  String get selectDevice => 'Select device';

  @override
  String get connectUsbOtgTooltip => 'Connect USB (OTG cable)';

  @override
  String get connectWifiTooltip => 'Connect via Wi-Fi';

  @override
  String get installBuiltApkTooltip => 'Install built APK on phone';

  @override
  String get fixAdbTooltip => 'Fix and check ADB';

  @override
  String get refreshDevicesTooltip => 'Refresh device list';

  @override
  String get connectPhoneInstructionsTitle =>
      'Connect your phone via USB or Wi-Fi';

  @override
  String get connectPhoneInstructionsBody =>
      'To mirror the screen, send taps, and install APKs on a second phone:\n\n1. Connect phones with a Type-C (OTG) cable.\n2. Confirm the Android prompt \"Allow access to USB device\".\n3. Enable \"USB debugging\" in Developer Options on the target phone.\n4. Or connect over the same Wi-Fi network.';

  @override
  String get connectViaUsbOtg => 'Connect via USB (OTG)';

  @override
  String get viaWifiAction => 'Via Wi-Fi';

  @override
  String get rsaConfirmationRequired => 'RSA key confirmation required';

  @override
  String get rsaConfirmationInstructions =>
      'Unlock the second phone\'s screen.\nIn the Android prompt, check \"Always allow from this computer\" and tap OK.';

  @override
  String get checkStatusAction => 'Check status';

  @override
  String deviceOfflineTitle(String id) {
    return 'Phone is Offline ($id)';
  }

  @override
  String get deviceOfflineInstructions =>
      'Reconnect the Type-C cable or tap Reconnect USB.';

  @override
  String get reconnectUsbAction => 'Reconnect USB';

  @override
  String capturingScreen(String title) {
    return 'Capturing screen $title...';
  }

  @override
  String get pauseStreamTooltip => 'Pause stream';

  @override
  String get resumeStreamTooltip => 'Resume stream';

  @override
  String get takeScreenshotTooltip => 'Save screenshot to project';

  @override
  String screenshotSaved(String path) {
    return 'Screenshot saved:\n$path';
  }

  @override
  String screenshotError(String error) {
    return 'Screenshot error: $error';
  }

  @override
  String get refreshRateTooltip => 'Refresh rate';

  @override
  String get fpsFast => '5 FPS (fast)';

  @override
  String get fpsStandard => '2 FPS (standard)';

  @override
  String get fpsEco => '1 FPS (eco)';

  @override
  String get navBackTooltip => 'Back';

  @override
  String get navHomeTooltip => 'Home';

  @override
  String get navRecentsTooltip => 'Recents';

  @override
  String get navTextInputTooltip => 'Text input';

  @override
  String get navVolumeDownTooltip => 'Volume -';

  @override
  String get navVolumeUpTooltip => 'Volume +';

  @override
  String get navPowerTooltip => 'Power (Screen On/Off)';

  @override
  String get logcatFilterHint => 'Filter by text, tag, or PID...';

  @override
  String get logcatAllLevels => 'All levels';

  @override
  String get logcatErrorsLevel => 'Errors (E)';

  @override
  String get logcatWarningsLevel => 'Warnings (W)';

  @override
  String get logcatInfoLevel => 'Info (I)';

  @override
  String get logcatDebugLevel => 'Debug (D)';

  @override
  String get stopLiveStreamTooltip => 'Stop live stream';

  @override
  String get startLiveStreamTooltip => 'Start live stream';

  @override
  String get clearDeviceLogsTooltip => 'Clear device logs (adb logcat -c)';

  @override
  String get copyAllLogsTooltip => 'Copy all logs';

  @override
  String get logsCopiedToClipboard => 'Logs copied to clipboard';

  @override
  String get waitingForNewLogs => 'Waiting for new logs...';

  @override
  String get logsEmptyTapPlay => 'Logs are empty. Press Play to start.';

  @override
  String get buildFailedTitle => 'Build failed';

  @override
  String get buildSucceededTitle => 'Build ready';

  @override
  String get buildInProgressTitle => 'Building…';

  @override
  String gradleQuietHeartbeat(int seconds) {
    return 'Gradle is working, no output for ${seconds}s — normal for long stages';
  }

  @override
  String get sizeInspectorLabel => 'Size Inspector';

  @override
  String get workspaceDirNotSelected => 'Workspace directory not selected';

  @override
  String get selectValidKeystoreFile => 'Select a valid keystore file (.jks)';

  @override
  String keyCopiedToAndroid(String fileName) {
    return '✓ Key $fileName copied to android/ and android/app/';
  }

  @override
  String get keyPropertiesCreated =>
      '✓ Created android/key.properties with your passwords';

  @override
  String get projectReadyForReleaseApk =>
      '✓ Project is ready for automatic Release APK builds!';

  @override
  String keyConfiguredInProject(String fileName) {
    return '✓ Key $fileName configured in project!';
  }

  @override
  String keyConfigError(String error) {
    return 'Key configuration error: $error';
  }

  @override
  String get applyKeyToProjectButton =>
      'Apply key to project (Configure key.properties)';

  @override
  String get buildTargetDialogTitle => 'Build Target & Resources';

  @override
  String projectLabel(String name) {
    return 'Project: $name';
  }

  @override
  String get buildTargetDialogSubtitle =>
      'Configure target architecture and core optimization';

  @override
  String get deviceHardwareResources => 'Device Hardware Resources';

  @override
  String cpuCoresCount(int count) {
    return '$count CPU cores';
  }

  @override
  String get memoryLabel => 'Memory';

  @override
  String memoryFreeOfTotal(int free, int total) {
    return '$free MB free / $total MB';
  }

  @override
  String get gradleWorkersLabel => 'Gradle Workers';

  @override
  String workersOfCoresJvm(int workers, int cores, int heapMb) {
    return '$workers of $cores cores (JVM ${heapMb}M)';
  }

  @override
  String get performanceProfileLabel => 'Performance profile:';

  @override
  String get build4xFaster => '4x faster build';

  @override
  String workersCountLabel(int count) {
    return '$count workers';
  }

  @override
  String get modeTurboMax => 'Turbo (Max)';

  @override
  String get modeAutoBalanced => 'Auto (Balanced)';

  @override
  String get modeEco2Cores => 'Eco (2 cores)';

  @override
  String get targetArchAndFormat => 'Target architecture and format:';

  @override
  String get commandCopiedToClipboard => 'Command copied to clipboard';

  @override
  String get startBuildButton => 'Start Build';

  @override
  String get targetArm64D8Title => 'APK ARM64 with D8 (Fast · no R8)';

  @override
  String get targetArm64D8Desc =>
      'Ultra-fast release APK build using pure D8 without R8 shrinking (2x faster, less RAM).';

  @override
  String get targetArm64D8Badge => '⚡ D8 Fast · 2.5 min';

  @override
  String get targetArm64R8Title => 'APK ARM64 with R8 (64-bit · shrink)';

  @override
  String get targetArm64R8Desc =>
      'Release APK with full R8 code and resource shrinking for modern Android devices.';

  @override
  String get targetArm64R8Badge => 'R8 Release · 4-8 min';

  @override
  String get targetAabD8Title => 'AppBundle AAB with D8 (Fast · no R8)';

  @override
  String get targetAabD8Desc =>
      'Fast AAB build for Google Play using pure D8 without waiting for R8 (2x faster).';

  @override
  String get targetAabD8Badge => '⚡ Google Play D8 · 4 min';

  @override
  String get targetAabR8Title => 'AppBundle AAB with R8 (Google Play · shrink)';

  @override
  String get targetAabR8Desc =>
      'Google Play Store bundle with full R8 shrinking and minification.';

  @override
  String get targetArm32Title => 'APK ARMv7 (32-bit)';

  @override
  String get targetArm32Desc => 'For older smartphones and 32-bit ARM devices.';

  @override
  String get targetX8664Desc =>
      'For Android Studio emulators, Genymotion, and x86 tablets/PCs.';

  @override
  String get targetX8664Badge => 'Emulators';

  @override
  String get targetSplitTitle => 'Split APKs (all architectures)';

  @override
  String get targetSplitDesc =>
      'Generates 3 separate APKs (arm64, armv7, x86_64) in the project root.';

  @override
  String get targetSplitBadge => '3 APK files';

  @override
  String get targetDebugDesc =>
      'Debug build for quick testing with hot reload.';

  @override
  String get targetDebugBadge => 'Debug';

  @override
  String get hubTabAiAssistant => 'AI Assistant';

  @override
  String get hubTabInsertPath => 'Insert Path';

  @override
  String get hubTabHistory => 'History';

  @override
  String get hubTabProcesses => 'Processes';

  @override
  String get terminalErrorDetected => 'Terminal error detected!';

  @override
  String get analyzeWithAi => 'Analyze with AI';

  @override
  String get naturalLangCmdGen => 'Natural language command generator:';

  @override
  String get cmdGenHint =>
      'e.g.: build apk for all architectures or clean cache...';

  @override
  String get quickSmartScenarios => 'Quick smart scenarios:';

  @override
  String get searchProjectFilesHint => 'Search project files...';

  @override
  String get insertIntoTerminal => 'Insert into terminal';

  @override
  String get editInMicro => 'Edit in Micro';

  @override
  String get searchCmdHistoryHint => 'Search command history...';

  @override
  String get executeCmd => 'Execute';

  @override
  String get emergencyKillBgTasks => 'Emergency kill background tasks:';

  @override
  String get killGradleDaemons => 'Kill Gradle daemons';

  @override
  String get killGradleDaemonsDesc =>
      'Frees 1.5–3 GB RAM from stuck Gradle Daemons';

  @override
  String get killNodeProcesses => 'Kill Node.js processes';

  @override
  String get killNodeProcessesDesc =>
      'Kills stuck local servers and background scripts';

  @override
  String get cleanRamAndDiskCache => 'Clean RAM & disk cache';

  @override
  String get cleanRamAndDiskCacheDesc =>
      'Runs sync, drop_caches and apt-get clean';

  @override
  String get interactiveTuiTools => 'Interactive TUI tools:';

  @override
  String get touchEditor => 'Touch editor';

  @override
  String get cpuMonitor => 'CPU monitor';

  @override
  String get buildApkArm64Chip => 'Build APK ARM64 ⚡ (64-bit)';

  @override
  String get buildApkArmv7Chip => 'Build APK ARMv7 (32-bit)';

  @override
  String get buildApkX8664Chip => 'Build APK x86_64';

  @override
  String get buildAabChip => 'Build AppBundle (AAB Google Play)';

  @override
  String get buildSplitApksChip => 'Build Split APKs (v7/v8/x64)';

  @override
  String get visualGitLazygit => 'Visual Git (Lazygit)';

  @override
  String get touchEditorMicro => 'Touch Editor (Micro)';

  @override
  String get systemDoctorChip => 'System Doctor';

  @override
  String get openProjectFilesSubtitle => 'Open project files';

  @override
  String get addFileToProjectSubtitle => 'Add a file to project';

  @override
  String get phoneControlMirrorSubtitle => 'Phone control & screen mirror';

  @override
  String get cliAndBuildSubtitle => 'Command line & build';

  @override
  String get installingApkEllipsis => 'Installing APK...';

  @override
  String get installedSuccessCheck => '✓ Installed successfully';

  @override
  String installErrorWithMsg(String message) {
    return 'Installation error: $message';
  }

  @override
  String shareBuildText(String fileName) {
    return 'QuantumIDE Build: $fileName';
  }

  @override
  String shareFileError(String error) {
    return 'Failed to share file: $error';
  }

  @override
  String get appBundleReadyTitle => 'Google Play AppBundle Ready';

  @override
  String get apkBuildFinishedTitle => 'APK Build Finished';

  @override
  String sizeStatLabel(String size) {
    return 'Size: $size';
  }

  @override
  String timeStatLabel(String duration) {
    return 'Time: $duration';
  }

  @override
  String get pathCopiedToClipboard => 'Path copied to clipboard';

  @override
  String get installingEllipsis => 'Installing...';

  @override
  String get shareAction => 'Share';

  @override
  String get appSizeInspectorTitle => 'App Size Inspector';

  @override
  String get analyzingArchive => 'Analyzing archive contents...';

  @override
  String get failedToAnalyzePackage => 'Failed to analyze package structure';

  @override
  String get nativeLibsSo => 'Native libraries (.so)';

  @override
  String get dexBytecode => 'DEX code (bytecode)';

  @override
  String get assetsAndAiModels => 'Assets & AI models';

  @override
  String get resourcesUiImages => 'Resources (UI & images)';

  @override
  String get manifestAndSignature => 'Manifest & signature';

  @override
  String get largestFilesInArchive => 'Largest files inside archive:';

  @override
  String get tipSplitPerAbi =>
      'Split APK by ABI (`flutter build apk --split-per-abi`). This reduces each APK size by 50–65% by excluding unused CPU architectures.';

  @override
  String get tipR8Minify =>
      'Enable R8 minification (`minifyEnabled true`, `shrinkResources true`) in `build.gradle` to strip unused plugin code.';

  @override
  String get tipHeavyAssets =>
      'Heavy models or assets detected in assets/. Consider downloading neural networks on demand or quantizing weights to INT8.';

  @override
  String get tipBuildSizeOptimal => 'Build size is within optimal limits.';

  @override
  String get sizeOptimizationTips => 'Size optimization tips:';

  @override
  String get enterRepoOwnerRepoError =>
      'Enter repository in «owner/repo» format';

  @override
  String get pathIsFileNotFolder =>
      'The specified path is a file, not a folder';

  @override
  String get failedToLoadRepoContents => 'Failed to load repository contents';

  @override
  String downloadingFileProgress(String fileName) {
    return 'Downloading $fileName...';
  }

  @override
  String fileSavedInSubdir(String fileName, String subDir) {
    return '✓ File $fileName saved to $subDir/!';
  }

  @override
  String downloadErrorMsg(String error) {
    return 'Download error: $error';
  }

  @override
  String get couldNotDownload => 'Could not download';

  @override
  String downloadingFolderProgress(String folderName) {
    return 'Downloading folder $folderName...';
  }

  @override
  String downloadedFilesProgress(int count, String current) {
    return 'Downloaded $count files ($current)...';
  }

  @override
  String folderSavedSuccess(String folderName, int count) {
    return '✓ Folder $folderName ($count files) saved successfully!';
  }

  @override
  String folderDownloadError(String error) {
    return 'Folder download error: $error';
  }

  @override
  String get folderEmptyOrNetworkError => 'Folder is empty or network error';

  @override
  String get downloadFromGitTitle => 'Download from Git (file or folder)';

  @override
  String get repoOwnerRepoLabel => 'Repository (owner/repo):';

  @override
  String get repoHintExample => 'e.g. flutter/flutter or user/repo';

  @override
  String get branchFieldLabel => 'Branch:';

  @override
  String get openAction => 'Open';

  @override
  String get myReposLabel => 'My repositories: ';

  @override
  String get saveToProjectFolderLabel => 'Save to project folder: ';

  @override
  String get projectRootSubdirHint =>
      'project root (or enter subfolder, e.g. lib/models)';

  @override
  String get backAction => 'Back';

  @override
  String get loadingGithubFiles => 'Loading files from GitHub...';

  @override
  String get enterRepoAndTapOpen => 'Enter a repository and tap «Open»';

  @override
  String get folderEmptyOrNotLoaded =>
      'Folder is empty or files not loaded yet';

  @override
  String get downloadFolderBtn => 'Folder';

  @override
  String get downloadFileBtn => 'File';

  @override
  String get chatExportedCopied => 'Full chat, reasoning, and tool logs copied';

  @override
  String attachFileFailed(String error) {
    return 'Failed to attach file: $error';
  }

  @override
  String get scrollToBottomLabel => 'Bottom';

  @override
  String get newChatTooltip => 'New chat';

  @override
  String get chatHistoryTitle => 'Chat History';

  @override
  String get moreTooltip => 'More';

  @override
  String get copyFullChatTooltip => 'Copy full chat & logs';

  @override
  String get mcpServersLabel => 'MCP servers';

  @override
  String get apiProvidersLabel => 'API providers';

  @override
  String get clearChatTooltip => 'Clear chat';

  @override
  String get collapseTooltip => 'Collapse';

  @override
  String get expandTooltip => 'Expand';

  @override
  String get editingMessageBanner => 'Editing message';

  @override
  String get hideFileFromContext => 'Hide file from context';

  @override
  String get describeTaskForAgentHint => 'Describe a task for the agent...';

  @override
  String get askAboutCodeHint => 'Ask about code or project...';

  @override
  String get attachFileTooltip => 'Attach file';

  @override
  String get attachPhotoTooltip => 'Attach photo';

  @override
  String get stopGenerationTooltip => 'Stop generation';

  @override
  String get agentModeTooltip => 'Agent mode (edits files & runs commands)';

  @override
  String get askModeTooltip => 'Ask mode (answers only without editing files)';

  @override
  String get connectApiLabel => 'Connect API';

  @override
  String get tokenUsageAndLimitsTooltip => 'Token usage & limits';

  @override
  String get tokenTelemetryTitle => 'Token Telemetry & Limits';

  @override
  String get refreshOpenRouterLimits => 'Refresh OpenRouter limits';

  @override
  String get promptTokensLabel => 'Input tokens (Prompt)';

  @override
  String get completionTokensLabel => 'Output tokens (Completion)';

  @override
  String get totalSessionTokensLabel => 'Session total';

  @override
  String get sessionCostLabel => 'Session cost';

  @override
  String spentTotalAndToday(String total, String daily) {
    return 'Spent total: \$$total • Today: \$$daily';
  }

  @override
  String remainingLimitLabel(String remaining) {
    return 'Remaining limit: \$$remaining';
  }

  @override
  String freeRequestsTodayLabel(int remaining, int limit) {
    return 'Free requests today: $remaining / $limit';
  }

  @override
  String get selectModelTitle => 'Select Model';

  @override
  String get refreshModelsTooltip => 'Refresh models list';

  @override
  String allModelsCount(int count) {
    return 'All ($count)';
  }

  @override
  String freeModelsCount(int count) {
    return 'Free ($count)';
  }

  @override
  String get configureApiButton => 'Configure API';

  @override
  String get undoAction => 'Undo';

  @override
  String get acceptAction => 'Accept';

  @override
  String get undoFileTooltip => 'Undo file';

  @override
  String get acceptFileTooltip => 'Accept file';

  @override
  String get connectAiProviderTitle => 'Connect an AI Provider';

  @override
  String get connectAiProviderDesc =>
      'Add an OpenRouter, Gemini, OpenAI, Anthropic API key, or a local OpenAI-compatible server to start using Roxum AI.';

  @override
  String get configureApiOpenRouterBtn => 'Configure API / OpenRouter';

  @override
  String get roxumAgentEmptyDesc =>
      'Reads files, edits code with diff preview, checks diagnostics, and runs commands.';

  @override
  String get roxumAskEmptyDesc =>
      'Answers questions about code and architecture without modifying files.';

  @override
  String get copyAction => 'Copy';

  @override
  String get editAction => 'Edit';

  @override
  String get retryAction => 'Retry';

  @override
  String appliedToFile(String fileName) {
    return 'Applied to $fileName';
  }

  @override
  String get continueExecutionPrompt =>
      'Continue executing the task from where you left off and finish it.';

  @override
  String get continueExecutionBtn => 'Continue execution';

  @override
  String get retryResponseTooltip => 'Retry response';

  @override
  String get copyResponseTooltip => 'Copy response';

  @override
  String get responseCopied => 'Response copied';

  @override
  String get editAndSendAction => 'Edit and send';

  @override
  String get retryRequestAction => 'Retry request';

  @override
  String get roxumToolsAndKernelTitle => 'Roxum Agent Tools & Kernel';

  @override
  String get rootAccessNotFoundWarning =>
      'Root access (su) not detected, but Custom Kernel mode is enabled.';

  @override
  String get customKernelRootTitle =>
      'Custom Kernel (Root — no Ubuntu download)';

  @override
  String get customKernelActiveDesc =>
      'Active: commands and terminal run directly on the device kernel (Root/su)';

  @override
  String get customKernelDisabledDesc =>
      'Disabled: using Ubuntu 24.04 sandbox (PRoot)';

  @override
  String get coreIdeToolsHeader => 'CORE IDE TOOLS';

  @override
  String get extraToolsHeader => 'EXTRA TOOLS';

  @override
  String messagesCountSubtitle(int count) {
    return '$count messages';
  }

  @override
  String get deleteChatTooltip => 'Delete chat';

  @override
  String get providersAndApiTitle => 'Providers & API';

  @override
  String get checkLimitsBtn => 'Check limits';

  @override
  String keyLabel(String label) {
    return 'Key: $label';
  }

  @override
  String get localAiCustomOpenAiTitle => 'Local AI / Custom OpenAI';

  @override
  String get serverUrlHintLabel =>
      'Server URL (e.g. http://10.61.156.225:8080/v1)';

  @override
  String get bearerTokenLabel => 'Bearer Token / API Key (if needed)';

  @override
  String get autoFindModelsBtn => 'Auto-discover models';

  @override
  String get otherCloudProvidersTitle => 'Other cloud providers';

  @override
  String get noChangedFilesToAnalyze => 'No changed files to analyze';

  @override
  String get tokenRemoteBtn => 'Token / Remote';

  @override
  String get runningGitOperation => 'Running Git operation...';

  @override
  String get connectGithubBtn => 'Connect GitHub';

  @override
  String get gitAndVersionControlTitle => 'GIT & VERSION CONTROL';

  @override
  String get createNewBranchTooltip => 'Create new branch';

  @override
  String get openCommitGraphTooltip => 'Open commit & branch graph';

  @override
  String get refreshGitStatusTooltip => 'Refresh Git status';

  @override
  String get moreGitCommandsTooltip => 'More Git commands';

  @override
  String get stashChangesAction => 'Stash changes';

  @override
  String get downloadFromGithubAction => 'Download from GitHub';

  @override
  String get gitSettingsTokenAction => 'Git Settings / Token';

  @override
  String get gitCheatsheetAction => 'Git Cheatsheet';

  @override
  String get syncActionTooltip => 'Pull + Push in one action';

  @override
  String get fetchActionTooltip => 'Check remote updates (git fetch)';

  @override
  String get pullActionTooltip => 'Pull changes (long press — Pull --rebase)';

  @override
  String get pushActionTooltip => 'Push commits (long press — Force Push)';

  @override
  String get gitTabChanges => 'Changes';

  @override
  String get gitTabHistory => 'History';

  @override
  String get gitTabBranches => 'Branches';

  @override
  String get gitTabReleases => 'Releases';

  @override
  String commitMsgStagedHint(int count) {
    return 'Commit message ($count staged)...';
  }

  @override
  String get commitMsgAutoHint =>
      'Commit message (or leave for auto-message)...';

  @override
  String get generateCommitMsgTooltip => 'Generate commit message from changes';

  @override
  String commitStagedBtn(int count) {
    return 'Commit ($count)';
  }

  @override
  String commitAllBtn(int count) {
    return 'Commit all ($count)';
  }

  @override
  String get commitAndPushBtn => 'Commit + Push';

  @override
  String get filterChangedFilesHint => 'Filter changed files...';

  @override
  String mergeConflictsHeader(int count) {
    return 'MERGE CONFLICTS ($count)';
  }

  @override
  String get markResolvedTooltip => 'Mark resolved (git add)';

  @override
  String stagedHeader(int count) {
    return 'STAGED ($count)';
  }

  @override
  String get unstageAllBtn => 'Unstage all';

  @override
  String get stagedEmptyHint =>
      'Stage is empty — tap «+» below or tap «Commit all».';

  @override
  String get openFileInEditorTooltip => 'Open file in editor';

  @override
  String get unstageTooltip => 'Unstage';

  @override
  String workingChangesHeader(int count) {
    return 'CHANGES ($count)';
  }

  @override
  String get discardAllTooltip => 'Discard all changes';

  @override
  String get stageAllBtn => 'Stage all';

  @override
  String get addToGitignoreTooltip => 'Add to .gitignore';

  @override
  String get discardFileTooltip => 'Discard file changes';

  @override
  String get stageFileTooltip => 'Stage file';

  @override
  String showing150OfFiles(int count) {
    return 'Showing 150 of $count files. Add build/ and .dart_tool/ to .gitignore';
  }

  @override
  String get workingTreeCleanTitle => 'Working tree clean';

  @override
  String noUncommittedChangesOnBranch(String branch) {
    return 'No uncommitted changes on branch «$branch».';
  }

  @override
  String pushCommitsCount(int count) {
    return 'Push $count commit(s)';
  }

  @override
  String pullCommitsCount(int count) {
    return 'Pull $count commit(s)';
  }

  @override
  String popStashCount(int count) {
    return 'Pop Stash ($count)';
  }

  @override
  String get newBranchBtn => 'New branch';

  @override
  String get viewDiffAction => 'View diff';

  @override
  String get openInCodeEditorAction => 'Open in code editor';

  @override
  String get discardChangesAction => 'Discard changes';

  @override
  String get resetFileToLastCommitSubtitle => 'Reset file to last commit state';

  @override
  String get copyRelativePathAction => 'Copy relative path';

  @override
  String pathCopiedValue(String path) {
    return 'Path copied: $path';
  }

  @override
  String get searchCommitsHint => 'Search commits, SHA, author, tags...';

  @override
  String get graphBtnLabel => 'Graph';

  @override
  String get commitsNotFound => 'No commits found';

  @override
  String get copyFullShaTooltip => 'Copy full SHA';

  @override
  String get shaCopiedToClipboard => 'SHA copied to clipboard';

  @override
  String get revertActionLabel => 'Revert';

  @override
  String get branchFromHereLabel => 'Branch from here';

  @override
  String get tagCommitLabel => 'Tag commit';

  @override
  String get resetToCommitLabel => 'Reset to commit...';

  @override
  String affectedFilesHeader(int count) {
    return 'AFFECTED FILES ($count)';
  }

  @override
  String get fullCommitDiffHeader => 'FULL COMMIT DIFF';

  @override
  String get loadingDiffEllipsis => 'Loading diff...';

  @override
  String get searchBranchesHint => 'Search branches...';

  @override
  String get newShortBtn => 'New';

  @override
  String get remoteRepoNotConnected => 'Remote repository not connected';

  @override
  String get renameCurrentBranchTooltip => 'Rename current branch';

  @override
  String pushCountBtn(int count) {
    return 'Push ($count)';
  }

  @override
  String get pushBranchBtn => 'Push branch';

  @override
  String get branchTreeBtn => 'Branch tree';

  @override
  String localBranchesHeader(int count) {
    return 'LOCAL BRANCHES ($count)';
  }

  @override
  String get branchesNotFound => 'No branches found';

  @override
  String get currentBranchHeadSubtitle => 'Current branch (HEAD)';

  @override
  String get tapToSwitchSubtitle => 'Tap to switch';

  @override
  String get switchBranchBtn => 'Switch';

  @override
  String mergeIntoCurrentTooltip(String branch, String current) {
    return 'Merge $branch into current branch ($current)';
  }

  @override
  String deleteBranchTooltip(String branch) {
    return 'Delete branch $branch';
  }

  @override
  String remoteBranchesHeader(int count) {
    return 'REMOTE BRANCHES ($count)';
  }

  @override
  String stashStorageHeader(int count) {
    return 'STASH ($count)';
  }

  @override
  String get stashEmptyDesc =>
      'Stash is empty. Temporary storage lets you shelve edits before switching branches.';

  @override
  String onBranchLabel(String branch) {
    return 'on $branch';
  }

  @override
  String get remoteOriginTitle => 'Remote Repository (Origin)';

  @override
  String get changeActionBtn => 'Edit';

  @override
  String get remoteOriginNotSet =>
      'Remote origin not set. Tap «Edit» to connect GitHub.';

  @override
  String authorLabel(String name, String email) {
    return 'Author: $name <$email>';
  }

  @override
  String githubConnectedUser(String user) {
    return 'GitHub connected$user';
  }

  @override
  String get githubTokenNotConnected => 'GitHub token not connected';

  @override
  String get signInBtn => 'Sign in';

  @override
  String get releaseAndCloudBuildTitle => 'Release & Cloud APK Build';

  @override
  String get releaseAndCloudBuildDesc =>
      'Creates a semantic Git tag (vX.Y.Z) and pushes to GitHub to trigger GitHub Actions.';

  @override
  String get releaseAndApkBtn => 'Release + APK';

  @override
  String get addTagBtn => '+ Tag';

  @override
  String versionTagsHeader(int count) {
    return 'VERSION TAGS ($count)';
  }

  @override
  String get noTagsCreatedYet => 'No tags created yet';

  @override
  String deleteTagTooltip(String tag) {
    return 'Delete tag $tag';
  }

  @override
  String get switchAndMergeBranchesTitle => 'Switch & Merge Branches';

  @override
  String get createBranchBtn => 'Create branch';

  @override
  String get mergeIntoCurrentBtn => 'Merge into current';

  @override
  String newBranchFromRefTitle(String ref) {
    return 'New branch from $ref';
  }

  @override
  String get createNewBranchTitle => 'Create new branch';

  @override
  String get branchNameExampleHint => 'e.g. feat/new-ui or fix/auth';

  @override
  String get createAndSwitchBtn => 'Create & switch';

  @override
  String get renameBranchTitle => 'Rename branch';

  @override
  String get renameBtn => 'Rename';

  @override
  String deleteBranchQuestion(String branch) {
    return 'Delete branch $branch?';
  }

  @override
  String get localBranchWillBeDeleted => 'The local branch will be deleted.';

  @override
  String get deleteBtn => 'Delete';

  @override
  String resetToCommitTitle(String hash) {
    return 'Reset to commit $hash';
  }

  @override
  String get resetSoftSubtitle => 'Move HEAD, keeping all changes in Staged';

  @override
  String get resetMixedSubtitle =>
      'Move HEAD, keeping modified files in Working Tree';

  @override
  String get resetHardSubtitle =>
      'Completely reset code to this commit (unsaved edits will be lost!)';

  @override
  String get stashChangesDialogTitle => 'Stash Changes';

  @override
  String get stashDescOptionalHint => 'Stash description (optional)...';

  @override
  String get toStashBtn => 'Stash';

  @override
  String get noDiffData => 'No diff data';

  @override
  String get gitAndGithubSettingsTitle => 'Git & GitHub Settings';

  @override
  String get createOnGithubTab => 'Create on GitHub';

  @override
  String get existingUrlTab => 'Existing URL';

  @override
  String get githubPatLabel => 'GitHub Personal Access Token (PAT):';

  @override
  String get githubPatDesc =>
      'Required to push code and create repositories (repo & workflow scopes).';

  @override
  String get pasteFromClipboardTooltip => 'Paste from clipboard';

  @override
  String tokenValidMsg(String login) {
    return '✓ Token valid (@$login)';
  }

  @override
  String get tokenCheckWarning => '⚠ Token verification failed';

  @override
  String get checkTokenBtn => 'Verify token';

  @override
  String get newGithubRepoNameLabel => 'New GitHub repository name:';

  @override
  String get repoDescOptionalLabel => 'Repository description (optional):';

  @override
  String get shortProjectDescHint => 'Short project description...';

  @override
  String get repoPrivacyLabel => 'Repository visibility:';

  @override
  String get privateRepoLabel => 'Private';

  @override
  String get privateRepoDesc =>
      'Hidden from everyone. Only you can see the code.';

  @override
  String get publicRepoLabel => 'Public';

  @override
  String get publicRepoDesc => 'Open to everyone on the internet.';

  @override
  String get remoteUrlOriginLabel => 'Remote repository (Remote URL origin):';

  @override
  String get remoteUrlHint => 'https://github.com/user/repository.git';

  @override
  String get commitAuthorNameLabel => 'Commit author name (user.name):';

  @override
  String get commitAuthorEmailLabel => 'Commit author email (user.email):';

  @override
  String get enterValidPatForRepo =>
      'Enter and verify a GitHub token (PAT) to create a repository';

  @override
  String get enterRepoNameError => 'Enter repository name';

  @override
  String repoCreatedAndPushed(String name, String visibility) {
    return '✓ Repository «$name» ($visibility) created and pushed to GitHub!';
  }

  @override
  String get failedToCreateGithubRepo =>
      'Failed to create repository on GitHub';

  @override
  String get creatingEllipsis => 'Creating...';

  @override
  String createAndPushBtn(String visibility) {
    return 'Create & Push ($visibility)';
  }

  @override
  String get saveBtn => 'Save';

  @override
  String get saveAndPushBtn => 'Save & Push';

  @override
  String get forcePushQuestion => 'Run Force Push?';

  @override
  String get forcePushDesc =>
      'Runs safe git push --force-with-lease (useful after Amend or Reset).';

  @override
  String get discardFileQuestion => 'Discard file changes?';

  @override
  String discardFileDesc(String file) {
    return 'All unsaved edits in «$file» will be reverted to the last commit.';
  }

  @override
  String get discardBtn => 'Discard';

  @override
  String get discardAllQuestion => 'Discard ALL changes?';

  @override
  String get discardAllDesc =>
      'Runs git reset --hard HEAD && git clean -fd. All uncommitted edits will be deleted.';

  @override
  String get discardAllBtn => 'Discard all';

  @override
  String get createVersionTagTitle => 'Create version tag';

  @override
  String get tagNameExampleLabel => 'Tag name (e.g. v1.0.1)';

  @override
  String get descriptionLabel => 'Description';

  @override
  String get pushTagToGithubLabel => 'Push tag to GitHub (git push --tags)';

  @override
  String get createTagBtn => 'Create tag';

  @override
  String get releaseAndBuildModalTitle =>
      'Release & Build APK on GitHub Actions';

  @override
  String get releaseTagLabel => 'Release tag (vX.Y.Z)';

  @override
  String get releaseNotesLabel => 'Release notes';

  @override
  String get pushingToGithubEllipsis => 'Pushing to GitHub...';

  @override
  String get commitTagAndBuildBtn => 'Commit, tag & start build';

  @override
  String get gitGuideModalTitle => 'How Git Works in Quantum IDE';

  @override
  String get gitGuideModalBody =>
      '1. Working Tree → Staged:\n   • Modified (M) and untracked (U) files appear in the «Changes» tab.\n   • Tap a file to view Diff or «+» to stage it.\n\n2. Commit & Conventional Commits:\n   • Pick a prefix (feat:, fix:, refactor:) or tap «✨ AI» to auto-describe.\n   • «Amend» updates the previous commit without creating a new one.\n\n3. History & Branch Graph:\n   • Tap a commit in History to inspect patch, Cherry-pick, Revert, or Reset.\n\n4. Branches & Stash:\n   • Switch local/remote branches, Merge, and manage Stash in the «Branches» tab.';

  @override
  String get gitRepoNotInitialized => 'Git repository not initialized';

  @override
  String get gitRepoNotInitializedDesc =>
      'Initialize Git in this project to track changes, manage branches, and push to GitHub.';

  @override
  String get gitInitBtn => 'Initialize Git (git init)';

  @override
  String get selectedPathIsDirectoryError =>
      'The selected path is a directory. Please select a file inside the folder.';

  @override
  String get mcpCatAll => 'All';

  @override
  String get mcpCatReasoning => 'Reasoning';

  @override
  String get mcpCatSearchWeb => 'Search & Web';

  @override
  String get mcpCatDev => 'Development';

  @override
  String get mcpCatFiles => 'Files';

  @override
  String get mcpCatCloud => 'Cloud';

  @override
  String get mcpDescDartFlutter =>
      'Official Dart/Flutter MCP server: code analysis, tests, pub.dev, symbols, and formatting (PRoot / Desktop).';

  @override
  String get mcpDescContext7 =>
      'Up-to-date documentation and API examples for Flutter, Dart, Riverpod, JS, Python, and other libraries.';

  @override
  String get mcpDescFlutterSdk =>
      'Direct access to flutter/flutter documentation and source code: widgets, APIs, issues.';

  @override
  String get mcpDescDartSdk =>
      'Documentation and source code for dart-lang/sdk: Dart language, core libraries, and analyzer.';

  @override
  String get mcpDescFlutterPackages =>
      'Official flutter/packages: go_router, webview, camera, path_provider, etc.';

  @override
  String get mcpDescRiverpod =>
      'Documentation and source code for Riverpod — state management for Flutter.';

  @override
  String get mcpDescSeqThinking =>
      'Local server for deep step-by-step logical reasoning, decomposition, and complex task planning.';

  @override
  String get mcpDescMemoryGraph =>
      'Knowledge graph for long-term persistence of facts, entities, and architectural decisions across sessions.';

  @override
  String get mcpDescExa =>
      'Live neural search across the web, documentation, and code examples without local setup.';

  @override
  String get mcpDescDeepWiki =>
      'Explore architecture, modules, and documentation of any public GitHub repository.';

  @override
  String get mcpNameGitMcpAny => 'GitMCP: Any Repository';

  @override
  String get mcpDescGitMcpAny =>
      'Dynamic access to documentation and source code of any GitHub repository on demand.';

  @override
  String get mcpNameGithubToken => 'GitHub MCP (Token)';

  @override
  String get mcpDescGithubToken =>
      'Work with PRs, issues, branches, and GitHub code search (requires GITHUB_PERSONAL_ACCESS_TOKEN).';

  @override
  String get mcpDescFilesystem =>
      'Standard local MCP access to project files in /root/projects.';

  @override
  String get mcpDescFirebase =>
      'Manage Firestore, Authentication, Remote Config, Hosting, and Crashlytics via Firebase CLI.';

  @override
  String get mcpNameStitchUi => 'Stitch UI MCP (API Key)';

  @override
  String get mcpDescStitchUi =>
      'Generate modern UI screens and design mockups via Google Stitch (requires X-Goog-Api-Key).';

  @override
  String get mcpDescMsLearn =>
      'Official Microsoft documentation: Azure, .NET, TypeScript, Windows, and dev tools.';

  @override
  String get mcpDescCloudflare =>
      'Cloudflare Workers, Pages, R2, and D1 documentation for deploying web apps and APIs.';

  @override
  String get mcpDartBuiltInPkg => 'dart mcp-server (built into Flutter SDK)';

  @override
  String mcpCheckComponentsFailed(String error) {
    return 'Failed to check components: $error';
  }

  @override
  String get mcpInstallingStack =>
      'Installing MCP stack via npm (may take 1-2 min)…';

  @override
  String get mcpStackInstalled => 'MCP stack installed successfully ✓';

  @override
  String mcpInstallErrorCode(int code, String output) {
    return 'Install error (code $code): $output';
  }

  @override
  String mcpInstallError(String error) {
    return 'Install error: $error';
  }

  @override
  String mcpInstallingSingle(String name) {
    return 'Installing $name…';
  }

  @override
  String mcpSingleInstalled(String name) {
    return '$name installed ✓';
  }

  @override
  String mcpSingleInstallErrorCode(String name, int code, String output) {
    return 'Error installing $name (code $code): $output';
  }

  @override
  String mcpSingleInstallError(String name, String error) {
    return 'Error installing $name: $error';
  }

  @override
  String mcpKeyForTitle(String name) {
    return 'Key for $name';
  }

  @override
  String mcpSpecifyEnvVar(String key) {
    return 'Specify environment variable $key:';
  }

  @override
  String mcpSpecifyHttpHeader(String key) {
    return 'Specify HTTP header $key:';
  }

  @override
  String get mcpConnectBtn => 'Connect';

  @override
  String get mcpAddCustomServerTitle => 'Add custom MCP server';

  @override
  String get mcpServerNameLabel => 'Server name';

  @override
  String get mcpStdioCommandLabel =>
      'Command (e.g. dart mcp-server or npx -y ...)';

  @override
  String get mcpHttpUrlLabel => 'URL (Streamable HTTP / SSE)';

  @override
  String get mcpEnvVarsLabel => 'Environment variables (KEY=VALUE, optional)';

  @override
  String get mcpAuthHeadersLabel => 'Auth headers (Header: Value, optional)';

  @override
  String get mcpAddAndConnectBtn => 'Add & connect';

  @override
  String get mcpCatalogAndServersTitle => 'MCP Catalog & Servers';

  @override
  String mcpActiveToolsSummary(int connected, int tools) {
    return '$connected active • $tools tools';
  }

  @override
  String get mcpNotConnectedBadge => 'Not connected';

  @override
  String get mcpEcosystemSubtitle =>
      'Manage the Model Context Protocol ecosystem: server catalog for Flutter & dev, local components, and custom connections.';

  @override
  String get mcpServersTab => 'MCP Servers';

  @override
  String get mcpComponentsTab => 'Components';

  @override
  String get mcpSearchHint => 'Search MCP servers (name, tags, description)…';

  @override
  String get mcpAddCustomCardTitle => '+ Add custom MCP server';

  @override
  String get mcpAddCustomCardSubtitle =>
      'Connect any local script (Dart / Node.js / Python) or remote HTTP / SSE server.';

  @override
  String get mcpCustomServersHeader => 'CUSTOM SERVERS';

  @override
  String get mcpStatusDisconnected => 'Disconnected';

  @override
  String mcpStatusConnectedTools(int count) {
    return 'Enabled • $count tools';
  }

  @override
  String get mcpStatusConnecting => 'Connecting…';

  @override
  String get mcpStatusError => 'Error';

  @override
  String get mcpStatusEnabled => 'Enabled';

  @override
  String get mcpReconnectTooltip => 'Reconnect';

  @override
  String get mcpInstallAllBtn => 'Install full MCP stack in 1 click';

  @override
  String get mcpRefreshStatusBtn => 'Refresh status';

  @override
  String get mcpCheckingStatus => 'Checking…';

  @override
  String get mcpInstalledStatus => 'Installed';

  @override
  String get mcpMissingStatus => 'Missing';

  @override
  String get mcpReadyBtn => 'Ready';

  @override
  String get mcpInstallBtn => 'Install';

  @override
  String get roxumThinking => 'Thinking...';

  @override
  String roxumThoughtFor(String duration) {
    return 'Thought for $duration';
  }

  @override
  String get roxumThought => 'Thought';

  @override
  String roxumGroupAnalyzed(int count) {
    return 'Analyzed $count files';
  }

  @override
  String roxumGroupSearched(int count) {
    return 'Ran $count searches';
  }

  @override
  String roxumGroupExplored(int count) {
    return 'Explored $count paths';
  }

  @override
  String roxumCompletedSteps(int total) {
    return 'Completed $total steps';
  }

  @override
  String roxumCompletedStepsFailed(int total, int failed) {
    return 'Completed $total steps · $failed failed';
  }

  @override
  String get roxumOutputTruncated => '[… truncated …]';

  @override
  String get roxumRunningEllipsis => 'running…';

  @override
  String get roxumVerbAnalyzed => 'Analyzed';

  @override
  String get roxumVerbCreated => 'Created';

  @override
  String get roxumVerbEdited => 'Edited';

  @override
  String get roxumVerbSearched => 'Searched';

  @override
  String get roxumVerbExplored => 'Explored';

  @override
  String get roxumVerbCheckedDiagnostics => 'Checked diagnostics';

  @override
  String get roxumVerbCheckedEnvironment => 'Checked environment';

  @override
  String get roxumVerbInstalled => 'Installed';

  @override
  String get roxumVerbRan => 'Ran';

  @override
  String get roxumVerbExecuted => 'Executed';

  @override
  String get roxumFileUpdatedNoDiff => 'File updated with no text diff';

  @override
  String get roxumNewFileCreated => 'New file created';

  @override
  String roxumShowMoreLines(int count) {
    return 'Show $count more lines';
  }

  @override
  String get roxumCollapse => 'Collapse';

  @override
  String get roxumCopiedCheck => 'Copied ✓';

  @override
  String cpuLoadWithBuild(String total, String build, String ide) {
    return 'CPU $total% · build $build% · IDE $ide%';
  }

  @override
  String cpuLoadIdle(String total, String ide) {
    return 'CPU $total% · IDE $ide%';
  }

  @override
  String buildCoresAndRam(String cores, int totalCores, String ram) {
    return 'Build using $cores of $totalCores cores · RAM $ram';
  }

  @override
  String get requiredComponentsTitle => 'Required Components';

  @override
  String projectNameTypeLabel(String name, String type) {
    return 'Project: $name ($type)';
  }

  @override
  String missingComponentsDesc(int count) {
    return 'Missing components detected for full operation and building of this project ($count):';
  }

  @override
  String get notInstalledLabel => 'Not installed';

  @override
  String get installAllOneClick => 'Install All in 1 Click';

  @override
  String installingComponentsTerminal(int count) {
    return 'Component installation started in terminal ($count)';
  }

  @override
  String get laterAction => 'Later';

  @override
  String get allSettingsCategory => 'All Settings';

  @override
  String get terminalAndBuildCategory => 'Terminal & Build';

  @override
  String get editorSyntaxThemeTitle => 'Editor Syntax Theme';

  @override
  String get formatOnSaveTitle => 'Format on Save';

  @override
  String get formatOnSaveSubtitle =>
      'Automatically format code with LSP when saving a file';

  @override
  String get keyboardSoundTitle => 'Keyboard Sound (ASMR Switches)';

  @override
  String get keyboardSoundSubtitle =>
      'Choose mechanical switches (Cherry Blue, Holy Panda) and feedback';

  @override
  String get terminalApkSdkHeader => 'Terminal, APK Build & SDK';

  @override
  String get customizeUiVirtualKeysTitle => 'Customize UI & Virtual Keys';

  @override
  String get customizeUiVirtualKeysSubtitle =>
      'Configure button height, font, order, and tabs';

  @override
  String get terminalFontFamilyTitle => 'Terminal Font Family';

  @override
  String get deviceScreenSimulatorTitle => 'Device Screen Simulator';

  @override
  String get deviceScreenSimulatorSubtitle =>
      'Preview UI across phone and tablet screen sizes';

  @override
  String get aiAgentApiKeysHeader => 'AI Agent & API Keys';

  @override
  String get apiKeyNotSet => 'Not set';

  @override
  String get apiKeyNotSetAllModels => 'Not set (all models access)';

  @override
  String get freeBackgroundRamTitle => 'Free Background RAM (Gradle / LSP)';

  @override
  String freeBackgroundRamSubtitle(
    String appRam,
    String freeGb,
    String totalGb,
  ) {
    return 'Quantum IDE uses $appRam • Device free: $freeGb of $totalGb GB';
  }

  @override
  String get freeRamBadge => 'FREE RAM';

  @override
  String get backgroundDaemonsStoppedMsg =>
      'Background Gradle/Kotlin daemons stopped, memory freed';

  @override
  String get networkInspectorSubtitle =>
      'Inspect HTTP/REST requests and export cURL';

  @override
  String get systemLogsTitle => 'System Logs (Talker)';

  @override
  String get systemLogsSubtitle => 'IDE diagnostics and runtime logs';

  @override
  String get stackWebSummary => 'Preinstalled: Node.js, npm, Git';

  @override
  String get stackPythonSummary => 'Python 3 preinstalled; installs: pip, venv';

  @override
  String get stackAndroidSummary =>
      'JDK 17 and Flutter preinstalled; installs if needed';

  @override
  String get stackJava21Summary => 'Installs: openjdk-21-jdk-headless';

  @override
  String get stackCppSummary =>
      'Clang/CMake preinstalled; installs: gcc, g++, make, gdb';

  @override
  String get stackGoSummary => 'Installs: golang-go';

  @override
  String get stackRustSummary => 'Installs: rustc, cargo';

  @override
  String get stackPhpSummary => 'Installs: php-cli, composer';

  @override
  String get enablingNativeRootLog =>
      'Enabling direct device kernel execution (Root Mode)...';

  @override
  String get nativeRootReadyLog =>
      '✓ Native kernel environment ready without downloading Ubuntu.';

  @override
  String get linuxEnvUpdateAvailable => 'Linux environment update available';

  @override
  String get ubuntu2404UpdateSubtitle =>
      'New Ubuntu 24.04 LTS + Flutter 3.50.0 image';

  @override
  String currentEnvSummary(String os, String glibc, String flutter) {
    return 'Current environment: $os · GLIBC $glibc · Flutter $flutter';
  }

  @override
  String get glibcUpgradeNote =>
      '• GLIBC 2.31 → GLIBC 2.39 (required for Dart 3.14 / Flutter 3.50+)';

  @override
  String get includedToolsNote =>
      '• Included: Git, Node.js, Python 3, Clang/CMake, JDK 17, Flutter 3.50';

  @override
  String get projectsPreservedNote =>
      'Your projects (/root/projects), .ssh, .gitconfig, .gemini and settings will be preserved automatically.';

  @override
  String get updateToUbuntu2404Btn => 'Update to Ubuntu 24.04';

  @override
  String get nativeRootModeStatus =>
      'Mode: Direct execution on device kernel (Root / Without Ubuntu)';

  @override
  String get executionModeHeader => 'Execution Mode';

  @override
  String get ubuntuProotSubtitle =>
      'Download Ubuntu container (no Root required)';

  @override
  String get nativeKernelRootTitle => 'Device Kernel (Root)';

  @override
  String get nativeKernelRootActive =>
      '✓ Root active: run without downloading Ubuntu';

  @override
  String get nativeKernelRootSubtitle =>
      'Directly on device kernel without downloading Ubuntu';

  @override
  String get preinstalledStacksNote =>
      'Already included in image: Git, Node.js, Python 3, Clang/CMake, JDK 17, and Flutter. Select any extras to install (already installed items are skipped automatically):';

  @override
  String get launchOnNativeKernelBtn =>
      'Launch on Device Kernel (Without Ubuntu)';

  @override
  String get inImageBadge => 'Included';

  @override
  String get sdExportError => 'SD card export error';

  @override
  String sdProjectUpdated(String name, int files, String apkPart, String dest) {
    return 'Project \"$name\" updated on SD: $files files$apkPart ($dest)';
  }

  @override
  String sdAllUpdated(int projects, int files, String apkPart, String dest) {
    return 'Updated on SD: $projects projects, $files files$apkPart ($dest)';
  }

  @override
  String projectOpenedPath(String path) {
    return 'Project opened: $path';
  }

  @override
  String get gitAndGithubTooltip => 'Git & GitHub (Clone / Repositories)';

  @override
  String get gitAndGithubLabel => 'Git & GitHub';

  @override
  String get packagesAndSdkLabel => 'Packages & SDK';

  @override
  String get devToolsTooltip =>
      'Developer Tools (SQLite, SFTP, Servers, DevTools)';

  @override
  String get devToolsTitle => 'Developer Tools';

  @override
  String get updateOnSdTooltip => 'Update on SD';

  @override
  String openFolderInManagerWithPath(String path) {
    return 'Open folder in file manager ($path)';
  }

  @override
  String get openFolderInManagerTooltip => 'Open folder in file manager';

  @override
  String get showInFileManagerLabel => 'Show in File Manager';

  @override
  String get checkingUpdatesMsg => 'Checking for QuantumIDE updates...';

  @override
  String upToDateVersionMsg(String version) {
    return 'QuantumIDE v$version • Up to date';
  }

  @override
  String get updateAvailableTitle => 'Update available';

  @override
  String currentVersionOneClick(String version) {
    return 'Current version: v$version • 1-click update';
  }

  @override
  String get hideTooltip => 'Hide';

  @override
  String get downloadingEllipsis => 'Downloading...';

  @override
  String get updateAppBtn => 'Update app';

  @override
  String get detailsBtn => 'Details';

  @override
  String get recommendedComponentsTitle => 'Recommended Components';

  @override
  String get recommendedComponentsSubtitle => 'Vulkan 3D, Box64 & APK Build';

  @override
  String get recommendedComponentsDesc =>
      'For maximum speed, hardware Vulkan 3D acceleration, x86_64 emulation, and reliable APK builds, installing these packages is recommended:';

  @override
  String get requiredBadge => 'Required';

  @override
  String get doNotShowOnStartup => 'Do not show again on startup';

  @override
  String get openPackageManagerBtn => 'Open Package Manager';

  @override
  String get recommendedEnvComponentsTitle =>
      'Recommended Environment Components';

  @override
  String availableCountBadge(int count) {
    return '$count available';
  }

  @override
  String get recommendedEnvComponentsDesc =>
      'Vulkan 3D, Box64, Build Environment Fix, and APK signing tools for Android.';

  @override
  String get configurePackagesBtn => 'Configure packages';

  @override
  String get quantumIdeUpdateTitle => 'QuantumIDE Update';

  @override
  String versionLabel(String version, String size) {
    return 'Version: v$version$size';
  }

  @override
  String get whatsNewLabel => 'What\'s new:';

  @override
  String get downloadAndInstallBtn => 'Download & Install';

  @override
  String get filterAllProjects => 'All projects';

  @override
  String get filterRustScripts => 'Rust / Scripts';

  @override
  String get devToolPackagesTitle => 'Packages & SDK (Market)';

  @override
  String get devToolPackagesSubtitle =>
      'Install compilers, libraries, and Linux tools';

  @override
  String get devToolServersTitle => 'Local Servers';

  @override
  String get devToolServersSubtitle => 'Manage running web servers and ports';

  @override
  String get devToolSqliteTitle => 'Database Inspector (SQLite)';

  @override
  String get devToolSqliteSubtitle => 'Browse tables and run SQL queries';

  @override
  String get devToolSftpTitle => 'Remote Access (SFTP / SSH)';

  @override
  String get devToolSftpSubtitle =>
      'Connect to remote servers and transfer files';

  @override
  String get devToolUtilsTitle => 'Engineering Utilities (DevTools)';

  @override
  String get devToolUtilsSubtitle =>
      'JSON formatter, Regex tester, hash & color generator';

  @override
  String get devToolRestTitle => 'REST API Client';

  @override
  String get devToolRestSubtitle =>
      'Send HTTP requests (GET/POST/PUT/DELETE) and inspect responses';

  @override
  String get devToolNetworkTitle => 'Network Inspector';

  @override
  String get devToolNetworkSubtitle =>
      'Monitor HTTP/API requests, statuses, headers, and latency';

  @override
  String get devToolFilesTitle => 'File Explorer';

  @override
  String get devToolFilesSubtitle =>
      'Browse directories and quick-access device files';

  @override
  String get devToolsSheetSubtitle =>
      'Extra utilities are grouped here to keep the workspace clean.';

  @override
  String get updateProjectsOnSdTooltip => 'Update projects on SD card';

  @override
  String get sortByNameTooltip => 'Sort: by name';

  @override
  String get sortByDateTooltip => 'Sort: by date';

  @override
  String get tplFlutterSubtitle => 'Android, iOS, Web & Desktop with Dart';

  @override
  String get tplAndroidKotlinSubtitle => 'Native Android app (Kotlin + Gradle)';

  @override
  String get tplAndroidJavaSubtitle => 'Native Android app (Java + Gradle)';

  @override
  String get tplNodeSubtitle => 'REST API, Express & npm';

  @override
  String get tplPythonSubtitle => 'Scripts, FastAPI, automation & AI';

  @override
  String get tplRustSubtitle => 'Systems code with Cargo / Rust';

  @override
  String get enterProjectNameError => 'Enter a project name';

  @override
  String get projectTypeSection => 'PROJECT TYPE';

  @override
  String get projectNameSection => 'PROJECT NAME';

  @override
  String get projectLocationSection => 'LOCATION FOLDER';

  @override
  String get chooseFolderTooltip => 'Choose folder';

  @override
  String get domainOrgSection => 'DOMAIN (ORG)';

  @override
  String get targetPlatformsSection => 'TARGET PLATFORMS';

  @override
  String get unknown => 'Unknown';

  @override
  String errorPrefix(String message) {
    return 'Error: $message';
  }
}
