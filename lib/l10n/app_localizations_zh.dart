// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'QuantumIDE';

  @override
  String get explorer => '资源管理器';

  @override
  String get newFile => '新建文件';

  @override
  String get newFolder => '新建文件夹';

  @override
  String get refresh => '刷新';

  @override
  String get rename => '重命名';

  @override
  String get delete => '删除';

  @override
  String get cancel => '取消';

  @override
  String get save => '保存';

  @override
  String get create => '创建';

  @override
  String get projectNotOpened => '项目未打开';

  @override
  String get selectFileToStart => '在资源管理器中选择文件以开始工作';

  @override
  String get openExplorer => '打开资源管理器';

  @override
  String get confirmDelete => '确认删除';

  @override
  String areYouSureDelete(String name) {
    return '您确定要删除 $name 吗？';
  }

  @override
  String get terminal => '终端';

  @override
  String get run => '运行';

  @override
  String get build => '构建';

  @override
  String get aiAgent => 'AI 代理';

  @override
  String get servers => '服务器';

  @override
  String get buildLogs => '构建日志';

  @override
  String get appLogs => '应用日志';

  @override
  String get copy => '复制';

  @override
  String get stop => '停止';

  @override
  String get hotReload => '热重载';

  @override
  String get clear => '清除';

  @override
  String get runProject => '运行项目';

  @override
  String get pubGet => '酒吧获取';

  @override
  String get setupSdk => '设置 SDK';

  @override
  String get clean => '清理';

  @override
  String get buildApk => '构建 APK';

  @override
  String get welcomeMessage => '欢迎使用您的优质环境。';

  @override
  String get typeRunToStart => '输入 run 启动您的项目。';

  @override
  String get settings => '设置';

  @override
  String get interfaceAndLocalization => '界面与本地化';

  @override
  String get language => '语言';

  @override
  String get theme => '主题';

  @override
  String get darkTheme => '深色主题';

  @override
  String get lightTheme => '浅色主题';

  @override
  String get colorPalette => '调色板';

  @override
  String get customColor => '自定义颜色';

  @override
  String get accentColor => '强调色';

  @override
  String get projectIcon => '项目图标';

  @override
  String get defaultAccent => '默认';

  @override
  String get codeEditor => '代码编辑器';

  @override
  String get editorFontSize => '编辑器字号';

  @override
  String get autoCompletion => '自动补全';

  @override
  String get showCodeHints => '显示代码提示';

  @override
  String get aiAutoCompletion => 'AI 自动补全';

  @override
  String get geminiCodeGeneration => 'Gemini 代码生成';

  @override
  String get wordWrap => '自动换行';

  @override
  String get wordWrapDescription => '在编辑器中自动换行';

  @override
  String get lineNumbers => '行号';

  @override
  String get showLineNumbers => '显示行号';

  @override
  String get minimap => '缩略图';

  @override
  String get showMinimap => '显示编辑器缩略图';

  @override
  String get autoSave => '自动保存';

  @override
  String get autoSaveDescription => '2秒后自动保存更改';

  @override
  String get terminalFontSize => '终端字号';

  @override
  String get terminalTheme => '终端主题';

  @override
  String get toolsAndAi => '工具与 AI';

  @override
  String get aiProviders => 'AI 提供商';

  @override
  String get aiProvidersSubtitle => 'Gemini、OpenAI、Ollama 等';

  @override
  String get ubuntuPackages => 'Ubuntu 软件包';

  @override
  String get manageCliTools => '管理命令行工具';

  @override
  String get hosts => '主机';

  @override
  String get localRemoteHosts => '本地/远程主机';

  @override
  String get system => '系统';

  @override
  String get showHiddenFiles => '显示隐藏文件';

  @override
  String get showHiddenFilesDescription => '显示 .* 文件';

  @override
  String get vibration => '震动';

  @override
  String get hapticFeedback => '触觉反馈';

  @override
  String get aboutApp => '关于应用';

  @override
  String get aboutAppSubtitle => 'Quantum IDE v1.0.0';

  @override
  String get selectPalette => '选择调色板';

  @override
  String get close => '关闭';

  @override
  String get resetToDefault => '重置为默认';

  @override
  String get aboutDialogContent =>
      '基于 Flutter 构建的 AI 驱动移动端 IDE。\n© 2026 Quantum IDE';

  @override
  String get ubuntuDarkPurple => 'Ubuntu 暗紫';

  @override
  String get pureDark => '纯黑';

  @override
  String get searchProjects => '搜索项目...';

  @override
  String get open => '打开';

  @override
  String get market => '市场';

  @override
  String projectsHeader(int count) {
    return '项目 ($count)';
  }

  @override
  String get noProjects => '无项目';

  @override
  String get nothingFound => '未找到任何内容';

  @override
  String get createFirstProject => '创建第一个项目';

  @override
  String get projectActions => '项目操作';

  @override
  String get fixAndroidBuild => '修复 Android 构建 (AGP + compileSdk)';

  @override
  String get patchAndroidBuildDescription =>
      '修复 android-36 / AGP 8.7.3 / compileSdk 35';

  @override
  String get buildApkDescription => 'flutter build apk --debug';

  @override
  String apkBuildFixed(String name) {
    return '已修复项目 \"$name\" 的 Android 构建文件';
  }

  @override
  String confirmDeleteTitle(String name) {
    return '确认删除';
  }

  @override
  String get confirmDeleteMessage => '仅从列表中删除，还是同时删除文件？';

  @override
  String get deleteFromListOnly => '仅从列表';

  @override
  String get deleteFromDisk => '从磁盘中删除';

  @override
  String get projectSettings => '项目设置';

  @override
  String get createProject => '创建项目';

  @override
  String get projectName => '项目名称';

  @override
  String get projectType => '项目类型';

  @override
  String get androidCompileSdkVersion => 'ANDROID compileSdk 版本';

  @override
  String get defaultSdkVersion => '默认: 35';

  @override
  String get targetPlatforms => '目标设备 / 平台';

  @override
  String get saveAction => '保存';

  @override
  String get code => '代码';

  @override
  String get preview => '预览';

  @override
  String get fastCommands => '快速命令';

  @override
  String get serverAddress => '服务器地址';

  @override
  String copied(String value) {
    return '已复制: $value';
  }

  @override
  String get stopServer => '停止';

  @override
  String get command => '命令';

  @override
  String get serverStarted => '服务器已启动';

  @override
  String get openAddressInBrowser => '在 Android 浏览器中打开此地址';

  @override
  String get copyUrl => '复制 URL';

  @override
  String get openProjectToSeeCommands => '打开项目以查看运行命令';

  @override
  String get running => '运行中...';

  @override
  String get chat => '聊天';

  @override
  String get agents => '代理';

  @override
  String askAiHint(String provider) {
    return '咨询 $provider...';
  }

  @override
  String get selectModel => '选择模型';

  @override
  String get clearHistory => '清除历史记录';

  @override
  String get askAboutCode => '咨询关于代码的问题';

  @override
  String get you => '您';

  @override
  String workingOnFile(String file, String code, String question) {
    return '我正在处理文件：$file。\n以下是其内容：\n```\n$code\n```\n\n我的问题：$question';
  }

  @override
  String get aiAskDialogTitle => 'AI 代理查询';

  @override
  String aiAskFolder(String name) {
    return '文件夹: $name';
  }

  @override
  String aiAskFile(String name) {
    return '文件: $name';
  }

  @override
  String get aiAskFolderHint => '描述任务 (例如 \"创建控制器\", \"添加数据模型\"...)';

  @override
  String get aiAskFileHint => '需要做什么？(例如 \"添加邮箱验证\", \"优化方法\"...)';

  @override
  String get decline => '拒绝';

  @override
  String get apply => '应用';

  @override
  String get showChanges => '显示更改';

  @override
  String changesInFile(String name) {
    return '文件 $name 中的更改';
  }

  @override
  String get noFilesFound => '未找到文件';

  @override
  String get retry => '重试';

  @override
  String errorOccurred(String error) {
    return '错误: $error';
  }

  @override
  String get aiProvidersInfo =>
      '添加不同 AI 提供商的 API 密钥。本地模型 (Ollama/LM Studio) 不需要密钥。';

  @override
  String get activeProvider => '激活的提供商';

  @override
  String get requiresApiKeyLabel => '需要 API 密钥';

  @override
  String get localNoKey => '本地 — 无需密钥';

  @override
  String get activeCaps => '激活';

  @override
  String get apiKeyLabel => 'API 密钥';

  @override
  String get keySaved => 'API 密钥已保存';

  @override
  String get urlSaved => 'URL 已保存';

  @override
  String get serverUrlLabel => '服务器 URL';

  @override
  String get ollamaPhoneHint =>
      '💡 要从手机连接，请使用电脑\'的 IP 地址 (例如 http://192.168.1.10:11434)';

  @override
  String get modelLabel => '模型';

  @override
  String get searching => '搜索中...';

  @override
  String get findModels => '查找模型';

  @override
  String get searchModelHint => '搜索模型 (qwen, gemini, free...)';

  @override
  String get customModelHint => '或手动输入模型名称...';

  @override
  String modelInstalled(String name) {
    return '模型设置为 $name';
  }

  @override
  String get modelsNotFound => '未找到模型。点击 \"查找模型\"。';

  @override
  String get available => '可用';

  @override
  String get quotaLimit => '配额限制 / 高负载';

  @override
  String get unavailable => '不可用';

  @override
  String get availableCaps => '可用';

  @override
  String get activateProvider => '激活提供商';

  @override
  String providerActivated(String name) {
    return '$name 已激活';
  }

  @override
  String get send => '发送';

  @override
  String get acceptAll => '全部接受';

  @override
  String get rejectAll => '全部拒绝';

  @override
  String get projectAnalysis => '项目分析';

  @override
  String problemsFound(int count, int errors, int warnings) {
    return '发现问题: $count ($errors 个错误, $warnings 个警告)';
  }

  @override
  String get fixWithAi => '使用 AI 修复';

  @override
  String runningCommand(String command) {
    return '执行命令';
  }

  @override
  String applyingChange(String path) {
    return '正在应用更改: $path...';
  }

  @override
  String fileSuccessfullyWritten(String path) {
    return '文件 $path 写入成功。';
  }

  @override
  String fileSuccessfullyDeleted(String path) {
    return '文件 $path 删除成功。';
  }

  @override
  String commandExecutedResult(String command, String result) {
    return '命令 \"$command\" 已执行。结果:\n$result';
  }

  @override
  String commandSentToTerminal(String command) {
    return '命令 \"$command\" 已发送至终端。';
  }

  @override
  String unknownActionType(String type) {
    return '未知操作类型: $type';
  }

  @override
  String failedToApplyAction(String error) {
    return '应用操作失败: $error';
  }

  @override
  String get noErrorsFound => '未发现错误';

  @override
  String get noErrorsDescription => '代码分析器已检查您的项目。未发现问题或警告。';

  @override
  String get closeProject => '关闭项目';

  @override
  String get closeProjectConfirm => '您确定要关闭此项目吗？';

  @override
  String get sortByName => '按名称';

  @override
  String get sortBySize => '按大小';

  @override
  String get sortByDate => '按日期';

  @override
  String get goToDefinition => '转到定义';

  @override
  String get documentation => '文档';

  @override
  String get usages => '使用情况';

  @override
  String get cut => '剪切';

  @override
  String get paste => '粘贴';

  @override
  String get selectAll => '全选';

  @override
  String get line => '行';

  @override
  String get column => '列';

  @override
  String get info => '信息';

  @override
  String get ok => '确定';

  @override
  String get problems => '问题';

  @override
  String get packages => '包';

  @override
  String get tools => '工具';

  @override
  String get searchFiles => '搜索文件...';

  @override
  String get imageLoadError => '加载图片出错';

  @override
  String get unsaved => '未保存';

  @override
  String get saved => '已保存';

  @override
  String lineCol(int line, int col) {
    return '第 $line 行，第 $col 列';
  }

  @override
  String get noOpenFiles => '编辑器中无打开的文件';

  @override
  String get fileNotFoundOnDisk => '磁盘上未找到文件';

  @override
  String parsingError(String error) {
    return '解析错误: $error';
  }

  @override
  String get outlineEmptyOrUnsupported => '大纲为空或不支持';

  @override
  String outlineHeader(String filename) {
    return '结构: $filename';
  }

  @override
  String get projectFolderNotFound => '未找到项目文件夹';

  @override
  String get rootFiles => '[根目录文件]';

  @override
  String scanningError(String error) {
    return '扫描错误: $error';
  }

  @override
  String get deleteFileConfirmTitle => '删除文件';

  @override
  String deleteFileConfirmMessage(String name, String size) {
    return '您确定要永久删除文件吗：\n\n$name\n大小: $size？';
  }

  @override
  String get fileDeletedSuccess => '文件删除成功';

  @override
  String deleteFileError(String error) {
    return '删除错误: $error';
  }

  @override
  String get diskSpaceAnalysis => '磁盘空间分析...';

  @override
  String get projectFolderEmpty => '项目文件夹为空';

  @override
  String get projectSize => '项目大小:';

  @override
  String get folderDistribution => '文件夹分布';

  @override
  String get topHeavyFiles => '前 10 大文件';

  @override
  String get noHeavyFiles => '没有大文件';

  @override
  String get searchPlaceholder => '搜索内容...';

  @override
  String get searchCaseSensitive => '区分大小写';

  @override
  String get searchWholeWord => '全字匹配';

  @override
  String get searchRegex => '正则表达式';

  @override
  String get searchInvalidRegex => '正则表达式无效';

  @override
  String get searchNoMatches => '未找到匹配项';

  @override
  String searchMatchesFound(int matches, int files) {
    return '在 $files 个文件中找到 $matches 处匹配';
  }

  @override
  String searchError(String error) {
    return '搜索出错: $error';
  }

  @override
  String get searchingInProgress => '搜索中...';

  @override
  String get searchPrompt => '输入查询进行搜索';

  @override
  String get apkSigner => 'APK 签名器';

  @override
  String get createKeystore => '创建密钥库';

  @override
  String get stepSelectApk => '步骤 1：选择要签名的 APK';

  @override
  String get selectApk => '选择 APK';

  @override
  String get selectCustomPath => '指定自定义路径...';

  @override
  String get apkPathHint => '设备上 APK 文件的完整路径';

  @override
  String get stepSelectKeystore => '步骤 2：选择密钥库';

  @override
  String get selectKeystore => '选择密钥库';

  @override
  String get keystorePathHint => '.jks/.keystore 文件的完整路径';

  @override
  String get stepSignSettings => '步骤 3：签名设置';

  @override
  String get keystorePassword => '密钥库密码';

  @override
  String get keyAlias => '密钥别名';

  @override
  String get keyAliasPassword => '密钥别名密码';

  @override
  String get outputApkName => '输出 APK 文件名';

  @override
  String get signApkButton => '签名 APK';

  @override
  String get install => '安装';

  @override
  String get refreshProjectFiles => '刷新项目文件列表';

  @override
  String get newKeystoreParams => '新建密钥库参数';

  @override
  String get keystoreFilenameHint => '文件名 (例如 release.jks)';

  @override
  String get storePasswordHint => '密钥库密码 (最少 6 个字符)';

  @override
  String get keyAliasHint => '密钥别名 (例如 key)';

  @override
  String get developerInfoDn => '开发者信息 (DN)';

  @override
  String get devNameCn => '名字与姓氏 (CN)';

  @override
  String get devUnitOu => '组织单位 (OU)';

  @override
  String get devOrgO => '组织 (O)';

  @override
  String get devCityL => '城市或地方 (L)';

  @override
  String get devStateS => '州或省 (S)';

  @override
  String get devCountryC => '国家代码 (C)';

  @override
  String get genKeystoreButton => '生成密钥库';

  @override
  String get logSignGen => '签名与生成日志';

  @override
  String get clearLog => '清除日志';

  @override
  String get logPlaceholder => '签名和生成日志将在此处显示。';

  @override
  String signProjectScanError(String error) {
    return '项目扫描错误: $error';
  }

  @override
  String signKeystoreSelected(String path) {
    return '已选择密钥库: $path';
  }

  @override
  String signFilePickError(String error) {
    return '文件选择错误: $error';
  }

  @override
  String get signNoOpenProject => '无打开的项目';

  @override
  String get signNoApkSelected => '未选择 APK';

  @override
  String get signNoKeystoreSelected => '未选择密钥库';

  @override
  String get signFillAllFields => '填写所有签名必填项';

  @override
  String signApkProgress(String apk) {
    return '正在签名 APK: $apk...';
  }

  @override
  String signKeyFile(String key, String alias) {
    return '密钥文件: $key (别名: $alias)';
  }

  @override
  String get signRunningApksigner => '正在运行 apksigner...';

  @override
  String get signVerifying => '正在验证签名...';

  @override
  String get signSuccess => 'APK 签名并验证成功！';

  @override
  String get signVerifyFailed => '签名验证失败或发生错误。';

  @override
  String signError(String error) {
    return '签名 APK 错误: $error';
  }

  @override
  String get genKeystoreFillFields => '填写密钥生成必填项';

  @override
  String genKeystoreProgress(String name) {
    return '正在生成密钥库: $name...';
  }

  @override
  String genKeystoreSuccess(String name) {
    return '密钥库成功创建于: $name';
  }

  @override
  String get genKeystoreFailed => '创建密钥库失败。';

  @override
  String genKeystoreError(String error) {
    return '生成密钥库错误: $error';
  }

  @override
  String installApkProgress(String apk) {
    return '开始安装 APK: $apk';
  }

  @override
  String installApkResult(String msg) {
    return '安装结果: $msg';
  }

  @override
  String installApkNotFound(String path) {
    return '未找到 APK 文件: $path';
  }

  @override
  String installApkError(String error) {
    return '安装错误: $error';
  }

  @override
  String get glassmorphismEffects => '毛玻璃特效';

  @override
  String get glassOpacity => '玻璃不透明度';

  @override
  String get backdropBlur => '背景模糊度';

  @override
  String get editorFontFamily => '编辑器字体';

  @override
  String get fontLigatures => '字体连字';

  @override
  String get fontLigaturesDescription => '启用代码中的字体连字 (例如 -> 或 !=)';

  @override
  String get selectFontFamily => '选择字体';

  @override
  String get selectLanguage => '选择语言';

  @override
  String get format => '格式化';

  @override
  String get liveShare => '实时共享';

  @override
  String get hostSession => '主持会话';

  @override
  String get joinSession => '加入会话';

  @override
  String get stopSession => '停止会话';

  @override
  String get disconnectSession => '断开连接';

  @override
  String get sessionActive => '会话激活';

  @override
  String get hostingAt => '主持地址：';

  @override
  String get connectedTo => '连接到：';

  @override
  String get userName => '您的姓名';

  @override
  String get usersList => '参与者';

  @override
  String get messagePlaceholder => '输入消息...';

  @override
  String get connectError => '连接错误';

  @override
  String get invalidAddress => '地址无效';

  @override
  String get joinLink => '会话 IP 地址';

  @override
  String get localIps => '本地 IP：';

  @override
  String get wasmPlugins => 'WASM 插件';

  @override
  String get installPlugin => '安装插件 (.wasm)';

  @override
  String get noPluginsInstalled => '未安装 WASM 插件';

  @override
  String get pluginEnabled => '插件已启用';

  @override
  String get pluginDisabled => '插件已禁用';

  @override
  String get runWasmAction => '运行 WASM 操作';

  @override
  String get noActiveSelection => '未选择文本。应用到整个文件吗？';

  @override
  String get applyToSelection => '应用到选区';

  @override
  String get applyToDocument => '应用到文档';

  @override
  String get logs => '日志';

  @override
  String get clearLogs => '清除日志';

  @override
  String get deletePlugin => '删除插件';

  @override
  String get resetToDefaults => '重置为默认';

  @override
  String get welcomeTitle => '欢迎使用！';

  @override
  String get welcomeSubtitle => '选择要工作的项目或新建项目';

  @override
  String get lastActiveProject => '上次活动的项目';

  @override
  String get runTooltip => '运行';

  @override
  String get actionsTooltip => '操作';

  @override
  String get packagesTooltip => '软件包';

  @override
  String get extensionsAndTools => '扩展与工具';

  @override
  String get searchExtensionsHint => '搜索扩展...';

  @override
  String get searchPubdevHint => '在 pub.dev 搜索库 (例如 dio)...';

  @override
  String get tabAll => '全部';

  @override
  String get tabInstalled => '已安装';

  @override
  String get tabLanguagesAndAi => '语言与 AI';

  @override
  String get tabTools => '工具';

  @override
  String get tabBuild => '构建';

  @override
  String get tabSdkPlatforms => 'SDK 平台';

  @override
  String get tabPubLibraries => 'Pub 依赖库';

  @override
  String get readyToBuildApk => '准备好构建 APK 了吗？';

  @override
  String get installAndroidSdkJava => '安装 Android SDK 和 Java 17';

  @override
  String get sdkSetupDescription =>
      '这将安装 SDK、编译器、zipalign、apksigner、优化 Gradle 网络设置，并准备您的环境以进行项目编译。';

  @override
  String get initializingDevEnvironment => '正在初始化开发环境...';

  @override
  String get viewAction => '查看';

  @override
  String get startSdkSetup => '启动环境设置';

  @override
  String get buildIssues => '构建遇到问题？';

  @override
  String get restoreAndroidGradleEnv => '修复 Android & Gradle 环境';

  @override
  String get wrenchFixDescription =>
      '自动修复 AAPT2 守护进程错误，设置正确的项目权限，恢复资源编译器二进制文件并配置 Gradle 线程。';

  @override
  String get runningWrenchFix => '正在运行构建环境修复...';

  @override
  String get startWrenchFix => '运行修复 (Wrench Fix)';

  @override
  String get statusInstalledCaps => '已安装';

  @override
  String get reinstallOrUpdateTooltip => '重新安装 / 更新';

  @override
  String updatingPackage(String name) {
    return '正在更新 $name...';
  }

  @override
  String installingPackage(String name) {
    return '正在安装 $name...';
  }

  @override
  String get installAction => '安装';

  @override
  String get searchPubdevTitle => '搜索 Flutter 依赖库';

  @override
  String get searchPubdevDescription =>
      '在上方搜索框输入库名称 (例如 dio, bloc, riverpod) 并回车';

  @override
  String loadError(String error) {
    return '加载出错: $error';
  }

  @override
  String get addAction => '添加';

  @override
  String get openProjectToInstallLibraries => '请先打开项目以添加依赖库。';

  @override
  String installingLibrary(String name) {
    return '正在安装依赖库 $name...';
  }

  @override
  String importError(String error) {
    return '导入错误: $error';
  }

  @override
  String get filesImportedSuccessfully => '文件成功导入';

  @override
  String get dragFilesHereToImport => '拖动文件到此处进行导入';

  @override
  String selectedCount(int count) {
    return '已选择: $count';
  }

  @override
  String get selectAllTooltip => '全选';

  @override
  String get copyTooltip => '复制';

  @override
  String copiedCount(int count) {
    return '已复制对象: $count';
  }

  @override
  String get cutTooltip => '剪切';

  @override
  String cutCount(int count) {
    return '已剪切对象: $count';
  }

  @override
  String get zipTooltip => '压缩为 ZIP';

  @override
  String get deleteTooltip => '删除';

  @override
  String foldersCount(int count) {
    return '文件夹: $count';
  }

  @override
  String get askAiAction => '询问 AI';

  @override
  String get explainAiAction => 'AI：解释';

  @override
  String get documentAiAction => 'AI：生成文档';

  @override
  String get testAiAction => 'AI：生成测试';

  @override
  String get optimizeAiAction => 'AI：优化';

  @override
  String pasteCount(int count) {
    return '粘贴 ($count)';
  }

  @override
  String get archiveNameHint => '归档名称';

  @override
  String get compressAction => '压缩';

  @override
  String get archiveCreatedSuccessfully => '归档成功创建！';

  @override
  String compressionError(String error) {
    return '压缩错误: $error';
  }

  @override
  String get archiveExtractedSuccessfully => '归档成功解压！';

  @override
  String extractionError(String error) {
    return '解压错误: $error';
  }

  @override
  String get deleteSelectedTitle => '删除所选？';

  @override
  String deleteSelectedConfirmation(int count) {
    return '您确定要删除这 $count 个项目吗？';
  }

  @override
  String get selectedElementsDeleted => '所选项目已删除！';

  @override
  String deleteError(String error) {
    return '删除错误: $error';
  }

  @override
  String get filesPastedSuccessfully => '文件成功粘贴！';

  @override
  String pasteError(String error) {
    return '粘贴错误: $error';
  }

  @override
  String get repositoryNotFound => '未找到代码仓库';

  @override
  String get initGitRepoDescription => '初始化本地 Git 代码仓库以跟踪更改。';

  @override
  String get initGitAction => '初始化 Git';

  @override
  String get gitConflicted => '冲突';

  @override
  String get gitStaged => '暂存';

  @override
  String get gitModified => '已修改';

  @override
  String get gitUntracked => '未跟踪';

  @override
  String get commitMessageHint => '提交消息...';

  @override
  String get resetChangesTitle => '重置更改？';

  @override
  String get resetChangesConfirmation => '您确定要永久重置此文件中所有未提交的更改吗？';

  @override
  String get resetAction => '重置';

  @override
  String get changesReset => '更改已重置';

  @override
  String resetError(String error) {
    return '重置错误: $error';
  }

  @override
  String get normalView => '普通视图';

  @override
  String get splitView => '分屏视图 (双排对比)';

  @override
  String get stagedMessage => '文件已暂存';

  @override
  String get unstagedMessage => '文件已取消暂存';

  @override
  String stageError(String error) {
    return '暂存错误: $error';
  }

  @override
  String get failedToLoadChanges => '加载更改失败';

  @override
  String get noChanges => '无更改';

  @override
  String get fileIdenticalToHead => '该文件与 HEAD 一致';

  @override
  String get runTerminalTooltip => '运行';

  @override
  String get restartTerminalTooltip => '重启';

  @override
  String get consoleSubTab => '控制台';

  @override
  String get signApkSubTab => '签名 APK';

  @override
  String get copiedToClipboard => '已复制到剪贴板';

  @override
  String get back => '返回';

  @override
  String get tryChangingSearchQuery => '尝试修改搜索词';

  @override
  String get incomingBranch => '传入分支';

  @override
  String get resolveConflictsBeforeSaving => '请在保存前解决所有冲突！';

  @override
  String get fileSavedAndStaged => '文件已成功保存并暂存到 Git 索引';

  @override
  String saveError(String error) {
    return '保存错误: $error';
  }

  @override
  String get acceptMerge => '接受合并';

  @override
  String get errorLoadingConflictFile => '加载冲突文件出错';

  @override
  String get conflictsNotFound => '未找到冲突';

  @override
  String get noConflictMarkersFound => '在此文件中未找到标准的 Git 合并标记。';

  @override
  String get backToGit => '返回 Git';

  @override
  String get conflictBlock => '冲突块';

  @override
  String get currentChangesOurs => '当前更改 (我们 / HEAD)';

  @override
  String incomingChanges(String branch) {
    return '传入更改 ($branch)';
  }

  @override
  String get useThisVersion => '使用此版本';

  @override
  String get mergeResultEditable => '合并结果 (可编辑)';

  @override
  String get chooseVersionOrWriteHint => '选择上述版本之一，或编写您自己的合并解决方案...';

  @override
  String get markAsResolvedHint => '* 要将此块标记为已解决，请输入或选择文本。';

  @override
  String get emptyLabel => '(空)';

  @override
  String get stageAction => '暂存';

  @override
  String get unstageAction => '取消暂存';

  @override
  String get cursorColor => '光标颜色';

  @override
  String get or => '或';

  @override
  String get ipCopiedToClipboard => 'IP 已复制到剪贴板';

  @override
  String editingFile(String file) {
    return '编辑中: $file';
  }

  @override
  String get viewingProject => '查看项目';

  @override
  String get noProblemsFound => '工作区未发现问题';

  @override
  String get problemsList => '问题列表';

  @override
  String get sendToAi => '发送至 AI';

  @override
  String get helpMeFixErrors => '请帮我修复以下项目中的编译错误：';

  @override
  String lineColumn(int line, int col) {
    return '第 $line 行，第 $col 列';
  }

  @override
  String get decreaseFontSize => '减小字号';

  @override
  String get increaseFontSize => '增大字号';

  @override
  String get undo => '撤销';

  @override
  String get redo => '重做';

  @override
  String get moveLeft => '向左移';

  @override
  String get moveUp => '向上移';

  @override
  String get moveDown => '向下移';

  @override
  String get moveRight => '向右移';

  @override
  String get edit => '编辑';

  @override
  String get packagesAndEnv => '包与环境';

  @override
  String packagesInstalledCount(int count, int total) {
    return '已安装: $count/$total';
  }

  @override
  String get flutterProject => 'Flutter 项目';

  @override
  String get pythonProject => 'Python 项目';

  @override
  String get nodejsProject => 'Node.js 项目';

  @override
  String get dartProject => 'Dart 项目';

  @override
  String get webProject => 'Web 项目';

  @override
  String get androidProject => 'Android 项目';

  @override
  String get rustProject => 'Rust 项目';

  @override
  String get genericProject => '项目';

  @override
  String get runPC => '运行 (PC)';

  @override
  String get runMob => '运行 (移动端)';

  @override
  String get startServer => '启动服务器';

  @override
  String get buildAPK => '构建 APK';

  @override
  String get startTheProject => '启动项目';

  @override
  String get outputCopied => '输出已复制';

  @override
  String get console => '控制台';

  @override
  String get signApk => '签名 APK';

  @override
  String get buildPC => '构建 (PC)';

  @override
  String get resetPlugins => '重置插件';

  @override
  String get resetPluginsConfirmation => '这将删除所有已安装的自定义插件并恢复默认插件。继续？';

  @override
  String get resetPluginsTitle => '重置插件？';

  @override
  String get installWasm => '安装 .wasm';

  @override
  String get availableActions => '可用操作：';

  @override
  String get logsTerminal => '日志终端';

  @override
  String get noLogsCaptured => '尚未捕获到日志';

  @override
  String get installWasmPluginTitle => '安装 WASM 插件';

  @override
  String get selectWasmFile => '选择 .wasm 文件';

  @override
  String get pluginName => '插件名称';

  @override
  String get nameRequired => '名称为必填项';

  @override
  String get pluginDescription => '描述';

  @override
  String get descriptionRequired => '描述为必填项';

  @override
  String get exposedActions => '公开的操作';

  @override
  String get add => '添加';

  @override
  String get pickWasmFileFirst => '请先选择一个 .wasm 文件';

  @override
  String get pluginInstalledSuccessfully => '插件安装成功';

  @override
  String failedToInstall(String error) {
    return '安装失败: $error';
  }

  @override
  String get mcpServersTitle => 'AI 模块：MCP 服务器';

  @override
  String activeServers(int count) {
    return '活动服务器 ($count)';
  }

  @override
  String get repository => '代码仓库';

  @override
  String get noMcpServers => '未添加 MCP 服务器';

  @override
  String get goToRepository => '前往代码仓库';

  @override
  String get addManually => '手动添加';

  @override
  String get addServerManually => '手动添加服务器';

  @override
  String get installed => '已安装';

  @override
  String packageDetail(String detail) {
    return '包: $detail';
  }

  @override
  String authParam(String key) {
    return '认证参数: $key';
  }

  @override
  String enterValueFor(String key) {
    return '输入 $key 的值';
  }

  @override
  String enterLabel(String label) {
    return '输入 $label';
  }

  @override
  String installPreset(String name) {
    return '安装: $name';
  }

  @override
  String get serverName => '服务器名称';

  @override
  String get exampleLocalSearch => '例如: local-search';

  @override
  String get connectionType => '连接类型';

  @override
  String get stdioLocal => 'Stdio (本地进程)';

  @override
  String get sseHttp => 'SSE (HTTP 流)';

  @override
  String get startCommand => '启动命令';

  @override
  String get exampleStartCommand => '例如: node 或 npx 或 python3';

  @override
  String get argsSpace => '参数 (用空格分隔)';

  @override
  String get searchFilesHint => '搜索文件... (输入 \"#\" 搜索符号)';

  @override
  String get searchSymbolsHint => '搜索代码中的符号...';

  @override
  String get modeFiles => '模式：文件';

  @override
  String get modeSymbols => '模式：符号';

  @override
  String resultsCount(int count) {
    return '结果: $count';
  }

  @override
  String get noResults => '未找到结果';

  @override
  String confirmDeleteMultiple(int count) {
    return '您确定要删除这 $count 个项目吗？';
  }

  @override
  String get archiveExtracted => '归档成功解压！';

  @override
  String get archiveCreated => '归档成功创建！';

  @override
  String get compressToZip => '压缩为 ZIP';

  @override
  String folderLabel(String name) {
    return '文件夹';
  }

  @override
  String fileLabel(String name) {
    return '文件: $name';
  }

  @override
  String get whatShouldAiDoFolder => 'AI 应该对这个文件夹做什么？';

  @override
  String get whatShouldAiDoFile => 'AI 应该对这个文件做什么？';

  @override
  String get askAi => '询问 AI';

  @override
  String get askAiDesc => '与 AI 助手互动聊天';

  @override
  String get explainStructure => 'AI：解释结构';

  @override
  String get explainStructureDesc => '代码或文件夹的详细摘要';

  @override
  String get addDoc => 'AI：添加文档';

  @override
  String get addDocDesc => '生成 docstring 和注释';

  @override
  String get generateTests => 'AI：生成测试';

  @override
  String get generateTestsDesc => '编写代码的单元测试';

  @override
  String get optimizeCode => 'AI：优化';

  @override
  String get optimizeCodeDesc => '建议性能改进';

  @override
  String get newFileDesc => '在此文件夹中创建文件';

  @override
  String get newFolderDesc => '创建子文件夹';

  @override
  String get removeFromBookmarks => '从书签中移除';

  @override
  String get removeFromBookmarksDesc => '从快速访问中移除文件';

  @override
  String get addToBookmarks => '添加至书签';

  @override
  String get addToBookmarksDesc => '固定文件以进行快速访问';

  @override
  String get copyDesc => '添加至剪贴板';

  @override
  String get cutDesc => '移动文件';

  @override
  String get pasteDesc => '粘贴已复制项目';

  @override
  String get renameDesc => '更改项目名称';

  @override
  String get extractZip => '提取 ZIP';

  @override
  String get extractZipDesc => '从归档中解压文件';

  @override
  String get compressZip => '压缩为 ZIP';

  @override
  String get compressZipDesc => '创建 ZIP 归档';

  @override
  String get compressSelectedZip => '将所选压缩为 ZIP';

  @override
  String get compressSelectedZipDesc => '从所选项目创建归档';

  @override
  String get deleteDesc => '永久删除';

  @override
  String get empty => '空';

  @override
  String get nameFolderHint => 'folder_name';

  @override
  String get nameFileHint => 'file_name.txt';

  @override
  String get itemMoved => '项目成功移动';

  @override
  String moveError(String error) {
    return '移动错误: $error';
  }

  @override
  String get image => '图片';

  @override
  String get document => '文档';

  @override
  String get failedToLoadImage => '加载图片失败';

  @override
  String failedToReadFile(String error) {
    return '读取文件失败: $error';
  }

  @override
  String get aiSettings => 'AI 设置';

  @override
  String get provider => '提供商';

  @override
  String get model => '模型';

  @override
  String get apiKey => 'API 密钥';

  @override
  String get customBaseUrl => '自定义基准 URL';

  @override
  String defaultHint(String url) {
    return '默认: $url';
  }

  @override
  String get chatWithAi => '与 AI 聊天';

  @override
  String get chatHistory => '聊天历史记录';

  @override
  String get newChat => '新聊天';

  @override
  String get internetAccess => '互联网访问';

  @override
  String get mcpServers => 'MCP 服务器';

  @override
  String get manualMode => '手动模式';

  @override
  String get safeAutopilot => '安全自动驾驶';

  @override
  String get fullAutonomy => '完全自主';

  @override
  String get agentsNotInstalled => '代理未安装';

  @override
  String get installGeminiCliInSettings => '在设置中安装 gemini-cli';

  @override
  String get stopAgent => '停止代理';

  @override
  String get withChanges => '附带更改';

  @override
  String get attachOpenFile => '附加当前打开的文件';

  @override
  String get noHistoryFound => '未找到历史记录';

  @override
  String get untitled => '无标题';

  @override
  String messagesCount(int count) {
    return '$count 条消息';
  }

  @override
  String get systemEnv => '系统环境';

  @override
  String get fixEnvironmentArm64 => '修复环境 (ARM64)';

  @override
  String get environment => '环境';

  @override
  String get collapseAll => '折叠全部';

  @override
  String get elementMovedToRoot => '元素已移至根目录';

  @override
  String get bookmarks => '书签';

  @override
  String get noActiveWasmPlugins => '无活动的 WASM 插件';

  @override
  String get selectPluginAction => '选择插件操作';

  @override
  String get noSelection => '无选择';

  @override
  String get applyPluginToFile => '将插件操作应用到整个文件吗？';

  @override
  String get pluginExecutedSuccess => '插件执行成功';

  @override
  String executionError(String error) {
    return '执行错误: $error';
  }

  @override
  String get quickSearch => '快速搜索 (Ctrl+P)';

  @override
  String get saveTooltip => '保存';

  @override
  String get runWasmPlugin => '运行 WASM 插件';

  @override
  String get aiChat => 'AI 聊天';

  @override
  String get home => '主页';

  @override
  String get pendingDiff => '待处理的差异';

  @override
  String get keep => '保留';

  @override
  String get reject => '拒绝';

  @override
  String get keepAll => '全部保留';

  @override
  String ranAction(String content) {
    return '已运行: $content';
  }

  @override
  String get created => '已创建';

  @override
  String get deleted => '已删除';

  @override
  String get edited => '已编辑';

  @override
  String get taskExecution => '任务执行';

  @override
  String stepNumber(int step, int total) {
    return '步骤 $step/$total';
  }

  @override
  String filesChangedCount(int count) {
    return '$count 个文件';
  }

  @override
  String commandsExecutedCount(int count) {
    return '已执行 $count 条命令';
  }

  @override
  String get changesAccepted => '已接受更改并暂存';

  @override
  String undoneChanges(int count) {
    return '已撤销 $count 个文件更改';
  }

  @override
  String discardedFileChanges(String file) {
    return '已丢弃 $file 中的更改';
  }

  @override
  String get thinking => '思考中...';

  @override
  String get planner => '规划器';

  @override
  String get coder => '编码器';

  @override
  String get validator => '验证器';

  @override
  String get aiAgentRole => 'AI 代理';

  @override
  String get resubmit => '重新提交';

  @override
  String get rollbackHistoryToStep => '回滚历史和代码到该步骤';

  @override
  String get confirmRollback => '确认回滚';

  @override
  String get rollbackConfirmationText => '该消息之后做出的所有代码更改都将回滚，后续消息将被删除。确定要继续吗？';

  @override
  String get yesRollback => '是，回滚';

  @override
  String get changesApplied => '更改已应用';

  @override
  String get codeCopied => '代码已复制到剪贴板';

  @override
  String get outOfScope => '超出范围！';

  @override
  String get low => '低';

  @override
  String get medium => '中';

  @override
  String get high => '高';

  @override
  String get applied => '已应用';

  @override
  String get resolveConflictTooltip => '解决冲突';

  @override
  String get panel1 => '面板 1';

  @override
  String get panel2 => '面板 2';

  @override
  String get localWebServer => '本地 Web 服务器';

  @override
  String get webServerDesc => '启动 Web 服务器以在 IDE 内部预览项目的构建结果。';

  @override
  String get startWebServer => '启动 Web 服务器';

  @override
  String get stopWebServer => '停止 Web 服务器';

  @override
  String get copyAll => '复制全部';

  @override
  String get clearTerminal => '清空终端';

  @override
  String get openInExternalBrowser => '在外部浏览器中打开';

  @override
  String get search => '搜索';

  @override
  String get structure => '结构';

  @override
  String get disk => '磁盘';

  @override
  String get plugins => '插件';

  @override
  String get added => '已添加';

  @override
  String get removed => '已移除';

  @override
  String get modified => '已修改';

  @override
  String selectedObjectsCount(int count) {
    return '已选择对象: $count';
  }

  @override
  String get explainFolderPreset => '解释此文件夹的用途和结构。';

  @override
  String get explainFilePreset => '详细解释此文件的用途和运行逻辑。';

  @override
  String get addDocFolderPreset => '在此文件夹下的所有文件中为代码添加文档、docstring 和详细注释。';

  @override
  String get addDocFilePreset => '在此文件中为代码添加清晰的文档、docstring 和详细注释。';

  @override
  String get generateTestsFolderPreset => '为此文件夹中的文件编写单元测试。';

  @override
  String get generateTestsFilePreset => '为此文件中的代码编写全面的单元测试。';

  @override
  String get optimizeFolderPreset => '分析此文件夹中的代码，并针对性能和可读性提出优化建议。';

  @override
  String get optimizeFilePreset => '分析此文件中的代码，并针对优化性能、可读性和架构提出建议。';

  @override
  String get deleteSelected => '删除所选';

  @override
  String get manual => '手动';

  @override
  String get autoSafe => '自动:安全';

  @override
  String get autoFull => '自动:完全';

  @override
  String filesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '个文件',
      one: '个文件',
    );
    return '$count $_temp0';
  }

  @override
  String get localAiEngineTitle => '本地 AI 引擎';

  @override
  String get ollamaRunningLocally => 'Ollama 正在本地运行';

  @override
  String get ollamaRunningLocallyDesc =>
      '请确保 Ollama 已在您的系统上运行。您可以使用 \"ollama serve\" 启动它，并使用 \"ollama pull <model>\" 拉取模型。';

  @override
  String get lmStudioRunningLocally => 'LM Studio 正在本地运行';

  @override
  String get lmStudioRunningLocallyDesc =>
      '请确保 LM Studio 服务器正在运行。您可以在 LM Studio 应用程序中启用本地服务器并加载所需的模型。';

  @override
  String get ollamaNotDetected => '未检测到 Ollama';

  @override
  String get ollamaNotDetectedDesc => '在您的设备上安装 Ollama 并确保其正在运行。可以在上方修改 URL。';

  @override
  String get checkConnection => '检查连接';

  @override
  String get availableOllamaModels => '可用的 OLLAMA 模型';

  @override
  String get llamaServerInstallRequired => '需要安装 llama-server';

  @override
  String get llamaServerInstallRequiredDesc =>
      '运行本地 AI 模型需要 llama-server 引擎。点击下方按钮自动安装。';

  @override
  String get installing => '安装中...';

  @override
  String get installLlamaServerRuntime => '安装 Llama 服务器运行环境';

  @override
  String get ollamaModelsTitle => 'OLLAMA 模型';

  @override
  String get localAiModelsTitle => '本地 AI 模型';

  @override
  String get serverStatusAndControl => '服务器状态与控制';

  @override
  String get downloadOllamaModelPrompt => '下载至少一个 Ollama 模型以开始使用。';

  @override
  String get downloadModelToStartServerPrompt => '下载上方至少一个模型以启动本地服务器。';

  @override
  String get localLlamaServerLabel => '本地 llama-server';

  @override
  String get connected => '已连接';

  @override
  String get runningPort8080 => '运行中 (端口 8080)';

  @override
  String get starting => '启动中...';

  @override
  String get stopped => '已停止';

  @override
  String get start => '启动';

  @override
  String gbFormat(String size) {
    return '$size 国标';
  }

  @override
  String ramGbFormat(String size) {
    return '~$size GB 内存';
  }

  @override
  String get select => '选择';

  @override
  String get download => '下载';

  @override
  String get refreshPreview => '刷新预览';

  @override
  String inFolder(String folder) {
    return '在 $folder 中';
  }

  @override
  String get llamaServerBuiltIn => 'llama-server (内置)';

  @override
  String get localAiDisplayName => '本地 AI';

  @override
  String get notRequired => '不需要';

  @override
  String get mcpGithubDesc => '与 GitHub 代码仓库、问题和拉取请求集成。';

  @override
  String get mcpGoogleSearchDesc => '允许 AI 代理进行实时谷歌搜索。';

  @override
  String get mcpFetchDesc => '下载网页并自动将其转换为 Markdown。';

  @override
  String get mcpPostgresDesc => '连接 PostgreSQL、读取表结构并运行 SQL 查询。';

  @override
  String get mcpPostgresArg => '连接字符串 (postgresql://...)';

  @override
  String get mcpSqliteDesc => '连接并检查项目中的 SQLite 数据库。';

  @override
  String get mcpSqliteArg => 'SQLite 数据库文件路径 (e.g. db.sqlite)';

  @override
  String get mcpMemoryDesc => '为您的 AI 代理提供语义化长期记忆存储。';

  @override
  String get mcpBraveSearchDesc => '允许 AI 代理使用 Brave API 执行网页搜索。';

  @override
  String get mcpPuppeteerDesc => '浏览器自动化、截图生成、元素点击和网页抓取。';

  @override
  String get mcpFirecrawlDesc => '将任何网站转换为干净的 Markdown 或结构化 JSON。';

  @override
  String get mcpNotionDesc => '读取和修改 Notion 页面、数据库和注释。';

  @override
  String get mcpSlackDesc => '提供读取频道、聊天并在 Slack 中发送通知的功能。';

  @override
  String get mcpGitDesc => '通过 Git 在本地查看提交、对比版本、搜索提交和检查文件。';

  @override
  String get mcpGitlabDesc => '管理 GitLab 项目、问题、拉取请求和 CI/CD 流水线。';

  @override
  String get mcpSentryDesc => '获取错误日志并在 Sentry 上检查应用程序的崩溃。';

  @override
  String get mcpAirtableDesc => '读取、创建和更新 Airtable 数据库和表中的记录。';

  @override
  String get mcpSequentialThinkingDesc => '为结构化问题解决组织 AI 代理的思路。';

  @override
  String get phantomProcessesTitle => '幽灵进程 (Android 12/13+)';

  @override
  String get phantomProcessesVersion => '需要 ADB 配置以保证稳定编译';

  @override
  String get phantomProcessesError =>
      '在 Android 12+ 中，如果超过 32 个活动进程，系统进程杀手 (Phantom Process Killer) 会终止构建进程 (Gradle/Java/Node/Dart)。\n\n要在 PC 上通过 ADB 禁用，请运行：\n\nadb shell \"/system/bin/device_config put activity_manager max_phantom_processes 2147483647\"\n\nadb shell \"/system/bin/settings put global settings_enable_monitor_phantom_procs false\"';

  @override
  String androidJarCorruptError(String api) {
    return 'android.jar 已损坏 ($api)。点击 \"修复环境\" 重新安装。';
  }

  @override
  String get androidSdkPlatformsHealthy => 'android-35 / android-36 — 健康';

  @override
  String checkFailed(String error) {
    return '检查失败: $error';
  }

  @override
  String get analyzingTaskAndPlanning => '分析任务并规划中...';

  @override
  String agentStepLimitExceeded(int limit) {
    return '🤖 超出代理步骤限制 ($limit)。自动驾驶停止。';
  }

  @override
  String get generatingCodeChanges => '正在生成代码更改...';

  @override
  String get executionPlanConstructed => '📝 执行计划已构建。正在转换到编码器角色...';

  @override
  String get verifyingImplementation => '正在验证实现正确性...';

  @override
  String blockedUnsafeActions(String blockedText) {
    return '❌ 在工作区范围之外阻止了不安全的操作：\n$blockedText';
  }

  @override
  String get awaitingApprovalHighRisk =>
      '⚠️ 等待批准：检测到高风险操作或自动驾驶受到限制。请在 AI 面板中批准它们。';

  @override
  String autopilotStepSummary(
    int step,
    String actionsListText,
    String results,
  ) {
    return '🤖 自动驾驶 (步骤 $step)：自动批准操作：\n$actionsListText\n\n结果：\n$results';
  }

  @override
  String get runningStaticAnalysis => '正在运行项目静态 analysis (dart analyze)...';

  @override
  String agentFailedToFixErrors(int maxAttempts, String errorReport) {
    return '⚠️ 代理在尝试 $maxAttempts 次后未能修复错误。\n\n**剩余错误：**\n$errorReport\n\n请描述问题或手动修复。';
  }

  @override
  String get fixingCompilationErrors => '正在修复编译错误...';

  @override
  String readingFile(String path) {
    return '正在读取文件 $path...';
  }

  @override
  String savingFile(String path) {
    return '正在保存文件 $path...';
  }

  @override
  String deletingFile(String path) {
    return '正在删除文件 $path...';
  }

  @override
  String runningCommandStatus(String command) {
    return '正在运行命令 \"$command\"...';
  }

  @override
  String searchingCode(String query) {
    return '正在搜索代码: \"$query\"...';
  }

  @override
  String listingDirectory(String path) {
    return '正在列出目录 $path...';
  }

  @override
  String findingSymbols(String query) {
    return '正在查找符号: \"$query\"...';
  }

  @override
  String searchingWeb(String query) {
    return '正在搜索网页: \"$query\"...';
  }

  @override
  String fetchingWebPage(String path) {
    return '正在获取网页: $path...';
  }

  @override
  String get executingAction => '正在执行操作...';

  @override
  String runningCommandLabel(String command) {
    return '🤖 正在运行命令: $command...';
  }

  @override
  String applyingChangeLabel(String path) {
    return '🤖 正在应用更改: $path...';
  }

  @override
  String commandSentToTerminalLabel(String command) {
    return '🤖 命令 \"$command\" 已发送到终端。';
  }

  @override
  String runningCommandResultLabel(String command, String result) {
    return '命令 \"$command\" 已执行。结果：\n$result';
  }

  @override
  String fileNotFound(String path) {
    return '未找到文件: $path';
  }

  @override
  String fileContentsHeader(String path, int lineCount, String truncated) {
    return '文件 `$path` 的内容 ($lineCount 行)：\n\n```\n$truncated\n```';
  }

  @override
  String fileTruncatedSuffix(int lineCount) {
    return '... [已从 $lineCount 行截断至 8000 个字符]';
  }

  @override
  String get safetyGuardFileOutsideWorkspace => '错误：尝试在项目范围外修改文件。';

  @override
  String get commandRefPathOutsideWorkspace => '安全错误：命令引用了项目范围外的路径。';

  @override
  String commandBlockedUnsafe(String blocked) {
    return '安全错误：命令包含被阻止的指令 \"$blocked\"。';
  }

  @override
  String aiSearchNoMatches(String query) {
    return '未找到与 \"$query\" 匹配的项。';
  }

  @override
  String aiSearchMatchesFound(int matchCount, String query, String results) {
    return '在 \"$query\" 中找到 $matchCount 处匹配：\n\n$results';
  }

  @override
  String searchSymbolsNoMatches(String query) {
    return '未找到与 \"$query\" 匹配的符号。';
  }

  @override
  String searchSymbolsMatchesFound(int count, String query, String results) {
    return '找到 $count 个与 \"$query\" 匹配的符号：\n\n$results';
  }

  @override
  String searchSymbolsItem(String type, String name, String path, int line) {
    return '- [$type] $name (文件: $path, 行: $line)';
  }

  @override
  String directoryNotFound(String path) {
    return '未找到目录: $path';
  }

  @override
  String get directoryEmpty => '目录为空。';

  @override
  String directoryContentsHeader(String items) {
    return '目录内容：\n\n$items';
  }

  @override
  String get mcpMissingParams => '错误：未指定 MCP 服务器或工具名称。';

  @override
  String unknownAction(String type) {
    return '未知操作类型: $type';
  }

  @override
  String failedToApplyActionWithError(String error) {
    return '无法应用操作：$error';
  }

  @override
  String get searchQueryEmpty => '错误：搜索查询为空。';

  @override
  String get workspaceNotFound => '错误：未找到工作区。';

  @override
  String get webPreviewStopped => '网页预览已停止';

  @override
  String get webPreviewStartInstructions => '启动服务器并点击 Play 按钮。';

  @override
  String get modelDescQwen1_5b => '专为编码优化的模型。非常快速，适合所有设备。';

  @override
  String get modelDescQwen7b => '适用于复杂编码任务的强大模型。需要高性能设备。';

  @override
  String get modelDescLlama1b => '来自 Meta 的轻量级语言模型。运行速度快。';

  @override
  String get modelDescLlama3b => '来自 Meta 的均衡模型。良好的上下文理解能力。';

  @override
  String get modelDescOllamaQwen1_5b => '来自阿里巴巴的轻量快速编码模型。';

  @override
  String get modelDescOllamaQwen7b => '适用于广泛编程任务的强大模型。';

  @override
  String get modelDescOllamaLlama1b => '来自 Meta 的紧凑型模型，非常适合轻量级任务。';

  @override
  String get modelDescOllamaLlama3b => '来自 Meta 的均衡模型，适用于通用任务和对话。';

  @override
  String get modelDescOllamaDeepseek1_3b => '来自 DeepSeek 的专业编码模型。';

  @override
  String get modelDescOllamaDeepseek6_7b => '来自 DeepSeek 的高效编码模型。';

  @override
  String get modelDescOllamaMistral7b => '对代码有良好理解的通用模型。';

  @override
  String get modelDescOllamaGemma2b => '来自 Google 的高效精准紧凑型模型。';

  @override
  String get modelDescOllamaGemma9b => '来自 Google 的强大通用语言模型。';

  @override
  String collabSessionCreated(int port) {
    return '会话已在端口 $port 创建。';
  }

  @override
  String collabSessionCreateError(String error) {
    return '创建会话时出错：$error';
  }

  @override
  String collabUserDisconnected(String name) {
    return '用户 $name 已断开连接。';
  }

  @override
  String collabConnectError(String url, String error) {
    return '连接到 $url 时出错：$error';
  }

  @override
  String get collabConnectionLost => '与会话的连接已丢失。';

  @override
  String collabUserJoined(String name) {
    return '用户 $name 已加入。';
  }

  @override
  String get collabJoinedAsGuest => '您已作为访客加入会话。';

  @override
  String collabUserLeft(String name) {
    return '用户 $name 已离开会话。';
  }

  @override
  String get webPreviewNotSupported => '此平台不支持网页预览';

  @override
  String get webPreviewNotSupportedDesc =>
      '此平台不支持嵌入式 WebView。请使用右上角的按钮在外部浏览器中打开。';

  @override
  String get debugger => '调试器';

  @override
  String get startDebugging => '开始调试';

  @override
  String get stopDebugging => '停止调试';

  @override
  String get continue_ => '继续';

  @override
  String get stepOver => '步过';

  @override
  String get stepIn => '步入';

  @override
  String get stepOut => '步出';

  @override
  String get pause => '暂停';

  @override
  String get restart => '重启';

  @override
  String get callStack => '调用堆栈';

  @override
  String get variables => '变量';

  @override
  String get breakpoints => '断点';

  @override
  String get output => '输出';

  @override
  String get launchConfiguration => '启动配置';

  @override
  String get programToDebug => '要调试的程序';

  @override
  String get noStackFrames => '无堆栈帧';

  @override
  String get noVariables => '无变量';

  @override
  String get noOutput => '无输出';

  @override
  String get localModels => '本地模型';

  @override
  String get all => '全部';

  @override
  String get downloaded => '已下载';

  @override
  String get vision => '视觉';

  @override
  String get uncensored => '无审查';

  @override
  String get noModelsFound => '未找到模型';

  @override
  String get unload => '卸载';

  @override
  String get load => '加载';

  @override
  String get attachImage => '附加图片';

  @override
  String get modeChat => '聊天';

  @override
  String get modeRefactor => '重构';

  @override
  String get modeAutopilot => '自动驾驶仪';

  @override
  String get quickPromptRefactor => '重构';

  @override
  String get quickPromptRefactorText => '重构这段代码';

  @override
  String get quickPromptExplain => '解释';

  @override
  String get quickPromptExplainText => '解释一下这段代码是如何工作的';

  @override
  String get quickPromptFixErrors => '修复错误';

  @override
  String get quickPromptFixErrorsText => '查找并修复此代码中的错误';

  @override
  String get quickPromptOptimize => '优化';

  @override
  String get quickPromptOptimizeText => '优化此代码的性能';

  @override
  String get quickPromptWriteTests => '编写测试';

  @override
  String get quickPromptWriteTestsText => '为这段代码编写单元测试';

  @override
  String get actionReadingFile => '正在读取文件';

  @override
  String get actionViewingFolder => '正在浏览文件夹';

  @override
  String get actionSearchingCode => '正在搜索代码';

  @override
  String get actionFindingSymbol => '正在查找符号';

  @override
  String get actionCreatingFile => '正在创建文件';

  @override
  String get actionEditingFile => '正在编辑文件';

  @override
  String get actionDeletingFile => '正在删除文件';

  @override
  String get actionRunningCommand => '正在执行命令';

  @override
  String get actionWebSearch => '正在搜索网页';

  @override
  String get actionFetchingPage => '正在加载页面';

  @override
  String get actionMcpTool => 'MCP 工具';

  @override
  String get actionExecuting => '正在执行操作';

  @override
  String get sessionRestored => '会话已恢复';

  @override
  String sessionRestoredDetail(int count, int files) {
    return '已从 `.quantum/chat_history.json` 加载 $count 条消息。\n代理记忆：上下文中有 $files 个文件。\n继续之前的工作。';
  }

  @override
  String get signInWithGitHub => '通过 GitHub 登录';

  @override
  String get gitHubToken => 'GitHub 个人访问令牌';

  @override
  String get gitHubTokenHint => '粘贴 GitHub Personal Access Token（需要 repo 权限）';

  @override
  String get connectGitHubDesc => '登录以浏览代码库、克隆项目并触发自动化云端构建。';

  @override
  String get cloneAndOpen => '克隆并打开';

  @override
  String get cloningRepository => '正在克隆代码仓库...';

  @override
  String repoClonedSuccess(String path) {
    return '代码仓库已成功克隆到 $path';
  }

  @override
  String get cloneFailed => '克隆代码仓库失败，请检查网络或令牌权限。';

  @override
  String get cloudBuildApk => '发布并云端构建 APK';

  @override
  String get cloudBuildApkDesc => '创建版本标签，推送更改并触发 GitHub Actions 构建 APK 并发布。';

  @override
  String get releaseTagName => '版本标签';

  @override
  String get releaseTagNameHint => '例如 v1.0.0';

  @override
  String get releaseCommitMsg => '提交说明';

  @override
  String get releaseCommitMsgHint => '例如 chore: prepare release v1.0.0';

  @override
  String get releaseNotes => '发布说明 / 更新内容';

  @override
  String get releaseNotesHint => '描述本次发布添加、修复或改进的内容...';

  @override
  String get publishReleaseBtn => '发布版本并构建 APK';

  @override
  String get releasingAndPushing => '正在创建标签并推送到 GitHub Actions...';

  @override
  String releaseTriggeredSuccess(String tag) {
    return '版本 $tag 已创建并推送！GitHub Actions 已开始云端构建 APK。';
  }

  @override
  String releaseTriggerFailed(String error) {
    return '推送发布失败：$error';
  }

  @override
  String get setupCiCdWorkflow => '添加云端构建 CI/CD 工作流';

  @override
  String get setupCiCdWorkflowSuccess =>
      '已添加 GitHub Actions APK 构建工作流 (.github/workflows/build-apk.yml)！';

  @override
  String get sessionsTitle => '会话';

  @override
  String get sessionRunning => '运行中';

  @override
  String get sessionExited => '已停止';

  @override
  String get newSession => '新建会话';

  @override
  String get terminalMenu => '终端菜单';

  @override
  String get splitScreen => '分屏';

  @override
  String get mergeScreen => '合并屏幕';

  @override
  String get keepScreenOn => '保持屏幕常亮';

  @override
  String get keepScreenOnActive => '屏幕常亮（已开启）';

  @override
  String get interruptProcess => '中断 (Ctrl+C)';

  @override
  String get selectTextInTerminal => '在终端中选择文本';

  @override
  String get closeSelection => '关闭 ✕';

  @override
  String get keypadKb => '键盘';

  @override
  String get keypadMore => '更多';

  @override
  String get installApk => '安装 APK';

  @override
  String get projectSync => '项目同步';

  @override
  String get projectSynced => '项目已同步';

  @override
  String get syncFailed => '同步失败';

  @override
  String get syncing => '同步中...';

  @override
  String get shareProjectSyncLogs => 'Quantum IDE - 项目同步日志';

  @override
  String get files => '文件';

  @override
  String get editor => '编辑器';

  @override
  String get closeOthers => '关闭其他';

  @override
  String get closeToRight => '关闭右侧';

  @override
  String get copyPath => '复制路径';

  @override
  String get insert => '插入';

  @override
  String get addCustomMcp => '添加自定义 MCP';

  @override
  String get unifiedThemeTitle => '统一主题（终端 + 编辑器 + IDE）';

  @override
  String get unifiedThemeSubtitle => '将终端调色板应用到编辑器和应用界面';

  @override
  String get palettesAndPresets => '调色板、背景与预设 (Conduit)';

  @override
  String get codeCrafterEngine => 'Flutter CodeCrafter 引擎';

  @override
  String get codeCrafterEngineSubtitle =>
      '启用 flutter_code_crafter 编辑器（LSP、代码折叠、断点、AI）';

  @override
  String get thinkingAgent => '智能体思考';

  @override
  String get thinkingNow => '思考中…';

  @override
  String get generatingResponse => '正在生成回复…';

  @override
  String get runningAgentStep => '正在执行智能体步骤…';

  @override
  String get exploredLabel => '已探索';

  @override
  String get acceptFile => '接受文件';

  @override
  String get revertFile => '撤销文件修改';

  @override
  String conduitPreviewTitle(String label) {
    return '预览：$label';
  }

  @override
  String get conduitTabTerminal => '终端';

  @override
  String get conduitTabCode => '代码';

  @override
  String get conduitTabApp => '应用';

  @override
  String get conduitAppearanceTitle => '终端外观 (Conduit)';

  @override
  String get conduitAppearanceSubtitle => '选择背景调色板、字体和字号。也支持双指缩放。';

  @override
  String get conduitQuickPresets => '快速预设（一键）';

  @override
  String conduitFontSizeLabel(String size) {
    return '字号：$size';
  }

  @override
  String get conduitFontLabel => '字体';

  @override
  String get conduitHardwareKeyboardTitle => '物理键盘（隐藏屏幕键盘）';

  @override
  String get conduitHardwareKeyboardSubtitle =>
      '适用于 USB / 蓝牙键盘：点击时不弹出 Android 虚拟键盘';

  @override
  String conduitPaletteAndBg(int count) {
    return '终端调色板与背景 ($count)';
  }

  @override
  String get keyboardSoundAndHaptic => '声音与触觉反馈';

  @override
  String get keyboardHapticTitle => '触觉振动反馈';

  @override
  String get keyboardHapticSubtitle => '每次按键时产生微振动';

  @override
  String get keyboardSwitchProfileHeader => '键盘轴体配置';

  @override
  String get keyboardSwitchOffTitle => '关闭';

  @override
  String get keyboardSwitchOffDesc => '静音';

  @override
  String get keyboardSwitchCherryDesc => '清脆的段落声';

  @override
  String get keyboardSwitchPandaDesc => '深沉的段落声';

  @override
  String get keyboardSwitchLinearDesc => '柔和安静的敲击声';

  @override
  String get keyboardDone => '完成';

  @override
  String get networkInspectorTitle => '网络检查器';

  @override
  String get networkClearRequests => '清除请求';

  @override
  String get networkHistoryCleared => '网络历史已清除';

  @override
  String get networkSearchHint => '按 URL 或路径搜索...';

  @override
  String get networkNoRequests => '暂无记录的 HTTP 请求';

  @override
  String get networkNoRequestsHint => '通过网络客户端发出的请求将显示在此处';

  @override
  String get networkCurlCopied => 'cURL 命令已复制到剪贴板';

  @override
  String get networkOverview => '概览';

  @override
  String get networkStatusLabel => '状态';

  @override
  String get networkDurationLabel => '耗时';

  @override
  String get networkTimestampLabel => '时间戳';

  @override
  String get networkErrorLabel => '错误';

  @override
  String get networkRequestHeaders => '请求头';

  @override
  String get networkRequestBody => '请求体';

  @override
  String get networkResponseHeaders => '响应头';

  @override
  String get networkResponseBody => '响应体';

  @override
  String get networkNoBody => '无正文';

  @override
  String get networkEmpty => '空';

  @override
  String get adbUsbCheckDone => 'USB 检查完成';

  @override
  String get adbNoUsbDevices => '未检测到物理 USB 设备。请检查 Type-C 线并在设置中开启 OTG。';

  @override
  String get adbUsbDebuggingDisabled =>
      '手机已通过 USB 连接，但对方设备未开启 USB 调试（仅充电/MTP 模式）。';

  @override
  String get adbUsbConfirmPermission =>
      '请确认 Android 的“允许访问 USB 设备”弹窗，然后再次点击“连接 USB”。';

  @override
  String get adbUsbOtgActive => 'USB-OTG 桥接已激活！请在另一台手机屏幕上确认调试（RSA 密钥）。';

  @override
  String adbUsbOtgError(String error) {
    return 'USB OTG 错误：$error';
  }

  @override
  String get adbProtocolFault =>
      'ADB 协议故障：\n1. 请关闭手机上的 VPN（VPN 会拦截本地 Wi-Fi 流量）。\n2. Android 11+ 需先执行“2. 配对码配对”。\n3. 已自动重启 ADB 服务。';

  @override
  String adbConnectFailedDetail(String target) {
    return '无法连接到 $target：\n1. 请关闭 VPN。\n2. 确保两台手机在同一 Wi-Fi 网络。\n3. 确认已开启无线调试且屏幕亮起。';
  }

  @override
  String get adbOutdatedNoPair =>
      '系统中的 ADB 版本过旧（缺少 Android 11+ 的 pair 命令）。请点击下方按钮更新 ADB。';

  @override
  String adbUpgradeSuccess(String version) {
    return '✅ ADB 已成功更新至最新版本：\n$version';
  }

  @override
  String adbUpgradeError(String error) {
    return 'ADB 更新失败：$error';
  }

  @override
  String get adbEnterIpPort => '请输入 IP 和端口（例如 192.168.1.15:5555）';

  @override
  String adbWifiTimeout(String target) {
    return '连接 $target 超时。请检查 IP、主调试端口以及 Wi-Fi AP 隔离设置。';
  }

  @override
  String adbResponsePrefix(String res) {
    return 'ADB 响应：$res';
  }

  @override
  String get adbEnterIpPortAndCode => '请输入 IP:端口和 6 位配对码';

  @override
  String get adbPairedSuccess => '✅ 设备配对成功！请切换到“直接连接”模式并输入无线调试主端口。';

  @override
  String adbPairTimeout(String target) {
    return '配对时 $target 无响应。请保持 6 位配对码窗口开启，并确保 Wi-Fi 未开启 AP 隔离。';
  }

  @override
  String adbReconnectDone(String id) {
    return '已重置并重新连接 $id';
  }

  @override
  String get adbServerRestarted => 'ADB 服务重启成功';

  @override
  String get adbNoTargetDevice => '未选择或未连接目标设备';

  @override
  String get adbXiaomiRestricted => '小米设备限制：请在目标手机的“开发者选项”中开启“USB 安装”。';

  @override
  String get adbHostInstallAndroidOnly => '本地 APK 安装仅支持 Android';

  @override
  String adbHostInstallLaunched(String path) {
    return '已为 $path 启动 Android 系统安装器';
  }

  @override
  String adbEnvChecked(String version) {
    return '✅ ADB 已验证就绪：\n$version';
  }

  @override
  String devtoolsMatchesCount(int count) {
    return '$count 个匹配';
  }

  @override
  String get devtoolsMatchesFound => '找到的匹配项：';

  @override
  String get devtoolsCopied => '已复制！';

  @override
  String get devtoolsJsonFormatted => '✅ 有效 JSON 格式化成功';

  @override
  String get devtoolsJsonMinified => '⚡ JSON 已压缩为单行';

  @override
  String devtoolsJsonSyntaxError(String error) {
    return '❌ JSON 语法错误：$error';
  }

  @override
  String get devtoolsJwtInvalidFormat => 'JWT 格式无效（需要以点分隔的 3 个部分）。';

  @override
  String devtoolsJwtDecodeError(String error) {
    return '令牌解码错误：$error';
  }

  @override
  String get devtoolsJwtPasteHint => '粘贴 JWT 令牌';

  @override
  String devtoolsJwtExpired(String date) {
    return '令牌已过期：$date';
  }

  @override
  String devtoolsJwtActiveUntil(String date) {
    return '令牌有效至：$date';
  }

  @override
  String get devtoolsSourceText => '源文本';

  @override
  String get serversAndRun => '服务器与运行';

  @override
  String get sftpEnterHost => '请输入服务器地址（主机 / IP）';

  @override
  String sftpConnectError(String error) {
    return 'SSH/SFTP 连接错误：$error';
  }

  @override
  String sftpNavigateError(String error) {
    return '导航错误：$error';
  }

  @override
  String get sftpDisconnect => '断开连接';

  @override
  String get sftpConnectTitle => 'SFTP 连接';

  @override
  String get sftpConnectSubtitle => '远程服务器文件管理';

  @override
  String get sftpConnecting => '正在连接...';

  @override
  String get sftpConnectButton => '连接到服务器';

  @override
  String get sftpFolder => '文件夹';

  @override
  String sftpFileInfo(String name, String size) {
    return '文件：$name ($size)';
  }

  @override
  String get commandPalette => '命令面板';

  @override
  String get formatCode => '格式化代码';

  @override
  String get zenMode => '专注模式';

  @override
  String get exitZenMode => '退出专注';

  @override
  String get editorCodeMode => '编辑模式（代码）';

  @override
  String get markdownPreview => 'Markdown 预览';

  @override
  String get aiChatAgent => 'AI 聊天代理';

  @override
  String get saveCloseGoHome => '保存、关闭项目并返回主页';

  @override
  String get screenAndUsb => '屏幕与 USB';

  @override
  String get nextGenIdeSubtitle => '新一代开发环境';

  @override
  String get systemMonitoring => '系统监控';

  @override
  String get recentProjectsHeader => '最近项目';

  @override
  String get noRecentProjects => '暂无最近项目';

  @override
  String get gitStatusHeader => 'GIT 状态';

  @override
  String branchLabel(String branch) {
    return '分支：$branch';
  }

  @override
  String changedFilesCount(int count) {
    return '已更改文件：$count';
  }

  @override
  String pathCopied(String name) {
    return '已复制路径：$name';
  }

  @override
  String get quickSnippets => '快速代码片段';

  @override
  String goToLineRange(int total) {
    return '跳转到行 (1–$total)';
  }

  @override
  String get lineNumberHint => '行号...';

  @override
  String get goToAction => '跳转';

  @override
  String get cursorLeft => '光标左移';

  @override
  String get cursorRight => '光标右移';

  @override
  String get findInFileShortcut => '在文件中查找 (Ctrl+F)';

  @override
  String get colorPickerTooltip => '颜色选择器';

  @override
  String get keyboardSoundTooltip => '键盘音效 (ASMR)';

  @override
  String get cleanBuildCache => '清理构建缓存';

  @override
  String get buildCacheAlreadyEmpty => '构建缓存已为空';

  @override
  String get cleanBuildCacheTitle => '清理构建缓存？';

  @override
  String cleanBuildCacheConfirm(String size) {
    return '仅删除临时文件夹（build、.dart_tool、android/.gradle、android/app/build）。\n\n将释放：$size\n不会影响项目源代码。';
  }

  @override
  String cleanBuildCacheDone(String size) {
    return '已清理构建缓存 ($size)';
  }

  @override
  String get downloadFromGitMenu => '从 Git 下载（文件/文件夹）';

  @override
  String get insertAction => '插入';

  @override
  String get minimizeWindow => '最小化';

  @override
  String get restoreWindow => '还原';

  @override
  String get fullscreenWindow => '全屏';

  @override
  String get previewScreenMode => '全屏';

  @override
  String get previewPhoneMode => '手机';

  @override
  String get previewTabletMode => '平板';

  @override
  String get previewRotate => '旋转';

  @override
  String get previewAuto => '自动';

  @override
  String get wakelockEnabledMsg => '屏幕常亮已开启（构建/命令期间不息屏）';

  @override
  String get wakelockDisabledMsg => '屏幕常亮已关闭';

  @override
  String get terminalAppearanceTooltip => '背景、配色和字体';

  @override
  String get terminalHubTooltip => 'Quantum Terminal Hub（AI、路径、进程）';

  @override
  String selectedCharsCount(int count) {
    return '已选择字符：$count';
  }

  @override
  String get selectTextHint => '直接在终端中选择文本（长按或拖动）';

  @override
  String get emptyTerminalOutput => '（终端输出为空）';

  @override
  String get filterAll => '全部';

  @override
  String get filterErrors => '错误';

  @override
  String get filterWarnings => '警告';

  @override
  String get filterInfo => '信息';

  @override
  String get errorCopied => '已复制错误';

  @override
  String get webStatic => 'Web（静态）';

  @override
  String get autoReloadLabel => '自动重载';

  @override
  String get browserLabel => '浏览器';

  @override
  String get apkNotBuiltYet => '尚未构建 APK。请先点击构建 APK。';

  @override
  String get apkOutdatedTitle => 'APK 已过期';

  @override
  String apkOutdatedMessage(String fileName) {
    return '自上次构建 APK ($fileName) 以来，项目源文件已修改。\n\n建议重新构建。仍要安装现有 APK 吗？';
  }

  @override
  String get installAnyway => '仍然安装';

  @override
  String installingApkWithoutAdb(String fileName, String size) {
    return '正在安装 $fileName ($size)...';
  }

  @override
  String installStartedNatively(String method) {
    return '已启动原生安装 ($method)';
  }

  @override
  String installErrorMsg(String message) {
    return '安装错误：$message';
  }

  @override
  String get buildDoctorLabel => 'SDK 诊断';

  @override
  String get acceleratorsLabel => '加速器';

  @override
  String get selectBuildLabel => '构建命令 ▾';

  @override
  String get buildCommandsTitle => '构建命令';

  @override
  String get buildProfileTooltip => '构建配置文件';

  @override
  String get buildProfileTurbo => '极速';

  @override
  String get buildProfileSafe => '安全';

  @override
  String get buildProfileTurboDesc => '极速 (ccache+mold)';

  @override
  String get buildProfileSafeDesc => '安全 (防崩溃)';

  @override
  String get buildWebToApk => '构建 APK (Web→APK)';

  @override
  String errorDiagnosticsCount(int count) {
    return '错误诊断 ($count)';
  }

  @override
  String tipPrefix(String tip) {
    return '💡 提示：$tip';
  }

  @override
  String get sendTextToPhoneTitle => '向手机发送文本';

  @override
  String get enterTextToSendHint => '输入要发送的文本...';

  @override
  String get sendAction => '发送';

  @override
  String get noCompiledApksFound => '未找到已编译的 APK 文件。\n请先在终端中使用“构建 APK”构建项目。';

  @override
  String get installApkOnPhoneTitle => '在手机上安装 APK';

  @override
  String get selectApkToInstallViaAdb => '选择要通过 USB/ADB 安装的文件：';

  @override
  String installingApkOnDevice(String name, String device) {
    return '正在将 $name 安装到 $device...';
  }

  @override
  String noLogcatEntriesForFilter(String level) {
    return '筛选器 $level 没有 logcat 条目';
  }

  @override
  String logcatFetchError(String error) {
    return '获取 logcat 出错：$error';
  }

  @override
  String get wifiAdbConnectTitle => 'ADB Wi-Fi 连接';

  @override
  String get directConnection => '直接连接';

  @override
  String get pairingAndroid11 => '配对 (Android 11+)';

  @override
  String get ipAddressLabel => 'IP 地址';

  @override
  String get pairingPortLabel => '配对端口';

  @override
  String get portLabel => '端口';

  @override
  String get pairingCode6Digits => '配对码（6位数字）';

  @override
  String get enterIpPortCodeError => '请输入 IP、配对端口和 6 位配对码';

  @override
  String get enterIpPortError => '请输入 IP 地址和端口';

  @override
  String get pairingInProgress => '正在配对...';

  @override
  String connectingToTarget(String target) {
    return '正在连接到 $target...';
  }

  @override
  String pairingNextStepHint(String result) {
    return '$result\n现在请输入主 Wi-Fi 调试端口并点击“连接”。';
  }

  @override
  String get pairAction => '配对';

  @override
  String get connectAction => '连接';

  @override
  String get noDevicesConnected => '未连接设备';

  @override
  String get selectDevice => '选择设备';

  @override
  String get connectUsbOtgTooltip => '连接 USB（OTG 线）';

  @override
  String get connectWifiTooltip => '通过 Wi-Fi 连接';

  @override
  String get installBuiltApkTooltip => '在手机上安装已构建的 APK';

  @override
  String get fixAdbTooltip => '修复并检查 ADB';

  @override
  String get refreshDevicesTooltip => '刷新设备列表';

  @override
  String get connectPhoneInstructionsTitle => '通过 USB 或 Wi-Fi 连接手机';

  @override
  String get connectPhoneInstructionsBody =>
      '要在另一台手机上投屏、发送点击和安装 APK：\n\n1. 使用 Type-C (OTG) 线连接两台手机。\n2. 确认 Android 系统提示“允许访问 USB 设备”。\n3. 在目标手机的开发者选项中启用“USB 调试”。\n4. 或连接到同一 Wi-Fi 网络。';

  @override
  String get connectViaUsbOtg => '通过 USB (OTG) 连接';

  @override
  String get viaWifiAction => '通过 Wi-Fi';

  @override
  String get rsaConfirmationRequired => '需要 RSA 密钥确认';

  @override
  String get rsaConfirmationInstructions =>
      '解锁第二台手机屏幕。\n在 Android 弹窗中勾选“一律允许使用这台计算机进行调试”并点击确定。';

  @override
  String get checkStatusAction => '检查状态';

  @override
  String deviceOfflineTitle(String id) {
    return '手机处于离线状态 ($id)';
  }

  @override
  String get deviceOfflineInstructions => '请重新插拔 Type-C 线或点击重新连接 USB。';

  @override
  String get reconnectUsbAction => '重新连接 USB';

  @override
  String capturingScreen(String title) {
    return '正在捕获 $title 屏幕...';
  }

  @override
  String get pauseStreamTooltip => '暂停投屏';

  @override
  String get resumeStreamTooltip => '恢复投屏';

  @override
  String get takeScreenshotTooltip => '保存截图到项目';

  @override
  String screenshotSaved(String path) {
    return '截图已保存：\n$path';
  }

  @override
  String screenshotError(String error) {
    return '截图错误：$error';
  }

  @override
  String get refreshRateTooltip => '刷新率';

  @override
  String get fpsFast => '5 FPS（快速）';

  @override
  String get fpsStandard => '2 FPS（标准）';

  @override
  String get fpsEco => '1 FPS（省电）';

  @override
  String get navBackTooltip => '返回';

  @override
  String get navHomeTooltip => '主页';

  @override
  String get navRecentsTooltip => '最近任务';

  @override
  String get navTextInputTooltip => '输入文本';

  @override
  String get navVolumeDownTooltip => '音量 -';

  @override
  String get navVolumeUpTooltip => '音量 +';

  @override
  String get navPowerTooltip => '电源（开关屏幕）';

  @override
  String get logcatFilterHint => '按文本、标签或 PID 筛选...';

  @override
  String get logcatAllLevels => '所有级别';

  @override
  String get logcatErrorsLevel => '错误 (E)';

  @override
  String get logcatWarningsLevel => '警告 (W)';

  @override
  String get logcatInfoLevel => '信息 (I)';

  @override
  String get logcatDebugLevel => '调试 (D)';

  @override
  String get stopLiveStreamTooltip => '停止实时日志';

  @override
  String get startLiveStreamTooltip => '启动实时日志';

  @override
  String get clearDeviceLogsTooltip => '清除设备日志 (adb logcat -c)';

  @override
  String get copyAllLogsTooltip => '复制所有日志';

  @override
  String get logsCopiedToClipboard => '日志已复制到剪贴板';

  @override
  String get waitingForNewLogs => '等待新日志...';

  @override
  String get logsEmptyTapPlay => '日志为空。点击播放开始。';

  @override
  String get buildFailedTitle => '构建失败';

  @override
  String get buildSucceededTitle => '构建完成';

  @override
  String get buildInProgressTitle => '正在构建…';

  @override
  String gradleQuietHeartbeat(int seconds) {
    return 'Gradle 正在运行，$seconds 秒内无输出 — 长时间阶段属正常现象';
  }

  @override
  String get sizeInspectorLabel => '体积分析器';

  @override
  String get workspaceDirNotSelected => '未选择工作区目录';

  @override
  String get selectValidKeystoreFile => '请选择有效的密钥库文件 (.jks)';

  @override
  String keyCopiedToAndroid(String fileName) {
    return '✓ 密钥 $fileName 已复制到 android/ 和 android/app/';
  }

  @override
  String get keyPropertiesCreated => '✓ 已创建包含密码的 android/key.properties';

  @override
  String get projectReadyForReleaseApk => '✓ 项目已准备好自动构建 Release APK！';

  @override
  String keyConfiguredInProject(String fileName) {
    return '✓ 密钥 $fileName 已在项目中成功配置！';
  }

  @override
  String keyConfigError(String error) {
    return '密钥配置错误：$error';
  }

  @override
  String get applyKeyToProjectButton => '将密钥应用到项目（配置 key.properties）';

  @override
  String get buildTargetDialogTitle => '构建目标与资源配置';

  @override
  String projectLabel(String name) {
    return '项目：$name';
  }

  @override
  String get buildTargetDialogSubtitle => '配置目标架构与核心优化';

  @override
  String get deviceHardwareResources => '设备硬件资源';

  @override
  String cpuCoresCount(int count) {
    return '$count 个 CPU 核心';
  }

  @override
  String get memoryLabel => '内存';

  @override
  String memoryFreeOfTotal(int free, int total) {
    return '$free MB 可用 / $total MB';
  }

  @override
  String get gradleWorkersLabel => 'Gradle 工作线程';

  @override
  String workersOfCoresJvm(int workers, int cores, int heapMb) {
    return '$workers/$cores 核心 (JVM ${heapMb}M)';
  }

  @override
  String get performanceProfileLabel => '性能配置：';

  @override
  String get build4xFaster => '构建提速 4 倍';

  @override
  String workersCountLabel(int count) {
    return '$count 个工作线程';
  }

  @override
  String get modeTurboMax => '极速（最大）';

  @override
  String get modeAutoBalanced => '自动（平衡）';

  @override
  String get modeEco2Cores => '省电（2 核）';

  @override
  String get targetArchAndFormat => '目标架构与格式：';

  @override
  String get commandCopiedToClipboard => '命令已复制到剪贴板';

  @override
  String get startBuildButton => '开始构建';

  @override
  String get targetArm64D8Title => 'APK ARM64 (D8 快速 · 无 R8)';

  @override
  String get targetArm64D8Desc =>
      '使用纯 D8 进行超快 Release APK 构建，无 R8 压缩（快 2 倍且更省内存）。';

  @override
  String get targetArm64D8Badge => '⚡ D8 快速 · 2.5 分钟';

  @override
  String get targetArm64R8Title => 'APK ARM64 (R8 64位 · 压缩)';

  @override
  String get targetArm64R8Desc =>
      '带有完整 R8 代码和资源压缩的 Release APK，适用于现代 Android 设备。';

  @override
  String get targetArm64R8Badge => 'R8 Release · 4-8 分钟';

  @override
  String get targetAabD8Title => 'AppBundle AAB (D8 快速 · 无 R8)';

  @override
  String get targetAabD8Desc => '使用纯 D8 为 Google Play 快速构建 AAB，无需等待 R8（快 2 倍）。';

  @override
  String get targetAabD8Badge => '⚡ Google Play D8 · 4 分钟';

  @override
  String get targetAabR8Title => 'AppBundle AAB (R8 · Google Play 压缩)';

  @override
  String get targetAabR8Desc => '用于发布到 Google Play 商店的完整 R8 压缩与混淆打包。';

  @override
  String get targetArm32Title => 'APK ARMv7 (32位)';

  @override
  String get targetArm32Desc => '适用于较旧的智能手机和 32 位 ARM 设备。';

  @override
  String get targetX8664Desc =>
      '适用于 Android Studio 模拟器、Genymotion 及 x86 平板/PC。';

  @override
  String get targetX8664Badge => '模拟器';

  @override
  String get targetSplitTitle => 'Split APKs（全架构分包）';

  @override
  String get targetSplitDesc => '在项目根目录生成 3 个独立 APK（arm64、armv7、x86_64）。';

  @override
  String get targetSplitBadge => '3 个 APK 文件';

  @override
  String get targetDebugDesc => '用于支持热重载的快速调试构建。';

  @override
  String get targetDebugBadge => '调试';

  @override
  String get hubTabAiAssistant => 'AI 助手';

  @override
  String get hubTabInsertPath => '插入路径';

  @override
  String get hubTabHistory => '历史记录';

  @override
  String get hubTabProcesses => '进程';

  @override
  String get terminalErrorDetected => '检测到终端错误！';

  @override
  String get analyzeWithAi => '使用 AI 分析';

  @override
  String get naturalLangCmdGen => '自然语言命令生成器：';

  @override
  String get cmdGenHint => '例如：为所有架构构建 apk 或清理缓存...';

  @override
  String get quickSmartScenarios => '快速智能场景：';

  @override
  String get searchProjectFilesHint => '搜索项目文件...';

  @override
  String get insertIntoTerminal => '插入到终端';

  @override
  String get editInMicro => '在 Micro 中编辑';

  @override
  String get searchCmdHistoryHint => '搜索命令历史...';

  @override
  String get executeCmd => '执行';

  @override
  String get emergencyKillBgTasks => '紧急终止后台任务：';

  @override
  String get killGradleDaemons => '终止 Gradle 守护进程';

  @override
  String get killGradleDaemonsDesc => '释放卡住的 Gradle 守护进程占用的 1.5–3 GB 内存';

  @override
  String get killNodeProcesses => '终止 Node.js 进程';

  @override
  String get killNodeProcessesDesc => '结束卡住的本地服务器和后台脚本';

  @override
  String get cleanRamAndDiskCache => '清理内存和磁盘缓存';

  @override
  String get cleanRamAndDiskCacheDesc => '执行 sync、drop_caches 和 apt-get clean';

  @override
  String get interactiveTuiTools => '交互式 TUI 工具：';

  @override
  String get touchEditor => '触控编辑器';

  @override
  String get cpuMonitor => 'CPU 监视器';

  @override
  String get buildApkArm64Chip => '构建 APK ARM64 ⚡ (64位)';

  @override
  String get buildApkArmv7Chip => '构建 APK ARMv7 (32位)';

  @override
  String get buildApkX8664Chip => '构建 APK x86_64';

  @override
  String get buildAabChip => '构建 AppBundle (AAB Google Play)';

  @override
  String get buildSplitApksChip => '构建 Split APKs (v7/v8/x64)';

  @override
  String get visualGitLazygit => '可视化 Git (Lazygit)';

  @override
  String get touchEditorMicro => '触控编辑器 (Micro)';

  @override
  String get systemDoctorChip => '系统诊断 (Doctor)';

  @override
  String get openProjectFilesSubtitle => '打开项目文件';

  @override
  String get addFileToProjectSubtitle => '向项目添加文件';

  @override
  String get phoneControlMirrorSubtitle => '手机控制与投屏';

  @override
  String get cliAndBuildSubtitle => '命令行与构建';

  @override
  String get installingApkEllipsis => '正在安装 APK...';

  @override
  String get installedSuccessCheck => '✓ 安装成功';

  @override
  String installErrorWithMsg(String message) {
    return '安装错误：$message';
  }

  @override
  String shareBuildText(String fileName) {
    return 'QuantumIDE 构建：$fileName';
  }

  @override
  String shareFileError(String error) {
    return '无法分享文件：$error';
  }

  @override
  String get appBundleReadyTitle => 'Google Play AppBundle 已就绪';

  @override
  String get apkBuildFinishedTitle => 'APK 构建完成';

  @override
  String sizeStatLabel(String size) {
    return '大小：$size';
  }

  @override
  String timeStatLabel(String duration) {
    return '耗时：$duration';
  }

  @override
  String get pathCopiedToClipboard => '路径已复制到剪贴板';

  @override
  String get installingEllipsis => '安装中...';

  @override
  String get shareAction => '分享';

  @override
  String get appSizeInspectorTitle => '包体积分析器 (App Size Inspector)';

  @override
  String get analyzingArchive => '正在分析压缩包内容...';

  @override
  String get failedToAnalyzePackage => '无法分析安装包结构';

  @override
  String get nativeLibsSo => '原生库 (.so)';

  @override
  String get dexBytecode => 'DEX 代码 (字节码)';

  @override
  String get assetsAndAiModels => '资源与 AI 模型';

  @override
  String get resourcesUiImages => '界面与图片资源';

  @override
  String get manifestAndSignature => '清单与签名';

  @override
  String get largestFilesInArchive => '包内最大文件：';

  @override
  String get tipSplitPerAbi =>
      '按 ABI 拆分 APK（`flutter build apk --split-per-abi`）。排除无关架构可减少 50–65% 体积。';

  @override
  String get tipR8Minify =>
      '在 `build.gradle` 中启用 R8 混淆压缩（`minifyEnabled true`、`shrinkResources true`）以移除未用代码。';

  @override
  String get tipHeavyAssets => '在 assets/ 中检测到大型模型或资源。建议按需下载或将权重量化为 INT8。';

  @override
  String get tipBuildSizeOptimal => '构建体积处于最佳范围内。';

  @override
  String get sizeOptimizationTips => '体积优化建议：';

  @override
  String get enterRepoOwnerRepoError => '请按 «owner/repo» 格式输入仓库';

  @override
  String get pathIsFileNotFolder => '指定路径是单个文件而非文件夹';

  @override
  String get failedToLoadRepoContents => '无法加载仓库内容';

  @override
  String downloadingFileProgress(String fileName) {
    return '正在下载 $fileName...';
  }

  @override
  String fileSavedInSubdir(String fileName, String subDir) {
    return '✓ 文件 $fileName 已保存至 $subDir/！';
  }

  @override
  String downloadErrorMsg(String error) {
    return '下载错误：$error';
  }

  @override
  String get couldNotDownload => '无法下载';

  @override
  String downloadingFolderProgress(String folderName) {
    return '正在下载文件夹 $folderName...';
  }

  @override
  String downloadedFilesProgress(int count, String current) {
    return '已下载 $count 个文件（$current）...';
  }

  @override
  String folderSavedSuccess(String folderName, int count) {
    return '✓ 文件夹 $folderName（$count 个文件）已保存！';
  }

  @override
  String folderDownloadError(String error) {
    return '文件夹下载错误：$error';
  }

  @override
  String get folderEmptyOrNetworkError => '文件夹为空或网络错误';

  @override
  String get downloadFromGitTitle => '从 Git 下载（文件或文件夹）';

  @override
  String get repoOwnerRepoLabel => '仓库 (owner/repo)：';

  @override
  String get repoHintExample => '例如：flutter/flutter 或 user/repo';

  @override
  String get branchFieldLabel => '分支：';

  @override
  String get openAction => '打开';

  @override
  String get myReposLabel => '我的仓库：';

  @override
  String get saveToProjectFolderLabel => '保存到项目文件夹：';

  @override
  String get projectRootSubdirHint => '项目根目录（或子目录，例如 lib/models）';

  @override
  String get backAction => '返回';

  @override
  String get loadingGithubFiles => '正在从 GitHub 加载文件...';

  @override
  String get enterRepoAndTapOpen => '输入仓库并点击 «打开»';

  @override
  String get folderEmptyOrNotLoaded => '文件夹为空或尚未加载';

  @override
  String get downloadFolderBtn => '文件夹';

  @override
  String get downloadFileBtn => '文件';

  @override
  String get chatExportedCopied => '已复制完整聊天、推理过程与工具日志';

  @override
  String attachFileFailed(String error) {
    return '附加文件失败：$error';
  }

  @override
  String get scrollToBottomLabel => '底部';

  @override
  String get newChatTooltip => '新对话';

  @override
  String get chatHistoryTitle => '聊天记录';

  @override
  String get moreTooltip => '更多';

  @override
  String get copyFullChatTooltip => '复制完整聊天与日志';

  @override
  String get mcpServersLabel => 'MCP 服务器';

  @override
  String get apiProvidersLabel => 'API 提供商';

  @override
  String get clearChatTooltip => '清空聊天';

  @override
  String get collapseTooltip => '收起';

  @override
  String get expandTooltip => '展开';

  @override
  String get editingMessageBanner => '正在编辑消息';

  @override
  String get hideFileFromContext => '从上下文中隐藏文件';

  @override
  String get describeTaskForAgentHint => '描述给 Agent 的任务...';

  @override
  String get askAboutCodeHint => '询问代码或项目...';

  @override
  String get attachFileTooltip => '附加文件';

  @override
  String get attachPhotoTooltip => '附加图片';

  @override
  String get stopGenerationTooltip => '停止生成';

  @override
  String get agentModeTooltip => 'Agent 模式（编辑文件并运行命令）';

  @override
  String get askModeTooltip => 'Ask 模式（仅回答，不修改文件）';

  @override
  String get connectApiLabel => '连接 API';

  @override
  String get tokenUsageAndLimitsTooltip => 'Token 用量与限额';

  @override
  String get tokenTelemetryTitle => 'Token 统计与限额';

  @override
  String get refreshOpenRouterLimits => '刷新 OpenRouter 限额';

  @override
  String get promptTokensLabel => '输入 Token (Prompt)';

  @override
  String get completionTokensLabel => '输出 Token (Completion)';

  @override
  String get totalSessionTokensLabel => '本会话总计';

  @override
  String get sessionCostLabel => '本会话费用';

  @override
  String spentTotalAndToday(String total, String daily) {
    return '累计花费：\$$total • 今日：\$$daily';
  }

  @override
  String remainingLimitLabel(String remaining) {
    return '剩余额度：\$$remaining';
  }

  @override
  String freeRequestsTodayLabel(int remaining, int limit) {
    return '今日免费请求：$remaining / $limit';
  }

  @override
  String get selectModelTitle => '选择模型';

  @override
  String get refreshModelsTooltip => '刷新模型列表';

  @override
  String allModelsCount(int count) {
    return '全部 ($count)';
  }

  @override
  String freeModelsCount(int count) {
    return '免费 ($count)';
  }

  @override
  String get configureApiButton => '配置 API';

  @override
  String get undoAction => '撤销';

  @override
  String get acceptAction => '接受';

  @override
  String get undoFileTooltip => '撤销文件';

  @override
  String get acceptFileTooltip => '接受文件';

  @override
  String get connectAiProviderTitle => '连接 AI 提供商';

  @override
  String get connectAiProviderDesc =>
      '添加 OpenRouter、Gemini、OpenAI、Anthropic API 密钥或本地兼容 OpenAI 的服务器以开始使用 Roxum AI。';

  @override
  String get configureApiOpenRouterBtn => '配置 API / OpenRouter';

  @override
  String get roxumAgentEmptyDesc => '读取文件、带 Diff 预览修改代码、检查诊断并运行命令。';

  @override
  String get roxumAskEmptyDesc => '解答代码与架构问题，不修改任何文件。';

  @override
  String get copyAction => '复制';

  @override
  String get editAction => '编辑';

  @override
  String get retryAction => '重试';

  @override
  String appliedToFile(String fileName) {
    return '已应用到 $fileName';
  }

  @override
  String get continueExecutionPrompt => '从上次中断处继续执行任务并完成。';

  @override
  String get continueExecutionBtn => '继续执行';

  @override
  String get retryResponseTooltip => '重新生成';

  @override
  String get copyResponseTooltip => '复制回复';

  @override
  String get responseCopied => '回复已复制';

  @override
  String get editAndSendAction => '编辑并发送';

  @override
  String get retryRequestAction => '重新发送';

  @override
  String get roxumToolsAndKernelTitle => 'Roxum Agent 工具与内核';

  @override
  String get rootAccessNotFoundWarning => '未检测到 Root 权限 (su)，但已启用自定义内核模式。';

  @override
  String get customKernelRootTitle => '自定义内核（Root — 无需下载 Ubuntu）';

  @override
  String get customKernelActiveDesc => '已启用：命令和终端直接在设备内核上运行 (Root/su)';

  @override
  String get customKernelDisabledDesc => '已禁用：使用 Ubuntu 24.04 沙盒 (PRoot)';

  @override
  String get coreIdeToolsHeader => '核心 IDE 工具';

  @override
  String get extraToolsHeader => '扩展工具';

  @override
  String messagesCountSubtitle(int count) {
    return '$count 条消息';
  }

  @override
  String get deleteChatTooltip => '删除对话';

  @override
  String get providersAndApiTitle => '提供商与 API';

  @override
  String get checkLimitsBtn => '检查限额';

  @override
  String keyLabel(String label) {
    return '密钥：$label';
  }

  @override
  String get localAiCustomOpenAiTitle => '本地 AI / Custom OpenAI';

  @override
  String get serverUrlHintLabel => '服务器 URL（例如 http://10.61.156.225:8080/v1）';

  @override
  String get bearerTokenLabel => 'Bearer Token / API Key（如需要）';

  @override
  String get autoFindModelsBtn => '自动发现模型';

  @override
  String get otherCloudProvidersTitle => '其他云端提供商';

  @override
  String get noChangedFilesToAnalyze => '没有可分析的变更文件';

  @override
  String get tokenRemoteBtn => 'Token / 远程';

  @override
  String get runningGitOperation => '正在执行 Git 操作...';

  @override
  String get connectGithubBtn => '连接 GitHub';

  @override
  String get gitAndVersionControlTitle => 'GIT 与版本控制';

  @override
  String get createNewBranchTooltip => '创建新分支';

  @override
  String get openCommitGraphTooltip => '打开提交与分支图';

  @override
  String get refreshGitStatusTooltip => '刷新 Git 状态';

  @override
  String get moreGitCommandsTooltip => '更多 Git 命令';

  @override
  String get stashChangesAction => '暂存到 Stash';

  @override
  String get downloadFromGithubAction => '从 GitHub 下载';

  @override
  String get gitSettingsTokenAction => 'Git 设置 / Token';

  @override
  String get gitCheatsheetAction => 'Git 速查表';

  @override
  String get syncActionTooltip => '一步执行 Pull + Push';

  @override
  String get fetchActionTooltip => '检查远程更新 (git fetch)';

  @override
  String get pullActionTooltip => '拉取更改（长按 — Pull --rebase）';

  @override
  String get pushActionTooltip => '推送提交（长按 — Force Push）';

  @override
  String get gitTabChanges => '更改';

  @override
  String get gitTabHistory => '历史';

  @override
  String get gitTabBranches => '分支';

  @override
  String get gitTabReleases => '发布';

  @override
  String commitMsgStagedHint(int count) {
    return '提交信息（$count 个已暂存）...';
  }

  @override
  String get commitMsgAutoHint => '提交信息（留空将自动生成）...';

  @override
  String get generateCommitMsgTooltip => '根据更改生成提交信息';

  @override
  String commitStagedBtn(int count) {
    return '提交 ($count)';
  }

  @override
  String commitAllBtn(int count) {
    return '全部提交 ($count)';
  }

  @override
  String get commitAndPushBtn => '提交 + Push';

  @override
  String get filterChangedFilesHint => '筛选变更文件...';

  @override
  String mergeConflictsHeader(int count) {
    return '合并冲突 ($count)';
  }

  @override
  String get markResolvedTooltip => '标记已解决 (git add)';

  @override
  String stagedHeader(int count) {
    return '已暂存 ($count)';
  }

  @override
  String get unstageAllBtn => '全部取消暂存';

  @override
  String get stagedEmptyHint => '暂存区为空 — 点击下方 «+» 或 «全部提交»。';

  @override
  String get openFileInEditorTooltip => '在编辑器中打开';

  @override
  String get unstageTooltip => '取消暂存 (Unstage)';

  @override
  String workingChangesHeader(int count) {
    return '更改 ($count)';
  }

  @override
  String get discardAllTooltip => '放弃所有更改';

  @override
  String get stageAllBtn => '全部暂存';

  @override
  String get addToGitignoreTooltip => '添加到 .gitignore';

  @override
  String get discardFileTooltip => '放弃文件更改 (Discard)';

  @override
  String get stageFileTooltip => '暂存文件 (Stage)';

  @override
  String showing150OfFiles(int count) {
    return '显示 $count 个文件中的 150 个。请将 build/ 和 .dart_tool/ 添加到 .gitignore';
  }

  @override
  String get workingTreeCleanTitle => '工作区干净';

  @override
  String noUncommittedChangesOnBranch(String branch) {
    return '分支 «$branch» 上没有未提交的更改。';
  }

  @override
  String pushCommitsCount(int count) {
    return '推送 $count 个提交';
  }

  @override
  String pullCommitsCount(int count) {
    return '拉取 $count 个提交';
  }

  @override
  String popStashCount(int count) {
    return '恢复 Stash ($count)';
  }

  @override
  String get newBranchBtn => '新分支';

  @override
  String get viewDiffAction => '查看差异 (Diff)';

  @override
  String get openInCodeEditorAction => '在代码编辑器中打开';

  @override
  String get discardChangesAction => '放弃更改';

  @override
  String get resetFileToLastCommitSubtitle => '将文件重置为上次提交状态';

  @override
  String get copyRelativePathAction => '复制相对路径';

  @override
  String pathCopiedValue(String path) {
    return '路径已复制：$path';
  }

  @override
  String get searchCommitsHint => '搜索提交、SHA、作者、标签...';

  @override
  String get graphBtnLabel => '分支图';

  @override
  String get commitsNotFound => '未找到提交';

  @override
  String get copyFullShaTooltip => '复制完整 SHA';

  @override
  String get shaCopiedToClipboard => 'SHA 已复制到剪贴板';

  @override
  String get revertActionLabel => 'Revert（回滚）';

  @override
  String get branchFromHereLabel => '从此处建分支';

  @override
  String get tagCommitLabel => '标记提交';

  @override
  String get resetToCommitLabel => 'Reset 到此提交...';

  @override
  String affectedFilesHeader(int count) {
    return '受影响的文件 ($count)';
  }

  @override
  String get fullCommitDiffHeader => '完整提交 DIFF';

  @override
  String get loadingDiffEllipsis => '正在加载 diff...';

  @override
  String get searchBranchesHint => '搜索分支...';

  @override
  String get newShortBtn => '新建';

  @override
  String get remoteRepoNotConnected => '未连接远程仓库';

  @override
  String get renameCurrentBranchTooltip => '重命名当前分支';

  @override
  String pushCountBtn(int count) {
    return '推送 ($count)';
  }

  @override
  String get pushBranchBtn => '推送分支';

  @override
  String get branchTreeBtn => '分支树';

  @override
  String localBranchesHeader(int count) {
    return '本地分支 ($count)';
  }

  @override
  String get branchesNotFound => '未找到分支';

  @override
  String get currentBranchHeadSubtitle => '当前分支 (HEAD)';

  @override
  String get tapToSwitchSubtitle => '点击切换';

  @override
  String get switchBranchBtn => '切换';

  @override
  String mergeIntoCurrentTooltip(String branch, String current) {
    return '将 $branch 合并到当前分支 ($current)';
  }

  @override
  String deleteBranchTooltip(String branch) {
    return '删除分支 $branch';
  }

  @override
  String remoteBranchesHeader(int count) {
    return '远程分支 ($count)';
  }

  @override
  String stashStorageHeader(int count) {
    return 'STASH 暂存 ($count)';
  }

  @override
  String get stashEmptyDesc => 'Stash 为空。临时存储可在切换分支前暂存修改。';

  @override
  String onBranchLabel(String branch) {
    return '位于 $branch';
  }

  @override
  String get remoteOriginTitle => '远程仓库 (Origin)';

  @override
  String get changeActionBtn => '修改';

  @override
  String get remoteOriginNotSet => '未设置 Origin 远程地址。点击 «修改» 连接 GitHub。';

  @override
  String authorLabel(String name, String email) {
    return '作者：$name <$email>';
  }

  @override
  String githubConnectedUser(String user) {
    return '已连接 GitHub$user';
  }

  @override
  String get githubTokenNotConnected => '未连接 GitHub Token';

  @override
  String get signInBtn => '登录';

  @override
  String get releaseAndCloudBuildTitle => '发布与云端构建 APK';

  @override
  String get releaseAndCloudBuildDesc =>
      '创建语义化 Git 标签 (vX.Y.Z) 并推送至 GitHub 以触发 GitHub Actions。';

  @override
  String get releaseAndApkBtn => '发布版本 + APK';

  @override
  String get addTagBtn => '+ 标签';

  @override
  String versionTagsHeader(int count) {
    return '版本标签 ($count)';
  }

  @override
  String get noTagsCreatedYet => '尚未创建标签';

  @override
  String deleteTagTooltip(String tag) {
    return '删除标签 $tag';
  }

  @override
  String get switchAndMergeBranchesTitle => '切换与合并分支';

  @override
  String get createBranchBtn => '创建分支';

  @override
  String get mergeIntoCurrentBtn => '合并到当前';

  @override
  String newBranchFromRefTitle(String ref) {
    return '基于 $ref 创建新分支';
  }

  @override
  String get createNewBranchTitle => '创建新分支';

  @override
  String get branchNameExampleHint => '例如：feat/new-ui 或 fix/auth';

  @override
  String get createAndSwitchBtn => '创建并切换';

  @override
  String get renameBranchTitle => '重命名分支';

  @override
  String get renameBtn => '重命名';

  @override
  String deleteBranchQuestion(String branch) {
    return '删除分支 $branch？';
  }

  @override
  String get localBranchWillBeDeleted => '本地分支将被删除。';

  @override
  String get deleteBtn => '删除';

  @override
  String resetToCommitTitle(String hash) {
    return 'Reset 到提交 $hash';
  }

  @override
  String get resetSoftSubtitle => '移动 HEAD，保留所有更改在暂存区 (Staged)';

  @override
  String get resetMixedSubtitle => '移动 HEAD，保留修改的文件在工作区';

  @override
  String get resetHardSubtitle => '完全重置代码到此提交（未保存的更改将丢失！）';

  @override
  String get stashChangesDialogTitle => '暂存更改到 Stash';

  @override
  String get stashDescOptionalHint => 'Stash 描述（可选）...';

  @override
  String get toStashBtn => '存入 Stash';

  @override
  String get noDiffData => '无 diff 数据';

  @override
  String get gitAndGithubSettingsTitle => 'Git 与 GitHub 设置';

  @override
  String get createOnGithubTab => '在 GitHub 创建';

  @override
  String get existingUrlTab => '现有 URL';

  @override
  String get githubPatLabel => 'GitHub 个人访问令牌 (PAT)：';

  @override
  String get githubPatDesc => '用于推送代码和创建仓库（需要 repo 和 workflow 权限）。';

  @override
  String get pasteFromClipboardTooltip => '从剪贴板粘贴';

  @override
  String tokenValidMsg(String login) {
    return '✓ Token 有效 (@$login)';
  }

  @override
  String get tokenCheckWarning => '⚠ Token 验证失败';

  @override
  String get checkTokenBtn => '验证 Token';

  @override
  String get newGithubRepoNameLabel => '新 GitHub 仓库名称：';

  @override
  String get repoDescOptionalLabel => '仓库描述（可选）：';

  @override
  String get shortProjectDescHint => '项目简短描述...';

  @override
  String get repoPrivacyLabel => '仓库可见性（隐私）：';

  @override
  String get privateRepoLabel => '私有';

  @override
  String get privateRepoDesc => '对所有人隐藏，仅自己可见。';

  @override
  String get publicRepoLabel => '公开';

  @override
  String get publicRepoDesc => '向互联网所有人开放。';

  @override
  String get remoteUrlOriginLabel => '远程仓库 (Remote URL origin)：';

  @override
  String get remoteUrlHint => 'https://github.com/user/repo.git';

  @override
  String get commitAuthorNameLabel => '提交者姓名 (user.name)：';

  @override
  String get commitAuthorEmailLabel => '提交者邮箱 (user.email)：';

  @override
  String get enterValidPatForRepo => '请先输入并验证 GitHub Token (PAT) 再创建仓库';

  @override
  String get enterRepoNameError => '请输入仓库名称';

  @override
  String repoCreatedAndPushed(String name, String visibility) {
    return '✓ 仓库 «$name» ($visibility) 已创建并推送至 GitHub！';
  }

  @override
  String get failedToCreateGithubRepo => '在 GitHub 上创建仓库失败';

  @override
  String get creatingEllipsis => '创建中...';

  @override
  String createAndPushBtn(String visibility) {
    return '创建并 Push ($visibility)';
  }

  @override
  String get saveBtn => '保存';

  @override
  String get saveAndPushBtn => '保存并 Push';

  @override
  String get forcePushQuestion => '执行 Force Push？';

  @override
  String get forcePushDesc =>
      '将安全执行 git push --force-with-lease（适用于 Amend 或 Reset 后）。';

  @override
  String get discardFileQuestion => '放弃文件更改？';

  @override
  String discardFileDesc(String file) {
    return '«$file» 中所有未保存的修改将恢复为上次提交状态。';
  }

  @override
  String get discardBtn => '放弃';

  @override
  String get discardAllQuestion => '放弃所有更改？';

  @override
  String get discardAllDesc =>
      '将执行 git reset --hard HEAD && git clean -fd。所有未提交的更改将被删除。';

  @override
  String get discardAllBtn => '全部放弃';

  @override
  String get createVersionTagTitle => '创建版本标签';

  @override
  String get tagNameExampleLabel => '标签名称（例如 v1.0.1）';

  @override
  String get descriptionLabel => '描述';

  @override
  String get pushTagToGithubLabel => '推送标签至 GitHub (git push --tags)';

  @override
  String get createTagBtn => '创建标签';

  @override
  String get releaseAndBuildModalTitle => '发布版本并在 GitHub Actions 构建 APK';

  @override
  String get releaseTagLabel => '发布标签 (vX.Y.Z)';

  @override
  String get releaseNotesLabel => '发布说明';

  @override
  String get pushingToGithubEllipsis => '正在推送至 GitHub...';

  @override
  String get commitTagAndBuildBtn => '提交、打标签并启动构建';

  @override
  String get gitGuideModalTitle => 'Quantum IDE 中的 Git 使用指南';

  @override
  String get gitGuideModalBody =>
      '1. 工作区 → 暂存区 (Staged)：\n   • 修改 (M) 和新增 (U) 文件显示在 «更改» 标签页。\n   • 点击文件查看 Diff，或点击 «+» 暂存。\n\n2. 提交与约定式提交：\n   • 选择前缀（feat:、fix:、refactor:）或点击 «✨ AI» 自动生成。\n   • «Amend» 可追加到上次提交。\n\n3. 历史与分支图：\n   • 点击历史中的提交可查看补丁、Cherry-pick、Revert 或 Reset。\n\n4. 分支与 Stash：\n   • 在 «分支» 标签页切换分支、合并以及管理 Stash。';

  @override
  String get gitRepoNotInitialized => 'Git 仓库未初始化';

  @override
  String get gitRepoNotInitializedDesc =>
      '在当前项目中初始化 Git，以跟踪更改、管理分支并推送至 GitHub。';

  @override
  String get gitInitBtn => '初始化 Git (git init)';

  @override
  String get selectedPathIsDirectoryError => '所选路径是一个目录。请选择文件夹内的文件。';

  @override
  String get mcpCatAll => '全部';

  @override
  String get mcpCatReasoning => '推理';

  @override
  String get mcpCatSearchWeb => '搜索与网络';

  @override
  String get mcpCatDev => '开发';

  @override
  String get mcpCatFiles => '文件';

  @override
  String get mcpCatCloud => '云服务';

  @override
  String get mcpDescDartFlutter =>
      '官方 Dart/Flutter MCP 服务器：代码分析、测试、pub.dev、符号和格式化 (PRoot / Desktop)。';

  @override
  String get mcpDescContext7 =>
      '适用于 Flutter、Dart、Riverpod、JS、Python 等库的最新文档和 API 示例。';

  @override
  String get mcpDescFlutterSdk => '直接访问 flutter/flutter 文档与源码：组件、API、issues。';

  @override
  String get mcpDescDartSdk => 'dart-lang/sdk 文档与源码：Dart 语言、核心库与分析器。';

  @override
  String get mcpDescFlutterPackages =>
      '官方 flutter/packages：go_router、webview、camera、path_provider 等。';

  @override
  String get mcpDescRiverpod => 'Riverpod 文档与源码 — Flutter 状态管理框架。';

  @override
  String get mcpDescSeqThinking => '用于深度分步逻辑推理、拆解和复杂任务规划的本地服务器。';

  @override
  String get mcpDescMemoryGraph => '用于在会话间持久保存事实、实体和架构决策的知识图谱。';

  @override
  String get mcpDescExa => '无需本地安装即可进行网络、文档和代码示例的实时神经搜索。';

  @override
  String get mcpDescDeepWiki => '探索任意公开 GitHub 仓库的架构、模块和文档。';

  @override
  String get mcpNameGitMcpAny => 'GitMCP：任意仓库';

  @override
  String get mcpDescGitMcpAny => '按需动态访问任意 GitHub 仓库的文档和源码。';

  @override
  String get mcpNameGithubToken => 'GitHub MCP (令牌)';

  @override
  String get mcpDescGithubToken =>
      '处理 GitHub 上的 PR、issues、分支与代码搜索（需要 GITHUB_PERSONAL_ACCESS_TOKEN）。';

  @override
  String get mcpDescFilesystem => '对 /root/projects 目录中项目文件的标准本地 MCP 访问。';

  @override
  String get mcpDescFirebase =>
      '通过 Firebase CLI 管理 Firestore、Authentication、Remote Config、Hosting 和 Crashlytics。';

  @override
  String get mcpNameStitchUi => 'Stitch UI MCP (API 密钥)';

  @override
  String get mcpDescStitchUi =>
      '通过 Google Stitch 生成现代 UI 界面与设计原型（需要 X-Goog-Api-Key）。';

  @override
  String get mcpDescMsLearn =>
      'Microsoft 官方文档：Azure、.NET、TypeScript、Windows 与开发工具。';

  @override
  String get mcpDescCloudflare =>
      '用于部署 Web 应用和 API 的 Cloudflare Workers、Pages、R2 与 D1 文档。';

  @override
  String get mcpDartBuiltInPkg => 'dart mcp-server（内置于 Flutter SDK）';

  @override
  String mcpCheckComponentsFailed(String error) {
    return '无法检查组件：$error';
  }

  @override
  String get mcpInstallingStack => '正在通过 npm 安装 MCP 栈（可能需要 1-2 分钟）…';

  @override
  String get mcpStackInstalled => 'MCP 栈安装成功 ✓';

  @override
  String mcpInstallErrorCode(int code, String output) {
    return '安装错误（代码 $code）：$output';
  }

  @override
  String mcpInstallError(String error) {
    return '安装错误：$error';
  }

  @override
  String mcpInstallingSingle(String name) {
    return '正在安装 $name…';
  }

  @override
  String mcpSingleInstalled(String name) {
    return '$name 已安装 ✓';
  }

  @override
  String mcpSingleInstallErrorCode(String name, int code, String output) {
    return '安装 $name 出错（代码 $code）：$output';
  }

  @override
  String mcpSingleInstallError(String name, String error) {
    return '安装 $name 出错：$error';
  }

  @override
  String mcpKeyForTitle(String name) {
    return '$name 的密钥';
  }

  @override
  String mcpSpecifyEnvVar(String key) {
    return '请输入环境变量 $key：';
  }

  @override
  String mcpSpecifyHttpHeader(String key) {
    return '请输入 HTTP 请求头 $key：';
  }

  @override
  String get mcpConnectBtn => '连接';

  @override
  String get mcpAddCustomServerTitle => '添加自定义 MCP 服务器';

  @override
  String get mcpServerNameLabel => '服务器名称';

  @override
  String get mcpStdioCommandLabel => '命令（例如 dart mcp-server 或 npx -y ...）';

  @override
  String get mcpHttpUrlLabel => 'URL（流式 HTTP/SSE）';

  @override
  String get mcpEnvVarsLabel => '环境变量（KEY=VALUE，可选）';

  @override
  String get mcpAuthHeadersLabel => '认证请求头（Header: Value，可选）';

  @override
  String get mcpAddAndConnectBtn => '添加并连接';

  @override
  String get mcpCatalogAndServersTitle => 'MCP 目录与服务器';

  @override
  String mcpActiveToolsSummary(int connected, int tools) {
    return '$connected 个已启用 • $tools 个工具';
  }

  @override
  String get mcpNotConnectedBadge => '未连接';

  @override
  String get mcpEcosystemSubtitle =>
      '管理 Model Context Protocol 生态：Flutter 与开发服务器目录、本地组件以及自定义连接。';

  @override
  String get mcpServersTab => 'MCP 服务器';

  @override
  String get mcpComponentsTab => '组件';

  @override
  String get mcpSearchHint => '搜索 MCP 服务器（名称、标签、描述）…';

  @override
  String get mcpAddCustomCardTitle => '+ 添加自定义 MCP 服务器';

  @override
  String get mcpAddCustomCardSubtitle =>
      '连接任何本地脚本（Dart / Node.js / Python）或远程 HTTP / SSE 服务器。';

  @override
  String get mcpCustomServersHeader => '自定义服务器';

  @override
  String get mcpStatusDisconnected => '已断开';

  @override
  String mcpStatusConnectedTools(int count) {
    return '已启用 • $count 个工具';
  }

  @override
  String get mcpStatusConnecting => '连接中…';

  @override
  String get mcpStatusError => '错误';

  @override
  String get mcpStatusEnabled => '已启用';

  @override
  String get mcpReconnectTooltip => '重新连接';

  @override
  String get mcpInstallAllBtn => '一键安装完整 MCP 栈';

  @override
  String get mcpRefreshStatusBtn => '刷新状态';

  @override
  String get mcpCheckingStatus => '检查中…';

  @override
  String get mcpInstalledStatus => '已安装';

  @override
  String get mcpMissingStatus => '缺失';

  @override
  String get mcpReadyBtn => '就绪';

  @override
  String get mcpInstallBtn => '安装';

  @override
  String get roxumThinking => '思考中...';

  @override
  String roxumThoughtFor(String duration) {
    return '思考了 $duration';
  }

  @override
  String get roxumThought => '已思考';

  @override
  String roxumGroupAnalyzed(int count) {
    return '已分析 $count 个文件';
  }

  @override
  String roxumGroupSearched(int count) {
    return '已执行 $count 次搜索';
  }

  @override
  String roxumGroupExplored(int count) {
    return '已探索 $count 个路径';
  }

  @override
  String roxumCompletedSteps(int total) {
    return '已完成 $total 个步骤';
  }

  @override
  String roxumCompletedStepsFailed(int total, int failed) {
    return '已完成 $total 个步骤 · $failed 个失败';
  }

  @override
  String get roxumOutputTruncated => '[… 已截断 …]';

  @override
  String get roxumRunningEllipsis => '运行中…';

  @override
  String get roxumVerbAnalyzed => '已分析';

  @override
  String get roxumVerbCreated => '已创建';

  @override
  String get roxumVerbEdited => '已编辑';

  @override
  String get roxumVerbSearched => '已搜索';

  @override
  String get roxumVerbExplored => '已探索';

  @override
  String get roxumVerbCheckedDiagnostics => '已检查诊断';

  @override
  String get roxumVerbCheckedEnvironment => '已检查环境';

  @override
  String get roxumVerbInstalled => '已安装';

  @override
  String get roxumVerbRan => '已运行';

  @override
  String get roxumVerbExecuted => '已执行';

  @override
  String get roxumFileUpdatedNoDiff => '文件已更新，无文本差异';

  @override
  String get roxumNewFileCreated => '已创建新文件';

  @override
  String roxumShowMoreLines(int count) {
    return '再显示 $count 行';
  }

  @override
  String get roxumCollapse => '收起';

  @override
  String get roxumCopiedCheck => '已复制 ✓';

  @override
  String cpuLoadWithBuild(String total, String build, String ide) {
    return 'CPU $total% · 构建 $build% · IDE $ide%';
  }

  @override
  String cpuLoadIdle(String total, String ide) {
    return 'CPU $total% · IDE $ide%';
  }

  @override
  String buildCoresAndRam(String cores, int totalCores, String ram) {
    return '构建占用 $cores/$totalCores 核心 · 内存 $ram';
  }

  @override
  String get requiredComponentsTitle => '所需组件';

  @override
  String projectNameTypeLabel(String name, String type) {
    return '项目：$name ($type)';
  }

  @override
  String missingComponentsDesc(int count) {
    return '检测到该项目完整运行与构建缺少以下组件（$count 个）：';
  }

  @override
  String get notInstalledLabel => '未安装';

  @override
  String get installAllOneClick => '一键全部安装';

  @override
  String installingComponentsTerminal(int count) {
    return '已在终端开始安装组件（$count 个）';
  }

  @override
  String get laterAction => '稍后';

  @override
  String get allSettingsCategory => '全部设置';

  @override
  String get terminalAndBuildCategory => '终端与构建';

  @override
  String get editorSyntaxThemeTitle => '编辑器语法主题';

  @override
  String get formatOnSaveTitle => '保存时格式化';

  @override
  String get formatOnSaveSubtitle => '保存文件时自动使用 LSP 格式化代码';

  @override
  String get keyboardSoundTitle => '键盘音效（机械轴 ASMR）';

  @override
  String get keyboardSoundSubtitle => '选择机械轴体（Cherry Blue、Holy Panda）与反馈音效';

  @override
  String get terminalApkSdkHeader => '终端、APK 构建与 SDK';

  @override
  String get customizeUiVirtualKeysTitle => '自定义界面与虚拟按键';

  @override
  String get customizeUiVirtualKeysSubtitle => '配置按键高度、字体、排列顺序与标签页';

  @override
  String get terminalFontFamilyTitle => '终端字体';

  @override
  String get deviceScreenSimulatorTitle => '设备屏幕模拟器';

  @override
  String get deviceScreenSimulatorSubtitle => '在手机和平板屏幕尺寸下预览界面';

  @override
  String get aiAgentApiKeysHeader => 'AI 助手与 API 密钥';

  @override
  String get apiKeyNotSet => '未设置';

  @override
  String get apiKeyNotSetAllModels => '未设置（可访问所有模型）';

  @override
  String get freeBackgroundRamTitle => '释放后台内存（Gradle / LSP）';

  @override
  String freeBackgroundRamSubtitle(
    String appRam,
    String freeGb,
    String totalGb,
  ) {
    return 'Quantum IDE 占用 $appRam • 设备可用：$freeGb / $totalGb GB';
  }

  @override
  String get freeRamBadge => '清理内存';

  @override
  String get backgroundDaemonsStoppedMsg => '已停止 Gradle/Kotlin 后台守护进程，内存已释放';

  @override
  String get networkInspectorSubtitle => '检查 HTTP/REST 请求并导出为 cURL';

  @override
  String get systemLogsTitle => '系统日志（Talker）';

  @override
  String get systemLogsSubtitle => 'IDE 诊断与运行时日志';

  @override
  String get stackWebSummary => '镜像已内置：Node.js、npm、Git';

  @override
  String get stackPythonSummary => '已内置 Python 3；额外安装：pip、venv';

  @override
  String get stackAndroidSummary => '已内置 JDK 17 与 Flutter；按需补充安装';

  @override
  String get stackJava21Summary => '将安装：openjdk-21-jdk-headless';

  @override
  String get stackCppSummary => '已内置 Clang/CMake；额外安装：gcc、g++、make、gdb';

  @override
  String get stackGoSummary => '将安装：golang-go';

  @override
  String get stackRustSummary => '将安装：rustc、cargo';

  @override
  String get stackPhpSummary => '将安装：php-cli、composer';

  @override
  String get enablingNativeRootLog => '正在启用设备内核直接运行模式（Root 模式）...';

  @override
  String get nativeRootReadyLog => '✓ 原生内核环境已就绪（无需下载 Ubuntu）。';

  @override
  String get linuxEnvUpdateAvailable => '有可用的 Linux 环境更新';

  @override
  String get ubuntu2404UpdateSubtitle =>
      '新版 Ubuntu 24.04 LTS + Flutter 3.50.0 镜像';

  @override
  String currentEnvSummary(String os, String glibc, String flutter) {
    return '当前环境：$os · GLIBC $glibc · Flutter $flutter';
  }

  @override
  String get glibcUpgradeNote =>
      '• GLIBC 2.31 → GLIBC 2.39（Dart 3.14 / Flutter 3.50+ 所需）';

  @override
  String get includedToolsNote =>
      '• 已包含：Git、Node.js、Python 3、Clang/CMake、JDK 17、Flutter 3.50';

  @override
  String get projectsPreservedNote =>
      '您的项目（/root/projects）、.ssh、.gitconfig、.gemini 及设置将自动保留。';

  @override
  String get updateToUbuntu2404Btn => '更新到 Ubuntu 24.04';

  @override
  String get nativeRootModeStatus => '模式：直接在设备内核运行（Root / 无需 Ubuntu）';

  @override
  String get executionModeHeader => '运行模式（Execution Mode）';

  @override
  String get ubuntuProotSubtitle => '下载 Ubuntu 容器（无需 Root）';

  @override
  String get nativeKernelRootTitle => '设备内核（Root）';

  @override
  String get nativeKernelRootActive => '✓ Root 已激活：无需下载 Ubuntu 即可运行';

  @override
  String get nativeKernelRootSubtitle => '直接在设备内核运行，无需下载 Ubuntu';

  @override
  String get preinstalledStacksNote =>
      '镜像已内置：Git、Node.js、Python 3、Clang/CMake、JDK 17 与 Flutter。请选择需要额外安装的工具（已安装的将自动跳过）：';

  @override
  String get launchOnNativeKernelBtn => '在设备内核上启动（无需 Ubuntu）';

  @override
  String get inImageBadge => '已内置';

  @override
  String get sdExportError => '导出到 SD 卡失败';

  @override
  String sdProjectUpdated(String name, int files, String apkPart, String dest) {
    return '项目“$name”已更新到 SD 卡：$files 个文件$apkPart（$dest）';
  }

  @override
  String sdAllUpdated(int projects, int files, String apkPart, String dest) {
    return '已更新到 SD 卡：$projects 个项目，$files 个文件$apkPart（$dest）';
  }

  @override
  String projectOpenedPath(String path) {
    return '已打开项目：$path';
  }

  @override
  String get gitAndGithubTooltip => 'Git 与 GitHub（克隆 / 仓库）';

  @override
  String get gitAndGithubLabel => 'Git 与 GitHub';

  @override
  String get packagesAndSdkLabel => '软件包与 SDK';

  @override
  String get devToolsTooltip => '开发者工具（SQLite、SFTP、服务器、DevTools）';

  @override
  String get devToolsTitle => '开发者工具';

  @override
  String get updateOnSdTooltip => '更新到 SD 卡';

  @override
  String openFolderInManagerWithPath(String path) {
    return '在文件管理器中打开文件夹（$path）';
  }

  @override
  String get openFolderInManagerTooltip => '在文件管理器中打开文件夹';

  @override
  String get showInFileManagerLabel => '在文件管理器中显示';

  @override
  String get checkingUpdatesMsg => '正在检查 QuantumIDE 更新...';

  @override
  String upToDateVersionMsg(String version) {
    return 'QuantumIDE v$version • 已是最新版本';
  }

  @override
  String get updateAvailableTitle => '有可用更新';

  @override
  String currentVersionOneClick(String version) {
    return '当前版本：v$version • 一键更新';
  }

  @override
  String get hideTooltip => '隐藏';

  @override
  String get downloadingEllipsis => '正在下载...';

  @override
  String get updateAppBtn => '更新应用';

  @override
  String get detailsBtn => '详情';

  @override
  String get recommendedComponentsTitle => '推荐组件';

  @override
  String get recommendedComponentsSubtitle => 'Vulkan 3D、Box64 与 APK 构建';

  @override
  String get recommendedComponentsDesc =>
      '为获得最高速度、硬件 Vulkan 3D 加速、x86_64 模拟及稳定的 APK 构建，建议安装以下软件包：';

  @override
  String get requiredBadge => '必需';

  @override
  String get doNotShowOnStartup => '启动时不再显示';

  @override
  String get openPackageManagerBtn => '打开软件包管理器';

  @override
  String get recommendedEnvComponentsTitle => '推荐环境组件';

  @override
  String availableCountBadge(int count) {
    return '$count 个可用';
  }

  @override
  String get recommendedEnvComponentsDesc =>
      '用于 Android 的 Vulkan 3D、Box64、Build Environment Fix 与 APK 签名工具。';

  @override
  String get configurePackagesBtn => '配置软件包';

  @override
  String get quantumIdeUpdateTitle => 'QuantumIDE 更新';

  @override
  String versionLabel(String version, String size) {
    return '版本：v$version$size';
  }

  @override
  String get whatsNewLabel => '更新内容：';

  @override
  String get downloadAndInstallBtn => '下载并安装';

  @override
  String get filterAllProjects => '全部项目';

  @override
  String get filterRustScripts => 'Rust / 脚本';

  @override
  String get devToolPackagesTitle => '软件包与 SDK（市场）';

  @override
  String get devToolPackagesSubtitle => '安装编译器、库与 Linux 工具';

  @override
  String get devToolServersTitle => '本地服务器';

  @override
  String get devToolServersSubtitle => '管理正在运行的 Web 服务器与端口';

  @override
  String get devToolSqliteTitle => '数据库检查器（SQLite）';

  @override
  String get devToolSqliteSubtitle => '浏览数据表并执行 SQL 查询';

  @override
  String get devToolSftpTitle => '远程访问（SFTP / SSH）';

  @override
  String get devToolSftpSubtitle => '连接远程服务器并传输文件';

  @override
  String get devToolUtilsTitle => '工程实用工具（DevTools）';

  @override
  String get devToolUtilsSubtitle => 'JSON 格式化、正则测试、哈希与颜色生成器';

  @override
  String get devToolRestTitle => 'REST API 客户端';

  @override
  String get devToolRestSubtitle => '发送 HTTP 请求（GET/POST/PUT/DELETE）并查看响应';

  @override
  String get devToolNetworkTitle => '网络检查器（Network）';

  @override
  String get devToolNetworkSubtitle => '监控 HTTP/API 请求、状态码、请求头与延迟';

  @override
  String get devToolFilesTitle => '文件浏览器';

  @override
  String get devToolFilesSubtitle => '浏览目录并快速访问设备文件';

  @override
  String get devToolsSheetSubtitle => '附加实用工具集中在此处，以保持工作区整洁。';

  @override
  String get updateProjectsOnSdTooltip => '更新 SD 卡上的项目';

  @override
  String get sortByNameTooltip => '排序：按名称';

  @override
  String get sortByDateTooltip => '排序：按日期';

  @override
  String get tplFlutterSubtitle => '基于 Dart 的 Android、iOS、Web 与桌面应用';

  @override
  String get tplAndroidKotlinSubtitle => '原生 Android 应用（Kotlin + Gradle）';

  @override
  String get tplAndroidJavaSubtitle => '原生 Android 应用（Java + Gradle）';

  @override
  String get tplNodeSubtitle => 'REST API、Express 与 npm';

  @override
  String get tplPythonSubtitle => '脚本、FastAPI、自动化与 AI';

  @override
  String get tplRustSubtitle => '基于 Cargo / Rust 的系统代码';

  @override
  String get enterProjectNameError => '请输入项目名称';

  @override
  String get projectTypeSection => '项目类型';

  @override
  String get projectNameSection => '项目名称';

  @override
  String get projectLocationSection => '存储文件夹';

  @override
  String get chooseFolderTooltip => '选择文件夹';

  @override
  String get domainOrgSection => '域名（ORG）';

  @override
  String get targetPlatformsSection => '目标平台';

  @override
  String get unknown => '未知';

  @override
  String errorPrefix(String message) {
    return '错误：$message';
  }

  @override
  String get packageDescriptionFlutter =>
      'Google 提供的 Dart 和 Flutter 原生应用开发工具包。安装程序会自动选择与 Ubuntu 镜像兼容的版本。';

  @override
  String get packageDescriptionNodejs =>
      '适用于现代工具、服务器和 CLI 的 JavaScript 运行时和 npm 包管理器';

  @override
  String get packageDescriptionPython => '通用编程语言（python3、pip、venv）';

  @override
  String get packageDescriptionRustArm64 =>
      'Rust 编译器、Cargo 和 rust-analyzer，用于开发及交叉编译 Android ARM64 应用。';

  @override
  String get packageDescriptionBuildEssential =>
      'GCC、G++、Make 以及 C/C++ 和本机插件编译的基本标头';

  @override
  String get packageDescriptionGoLsp =>
      'Google Go 编译器和官方 gopls 语言服务器提供完整的 Go 语言支持';

  @override
  String get packageDescriptionAntigravityCli =>
      'Google Antigravity 官方 CLI，用于自主代码生成和智能体编排。';

  @override
  String get packageDescriptionClaudeCode =>
      'Anthropic 官方 CLI 助手，可编辑项目并在终端中执行命令。';

  @override
  String get packageDescriptionDeepseekHarness =>
      'DeepSeek 自主代理运行器，用于复杂的重构、推理和测试生成';

  @override
  String get packageDescriptionAndroidSdk =>
      'Android 构建的基本基础（Java 17、cmdline-tools、platform-tools、Android 34）';

  @override
  String get packageDescriptionAndroidSdkToolsArm64 =>
      '完整的原生 ARM64 Android 构建工具套件（34.0.0、35.0.0、35.0.1、36.0.0）、aapt2、aapt、zipalign、aidl 和 ADB';

  @override
  String get packageDescriptionOpenjdk17 =>
      '适用于 Android/Flutter Gradle 构建的标准 Java 17 JDK（预安装在 Ubuntu 24.04 映像中；可以切换为默认值）';

  @override
  String get packageDescriptionOpenjdk21 =>
      'Android Gradle Plugin 8.5+、Gradle 8.10+ 和现代 Flutter 构建需要现代 Java 21 JDK';

  @override
  String get packageDescriptionApkSigningTools =>
      '用于签署发布 APK、对齐二进制文件以及将 AAB App Bundle 转换为通用 APK 的工具';

  @override
  String get packageDescriptionBuildFix =>
      '修复 AAPT2 守护程序错误，修复 AAPT/zipalign 二进制文件，清理旧版 VM 标志，启用 AndroidX/Jetifier，并应用 NDK 和 IPv4 Gradle 补丁';

  @override
  String get packageDescriptionFlutterReleaseEngine =>
      '提供 QEMU x86_64 环境和 glibc 库，让 ARM64 设备能够运行 gen_snapshot 并构建发布版 APK/AAB。';

  @override
  String get packageDescriptionNdkR27b =>
      '带有 ARM64 Clang/LLVM 和 ndk-build 的 Android 本机开发套件（Flutter 默认）';

  @override
  String get packageDescriptionNdkR28b =>
      '适用于 ARM64 的 Android NDK r28b，支持 16 KB 内存页对齐。新版 Flutter 插件（如相机和语音识别）需要此版本。';

  @override
  String get packageDescriptionMoldLinker =>
      '高性能链接器（比 LLD 快 4 倍），可在 ARM 上进行快速 C/C++ 编译';

  @override
  String get packageDescriptionDesktopBuildTools =>
      '编译 Flutter 桌面应用程序所需的基本 C++ 库和工具（clang、cmake、ninja、GTK 3、libsecret）';

  @override
  String get packageDescriptionPlatformAndroid36 =>
      'Android 16.0 API 级别 36（最新稳定版）';

  @override
  String get packageDescriptionPlatformAndroid35 => 'Android 15.0 API 级别 35';

  @override
  String get packageDescriptionPlatformAndroid34 =>
      'Android 14.0 API 级别 34（推荐）';

  @override
  String get packageDescriptionTypescriptLsp =>
      '为 JavaScript 和 TypeScript 项目提供自动完成、悬停、诊断和代码大纲';

  @override
  String get packageDescriptionHtmlCssLsp =>
      '为 HTML 和 CSS 文件提供自动完成、标签帮助程序和 CSS 验证';

  @override
  String get packageDescriptionYamlJsonLsp =>
      '为配置文件（YAML、JSON、Pubspec）提供自动完成、验证和模式支持';

  @override
  String get packageDescriptionMarkdownLsp =>
      '提供智能自动完成、链接跟踪、wiki 链接支持以及 Markdown 文档格式设置';

  @override
  String get packageDescriptionVueLsp =>
      '提供 Vue 3 自动完成、格式化、诊断和模板检查（Volar 语言服务器）';

  @override
  String get packageDescriptionPhpLsp =>
      '提供 PHP 自动完成、签名帮助、代码诊断和格式化 (Intelephense)';

  @override
  String get packageDescriptionPythonLsp =>
      '为 Python 项目提供类型检查、自动导入、自动完成和诊断 (Pyright)';

  @override
  String get packageDescriptionClangdLsp => '为 C 和 C++ 提供快速自动完成、编译错误、转到定义和重构';

  @override
  String get packageDescriptionJavaLsp =>
      '用于 Java 代码补全、错误和分析的 Eclipse JDT 语言服务器';

  @override
  String get packageDescriptionKotlinLsp => '用于代码自动完成、诊断和悬停信息的 Kotlin 语言服务器';

  @override
  String get packageDescriptionGit => '分布式版本控制系统';

  @override
  String get packageDescriptionGitLfs => '用于对大型资产、APK 和 AI 模型权重进行版本控制的 Git 扩展';

  @override
  String get packageDescriptionGhCli => '用于 GitHub 问题、拉取请求和存储库克隆的官方命令行工具';

  @override
  String get packageDescriptionRipgrep => '用于即时工作区符号和文本搜索的超快速递归搜索实用程序';

  @override
  String get packageDescriptionBun =>
      '速度极快的一体化 JavaScript 和 TypeScript 运行时、捆绑器和包管理器';

  @override
  String get packageDescriptionPnpm => '适用于现代 Web 项目的快速、磁盘空间高效的包管理器';

  @override
  String get packageDescriptionUv => '用 Rust 编写的极其快速的 Python 包安装程序和解析器';

  @override
  String get packageDescriptionProtobufCompiler =>
      '用于 gRPC 和二进制序列化构建的 Protocol Buffers 编译器和标头';

  @override
  String get packageDescriptionSqliteDev =>
      '用于 Drift、SQLite 和 FFI 构建的本机头文件和库（libsqlite3-dev、libssl-dev、libffi-dev）';

  @override
  String get packageDescriptionBox64Emulator =>
      '支持在 ARM64 Android 上运行具有完整 Vulkan 1.4 和 OpenGL 硬件加速的 x86_64 Linux 可执行文件';

  @override
  String get packageDescriptionVulkanGraphics =>
      '在 PRoot Linux 中启用 GPU 硬件 3D 加速：Vulkan、Adreno Turnip 驱动和 Zink OpenGL 层。';

  @override
  String get packageDescriptionBuildClean =>
      '运行 flutter clean 清理项目，并重置 Gradle 缓存和构建状态。';

  @override
  String get packageDescriptionQuantumIdeUpdate =>
      '从 GitHub 更新 Quantum IDE、修复依赖项并检查开发环境。';

  @override
  String get packageDescriptionGradle813 =>
      '安装 Gradle 8.13 发行版和预缓存包装器，以实现快速离线/在线 APK 构建';

  @override
  String get packageDescriptionCmake331 =>
      '适用于现代 C++ 和 Android NDK 的本机 ARM64 构建工具';

  @override
  String get packageNameFlutter => 'Flutter & Dart SDK (3.47.8 / 3.50.0)';

  @override
  String get packageNameNodejs => 'Node.js & npm (LTS)';

  @override
  String get packageNamePython => 'Python 3';

  @override
  String get packageNameRustArm64 => 'Rust & Cargo (Android ARM64)';

  @override
  String get packageNameBuildEssential => 'C++ Build Tools (GCC / Clang)';

  @override
  String get packageNameGoLsp => 'Go & Gopls Language Server';

  @override
  String get packageNameAntigravityCli => 'Antigravity CLI (agy)';

  @override
  String get packageNameClaudeCode => 'Claude Code CLI (claude)';

  @override
  String get packageNameDeepseekHarness => 'DeepSeek Harness CLI (dsh)';

  @override
  String get packageNameAndroidSdk => 'Android SDK & Java 17';

  @override
  String get packageNameAndroidSdkToolsArm64 => 'SDK Build-Tools Suite (ARM64)';

  @override
  String get packageNameOpenjdk17 => 'Java OpenJDK 17 (LTS)';

  @override
  String get packageNameOpenjdk21 => 'Java OpenJDK 21 (LTS)';

  @override
  String get packageNameApkSigningTools => 'APK Signer, Zipalign & Bundletool';

  @override
  String get packageNameBuildFix => 'Build Environment Fix';

  @override
  String get packageNameFlutterReleaseEngine =>
      'Flutter Release Build Engine (QEMU x86_64)';

  @override
  String get packageNameNdkR27b => 'NDK r27b (ARM64 LTS)';

  @override
  String get packageNameNdkR28b => 'NDK r28b (28.2.13676358 LTS)';

  @override
  String get packageNameMoldLinker => 'Mold High-Speed Linker';

  @override
  String get packageNameDesktopBuildTools => 'Linux Desktop (PC) Build Tools';

  @override
  String get packageNamePlatformAndroid36 => 'Android SDK Platform 36';

  @override
  String get packageNamePlatformAndroid35 => 'Android SDK Platform 35';

  @override
  String get packageNamePlatformAndroid34 => 'Android SDK Platform 34';

  @override
  String get packageNameTypescriptLsp => 'JavaScript & TypeScript IDE Plugin';

  @override
  String get packageNameHtmlCssLsp => 'HTML & CSS IDE Plugin';

  @override
  String get packageNameYamlJsonLsp => 'YAML & JSON IDE Plugin';

  @override
  String get packageNameMarkdownLsp => 'Markdown IDE Plugin (Marksman)';

  @override
  String get packageNameVueLsp => 'Vue.js IDE Plugin';

  @override
  String get packageNamePhpLsp => 'PHP IDE Plugin';

  @override
  String get packageNamePythonLsp => 'Python IDE Plugin';

  @override
  String get packageNameClangdLsp => 'C/C++ Language Server (Clangd)';

  @override
  String get packageNameJavaLsp => 'Java Language Server (JDTLS)';

  @override
  String get packageNameKotlinLsp => 'Kotlin Language Server';

  @override
  String get packageNameGit => 'Git';

  @override
  String get packageNameGitLfs => 'Git LFS (Large File Storage)';

  @override
  String get packageNameGhCli => 'GitHub CLI (gh)';

  @override
  String get packageNameRipgrep => 'Ripgrep (rg)';

  @override
  String get packageNameBun => 'Bun (Fast JS/TS Runtime)';

  @override
  String get packageNamePnpm => 'pnpm (Fast Package Manager)';

  @override
  String get packageNameUv => 'uv (Fast Python Toolchain)';

  @override
  String get packageNameProtobufCompiler => 'Protobuf & gRPC Compiler (protoc)';

  @override
  String get packageNameSqliteDev => 'SQLite3, OpenSSL & FFI Dev Libraries';

  @override
  String get packageNameBox64Emulator => 'Box64 (x86_64 Emulator)';

  @override
  String get packageNameVulkanGraphics => 'Vulkan 3D & Mesa Turnip Drivers';

  @override
  String get packageNameBuildClean => 'Clean & Repair Build';

  @override
  String get packageNameQuantumIdeUpdate =>
      'Quantum IDE: Auto Update & SDK Repair';

  @override
  String get packageGroupAndroidPlatform => 'Android SDK 平台';

  @override
  String get packageGroupAndroidNdk => '安卓NDK';

  @override
  String get packageGroupJavaOpenjdk => 'Java OpenJDK';

  @override
  String get packageCategoryBuildTools => '构建工具';

  @override
  String get packageCategoryLanguages => '编程语言';

  @override
  String get packageCategoryAiTools => 'AI 工具';

  @override
  String get packageCategoryIdePlugins => 'IDE 插件';

  @override
  String get packageCategorySdkPlatforms => 'SDK 平台';

  @override
  String get packageCategorySystem => '系统';

  @override
  String get packageCategoryWeb => '网络';

  @override
  String get packageCategoryTools => '工具';

  @override
  String get packagesSearchHint => '搜索软件包…';

  @override
  String get noPackagesFound => '未找到软件包';

  @override
  String packageVersionsCount(int count) {
    return '$count 个版本';
  }

  @override
  String get installedStatus => '已安装';

  @override
  String get packageNameGradle813 => 'Gradle 8.13 & Build Accelerator';

  @override
  String get packageNameCmake331 => 'CMake 3.31.0 & Ninja (ARM64 Native)';

  @override
  String get packageStatusInstalled => '已安装';

  @override
  String get packageStatusNotInstalled => '未安装';

  @override
  String get packageSectionAbout => '软件包说明';

  @override
  String get packageSectionBinaries => '提供的命令和二进制文件';

  @override
  String get packageSectionSystemPath => '系统位置';

  @override
  String get packageSectionInstallCommand => '安装命令';

  @override
  String get packageCopiedCommand => '安装命令已复制到剪贴板。';

  @override
  String get packageUpdateReinstallAction => '更新 / 重新安装软件包';

  @override
  String get packageInstallNotDetected => '命令执行成功，但未检测到已安装的软件包。请检查日志和安装路径。';

  @override
  String get packageRequiresUbuntu =>
      '此软件包需要 Ubuntu/apt，但具有 root 权限的 Ubuntu rootfs 尚未就绪。请在环境设置中启动或修复 Ubuntu PRoot。';

  @override
  String packageInstallStarted(String name) {
    return '开始安装：$name…';
  }

  @override
  String packageInstallSucceeded(String name) {
    return '软件包 $name 已成功安装。';
  }

  @override
  String packageInstallExitCode(int code) {
    return '进程以代码 $code 退出。';
  }

  @override
  String packageInstallingName(String name) {
    return '正在安装：$name';
  }

  @override
  String packageUpdatingName(String name) {
    return '正在更新：$name';
  }

  @override
  String get packageRunningStatus => '正在运行…';

  @override
  String get packageErrorStatus => '错误';

  @override
  String get packageStopAction => '停止';

  @override
  String get packageRetryAction => '重试';

  @override
  String get packageEnvironmentRootfs => '环境：Native Root + Ubuntu（通过 apt 安装）';

  @override
  String get packageEnvironmentNative =>
      '环境：Android Native Root Kernel（无 Ubuntu）';

  @override
  String get packageEnvironmentProot => '环境：Android PRoot';

  @override
  String get packageCheckUpdatesTooltip => '检查软件包和 CLI 更新';

  @override
  String get packageCheckingUpdates => '检查软件包和 CLI 代理的更新...';

  @override
  String get packageCheckUpdatesComplete => '包装清单和更新检查完成。';

  @override
  String packageEnvCurrent(String glibc) {
    return '当前 Linux 环境（Ubuntu 24.04 / GLIBC $glibc）';
  }

  @override
  String packageEnvSummary(String os, String glibc, String flutter) {
    return '操作系统：$os · GLIBC：$glibc · 颤振：$flutter';
  }

  @override
  String get packageBaseImageIncludes =>
      '基础镜像包括 Git、Node.js、Python 3、Clang/CMake、JDK 17 和 Flutter。';

  @override
  String get packageMigrationToUbuntuTitle => '升级到Ubuntu 24.04 + Flutter 3.50';

  @override
  String get packageMigrationStartedTitle => '更新Linux环境';

  @override
  String get packageMigrationWhatChanges => '将会改变什么：';

  @override
  String get packageMigrationUbuntu => 'Ubuntu 20.04 → Ubuntu 24.04 LTS';

  @override
  String get packageMigrationGlibc => 'GLIBC 2.31 → GLIBC 2.39（Dart 3.14 要求）';

  @override
  String get packageMigrationFlutter => '颤振 3.47.8 → 颤振 3.50.0';

  @override
  String get packageMigrationWhatPreserved => '将保留什么：';

  @override
  String get packageMigrationProjectFiles =>
      '项目 (/root/projects)、.ssh、.gitconfig 和 .gemini';

  @override
  String get packageMigrationIdeSettings => 'IDE 设置和打开工作区文件夹';

  @override
  String get systemCleanerTitle => '清除系统垃圾';

  @override
  String get systemCleanerSubtitle => 'Gradle、Dart、npm 和 APT 缓存以及临时文件';

  @override
  String get systemCleanAction => '干净的';

  @override
  String get systemCleanerDialogTitle => '系统清理';

  @override
  String get systemCleanerScanProgress => '扫描缓存和临时文件...';

  @override
  String systemCleanerScanError(String error) {
    return '扫描失败：$error';
  }

  @override
  String systemCleanerFreedSpace(String size) {
    return '释放$size';
  }

  @override
  String systemCleanerDeleteSelected(String size) {
    return '删除（$size）';
  }

  @override
  String get systemCleanerNothingSelected => '没有什么可删除的';

  @override
  String get packageCliAgentsSubtitle =>
      '自主终端代理：Antigravity CLI、Claude Code 和 DeepSeek Harness';

  @override
  String get packageCheckingOfficialCliUpdates => '正在检查官方 CLI 代理更新...';

  @override
  String get packageCliChecking => '检查…';

  @override
  String get packageCliUpdates => '更新';

  @override
  String packageCliUpdateAvailable(String version) {
    return '版本 v$version 可用。点击即可更新。';
  }

  @override
  String get packageCliUpdate => '更新';

  @override
  String get packageCliUpToDate => '已是最新';

  @override
  String packageCliUpdateToVersion(String version) {
    return '更新至 v$version';
  }

  @override
  String get packageImageBadge => '在图像中';

  @override
  String get packageDetailsAction => '细节';

  @override
  String packageMegabytesFormat(String size) {
    return '$size MB';
  }

  @override
  String packageKilobytesFormat(String size) {
    return '$size KB';
  }

  @override
  String get packageCliAgentsTitle => '开发 CLI 代理';

  @override
  String get packageInstallStopped => '安装被用户取消。';

  @override
  String get uiKeyboard62384 => '键盘';

  @override
  String get uiMoreCommandsPanelSettings8759b => '更多命令和面板设置';

  @override
  String get uiConfigureButtons9a374 => '配置按钮';

  @override
  String get uiAddTerminalButton47a06 => '添加终端按钮';

  @override
  String get uiButtonLabel0195c => '按钮标签';

  @override
  String get uiCommand2e689 => '命令';

  @override
  String get uiCanceldc4f0 => '取消';

  @override
  String get uiAdd9f176 => '添加';

  @override
  String get uiTerminalActionBarSetup17a1f => '终端操作栏设置';

  @override
  String get uiResetDefaults665e5 => '重置默认值';

  @override
  String get uiShowMoreGridButtona2edf => '显示“更多”（网格）按钮';

  @override
  String get uiSingleRowCompactMode92ca3 => '单排紧凑模式';

  @override
  String get uiSingleHorizontalScrollStrip5e672 => '单水平滚动条';

  @override
  String get uiAddCustomCommandScript6db3f => '添加自定义命令/脚本';

  @override
  String get uiKeysListToggleVisibilityDeleteabd7a => '键列表（切换可见性/删除）：';

  @override
  String get uiDelete1da4c => '删除';

  @override
  String get uiTabAutocomplete12f43 => '选项卡/自动完成';

  @override
  String get uiToggleCtrl33dbb => '切换 Ctrl';

  @override
  String get uiToggleAltc76a1 => '切换 Alt';

  @override
  String get uiEnterConfirm5ac42 => '输入/确认';

  @override
  String get uiInterruptProcessCtrlC56fb7 => '中断进程（Ctrl+C）';

  @override
  String get uiToolsAiHubb6905 => '工具和人工智能中心';

  @override
  String get uiInsertFilePathf0308 => '插入文件路径';

  @override
  String get uiPasteFromClipboard2b29e => '从剪贴板粘贴';

  @override
  String get uiLeft89404 => '左边';

  @override
  String get uiUpa7dd0 => '向上';

  @override
  String get uiDowna7bb5 => '向下';

  @override
  String get uiRightb91a5 => '正确的';

  @override
  String get uiToggleShift32db6 => '切换档位';

  @override
  String get uiKeyboardHoldToConfigureButtons8f18c => '键盘（按住可配置按钮）';

  @override
  String get uiAllCommandsShortcutsSymbolsb9ee8 => '所有命令、快捷键和符号';

  @override
  String get uiDeleteCharacterBackspaceDelete705cc => '删除字符（退格/删除）';

  @override
  String get uiUpCommandHistoryeb8c9 => '向上（命令历史记录）';

  @override
  String get uiEndOfLineEnd71bb5 => '行尾（结束）';

  @override
  String get uiToggleKeyboard18f57 => '切换键盘';

  @override
  String get uiSelectAll10b05 => '选择全部';

  @override
  String get uiCopyAll506de => '全部复制';

  @override
  String get uiTextSelectione6353 => '文本选择';

  @override
  String get uiClearCL03c75 => '清除 (C-L)';

  @override
  String get uiCZSuspendd0ad6 => 'C-Z（暂停）';

  @override
  String get uiCALineStartc4d32 => 'C-A（行开始）';

  @override
  String get uiCELineEnd324f3 => 'C-E（线路末端）';

  @override
  String get uiCUEraseLine3c811 => 'C-U（擦除线）';

  @override
  String get uiCWEraseWord685aa => 'C-W（删除字）';

  @override
  String get uiGitLogGraph84767 => 'git 日志（图表）';

  @override
  String get uiAdditionalKeysCommands1a7e8 => '附加按键和命令';

  @override
  String get uiConfigureTerminalKeysPluginsd5e7d => '配置终端键和插件';

  @override
  String get uiToggleMoreButtonAddCustomCommandsd8427 =>
      '切换“更多”按钮，添加自定义命令，管理插件密钥';

  @override
  String get uiNavigationSelectioned302 => '导航与选择';

  @override
  String get uiQuickCommandsf08e6 => '快速命令';

  @override
  String get uiSpecialSymbolsff833 => '特殊符号';

  @override
  String get uiSaveFiledbfef => '保存文件';

  @override
  String get uiSaveCurrentActiveFileChangesTod8990 => '将当前活动文件更改保存到磁盘';

  @override
  String get uiFormatDocument1a258 => '格式化文档';

  @override
  String get uiFormatCodeInTheCurrentActiveb5bb7 => '使用 LSP 设置当前活动文档中的代码格式';

  @override
  String get uiToggleWordWrap7d3fb => '切换自动换行';

  @override
  String get uiToggleLineWrappingInTheEditor56e99 => '在编辑器视口中切换换行';

  @override
  String get uiToggleLineNumbers5e54e => '切换行号';

  @override
  String get uiShowOrHideEditorLineNumbers4cb24 => '显示或隐藏编辑器行号列';

  @override
  String get uiToggleMinimap38a12 => '切换小地图';

  @override
  String get uiShowOrHideTheVisualEditor8467e => '显示或隐藏可视化编辑器代码图预览';

  @override
  String get uiToggleFormatOnSave7f677 => '保存时切换格式';

  @override
  String get uiAutomaticallyFormatFilesWheneverTheyAre74794 => '保存文件时自动格式化文件';

  @override
  String get uiRunProject29d45 => '运行项目';

  @override
  String get uiBuildAndRunTheCurrentFlutter2f5f7 => '构建并运行当前的 Flutter/Dart 项目';

  @override
  String get uiStopRunningProjecta1132 => '停止运行项目';

  @override
  String get uiStopTheCurrentlyRunningProjectProcess066a2 => '停止当前正在运行的项目进程';

  @override
  String get uiOpenSettingsb138c => '打开设置';

  @override
  String get uiGoToTheGlobalApplicationSettingsd5510 => '转到全局应用程序设置屏幕';

  @override
  String get uiShowTerminalPanel131cb => '显示终端面板';

  @override
  String get uiOpenTheBottomPanelWithThe2724a => '使用终端视图打开底部面板';

  @override
  String get uiCloseCurrentEditorTab12f57 => '关闭当前编辑器选项卡';

  @override
  String get uiCloseTheActiveFileAndTab26f3a => '关闭活动文件和选项卡面板';

  @override
  String get uiToggleThemeMode537f5 => '切换主题模式';

  @override
  String get uiSwitchBetweenLightAndDarkVisual03aec => '在浅色和深色视觉主题之间切换';

  @override
  String get uiFindAndReplace06715 => '查找和替换';

  @override
  String get uiOpenFindAndReplacePanelCtrl64b41 => '打开查找和替换面板（Ctrl+H）';

  @override
  String get uiFindInFile1eeed => '在文件中查找';

  @override
  String get uiOpenFindPanelCtrlF7e5fe => '打开查找面板（Ctrl+F）';

  @override
  String get uiCutLine15cab => '切割线';

  @override
  String get uiCutTheCurrentLine334fa => '剪切当前行';

  @override
  String get uiDuplicateLineaa8ff => '重复行';

  @override
  String get uiDuplicateTheCurrentLineBelowd1f09 => '复制下面的当前行';

  @override
  String get uiDeleteLine7f02d => '删除行';

  @override
  String get uiDeleteTheCurrentLinef4b3a => '删除当前行';

  @override
  String get uiMoveLineUpc6ad9 => '向上移动队列';

  @override
  String get uiMoveTheCurrentLineUpceaab => '将当前行上移';

  @override
  String get uiMoveLineDown01fee => '下移线';

  @override
  String get uiMoveTheCurrentLineDownd3235 => '将当前行下移';

  @override
  String get uiSelectAll4a529 => '选择全部';

  @override
  String get uiSelectAllTextInFileaa7c5 => '选择文件中的所有文本';

  @override
  String get uiMultiCursorAllOccurrences883f5 => '多光标：所有出现的情况';

  @override
  String get uiAddCursorToAllOccurrencesOf9f787 => '将光标添加到所选文本的所有出现处';

  @override
  String get uiFoldAll650bc => '全部折叠';

  @override
  String get uiFoldAllCodeBlocksInFile82e26 => '折叠文件中的所有代码块';

  @override
  String get uiUnfoldAllfc26c => '全部展开';

  @override
  String get uiUnfoldAllFoldedCodeBlocks6a4c5 => '展开所有折叠的代码块';

  @override
  String get uiRunTests052c8 => '运行测试';

  @override
  String get uiRunTestsForTheCurrentProjectefe70 => '为当前项目运行测试';

  @override
  String get uiClearTerminal9f2c2 => '清除终端';

  @override
  String get uiClearTerminalOutput33d3e => '清除终端输出';

  @override
  String get uiTogglePanele75e6 => '切换面板';

  @override
  String get uiHideShowBottomPanel99368 => '隐藏/显示底部面板';

  @override
  String get uiShowProblems5f204 => '显示问题';

  @override
  String get uiOpenProblemsPanelErrorsAndWarningse89fc => '打开问题面板（错误和警告）';

  @override
  String get uiTypeACommandc4b0f => '输入命令...';

  @override
  String get uiCommandsafff5 => '命令';

  @override
  String get uiCopyPath9ffa1 => '复制路径';

  @override
  String get uiShareFile54019 => '共享文件';

  @override
  String get uiAddTerminalKey0d160 => '添加终端密钥';

  @override
  String get uiKeyLabelEGGitRun9cda2 => '键标签（例如 Git、Run）';

  @override
  String get uiCommandOrSymbolc316d => '命令或符号';

  @override
  String get uiRow9f8a4 => '排：';

  @override
  String get uiRow105c7e => '第 1 行';

  @override
  String get uiRow27982b => '第 2 行';

  @override
  String get uiUiKeypadCustomizer6655b => 'UI 和键盘定制器';

  @override
  String get uiResetDefaults384cd => '重置默认值';

  @override
  String get uiSave0d1a0 => '节省';

  @override
  String get uiVirtualKeysc3b8c => '虚拟按键';

  @override
  String get uiTerminalTabsef0e0 => '终端选项卡';

  @override
  String get uiSidebar055e3 => '侧边栏';

  @override
  String get uiBottomNav94f09 => '底部导航';

  @override
  String get uiAiPromptJson4f27f => 'AI提示&JSON';

  @override
  String get uiLiveKeypadPreviewf1975 => '实时键盘预览：';

  @override
  String get uiButtonHeight2342f => '按钮高度';

  @override
  String get uiFontSize8ed0a => '字体大小';

  @override
  String get uiCompact1RowModebef73 => '紧凑 1 行模式';

  @override
  String get uiShowMoreGridButton281ad => '显示“更多”（网格）按钮';

  @override
  String get uiAddCustomKeyCommandb7ac6 => '添加自定义按键/命令';

  @override
  String get uiTerminal04873 => '终端';

  @override
  String get uiRun495ff => '跑步';

  @override
  String get uiBuildLogs62f5a => '构建日志';

  @override
  String get uiAppLogsAdb6bf9c => '应用程序日志和 ADB';

  @override
  String get uiProblemsa6e96 => '问题';

  @override
  String get uiDebugger320c7 => '调试器';

  @override
  String get uiScreenUsbeb3a8 => '屏幕和USB';

  @override
  String get uiExplorer13140 => '探险家';

  @override
  String get uiSearchc3592 => '搜索';

  @override
  String get uiStructure3acc1 => '结构';

  @override
  String get uiDiskAnalyzere7b49 => '磁盘分析仪';

  @override
  String get uiProblems475df => '问题';

  @override
  String get uiPreview2379f => '预览';

  @override
  String get uiPackages44da3 => '套餐';

  @override
  String get uiRun77b4f => '跑步';

  @override
  String get uiBuildApk81122 => '构建APK';

  @override
  String get uiLiveShare69662 => '实时分享';

  @override
  String get uiPlugins14dda => '插件';

  @override
  String get uiIdeLogsa8477 => 'IDE日志';

  @override
  String get uiShowMobileBottomNavigationd7bd8 => '显示移动底部导航';

  @override
  String get uiButtonFilesdabbe => '“文件”按钮';

  @override
  String get uiButtonEditora3327 => '“编辑器”按钮';

  @override
  String get uiButtonTerminale0a43 => '“终端”按钮';

  @override
  String get uiCopyPromptForAiAgentdc01b => '复制AI代理提示';

  @override
  String get uiSort3f40d => '种类';

  @override
  String get uiFullUiCustomizerTabsCodeForAi7289f => '🎨 完整的 UI 定制器、选项卡和 AI 代码';

  @override
  String get uiHideToLeaveMoreSpaceForCustom9fa67 => '隐藏以为自定义命令键留出更多空间';

  @override
  String get uiUiLayoutSavedToQuantumPluginsUic1bc3 =>
      'UI 布局已保存到 .quantum/plugins/ui_layout.json！';

  @override
  String get uiPromptAndJsonCopiedPasteIntoInf87e6 => '📋 提示并复制 JSON！粘贴到终端代理中。';

  @override
  String get uiLiveTweakUiExportLayoutForAi9b7b3 => '实时调整 AI 代理的 UI 和导出布局';

  @override
  String get uiReorderToggleKeysDragHandleToReorderc1c30 =>
      '重新排序和切换键（拖动手柄进行重新排序）：';

  @override
  String get uiTerminalPanelTabsToggleVisibilityDragTo20305 =>
      '终端面板选项卡（切换可见性并拖动以重新排序）：';

  @override
  String get uiSidebarActivityBarToggleVisibilityDragToa0a51 =>
      '侧边栏活动栏（切换可见性并拖动以重新排序）：';

  @override
  String get uiQuickSwitcherBarAtTheBottomOf700dd => '屏幕底部的快速切换栏';

  @override
  String get uiRunAnAgentAgyClaudeInThe65167 =>
      '在 QuantumIDE 终端中运行代理 (agy / Claude) 并要求它更改 UI — 它直接编辑 JSON 插件并实时更新！';

  @override
  String get uiCustomizeButtonsTabs4f9c2 => '自定义按钮和选项卡';

  @override
  String uiAgentLayoutPrompt(String json) {
    return '# 终端内 AI 代理（agy / Antigravity）说明：\n将以下 JSON UI 布局配置保存到：\n`.quantum/plugins/ui_layout.json`\n（或到 `/root/.quantum/plugins/ui_layout.json`）\nQZLINEBREAK QuantumIDE 将立即实时应用布局！\nQZLINEBREAK ```json\n$json\n``` QZLINEBREAK';
  }

  @override
  String uiLayoutKeyHeightFont(String height, String font) {
    return '高度：${height}px | 字体：${font}px';
  }

  @override
  String uiActiveKeysCount(int count) {
    return '$count 个激活的按键';
  }

  @override
  String get scrBackToQuantumide799b18 => '返回 QuantumIDE';

  @override
  String get scrBranchConversation681a60 => '分行谈话';

  @override
  String get scrViewAgentRun2ffcd0 => '查看代理运行';

  @override
  String get scrOpenSidebar24d219 => '打开侧边栏';

  @override
  String get scrNewChat364e70 => '新聊天';

  @override
  String get scrListeningSpeakYourMessage9f5f5f => '🎙️ 聆听...说出您的信息';

  @override
  String get scrAttachFiles137135 => '附加文件';

  @override
  String get scrSearchChats9ad51d => '搜索聊天记录';

  @override
  String get scrRenameChat3c1a5c => '重命名聊天';

  @override
  String get scrChatTitleebf6ab => '聊天标题';

  @override
  String get scrTableMarkdownCopiedToClipboardab1079 => '表降价已复制到剪贴板';

  @override
  String get scrTableCopiedAsCsvExcelFormat5b8991 => '表格复制为 CSV（Excel 格式）';

  @override
  String get scrShareImageeed2ce => '分享图片';

  @override
  String get scrSaveImage26b59e => '保存图像';

  @override
  String get scrExpandTable2bc101 => '展开表格';

  @override
  String get scrCopyTableff4bcd => '复制表';

  @override
  String get scrSearchWithinTable32a106 => '在表内搜索...';

  @override
  String get scrEditMessage96116a => '编辑留言';

  @override
  String get scrMessageCopiedToClipboard06eaef => '消息已复制到剪贴板';

  @override
  String get scrCopyResponse462164 => '复制回复';

  @override
  String get scrParametersCopied1560cd => '复制参数';

  @override
  String get scrOutputCopied4f221e => '输出已复制';

  @override
  String get scrEditResend7e7f2d => '编辑并重新发送';

  @override
  String get scrImageDeletedSuccessfullyddd079 => '图片删除成功';

  @override
  String get scrRefreshGallery876b9a => '刷新图库';

  @override
  String get scrQrPreviewbb98ca => '二维码预览';

  @override
  String get scrReloadPage6e41ee => '重新加载页面';

  @override
  String get scrMobileLivePreviewQre25d8e => '移动实时预览 (QR)';

  @override
  String get scrOpenInBrowser56c8f9 => '在浏览器中打开';

  @override
  String get scrNoFileSelectedf76f1c => '未选择文件';

  @override
  String get scrCopiedUrlToClipboard12c5db => '已将 URL 复制到剪贴板';

  @override
  String get scrNetworkAdapter79a3f5 => '网络适​​配器';

  @override
  String get scrCopyUrl1ad646 => '复制网址';

  @override
  String get scrNoFilesOpenToPreview231b60 => '没有文件可打开预览';

  @override
  String get scrLivePreviewa62da9 => '实时预览';

  @override
  String get scrDeviceSimulatorIphoneGalaxyIpada43ef6 =>
      '设备模拟器（iPhone、Galaxy、iPad）';

  @override
  String get scrGhpXxxxxxxxxxxxGithubPatXxxx888987 =>
      'ghp_xxxxxxxxxxxx / github_pat_xxxx';

  @override
  String get scrOpenrouterApiKeySkOrV14cb859 =>
      'OpenRouter API 密钥（sk-or-v1-...）';

  @override
  String get scrGoogleGeminiApiKey8b5435 => '谷歌双子座 API 密钥';

  @override
  String get scrDeepseekApiKeyce51a0 => 'DeepSeek API 密钥';

  @override
  String get scrOpenaiApiKeyed0504 => 'OpenAI API 密钥';

  @override
  String get scrAnthropicClaudeApiKeye0b9b6 => '人类克劳德 API 密钥';

  @override
  String get scrGroqApiKey1edb3d => 'Groq API 密钥';

  @override
  String get scrXaiGrokApiKey055efa => 'xAI (Grok) API 密钥';

  @override
  String get scrMistralApiKey81c3ad => '米斯特拉尔 API 密钥';

  @override
  String get scrTabAutocompletef85f02 => '选项卡/自动完成';

  @override
  String get scrHoldCtrl0c459a => '按住Ctrl键';

  @override
  String get scrHoldAlt9544e9 => '按住 Alt';

  @override
  String get scrHoldShift2f4dec => '按住Shift键';

  @override
  String get scrEnterConfirma7e58b => '输入/确认';

  @override
  String get scrPasteFromClipboard361c71 => '从剪贴板粘贴';

  @override
  String get scrInterruptProcessCtrlC046af5 => '中断进程（Ctrl+C）';

  @override
  String get scrUpHistory76d36e => '向上（历史）';

  @override
  String get scrSearchLogs1b1751 => '搜索日志...';

  @override
  String get scrNewTaskCronJob2ce82a => '新任务/Cron 作业';

  @override
  String get scrRecurringDailyCronJob06610e => '每日重复的 Cron 作业';

  @override
  String get scrAddTask44e578 => '添加任务';

  @override
  String get scrNoActiveTasksOrReminders9e9616 => '没有活动任务或提醒';

  @override
  String get scrTaskTitleEGDrinkWaterbc0391 => '任务标题（例如喝水）';

  @override
  String get scrPromptInstructionEGRemindMe42bd2d => '提示/指示（例如提醒我喝水）';

  @override
  String get scrTelegramBridgeConfiguredc1f885 => '电报桥已配置！';

  @override
  String get scrBotTokenFromBotfather7028e0 => '机器人令牌（来自@BotFather）';

  @override
  String get scrAllowedChatIdOptionalFilter79d0a1 => '允许的聊天 ID（可选过滤器）';

  @override
  String get scrLeaveBlankToAllowAnyChat92a58a =>
      '留空以允许任何聊天，或限制为您的 Telegram ID。';

  @override
  String get scrMcpMarketplace3cd9c7 => 'MCP 市场';

  @override
  String get scrReconnectAllc27d36 => '重新连接所有';

  @override
  String get scrStorageAccessFrameworkSaf50ac11 => '存储访问框架 (SAF)';

  @override
  String get scrAgentMemoryRecall2bfa1b => '特工记忆与回忆';

  @override
  String get scrEnableLongTermRagMemoryStore73f349 => '启用长期 RAG 内存存储';

  @override
  String get scr2Threadsf113dd => '2 线程';

  @override
  String get scr4Threadsa924fa => '4 线程';

  @override
  String get scr6Threadsf8fb37 => '6 线程';

  @override
  String get scr8Threads5795d5 => '8 线程';

  @override
  String get scrCpu0aa1cde => '中央处理器 (0)';

  @override
  String get scr8Layers4c8ecb => '8层';

  @override
  String get scr16Layers09879c => '16层';

  @override
  String get scr24Layers3619b2 => '24层';

  @override
  String get scr32Layers81c43f => '32层';

  @override
  String get scr10Fast09026f => '10（快速）';

  @override
  String get scr20Balancedb48e84 => '20（平衡）';

  @override
  String get scr30High257fd3 => '30（高）';

  @override
  String get scr50Ultra377fcc => '50（超）';

  @override
  String get scr11Squarefb20a9 => '1:1 方形';

  @override
  String get scr169Landscapecbee15 => '16:9 风景';

  @override
  String get scr916Portrait9942b6 => '9:16 肖像';

  @override
  String get scrEulerA1c4180 => '欧拉A';

  @override
  String get scrDpm2m9fb4d2 => 'DPM++ 2M';

  @override
  String get scrImportGgufModel49311e => '导入 GGUF/模型';

  @override
  String get scrPersonaName4a8baf => '角色名称';

  @override
  String get scrEGPythonExpert4fca29 => '例如Python专家';

  @override
  String get scrSystemPromptInstructions6f7595 => '系统提示说明';

  @override
  String get scrYouAreAnExpertPythonEngineerc7c260 =>
      '你是一位专业的 Python 工程师......';

  @override
  String get scrWipeAllAppDataa3403e => '擦除所有应用程序数据？';

  @override
  String get scrWipeEverything68c59b => '擦拭一切';

  @override
  String get scrAllChatHistoryWipedCleanly0d53ed => '所有聊天记录都被清除干净。';

  @override
  String get scrVersion100Build19ef9ff => '版本 1.0.0（构建 1）';

  @override
  String get scrWipeAllLocalData4d16fb => '擦除所有本地数据';

  @override
  String get scrHermesMemoryUpdatedSuccessfully843899 => 'Hermes内存更新成功！';

  @override
  String get scrResetEvolutionMemory3ece62 => '重置进化记忆？';

  @override
  String get scrMemoryResetToCleanDefaults07ce20 => '内存重置为干净的默认值。';

  @override
  String get scrResetMemoryToDefaultsf56fd0 => '将内存重置为默认值';

  @override
  String get scrSystemPersonas7d1565 => '系统角色';

  @override
  String get scrMakeDefault99e945 => '设为默认';

  @override
  String get scrGenerationParametersSaved461ab5 => '生成参数已保存！';

  @override
  String get scrGlobalSystemPromptOptionalbe8e4d => '全局系统提示（可选）';

  @override
  String get scrDefaultGlobalInstructionsPrependedToAll00ce2d =>
      '默认全局指令添加到所有聊天中...';

  @override
  String get scrMakeDefaultProvideraed357 => '设为默认提供商';

  @override
  String get scrProviderTyped67c82 => '提供商类型';

  @override
  String get scrDisplayName8d6b34 => '显示名称';

  @override
  String get scrBaseUrl1dbd61 => '基本网址';

  @override
  String get scrModelNameId66e1ea => '型号名称/ID';

  @override
  String get scrEGGpt4oOpencodeZenbf7902 => '例如gpt-4o、opencode-zen';

  @override
  String get scrAutoExtractedAccessTokenFromCallback773cab =>
      '✨ 从回调 URL 自动提取访问令牌！';

  @override
  String get scrFastmcpCalcfa794d => 'FastMCP 计算';

  @override
  String get scrPcToolsSse983c70 => '电脑工具（SSE）';

  @override
  String get scrNotionMcpfddf9b => '概念MCP';

  @override
  String get scrGithubMcp8d959f => 'GitHub MCP';

  @override
  String get scrLinearMcp548d2e => '线性MCP';

  @override
  String get scrLocalMemory1c25a1 => '本地内存';

  @override
  String get scrServerNameOptional44927d => '服务器名称（可选）';

  @override
  String get scrEGLinearMcpNotionMcp27e6f7 => '例如线性 MCP / 概念 MCP / GitHub MCP';

  @override
  String get scrServerUrl1d5d1e => '服务器地址';

  @override
  String get scrHeaderKeyName981a3b => '标题键名称';

  @override
  String get scrEGXApiKeyNotion114800 => '例如X-API-密钥，概念版本';

  @override
  String get scrPasteTokene4e79a => '粘贴令牌';

  @override
  String get scrOauthAuthorizationUrlPortal502dee => 'OAuth 授权 URL/门户';

  @override
  String get scrAccessTokenOrRedirectCallbackUrl27da2d => '访问令牌或重定向回调 URL';

  @override
  String get scrPasteAutoExtractToken52b272 => '粘贴和自动提取令牌';

  @override
  String get scrToggleMcpServers51b281 => '切换 MCP 服务器';

  @override
  String get scrOpenInEditore7f612 => '在编辑器中打开';

  @override
  String get scrFileDoesNotExist45372e => '文件不存在';

  @override
  String get scrExtractZipe03f9b => '提取邮政编码';

  @override
  String get scrCompressToZiped33ff => '压缩为 ZIP';

  @override
  String get scrClosePreviewed326d => '关闭预览';

  @override
  String get scrSortFiles0251b8 => '对文件进行排序';

  @override
  String get scrSearchInFolder463d56 => '在文件夹中搜索...';

  @override
  String get scrScanProject997f01 => '扫描项目';

  @override
  String get scrPreviousMatch2504a1 => '上一场比赛';

  @override
  String get scrNextMatch7b9643 => '下一场比赛';

  @override
  String get scrToggleReplacebcfb9c => '切换替换';

  @override
  String get scrReplaceCurrentae13d7 => '替换当前';

  @override
  String get scrReplaceAll9bc1c6 => '全部替换';

  @override
  String get scrOpenAtLeast2FilesTo71f9ee => '至少打开 2 个文件才能使用拆分视图';

  @override
  String get scrForcePush87477f => '强力推';

  @override
  String get scrOpenASqliteDatabase26ac1f => '打开 SQLite 数据库';

  @override
  String get scrBrowseFiles91b808 => '浏览文件';

  @override
  String get scrSelectFromTableName9c24ea => 'SELECT * FROM 表名';

  @override
  String get scrRegularExpression469415 => '正则表达式';

  @override
  String get scrICaseInsensitive618b07 => 'i（不区分大小写）';

  @override
  String get scrMMultiLine4c31cd => 'm（多线）';

  @override
  String get scrSDotAll6c8dc6 => 's（点全）';

  @override
  String get scrTestStringa5103f => '测试串';

  @override
  String get scrEnterRegexPattern4f16a7 => '输入正则表达式模式...';

  @override
  String get scrEnterTestStringcc7e1a => '输入测试字符串...';

  @override
  String get scrEnterTextf211cc => '输入文字...';

  @override
  String get scrRetrySetupbdcb0f => '重试设置';

  @override
  String get scrCopiedToClipboard0e7383 => '已复制到剪贴板';

  @override
  String get scrSendRequest590b37 => '发送请求';

  @override
  String get scrRequestBodyJsonf8d74a => '请求正文 (JSON)';

  @override
  String get scrCopyResponsefab0fa => '复制回复';

  @override
  String get scrCodeCopiedToClipboard7b46fa => '代码已复制到剪贴板';

  @override
  String get scrAuto30278b => '刷新页面';

  @override
  String get scrAutoef590d => '通过 URL 克隆';

  @override
  String get scrAutob3fd71 => '在浏览器中创建令牌（1次点击）';

  @override
  String get scrAutoa3cf8d => '使用链接克隆公共存储库';

  @override
  String get scrAuto90edc1 => '克隆到 URL/owner/repo';

  @override
  String get scrAuto9da8b4 => '完整下载';

  @override
  String get scrAuto8051f2 => '搜索存储库或粘贴 URL...';

  @override
  String get scrAuto9b55d0 => '分支（可选，例如主分支）';

  @override
  String get scrAutocb2447 => '从剪贴板粘贴';

  @override
  String get scrAutoaf4603 => '检查包更新';

  @override
  String get scrAuto22b8b5 => '更新包';

  @override
  String get scrAuto35b97b => '创建一个插件';

  @override
  String get scrAutobd829e => '编辑代码';

  @override
  String get scrAuto3aac83 => '删除插件？';

  @override
  String get scrAuto6331bf => '删除插件';

  @override
  String get scrAuto5f6218 => '插件名称';

  @override
  String get scrAutocf8a38 => 'Markdown 已复制到剪贴板';

  @override
  String get scrAutof5f69b => '打开编辑器';

  @override
  String get scrAutoedd9ba => '复制 Markdown';

  @override
  String get scrAuto780f33 => '复制错误文本';

  @override
  String get scrAuto7f8ef7 => '已复制条目';

  @override
  String get scrAuto042814 => '后台内存已清除';

  @override
  String get scrAuto86485c => '日志复制到缓冲区';

  @override
  String get scrAutoa51b48 => '按日志搜索...';

  @override
  String get scrAutoe0dd3d => '十六进制复制';

  @override
  String get scrAuto8341cd => '插入十六进制';

  @override
  String get scrAuto051263 => '插入颜色()';

  @override
  String get scrAutob9a1cb => '复制十六进制';

  @override
  String get scrAuto1d8f49 => '提交 SHA 已被复制！';

  @override
  String get scrAutof671df => '文件的差异和变化：';

  @override
  String get scrAutocee413 => 'Git Graph（所有分支）';

  @override
  String get scrAuto181337 => '未找到提交';

  @override
  String get scrAuto10a0b9 => '复制SHA';

  @override
  String get scrAuto6c9b40 => '更新 Git 树';

  @override
  String get scrAuto80a8ba => '按消息、作者、SHA 或主题搜索...';

  @override
  String get scrAuto198429 => '更新数据';

  @override
  String get apkBuildTab => 'APK 构建';

  @override
  String get apkBuildSetTitle => 'Flutter APK 构建工具集';

  @override
  String get apkBuildSetSubtitle => '仅包含在此设备上构建发布版 APK 所需的工具。';

  @override
  String get apkBuildCheckAction => '检查工具集';

  @override
  String get apkBuildAllReady => '所有构建工具均已安装。';

  @override
  String apkBuildMissingCount(int count) {
    return '$count 个工具缺失';
  }

  @override
  String get apkBuildInstallAndCheck => '安装并检查';

  @override
  String get apkBuildLogToggle => '显示完整构建日志';
}
