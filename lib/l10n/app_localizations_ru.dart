// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'QuantumIDE';

  @override
  String get explorer => 'Проводник';

  @override
  String get newFile => 'Новый файл';

  @override
  String get newFolder => 'Новая папка';

  @override
  String get refresh => 'Обновить';

  @override
  String get rename => 'Переименовать';

  @override
  String get delete => 'Удалить';

  @override
  String get cancel => 'Отмена';

  @override
  String get save => 'Сохранить';

  @override
  String get create => 'Создать';

  @override
  String get projectNotOpened => 'Проект не открыт';

  @override
  String get selectFileToStart =>
      'Выберите файл в проводнике, чтобы начать работу';

  @override
  String get openExplorer => 'Открыть проводник';

  @override
  String get confirmDelete => 'Подтвердите удаление';

  @override
  String areYouSureDelete(String name) {
    return 'Вы уверены, что хотите удалить $name?';
  }

  @override
  String get terminal => 'Терминал';

  @override
  String get run => 'Запуск';

  @override
  String get build => 'Сборка';

  @override
  String get aiAgent => 'AI Агент';

  @override
  String get servers => 'Серверы';

  @override
  String get buildLogs => 'Логи сборки';

  @override
  String get appLogs => 'Логи приложения';

  @override
  String get copy => 'Копировать';

  @override
  String get stop => 'Стоп';

  @override
  String get hotReload => 'Горячая перезагрузка';

  @override
  String get clear => 'Очистить';

  @override
  String get runProject => 'Запустить проект';

  @override
  String get pubGet => 'Паб Get';

  @override
  String get setupSdk => 'Настроить SDK';

  @override
  String get clean => 'Очистить';

  @override
  String get buildApk => 'Собрать APK';

  @override
  String get welcomeMessage => 'Добро пожаловать в премиум-среду.';

  @override
  String get typeRunToStart => 'Введите run для запуска вашего проекта.';

  @override
  String get settings => 'Настройки';

  @override
  String get interfaceAndLocalization => 'Интерфейс и локализация';

  @override
  String get language => 'Язык';

  @override
  String get theme => 'Тема оформления';

  @override
  String get darkTheme => 'Тёмная тема';

  @override
  String get lightTheme => 'Светлая тема';

  @override
  String get colorPalette => 'Цветовая палитра';

  @override
  String get customColor => 'Пользовательский цвет';

  @override
  String get accentColor => 'Акцентный цвет';

  @override
  String get projectIcon => 'Иконка проекта';

  @override
  String get defaultAccent => 'По умолчанию';

  @override
  String get codeEditor => 'Редактор кода';

  @override
  String get editorFontSize => 'Размер шрифта';

  @override
  String get autoCompletion => 'Автодополнение';

  @override
  String get showCodeHints => 'Показывать подсказки кода';

  @override
  String get aiAutoCompletion => 'AI-автодополнение';

  @override
  String get geminiCodeGeneration => 'Генерация кода от Gemini';

  @override
  String get wordWrap => 'Перенос строк';

  @override
  String get wordWrapDescription => 'Word wrap в редакторе';

  @override
  String get lineNumbers => 'Номера строк';

  @override
  String get showLineNumbers => 'Показывать нумерацию';

  @override
  String get minimap => 'Миникарта';

  @override
  String get showMinimap => 'Minimap в редакторе';

  @override
  String get autoSave => 'Автосохранение';

  @override
  String get autoSaveDescription => 'Сохранять через 2 сек';

  @override
  String get terminalFontSize => 'Размер шрифта терминала';

  @override
  String get terminalTheme => 'Тема терминала';

  @override
  String get toolsAndAi => 'Инструменты и AI';

  @override
  String get aiProviders => 'AI Провайдеры';

  @override
  String get aiProvidersSubtitle => 'Gemini, OpenAI, Ollama и др.';

  @override
  String get ubuntuPackages => 'Пакеты Ubuntu';

  @override
  String get manageCliTools => 'Управление CLI утилитами';

  @override
  String get hosts => 'Серверы';

  @override
  String get localRemoteHosts => 'Локальные/удалённые хосты';

  @override
  String get system => 'Система';

  @override
  String get showHiddenFiles => 'Скрытые файлы';

  @override
  String get showHiddenFilesDescription => 'Показывать .* файлы';

  @override
  String get vibration => 'Вибрация';

  @override
  String get hapticFeedback => 'Haptic Feedback';

  @override
  String get aboutApp => 'О приложении';

  @override
  String get aboutAppSubtitle => 'Quantum IDE v1.0.0';

  @override
  String get selectPalette => 'Выберите палитру';

  @override
  String get close => 'Закрыть';

  @override
  String get resetToDefault => 'СБРОСИТЬ ПО УМОЛЧАНИЮ';

  @override
  String get aboutDialogContent =>
      'Мобильная IDE с поддержкой AI, созданная на Flutter.\n© 2026 Quantum IDE';

  @override
  String get ubuntuDarkPurple => 'Ubuntu Темно-фиолетовый';

  @override
  String get pureDark => 'Чистая тьма';

  @override
  String get searchProjects => 'Поиск проектов...';

  @override
  String get open => 'Открыть';

  @override
  String get market => 'Маркет';

  @override
  String projectsHeader(int count) {
    return 'Проекты ($count)';
  }

  @override
  String get noProjects => 'Нет проектов';

  @override
  String get nothingFound => 'Ничего не найдено';

  @override
  String get createFirstProject => 'Создать первый проект';

  @override
  String get projectActions => 'Действия над проектом';

  @override
  String get fixAndroidBuild => 'Исправить сборку (AGP + compileSdk)';

  @override
  String get patchAndroidBuildDescription =>
      'Патч android-36 / AGP 8.7.3 / compileSdk 35';

  @override
  String get buildApkDescription => 'flutter build apk --debug';

  @override
  String apkBuildFixed(String name) {
    return '✅ Android build файлы исправлены для «$name»';
  }

  @override
  String confirmDeleteTitle(String name) {
    return 'Подтвердите удаление';
  }

  @override
  String get confirmDeleteMessage =>
      'Удалить только из списка или вместе с файлами?';

  @override
  String get deleteFromListOnly => 'Из списка';

  @override
  String get deleteFromDisk => 'С диска';

  @override
  String get projectSettings => 'Настройки проекта';

  @override
  String get createProject => 'Создать проект';

  @override
  String get projectName => 'Название проекта';

  @override
  String get projectType => 'ТИП ПРОЕКТА';

  @override
  String get androidCompileSdkVersion => 'ВЕРСИЯ ANDROID compileSdk';

  @override
  String get defaultSdkVersion => 'По умолчанию: 35';

  @override
  String get targetPlatforms => 'ЦЕЛЕВЫЕ УСТРОЙСТВА / ПЛАТФОРМЫ';

  @override
  String get saveAction => 'Сохранить';

  @override
  String get code => 'Код';

  @override
  String get preview => 'Предпросмотр';

  @override
  String get fastCommands => 'БЫСТРЫЕ КОМАНДЫ';

  @override
  String get serverAddress => 'Адрес сервера';

  @override
  String copied(String value) {
    return 'Скопировано: $value';
  }

  @override
  String get stopServer => 'Остановить';

  @override
  String get command => 'КОМАНДА';

  @override
  String get serverStarted => 'Сервер запущен';

  @override
  String get openAddressInBrowser => 'Откройте этот адрес в браузере Android';

  @override
  String get copyUrl => 'Копировать URL';

  @override
  String get openProjectToSeeCommands =>
      'Откройте проект чтобы увидеть команды запуска';

  @override
  String get running => 'Выполняется...';

  @override
  String get chat => 'Чат';

  @override
  String get agents => 'Агенты';

  @override
  String askAiHint(String provider) {
    return 'Спросить $provider...';
  }

  @override
  String get selectModel => 'Выберите модель';

  @override
  String get clearHistory => 'Очистить историю';

  @override
  String get askAboutCode => 'Задайте вопрос по коду';

  @override
  String get you => 'Вы';

  @override
  String workingOnFile(String file, String code, String question) {
    return 'Я работаю над файлом: $file. \nВот его содержимое:\n```\n$code\n```\n\nМой вопрос: $question';
  }

  @override
  String get aiAskDialogTitle => 'Запрос к AI Агенту';

  @override
  String aiAskFolder(String name) {
    return 'Папка: $name';
  }

  @override
  String aiAskFile(String name) {
    return 'Файл: $name';
  }

  @override
  String get aiAskFolderHint =>
      'Опишите задачу (например: \"создай контроллер\", \"добавь модель данных\"...) ';

  @override
  String get aiAskFileHint =>
      'Что нужно сделать? (например: \"добавь валидацию email\", \"оптимизируй метод\"...) ';

  @override
  String get decline => 'Отклонить';

  @override
  String get apply => 'Применить';

  @override
  String get showChanges => 'Показать изменения';

  @override
  String changesInFile(String name) {
    return 'Изменения в $name';
  }

  @override
  String get noFilesFound => 'Файлы не найдены';

  @override
  String get retry => 'Повторить';

  @override
  String errorOccurred(String error) {
    return 'Ошибка: $error';
  }

  @override
  String get aiProvidersInfo =>
      'Добавьте API ключи для разных AI провайдеров. Для локальных моделей (Ollama/LM Studio) ключ не требуется.';

  @override
  String get activeProvider => 'Активный провайдер';

  @override
  String get requiresApiKeyLabel => 'Требует API ключ';

  @override
  String get localNoKey => 'Локальный — без ключа';

  @override
  String get activeCaps => 'АКТИВНА';

  @override
  String get apiKeyLabel => 'API Ключ';

  @override
  String get keySaved => 'Ключ сохранён';

  @override
  String get urlSaved => 'URL сохранён';

  @override
  String get serverUrlLabel => 'URL сервера';

  @override
  String get ollamaPhoneHint =>
      '💡 Для подключения с телефона используйте IP вашего компьютера (напр. http://192.168.1.10:11434)';

  @override
  String get modelLabel => 'МОДЕЛЬ';

  @override
  String get searching => 'Поиск...';

  @override
  String get findModels => 'Найти модели';

  @override
  String get searchModelHint => 'Поиск модели (qwen, gemini, free...)';

  @override
  String get customModelHint => 'Или введите название модели вручную...';

  @override
  String modelInstalled(String name) {
    return 'Модель установлена: $name';
  }

  @override
  String get modelsNotFound => 'Модели не найдены. Нажмите «Найти модели».';

  @override
  String get available => 'Доступна';

  @override
  String get quotaLimit => 'Лимит квоты / нагрузка';

  @override
  String get unavailable => 'Недоступна';

  @override
  String get availableCaps => 'ДОСТУПНА';

  @override
  String get activateProvider => 'Активировать провайдер';

  @override
  String providerActivated(String name) {
    return 'Провайдер $name активирован';
  }

  @override
  String get send => 'Отправить';

  @override
  String get acceptAll => 'Принять все';

  @override
  String get rejectAll => 'Отклонить все';

  @override
  String get projectAnalysis => 'Анализ проекта';

  @override
  String problemsFound(int count, int errors, int warnings) {
    return 'Проблем найдено: $count ($errors ошибок, $warnings предупреждений)';
  }

  @override
  String get fixWithAi => 'Исправить ИИ';

  @override
  String runningCommand(String command) {
    return 'ЗАПУСК КОМАНДЫ';
  }

  @override
  String applyingChange(String path) {
    return 'Применяю изменение: $path...';
  }

  @override
  String fileSuccessfullyWritten(String path) {
    return 'Файл $path успешно записан.';
  }

  @override
  String fileSuccessfullyDeleted(String path) {
    return 'Файл $path успешно удален.';
  }

  @override
  String commandExecutedResult(String command, String result) {
    return 'Команда \"$command\" выполнена. Результат:\n$result';
  }

  @override
  String commandSentToTerminal(String command) {
    return 'Команда \"$command\" отправлена в терминал.';
  }

  @override
  String unknownActionType(String type) {
    return 'Неизвестный тип действия: $type';
  }

  @override
  String failedToApplyAction(String error) {
    return 'Не удалось применить действие: $error';
  }

  @override
  String get noErrorsFound => 'Ошибок не обнаружено';

  @override
  String get noErrorsDescription =>
      'Анализатор кода проверил ваш проект. Проблем или предупреждений не найдено.';

  @override
  String get closeProject => 'Закрыть проект';

  @override
  String get closeProjectConfirm =>
      'Вы действительно хотите закрыть этот проект?';

  @override
  String get sortByName => 'По имени';

  @override
  String get sortBySize => 'По размеру';

  @override
  String get sortByDate => 'По дате';

  @override
  String get goToDefinition => 'Переход к определению';

  @override
  String get documentation => 'Документация';

  @override
  String get usages => 'Использования';

  @override
  String get cut => 'Вырезать';

  @override
  String get paste => 'Вставить';

  @override
  String get selectAll => 'Выбрать все';

  @override
  String get line => 'Строка';

  @override
  String get column => 'Колонка';

  @override
  String get info => 'Инфо';

  @override
  String get ok => 'ОК';

  @override
  String get problems => 'Ошибки';

  @override
  String get packages => 'Пакеты';

  @override
  String get tools => 'Инструменты';

  @override
  String get searchFiles => 'Поиск файлов...';

  @override
  String get imageLoadError => 'Ошибка загрузки изображения';

  @override
  String get unsaved => 'Не сохранено';

  @override
  String get saved => 'Сохранено';

  @override
  String lineCol(int line, int col) {
    return 'Стр $line, Кол $col';
  }

  @override
  String get noOpenFiles => 'Нет открытых файлов в редакторе';

  @override
  String get fileNotFoundOnDisk => 'Файл не найден на диске';

  @override
  String parsingError(String error) {
    return 'Ошибка парсинга: $error';
  }

  @override
  String get outlineEmptyOrUnsupported =>
      'Структура кода пуста или не поддерживается';

  @override
  String outlineHeader(String filename) {
    return 'Структура: $filename';
  }

  @override
  String get projectFolderNotFound => 'Папка проекта не найдена';

  @override
  String get rootFiles => '[Файлы в корне]';

  @override
  String scanningError(String error) {
    return 'Ошибка сканирования: $error';
  }

  @override
  String get deleteFileConfirmTitle => 'Удаление файла';

  @override
  String deleteFileConfirmMessage(String name, String size) {
    return 'Вы уверены, что хотите безвозвратно удалить файл:\n\n$name\nРазмер: $size?';
  }

  @override
  String get fileDeletedSuccess => 'Файл успешно удален';

  @override
  String deleteFileError(String error) {
    return 'Ошибка удаления: $error';
  }

  @override
  String get diskSpaceAnalysis => 'Анализ дискового пространства...';

  @override
  String get projectFolderEmpty => 'Папка проекта пуста';

  @override
  String get projectSize => 'Размер проекта:';

  @override
  String get folderDistribution => 'Распределение по папкам';

  @override
  String get topHeavyFiles => 'Топ-10 тяжелых файлов';

  @override
  String get noHeavyFiles => 'Нет тяжелых файлов';

  @override
  String get searchPlaceholder => 'Поиск по содержимому...';

  @override
  String get searchCaseSensitive => 'Учитывать регистр';

  @override
  String get searchWholeWord => 'Целое слово';

  @override
  String get searchRegex => 'Регулярные выражения';

  @override
  String get searchInvalidRegex => 'Некорректное регулярное выражение';

  @override
  String get searchNoMatches => 'Совпадений не найдено';

  @override
  String searchMatchesFound(int matches, int files) {
    return 'Найдено $matches совпадений в $files файлах';
  }

  @override
  String searchError(String error) {
    return 'Ошибка поиска: $error';
  }

  @override
  String get searchingInProgress => 'Идет поиск...';

  @override
  String get searchPrompt => 'Введите запрос для поиска';

  @override
  String get apkSigner => 'Подпись APK';

  @override
  String get createKeystore => 'Создать Keystore';

  @override
  String get stepSelectApk => 'Шаг 1: Выберите APK для подписи';

  @override
  String get selectApk => 'Выберите APK';

  @override
  String get selectCustomPath => 'Указать свой путь...';

  @override
  String get apkPathHint => 'Полный путь к APK файлу на устройстве';

  @override
  String get stepSelectKeystore => 'Шаг 2: Выберите ключ (Keystore)';

  @override
  String get selectKeystore => 'Выберите Keystore';

  @override
  String get keystorePathHint => 'Полный путь к файлу .jks/.keystore';

  @override
  String get stepSignSettings => 'Шаг 3: Настройки подписи';

  @override
  String get keystorePassword => 'Пароль Keystore';

  @override
  String get keyAlias => 'Key Alias (псевдоним)';

  @override
  String get keyAliasPassword => 'Пароль Key Alias';

  @override
  String get outputApkName => 'Имя выходного APK-файла';

  @override
  String get signApkButton => 'Подписать APK';

  @override
  String get install => 'Установить';

  @override
  String get refreshProjectFiles => 'Обновить список файлов проекта';

  @override
  String get newKeystoreParams => 'Параметры нового ключа (Keystore)';

  @override
  String get keystoreFilenameHint => 'Имя файла (например, release.jks)';

  @override
  String get storePasswordHint => 'Пароль хранилища (минимум 6 символов)';

  @override
  String get keyAliasHint => 'Алиас ключа (например, key)';

  @override
  String get developerInfoDn => 'Информация о разработчике (DN)';

  @override
  String get devNameCn => 'Имя и фамилия (CN)';

  @override
  String get devUnitOu => 'Отдел (OU)';

  @override
  String get devOrgO => 'Организация (O)';

  @override
  String get devCityL => 'Город (L)';

  @override
  String get devStateS => 'Штат/Область (S)';

  @override
  String get devCountryC => 'Код страны (C)';

  @override
  String get genKeystoreButton => 'Сгенерировать Keystore';

  @override
  String get logSignGen => 'ЛОГ ПОДПИСИ И ГЕНЕРАЦИИ';

  @override
  String get clearLog => 'Очистить лог';

  @override
  String get logPlaceholder =>
      'Здесь будет выведен лог выполнения операций подписи.';

  @override
  String signProjectScanError(String error) {
    return 'Ошибка сканирования проекта: $error';
  }

  @override
  String signKeystoreSelected(String path) {
    return 'Выбран файл через FilePicker: $path';
  }

  @override
  String signFilePickError(String error) {
    return 'Ошибка выбора файла: $error';
  }

  @override
  String get signNoOpenProject => 'Нет открытого проекта';

  @override
  String get signNoApkSelected => 'Не выбран исходный APK';

  @override
  String get signNoKeystoreSelected => 'Не выбран файл Keystore';

  @override
  String get signFillAllFields => 'Заполните все поля подписи';

  @override
  String signApkProgress(String apk) {
    return 'Подпись APK: $apk...';
  }

  @override
  String signKeyFile(String key, String alias) {
    return 'Файл ключа: $key (alias: $alias)';
  }

  @override
  String get signRunningApksigner => 'Запуск apksigner...';

  @override
  String get signVerifying => 'Верификация подписи...';

  @override
  String get signSuccess => 'APK успешно подписан и верифицирован!';

  @override
  String get signVerifyFailed =>
      'Подпись не верифицирована или произошла ошибка.';

  @override
  String signError(String error) {
    return 'Ошибка при подписи APK: $error';
  }

  @override
  String get genKeystoreFillFields => 'Заполните ключевые поля генерации';

  @override
  String genKeystoreProgress(String name) {
    return 'Генерация Keystore: $name...';
  }

  @override
  String genKeystoreSuccess(String name) {
    return 'Keystore успешно создан по пути: $name';
  }

  @override
  String get genKeystoreFailed => 'Не удалось создать файл Keystore.';

  @override
  String genKeystoreError(String error) {
    return 'Ошибка при генерации Keystore: $error';
  }

  @override
  String installApkProgress(String apk) {
    return 'Запуск установки APK: $apk';
  }

  @override
  String installApkResult(String msg) {
    return 'Результат установки: $msg';
  }

  @override
  String installApkNotFound(String path) {
    return 'Файл APK не найден: $path';
  }

  @override
  String installApkError(String error) {
    return 'Ошибка установки: $error';
  }

  @override
  String get glassmorphismEffects => 'Эффекты стекла (Glassmorphism)';

  @override
  String get glassOpacity => 'Прозрачность эффекта';

  @override
  String get backdropBlur => 'Размытие фона (Blur)';

  @override
  String get editorFontFamily => 'Шрифт редактора';

  @override
  String get fontLigatures => 'Лигатуры шрифта';

  @override
  String get fontLigaturesDescription =>
      'Включить лигатуры в коде (например, -> или !=)';

  @override
  String get selectFontFamily => 'Выберите шрифт';

  @override
  String get selectLanguage => 'Выберите язык';

  @override
  String get format => 'Форматировать';

  @override
  String get liveShare => 'Совместная разработка';

  @override
  String get hostSession => 'Создать сессию';

  @override
  String get joinSession => 'Подключиться к сессии';

  @override
  String get stopSession => 'Остановить сессию';

  @override
  String get disconnectSession => 'Отключиться';

  @override
  String get sessionActive => 'Сессия активна';

  @override
  String get hostingAt => 'Хостинг на:';

  @override
  String get connectedTo => 'Подключен к:';

  @override
  String get userName => 'Ваше имя';

  @override
  String get usersList => 'Участники';

  @override
  String get messagePlaceholder => 'Введите сообщение...';

  @override
  String get connectError => 'Ошибка подключения';

  @override
  String get invalidAddress => 'Неверный адрес';

  @override
  String get joinLink => 'IP-адрес сессии';

  @override
  String get localIps => 'Локальные IP:';

  @override
  String get wasmPlugins => 'Плагины WASM';

  @override
  String get installPlugin => 'Установить плагин (.wasm)';

  @override
  String get noPluginsInstalled => 'Нет установленных плагинов';

  @override
  String get pluginEnabled => 'Плагин включен';

  @override
  String get pluginDisabled => 'Плагин выключен';

  @override
  String get runWasmAction => 'Запустить WASM плагин';

  @override
  String get noActiveSelection => 'Текст не выбран. Применить ко всему файлу?';

  @override
  String get applyToSelection => 'Применить к выделению';

  @override
  String get applyToDocument => 'Применить к документу';

  @override
  String get logs => 'Логи';

  @override
  String get clearLogs => 'Очистить логи';

  @override
  String get deletePlugin => 'Удалить плагин';

  @override
  String get resetToDefaults => 'Сбросить настройки';

  @override
  String get welcomeTitle => 'Добро пожаловать!';

  @override
  String get welcomeSubtitle => 'Выберите проект для работы или создайте новый';

  @override
  String get lastActiveProject => 'Последний активный проект';

  @override
  String get runTooltip => 'Запустить';

  @override
  String get actionsTooltip => 'Действия';

  @override
  String get packagesTooltip => 'Пакеты';

  @override
  String get extensionsAndTools => 'Расширения & Инструменты';

  @override
  String get searchExtensionsHint => 'Поиск расширений...';

  @override
  String get searchPubdevHint =>
      'Поиск библиотек на pub.dev (например, dio)...';

  @override
  String get tabAll => 'Все';

  @override
  String get tabInstalled => 'Установленные';

  @override
  String get tabLanguagesAndAi => 'Языки и ИИ';

  @override
  String get tabTools => 'Инструменты';

  @override
  String get tabBuild => 'Сборка';

  @override
  String get tabSdkPlatforms => 'Платформы SDK';

  @override
  String get tabPubLibraries => 'Библиотеки Pub';

  @override
  String get readyToBuildApk => 'Готовы к сборке APK?';

  @override
  String get installAndroidSdkJava => 'Установите Android SDK & Java 17';

  @override
  String get sdkSetupDescription =>
      'Это настроит SDK, компиляторы, утилиты zipalign, apksigner, оптимизирует настройки сети Gradle и подготовит ваше окружение к компиляции проектов.';

  @override
  String get initializingDevEnvironment => 'Инициализация среды разработки...';

  @override
  String get viewAction => 'Посмотреть';

  @override
  String get startSdkSetup => 'Начать настройку окружения';

  @override
  String get buildIssues => 'Проблемы со сборкой?';

  @override
  String get restoreAndroidGradleEnv =>
      'Восстановление окружения Android & Gradle';

  @override
  String get wrenchFixDescription =>
      'Автоматически исправляет ошибки AAPT2 daemon, выставляет правильные разрешения для проектов, восстанавливает бинарник компилятора ресурсов и настраивает потоки Gradle.';

  @override
  String get runningWrenchFix => 'Запуск исправления окружения сборки...';

  @override
  String get startWrenchFix => 'Запустить исправление (Wrench Fix)';

  @override
  String get statusInstalledCaps => 'УСТАНОВЛЕНО';

  @override
  String get reinstallOrUpdateTooltip => 'Переустановить / Обновить';

  @override
  String updatingPackage(String name) {
    return 'Обновление $name...';
  }

  @override
  String installingPackage(String name) {
    return 'Установка $name...';
  }

  @override
  String get installAction => 'Установить';

  @override
  String get searchPubdevTitle => 'Поиск Flutter-библиотек';

  @override
  String get searchPubdevDescription =>
      'Введите название библиотеки (например: dio, bloc, riverpod) в поиск выше и нажмите Enter';

  @override
  String loadError(String error) {
    return 'Ошибка загрузки: $error';
  }

  @override
  String get addAction => 'Добавить';

  @override
  String get openProjectToInstallLibraries =>
      'Сначала откройте проект, чтобы добавлять библиотеки.';

  @override
  String installingLibrary(String name) {
    return 'Установка библиотеки $name...';
  }

  @override
  String importError(String error) {
    return 'Ошибка импорта: $error';
  }

  @override
  String get filesImportedSuccessfully => 'Файлы успешно импортированы';

  @override
  String get dragFilesHereToImport => 'Перетащите файлы сюда для импорта';

  @override
  String selectedCount(int count) {
    return 'Выбрано: $count';
  }

  @override
  String get selectAllTooltip => 'Выбрать все';

  @override
  String get copyTooltip => 'Копировать';

  @override
  String copiedCount(int count) {
    return 'Скопировано объектов: $count';
  }

  @override
  String get cutTooltip => 'Вырезать';

  @override
  String cutCount(int count) {
    return 'Вырезано объектов: $count';
  }

  @override
  String get zipTooltip => 'Сжать в ZIP';

  @override
  String get deleteTooltip => 'Удалить';

  @override
  String foldersCount(int count) {
    return 'Папок: $count';
  }

  @override
  String get askAiAction => 'Спросить ИИ';

  @override
  String get explainAiAction => 'ИИ: Объяснить';

  @override
  String get documentAiAction => 'ИИ: Документация';

  @override
  String get testAiAction => 'ИИ: Создать тесты';

  @override
  String get optimizeAiAction => 'ИИ: Оптимизировать';

  @override
  String pasteCount(int count) {
    return 'Вставить ($count)';
  }

  @override
  String get archiveNameHint => 'Имя архива';

  @override
  String get compressAction => 'Сжать';

  @override
  String get archiveCreatedSuccessfully => 'Архив успешно создан!';

  @override
  String compressionError(String error) {
    return 'Ошибка сжатия: $error';
  }

  @override
  String get archiveExtractedSuccessfully => 'Архив успешно распакован!';

  @override
  String extractionError(String error) {
    return 'Ошибка распаковки: $error';
  }

  @override
  String get deleteSelectedTitle => 'Удалить выбранное?';

  @override
  String deleteSelectedConfirmation(int count) {
    return 'Вы уверены, что хотите удалить $count элементов?';
  }

  @override
  String get selectedElementsDeleted => 'Выбранные элементы удалены!';

  @override
  String deleteError(String error) {
    return 'Ошибка удаления: $error';
  }

  @override
  String get filesPastedSuccessfully => 'Файлы успешно вставлены!';

  @override
  String pasteError(String error) {
    return 'Ошибка вставки: $error';
  }

  @override
  String get repositoryNotFound => 'Репозиторий не найден';

  @override
  String get initGitRepoDescription =>
      'Инициализируйте локальный Git-репозиторий для отслеживания изменений.';

  @override
  String get initGitAction => 'Инициализировать Git';

  @override
  String get gitConflicted => 'КОНФЛИКТЫ';

  @override
  String get gitStaged => 'ИНДЕКСИРОВАНО';

  @override
  String get gitModified => 'ИЗМЕНЕНО';

  @override
  String get gitUntracked => 'НЕОТСЛЕЖИВАЕМОЕ';

  @override
  String get commitMessageHint => 'Сообщение коммита...';

  @override
  String get resetChangesTitle => 'Сбросить изменения?';

  @override
  String get resetChangesConfirmation =>
      'Вы действительно хотите безвозвратно сбросить все незакоммиченные изменения в этом файле?';

  @override
  String get resetAction => 'Сбросить';

  @override
  String get changesReset => 'Изменения сброшены';

  @override
  String resetError(String error) {
    return 'Ошибка сброса: $error';
  }

  @override
  String get normalView => 'Обычный вид';

  @override
  String get splitView => 'Сплит-вид (Side-by-Side)';

  @override
  String get stagedMessage => 'Файл добавлен в индекс';

  @override
  String get unstagedMessage => 'Файл убран из индекса';

  @override
  String stageError(String error) {
    return 'Ошибка индексации: $error';
  }

  @override
  String get failedToLoadChanges => 'Не удалось загрузить изменения';

  @override
  String get noChanges => 'Нет изменений';

  @override
  String get fileIdenticalToHead => 'Этот файл полностью совпадает с HEAD';

  @override
  String get runTerminalTooltip => 'Запустить';

  @override
  String get restartTerminalTooltip => 'Перезапустить';

  @override
  String get consoleSubTab => 'Консоль';

  @override
  String get signApkSubTab => 'Подпись APK';

  @override
  String get copiedToClipboard => 'Скопировано в буфер обмена';

  @override
  String get back => 'Назад';

  @override
  String get tryChangingSearchQuery => 'Попробуйте изменить запрос поиска';

  @override
  String get incomingBranch => 'Входящая ветка';

  @override
  String get resolveConflictsBeforeSaving =>
      'Пожалуйста, разрешите все конфликты перед сохранением!';

  @override
  String get fileSavedAndStaged =>
      'Файл успешно сохранен и добавлен в индекс Git';

  @override
  String saveError(String error) {
    return 'Ошибка при сохранении: $error';
  }

  @override
  String get acceptMerge => 'Принять слияние';

  @override
  String get errorLoadingConflictFile => 'Ошибка загрузки конфликтного файла';

  @override
  String get conflictsNotFound => 'Конфликты не найдены';

  @override
  String get noConflictMarkersFound =>
      'В данном файле отсутствуют стандартные маркеры конфликтов Git.';

  @override
  String get backToGit => 'Назад к Git';

  @override
  String get conflictBlock => 'Конфликтный блок';

  @override
  String get currentChangesOurs => 'Текущие изменения (Ours / HEAD)';

  @override
  String incomingChanges(String branch) {
    return 'Входящие изменения ($branch)';
  }

  @override
  String get useThisVersion => 'Использовать эту версию';

  @override
  String get mergeResultEditable => 'Результат слияния (Редактируемый)';

  @override
  String get chooseVersionOrWriteHint =>
      'Выберите одну из версий выше или напишите свой вариант разрешения конфликта...';

  @override
  String get markAsResolvedHint =>
      '* Чтобы пометить этот блок как разрешенный, введите или выберите текст.';

  @override
  String get emptyLabel => '(Пусто)';

  @override
  String get stageAction => 'Индексировать';

  @override
  String get unstageAction => 'Убрать из индекса';

  @override
  String get cursorColor => 'ЦВЕТ КУРСОРА';

  @override
  String get or => 'ИЛИ';

  @override
  String get ipCopiedToClipboard => 'IP скопирован в буфер обмена';

  @override
  String editingFile(String file) {
    return 'Редактирует: $file';
  }

  @override
  String get viewingProject => 'Просматривает проект';

  @override
  String get noProblemsFound => 'Проблем в коде не обнаружено';

  @override
  String get problemsList => 'Список проблем';

  @override
  String get sendToAi => 'Отправить ИИ';

  @override
  String get helpMeFixErrors =>
      'Пожалуйста, помоги мне исправить следующие ошибки компиляции в проекте:';

  @override
  String lineColumn(int line, int col) {
    return 'Строка $line, колонка $col';
  }

  @override
  String get decreaseFontSize => 'Уменьшить шрифт';

  @override
  String get increaseFontSize => 'Увеличить шрифт';

  @override
  String get undo => 'Отменить';

  @override
  String get redo => 'Повторить';

  @override
  String get moveLeft => 'Влево';

  @override
  String get moveUp => 'Вверх';

  @override
  String get moveDown => 'Вниз';

  @override
  String get moveRight => 'Вправо';

  @override
  String get edit => 'Редактировать';

  @override
  String get packagesAndEnv => 'Пакеты и окружение';

  @override
  String packagesInstalledCount(int count, int total) {
    return 'Установлено: $count/$total';
  }

  @override
  String get flutterProject => 'Flutter Проект';

  @override
  String get pythonProject => 'Python Проект';

  @override
  String get nodejsProject => 'Node.js Проект';

  @override
  String get dartProject => 'Dart Проект';

  @override
  String get webProject => 'Web Проект';

  @override
  String get androidProject => 'Android Проект';

  @override
  String get rustProject => 'Rust Проект';

  @override
  String get genericProject => 'Проект';

  @override
  String get runPC => 'Запуск (ПК)';

  @override
  String get runMob => 'Запуск (Тел.)';

  @override
  String get startServer => 'Старт Сервера';

  @override
  String get buildAPK => 'Собрать APK';

  @override
  String get startTheProject => 'Запустите проект';

  @override
  String get outputCopied => 'Вывод скопирован';

  @override
  String get console => 'Консоль';

  @override
  String get signApk => 'Подпись APK';

  @override
  String get buildPC => 'Сборка (ПК)';

  @override
  String get resetPlugins => 'Сбросить плагины';

  @override
  String get resetPluginsConfirmation =>
      'Это удалит все пользовательские плагины и восстановит настройки по умолчанию. Продолжить?';

  @override
  String get resetPluginsTitle => 'Сбросить плагины?';

  @override
  String get installWasm => 'Установить .wasm';

  @override
  String get availableActions => 'Доступные действия:';

  @override
  String get logsTerminal => 'Терминал логов';

  @override
  String get noLogsCaptured => 'Лонгборд логов пуст';

  @override
  String get installWasmPluginTitle => 'Установка WASM Плагина';

  @override
  String get selectWasmFile => 'Выбрать .wasm файл';

  @override
  String get pluginName => 'Название плагина';

  @override
  String get nameRequired => 'Введите название';

  @override
  String get pluginDescription => 'Описание';

  @override
  String get descriptionRequired => 'Введите описание';

  @override
  String get exposedActions => 'Действия плагина';

  @override
  String get add => 'Добавить';

  @override
  String get pickWasmFileFirst => 'Выберите .wasm файл';

  @override
  String get pluginInstalledSuccessfully => 'Плагин успешно установлен';

  @override
  String failedToInstall(String error) {
    return 'Ошибка установки: $error';
  }

  @override
  String get mcpServersTitle => 'Модули ИИ: MCP Серверы';

  @override
  String activeServers(int count) {
    return 'Активные серверы ($count)';
  }

  @override
  String get repository => 'Репозиторий';

  @override
  String get noMcpServers => 'Нет добавленных MCP серверов';

  @override
  String get goToRepository => 'Перейти в Репозиторий';

  @override
  String get addManually => 'Добавить вручную';

  @override
  String get addServerManually => 'Добавить сервер вручную';

  @override
  String get installed => 'УСТАНОВЛЕН';

  @override
  String packageDetail(String detail) {
    return 'Пакет: $detail';
  }

  @override
  String authParam(String key) {
    return 'Параметр авторизации: $key';
  }

  @override
  String enterValueFor(String key) {
    return 'Введите значение для $key';
  }

  @override
  String enterLabel(String label) {
    return 'Введите $label';
  }

  @override
  String installPreset(String name) {
    return 'Установка: $name';
  }

  @override
  String get serverName => 'Имя сервера';

  @override
  String get exampleLocalSearch => 'Например: local-search';

  @override
  String get connectionType => 'Тип подключения';

  @override
  String get stdioLocal => 'Stdio (Локальный процесс)';

  @override
  String get sseHttp => 'SSE (HTTP-поток)';

  @override
  String get startCommand => 'Команда запуска';

  @override
  String get exampleStartCommand => 'Например: node или npx или python3';

  @override
  String get argsSpace => 'Аргументы (через пробел)';

  @override
  String get searchFilesHint => 'Поиск файлов... (введите \"#\" для символов)';

  @override
  String get searchSymbolsHint => 'Поиск символов в коде...';

  @override
  String get modeFiles => 'РЕЖИМ: ФАЙЛЫ';

  @override
  String get modeSymbols => 'РЕЖИМ: СИМВОЛЫ';

  @override
  String resultsCount(int count) {
    return 'Найдено: $count';
  }

  @override
  String get noResults => 'Ничего не найдено';

  @override
  String confirmDeleteMultiple(int count) {
    return 'Вы действительно хотите удалить $count объектов?';
  }

  @override
  String get archiveExtracted => 'Архив успешно распакован!';

  @override
  String get archiveCreated => 'Архив успешно создан!';

  @override
  String get compressToZip => 'Сжать в ZIP';

  @override
  String folderLabel(String name) {
    return 'Папка';
  }

  @override
  String fileLabel(String name) {
    return 'Файл: $name';
  }

  @override
  String get whatShouldAiDoFolder => 'Что сделать с этой папкой?';

  @override
  String get whatShouldAiDoFile => 'Что сделать с этим файлом?';

  @override
  String get askAi => 'Спросить ИИ';

  @override
  String get askAiDesc => 'Интерактивный диалог с ИИ-ассистентом';

  @override
  String get explainStructure => 'ИИ: Объяснить структуру';

  @override
  String get explainStructureDesc => 'Детальное описание кода или папки';

  @override
  String get addDoc => 'ИИ: Добавить документацию';

  @override
  String get addDocDesc => 'Сгенерировать docstrings и комментарии';

  @override
  String get generateTests => 'ИИ: Создать тесты';

  @override
  String get generateTestsDesc => 'Написать unit-тесты для кода';

  @override
  String get optimizeCode => 'ИИ: Оптимизировать';

  @override
  String get optimizeCodeDesc => 'Предложить улучшения производительности';

  @override
  String get newFileDesc => 'Создать файл в этой папке';

  @override
  String get newFolderDesc => 'Создать подпапку';

  @override
  String get removeFromBookmarks => 'Удалить из закладок';

  @override
  String get removeFromBookmarksDesc => 'Убрать файл из быстрого доступа';

  @override
  String get addToBookmarks => 'Добавить в закладки';

  @override
  String get addToBookmarksDesc => 'Закрепить файл для быстрого доступа';

  @override
  String get copyDesc => 'Добавить в буфер обмена';

  @override
  String get cutDesc => 'Переместить файлы';

  @override
  String get pasteDesc => 'Вставить скопированные объекты';

  @override
  String get renameDesc => 'Изменить имя элемента';

  @override
  String get extractZip => 'Распаковать ZIP';

  @override
  String get extractZipDesc => 'Извлечь файлы из архива';

  @override
  String get compressZip => 'Сжать в ZIP';

  @override
  String get compressZipDesc => 'Создать ZIP архив';

  @override
  String get compressSelectedZip => 'Сжать выбранные в ZIP';

  @override
  String get compressSelectedZipDesc => 'Создать архив из выбранных объектов';

  @override
  String get deleteDesc => 'Безвозвратное удаление';

  @override
  String get empty => 'пусто';

  @override
  String get nameFolderHint => 'имя_папки';

  @override
  String get nameFileHint => 'имя_файла.txt';

  @override
  String get itemMoved => 'Элемент успешно перемещен';

  @override
  String moveError(String error) {
    return 'Ошибка перемещения: $error';
  }

  @override
  String get image => 'ИЗОБРАЖЕНИЕ';

  @override
  String get document => 'ДОКУМЕНТ';

  @override
  String get failedToLoadImage => 'Не удалось загрузить изображение';

  @override
  String failedToReadFile(String error) {
    return 'Ошибка чтения файла: $error';
  }

  @override
  String get aiSettings => 'Настройки ИИ';

  @override
  String get provider => 'Провайдер';

  @override
  String get model => 'Модель';

  @override
  String get apiKey => 'API Ключ';

  @override
  String get customBaseUrl => 'Базовый URL (Custom Base URL)';

  @override
  String defaultHint(String url) {
    return 'По умолчанию: $url';
  }

  @override
  String get chatWithAi => 'ЧАТ С ИИ';

  @override
  String get chatHistory => 'История чатов';

  @override
  String get newChat => 'Новый чат';

  @override
  String get internetAccess => 'Доступ в интернет';

  @override
  String get mcpServers => 'MCP Серверы';

  @override
  String get manualMode => 'Ручной';

  @override
  String get safeAutopilot => 'Авто:Безопасный';

  @override
  String get fullAutonomy => 'Авто:Полный';

  @override
  String get agentsNotInstalled => 'Агенты не установлены';

  @override
  String get installGeminiCliInSettings => 'Установите gemini-cli в настройках';

  @override
  String get stopAgent => 'ОСТАНОВИТЬ АГЕНТА';

  @override
  String get withChanges => 'с изменениями';

  @override
  String get attachOpenFile => 'Прикрепить открытый файл';

  @override
  String get noHistoryFound => 'История пуста';

  @override
  String get untitled => 'Без названия';

  @override
  String messagesCount(int count) {
    return '$count сообщений';
  }

  @override
  String get systemEnv => 'Системное окружение';

  @override
  String get fixEnvironmentArm64 => 'Исправить окружение (ARM64)';

  @override
  String get environment => 'Окружение';

  @override
  String get collapseAll => 'Свернуть все';

  @override
  String get elementMovedToRoot => 'Элемент перемещен в корень';

  @override
  String get bookmarks => 'Закладки';

  @override
  String get noActiveWasmPlugins => 'Нет активных WASM плагинов';

  @override
  String get selectPluginAction => 'Выберите действие плагина';

  @override
  String get noSelection => 'Текст не выбран';

  @override
  String get applyPluginToFile => 'Применить действие плагина ко всему файлу?';

  @override
  String get pluginExecutedSuccess => 'Плагин выполнен успешно';

  @override
  String executionError(String error) {
    return 'Ошибка выполнения: $error';
  }

  @override
  String get quickSearch => 'Быстрый поиск (Ctrl+P)';

  @override
  String get saveTooltip => 'Сохранить';

  @override
  String get runWasmPlugin => 'Запустить WASM плагин';

  @override
  String get aiChat => 'Чат с ИИ';

  @override
  String get home => 'Домой';

  @override
  String get pendingDiff => 'Ожидающий Diff';

  @override
  String get keep => 'Принять';

  @override
  String get reject => 'Отклонить';

  @override
  String get keepAll => 'Принять все';

  @override
  String ranAction(String content) {
    return 'Выполнено: $content';
  }

  @override
  String get created => 'Создан';

  @override
  String get deleted => 'Удален';

  @override
  String get edited => 'Изменен';

  @override
  String get taskExecution => 'Выполнение задачи';

  @override
  String stepNumber(int step, int total) {
    return 'Шаг $step/$total';
  }

  @override
  String filesChangedCount(int count) {
    return '$count файл(ов)';
  }

  @override
  String commandsExecutedCount(int count) {
    return 'Команд выполнено: $count';
  }

  @override
  String get changesAccepted => 'Изменения успешно сохранены';

  @override
  String undoneChanges(int count) {
    return 'Отменено изменений: $count';
  }

  @override
  String discardedFileChanges(String file) {
    return 'Отменено изменение файла $file';
  }

  @override
  String get thinking => 'Вычисление...';

  @override
  String get planner => 'ПЛАНИРОВЩИК';

  @override
  String get coder => 'КОДЕР';

  @override
  String get validator => 'ВАЛИДАТОР';

  @override
  String get aiAgentRole => 'ИИ-АГЕНТ';

  @override
  String get resubmit => 'Отправить';

  @override
  String get rollbackHistoryToStep => 'Откатить историю и код к этому шагу';

  @override
  String get confirmRollback => 'Подтверждение отката';

  @override
  String get rollbackConfirmationText =>
      'Все изменения кода, сделанные после этого сообщения, будут отменены, а последующие сообщения удалены. Продолжить?';

  @override
  String get yesRollback => 'Да, откатить';

  @override
  String get changesApplied => 'Изменения применены';

  @override
  String get codeCopied => 'Код скопирован в буфер';

  @override
  String get outOfScope => 'Вне проекта!';

  @override
  String get low => 'Низкий';

  @override
  String get medium => 'Средний';

  @override
  String get high => 'Высокий';

  @override
  String get applied => 'Применено';

  @override
  String get resolveConflictTooltip => 'Разрешить конфликт';

  @override
  String get panel1 => 'ПАНЕЛЬ 1';

  @override
  String get panel2 => 'ПАНЕЛЬ 2';

  @override
  String get localWebServer => 'Локальный веб-сервер';

  @override
  String get webServerDesc =>
      'Запустите веб-сервер, чтобы просматривать результаты сборки вашего проекта прямо внутри IDE.';

  @override
  String get startWebServer => 'Запустить веб-сервер';

  @override
  String get stopWebServer => 'Остановить веб-сервер';

  @override
  String get copyAll => 'Копировать всё';

  @override
  String get clearTerminal => 'Очистить терминал';

  @override
  String get openInExternalBrowser => 'Открыть во внешнем браузере';

  @override
  String get search => 'Поиск';

  @override
  String get structure => 'Структура';

  @override
  String get disk => 'Диск';

  @override
  String get plugins => 'Плагины';

  @override
  String get added => 'добавлено';

  @override
  String get removed => 'удалено';

  @override
  String get modified => 'изменено';

  @override
  String selectedObjectsCount(int count) {
    return 'Выбрано объектов: $count';
  }

  @override
  String get explainFolderPreset =>
      'Объясни назначение и структуру этой папки.';

  @override
  String get explainFilePreset =>
      'Подробно объясни назначение и логику работы этого файла.';

  @override
  String get addDocFolderPreset =>
      'Добавь документацию, docstrings и подробные комментарии к коду во всех файлах этой папки.';

  @override
  String get addDocFilePreset =>
      'Добавь понятную документацию, docstrings и подробные комментарии к коду в этом файле.';

  @override
  String get generateTestsFolderPreset =>
      'Напиши unit-тесты для файлов в этой папке.';

  @override
  String get generateTestsFilePreset =>
      'Напиши комплексные unit-тесты для кода в этом файле.';

  @override
  String get optimizeFolderPreset =>
      'Проанализируй код в этой папке и предложи оптимизацию производительности и читаемости.';

  @override
  String get optimizeFilePreset =>
      'Проанализируй код в этом файле и предложи варианты оптимизации производительности, читаемости и архитектуры.';

  @override
  String get deleteSelected => 'Удалить выбранные';

  @override
  String get manual => 'Ручной';

  @override
  String get autoSafe => 'Авто:Безопасный';

  @override
  String get autoFull => 'Авто:Полный';

  @override
  String filesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файлов',
      few: '$count файла',
      one: '$count файл',
    );
    return '$count $_temp0';
  }

  @override
  String get localAiEngineTitle => 'ДВИЖОК ЛОКАЛЬНОГО ИИ';

  @override
  String get ollamaRunningLocally => 'Ollama запущен локально';

  @override
  String get ollamaRunningLocallyDesc =>
      'Убедитесь, что Ollama запущена на вашей системе. Вы можете запустить её командой \"ollama serve\" и загрузить нужные модели командой \"ollama pull <модель>\".';

  @override
  String get lmStudioRunningLocally => 'LM Studio запущен локально';

  @override
  String get lmStudioRunningLocallyDesc =>
      'Убедитесь, что сервер LM Studio запущен. Вы можете включить Local Server в приложении LM Studio и загрузить нужную модель.';

  @override
  String get ollamaNotDetected => 'Ollama не обнаружен';

  @override
  String get ollamaNotDetectedDesc =>
      'Установите Ollama на устройстве и убедитесь что он запущен. URL можно изменить выше.';

  @override
  String get checkConnection => 'Проверить подключение';

  @override
  String get availableOllamaModels => 'ДОСТУПНЫЕ OLLAMA МОДЕЛИ';

  @override
  String get llamaServerInstallRequired => 'Требуется установка llama-server';

  @override
  String get llamaServerInstallRequiredDesc =>
      'Для запуска локальных моделей ИИ необходим движок llama-server. Нажмите кнопку ниже, чтобы установить его автоматически.';

  @override
  String get installing => 'Установка...';

  @override
  String get installLlamaServerRuntime => 'Установить Llama Server Runtime';

  @override
  String get ollamaModelsTitle => 'OLLAMA МОДЕЛИ';

  @override
  String get localAiModelsTitle => 'ЛОКАЛЬНЫЕ ИИ МОДЕЛИ';

  @override
  String get serverStatusAndControl => 'СТАТУС И УПРАВЛЕНИЕ СЕРВЕРОМ';

  @override
  String get downloadOllamaModelPrompt =>
      'Скачайте хотя бы одну Ollama-модель, чтобы начать работу.';

  @override
  String get downloadModelToStartServerPrompt =>
      'Загрузите хотя бы одну модель выше, чтобы запустить локальный сервер.';

  @override
  String get localLlamaServerLabel => 'Локальный сервер llama-server';

  @override
  String get connected => 'Подключён';

  @override
  String get runningPort8080 => 'Запущен (порт 8080)';

  @override
  String get starting => 'Запуск...';

  @override
  String get stopped => 'Остановлен';

  @override
  String get start => 'Старт';

  @override
  String gbFormat(String size) {
    return '$size ГБ';
  }

  @override
  String ramGbFormat(String size) {
    return '~$size ГБ ОЗУ';
  }

  @override
  String get select => 'Выбрать';

  @override
  String get download => 'Скачать';

  @override
  String get refreshPreview => 'Обновить предпросмотр';

  @override
  String inFolder(String folder) {
    return 'в $folder';
  }

  @override
  String get llamaServerBuiltIn => 'llama-server (встроенный)';

  @override
  String get localAiDisplayName => 'Локальный ИИ';

  @override
  String get notRequired => 'не требуется';

  @override
  String get mcpGithubDesc =>
      'Интеграция с репозиториями, тикетами (issues) и PR на GitHub.';

  @override
  String get mcpGoogleSearchDesc =>
      'Позволяет ИИ-агенту производить живой поиск в Google.';

  @override
  String get mcpFetchDesc =>
      'Скачивание веб-страниц и автоматический перевод их в Markdown.';

  @override
  String get mcpPostgresDesc =>
      'Подключение, чтение структуры таблиц и выполнение SQL-запросов к PostgreSQL.';

  @override
  String get mcpPostgresArg => 'Ссылка для подключения (postgresql://...)';

  @override
  String get mcpSqliteDesc =>
      'Подключение и инспектирование баз данных SQLite в вашем проекте.';

  @override
  String get mcpSqliteArg => 'Путь к файлу БД SQLite (например: db.sqlite)';

  @override
  String get mcpMemoryDesc =>
      'Семантическое хранилище долговременной памяти для вашего ИИ-агента.';

  @override
  String get mcpBraveSearchDesc =>
      'Позволяет ИИ-агенту выполнять веб-поиск с использованием Brave API.';

  @override
  String get mcpPuppeteerDesc =>
      'Автоматизация браузера, создание скриншотов, клики по элементам и скрапинг веб-страниц.';

  @override
  String get mcpFirecrawlDesc =>
      'Преобразование любого веб-сайта в чистый Markdown или структурированный JSON.';

  @override
  String get mcpNotionDesc =>
      'Позволяет читать, изменять страницы, базы данных и комментарии в Notion.';

  @override
  String get mcpSlackDesc =>
      'Предоставляет возможность читать каналы, общаться и отправлять уведомления в Slack.';

  @override
  String get mcpGitDesc =>
      'Просмотр коммитов, сравнение версий, поиск по коммитам и файлам Git локально.';

  @override
  String get mcpGitlabDesc =>
      'Управление проектами GitLab, тикетами, PR и CI/CD пайплайнами.';

  @override
  String get mcpSentryDesc =>
      'Получение логов ошибок и инспектирование сбоев вашего приложения на Sentry.';

  @override
  String get mcpAirtableDesc =>
      'Чтение, создание и обновление записей в базах данных и таблицах Airtable.';

  @override
  String get mcpSequentialThinkingDesc =>
      'Организация размышлений ИИ-агента для структурированного решения сложных задач.';

  @override
  String get phantomProcessesTitle => 'Фантомные процессы (Android 12/13+)';

  @override
  String get phantomProcessesVersion =>
      'Требуется ADB-настройка для стабильной компиляции';

  @override
  String get phantomProcessesError =>
      'В Android 12+ системный убийца процессов (Phantom Process Killer) принудительно убивает сборки (Gradle/Java/Node/Dart), если лимит превышает 32 активных процесса.\n\nДля отключения выполните через ADB на ПК:\n\nadb shell \"/system/bin/device_config put activity_manager max_phantom_processes 2147483647\"\n\nadb shell \"/system/bin/settings put global settings_enable_monitor_phantom_procs false\"';

  @override
  String androidJarCorruptError(String api) {
    return 'android.jar повреждён ($api). Нажмите «Исправить окружение» для переустановки.';
  }

  @override
  String get androidSdkPlatformsHealthy => 'android-35 / android-36 — исправны';

  @override
  String checkFailed(String error) {
    return 'Проверка не удалась: $error';
  }

  @override
  String get analyzingTaskAndPlanning => 'Анализ задачи и планирование...';

  @override
  String agentStepLimitExceeded(int limit) {
    return '🤖 Превышен лимит шагов агента ($limit). Автопилот остановлен.';
  }

  @override
  String get generatingCodeChanges => 'Генерация изменений кода...';

  @override
  String get executionPlanConstructed =>
      '📝 Составлен план выполнения задачи. Перехожу к роли Кодера...';

  @override
  String get verifyingImplementation => 'Проверка корректности реализации...';

  @override
  String blockedUnsafeActions(String blockedText) {
    return '❌ Заблокированы небезопасные действия вне рабочей области:\n$blockedText';
  }

  @override
  String get awaitingApprovalHighRisk =>
      '⚠️ Ожидание одобрения: Обнаружены действия с высоким риском или выключен автопилот. Подтвердите выполнение в панели ИИ.';

  @override
  String autopilotStepSummary(
    int step,
    String actionsListText,
    String results,
  ) {
    return '🤖 Автопилот (шаг $step): Автоматическое одобрение действий:\n$actionsListText\n\nРезультаты:\n$results';
  }

  @override
  String get runningStaticAnalysis =>
      'Запуск статического анализа проекта (dart analyze)...';

  @override
  String agentFailedToFixErrors(int maxAttempts, String errorReport) {
    return '⚠️ Агент не смог автоматически устранить ошибки после $maxAttempts попыток.\n\n**Оставшиеся ошибки:**\n$errorReport\n\nПожалуйста, опишите проблему или исправьте вручную.';
  }

  @override
  String get fixingCompilationErrors => 'Исправление ошибок компиляции...';

  @override
  String readingFile(String path) {
    return 'Чтение файла $path...';
  }

  @override
  String savingFile(String path) {
    return 'Сохранение файла $path...';
  }

  @override
  String deletingFile(String path) {
    return 'Удаление файла $path...';
  }

  @override
  String runningCommandStatus(String command) {
    return 'Запуск команды \"$command\"...';
  }

  @override
  String searchingCode(String query) {
    return 'Поиск в коде: \"$query\"...';
  }

  @override
  String listingDirectory(String path) {
    return 'Получение списка папки $path...';
  }

  @override
  String findingSymbols(String query) {
    return 'Поиск символов: \"$query\"...';
  }

  @override
  String searchingWeb(String query) {
    return 'Поиск в интернете: \"$query\"...';
  }

  @override
  String fetchingWebPage(String path) {
    return 'Загрузка веб-страницы: $path...';
  }

  @override
  String get executingAction => 'Выполнение действия...';

  @override
  String runningCommandLabel(String command) {
    return '🤖 Выполняю команду: $command...';
  }

  @override
  String applyingChangeLabel(String path) {
    return '🤖 Применяю изменение: $path...';
  }

  @override
  String commandSentToTerminalLabel(String command) {
    return '🤖 Команда \"$command\" отправлена в терминал.';
  }

  @override
  String runningCommandResultLabel(String command, String result) {
    return 'Команда \"$command\" выполнена. Результат:\n$result';
  }

  @override
  String fileNotFound(String path) {
    return 'Файл не найден: $path';
  }

  @override
  String fileContentsHeader(String path, int lineCount, String truncated) {
    return 'Содержимое файла `$path` ($lineCount строк):\n\n```\n$truncated\n```';
  }

  @override
  String fileTruncatedSuffix(int lineCount) {
    return '... [обрезано до 8000 символов из $lineCount строк]';
  }

  @override
  String get safetyGuardFileOutsideWorkspace =>
      'Ошибка: Попытка изменения файла за пределами проекта.';

  @override
  String get commandRefPathOutsideWorkspace =>
      'Ошибка безопасности: Команда ссылается на путь вне проекта.';

  @override
  String commandBlockedUnsafe(String blocked) {
    return 'Ошибка безопасности: Команда содержит заблокированную инструкцию \"$blocked\".';
  }

  @override
  String aiSearchNoMatches(String query) {
    return 'Совпадений для \"$query\" не найдено.';
  }

  @override
  String aiSearchMatchesFound(int matchCount, String query, String results) {
    return 'Найдено $matchCount совпадений для \"$query\":\n\n$results';
  }

  @override
  String searchSymbolsNoMatches(String query) {
    return 'Символов по запросу \"$query\" не найдено.';
  }

  @override
  String searchSymbolsMatchesFound(int count, String query, String results) {
    return 'Найдено $count символов по запросу \"$query\":\n\n$results';
  }

  @override
  String searchSymbolsItem(String type, String name, String path, int line) {
    return '- [$type] $name (файл: $path, строка: $line)';
  }

  @override
  String directoryNotFound(String path) {
    return 'Директория не найдена: $path';
  }

  @override
  String get directoryEmpty => 'Диретория пуста.';

  @override
  String directoryContentsHeader(String items) {
    return 'Содержимое директории:\n\n$items';
  }

  @override
  String get mcpMissingParams =>
      'Ошибка: Имя сервера или инструмента MCP не указано.';

  @override
  String unknownAction(String type) {
    return 'Неизвестный тип действия: $type';
  }

  @override
  String failedToApplyActionWithError(String error) {
    return 'Не удалось применить действие: $error';
  }

  @override
  String get searchQueryEmpty => 'Ошибка: Запрос для поиска пуст.';

  @override
  String get workspaceNotFound => 'Ошибка: Рабочая область не найдена.';

  @override
  String get webPreviewStopped => 'Веб-превью остановлено';

  @override
  String get webPreviewStartInstructions =>
      'Запустите сервер и нажмите кнопку Play.';

  @override
  String get modelDescQwen1_5b =>
      'Оптимизированная модель для кодинга. Очень быстрая, подходит для любых устройств.';

  @override
  String get modelDescQwen7b =>
      'Мощная модель для сложных задач кодирования. Требует производительное устройство.';

  @override
  String get modelDescLlama1b =>
      'Легковесная языковая модель от Meta. Высокая скорость работы.';

  @override
  String get modelDescLlama3b =>
      'Сбалансированная модель от Meta. Хорошее понимание контекста.';

  @override
  String get modelDescOllamaQwen1_5b =>
      'Легковесная и быстрая модель для кодинга от Alibaba.';

  @override
  String get modelDescOllamaQwen7b =>
      'Мощная модель для широкого спектра задач программирования.';

  @override
  String get modelDescOllamaLlama1b =>
      'Компактная модель от Meta, отлично подходит для легких задач.';

  @override
  String get modelDescOllamaLlama3b =>
      'Сбалансированная модель от Meta для общих задач и диалогов.';

  @override
  String get modelDescOllamaDeepseek1_3b =>
      'Специализированная кодинг-модель от DeepSeek.';

  @override
  String get modelDescOllamaDeepseek6_7b =>
      'Высокоэффективная кодинг-модель от DeepSeek.';

  @override
  String get modelDescOllamaMistral7b =>
      'Универсальная модель общего назначения с хорошим пониманием кода.';

  @override
  String get modelDescOllamaGemma2b =>
      'Эффективная и точная компактная модель от Google.';

  @override
  String get modelDescOllamaGemma9b =>
      'Мощная языковая модель общего назначения от Google.';

  @override
  String collabSessionCreated(int port) {
    return 'Сессия создана на порту $port.';
  }

  @override
  String collabSessionCreateError(String error) {
    return 'Ошибка при создании сессии: $error';
  }

  @override
  String collabUserDisconnected(String name) {
    return 'Пользователь $name отключился.';
  }

  @override
  String collabConnectError(String url, String error) {
    return 'Ошибка при подключении к $url: $error';
  }

  @override
  String get collabConnectionLost => 'Подключение к сессии потеряно.';

  @override
  String collabUserJoined(String name) {
    return 'Пользователь $name присоединился.';
  }

  @override
  String get collabJoinedAsGuest =>
      'Вы подключились к сессии в качестве гостя.';

  @override
  String collabUserLeft(String name) {
    return 'Пользователь $name покинул сессию.';
  }

  @override
  String get webPreviewNotSupported =>
      'Веб-просмотр не поддерживается на этой платформе';

  @override
  String get webPreviewNotSupportedDesc =>
      'Встроенный WebView не поддерживается на этой платформе. Используйте кнопку в правом верхнем углу, чтобы открыть во внешнем браузере.';

  @override
  String get debugger => 'Отладчик';

  @override
  String get startDebugging => 'Начать отладку';

  @override
  String get stopDebugging => 'Остановить отладку';

  @override
  String get continue_ => 'Продолжить';

  @override
  String get stepOver => 'Шаг с обходом';

  @override
  String get stepIn => 'Шаг внутрь';

  @override
  String get stepOut => 'Шаг наружу';

  @override
  String get pause => 'Пауза';

  @override
  String get restart => 'Перезапуск';

  @override
  String get callStack => 'Стек вызовов';

  @override
  String get variables => 'Переменные';

  @override
  String get breakpoints => 'Точки останова';

  @override
  String get output => 'Вывод';

  @override
  String get launchConfiguration => 'Конфигурация запуска';

  @override
  String get programToDebug => 'Программа для отладки';

  @override
  String get noStackFrames => 'Нет стека вызовов';

  @override
  String get noVariables => 'Нет переменных';

  @override
  String get noOutput => 'Нет вывода';

  @override
  String get localModels => 'Локальные модели';

  @override
  String get all => 'Все';

  @override
  String get downloaded => 'Скачанные';

  @override
  String get vision => 'Видение';

  @override
  String get uncensored => 'Без цензуры';

  @override
  String get noModelsFound => 'Модели не найдены';

  @override
  String get unload => 'Выгрузить';

  @override
  String get load => 'Загрузить';

  @override
  String get attachImage => 'Прикрепить изображение';

  @override
  String get modeChat => 'Чат';

  @override
  String get modeRefactor => 'Рефактор';

  @override
  String get modeAutopilot => 'Автопилот';

  @override
  String get quickPromptRefactor => 'Рефакторинг';

  @override
  String get quickPromptRefactorText => 'Сделай рефакторинг этого кода';

  @override
  String get quickPromptExplain => 'Объясни код';

  @override
  String get quickPromptExplainText => 'Объясни, как работает этот код';

  @override
  String get quickPromptFixErrors => 'Найти ошибки';

  @override
  String get quickPromptFixErrorsText => 'Найди ошибки и исправь их';

  @override
  String get quickPromptOptimize => 'Оптимизация';

  @override
  String get quickPromptOptimizeText => 'Оптимизируй производительность';

  @override
  String get quickPromptWriteTests => 'Тесты';

  @override
  String get quickPromptWriteTestsText => 'Напиши unit-тесты для этого кода';

  @override
  String get actionReadingFile => 'Читаю файл';

  @override
  String get actionViewingFolder => 'Смотрю папку';

  @override
  String get actionSearchingCode => 'Ищу в коде';

  @override
  String get actionFindingSymbol => 'Ищу символ';

  @override
  String get actionCreatingFile => 'Создаю файл';

  @override
  String get actionEditingFile => 'Редактирую файл';

  @override
  String get actionDeletingFile => 'Удаляю файл';

  @override
  String get actionRunningCommand => 'Выполняю команду';

  @override
  String get actionWebSearch => 'Ищу в интернете';

  @override
  String get actionFetchingPage => 'Загружаю страницу';

  @override
  String get actionMcpTool => 'MCP инструмент';

  @override
  String get actionExecuting => 'Выполняю действие';

  @override
  String get sessionRestored => 'Сессия восстановлена';

  @override
  String sessionRestoredDetail(int count, int files) {
    return 'Загружено $count сообщений из `.quantum/chat_history.json`.\nПамять агента: $files файлов в контексте.\nПродолжайте с того места, где остановились.';
  }

  @override
  String get signInWithGitHub => 'Войти через GitHub';

  @override
  String get gitHubToken => 'Личный токен GitHub';

  @override
  String get gitHubTokenHint =>
      'Вставьте Personal Access Token GitHub (с правами repo)';

  @override
  String get connectGitHubDesc =>
      'Войдите, чтобы просматривать репозитории, клонировать проекты и запускать облачную сборку.';

  @override
  String get cloneAndOpen => 'Клонировать и открыть';

  @override
  String get cloningRepository => 'Клонирование репозитория...';

  @override
  String repoClonedSuccess(String path) {
    return 'Репозиторий успешно клонирован в $path';
  }

  @override
  String get cloneFailed =>
      'Не удалось клонировать репозиторий. Проверьте соединение и токен.';

  @override
  String get cloudBuildApk => 'Релиз и облачная сборка APK';

  @override
  String get cloudBuildApkDesc =>
      'Создает тег релиза, отправляет изменения в Git и запускает сборку APK через GitHub Actions.';

  @override
  String get releaseTagName => 'Тег релиза';

  @override
  String get releaseTagNameHint => 'например, v1.0.0';

  @override
  String get releaseCommitMsg => 'Сообщение коммита';

  @override
  String get releaseCommitMsgHint =>
      'например, chore: подготовка релиза v1.0.0';

  @override
  String get releaseNotes => 'Что нового / Описание релиза';

  @override
  String get releaseNotesHint =>
      'Опишите, что было добавлено, исправлено или улучшено...';

  @override
  String get publishReleaseBtn => 'Опубликовать релиз и собрать APK';

  @override
  String get releasingAndPushing =>
      'Создание тега и отправка в GitHub Actions...';

  @override
  String releaseTriggeredSuccess(String tag) {
    return 'Релиз $tag создан и отправлен! Облачная сборка APK запущена на GitHub Actions.';
  }

  @override
  String releaseTriggerFailed(String error) {
    return 'Ошибка отправки релиза: $error';
  }

  @override
  String get setupCiCdWorkflow => 'Добавить CI/CD сценарий облачной сборки';

  @override
  String get setupCiCdWorkflowSuccess =>
      'Сценарий сборки APK добавлен (.github/workflows/build-apk.yml)!';

  @override
  String get sessionsTitle => 'СЕССИИ';

  @override
  String get sessionRunning => 'Работает';

  @override
  String get sessionExited => 'Остановлен';

  @override
  String get newSession => 'Новая сессия';

  @override
  String get terminalMenu => 'Меню терминала';

  @override
  String get splitScreen => 'Разделить экран';

  @override
  String get mergeScreen => 'Объединить экран';

  @override
  String get keepScreenOn => 'Не гасить экран (Wakelock)';

  @override
  String get keepScreenOnActive => 'Экран не гаснет (активно)';

  @override
  String get interruptProcess => 'Прервать (Ctrl+C)';

  @override
  String get selectTextInTerminal => 'Выделить текст в терминале';

  @override
  String get closeSelection => 'К вводу ✕';

  @override
  String get keypadKb => 'Клава';

  @override
  String get keypadMore => 'Ещё';

  @override
  String get installApk => 'Установить APK';

  @override
  String get projectSync => 'Синхронизация проекта';

  @override
  String get projectSynced => 'Проект синхронизирован';

  @override
  String get syncFailed => 'Ошибка синхронизации';

  @override
  String get syncing => 'Синхронизация...';

  @override
  String get shareProjectSyncLogs => 'Quantum IDE - Лог синхронизации проекта';

  @override
  String get files => 'Файлы';

  @override
  String get editor => 'Редактор';

  @override
  String get closeOthers => 'Закрыть другие';

  @override
  String get closeToRight => 'Закрыть справа';

  @override
  String get copyPath => 'Копировать путь';

  @override
  String get insert => 'Вставить';

  @override
  String get addCustomMcp => 'Добавить свой MCP';

  @override
  String get unifiedThemeTitle => 'Единый стиль (Терминал + Редактор + IDE)';

  @override
  String get unifiedThemeSubtitle =>
      'Применять выбранную палитру терминала ко всему интерфейсу и редактору кода';

  @override
  String get palettesAndPresets => 'Палитры, фон и пресеты (Conduit)';

  @override
  String get codeCrafterEngine => 'Движок Flutter CodeCrafter';

  @override
  String get codeCrafterEngineSubtitle =>
      'Включить редактор flutter_code_crafter (LSP, сворачивание кода, точки останова, AI)';

  @override
  String get thinkingAgent => 'Мысли агента';

  @override
  String get thinkingNow => 'Размышляю…';

  @override
  String get generatingResponse => 'Генерирую ответ…';

  @override
  String get runningAgentStep => 'Выполняю шаг агента…';

  @override
  String get exploredLabel => 'Изучено';

  @override
  String get acceptFile => 'Принять файл';

  @override
  String get revertFile => 'Откатить файл';

  @override
  String conduitPreviewTitle(String label) {
    return 'Демонстрация: $label';
  }

  @override
  String get conduitTabTerminal => 'Терминал';

  @override
  String get conduitTabCode => 'Код';

  @override
  String get conduitTabApp => 'Приложение';

  @override
  String get conduitAppearanceTitle => 'Оформление терминала (Conduit)';

  @override
  String get conduitAppearanceSubtitle =>
      'Выберите палитру фона, шрифт и размер текста. Поддерживается также щипок двумя пальцами.';

  @override
  String get conduitQuickPresets => 'Быстрые пресеты (1 клик)';

  @override
  String conduitFontSizeLabel(String size) {
    return 'Размер шрифта: $size';
  }

  @override
  String get conduitFontLabel => 'Шрифт';

  @override
  String get conduitHardwareKeyboardTitle =>
      'Физическая клавиатура (скрывать экранную)';

  @override
  String get conduitHardwareKeyboardSubtitle =>
      'Для USB / Bluetooth клавиатур: не поднимать виртуальную клавиатуру Android при тапе';

  @override
  String conduitPaletteAndBg(int count) {
    return 'Палитра и фон терминала ($count)';
  }

  @override
  String get keyboardSoundAndHaptic => 'Звук и тактильность';

  @override
  String get keyboardHapticTitle => 'Тактильная виброотдача';

  @override
  String get keyboardHapticSubtitle => 'Микровибрация при каждом нажатии';

  @override
  String get keyboardSwitchProfileHeader => 'ПРОФИЛЬ СВИТЧЕЙ КЛАВИАТУРЫ';

  @override
  String get keyboardSwitchOffTitle => 'Выключен';

  @override
  String get keyboardSwitchOffDesc => 'Без звука';

  @override
  String get keyboardSwitchCherryDesc => 'Звонкий щелчок и клик';

  @override
  String get keyboardSwitchPandaDesc => 'Глубокий тактильный thock';

  @override
  String get keyboardSwitchLinearDesc => 'Мягкий и тихий стук';

  @override
  String get keyboardDone => 'Готово';

  @override
  String get networkInspectorTitle => 'Сетевой инспектор';

  @override
  String get networkClearRequests => 'Очистить запросы';

  @override
  String get networkHistoryCleared => 'История сети очищена';

  @override
  String get networkSearchHint => 'Поиск по URL или пути...';

  @override
  String get networkNoRequests => 'Нет записанных HTTP запросов';

  @override
  String get networkNoRequestsHint =>
      'Запросы через сетевой клиент будут отображаться здесь';

  @override
  String get networkCurlCopied => 'cURL команда скопирована в буфер';

  @override
  String get networkOverview => 'Обзор';

  @override
  String get networkStatusLabel => 'Статус';

  @override
  String get networkDurationLabel => 'Длительность';

  @override
  String get networkTimestampLabel => 'Время';

  @override
  String get networkErrorLabel => 'Ошибка';

  @override
  String get networkRequestHeaders => 'Заголовки запроса';

  @override
  String get networkRequestBody => 'Тело запроса';

  @override
  String get networkResponseHeaders => 'Заголовки ответа';

  @override
  String get networkResponseBody => 'Тело ответа';

  @override
  String get networkNoBody => 'Нет тела';

  @override
  String get networkEmpty => 'Пусто';

  @override
  String get adbUsbCheckDone => 'Проверка USB завершена';

  @override
  String get adbNoUsbDevices =>
      'Физические USB-устройства не обнаружены. Проверьте кабель Type-C и включите «Подключение OTG» в настройках.';

  @override
  String get adbUsbDebuggingDisabled =>
      'Телефон подключен по USB, но «Отладка по USB» на втором телефоне выключена (режим только зарядки/MTP).';

  @override
  String get adbUsbConfirmPermission =>
      'Подтвердите системное окно Android «Разрешить доступ к USB-устройству» и нажмите «Подключить USB» ещё раз.';

  @override
  String get adbUsbOtgActive =>
      'USB-OTG мост активен! Подтвердите отладку (RSA-ключ) на экране второго телефона.';

  @override
  String adbUsbOtgError(String error) {
    return 'Ошибка USB OTG: $error';
  }

  @override
  String get adbProtocolFault =>
      'Сбой протокола ADB (protocol fault):\n1. Отключите VPN на телефоне (VPN на Android перехватывает локальный Wi-Fi трафик и ломает ADB сокеты).\n2. Для Android 11+ нужно сначала выполнить «2. Сопряжение по коду» (с кодом из 6 цифр).\n3. ADB сервер был автоматически перезапущен для восстановления.';

  @override
  String adbConnectFailedDetail(String target) {
    return 'Не удалось подключиться к $target:\n1. Отключите VPN (VPN направляет трафик на удалённый сервер вместо локальной сети Wi-Fi).\n2. Убедитесь, что оба телефона в одной Wi-Fi сети (или раздайте Wi-Fi с одного телефона на другой).\n3. Проверьте, что на втором телефоне включен экран и активна «Беспроводная отладка» (порт мог измениться).';
  }

  @override
  String get adbOutdatedNoPair =>
      'В системе установлен устаревший ADB (Ubuntu 20.04) без команды \"pair\" (Android 11+).\nОбновите ADB кнопкой ниже или выполните команду обновления в терминале.';

  @override
  String adbUpgradeSuccess(String version) {
    return '✅ ADB успешно обновлён до современной версии:\n$version';
  }

  @override
  String adbUpgradeError(String error) {
    return 'Ошибка обновления ADB: $error';
  }

  @override
  String get adbEnterIpPort => 'Укажите IP и порт (например 192.168.1.15:5555)';

  @override
  String adbWifiTimeout(String target) {
    return 'Таймаут подключения к $target. Проверьте IP, основной порт отладки по Wi-Fi и отсутствие изоляции клиентов (AP Isolation) в Wi-Fi сети.';
  }

  @override
  String adbResponsePrefix(String res) {
    return 'Ответ ADB: $res';
  }

  @override
  String get adbEnterIpPortAndCode =>
      'Укажите IP:порт и код сопряжения (6 цифр)';

  @override
  String get adbPairedSuccess =>
      '✅ Устройство успешно сопряжено! Теперь переключите режим на «Прямое подключение» и введите основной порт из «Отладки по Wi-Fi».';

  @override
  String adbPairTimeout(String target) {
    return 'Нет ответа от $target при сопряжении. Убедитесь, что окно с 6-значным кодом открыто на экране телефона, а в Wi-Fi сети нет изоляции клиентов (AP Isolation).';
  }

  @override
  String adbReconnectDone(String id) {
    return 'Сброс и повторное подключение $id выполнено';
  }

  @override
  String get adbServerRestarted => 'ADB сервер успешно перезапущен';

  @override
  String get adbNoTargetDevice =>
      'Целевое устройство не выбрано или не подключено';

  @override
  String get adbXiaomiRestricted =>
      'Ошибка Xiaomi: включите «Установка через USB» в «Настройках для разработчиков» на подключаемом телефоне.';

  @override
  String get adbHostInstallAndroidOnly =>
      'Локальная установка APK поддерживается только на Android';

  @override
  String adbHostInstallLaunched(String path) {
    return 'Запущен системный установщик Android для $path';
  }

  @override
  String adbEnvChecked(String version) {
    return '✅ ADB проверен и готов к работе:\n$version';
  }

  @override
  String devtoolsMatchesCount(int count) {
    return '$count совпадений';
  }

  @override
  String get devtoolsMatchesFound => 'Найденные совпадения:';

  @override
  String get devtoolsCopied => 'Скопировано!';

  @override
  String get devtoolsJsonFormatted => '✅ Валидный JSON успешно отформатирован';

  @override
  String get devtoolsJsonMinified => '⚡ JSON минифицирован в одну строку';

  @override
  String devtoolsJsonSyntaxError(String error) {
    return '❌ Ошибка синтаксиса JSON: $error';
  }

  @override
  String get devtoolsJwtInvalidFormat =>
      'Неверный формат JWT (ожидается 3 части через точку).';

  @override
  String devtoolsJwtDecodeError(String error) {
    return 'Ошибка декодирования токена: $error';
  }

  @override
  String get devtoolsJwtPasteHint => 'Вставьте JWT Токен';

  @override
  String devtoolsJwtExpired(String date) {
    return 'Токен ИСТЕК: $date';
  }

  @override
  String devtoolsJwtActiveUntil(String date) {
    return 'Токен АКТИВЕН до: $date';
  }

  @override
  String get devtoolsSourceText => 'Исходный текст';

  @override
  String get serversAndRun => 'Серверы и запуск';

  @override
  String get sftpEnterHost => 'Введите адрес сервера (Host / IP)';

  @override
  String sftpConnectError(String error) {
    return 'Ошибка подключения SSH/SFTP: $error';
  }

  @override
  String sftpNavigateError(String error) {
    return 'Ошибка перехода: $error';
  }

  @override
  String get sftpDisconnect => 'Отключиться';

  @override
  String get sftpConnectTitle => 'Подключение по SFTP';

  @override
  String get sftpConnectSubtitle => 'Удалённое управление файлами сервера';

  @override
  String get sftpConnecting => 'Подключение...';

  @override
  String get sftpConnectButton => 'Подключиться к серверу';

  @override
  String get sftpFolder => 'Папка';

  @override
  String sftpFileInfo(String name, String size) {
    return 'Файл: $name ($size)';
  }

  @override
  String get commandPalette => 'Палитра команд (Command Palette)';

  @override
  String get formatCode => 'Форматировать код';

  @override
  String get zenMode => 'Режим фокуса (Zen Mode)';

  @override
  String get exitZenMode => 'Выйти из Zen';

  @override
  String get editorCodeMode => 'Режим редактора (Код)';

  @override
  String get markdownPreview => 'Предпросмотр Markdown';

  @override
  String get aiChatAgent => 'AI Чат-Агент';

  @override
  String get saveCloseGoHome => 'Сохранить, закрыть проект и выйти домой';

  @override
  String get screenAndUsb => 'Экран и USB';

  @override
  String get nextGenIdeSubtitle => 'Среда разработки нового поколения';

  @override
  String get systemMonitoring => 'МОНИТОРИНГ СИСТЕМЫ';

  @override
  String get recentProjectsHeader => 'НЕДАВНИЕ ПРОЕКТЫ';

  @override
  String get noRecentProjects => 'Нет недавних проектов';

  @override
  String get gitStatusHeader => 'GIT СТАТУС';

  @override
  String branchLabel(String branch) {
    return 'Ветка: $branch';
  }

  @override
  String changedFilesCount(int count) {
    return 'Изменено файлов: $count';
  }

  @override
  String pathCopied(String name) {
    return 'Путь скопирован: $name';
  }

  @override
  String get quickSnippets => 'Быстрые сниппеты кода';

  @override
  String goToLineRange(int total) {
    return 'Перейти к строке (1–$total)';
  }

  @override
  String get lineNumberHint => 'Номер строки...';

  @override
  String get goToAction => 'Перейти';

  @override
  String get cursorLeft => 'Курсор влево';

  @override
  String get cursorRight => 'Курсор вправо';

  @override
  String get findInFileShortcut => 'Поиск в файле (Ctrl+F)';

  @override
  String get colorPickerTooltip => 'Выбрать цвет (Color Picker)';

  @override
  String get keyboardSoundTooltip => 'Звук клавиатуры (ASMR)';

  @override
  String get cleanBuildCache => 'Очистить кэш сборки';

  @override
  String get buildCacheAlreadyEmpty => 'Кэш сборки уже пуст';

  @override
  String get cleanBuildCacheTitle => 'Очистить кэш сборки?';

  @override
  String cleanBuildCacheConfirm(String size) {
    return 'Будут удалены только временные папки (build, .dart_tool, android/.gradle, android/app/build).\n\nОсвободится: $size\nИсходный код проекта не затрагивается.';
  }

  @override
  String cleanBuildCacheDone(String size) {
    return 'Кэш сборки очищен ($size)';
  }

  @override
  String get downloadFromGitMenu => 'Загрузить из Git (файл/папка)';

  @override
  String get insertAction => 'Вставить';

  @override
  String get minimizeWindow => 'Свернуть';

  @override
  String get restoreWindow => 'Восстановить';

  @override
  String get fullscreenWindow => 'На весь экран';

  @override
  String get previewScreenMode => 'Экран';

  @override
  String get previewPhoneMode => 'Телефон';

  @override
  String get previewTabletMode => 'Планшет';

  @override
  String get previewRotate => 'Поворот';

  @override
  String get previewAuto => 'Авто';

  @override
  String get wakelockEnabledMsg =>
      'Режим бодрствования активен (экран не погаснет во время сборки/команд)';

  @override
  String get wakelockDisabledMsg => 'Режим бодрствования выключен';

  @override
  String get terminalAppearanceTooltip => 'Фон, палитра и шрифт';

  @override
  String get terminalHubTooltip => 'Quantum Terminal Hub (ИИ, Пути, Процессы)';

  @override
  String selectedCharsCount(int count) {
    return 'Выделено символов: $count';
  }

  @override
  String get selectTextHint =>
      'Выделяйте текст прямо в терминале (зажмите или проведите)';

  @override
  String get emptyTerminalOutput => '(Пустой вывод терминала)';

  @override
  String get filterAll => 'Все';

  @override
  String get filterErrors => 'Ошибки';

  @override
  String get filterWarnings => 'Предупр.';

  @override
  String get filterInfo => 'Инфо';

  @override
  String get errorCopied => 'Ошибка скопирована';

  @override
  String get webStatic => 'Web (Статик)';

  @override
  String get autoReloadLabel => 'Авто-Reload';

  @override
  String get browserLabel => 'Браузер';

  @override
  String get apkNotBuiltYet =>
      'APK еще не собран. Сначала нажмите кнопку сборки APK.';

  @override
  String get apkOutdatedTitle => 'APK устарел';

  @override
  String apkOutdatedMessage(String fileName) {
    return 'Исходные файлы проекта были изменены после последней сборки APK ($fileName).\n\nРекомендуется пересобрать проект. Установить имеющийся файл прямо сейчас?';
  }

  @override
  String get installAnyway => 'Все равно установить';

  @override
  String installingApkWithoutAdb(String fileName, String size) {
    return 'Установка $fileName ($size)...';
  }

  @override
  String installStartedNatively(String method) {
    return 'Установка запущена нативно ($method)';
  }

  @override
  String installErrorMsg(String message) {
    return 'Ошибка установки: $message';
  }

  @override
  String get buildDoctorLabel => 'Доктор SDK';

  @override
  String get acceleratorsLabel => 'Ускорители';

  @override
  String get selectBuildLabel => 'Выбрать сборку ▾';

  @override
  String get buildCommandsTitle => 'Команды сборки';

  @override
  String get buildProfileTooltip => 'Профиль сборки';

  @override
  String get buildProfileTurbo => 'Турбо';

  @override
  String get buildProfileSafe => 'Безоп.';

  @override
  String get buildProfileTurboDesc => 'Турбо (ccache+mold)';

  @override
  String get buildProfileSafeDesc => 'Безопасный (Anti-Crash)';

  @override
  String get buildWebToApk => 'Собрать APK (Web→APK)';

  @override
  String errorDiagnosticsCount(int count) {
    return 'Диагностика ошибок ($count)';
  }

  @override
  String tipPrefix(String tip) {
    return '💡 Совет: $tip';
  }

  @override
  String get sendTextToPhoneTitle => 'Ввод текста на телефон';

  @override
  String get enterTextToSendHint => 'Введите текст для отправки...';

  @override
  String get sendAction => 'Отправить';

  @override
  String get noCompiledApksFound =>
      'Скомпилированные APK файлы не найдены.\nСначала соберите проект через кнопку «Собрать APK» в терминале.';

  @override
  String get installApkOnPhoneTitle => 'Установить APK на телефон';

  @override
  String get selectApkToInstallViaAdb =>
      'Выберите файл для установки через USB/ADB:';

  @override
  String installingApkOnDevice(String name, String device) {
    return 'Установка $name на $device...';
  }

  @override
  String noLogcatEntriesForFilter(String level) {
    return 'Нет записей logcat для фильтра $level';
  }

  @override
  String logcatFetchError(String error) {
    return 'Ошибка получения logcat: $error';
  }

  @override
  String get wifiAdbConnectTitle => 'Wi-Fi подключение ADB';

  @override
  String get directConnection => 'Прямое подключение';

  @override
  String get pairingAndroid11 => 'Сопряжение (Android 11+)';

  @override
  String get ipAddressLabel => 'IP адрес';

  @override
  String get pairingPortLabel => 'Порт сопряжения';

  @override
  String get portLabel => 'Порт';

  @override
  String get pairingCode6Digits => 'Код сопряжения (6 цифр)';

  @override
  String get enterIpPortCodeError =>
      'Введите IP, порт сопряжения и 6-значный код';

  @override
  String get enterIpPortError => 'Введите IP адрес и порт подключения';

  @override
  String get pairingInProgress => 'Выполняется сопряжение...';

  @override
  String connectingToTarget(String target) {
    return 'Подключение к $target...';
  }

  @override
  String pairingNextStepHint(String result) {
    return '$result\nТеперь введите основной порт отладки по Wi-Fi и нажмите «Подключить».';
  }

  @override
  String get pairAction => 'Сопрячь';

  @override
  String get connectAction => 'Подключить';

  @override
  String get noDevicesConnected => 'Нет подключенных устройств';

  @override
  String get selectDevice => 'Выберите устройство';

  @override
  String get connectUsbOtgTooltip => 'Подключить USB (OTG кабель)';

  @override
  String get connectWifiTooltip => 'Подключить по Wi-Fi';

  @override
  String get installBuiltApkTooltip => 'Установить собранный APK на телефон';

  @override
  String get fixAdbTooltip => 'Починить и проверить ADB (Fix ADB)';

  @override
  String get refreshDevicesTooltip => 'Обновить список устройств';

  @override
  String get connectPhoneInstructionsTitle =>
      'Подключите телефон по проводу или Wi-Fi';

  @override
  String get connectPhoneInstructionsBody =>
      'Для показа экрана (Mirroring), кликов и установки APK на второй телефон:\n\n1. Соедините телефоны кабелем Type-C (OTG).\n2. Подтвердите системное окно Android «Разрешить доступ к USB-устройству».\n3. На подключаемом телефоне включите «Отладку по USB» в настройках разработчика.\n4. Либо подключитесь по Wi-Fi к одной сети.';

  @override
  String get connectViaUsbOtg => 'Подключить по USB (OTG)';

  @override
  String get viaWifiAction => 'По Wi-Fi';

  @override
  String get rsaConfirmationRequired => 'Требуется подтверждение RSA-ключа';

  @override
  String get rsaConfirmationInstructions =>
      'Разблокируйте экран второго телефона.\nВ появившемся диалоге Android отметьте «Всегда разрешать с этого компьютера» и нажмите ОК.';

  @override
  String get checkStatusAction => 'Проверить статус';

  @override
  String deviceOfflineTitle(String id) {
    return 'Телефон в статусе Оффлайн ($id)';
  }

  @override
  String get deviceOfflineInstructions =>
      'Переподключите кабель Type-C или нажмите кнопку повторного подключения USB.';

  @override
  String get reconnectUsbAction => 'Переподключить USB';

  @override
  String capturingScreen(String title) {
    return 'Захват экрана $title...';
  }

  @override
  String get pauseStreamTooltip => 'Пауза трансляции';

  @override
  String get resumeStreamTooltip => 'Возобновить трансляцию';

  @override
  String get takeScreenshotTooltip => 'Сделать скриншот в проект';

  @override
  String screenshotSaved(String path) {
    return 'Скриншот сохранён:\n$path';
  }

  @override
  String screenshotError(String error) {
    return 'Ошибка скриншота: $error';
  }

  @override
  String get refreshRateTooltip => 'Частота обновления';

  @override
  String get fpsFast => '5 FPS (быстро)';

  @override
  String get fpsStandard => '2 FPS (стандарт)';

  @override
  String get fpsEco => '1 FPS (эконом)';

  @override
  String get navBackTooltip => 'Назад (Back)';

  @override
  String get navHomeTooltip => 'Домой (Home)';

  @override
  String get navRecentsTooltip => 'Недавние приложения (Recents)';

  @override
  String get navTextInputTooltip => 'Ввод текста';

  @override
  String get navVolumeDownTooltip => 'Громкость -';

  @override
  String get navVolumeUpTooltip => 'Громкость +';

  @override
  String get navPowerTooltip => 'Питание (Вкл/Выкл экран)';

  @override
  String get logcatFilterHint => 'Фильтр по тексту, тегу или PID...';

  @override
  String get logcatAllLevels => 'Все уровни';

  @override
  String get logcatErrorsLevel => 'Ошибки (E)';

  @override
  String get logcatWarningsLevel => 'Предупреждения (W)';

  @override
  String get logcatInfoLevel => 'Инфо (I)';

  @override
  String get logcatDebugLevel => 'Отладка (Д)';

  @override
  String get stopLiveStreamTooltip => 'Остановить live-поток';

  @override
  String get startLiveStreamTooltip => 'Запустить live-поток';

  @override
  String get clearDeviceLogsTooltip =>
      'Очистить логи устройства (adb logcat -c)';

  @override
  String get copyAllLogsTooltip => 'Скопировать все логи';

  @override
  String get logsCopiedToClipboard => 'Логи скопированы в буфер обмена';

  @override
  String get waitingForNewLogs => 'Ожидание новых логов...';

  @override
  String get logsEmptyTapPlay => 'Логи пусты. Нажмите Play для старта.';

  @override
  String get buildFailedTitle => 'Сборка не удалась';

  @override
  String get buildSucceededTitle => 'Сборка готова';

  @override
  String get buildInProgressTitle => 'Идёт сборка…';

  @override
  String gradleQuietHeartbeat(int seconds) {
    return 'Gradle работает, нет вывода $seconds с — это нормально для долгих этапов';
  }

  @override
  String get sizeInspectorLabel => 'Инспектор размера';

  @override
  String get workspaceDirNotSelected => 'Рабочая директория не выбрана';

  @override
  String get selectValidKeystoreFile => 'Выберите корректный файл ключа (.jks)';

  @override
  String keyCopiedToAndroid(String fileName) {
    return '✓ Ключ $fileName скопирован в android/ и android/app/';
  }

  @override
  String get keyPropertiesCreated =>
      '✓ Создан файл android/key.properties с вашими паролями';

  @override
  String get projectReadyForReleaseApk =>
      '✓ Проект готов к автоматической сборке Release APK!';

  @override
  String keyConfiguredInProject(String fileName) {
    return '✓ Ключ $fileName успешно настроен в проекте!';
  }

  @override
  String keyConfigError(String error) {
    return 'Ошибка настройки ключа: $error';
  }

  @override
  String get applyKeyToProjectButton =>
      'Применить ключ к проекту (Настроить key.properties)';

  @override
  String get buildTargetDialogTitle => 'Выбор сборки и ресурсов';

  @override
  String projectLabel(String name) {
    return 'Проект: $name';
  }

  @override
  String get buildTargetDialogSubtitle =>
      'Настройка целевой архитектуры и оптимизация ядер';

  @override
  String get deviceHardwareResources => 'Аппаратные ресурсы устройства';

  @override
  String cpuCoresCount(int count) {
    return '$count ядер CPU';
  }

  @override
  String get memoryLabel => 'Память';

  @override
  String memoryFreeOfTotal(int free, int total) {
    return '$free MB свободно / $total MB';
  }

  @override
  String get gradleWorkersLabel => 'Воркеров Gradle';

  @override
  String workersOfCoresJvm(int workers, int cores, int heapMb) {
    return '$workers из $cores ядер (JVM ${heapMb}M)';
  }

  @override
  String get performanceProfileLabel => 'Профиль производительности:';

  @override
  String get build4xFaster => 'Сборка в 4x быстрее';

  @override
  String workersCountLabel(int count) {
    return '$count воркеров';
  }

  @override
  String get modeTurboMax => 'Турбо (Макс)';

  @override
  String get modeAutoBalanced => 'Авто (Баланс)';

  @override
  String get modeEco2Cores => 'Эко (2 ядра)';

  @override
  String get targetArchAndFormat => 'Целевая архитектура и формат:';

  @override
  String get commandCopiedToClipboard => 'Команда скопирована в буфер';

  @override
  String get startBuildButton => 'Запустить сборку';

  @override
  String get targetArm64D8Title => 'APK ARM64 с D8 (Быстрый · без R8)';

  @override
  String get targetArm64D8Desc =>
      'Ультра-быстрая релизная сборка APK на чистом D8 без R8-сжатия (в 2 раза быстрее и меньше ОЗУ).';

  @override
  String get targetArm64D8Badge => '⚡ D8 Быстрый · 2.5 мин';

  @override
  String get targetArm64R8Title => 'APK ARM64 с R8 (64-бит · сжатие)';

  @override
  String get targetArm64R8Desc =>
      'Релизный APK с полным R8-сжатием кода и ресурсов для современных Android.';

  @override
  String get targetArm64R8Badge => 'R8 Release · 4-8 мин';

  @override
  String get targetAabD8Title => 'AppBundle AAB с D8 (Быстрый · без R8)';

  @override
  String get targetAabD8Desc =>
      'Быстрая сборка AAB для Google Play на чистом D8 без ожидания R8 (в 2 раза быстрее).';

  @override
  String get targetAabD8Badge => '⚡ Google Play D8 · 4 мин';

  @override
  String get targetAabR8Title => 'AppBundle AAB с R8 (Google Play · сжатие)';

  @override
  String get targetAabR8Desc =>
      'Бандл для публикации в Google Play Store с полным R8-сжатием и минификацией.';

  @override
  String get targetArm32Title => 'APK ARMv7 (32-бит)';

  @override
  String get targetArm32Desc =>
      'Для старых смартфонов и устройств с 32-битной архитектурой.';

  @override
  String get targetX8664Desc =>
      'Для эмуляторов Android Studio, Genymotion и x86 планшетов/ПК.';

  @override
  String get targetX8664Badge => 'Эмуляторы';

  @override
  String get targetSplitTitle => 'Split APKs (все архитектуры)';

  @override
  String get targetSplitDesc =>
      'Генерирует 3 раздельных APK (arm64, armv7, x86_64) в корне проекта.';

  @override
  String get targetSplitBadge => '3 файла APK';

  @override
  String get targetDebugDesc =>
      'Отладочная сборка для быстрой проверки с горячей перезагрузкой.';

  @override
  String get targetDebugBadge => 'Отладка';

  @override
  String get hubTabAiAssistant => 'AI Помощник';

  @override
  String get hubTabInsertPath => 'Вставить путь';

  @override
  String get hubTabHistory => 'История';

  @override
  String get hubTabProcesses => 'Процессы';

  @override
  String get terminalErrorDetected => 'В терминале обнаружена ошибка!';

  @override
  String get analyzeWithAi => 'Разобрать с ИИ';

  @override
  String get naturalLangCmdGen => 'Генератор команд на естественном языке:';

  @override
  String get cmdGenHint =>
      'Например: собери apk для всех архитектур или очисти кэш...';

  @override
  String get quickSmartScenarios => 'Быстрые умные сценарии:';

  @override
  String get searchProjectFilesHint => 'Поиск файлов в проекте...';

  @override
  String get insertIntoTerminal => 'Вставить в терминал';

  @override
  String get editInMicro => 'Редактировать в Micro';

  @override
  String get searchCmdHistoryHint => 'Поиск по истории команд...';

  @override
  String get executeCmd => 'Выполнить';

  @override
  String get emergencyKillBgTasks => 'Экстренное завершение фоновых задач:';

  @override
  String get killGradleDaemons => 'Завершить демоны Gradle';

  @override
  String get killGradleDaemonsDesc =>
      'Освобождает 1.5–3 GB памяти от зависших Gradle Daemons';

  @override
  String get killNodeProcesses => 'Завершить процессы Node.js';

  @override
  String get killNodeProcessesDesc =>
      'Убивает зависшие локальные серверы и фоновые скрипты';

  @override
  String get cleanRamAndDiskCache => 'Очистить кэш RAM и диска';

  @override
  String get cleanRamAndDiskCacheDesc =>
      'Вызывает sync, drop_caches и apt-get clean';

  @override
  String get interactiveTuiTools => 'Интерактивные TUI инструменты:';

  @override
  String get touchEditor => 'Тач-редактор';

  @override
  String get cpuMonitor => 'Монитор CPU';

  @override
  String get buildApkArm64Chip => 'Сборка APK ARM64 ⚡ (64-бит)';

  @override
  String get buildApkArmv7Chip => 'Сборка APK ARMv7 (32-бит)';

  @override
  String get buildApkX8664Chip => 'Сборка APK x86_64';

  @override
  String get buildAabChip => 'Сборка AppBundle (AAB Google Play)';

  @override
  String get buildSplitApksChip => 'Сборка Split APKs (v7/v8/x64)';

  @override
  String get visualGitLazygit => 'Визуальный Git (Lazygit)';

  @override
  String get touchEditorMicro => 'Сенсорный редактор (Micro)';

  @override
  String get systemDoctorChip => 'Диагностика системы (Doctor)';

  @override
  String get openProjectFilesSubtitle => 'Открыть файлы проекта';

  @override
  String get addFileToProjectSubtitle => 'Добавить файл в проект';

  @override
  String get phoneControlMirrorSubtitle => 'Управление телефоном и трансляция';

  @override
  String get cliAndBuildSubtitle => 'Командная строка и сборка';

  @override
  String get installingApkEllipsis => 'Установка APK...';

  @override
  String get installedSuccessCheck => '✓ Успешно установлено';

  @override
  String installErrorWithMsg(String message) {
    return 'Ошибка установки: $message';
  }

  @override
  String shareBuildText(String fileName) {
    return 'Сборка QuantumIDE: $fileName';
  }

  @override
  String shareFileError(String error) {
    return 'Не удалось поделиться файлом: $error';
  }

  @override
  String get appBundleReadyTitle => 'Google Play AppBundle готов';

  @override
  String get apkBuildFinishedTitle => 'Сборка APK завершена';

  @override
  String sizeStatLabel(String size) {
    return 'Размер: $size';
  }

  @override
  String timeStatLabel(String duration) {
    return 'Время: $duration';
  }

  @override
  String get pathCopiedToClipboard => 'Путь скопирован в буфер';

  @override
  String get installingEllipsis => 'Установка...';

  @override
  String get shareAction => 'Поделиться';

  @override
  String get appSizeInspectorTitle =>
      'Инспектор размера пакета (App Size Inspector)';

  @override
  String get analyzingArchive => 'Анализ состава архива...';

  @override
  String get failedToAnalyzePackage =>
      'Не удалось проанализировать структуру пакета';

  @override
  String get nativeLibsSo => 'Нативные библиотеки (.so)';

  @override
  String get dexBytecode => 'Код DEX (байт-код)';

  @override
  String get assetsAndAiModels => 'Ассеты & AI модели';

  @override
  String get resourcesUiImages => 'Ресурсы (UI & картинки)';

  @override
  String get manifestAndSignature => 'Манифест и подпись';

  @override
  String get largestFilesInArchive => 'Самые крупные файлы внутри архива:';

  @override
  String get tipSplitPerAbi =>
      'Разделите APK по ABI (`flutter build apk --split-per-abi`). Это уменьшит размер каждого APK на 50-65% за счёт исключения чужих процессоров.';

  @override
  String get tipR8Minify =>
      'Включите R8 минификацию (`minifyEnabled true`, `shrinkResources true`) в `build.gradle`, чтобы удалить неиспользуемый код плагинов.';

  @override
  String get tipHeavyAssets =>
      'Тяжёлые модели или ассеты обнаружены в assets/. Рекомендуется загружать нейросети по требованию или квантовать веса в INT8.';

  @override
  String get tipBuildSizeOptimal =>
      'Размер сборки находится в оптимальных пределах.';

  @override
  String get sizeOptimizationTips => 'Советы по оптимизации размера:';

  @override
  String get enterRepoOwnerRepoError =>
      'Введите репозиторий в формате «владелец/репозиторий»';

  @override
  String get pathIsFileNotFolder =>
      'Указанный путь является отдельным файлом, а не папкой';

  @override
  String get failedToLoadRepoContents =>
      'Не удалось загрузить содержимое репозитория';

  @override
  String downloadingFileProgress(String fileName) {
    return 'Скачивание $fileName...';
  }

  @override
  String fileSavedInSubdir(String fileName, String subDir) {
    return '✓ Файл $fileName успешно сохранён в $subDir/!';
  }

  @override
  String downloadErrorMsg(String error) {
    return 'Ошибка скачивания: $error';
  }

  @override
  String get couldNotDownload => 'Не удалось скачать';

  @override
  String downloadingFolderProgress(String folderName) {
    return 'Скачивание папки $folderName...';
  }

  @override
  String downloadedFilesProgress(int count, String current) {
    return 'Скачано $count файлов ($current)...';
  }

  @override
  String folderSavedSuccess(String folderName, int count) {
    return '✓ Папка $folderName ($count файлов) успешно сохранена!';
  }

  @override
  String folderDownloadError(String error) {
    return 'Ошибка скачивания папки: $error';
  }

  @override
  String get folderEmptyOrNetworkError => 'Папка пуста или ошибка сети';

  @override
  String get downloadFromGitTitle => 'Загрузить из Git (файл или папка)';

  @override
  String get repoOwnerRepoLabel => 'Репозиторий (owner/repo):';

  @override
  String get repoHintExample => 'например: flutter/flutter или user/repo';

  @override
  String get branchFieldLabel => 'Ветка:';

  @override
  String get openAction => 'Открыть';

  @override
  String get myReposLabel => 'Мои репозитории: ';

  @override
  String get saveToProjectFolderLabel => 'Сохранять в папку проекта: ';

  @override
  String get projectRootSubdirHint =>
      'корень проекта (или введите подпапку, напр. lib/models)';

  @override
  String get backAction => 'Назад';

  @override
  String get loadingGithubFiles => 'Загрузка файлов из GitHub...';

  @override
  String get enterRepoAndTapOpen => 'Введите репозиторий и нажмите «Открыть»';

  @override
  String get folderEmptyOrNotLoaded => 'Папка пуста или файлы ещё не загружены';

  @override
  String get downloadFolderBtn => 'Папку';

  @override
  String get downloadFileBtn => 'Файл';

  @override
  String get chatExportedCopied =>
      'Весь чат, размышления и логи инструментов скопированы';

  @override
  String attachFileFailed(String error) {
    return 'Не удалось прикрепить файл: $error';
  }

  @override
  String get scrollToBottomLabel => 'Вниз';

  @override
  String get newChatTooltip => 'Новый чат';

  @override
  String get chatHistoryTitle => 'История чатов';

  @override
  String get moreTooltip => 'Ещё';

  @override
  String get copyFullChatTooltip => 'Копировать весь чат и логи';

  @override
  String get mcpServersLabel => 'MCP-серверы';

  @override
  String get apiProvidersLabel => 'API провайдеры';

  @override
  String get clearChatTooltip => 'Очистить чат';

  @override
  String get collapseTooltip => 'Свернуть';

  @override
  String get expandTooltip => 'Развернуть';

  @override
  String get editingMessageBanner => 'Редактирование сообщения';

  @override
  String get hideFileFromContext => 'Скрыть файл из контекста';

  @override
  String get describeTaskForAgentHint => 'Опишите задачу для агента...';

  @override
  String get askAboutCodeHint => 'Спросите о коде или проекте...';

  @override
  String get attachFileTooltip => 'Прикрепить файл';

  @override
  String get attachPhotoTooltip => 'Прикрепить фото';

  @override
  String get stopGenerationTooltip => 'Остановить генерацию';

  @override
  String get agentModeTooltip =>
      'Режим Agent (правит файлы и запускает команды)';

  @override
  String get askModeTooltip => 'Режим Ask (только ответы без правки файлов)';

  @override
  String get connectApiLabel => 'Подключить API';

  @override
  String get tokenUsageAndLimitsTooltip => 'Использование токенов и лимиты';

  @override
  String get tokenTelemetryTitle => 'Телеметрия токенов и лимиты';

  @override
  String get refreshOpenRouterLimits => 'Обновить лимиты OpenRouter';

  @override
  String get promptTokensLabel => 'Входные токены (Prompt)';

  @override
  String get completionTokensLabel => 'Выходные токены (Completion)';

  @override
  String get totalSessionTokensLabel => 'Всего за сессию';

  @override
  String get sessionCostLabel => 'Стоимость сессии';

  @override
  String spentTotalAndToday(String total, String daily) {
    return 'Потрачено всего: \$$total • Сегодня: \$$daily';
  }

  @override
  String remainingLimitLabel(String remaining) {
    return 'Остаток лимита: \$$remaining';
  }

  @override
  String freeRequestsTodayLabel(int remaining, int limit) {
    return 'Бесплатные запросы сегодня: $remaining / $limit';
  }

  @override
  String get selectModelTitle => 'Выбор модели';

  @override
  String get refreshModelsTooltip => 'Обновить список моделей';

  @override
  String allModelsCount(int count) {
    return 'Все ($count)';
  }

  @override
  String freeModelsCount(int count) {
    return 'Бесплатные ($count)';
  }

  @override
  String get configureApiButton => 'Настроить API';

  @override
  String get undoAction => 'Отменить';

  @override
  String get acceptAction => 'Принять';

  @override
  String get undoFileTooltip => 'Отменить файл';

  @override
  String get acceptFileTooltip => 'Принять файл';

  @override
  String get connectAiProviderTitle => 'Подключите AI-провайдера';

  @override
  String get connectAiProviderDesc =>
      'Добавьте API-ключ OpenRouter, Gemini, OpenAI, Anthropic или локальный OpenAI-совместимый сервер, чтобы начать работу с Roxum AI.';

  @override
  String get configureApiOpenRouterBtn => 'Настроить API / OpenRouter';

  @override
  String get roxumAgentEmptyDesc =>
      'Читает файлы, правит код с diff-предпросмотром, проверяет диагностику и запускает команды.';

  @override
  String get roxumAskEmptyDesc =>
      'Отвечает на вопросы по коду и архитектуре без изменения файлов.';

  @override
  String get copyAction => 'Копировать';

  @override
  String get editAction => 'Редактировать';

  @override
  String get retryAction => 'Повторить';

  @override
  String appliedToFile(String fileName) {
    return 'Применено в $fileName';
  }

  @override
  String get continueExecutionPrompt =>
      'Продолжи выполнение задачи с того места, где остановился, и доведи её до конца.';

  @override
  String get continueExecutionBtn => 'Продолжить выполнение';

  @override
  String get retryResponseTooltip => 'Повторить ответ';

  @override
  String get copyResponseTooltip => 'Копировать ответ';

  @override
  String get responseCopied => 'Ответ скопирован';

  @override
  String get editAndSendAction => 'Редактировать и отправить';

  @override
  String get retryRequestAction => 'Повторить запрос';

  @override
  String get roxumToolsAndKernelTitle => 'Инструменты и Ядро Roxum Agent';

  @override
  String get rootAccessNotFoundWarning =>
      'Root-доступ (su) не обнаружен, но режим Своего ядра включён.';

  @override
  String get customKernelRootTitle =>
      'Своё ядро (Root — без скачивания Ubuntu)';

  @override
  String get customKernelActiveDesc =>
      'Активно: команды и терминал работают напрямую на ядре устройства (Root/su)';

  @override
  String get customKernelDisabledDesc =>
      'Выключено: используется песочница Ubuntu 24.04 (PRoot)';

  @override
  String get coreIdeToolsHeader => 'ОСНОВНЫЕ ИНСТРУМЕНТЫ IDE';

  @override
  String get extraToolsHeader => 'ДОПОЛНИТЕЛЬНЫЕ ИНСТРУМЕНТЫ';

  @override
  String messagesCountSubtitle(int count) {
    return '$count сообщений';
  }

  @override
  String get deleteChatTooltip => 'Удалить чат';

  @override
  String get providersAndApiTitle => 'Провайдеры и API';

  @override
  String get checkLimitsBtn => 'Проверить лимиты';

  @override
  String keyLabel(String label) {
    return 'Ключ: $label';
  }

  @override
  String get localAiCustomOpenAiTitle => 'Локальный ИИ / Custom OpenAI';

  @override
  String get serverUrlHintLabel =>
      'URL сервера (напр. http://10.61.156.225:8080/v1)';

  @override
  String get bearerTokenLabel => 'Bearer Token / API Key (если нужен)';

  @override
  String get autoFindModelsBtn => 'Найти модели автоматически';

  @override
  String get otherCloudProvidersTitle => 'Другие облачные провайдеры';

  @override
  String get noChangedFilesToAnalyze => 'Нет изменённых файлов для анализа';

  @override
  String get tokenRemoteBtn => 'Токен / Remote';

  @override
  String get runningGitOperation => 'Выполняется операция Git...';

  @override
  String get connectGithubBtn => 'Подключить GitHub';

  @override
  String get gitAndVersionControlTitle => 'GIT И КОНТРОЛЬ ВЕРСИЙ';

  @override
  String get createNewBranchTooltip => 'Создать новую ветку';

  @override
  String get openCommitGraphTooltip => 'Открыть граф коммитов и веток';

  @override
  String get refreshGitStatusTooltip => 'Обновить статус Git';

  @override
  String get moreGitCommandsTooltip => 'Дополнительные команды Git';

  @override
  String get stashChangesAction => 'Спрятать в Stash';

  @override
  String get downloadFromGithubAction => 'Скачать из GitHub';

  @override
  String get gitSettingsTokenAction => 'Настройки Git / Токен';

  @override
  String get gitCheatsheetAction => 'Шпаргалка по Git';

  @override
  String get syncActionTooltip => 'Pull + Push в одно действие';

  @override
  String get fetchActionTooltip =>
      'Проверить обновления на сервере (git fetch)';

  @override
  String get pullActionTooltip =>
      'Скачать изменения (долгое нажатие — Pull --rebase)';

  @override
  String get pushActionTooltip =>
      'Отправить коммиты (долгое нажатие — Force Push)';

  @override
  String get gitTabChanges => 'Изменения';

  @override
  String get gitTabHistory => 'История';

  @override
  String get gitTabBranches => 'Ветки';

  @override
  String get gitTabReleases => 'Релизы';

  @override
  String commitMsgStagedHint(int count) {
    return 'Сообщение коммита ($count в индексе)...';
  }

  @override
  String get commitMsgAutoHint =>
      'Сообщение коммита (или оставьте автоописание)...';

  @override
  String get generateCommitMsgTooltip =>
      'Сгенерировать сообщение коммита по изменениям';

  @override
  String commitStagedBtn(int count) {
    return 'Коммит ($count)';
  }

  @override
  String commitAllBtn(int count) {
    return 'Коммит все ($count)';
  }

  @override
  String get commitAndPushBtn => 'Коммит + Push';

  @override
  String get filterChangedFilesHint => 'Фильтр изменённых файлов...';

  @override
  String mergeConflictsHeader(int count) {
    return 'КОНФЛИКТЫ СЛИЯНИЯ ($count)';
  }

  @override
  String get markResolvedTooltip => 'Отметить решённым (git add)';

  @override
  String stagedHeader(int count) {
    return 'В ИНДЕКСЕ ($count)';
  }

  @override
  String get unstageAllBtn => 'Снять все';

  @override
  String get stagedEmptyHint =>
      'Индекс пуст — отметьте файлы «+» ниже или нажмите «Коммит все».';

  @override
  String get openFileInEditorTooltip => 'Открыть файл в редакторе';

  @override
  String get unstageTooltip => 'Убрать из индекса (Unstage)';

  @override
  String workingChangesHeader(int count) {
    return 'ИЗМЕНЕНИЯ ($count)';
  }

  @override
  String get discardAllTooltip => 'Откатить все изменения';

  @override
  String get stageAllBtn => 'В индекс все';

  @override
  String get addToGitignoreTooltip => 'Добавить в .gitignore';

  @override
  String get discardFileTooltip => 'Откатить изменения в файле (Discard)';

  @override
  String get stageFileTooltip => 'Добавить в индекс (Stage)';

  @override
  String showing150OfFiles(int count) {
    return 'Показано 150 из $count файлов. Добавьте build/ и .dart_tool/ в .gitignore';
  }

  @override
  String get workingTreeCleanTitle => 'Рабочая копия чиста';

  @override
  String noUncommittedChangesOnBranch(String branch) {
    return 'На ветке «$branch» нет незакоммиченных правок.';
  }

  @override
  String pushCommitsCount(int count) {
    return 'Отправить $count коммит(ов)';
  }

  @override
  String pullCommitsCount(int count) {
    return 'Скачать $count коммит(ов)';
  }

  @override
  String popStashCount(int count) {
    return 'Вернуть Stash ($count)';
  }

  @override
  String get newBranchBtn => 'Новая ветка';

  @override
  String get viewDiffAction => 'Просмотреть изменения (Diff)';

  @override
  String get openInCodeEditorAction => 'Открыть в редакторе кода';

  @override
  String get discardChangesAction => 'Откатить изменения (Discard)';

  @override
  String get resetFileToLastCommitSubtitle =>
      'Сбросить файл к состоянию последнего коммита';

  @override
  String get copyRelativePathAction => 'Скопировать относительный путь';

  @override
  String pathCopiedValue(String path) {
    return 'Путь скопирован: $path';
  }

  @override
  String get searchCommitsHint => 'Поиск по коммитам, SHA, автору, тегам...';

  @override
  String get graphBtnLabel => 'Граф';

  @override
  String get commitsNotFound => 'Коммиты не найдены';

  @override
  String get copyFullShaTooltip => 'Скопировать полный SHA';

  @override
  String get shaCopiedToClipboard => 'SHA скопирован в буфер обмена';

  @override
  String get revertActionLabel => 'Revert (обратить)';

  @override
  String get branchFromHereLabel => 'Ветка отсюда';

  @override
  String get tagCommitLabel => 'Тег на коммит';

  @override
  String get resetToCommitLabel => 'Reset к коммиту...';

  @override
  String affectedFilesHeader(int count) {
    return 'ЗАТРОНУТЫЕ ФАЙЛЫ ($count)';
  }

  @override
  String get fullCommitDiffHeader => 'ПОЛНЫЙ DIFF КОММИТА';

  @override
  String get loadingDiffEllipsis => 'Загрузка diff...';

  @override
  String get searchBranchesHint => 'Поиск по веткам...';

  @override
  String get newShortBtn => 'Новая';

  @override
  String get remoteRepoNotConnected => 'Удалённый репозиторий не подключён';

  @override
  String get renameCurrentBranchTooltip => 'Переименовать текущую ветку';

  @override
  String pushCountBtn(int count) {
    return 'Отправить ($count)';
  }

  @override
  String get pushBranchBtn => 'Отправить ветку';

  @override
  String get branchTreeBtn => 'Дерево веток';

  @override
  String localBranchesHeader(int count) {
    return 'ЛОКАЛЬНЫЕ ВЕТКИ ($count)';
  }

  @override
  String get branchesNotFound => 'Ветки не найдены';

  @override
  String get currentBranchHeadSubtitle => 'Текущая ветка (HEAD)';

  @override
  String get tapToSwitchSubtitle => 'Нажмите для переключения';

  @override
  String get switchBranchBtn => 'Переключить';

  @override
  String mergeIntoCurrentTooltip(String branch, String current) {
    return 'Влить $branch в текущую ветку ($current)';
  }

  @override
  String deleteBranchTooltip(String branch) {
    return 'Удалить ветку $branch';
  }

  @override
  String remoteBranchesHeader(int count) {
    return 'УДАЛЁННЫЕ ВЕТКИ ($count)';
  }

  @override
  String stashStorageHeader(int count) {
    return 'STASH / ХРАНИЛИЩЕ ($count)';
  }

  @override
  String get stashEmptyDesc =>
      'Список Stash пуст. Временное хранилище позволяет отложить правки перед переключением ветки.';

  @override
  String onBranchLabel(String branch) {
    return 'на $branch';
  }

  @override
  String get remoteOriginTitle => 'Удалённый репозиторий (Origin)';

  @override
  String get changeActionBtn => 'Изменить';

  @override
  String get remoteOriginNotSet =>
      'Remote origin не задан. Нажмите «Изменить», чтобы подключить GitHub.';

  @override
  String authorLabel(String name, String email) {
    return 'Автор: $name <$email>';
  }

  @override
  String githubConnectedUser(String user) {
    return 'GitHub подключён$user';
  }

  @override
  String get githubTokenNotConnected => 'GitHub токен не подключён';

  @override
  String get signInBtn => 'Войти';

  @override
  String get releaseAndCloudBuildTitle => 'Релиз и облачная сборка APK';

  @override
  String get releaseAndCloudBuildDesc =>
      'Создаёт семантический Git-тег (vX.Y.Z) и пушит в GitHub для запуска GitHub Actions.';

  @override
  String get releaseAndApkBtn => 'Выпустить релиз + APK';

  @override
  String get addTagBtn => '+ Тег';

  @override
  String versionTagsHeader(int count) {
    return 'ТЕГИ ВЕРСИЙ ($count)';
  }

  @override
  String get noTagsCreatedYet => 'Теги ещё не созданы';

  @override
  String deleteTagTooltip(String tag) {
    return 'Удалить тег $tag';
  }

  @override
  String get switchAndMergeBranchesTitle => 'Переключение и слияние веток';

  @override
  String get createBranchBtn => 'Создать ветку';

  @override
  String get mergeIntoCurrentBtn => 'Merge в текущую';

  @override
  String newBranchFromRefTitle(String ref) {
    return 'Новая ветка от $ref';
  }

  @override
  String get createNewBranchTitle => 'Создать новую ветку';

  @override
  String get branchNameExampleHint => 'Например: feat/new-ui или fix/auth';

  @override
  String get createAndSwitchBtn => 'Создать и перейти';

  @override
  String get renameBranchTitle => 'Переименовать ветку';

  @override
  String get renameBtn => 'Переименовать';

  @override
  String deleteBranchQuestion(String branch) {
    return 'Удалить ветку $branch?';
  }

  @override
  String get localBranchWillBeDeleted => 'Локальная ветка будет удалена.';

  @override
  String get deleteBtn => 'Удалить';

  @override
  String resetToCommitTitle(String hash) {
    return 'Reset к коммиту $hash';
  }

  @override
  String get resetSoftSubtitle =>
      'Переместить HEAD, но оставить все изменения в Индексе (Staged)';

  @override
  String get resetMixedSubtitle =>
      'Переместить HEAD и оставить файлы изменёнными в Рабочей копии';

  @override
  String get resetHardSubtitle =>
      'Полностью откатить код к этому коммиту (несохранённые правки удалятся!)';

  @override
  String get stashChangesDialogTitle => 'Спрятать изменения в Stash';

  @override
  String get stashDescOptionalHint => 'Описание Stash (необязательно)...';

  @override
  String get toStashBtn => 'В Stash';

  @override
  String get noDiffData => 'Нет данных diff';

  @override
  String get gitAndGithubSettingsTitle => 'Настройки Git и GitHub';

  @override
  String get createOnGithubTab => 'Создать на GitHub';

  @override
  String get existingUrlTab => 'Существующий URL';

  @override
  String get githubPatLabel => 'GitHub Персональный токен (PAT):';

  @override
  String get githubPatDesc =>
      'Нужен для отправки кода и создания репозиториев (права repo и workflow).';

  @override
  String get pasteFromClipboardTooltip => 'Вставить из буфера';

  @override
  String tokenValidMsg(String login) {
    return '✓ Токен валиден (@$login)';
  }

  @override
  String get tokenCheckWarning => '⚠ Ошибка проверки токена';

  @override
  String get checkTokenBtn => 'Проверить токен';

  @override
  String get newGithubRepoNameLabel => 'Название нового репозитория на GitHub:';

  @override
  String get repoDescOptionalLabel => 'Описание репозитория (необязательно):';

  @override
  String get shortProjectDescHint => 'Краткое описание проекта...';

  @override
  String get repoPrivacyLabel => 'Доступ к репозиторию (Приватность):';

  @override
  String get privateRepoLabel => 'Приватный';

  @override
  String get privateRepoDesc => 'Закрыт от всех. Код виден только вам.';

  @override
  String get publicRepoLabel => 'Публичный';

  @override
  String get publicRepoDesc => 'Открыт для всех в интернете.';

  @override
  String get remoteUrlOriginLabel =>
      'Удалённый репозиторий (Remote URL origin):';

  @override
  String get remoteUrlHint => 'https://github.com/пользователь/репозиторий.git';

  @override
  String get commitAuthorNameLabel => 'Имя автора коммитов (user.name):';

  @override
  String get commitAuthorEmailLabel => 'Email автора коммитов (user.email):';

  @override
  String get enterValidPatForRepo =>
      'Для создания репозитория необходимо ввести и проверить GitHub токен (PAT)';

  @override
  String get enterRepoNameError => 'Введите название репозитория';

  @override
  String repoCreatedAndPushed(String name, String visibility) {
    return '✓ Репозиторий «$name» ($visibility) создан и отправлен на GitHub!';
  }

  @override
  String get failedToCreateGithubRepo =>
      'Не удалось создать репозиторий на GitHub';

  @override
  String get creatingEllipsis => 'Создание...';

  @override
  String createAndPushBtn(String visibility) {
    return 'Создать и Push ($visibility)';
  }

  @override
  String get saveBtn => 'Сохранить';

  @override
  String get saveAndPushBtn => 'Сохранить и Push';

  @override
  String get forcePushQuestion => 'Выполнить Force Push?';

  @override
  String get forcePushDesc =>
      'Будет выполнен безопасный git push --force-with-lease (полезно после Amend или Reset).';

  @override
  String get discardFileQuestion => 'Откатить изменения в файле?';

  @override
  String discardFileDesc(String file) {
    return 'Все несохранённые правки в «$file» будут возвращены к последнему коммиту.';
  }

  @override
  String get discardBtn => 'Откатить';

  @override
  String get discardAllQuestion => 'Откатить ВСЕ изменения?';

  @override
  String get discardAllDesc =>
      'Будет выполнен git reset --hard HEAD && git clean -fd. Все незакоммиченные правки будут удалены.';

  @override
  String get discardAllBtn => 'Откатить всё';

  @override
  String get createVersionTagTitle => 'Создать тег версии';

  @override
  String get tagNameExampleLabel => 'Имя тега (например v1.0.1)';

  @override
  String get descriptionLabel => 'Описание';

  @override
  String get pushTagToGithubLabel => 'Отправить тег в GitHub (git push --tags)';

  @override
  String get createTagBtn => 'Создать тег';

  @override
  String get releaseAndBuildModalTitle =>
      'Выпуск релиза и сборка APK в GitHub Actions';

  @override
  String get releaseTagLabel => 'Тег релиза (vX.Y.Z)';

  @override
  String get releaseNotesLabel => 'Описание релиза';

  @override
  String get pushingToGithubEllipsis => 'Отправка в GitHub...';

  @override
  String get commitTagAndBuildBtn =>
      'Закоммитить, создать тег и запустить сборку';

  @override
  String get gitGuideModalTitle => 'Как устроен Git в Quantum IDE';

  @override
  String get gitGuideModalBody =>
      '1. Рабочая копия → Индекс (Staged):\n   • Изменённые (M) и новые (U) файлы отображаются во вкладке «Изменения».\n   • Нажмите на файл для просмотра Diff или «+» для добавления в индекс.\n\n2. Коммит и Conventional Commits:\n   • Выберите префикс (feat:, fix:, refactor:) или нажмите «✨ AI» для автоописания.\n   • Флаг «Amend» дополнит последний коммит без создания нового.\n\n3. История и граф веток:\n   • Нажмите на коммит в истории для просмотра патча, Cherry-pick, Revert или Reset.\n\n4. Ветки и Stash:\n   • Во вкладке «Ветки» переключайте локальные и удалённые ветки, выполняйте Merge и управляйте Stash.';

  @override
  String get gitRepoNotInitialized => 'Git-репозиторий не инициализирован';

  @override
  String get gitRepoNotInitializedDesc =>
      'Инициализируйте Git в текущем проекте, чтобы отслеживать изменения, управлять ветками и пушить на GitHub.';

  @override
  String get gitInitBtn => 'Инициализировать Git (git init)';

  @override
  String get selectedPathIsDirectoryError =>
      'Выбранный путь является папкой. Пожалуйста, выберите файл внутри папки.';

  @override
  String get mcpCatAll => 'Все';

  @override
  String get mcpCatReasoning => 'Рассуждения';

  @override
  String get mcpCatSearchWeb => 'Поиск и веб';

  @override
  String get mcpCatDev => 'Разработка';

  @override
  String get mcpCatFiles => 'Файлы';

  @override
  String get mcpCatCloud => 'Облако';

  @override
  String get mcpDescDartFlutter =>
      'Официальный MCP-сервер Dart/Flutter: анализ кода, тесты, pub.dev, символы и форматирование (PRoot / Desktop).';

  @override
  String get mcpDescContext7 =>
      'Актуальная документация и примеры API для Flutter, Dart, Riverpod, JS, Python и других библиотек.';

  @override
  String get mcpDescFlutterSdk =>
      'Прямой доступ к документации и исходникам flutter/flutter: виджеты, API, issues.';

  @override
  String get mcpDescDartSdk =>
      'Документация и исходники dart-lang/sdk: язык Dart, core-библиотеки и анализатор.';

  @override
  String get mcpDescFlutterPackages =>
      'Официальные пакеты flutter/packages: go_router, webview, camera, path_provider и др.';

  @override
  String get mcpDescRiverpod =>
      'Документация и исходный код Riverpod — state management для Flutter.';

  @override
  String get mcpDescSeqThinking =>
      'Локальный сервер глубокого пошагового логического рассуждения, декомпозиции и планирования сложных задач.';

  @override
  String get mcpDescMemoryGraph =>
      'Граф знаний для долговременного сохранения фактов, сущностей и архитектурных решений между сессиями.';

  @override
  String get mcpDescExa =>
      'Живой нейропоиск по вебу, документации и примерам кода без необходимости локального запуска.';

  @override
  String get mcpDescDeepWiki =>
      'Изучение архитектуры, модулей и документации любых публичных GitHub-репозиториев.';

  @override
  String get mcpNameGitMcpAny => 'GitMCP: любой репозиторий';

  @override
  String get mcpDescGitMcpAny =>
      'Динамический доступ к документации и исходникам любого репозитория на GitHub по запросу.';

  @override
  String get mcpNameGithubToken => 'GitHub MCP (Токен)';

  @override
  String get mcpDescGithubToken =>
      'Работа с PR, issues, ветками и поиском кода на GitHub (требуется GITHUB_PERSONAL_ACCESS_TOKEN).';

  @override
  String get mcpDescFilesystem =>
      'Стандартный локальный MCP-доступ к файлам проектов в каталоге /root/projects.';

  @override
  String get mcpDescFirebase =>
      'Управление Firestore, Authentication, Remote Config, Hosting и Crashlytics через Firebase CLI.';

  @override
  String get mcpNameStitchUi => 'Stitch UI MCP (API-ключ)';

  @override
  String get mcpDescStitchUi =>
      'Генерация современных UI-экранов и дизайн-макетов через Google Stitch (требуется X-Goog-Api-Key).';

  @override
  String get mcpDescMsLearn =>
      'Официальная документация Microsoft: Azure, .NET, TypeScript, Windows и инструменты разработки.';

  @override
  String get mcpDescCloudflare =>
      'Документация Cloudflare Workers, Pages, R2 и D1 для деплоя веб-приложений и API.';

  @override
  String get mcpDartBuiltInPkg => 'dart mcp-server (встроен в Flutter SDK)';

  @override
  String mcpCheckComponentsFailed(String error) {
    return 'Не удалось проверить компоненты: $error';
  }

  @override
  String get mcpInstallingStack =>
      'Установка стека MCP через npm (может занять 1-2 мин)…';

  @override
  String get mcpStackInstalled => 'Стек MCP успешно установлен ✓';

  @override
  String mcpInstallErrorCode(int code, String output) {
    return 'Ошибка установки (код $code): $output';
  }

  @override
  String mcpInstallError(String error) {
    return 'Ошибка установки: $error';
  }

  @override
  String mcpInstallingSingle(String name) {
    return 'Установка $name…';
  }

  @override
  String mcpSingleInstalled(String name) {
    return '$name установлен ✓';
  }

  @override
  String mcpSingleInstallErrorCode(String name, int code, String output) {
    return 'Ошибка установки $name (код $code): $output';
  }

  @override
  String mcpSingleInstallError(String name, String error) {
    return 'Ошибка установки $name: $error';
  }

  @override
  String mcpKeyForTitle(String name) {
    return 'Ключ для $name';
  }

  @override
  String mcpSpecifyEnvVar(String key) {
    return 'Укажите переменную окружения $key:';
  }

  @override
  String mcpSpecifyHttpHeader(String key) {
    return 'Укажите HTTP-заголовок $key:';
  }

  @override
  String get mcpConnectBtn => 'Подключить';

  @override
  String get mcpAddCustomServerTitle => 'Добавить свой MCP-сервер';

  @override
  String get mcpServerNameLabel => 'Название сервера';

  @override
  String get mcpStdioCommandLabel =>
      'Команда (напр. dart mcp-server или npx -y ...)';

  @override
  String get mcpHttpUrlLabel => 'URL-адрес (потоковая передача HTTP/SSE)';

  @override
  String get mcpEnvVarsLabel => 'Переменные окружения (KEY=VALUE, опционально)';

  @override
  String get mcpAuthHeadersLabel =>
      'Заголовки авторизации (Header: Value, опционально)';

  @override
  String get mcpAddAndConnectBtn => 'Добавить и подключить';

  @override
  String get mcpCatalogAndServersTitle => 'Каталог и серверы MCP';

  @override
  String mcpActiveToolsSummary(int connected, int tools) {
    return '$connected активн. • $tools инстр.';
  }

  @override
  String get mcpNotConnectedBadge => 'Не подключено';

  @override
  String get mcpEcosystemSubtitle =>
      'Управление экосистемой Model Context Protocol: каталог серверов для Flutter и разработки, локальные компоненты и свои подключения.';

  @override
  String get mcpServersTab => 'MCP Серверы';

  @override
  String get mcpComponentsTab => 'Компоненты';

  @override
  String get mcpSearchHint => 'Поиск серверов MCP (имя, теги, описание)…';

  @override
  String get mcpAddCustomCardTitle => '+ Добавить свой MCP-сервер';

  @override
  String get mcpAddCustomCardSubtitle =>
      'Подключите любой локальный скрипт (Dart / Node.js / Python) или удалённый HTTP / SSE-сервер.';

  @override
  String get mcpCustomServersHeader => 'ПОЛЬЗОВАТЕЛЬСКИЕ СЕРВЕРЫ';

  @override
  String get mcpStatusDisconnected => 'Отключён';

  @override
  String mcpStatusConnectedTools(int count) {
    return 'Включён • $count инстр.';
  }

  @override
  String get mcpStatusConnecting => 'Подключение…';

  @override
  String get mcpStatusError => 'Ошибка';

  @override
  String get mcpStatusEnabled => 'Включён';

  @override
  String get mcpReconnectTooltip => 'Переподключить';

  @override
  String get mcpInstallAllBtn => 'Установить весь стек MCP в 1 клик';

  @override
  String get mcpRefreshStatusBtn => 'Обновить статус';

  @override
  String get mcpCheckingStatus => 'Проверка…';

  @override
  String get mcpInstalledStatus => 'Установлен';

  @override
  String get mcpMissingStatus => 'Отсутствует';

  @override
  String get mcpReadyBtn => 'Готово';

  @override
  String get mcpInstallBtn => 'Установить';

  @override
  String get roxumThinking => 'Размышляю...';

  @override
  String roxumThoughtFor(String duration) {
    return 'Размышлял $duration';
  }

  @override
  String get roxumThought => 'Мысли';

  @override
  String roxumGroupAnalyzed(int count) {
    return 'Проанализировано $count файлов';
  }

  @override
  String roxumGroupSearched(int count) {
    return 'Выполнено $count поисков';
  }

  @override
  String roxumGroupExplored(int count) {
    return 'Изучено $count путей';
  }

  @override
  String roxumCompletedSteps(int total) {
    return 'Выполнено шагов: $total';
  }

  @override
  String roxumCompletedStepsFailed(int total, int failed) {
    return 'Выполнено шагов: $total · $failed с ошибкой';
  }

  @override
  String get roxumOutputTruncated => '[… обрезано …]';

  @override
  String get roxumRunningEllipsis => 'выполняется…';

  @override
  String get roxumVerbAnalyzed => 'Анализ';

  @override
  String get roxumVerbCreated => 'Создан';

  @override
  String get roxumVerbEdited => 'Изменён';

  @override
  String get roxumVerbSearched => 'Поиск';

  @override
  String get roxumVerbExplored => 'Обзор';

  @override
  String get roxumVerbCheckedDiagnostics => 'Проверка диагностики';

  @override
  String get roxumVerbCheckedEnvironment => 'Проверка окружения';

  @override
  String get roxumVerbInstalled => 'Установка';

  @override
  String get roxumVerbRan => 'Запуск';

  @override
  String get roxumVerbExecuted => 'Выполнено';

  @override
  String get roxumFileUpdatedNoDiff => 'Файл обновлён без текстовых отличий';

  @override
  String get roxumNewFileCreated => 'Создан новый файл';

  @override
  String roxumShowMoreLines(int count) {
    return 'Показать ещё $count строк';
  }

  @override
  String get roxumCollapse => 'Свернуть';

  @override
  String get roxumCopiedCheck => 'Скопировано ✓';

  @override
  String cpuLoadWithBuild(String total, String build, String ide) {
    return 'CPU $total% · сборка $build% · IDE $ide%';
  }

  @override
  String cpuLoadIdle(String total, String ide) {
    return 'ЦП $total% · IDE $ide%';
  }

  @override
  String buildCoresAndRam(String cores, int totalCores, String ram) {
    return 'Сборка занимает $cores из $totalCores ядер · RAM $ram';
  }

  @override
  String get requiredComponentsTitle => 'Необходимые компоненты';

  @override
  String projectNameTypeLabel(String name, String type) {
    return 'Проект: $name ($type)';
  }

  @override
  String missingComponentsDesc(int count) {
    return 'Для полноценной работы и сборки этого проекта обнаружены недостающие компоненты ($count шт.):';
  }

  @override
  String get notInstalledLabel => 'Не установлен';

  @override
  String get installAllOneClick => 'Установить всё в 1 клик';

  @override
  String installingComponentsTerminal(int count) {
    return 'Установка компонентов запущена в терминале ($count шт.)';
  }

  @override
  String get laterAction => 'Позже';

  @override
  String get allSettingsCategory => 'Все настройки';

  @override
  String get terminalAndBuildCategory => 'Терминал и Сборка';

  @override
  String get editorSyntaxThemeTitle => 'Тема синтаксиса редактора';

  @override
  String get formatOnSaveTitle => 'Форматировать при сохранении';

  @override
  String get formatOnSaveSubtitle =>
      'Автоматически форматировать код с помощью LSP при сохранении файла';

  @override
  String get keyboardSoundTitle => 'Звук клавиатуры (ASMR Switches)';

  @override
  String get keyboardSoundSubtitle =>
      'Выбор механических свитчей (Cherry Blue, Holy Panda) и отклика';

  @override
  String get terminalApkSdkHeader => 'Терминал, Сборка APK и SDK';

  @override
  String get customizeUiVirtualKeysTitle =>
      'Кастомизация UI и кнопок терминала';

  @override
  String get customizeUiVirtualKeysSubtitle =>
      'Настройка высоты кнопок, шрифта, порядка и вкладок';

  @override
  String get terminalFontFamilyTitle => 'Шрифт терминала';

  @override
  String get deviceScreenSimulatorTitle => 'Мульти-симулятор экранов';

  @override
  String get deviceScreenSimulatorSubtitle =>
      'Предпросмотр интерфейса под размеры телефонов и планшетов';

  @override
  String get aiAgentApiKeysHeader => 'AI-агент и API-ключи';

  @override
  String get apiKeyNotSet => 'Не указан';

  @override
  String get apiKeyNotSetAllModels => 'Не указан (доступ ко всем моделям)';

  @override
  String get freeBackgroundRamTitle => 'Очистить фоновую память (Gradle / LSP)';

  @override
  String freeBackgroundRamSubtitle(
    String appRam,
    String freeGb,
    String totalGb,
  ) {
    return 'Quantum IDE использует $appRam • Свободно на устройстве: $freeGb из $totalGb GB';
  }

  @override
  String get freeRamBadge => 'ОЧИСТИТЬ';

  @override
  String get backgroundDaemonsStoppedMsg =>
      'Фоновые демоны Gradle/Kotlin остановлены, память освобождена';

  @override
  String get networkInspectorSubtitle =>
      'Инспектор HTTP/REST запросов и экспорт в cURL';

  @override
  String get systemLogsTitle => 'Системные логи (Talker)';

  @override
  String get systemLogsSubtitle => 'Журнал работы IDE и диагностика';

  @override
  String get stackWebSummary => 'Уже в образе: Node.js, npm, Git';

  @override
  String get stackPythonSummary =>
      'Python 3 в образе; доустанавливается: pip, venv';

  @override
  String get stackAndroidSummary =>
      'JDK 17 и Flutter в образе; доустанавливается при необходимости';

  @override
  String get stackJava21Summary => 'Доустанавливается: openjdk-21-jdk-headless';

  @override
  String get stackCppSummary =>
      'Clang/CMake в образе; доустанавливается: gcc, g++, make, gdb';

  @override
  String get stackGoSummary => 'Доустанавливается: golang-go';

  @override
  String get stackRustSummary => 'Доустанавливается: rustc, cargo';

  @override
  String get stackPhpSummary => 'Доустанавливается: php-cli, composer';

  @override
  String get enablingNativeRootLog =>
      'Включение режима прямого запуска на ядре устройства (Root Mode)...';

  @override
  String get nativeRootReadyLog =>
      '✓ Среда нативного ядра готова без скачивания Ubuntu.';

  @override
  String get linuxEnvUpdateAvailable => 'Доступно обновление Linux-среды';

  @override
  String get ubuntu2404UpdateSubtitle =>
      'Новый образ Ubuntu 24.04 LTS + Flutter 3.50.0';

  @override
  String currentEnvSummary(String os, String glibc, String flutter) {
    return 'Текущая среда: $os · GLIBC $glibc · Flutter $flutter';
  }

  @override
  String get glibcUpgradeNote =>
      '• GLIBC 2.31 → GLIBC 2.39 (нужно для Dart 3.14 / Flutter 3.50+)';

  @override
  String get includedToolsNote =>
      '• Включены: Git, Node.js, Python 3, Clang/CMake, JDK 17, Flutter 3.50';

  @override
  String get projectsPreservedNote =>
      'Ваши проекты (/root/projects), .ssh, .gitconfig, .gemini и настройки сохранятся автоматически.';

  @override
  String get updateToUbuntu2404Btn => 'Обновить до Ubuntu 24.04';

  @override
  String get nativeRootModeStatus =>
      'Режим: Прямой запуск на ядре устройства (Root / Без Ubuntu)';

  @override
  String get executionModeHeader => 'Режим работы ядра (Execution Mode)';

  @override
  String get ubuntuProotSubtitle =>
      'Скачивание контейнера Ubuntu (не требует Root)';

  @override
  String get nativeKernelRootTitle => 'Своё ядро (Root)';

  @override
  String get nativeKernelRootActive =>
      '✓ Root активен: запуск без скачивания Ubuntu';

  @override
  String get nativeKernelRootSubtitle =>
      'Напрямую на ядре устройства без скачивания Ubuntu';

  @override
  String get preinstalledStacksNote =>
      'В образ уже вшиты: Git, Node.js, Python 3, Clang/CMake, JDK 17 и Flutter. Выберите, что нужно доустановить (уже установленное пропустится автоматически):';

  @override
  String get launchOnNativeKernelBtn =>
      'Запустить на своём ядре (Без скачивания Ubuntu)';

  @override
  String get inImageBadge => 'В образе';

  @override
  String get sdExportError => 'Ошибка экспорта на SD-карту';

  @override
  String sdProjectUpdated(String name, int files, String apkPart, String dest) {
    return 'Проект «$name» обновлён на SD: $files файлов$apkPart ($dest)';
  }

  @override
  String sdAllUpdated(int projects, int files, String apkPart, String dest) {
    return 'Обновлено на SD: $projects проектов, $files файлов$apkPart ($dest)';
  }

  @override
  String projectOpenedPath(String path) {
    return 'Проект открыт: $path';
  }

  @override
  String get gitAndGithubTooltip => 'Git и GitHub (Клонирование / Репозитории)';

  @override
  String get gitAndGithubLabel => 'Git и GitHub';

  @override
  String get packagesAndSdkLabel => 'Пакеты и SDK';

  @override
  String get devToolsTooltip =>
      'Инструменты разработчика (SQLite, SFTP, Серверы, DevTools)';

  @override
  String get devToolsTitle => 'Инструменты разработчика';

  @override
  String get updateOnSdTooltip => 'Обновить на SD';

  @override
  String openFolderInManagerWithPath(String path) {
    return 'Открыть папку в файловом менеджере ($path)';
  }

  @override
  String get openFolderInManagerTooltip => 'Открыть папку в файловом менеджере';

  @override
  String get showInFileManagerLabel => 'Показать в файловом менеджере';

  @override
  String get checkingUpdatesMsg => 'Проверка обновлений QuantumIDE...';

  @override
  String upToDateVersionMsg(String version) {
    return 'QuantumIDE v$version • Установлена актуальная версия';
  }

  @override
  String get updateAvailableTitle => 'Доступно обновление';

  @override
  String currentVersionOneClick(String version) {
    return 'Текущая версия: v$version • Обновление в 1 клик';
  }

  @override
  String get hideTooltip => 'Скрыть';

  @override
  String get downloadingEllipsis => 'Загрузка...';

  @override
  String get updateAppBtn => 'Обновить приложение';

  @override
  String get detailsBtn => 'Подробнее';

  @override
  String get recommendedComponentsTitle => 'Рекомендуемые компоненты';

  @override
  String get recommendedComponentsSubtitle => 'Vulkan 3D, Box64 & Сборка APK';

  @override
  String get recommendedComponentsDesc =>
      'Для максимальной скорости, аппаратного 3D-ускорения Vulkan, эмуляции x86_64 и надежной сборки APK рекомендуется установить следующие пакеты:';

  @override
  String get requiredBadge => 'Требуется';

  @override
  String get doNotShowOnStartup => 'Больше не показывать при запуске';

  @override
  String get openPackageManagerBtn => 'Открыть Менеджер пакетов';

  @override
  String get recommendedEnvComponentsTitle =>
      'Рекомендуемые компоненты окружения';

  @override
  String availableCountBadge(int count) {
    return '$count доступно';
  }

  @override
  String get recommendedEnvComponentsDesc =>
      'Vulkan 3D, Box64, Build Environment Fix и инструменты подписи APK для работы на Android.';

  @override
  String get configurePackagesBtn => 'Настроить пакеты';

  @override
  String get quantumIdeUpdateTitle => 'Обновление QuantumIDE';

  @override
  String versionLabel(String version, String size) {
    return 'Версия: v$version$size';
  }

  @override
  String get whatsNewLabel => 'Что нового:';

  @override
  String get downloadAndInstallBtn => 'Скачать и установить';

  @override
  String get filterAllProjects => 'Все проекты';

  @override
  String get filterRustScripts => 'Rust / Скрипты';

  @override
  String get devToolPackagesTitle => 'Пакеты и SDK (Market)';

  @override
  String get devToolPackagesSubtitle =>
      'Установка компиляторов, библиотек и инструментов Linux';

  @override
  String get devToolServersTitle => 'Локальные серверы';

  @override
  String get devToolServersSubtitle =>
      'Управление запущенными веб-серверами и портами';

  @override
  String get devToolSqliteTitle => 'Инспектор баз данных (SQLite)';

  @override
  String get devToolSqliteSubtitle =>
      'Просмотр таблиц и выполнение SQL-запросов';

  @override
  String get devToolSftpTitle => 'Удалённый доступ (SFTP / SSH)';

  @override
  String get devToolSftpSubtitle =>
      'Подключение к внешним серверам и передача файлов';

  @override
  String get devToolUtilsTitle => 'Инженерные утилиты (DevTools)';

  @override
  String get devToolUtilsSubtitle =>
      'Форматирование JSON, проверка Regex, генератор хэшей и цветов';

  @override
  String get devToolRestTitle => 'REST API Клиент';

  @override
  String get devToolRestSubtitle =>
      'Отправка HTTP-запросов (GET/POST/PUT/DELETE) и просмотр ответов';

  @override
  String get devToolNetworkTitle => 'Сетевой инспектор (Network)';

  @override
  String get devToolNetworkSubtitle =>
      'Мониторинг HTTP/API-запросов, статусов, заголовков и задержек';

  @override
  String get devToolFilesTitle => 'Проводник файлов';

  @override
  String get devToolFilesSubtitle =>
      'Обзор директорий и быстрый доступ к файлам устройства';

  @override
  String get devToolsSheetSubtitle =>
      'Дополнительные утилиты вынесены сюда, чтобы рабочий стол оставался чистым и удобным.';

  @override
  String get updateProjectsOnSdTooltip => 'Обновить проекты на SD-карте';

  @override
  String get sortByNameTooltip => 'Сортировка: по имени';

  @override
  String get sortByDateTooltip => 'Сортировка: по дате';

  @override
  String get tplFlutterSubtitle => 'Android, iOS, Web и Desktop на Dart';

  @override
  String get tplAndroidKotlinSubtitle =>
      'Нативное Android-приложение (Kotlin + Gradle)';

  @override
  String get tplAndroidJavaSubtitle =>
      'Нативное Android-приложение (Java + Gradle)';

  @override
  String get tplNodeSubtitle => 'REST API, Express и npm';

  @override
  String get tplPythonSubtitle => 'Скрипты, FastAPI, автоматизация и AI';

  @override
  String get tplRustSubtitle => 'Системный код на Cargo / Rust';

  @override
  String get enterProjectNameError => 'Введите название проекта';

  @override
  String get projectTypeSection => 'ТИП ПРОЕКТА';

  @override
  String get projectNameSection => 'НАЗВАНИЕ ПРОЕКТА';

  @override
  String get projectLocationSection => 'ПАПКА РАСПОЛОЖЕНИЯ';

  @override
  String get chooseFolderTooltip => 'Выбрать папку';

  @override
  String get domainOrgSection => 'ДОМЕН (ORG)';

  @override
  String get targetPlatformsSection => 'ЦЕЛЕВЫЕ ПЛАТФОРМЫ';

  @override
  String get unknown => 'Неизвестно';

  @override
  String errorPrefix(String message) {
    return 'Ошибка: $message';
  }

  @override
  String get packageDescriptionFlutter =>
      'Инструментарий Google для создания нативных приложений на Dart и Flutter. Версия автоматически подбирается с учётом совместимости образа Ubuntu.';

  @override
  String get packageDescriptionNodejs =>
      'Среда выполнения JavaScript и менеджер пакетов npm для современных инструментов, серверов и интерфейса командной строки.';

  @override
  String get packageDescriptionPython =>
      'Язык программирования общего назначения (python3, pip, venv)';

  @override
  String get packageDescriptionRustArm64 =>
      'Компилятор Rust, Cargo и rust-analyzer для разработки и кросс-компиляции приложений под Android ARM64.';

  @override
  String get packageDescriptionBuildEssential =>
      'GCC, G++, Make и основные заголовки для компиляции C/C++ и собственных плагинов.';

  @override
  String get packageDescriptionGoLsp =>
      'Компилятор Google Go и официальный языковой сервер gopls для полной поддержки языка Go.';

  @override
  String get packageDescriptionAntigravityCli =>
      'Официальный CLI Google Antigravity для автономной генерации кода и оркестровки агентов.';

  @override
  String get packageDescriptionClaudeCode =>
      'Официальный CLI-ассистент Anthropic: редактирует проект и выполняет команды в терминале.';

  @override
  String get packageDescriptionDeepseekHarness =>
      'Автономный агент DeepSeek для сложного рефакторинга, рассуждений и генерации тестов.';

  @override
  String get packageDescriptionAndroidSdk =>
      'Необходимая база для сборок Android (Java 17, cmdline-tools, Platform-tools, Android 34)';

  @override
  String get packageDescriptionAndroidSdkToolsArm64 =>
      'Полный набор инструментов для сборки Android ARM64 (34.0.0, 35.0.0, 35.0.1, 36.0.0), aapt2, aapt, zipalign, AIDL и ADB.';

  @override
  String get packageDescriptionOpenjdk17 =>
      'Стандартный Java 17 JDK для сборок Android/Flutter Gradle (предварительно установлен в образе Ubuntu 24.04; можно переключить по умолчанию)';

  @override
  String get packageDescriptionOpenjdk21 =>
      'Для плагина Android Gradle 8.5+, Gradle 8.10+ и современных сборок Flutter требуется современный Java 21 JDK.';

  @override
  String get packageDescriptionApkSigningTools =>
      'Инструменты для подписания релизных APK-файлов, согласования двоичных файлов и преобразования пакетов приложений AAB в универсальный APK';

  @override
  String get packageDescriptionBuildFix =>
      'Исправляет ошибки демона AAPT2, восстанавливает двоичные файлы AAPT/zipalign, очищает устаревшие флаги виртуальных машин, включает AndroidX/Jetifier и применяет исправления Gradle NDK и IPv4.';

  @override
  String get packageDescriptionFlutterReleaseEngine =>
      'Среда QEMU x86_64 и библиотеки glibc для запуска gen_snapshot на ARM64 и сборки релизных APK/AAB.';

  @override
  String get packageDescriptionNdkR27b =>
      'Собственный комплект разработки Android с ARM64 Clang/LLVM и ndk-build (по умолчанию Flutter)';

  @override
  String get packageDescriptionNdkR28b =>
      'Android NDK r28b для ARM64 с выравниванием страниц памяти 16 КБ. Нужен современным плагинам Flutter, включая камеру и распознавание речи.';

  @override
  String get packageDescriptionMoldLinker =>
      'Высокопроизводительный компоновщик (до 4 раз быстрее, чем LLD) для быстрой компиляции C/C++ на ARM.';

  @override
  String get packageDescriptionDesktopBuildTools =>
      'Основные библиотеки и инструменты C++ (clang, cmake, ninja, GTK 3, libsecret), необходимые для компиляции приложений Flutter Desktop.';

  @override
  String get packageDescriptionPlatformAndroid36 =>
      'Android 16.0 API уровня 36 (последняя стабильная версия)';

  @override
  String get packageDescriptionPlatformAndroid35 =>
      'Android 15.0 API уровня 35';

  @override
  String get packageDescriptionPlatformAndroid34 =>
      'Android 14.0 API уровня 34 (рекомендуется)';

  @override
  String get packageDescriptionTypescriptLsp =>
      'Обеспечивает автозаполнение, наведение курсора, диагностику и структуру кода для проектов JavaScript и TypeScript.';

  @override
  String get packageDescriptionHtmlCssLsp =>
      'Обеспечивает автозаполнение, помощник по тегам и проверку CSS для файлов HTML и CSS.';

  @override
  String get packageDescriptionYamlJsonLsp =>
      'Обеспечивает автозаполнение, проверку и поддержку схемы для файлов конфигурации (YAML, JSON, Pubspec).';

  @override
  String get packageDescriptionMarkdownLsp =>
      'Обеспечивает интеллектуальное автозаполнение, отслеживание ссылок, поддержку вики-ссылок и форматирование документов Markdown.';

  @override
  String get packageDescriptionVueLsp =>
      'Обеспечивает автозаполнение Vue 3, форматирование, диагностику и проверку шаблонов (языковой сервер Volar).';

  @override
  String get packageDescriptionPhpLsp =>
      'Обеспечивает автозаполнение PHP, помощь по подписи, диагностику кода и форматирование (Intelephense).';

  @override
  String get packageDescriptionPythonLsp =>
      'Обеспечивает проверку типов, автоматический импорт, автодополнение и диагностику для проектов Python (Pyright).';

  @override
  String get packageDescriptionClangdLsp =>
      'Обеспечивает быстрое автодополнение, ошибки компиляции, определение перехода и рефакторинг для C и C++.';

  @override
  String get packageDescriptionJavaLsp =>
      'Eclipse JDT Language Server для завершения кода Java, ошибок и анализа';

  @override
  String get packageDescriptionKotlinLsp =>
      'Языковой сервер Kotlin для автозаполнения кода, диагностики и информации при наведении';

  @override
  String get packageDescriptionGit => 'Распределенная система контроля версий';

  @override
  String get packageDescriptionGitLfs =>
      'Расширение Git для управления версиями больших ресурсов, APK-файлов и весов моделей искусственного интеллекта.';

  @override
  String get packageDescriptionGhCli =>
      'Официальный инструмент командной строки для решения проблем GitHub, запросов на включение и клонирования репозитория.';

  @override
  String get packageDescriptionRipgrep =>
      'Сверхбыстрая утилита рекурсивного поиска для мгновенного поиска символов и текста в рабочей области.';

  @override
  String get packageDescriptionBun =>
      'Невероятно быстрая универсальная среда выполнения JavaScript и TypeScript, упаковщик и менеджер пакетов.';

  @override
  String get packageDescriptionPnpm =>
      'Быстрый и экономичный менеджер пакетов для современных веб-проектов.';

  @override
  String get packageDescriptionUv =>
      'Чрезвычайно быстрый установщик и преобразователь пакетов Python, написанный на Rust.';

  @override
  String get packageDescriptionProtobufCompiler =>
      'Компилятор протокольных буферов и заголовки для сборок gRPC и двоичной сериализации.';

  @override
  String get packageDescriptionSqliteDev =>
      'Собственные заголовки и библиотеки (libsqlite3-dev, libssl-dev, libffi-dev) для сборок Drift, SQLite и FFI.';

  @override
  String get packageDescriptionBox64Emulator =>
      'Позволяет запускать исполняемые файлы Linux x86_64 с полным аппаратным ускорением Vulkan 1.4 и OpenGL на ARM64 Android.';

  @override
  String get packageDescriptionVulkanGraphics =>
      'Аппаратное 3D-ускорение GPU в PRoot Linux: Vulkan, драйверы Turnip для Adreno и слой Zink OpenGL.';

  @override
  String get packageDescriptionBuildClean =>
      'Очищает проект командой flutter clean и сбрасывает кэш Gradle и состояние сборки.';

  @override
  String get packageDescriptionQuantumIdeUpdate =>
      'Утилита обновляет Quantum IDE с GitHub, исправляет зависимости и проверяет среду разработки.';

  @override
  String get packageDescriptionGradle813 =>
      'Устанавливает дистрибутив Gradle 8.13 и оболочку предварительного кэширования для быстрой автономной и онлайн-сборки APK.';

  @override
  String get packageDescriptionCmake331 =>
      'Собственный инструмент сборки ARM64 для современного C++ и Android NDK';

  @override
  String get packageNameFlutter => 'Flutter & Dart SDK (3.47.8 / 3.50.0)';

  @override
  String get packageNameNodejs => 'Node.js и npm (LTS)';

  @override
  String get packageNamePython => 'Python 3';

  @override
  String get packageNameRustArm64 => 'Rust & Cargo (Android ARM64)';

  @override
  String get packageNameBuildEssential =>
      'Инструменты сборки C++ (GCC / Clang)';

  @override
  String get packageNameGoLsp => 'Go и Gopls — языковой сервер';

  @override
  String get packageNameAntigravityCli => 'Antigravity CLI (agy)';

  @override
  String get packageNameClaudeCode => 'Claude Code CLI (claude)';

  @override
  String get packageNameDeepseekHarness => 'DeepSeek Harness CLI (dsh)';

  @override
  String get packageNameAndroidSdk => 'Android SDK и Java 17';

  @override
  String get packageNameAndroidSdkToolsArm64 => 'Набор SDK Build-Tools (ARM64)';

  @override
  String get packageNameOpenjdk17 => 'Java OpenJDK 17 (LTS)';

  @override
  String get packageNameOpenjdk21 => 'Java OpenJDK 21 (LTS)';

  @override
  String get packageNameApkSigningTools => 'APK Signer, Zipalign и Bundletool';

  @override
  String get packageNameBuildFix => 'Исправление среды сборки';

  @override
  String get packageNameFlutterReleaseEngine =>
      'Движок сборки Release APK Flutter (QEMU x86_64)';

  @override
  String get packageNameNdkR27b => 'NDK r27b (ARM64 LTS)';

  @override
  String get packageNameNdkR28b => 'NDK r28b (28.2.13676358 LTS)';

  @override
  String get packageNameMoldLinker => 'Mold — высокоскоростной линкер';

  @override
  String get packageNameDesktopBuildTools =>
      'Инструменты сборки Linux Desktop (PC)';

  @override
  String get packageNamePlatformAndroid36 => 'Платформа Android SDK 36';

  @override
  String get packageNamePlatformAndroid35 => 'Платформа Android SDK 35';

  @override
  String get packageNamePlatformAndroid34 => 'Платформа Android SDK 34';

  @override
  String get packageNameTypescriptLsp =>
      'Плагин IDE для JavaScript и TypeScript';

  @override
  String get packageNameHtmlCssLsp => 'Плагин IDE для HTML и CSS';

  @override
  String get packageNameYamlJsonLsp => 'Плагин IDE для YAML и JSON';

  @override
  String get packageNameMarkdownLsp => 'Плагин IDE Markdown (Marksman)';

  @override
  String get packageNameVueLsp => 'Плагин IDE Vue.js';

  @override
  String get packageNamePhpLsp => 'Плагин IDE PHP';

  @override
  String get packageNamePythonLsp => 'Плагин IDE Python';

  @override
  String get packageNameClangdLsp => 'Языковой сервер C/C++ (Clangd)';

  @override
  String get packageNameJavaLsp => 'Языковой сервер Java (JDTLS)';

  @override
  String get packageNameKotlinLsp => 'Языковой сервер Kotlin';

  @override
  String get packageNameGit => 'Git';

  @override
  String get packageNameGitLfs => 'Git LFS (большие файлы)';

  @override
  String get packageNameGhCli => 'GitHub CLI (gh)';

  @override
  String get packageNameRipgrep => 'Ripgrep (rg)';

  @override
  String get packageNameBun => 'Bun (быстрая среда JS/TS)';

  @override
  String get packageNamePnpm => 'pnpm (быстрый менеджер пакетов)';

  @override
  String get packageNameUv => 'uv (быстрый инструмент Python)';

  @override
  String get packageNameProtobufCompiler =>
      'Компилятор Protobuf и gRPC (protoc)';

  @override
  String get packageNameSqliteDev =>
      'Библиотеки разработки SQLite3, OpenSSL и FFI';

  @override
  String get packageNameBox64Emulator => 'Box64 (эмулятор x86_64)';

  @override
  String get packageNameVulkanGraphics => 'Драйверы Vulkan 3D и Mesa Turnip';

  @override
  String get packageNameBuildClean => 'Очистка и восстановление сборки';

  @override
  String get packageNameQuantumIdeUpdate =>
      'Quantum IDE: обновление и восстановление SDK';

  @override
  String get packageGroupAndroidPlatform => 'Платформа Android SDK';

  @override
  String get packageGroupAndroidNdk => 'Android НДК';

  @override
  String get packageGroupJavaOpenjdk => 'Java OpenJDK';

  @override
  String get packageCategoryBuildTools => 'Инструменты сборки';

  @override
  String get packageCategoryLanguages => 'Языки';

  @override
  String get packageCategoryAiTools => 'Инструменты ИИ';

  @override
  String get packageCategoryIdePlugins => 'Плагины IDE';

  @override
  String get packageCategorySdkPlatforms => 'Платформы SDK';

  @override
  String get packageCategorySystem => 'Система';

  @override
  String get packageCategoryWeb => 'Веб';

  @override
  String get packageCategoryTools => 'Инструменты';

  @override
  String get packagesSearchHint => 'Поиск пакетов…';

  @override
  String get noPackagesFound => 'Пакеты не найдены';

  @override
  String packageVersionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# версии',
      many: '# версий',
      few: '# версии',
      one: '# версия',
      zero: 'Нет версий',
    );
    return '$_temp0';
  }

  @override
  String get installedStatus => 'Установлено';

  @override
  String get packageNameGradle813 => 'Gradle 8.13 и ускоритель сборки';

  @override
  String get packageNameCmake331 => 'CMake 3.31.0 и Ninja (ARM64)';

  @override
  String get packageStatusInstalled => 'Установлен';

  @override
  String get packageStatusNotInstalled => 'Не установлен';

  @override
  String get packageSectionAbout => 'О ПАКЕТЕ';

  @override
  String get packageSectionBinaries =>
      'ПРЕДОСТАВЛЯЕМЫЕ КОМАНДЫ И БИНАРНЫЕ ФАЙЛЫ';

  @override
  String get packageSectionSystemPath => 'РАСПОЛОЖЕНИЕ В СИСТЕМЕ';

  @override
  String get packageSectionInstallCommand => 'КОМАНДА УСТАНОВКИ';

  @override
  String get packageCopiedCommand =>
      'Команда установки скопирована в буфер обмена.';

  @override
  String get packageUpdateReinstallAction => 'Обновить / переустановить пакет';

  @override
  String get packageInstallNotDetected =>
      'Команда завершилась успешно, но установленный пакет не найден. Проверьте журнал и пути установки.';

  @override
  String get packageRequiresUbuntu =>
      'Для этого пакета требуется Ubuntu/apt, но Ubuntu rootfs с root-доступом не готов. Запустите или восстановите Ubuntu PRoot в настройках среды.';

  @override
  String packageInstallStarted(String name) {
    return 'Запуск установки: $name…';
  }

  @override
  String packageInstallSucceeded(String name) {
    return 'Пакет $name успешно установлен.';
  }

  @override
  String packageInstallExitCode(int code) {
    return 'Процесс завершился с кодом $code.';
  }

  @override
  String packageInstallingName(String name) {
    return 'Установка: $name';
  }

  @override
  String packageUpdatingName(String name) {
    return 'Обновление: $name';
  }

  @override
  String get packageRunningStatus => 'Выполняется…';

  @override
  String get packageErrorStatus => 'Ошибка';

  @override
  String get packageStopAction => 'Остановить';

  @override
  String get packageRetryAction => 'Повторить';

  @override
  String get packageEnvironmentRootfs =>
      'Среда: Native Root + Ubuntu (установка через apt)';

  @override
  String get packageEnvironmentNative =>
      'Среда: Android Native Root Kernel (без Ubuntu)';

  @override
  String get packageEnvironmentProot => 'Среда: Android PRoot';

  @override
  String get packageCheckUpdatesTooltip =>
      'Проверьте наличие обновлений пакета и CLI.';

  @override
  String get packageCheckingUpdates =>
      'Проверка пакетов и агентов CLI на наличие обновлений…';

  @override
  String get packageCheckUpdatesComplete =>
      'Инвентаризация пакетов и проверка обновлений завершены.';

  @override
  String packageEnvCurrent(String glibc) {
    return 'Среда Linux актуальна (Ubuntu 24.04/GLIBC $glibc)';
  }

  @override
  String packageEnvSummary(String os, String glibc, String flutter) {
    return 'ОС: $os · GLIBC: $glibc · Flutter: $flutter';
  }

  @override
  String get packageBaseImageIncludes =>
      'Базовый образ включает Git, Node.js, Python 3, Clang/CMake, JDK 17 и Flutter.';

  @override
  String get packageMigrationToUbuntuTitle =>
      'Обновление до Ubuntu 24.04 + Flutter 3.50';

  @override
  String get packageMigrationStartedTitle => 'Обновление среды Linux';

  @override
  String get packageMigrationWhatChanges => 'Что изменится:';

  @override
  String get packageMigrationUbuntu => 'Убунту 20.04 → Убунту 24.04 ЛТС';

  @override
  String get packageMigrationGlibc =>
      'GLIBC 2.31 → GLIBC 2.39 (требуется Dart 3.14)';

  @override
  String get packageMigrationFlutter => 'Флаттер 3.47.8 → Флаттер 3.50.0';

  @override
  String get packageMigrationWhatPreserved => 'Что сохранится:';

  @override
  String get packageMigrationProjectFiles =>
      'Проекты (/root/projects), .ssh, .gitconfig и .gemini.';

  @override
  String get packageMigrationIdeSettings =>
      'Настройки IDE и открытые папки рабочей области';

  @override
  String get systemCleanerTitle => 'Удалить системный мусор';

  @override
  String get systemCleanerSubtitle =>
      'Кеши Gradle, Dart, npm и APT, а также временные файлы';

  @override
  String get systemCleanAction => 'Чистый';

  @override
  String get systemCleanerDialogTitle => 'Очистка системы';

  @override
  String get systemCleanerScanProgress =>
      'Сканирование кешей и временных файлов…';

  @override
  String systemCleanerScanError(String error) {
    return 'Сканирование не удалось: $error';
  }

  @override
  String systemCleanerFreedSpace(String size) {
    return 'Фрид $size';
  }

  @override
  String systemCleanerDeleteSelected(String size) {
    return 'Удалить ($size)';
  }

  @override
  String get systemCleanerNothingSelected => 'Ничего удалять';

  @override
  String get packageCliAgentsSubtitle =>
      'Автономные терминальные агенты: Antigravity CLI, Claude Code и DeepSeek Harness.';

  @override
  String get packageCheckingOfficialCliUpdates =>
      'Проверка официальных обновлений агента CLI…';

  @override
  String get packageCliChecking => 'Проверка…';

  @override
  String get packageCliUpdates => 'Обновления';

  @override
  String packageCliUpdateAvailable(String version) {
    return 'Доступна версия v$version. Нажмите, чтобы обновить.';
  }

  @override
  String get packageCliUpdate => 'Обновлять';

  @override
  String get packageCliUpToDate => 'Актуально';

  @override
  String packageCliUpdateToVersion(String version) {
    return 'Обновление до v$version';
  }

  @override
  String get packageImageBadge => 'На изображении';

  @override
  String get packageDetailsAction => 'Подробности';

  @override
  String packageMegabytesFormat(String size) {
    return '$size МБ';
  }

  @override
  String packageKilobytesFormat(String size) {
    return '$size КБ';
  }

  @override
  String get packageCliAgentsTitle => 'Агенты CLI разработки';

  @override
  String get packageInstallStopped => 'Установка отменена пользователем.';

  @override
  String get uiKeyboard62384 => 'Клавиатура';

  @override
  String get uiMoreCommandsPanelSettings8759b =>
      'Все команды и настройки панели';

  @override
  String get uiConfigureButtons9a374 => 'Настроить кнопки';

  @override
  String get uiAddTerminalButton47a06 => 'Добавить кнопку в терминал';

  @override
  String get uiButtonLabel0195c => 'Название кнопки (например: Git, Run, Cls)';

  @override
  String get uiCommand2e689 => 'Команда (например: git status, ls -la)';

  @override
  String get uiCanceldc4f0 => 'Отмена';

  @override
  String get uiAdd9f176 => 'Добавить';

  @override
  String get uiTerminalActionBarSetup17a1f => 'Конфигурация кнопок терминала';

  @override
  String get uiResetDefaults665e5 => 'Сброс по умолчанию';

  @override
  String get uiShowMoreGridButtona2edf =>
      'Отображать кнопку «Ещё» (Все команды)';

  @override
  String get uiSingleRowCompactMode92ca3 => 'Однострочный компактный режим';

  @override
  String get uiSingleHorizontalScrollStrip5e672 =>
      '1 ряд клавиш вместо классических 2 рядов';

  @override
  String get uiAddCustomCommandScript6db3f => 'Добавить свою команду / скрипт';

  @override
  String get uiKeysListToggleVisibilityDeleteabd7a =>
      'Список кнопок (Включить / Выключить / Удалить):';

  @override
  String get uiDelete1da4c => 'Удалить';

  @override
  String get uiTabAutocomplete12f43 => 'Tab / Автодополнение';

  @override
  String get uiToggleCtrl33dbb => 'Зажать Ctrl';

  @override
  String get uiToggleAltc76a1 => 'Зажать Alt';

  @override
  String get uiEnterConfirm5ac42 => 'Ввод / Подтвердить (Enter)';

  @override
  String get uiInterruptProcessCtrlC56fb7 => 'Прервать процесс (Ctrl+C)';

  @override
  String get uiToolsAiHubb6905 => 'Инструменты и ИИ';

  @override
  String get uiInsertFilePathf0308 => 'Вставить путь к файлу';

  @override
  String get uiPasteFromClipboard2b29e => 'Вставить из буфера';

  @override
  String get uiLeft89404 => 'Влево';

  @override
  String get uiUpa7dd0 => 'Вверх';

  @override
  String get uiDowna7bb5 => 'Вниз';

  @override
  String get uiRightb91a5 => 'Вправо';

  @override
  String get uiToggleShift32db6 => 'Зажать Shift';

  @override
  String get uiKeyboardHoldToConfigureButtons8f18c =>
      'Клавиатура (удержание — настройки кнопок)';

  @override
  String get uiAllCommandsShortcutsSymbolsb9ee8 =>
      'Все команды, сочетания клавиш и спецсимволы';

  @override
  String get uiDeleteCharacterBackspaceDelete705cc =>
      'Удалить символ (Backspace / Delete)';

  @override
  String get uiUpCommandHistoryeb8c9 => 'Вверх (история команд)';

  @override
  String get uiEndOfLineEnd71bb5 => 'В конец строки (End)';

  @override
  String get uiToggleKeyboard18f57 => 'Показать/скрыть клавиатуру';

  @override
  String get uiSelectAll10b05 => 'Выделить всё';

  @override
  String get uiCopyAll506de => 'Скопировать всё';

  @override
  String get uiTextSelectione6353 => 'Окно текста';

  @override
  String get uiClearCL03c75 => 'Очистить (C-L)';

  @override
  String get uiCZSuspendd0ad6 => 'C-Z (Пауза)';

  @override
  String get uiCALineStartc4d32 => 'C-A (В начало)';

  @override
  String get uiCELineEnd324f3 => 'C-E (В конец)';

  @override
  String get uiCUEraseLine3c811 => 'C-U (Стереть строку)';

  @override
  String get uiCWEraseWord685aa => 'C-W (Стереть слово)';

  @override
  String get uiGitLogGraph84767 => 'git log (граф)';

  @override
  String get uiAdditionalKeysCommands1a7e8 =>
      'Дополнительные клавиши и команды';

  @override
  String get uiConfigureTerminalKeysPluginsd5e7d =>
      'Настроить кнопки и плагины терминала';

  @override
  String get uiToggleMoreButtonAddCustomCommandsd8427 =>
      'Скрыть/добавить кнопки, убрать кнопку «Ещё», свои команды';

  @override
  String get uiNavigationSelectioned302 => 'УПРАВЛЕНИЕ И ВЫДЕЛЕНИЕ';

  @override
  String get uiQuickCommandsf08e6 => 'БЫСТРЫЕ КОМАНДЫ В ТЕРМИНАЛ';

  @override
  String get uiSpecialSymbolsff833 => 'СПЕЦСИМВОЛЫ';

  @override
  String get uiSaveFiledbfef => 'Сохранить файл';

  @override
  String get uiSaveCurrentActiveFileChangesTod8990 =>
      'Сохранить текущие изменения файла на диск';

  @override
  String get uiFormatDocument1a258 => 'Форматировать документ';

  @override
  String get uiFormatCodeInTheCurrentActiveb5bb7 =>
      'Форматировать код active-документа через LSP';

  @override
  String get uiToggleWordWrap7d3fb => 'Переключить перенос строк';

  @override
  String get uiToggleLineWrappingInTheEditor56e99 =>
      'Включить или выключить автоматический перенос длинных строк';

  @override
  String get uiToggleLineNumbers5e54e => 'Переключить номера строк';

  @override
  String get uiShowOrHideEditorLineNumbers4cb24 =>
      'Показать или скрыть левую колонку с номерами строк';

  @override
  String get uiToggleMinimap38a12 => 'Переключить миникарту';

  @override
  String get uiShowOrHideTheVisualEditor8467e =>
      'Показать или скрыть визуальную карту кода справа';

  @override
  String get uiToggleFormatOnSave7f677 =>
      'Переключить форматирование при сохранении';

  @override
  String get uiAutomaticallyFormatFilesWheneverTheyAre74794 =>
      'Включить или отключить автоформатирование файлов при сохранении';

  @override
  String get uiRunProject29d45 => 'Запустить проект';

  @override
  String get uiBuildAndRunTheCurrentFlutter2f5f7 =>
      'Собрать и запустить текущий проект Flutter/Dart';

  @override
  String get uiStopRunningProjecta1132 => 'Остановить выполнение проекта';

  @override
  String get uiStopTheCurrentlyRunningProjectProcess066a2 =>
      'Прервать active-процесс выполнения проекта в терминале';

  @override
  String get uiOpenSettingsb138c => 'Открыть настройки';

  @override
  String get uiGoToTheGlobalApplicationSettingsd5510 =>
      'Перейти в экран глобальных настроек приложения';

  @override
  String get uiShowTerminalPanel131cb => 'Показать панель терминала';

  @override
  String get uiOpenTheBottomPanelWithThe2724a =>
      'Открыть нижнюю панель с консолью терминала';

  @override
  String get uiCloseCurrentEditorTab12f57 => 'Закрыть текущую вкладку';

  @override
  String get uiCloseTheActiveFileAndTab26f3a =>
      'Закрыть активный файл в панели редактора';

  @override
  String get uiToggleThemeMode537f5 => 'Переключить тему оформления';

  @override
  String get uiSwitchBetweenLightAndDarkVisual03aec =>
      'Переключить визуальную тему (Тёмная/Светлая)';

  @override
  String get uiFindAndReplace06715 => 'Найти и заменить';

  @override
  String get uiOpenFindAndReplacePanelCtrl64b41 =>
      'Открыть панель поиска и замены (Ctrl+H)';

  @override
  String get uiFindInFile1eeed => 'Найти в файле';

  @override
  String get uiOpenFindPanelCtrlF7e5fe => 'Открыть панель поиска (Ctrl+F)';

  @override
  String get uiCutLine15cab => 'Вырезать строку';

  @override
  String get uiCutTheCurrentLine334fa => 'Вырезать текущую строку';

  @override
  String get uiDuplicateLineaa8ff => 'Дублировать строку';

  @override
  String get uiDuplicateTheCurrentLineBelowd1f09 =>
      'Дублировать текущую строку вниз';

  @override
  String get uiDeleteLine7f02d => 'Удалить строку';

  @override
  String get uiDeleteTheCurrentLinef4b3a => 'Удалить текущую строку';

  @override
  String get uiMoveLineUpc6ad9 => 'Переместить строку вверх';

  @override
  String get uiMoveTheCurrentLineUpceaab => 'Переместить текущую строку вверх';

  @override
  String get uiMoveLineDown01fee => 'Переместить строку вниз';

  @override
  String get uiMoveTheCurrentLineDownd3235 => 'Переместить текущую строку вниз';

  @override
  String get uiSelectAll4a529 => 'Выделить всё на экране';

  @override
  String get uiSelectAllTextInFileaa7c5 => 'Выделить весь текст в файле';

  @override
  String get uiMultiCursorAllOccurrences883f5 => 'Мульти-курсор: все вхождения';

  @override
  String get uiAddCursorToAllOccurrencesOf9f787 =>
      'Добавить курсор ко всем вхождениям выделенного текста';

  @override
  String get uiFoldAll650bc => 'Свернуть все блоки';

  @override
  String get uiFoldAllCodeBlocksInFile82e26 =>
      'Свернуть все блоки кода в файле';

  @override
  String get uiUnfoldAllfc26c => 'Развернуть все блоки';

  @override
  String get uiUnfoldAllFoldedCodeBlocks6a4c5 =>
      'Развернуть все свёрнутые блоки кода';

  @override
  String get uiRunTests052c8 => 'Запустить тесты';

  @override
  String get uiRunTestsForTheCurrentProjectefe70 =>
      'Запустить тесты текущего проекта';

  @override
  String get uiClearTerminal9f2c2 => 'Очистить консоль';

  @override
  String get uiClearTerminalOutput33d3e => 'Очистить вывод терминала';

  @override
  String get uiTogglePanele75e6 => 'Переключить панель';

  @override
  String get uiHideShowBottomPanel99368 => 'Скрыть/показать нижнюю панель';

  @override
  String get uiShowProblems5f204 => 'Показать проблемы';

  @override
  String get uiOpenProblemsPanelErrorsAndWarningse89fc =>
      'Открыть панель проблем (ошибки и предупреждения)';

  @override
  String get uiTypeACommandc4b0f => 'Введите команду...';

  @override
  String get uiCommandsafff5 => 'КОМАНДЫ';

  @override
  String get uiCopyPath9ffa1 => 'Копировать путь';

  @override
  String get uiShareFile54019 => 'Поделиться файлом';

  @override
  String get uiAddTerminalKey0d160 => 'Добавить клавишу в терминал';

  @override
  String get uiKeyLabelEGGitRun9cda2 =>
      'Название кнопки (например: Git, Run, Cls)';

  @override
  String get uiCommandOrSymbolc316d =>
      'Команда или символ (например: git status)';

  @override
  String get uiRow9f8a4 => 'Ряд:';

  @override
  String get uiRow105c7e => 'Ряд 1 (верх)';

  @override
  String get uiRow27982b => 'Ряд 2 (низ)';

  @override
  String get uiUiKeypadCustomizer6655b => 'Кастомизация UI и кнопок';

  @override
  String get uiResetDefaults384cd => 'Сбросить по умолчанию';

  @override
  String get uiSave0d1a0 => 'Сохранить';

  @override
  String get uiVirtualKeysc3b8c => 'Клавиши';

  @override
  String get uiTerminalTabsef0e0 => 'Терминал';

  @override
  String get uiSidebar055e3 => 'Боковая панель';

  @override
  String get uiBottomNav94f09 => 'Навигация';

  @override
  String get uiAiPromptJson4f27f => 'ИИ & JSON';

  @override
  String get uiLiveKeypadPreviewf1975 => 'ЖИВОЙ ПРЕДПРОСМОТР КЛАВИШ:';

  @override
  String get uiButtonHeight2342f => 'Высота кнопок';

  @override
  String get uiFontSize8ed0a => 'Размер шрифта';

  @override
  String get uiCompact1RowModebef73 => 'Компактный 1-рядный режим';

  @override
  String get uiShowMoreGridButton281ad => 'Кнопка «Ещё» (Сетка всех команд)';

  @override
  String get uiAddCustomKeyCommandb7ac6 => 'Добавить свою клавишу / команду';

  @override
  String get uiTerminal04873 => 'Терминал';

  @override
  String get uiRun495ff => 'Запуск (Run)';

  @override
  String get uiBuildLogs62f5a => 'Сборка APK / PC';

  @override
  String get uiAppLogsAdb6bf9c => 'Логи приложения & ADB';

  @override
  String get uiProblemsa6e96 => 'Проблемы и Ошибки';

  @override
  String get uiDebugger320c7 => 'Отладчик';

  @override
  String get uiScreenUsbeb3a8 => 'Экран и USB';

  @override
  String get uiExplorer13140 => 'Проводник файлов';

  @override
  String get uiSearchc3592 => 'Поиск в проекте';

  @override
  String get uiStructure3acc1 => 'Структура классов';

  @override
  String get uiDiskAnalyzere7b49 => 'Анализ диска';

  @override
  String get uiProblems475df => 'Диагностика ошибок';

  @override
  String get uiPreview2379f => 'Веб-превью';

  @override
  String get uiPackages44da3 => 'Менеджер пакетов';

  @override
  String get uiRun77b4f => 'Быстрый запуск';

  @override
  String get uiBuildApk81122 => 'Сборка APK';

  @override
  String get uiLiveShare69662 => 'Совместная разработка';

  @override
  String get uiPlugins14dda => 'Плагины & Расширения';

  @override
  String get uiIdeLogsa8477 => 'Логи IDE';

  @override
  String get uiShowMobileBottomNavigationd7bd8 =>
      'Показывать нижнюю панель навигации';

  @override
  String get uiButtonFilesdabbe => 'Кнопка «Файлы» (Files)';

  @override
  String get uiButtonEditora3327 => 'Кнопка «Редактор» (Editor)';

  @override
  String get uiButtonTerminale0a43 => 'Кнопка «Терминал» (Terminal)';

  @override
  String get uiCopyPromptForAiAgentdc01b => 'Скопировать промпт для ИИ-агента';

  @override
  String get uiSort3f40d => 'Сортировка';

  @override
  String get uiFullUiCustomizerTabsCodeForAi7289f =>
      '🎨 Полная кастомизация UI, вкладок и код для ИИ';

  @override
  String get uiHideToLeaveMoreSpaceForCustom9fa67 =>
      'Если выключено, освободится место для полезных кнопок';

  @override
  String get uiUiLayoutSavedToQuantumPluginsUic1bc3 =>
      'Раскладка UI сохранена в .quantum/plugins/ui_layout.json!';

  @override
  String get uiPromptAndJsonCopiedPasteIntoInf87e6 =>
      '📋 Промпт и JSON скопированы! Вставьте агенту в терминал.';

  @override
  String get uiLiveTweakUiExportLayoutForAi9b7b3 =>
      'Изменяйте интерфейс, кнопки и передавайте код ИИ';

  @override
  String get uiReorderToggleKeysDragHandleToReorderc1c30 =>
      'ПОРЯДОК И ПЕРЕКЛЮЧАТЕЛИ КЛАВИШ (Перетаскивайте для смены порядка):';

  @override
  String get uiTerminalPanelTabsToggleVisibilityDragTo20305 =>
      'ВКЛАДКИ НИЖНЕЙ ПАНЕЛИ ТЕРМИНАЛА (Включить / Выключить / Порядок):';

  @override
  String get uiSidebarActivityBarToggleVisibilityDragToa0a51 =>
      'РАЗДЕЛЫ БОКОВОЙ ПАНЕЛИ (Включить / Выключить / Порядок):';

  @override
  String get uiQuickSwitcherBarAtTheBottomOf700dd =>
      'Быстрые кнопки переключения внизу экрана смартфона';

  @override
  String get uiRunAnAgentAgyClaudeInThe65167 =>
      'Вы можете запустить агента (agy / Claude) в терминале QuantumIDE и сказать ему, что хотите изменить — агент напрямую отредактирует JSON-плагин, и интерфейс обновится мгновенно!';

  @override
  String get uiCustomizeButtonsTabs4f9c2 => 'Настроить кнопки и вкладки';

  @override
  String uiAgentLayoutPrompt(String json) {
    return '# Инструкция для ИИ-агента в терминале (agy / Antigravity / Claude):\nСохрани следующую JSON-конфигурацию интерфейса в файл:\n`.quantum/plugins/ui_layout.json`\n(или в `/root/.quantum/plugins/ui_layout.json`)\n\nQuantumIDE автоматически применит все изменения интерфейса на лету!\n\n```json\n$json\n```\n';
  }

  @override
  String uiLayoutKeyHeightFont(String height, String font) {
    return 'Высота: ${height}px | Шрифт: ${font}px';
  }

  @override
  String uiActiveKeysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# активной кнопки',
      many: '# активных кнопок',
      few: '# активные кнопки',
      one: '# активная кнопка',
      zero: 'Нет активных кнопок',
    );
    return '$_temp0';
  }

  @override
  String get scrBackToQuantumide799b18 => 'Вернуться в QuantumIDE';

  @override
  String get scrBranchConversation681a60 => 'Разговор ветки';

  @override
  String get scrViewAgentRun2ffcd0 => 'Посмотреть запуск агента';

  @override
  String get scrOpenSidebar24d219 => 'Открыть боковую панель';

  @override
  String get scrNewChat364e70 => 'Новый чат';

  @override
  String get scrListeningSpeakYourMessage9f5f5f =>
      '🎙️ Слушаю... Произнесите свое сообщение';

  @override
  String get scrAttachFiles137135 => 'Прикрепить файлы';

  @override
  String get scrSearchChats9ad51d => 'Поиск чатов';

  @override
  String get scrRenameChat3c1a5c => 'Переименовать чат';

  @override
  String get scrChatTitleebf6ab => 'Название чата';

  @override
  String get scrTableMarkdownCopiedToClipboardab1079 =>
      'Уценка таблицы скопирована в буфер обмена.';

  @override
  String get scrTableCopiedAsCsvExcelFormat5b8991 =>
      'Таблица скопирована в формате CSV (формат Excel)';

  @override
  String get scrShareImageeed2ce => 'Поделиться изображением';

  @override
  String get scrSaveImage26b59e => 'Сохранить изображение';

  @override
  String get scrExpandTable2bc101 => 'Развернуть таблицу';

  @override
  String get scrCopyTableff4bcd => 'Копировать таблицу';

  @override
  String get scrSearchWithinTable32a106 => 'Искать в таблице…';

  @override
  String get scrEditMessage96116a => 'Редактировать сообщение';

  @override
  String get scrMessageCopiedToClipboard06eaef =>
      'Сообщение скопировано в буфер обмена';

  @override
  String get scrCopyResponse462164 => 'Копировать ответ';

  @override
  String get scrParametersCopied1560cd => 'Параметры скопированы';

  @override
  String get scrOutputCopied4f221e => 'Вывод скопирован';

  @override
  String get scrEditResend7e7f2d => 'Изменить и отправить повторно';

  @override
  String get scrImageDeletedSuccessfullyddd079 => 'Изображение успешно удалено';

  @override
  String get scrRefreshGallery876b9a => 'Обновить галерею';

  @override
  String get scrQrPreviewbb98ca => 'QR-предварительный просмотр';

  @override
  String get scrReloadPage6e41ee => 'Обновить страницу';

  @override
  String get scrMobileLivePreviewQre25d8e =>
      'Предварительный просмотр на мобильном телефоне (QR)';

  @override
  String get scrOpenInBrowser56c8f9 => 'Открыть в браузере';

  @override
  String get scrNoFileSelectedf76f1c => 'Файл не выбран';

  @override
  String get scrCopiedUrlToClipboard12c5db =>
      'URL-адрес скопирован в буфер обмена.';

  @override
  String get scrNetworkAdapter79a3f5 => 'Сетевой адаптер';

  @override
  String get scrCopyUrl1ad646 => 'Копировать URL';

  @override
  String get scrNoFilesOpenToPreview231b60 =>
      'Нет файлов, открытых для предварительного просмотра';

  @override
  String get scrLivePreviewa62da9 => 'Живой просмотр';

  @override
  String get scrDeviceSimulatorIphoneGalaxyIpada43ef6 =>
      'Симулятор устройства (iPhone, Galaxy, iPad)';

  @override
  String get scrGhpXxxxxxxxxxxxGithubPatXxxx888987 =>
      'ghp_xxxxxxxxxxxx/github_pat_xxxx';

  @override
  String get scrOpenrouterApiKeySkOrV14cb859 =>
      'Ключ API OpenRouter (sk-or-v1-...)';

  @override
  String get scrGoogleGeminiApiKey8b5435 => 'Ключ API Google Gemini';

  @override
  String get scrDeepseekApiKeyce51a0 => 'API-ключ DeepSeek';

  @override
  String get scrOpenaiApiKeyed0504 => 'API-ключ OpenAI';

  @override
  String get scrAnthropicClaudeApiKeye0b9b6 => 'API-ключ Антропного Клода';

  @override
  String get scrGroqApiKey1edb3d => 'Groq API-ключ';

  @override
  String get scrXaiGrokApiKey055efa => 'API-ключ xAI (Grok)';

  @override
  String get scrMistralApiKey81c3ad => 'Мистраль API-ключ';

  @override
  String get scrTabAutocompletef85f02 => 'Вкладка/Автозаполнение';

  @override
  String get scrHoldCtrl0c459a => 'Удерживайте Ctrl';

  @override
  String get scrHoldAlt9544e9 => 'Удерживайте Альт';

  @override
  String get scrHoldShift2f4dec => 'Удерживайте Shift';

  @override
  String get scrEnterConfirma7e58b => 'Войти / Подтвердить';

  @override
  String get scrPasteFromClipboard361c71 => 'Вставить из буфера обмена';

  @override
  String get scrInterruptProcessCtrlC046af5 => 'Прервать процесс (Ctrl+C)';

  @override
  String get scrUpHistory76d36e => 'Вверх (История)';

  @override
  String get scrSearchLogs1b1751 => 'Поиск в журналах...';

  @override
  String get scrNewTaskCronJob2ce82a => 'Новая задача/задание Cron';

  @override
  String get scrRecurringDailyCronJob06610e =>
      'Повторяющееся ежедневное задание Cron';

  @override
  String get scrAddTask44e578 => 'Добавить задачу';

  @override
  String get scrNoActiveTasksOrReminders9e9616 =>
      'Нет активных задач и напоминаний';

  @override
  String get scrTaskTitleEGDrinkWaterbc0391 =>
      'Название задачи (например, «Пейте воду»)';

  @override
  String get scrPromptInstructionEGRemindMe42bd2d =>
      'Подсказка/инструкция (например, «Напомнить мне выпить воды»)';

  @override
  String get scrTelegramBridgeConfiguredc1f885 => 'Телеграм-мост настроен!';

  @override
  String get scrBotTokenFromBotfather7028e0 => 'Токен бота (от @BotFather)';

  @override
  String get scrAllowedChatIdOptionalFilter79d0a1 =>
      'Разрешенный идентификатор чата (необязательный фильтр)';

  @override
  String get scrLeaveBlankToAllowAnyChat92a58a =>
      'Оставьте поле пустым, чтобы разрешить любой чат, или ограничьте свой идентификатор Telegram.';

  @override
  String get scrMcpMarketplace3cd9c7 => 'Торговая площадка MCP';

  @override
  String get scrReconnectAllc27d36 => 'Переподключить все';

  @override
  String get scrStorageAccessFrameworkSaf50ac11 =>
      'Платформа доступа к хранилищу (SAF)';

  @override
  String get scrAgentMemoryRecall2bfa1b => 'Память и вызов агента';

  @override
  String get scrEnableLongTermRagMemoryStore73f349 =>
      'Включить долговременное хранилище памяти RAG';

  @override
  String get scr2Threadsf113dd => '2 темы';

  @override
  String get scr4Threadsa924fa => '4 темы';

  @override
  String get scr6Threadsf8fb37 => '6 тем';

  @override
  String get scr8Threads5795d5 => '8 тем';

  @override
  String get scrCpu0aa1cde => 'ЦП (0)';

  @override
  String get scr8Layers4c8ecb => '8 слоев';

  @override
  String get scr16Layers09879c => '16 слоев';

  @override
  String get scr24Layers3619b2 => '24 слоя';

  @override
  String get scr32Layers81c43f => '32 слоя';

  @override
  String get scr10Fast09026f => '10 (быстро)';

  @override
  String get scr20Balancedb48e84 => '20 (сбалансированный)';

  @override
  String get scr30High257fd3 => '30 (Высокий)';

  @override
  String get scr50Ultra377fcc => '50 (Ультра)';

  @override
  String get scr11Squarefb20a9 => '1:1 Квадрат';

  @override
  String get scr169Landscapecbee15 => '16:9 Пейзаж';

  @override
  String get scr916Portrait9942b6 => '9:16 Портрет';

  @override
  String get scrEulerA1c4180 => 'Эйлер А';

  @override
  String get scrDpm2m9fb4d2 => 'ДПМ++ 2М';

  @override
  String get scrImportGgufModel49311e => 'Импортировать GGUF/модель';

  @override
  String get scrPersonaName4a8baf => 'Имя Персоны';

  @override
  String get scrEGPythonExpert4fca29 => 'например Эксперт по Python';

  @override
  String get scrSystemPromptInstructions6f7595 => 'Системные подсказки';

  @override
  String get scrYouAreAnExpertPythonEngineerc7c260 =>
      'Вы опытный инженер Python...';

  @override
  String get scrWipeAllAppDataa3403e => 'Удалить все данные приложения?';

  @override
  String get scrWipeEverything68c59b => 'Протрите все';

  @override
  String get scrAllChatHistoryWipedCleanly0d53ed =>
      'Вся история чатов удалена.';

  @override
  String get scrVersion100Build19ef9ff => 'Версия 1.0.0 (сборка 1)';

  @override
  String get scrWipeAllLocalData4d16fb => 'Удалить все локальные данные';

  @override
  String get scrHermesMemoryUpdatedSuccessfully843899 =>
      'Память Гермеса успешно обновлена!';

  @override
  String get scrResetEvolutionMemory3ece62 => 'Сбросить память эволюции?';

  @override
  String get scrMemoryResetToCleanDefaults07ce20 =>
      'Сброс памяти для очистки настроек по умолчанию.';

  @override
  String get scrResetMemoryToDefaultsf56fd0 =>
      'Сброс памяти к настройкам по умолчанию';

  @override
  String get scrSystemPersonas7d1565 => 'Системные персонажи';

  @override
  String get scrMakeDefault99e945 => 'Сделать по умолчанию';

  @override
  String get scrGenerationParametersSaved461ab5 =>
      'Параметры генерации сохранены!';

  @override
  String get scrGlobalSystemPromptOptionalbe8e4d =>
      'Глобальная системная подсказка (необязательно)';

  @override
  String get scrDefaultGlobalInstructionsPrependedToAll00ce2d =>
      'Глобальные инструкции по умолчанию добавляются ко всем чатам...';

  @override
  String get scrMakeDefaultProvideraed357 => 'Сделать поставщиком по умолчанию';

  @override
  String get scrProviderTyped67c82 => 'Тип поставщика';

  @override
  String get scrDisplayName8d6b34 => 'Отображаемое имя';

  @override
  String get scrBaseUrl1dbd61 => 'Базовый URL';

  @override
  String get scrModelNameId66e1ea => 'Название/идентификатор модели';

  @override
  String get scrEGGpt4oOpencodeZenbf7902 =>
      'например gpt-4o, открытый код-дзен';

  @override
  String get scrAutoExtractedAccessTokenFromCallback773cab =>
      '✨ Токен доступа автоматически извлекается из URL-адреса обратного вызова!';

  @override
  String get scrFastmcpCalcfa794d => 'FastMCP Калькулятор';

  @override
  String get scrPcToolsSse983c70 => 'Инструменты для ПК (SSE)';

  @override
  String get scrNotionMcpfddf9b => 'Понятие МКП';

  @override
  String get scrGithubMcp8d959f => 'GitHub MCP';

  @override
  String get scrLinearMcp548d2e => 'Линейный МКП';

  @override
  String get scrLocalMemory1c25a1 => 'Локальная память';

  @override
  String get scrServerNameOptional44927d => 'Имя сервера (необязательно)';

  @override
  String get scrEGLinearMcpNotionMcp27e6f7 =>
      'например Линейный MCP / Notion MCP / GitHub MCP';

  @override
  String get scrServerUrl1d5d1e => 'URL-адрес сервера';

  @override
  String get scrHeaderKeyName981a3b => 'Имя ключа заголовка';

  @override
  String get scrEGXApiKeyNotion114800 => 'например X-API-Ключ, Понятие-Версия';

  @override
  String get scrPasteTokene4e79a => 'Вставить токен';

  @override
  String get scrOauthAuthorizationUrlPortal502dee =>
      'URL-адрес авторизации OAuth/портал';

  @override
  String get scrAccessTokenOrRedirectCallbackUrl27da2d =>
      'Токен доступа ИЛИ URL-адрес обратного вызова перенаправления';

  @override
  String get scrPasteAutoExtractToken52b272 =>
      'Вставка и автоматическое извлечение токена';

  @override
  String get scrToggleMcpServers51b281 => 'Переключить серверы MCP';

  @override
  String get scrOpenInEditore7f612 => 'Открыть в редакторе';

  @override
  String get scrFileDoesNotExist45372e => 'Файл не существует';

  @override
  String get scrExtractZipe03f9b => 'Извлечь ZIP-архив';

  @override
  String get scrCompressToZiped33ff => 'Сжать в ZIP';

  @override
  String get scrClosePreviewed326d => 'Закрыть предварительный просмотр';

  @override
  String get scrSortFiles0251b8 => 'Сортировать файлы';

  @override
  String get scrSearchInFolder463d56 => 'Искать в папке...';

  @override
  String get scrScanProject997f01 => 'Сканировать проект';

  @override
  String get scrPreviousMatch2504a1 => 'Предыдущий матч';

  @override
  String get scrNextMatch7b9643 => 'Следующий матч';

  @override
  String get scrToggleReplacebcfb9c => 'Переключить замену';

  @override
  String get scrReplaceCurrentae13d7 => 'Заменить ток';

  @override
  String get scrReplaceAll9bc1c6 => 'Заменить все';

  @override
  String get scrOpenAtLeast2FilesTo71f9ee =>
      'Откройте хотя бы 2 файла, чтобы использовать разделенный режим просмотра.';

  @override
  String get scrForcePush87477f => 'Силовой толчок';

  @override
  String get scrOpenASqliteDatabase26ac1f => 'Откройте базу данных SQLite';

  @override
  String get scrBrowseFiles91b808 => 'Просмотр файлов';

  @override
  String get scrSelectFromTableName9c24ea => 'ВЫБРАТЬ * ИЗ имя_таблицы';

  @override
  String get scrRegularExpression469415 => 'Регулярное выражение';

  @override
  String get scrICaseInsensitive618b07 => 'я (регистронезависимо)';

  @override
  String get scrMMultiLine4c31cd => 'м (многострочный)';

  @override
  String get scrSDotAll6c8dc6 => 's (точка-все)';

  @override
  String get scrTestStringa5103f => 'Тестовая строка';

  @override
  String get scrEnterRegexPattern4f16a7 =>
      'Введите шаблон регулярного выражения...';

  @override
  String get scrEnterTestStringcc7e1a => 'Введите тестовую строку...';

  @override
  String get scrEnterTextf211cc => 'Введите текст...';

  @override
  String get scrRetrySetupbdcb0f => 'Повторить настройку';

  @override
  String get scrCopiedToClipboard0e7383 => 'Скопировано в буфер обмена';

  @override
  String get scrSendRequest590b37 => 'Отправить запрос';

  @override
  String get scrRequestBodyJsonf8d74a => 'Тело запроса (JSON)';

  @override
  String get scrCopyResponsefab0fa => 'Копировать ответ';

  @override
  String get scrCodeCopiedToClipboard7b46fa => 'Код скопирован в буфер обмена';

  @override
  String get scrAuto30278b => 'Обновить страницу';

  @override
  String get scrAutoef590d => 'Клонировать по URL';

  @override
  String get scrAutob3fd71 => 'Создать токен в браузере (1 клик)';

  @override
  String get scrAutoa3cf8d => 'Клонировать публичный репозиторий по ссылке';

  @override
  String get scrAuto90edc1 => 'Клонировать по URL / owner/repo';

  @override
  String get scrAuto9da8b4 => 'Скачать полностью';

  @override
  String get scrAuto8051f2 => 'Поиск репозиториев или вставьте URL...';

  @override
  String get scrAuto9b55d0 => 'Ветка (необязательно, например main)';

  @override
  String get scrAutocb2447 => 'Вставить из буфера обмена';

  @override
  String get scrAutoaf4603 => 'Проверить обновления пакетов';

  @override
  String get scrAuto22b8b5 => 'Обновить пакет';

  @override
  String get scrAuto35b97b => 'Создать плагин';

  @override
  String get scrAutobd829e => 'Редактировать код';

  @override
  String get scrAuto3aac83 => 'Удалить плагин?';

  @override
  String get scrAuto6331bf => 'Удалить плагин';

  @override
  String get scrAuto5f6218 => 'Название плагина';

  @override
  String get scrAutocf8a38 => 'Markdown скопирован в буфер обмена';

  @override
  String get scrAutof5f69b => 'Открыть редактор';

  @override
  String get scrAutoedd9ba => 'Копировать Markdown';

  @override
  String get scrAuto780f33 => 'Текст ошибки скопирован';

  @override
  String get scrAuto7f8ef7 => 'Запись скопирована';

  @override
  String get scrAuto042814 => 'Фоновая память очищена';

  @override
  String get scrAuto86485c => 'Логи скопированы в буфер';

  @override
  String get scrAutoa51b48 => 'Поиск по логам...';

  @override
  String get scrAutoe0dd3d => 'HEX скопирован';

  @override
  String get scrAuto8341cd => 'Вставить HEX';

  @override
  String get scrAuto051263 => 'Вставить Color()';

  @override
  String get scrAutob9a1cb => 'Скопировать HEX';

  @override
  String get scrAuto1d8f49 => 'SHA коммита скопирован!';

  @override
  String get scrAutof671df => 'DIFF И ИЗМЕНЕНИЯ В ФАЙЛАХ:';

  @override
  String get scrAutocee413 => 'Git Graph (Все ветки)';

  @override
  String get scrAuto181337 => 'Коммиты не найдены';

  @override
  String get scrAuto10a0b9 => 'Скопировать SHA';

  @override
  String get scrAuto6c9b40 => 'Обновить дерево Git';

  @override
  String get scrAuto80a8ba => 'Поиск по сообщениям, автору, SHA или веткам...';

  @override
  String get scrAuto198429 => 'Обновить данные';

  @override
  String get apkBuildTab => 'Сборка APK';

  @override
  String get apkBuildSetTitle => 'Набор для сборки Flutter APK';

  @override
  String get apkBuildSetSubtitle =>
      'Только инструменты, необходимые для сборки релизного APK на этом устройстве.';

  @override
  String get apkBuildCheckAction => 'Проверить набор';

  @override
  String get apkBuildAllReady => 'Все инструменты для сборки установлены.';

  @override
  String apkBuildMissingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Не хватает # инструмента',
      many: 'Не хватает # инструментов',
      few: 'Не хватает # инструментов',
      one: 'Не хватает # инструмента',
      zero: 'Все инструменты для сборки установлены',
    );
    return '$_temp0';
  }

  @override
  String get apkBuildInstallAndCheck => 'Установить и проверить';

  @override
  String get apkBuildLogToggle => 'Показать полный лог сборки';
}
