// Ported & adapted from roxum-ide (MIT License) - https://github.com/heckmon/roxum-ide

class AgenticToolSpec {
  final String name;
  final String label;
  final String description;
  final bool requiresWriteAccess;
  final bool defaultEnabled;

  /// When true, the tool remains callable directly or via `searchTools`,
  /// while its JSON schema is deferred out of the initial prompt to cut
  /// per-turn input tokens by 50-65%.
  final bool deferredByDefault;

  const AgenticToolSpec({
    required this.name,
    required this.label,
    required this.description,
    required this.requiresWriteAccess,
    this.defaultEnabled = true,
    this.deferredByDefault = false,
  });
}

const List<AgenticToolSpec> agenticToolSpecs = [
  AgenticToolSpec(
    name: 'readFile',
    label: 'Чтение файла',
    description: 'Читает содержимое файла (до 1200 строк за один вызов).',
    requiresWriteAccess: false,
  ),
  AgenticToolSpec(
    name: 'writeFile',
    label: 'Запись файла',
    description:
        'Создаёт или перезаписывает файл с авто-проверкой ошибок и diff.',
    requiresWriteAccess: true,
  ),
  AgenticToolSpec(
    name: 'editFile',
    label: 'Правка файла',
    description:
        'Точечно заменяет фрагмент кода (с умным поиском отступов и авто-диагностикой).',
    requiresWriteAccess: true,
  ),
  AgenticToolSpec(
    name: 'multiEditFile',
    label: 'Пакетная правка (MultiEdit)',
    description:
        'Применяет сразу несколько правок к одному файлу за 1 шаг (как multiedit в OpenCode).',
    requiresWriteAccess: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'applyPatch',
    label: 'Мультифайловый патч',
    description:
        'Атомарно применяет патч (unified diff или список правок) сразу к нескольким файлам за 1 шаг.',
    requiresWriteAccess: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'projectOverview',
    label: 'Паспорт проекта',
    description:
        'За 1 вызов собирает структуру проекта, стек/SDK, крупные файлы, TODO и git-статус.',
    requiresWriteAccess: false,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'importGraph',
    label: 'Граф импортов / влияние',
    description:
        'Показывает исходящие импорты файла, кто импортирует его (обратные ссылки), циклы и связанные тесты.',
    requiresWriteAccess: false,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'listFiles',
    label: 'Список файлов',
    description: 'Показывает файлы и папки в директории.',
    requiresWriteAccess: false,
  ),
  AgenticToolSpec(
    name: 'globSearchFiles',
    label: 'Поиск по маске',
    description: 'Ищет файлы по glob-шаблону.',
    requiresWriteAccess: false,
  ),
  AgenticToolSpec(
    name: 'grepInFiles',
    label: 'Поиск по тексту',
    description: 'Ищет строки или регулярные выражения в файлах проекта.',
    requiresWriteAccess: false,
  ),
  AgenticToolSpec(
    name: 'codeOutline',
    label: 'Структура кода (AST/Символы)',
    description:
        'Возвращает список классов, функций и строк (#L) без чтения всего файла.',
    requiresWriteAccess: false,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'getLspDiagnostics',
    label: 'Диагностика / ошибки',
    description:
        'Получает ошибки компилятора и анализатора по проекту или файлу.',
    requiresWriteAccess: false,
  ),
  AgenticToolSpec(
    name: 'runCommand',
    label: 'Терминал (Shell / Root / PRoot)',
    description: 'Выполняет команду в терминале проекта с авто-поиском путей.',
    requiresWriteAccess: true,
  ),
  AgenticToolSpec(
    name: 'runRootCommand',
    label: 'Root-команда (su / Shizuku)',
    description:
        'Выполняет привилегированную команду с правами Root/Shizuku (требует включения в настройках AI).',
    requiresWriteAccess: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'deleteFile',
    label: 'Удаление файла',
    description: 'Удаляет файл из проекта.',
    requiresWriteAccess: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'renamePath',
    label: 'Переименование',
    description: 'Переименовывает или перемещает файл/папку.',
    requiresWriteAccess: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'gitStatus',
    label: 'Git status',
    description: 'Возвращает статус git-репозитория.',
    requiresWriteAccess: false,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'gitDiff',
    label: 'Git diff',
    description: 'Возвращает git diff изменений.',
    requiresWriteAccess: false,
  ),
  AgenticToolSpec(
    name: 'createCheckpoint',
    label: 'Git-чекпоинт',
    description:
        'Создаёт git-коммит-снимок текущего состояния перед рискованными операциями.',
    requiresWriteAccess: true,
    deferredByDefault: true,
  ),
  // Дополнительные инструменты (включены по требованию для экономии контекста)
  AgenticToolSpec(
    name: 'readFilesBatch',
    label: 'Пакетное чтение',
    description: 'Читает несколько файлов за один вызов.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'replaceAllInFile',
    label: 'Замена всех вхождений',
    description: 'Заменяет все вхождения строки в файле.',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'insertAtLine',
    label: 'Вставка в строку',
    description: 'Вставляет текст перед или после указанной строки.',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'replaceInProject',
    label: 'Замена по всему проекту',
    description:
        'Заменяет текст/регулярку во всех подходящих файлах проекта (с dryRun).',
    requiresWriteAccess: true,
    defaultEnabled: false,
  ),
  AgenticToolSpec(
    name: 'registerProject',
    label: 'Регистрация проекта',
    description:
        'Добавляет существующую папку проекта в список на главной (для проектов, созданных агентом/терминалом).',
    requiresWriteAccess: false,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'gitCommit',
    label: 'Git commit',
    description: 'Коммитит текущие изменения репозитория одним сообщением.',
    requiresWriteAccess: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'httpRequest',
    label: 'HTTP-запрос',
    description:
        'Выполняет HTTP-запрос (GET/POST/…) и возвращает статус, заголовки и тело.',
    requiresWriteAccess: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'screenshotDiff',
    label: 'Сравнение скриншотов',
    description:
        'Сравнивает два изображения попиксельно: процент различий и суммарную статистику (для visual self-check).',
    requiresWriteAccess: false,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'deviceTap',
    label: 'Тап по устройству',
    description: 'Отправляет тап (x, y) на подключённое Android-устройство.',
    requiresWriteAccess: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'deviceSwipe',
    label: 'Свайп по устройству',
    description: 'Отправляет свайп между двумя точками на устройство.',
    requiresWriteAccess: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'deviceText',
    label: 'Текст в устройство',
    description: 'Вводит текст в сфокусированное поле устройства.',
    requiresWriteAccess: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'deviceKeyEvent',
    label: 'Клавиша устройства',
    description: 'Отправляет keyevent (back/home/enter/код) на устройство.',
    requiresWriteAccess: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'backgroundProcess',
    label: 'Фоновые процессы',
    description:
        'Запуск/остановка/логи долгоживущих процессов (dev-сервер, watch).',
    requiresWriteAccess: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'captureWebPreview',
    label: 'Скриншот веб-страницы',
    description:
        'Рендерит локальный HTML-файл (filePath, через встроенный временный сервер) или URL в PNG-скриншот через headless WebView.',
    requiresWriteAccess: false,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'verifyProject',
    label: 'Полная проверка проекта',
    description:
        'Автоматически определяет стек (Flutter/Dart, Rust, Node/TS, Kotlin/Gradle, Python, Go, статический HTML/CSS/JS и вложенные Android-проекты) и запускает анализ/тесты.',
    requiresWriteAccess: false,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'checkEnvironment',
    label: 'Поиск SDK и окружения',
    description:
        'Ищет установленные в системе Flutter, Dart, Java, Gradle, Node, Python, Git, Rust.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'installPackages',
    label: 'Авто-установка пакетов',
    description:
        'Устанавливает недостающие пакеты и библиотеки (pub, npm, pip, apt, cargo).',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'activeEditorFile',
    label: 'Активный файл',
    description: 'Получает путь к текущему открытому файлу в редакторе.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'currentlySelectedText',
    label: 'Выделенный текст',
    description: 'Получает выделенный текст в активном редакторе.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'getFileInfo',
    label: 'Метаданные файла',
    description: 'Возвращает размер и время изменения файла.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'getPendingEditsForFile',
    label: 'Ожидающие правки',
    description: 'Показывает неподтверждённые изменения агента.',
    requiresWriteAccess: false,
    defaultEnabled: false,
  ),
  AgenticToolSpec(
    name: 'gitLog',
    label: 'Git log',
    description: 'Возвращает последние коммиты git.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'webSearch',
    label: 'Поиск в интернете',
    description:
        'Ищет актуальную документацию, версии пакетов, ошибки и информацию в интернете.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'fetchWebPage',
    label: 'Чтение веб-страницы',
    description:
        'Загружает веб-страницу, документацию или URL по HTTP/HTTPS и извлекает читаемый текст.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'fetchLlmsDocs',
    label: 'Документация llms.txt / README',
    description:
        'Загружает /llms-full.txt, /llms.txt с сайта документации или raw README.md из GitHub API.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'findSymbol',
    label: 'Поиск символа (LSP-индекс)',
    description:
        'Мгновенно находит классы, функции, провайдеры и методы по всему проекту с file:line.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'findReferences',
    label: 'Все использования символа',
    description:
        'Находит все объявления и вызовы символа в проекте перед правкой или рефакторингом.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'captureUiPreview',
    label: 'Визуальное превью UI',
    description:
        'Рендерит экран/виджет Flutter в PNG-скриншот для визуальной самопроверки и показа в чате.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'listPlugins',
    label: 'Список плагинов IDE',
    description:
        'Показывает установленные плагины QuantumIDE, их статус, состав и ошибки JSON.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'getPluginSchema',
    label: 'Схема плагинов IDE',
    description:
        'Возвращает актуальную JSON-схему плагинов, доступные иконки, действия кнопок и секции интерфейса.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'upsertPlugin',
    label: 'Создать / обновить плагин IDE',
    description:
        'Валидирует JSON-плагин, сохраняет его в .quantum/plugins/<id>.json и мгновенно применяет в IDE.',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'togglePlugin',
    label: 'Вкл / выкл плагин IDE',
    description: 'Включает или отключает установленный плагин QuantumIDE.',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'deletePlugin',
    label: 'Удалить плагин IDE',
    description: 'Удаляет JSON-плагин QuantumIDE с диска и обновляет интерфейс.',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'inspectAppLogs',
    label: 'Живой Logcat / логи запуска',
    description:
        'Читает свежие логи logcat (через Shizuku/ADB) и консольный вывод запущенного Flutter-приложения для диагностики крашей.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'captureDeviceScreen',
    label: 'Скриншот реального экрана',
    description:
        'Делает живой скриншот экрана Android (screencap через Shizuku/ADB) для визуальной проверки запущенного приложения.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'hotReloadApp',
    label: 'Hot Reload / Restart приложения',
    description:
        'Отправляет Hot Reload (r) или Hot Restart (R) в активную сессию запуска Flutter и возвращает свежий вывод.',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  // --- New v2.0 Semantic LSP, Rust AST, Git, Test, SQLite & GenUI tools ---
  AgenticToolSpec(
    name: 'readSymbol',
    label: 'Чтение символа (Rust AST)',
    description:
        'Читает точное тело класса, метода или функции (#Lstart-Lend) без загрузки всего файла.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'lspGoToDefinition',
    label: 'LSP: перейти к определению',
    description:
        'Точный семантический переход к определению символа через активный LSP-сервер.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'lspHover',
    label: 'LSP: тип и документация',
    description:
        'Возвращает точный тип, сигнатуру и документацию символа в позиции (line, column).',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'lspReferences',
    label: 'LSP: семантические ссылки',
    description:
        'Находит все точные ссылки на символ через LSP (с fallback на Rust ripgrep).',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'lspRenameSymbol',
    label: 'LSP: переименование символа',
    description:
        'Безопасно переименовывает символ по всему проекту через textDocument/rename.',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'lspCodeActions',
    label: 'LSP: быстрые исправления',
    description:
        'Возвращает и применяет (applyIndex) доступные Quick Fix и рефакторинги LSP для диапазона строк.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'runTests',
    label: 'Запуск тестов',
    description:
        'Запускает тесты проекта (Flutter/Dart, Rust cargo test, Node/TS, Python pytest, Go) с компактной сводкой.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'gitRestoreCheckpoint',
    label: 'Откат к Git-чекпоинту',
    description:
        'Откатывает рабочие файлы к указанному коммиту/чекпоинту (или конкретным файлам).',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'gitBranch',
    label: 'Git ветки и слияние',
    description:
        'Управление ветками (list/create/checkout/merge/delete), включая интеграцию worktree-субагентов.',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'gitBlame',
    label: 'Git blame',
    description: 'Показывает историю изменений строк файла с авторами и коммитами.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'inspectSqlite',
    label: 'Инспектор SQLite (read-only)',
    description:
        'Выполняет только read-only запросы (SELECT / PRAGMA / .tables) к локальной SQLite БД проекта.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'askUser',
    label: 'Интерактивный выбор (кнопки)',
    description:
        'Показывает в чате интерактивную карточку с готовыми вариантами ответа для пользователя.',
    requiresWriteAccess: false,
    defaultEnabled: true,
  ),
  AgenticToolSpec(
    name: 'renderInteractiveUi',
    label: 'GenUI / A2UI виджет в чате',
    description:
        'Рендерит интерактивный Flutter-виджет из доверенного каталога IDE (форма настроек, чек-лист ханков, метрики/график, кнопки действий).',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'formatCode',
    label: 'Форматирование кода',
    description:
        'Автоматически форматирует файлы проекта (dart format / dart fix, rustfmt, prettier, ruff, gofmt).',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'inspectPackage',
    label: 'Инспектор пакета (pub/npm/cargo/pypi)',
    description:
        'Показывает актуальную и локальную версию пакета, описание, документацию и исходники из кэша/lockfile.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'inspectImage',
    label: 'Просмотр изображения (Vision)',
    description:
        'Читает размеры/метаданные картинки из проекта и передаёт её в vision-контекст для визуального анализа.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'saveMemory',
    label: 'Сохранить в память',
    description:
        'Сохраняет архитектурное решение, грабли сборки или правило стиля в память проекта (.quantum/agent_memory.md) или глобально.',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'recallMemory',
    label: 'Прочитать память',
    description:
        'Читает и ищет сохранённые правила и заметки проекта/пользователя из памяти агента.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  // --- v1.9.0 "2027 Pro Suite" (отложенные по умолчанию для экономии токенов) ---
  AgenticToolSpec(
    name: 'webInteract',
    label: 'Интерактивный Web QA',
    description:
        'Открывает сайт/локальный HTML, кликает, вводит текст, скроллит, ловит console.error/404 и делает скриншот.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'androidUiTree',
    label: 'Дерево Android UI',
    description:
        'Читает UIAutomator-иерархию экрана (ADB/Shizuku) и возвращает элементы с точными координатами (cx, cy).',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'apkInspect',
    label: 'Инспектор APK',
    description:
        'Разбирает собранный .apk: размер, ABI, DEX, подпись debug/release, манифест, ассеты и топ тяжёлых файлов.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'syncWebToAndroid',
    label: 'Синхронизация Web -> Android',
    description:
        'Синхронизирует веб-файлы и картинки из корня проекта в assets/www/ Android-обёртки.',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'semanticSearch',
    label: 'Семантический поиск кода',
    description:
        'Локальный BM25-поиск по смыслу (camelCase/snake_case + RU/EN синонимы) без траты облачных токенов.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'lspCallHierarchy',
    label: 'Иерархия вызовов (LSP)',
    description:
        'Показывает входящие и исходящие вызовы функции/метода через LSP callHierarchy (или grep-фолбэк).',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'securityAudit',
    label: 'DevSecOps аудит безопасности',
    description:
        'Ищет утекшие ключи/токены, опасные флаги AndroidManifest/WebView, debug-подпись release и XSS-стоки.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'dependencyAudit',
    label: 'Аудит зависимостей и тулчейна',
    description:
        'Проверяет устаревшие пакеты и совместимость SDK/Gradle/AGP (Flutter, npm, Gradle).',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'sizeDiff',
    label: 'Профилировщик веса и мёртвых ассетов',
    description:
        'Считает вес проекта/APK/картинок, находит неиспользуемые изображения и сравнивает с baseline.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'githubCi',
    label: 'GitHub CI/CD и релизы',
    description:
        'Читает workflow runs, логи упавших шагов, релизы, issues и PR в GitHub Actions.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'repoMap',
    label: 'Карта репозитория',
    description:
        'Ранжированная карта архитектуры: ключевые файлы и символы, с приоритетом по словам задачи (focus).',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'docsLookup',
    label: 'Актуальные версии и документация',
    description:
        'Реальные версии пакетов и документация: pub.dev, npm, Maven Central, Google Maven, crates.io, PyPI и доки (developer.android.com, kotlinlang.org, dart.dev…).',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'pixelDiff',
    label: 'Пиксельный diff скриншотов',
    description:
        'Сравнивает два скриншота (до/после), показывает % и область изменений и сохраняет diff-картинку.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'crashAnalyze',
    label: 'Разбор крашей и logcat',
    description:
        'Находит FATAL EXCEPTION/ANR/native crash/Flutter/WebView ошибки в logcat или файле логов и указывает вероятную причину.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'mcpServe',
    label: 'MCP-сервер QuantumIDE',
    description:
        'Запускает/останавливает локальный MCP-сервер (loopback + токен, только чтение), чтобы другие агенты могли пользоваться инструментами IDE.',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'stepCheckpoints',
    label: 'Пошаговые чекпоинты и откат',
    description:
        'Показывает чекпоинты и diff по каждому шагу агента и откатывает файлы к шагу N (или ко всему ходу при N=0).',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'debugInspect',
    label: 'Отладчик DAP (стеки и переменные)',
    description:
        'Управляет живым отладчиком DAP: статус, брейкпоинты, пошаговый проход, стек вызовов и значения переменных.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'replaceSymbol',
    label: 'AST-замена символа по имени',
    description:
        'Структурно заменяет функцию, метод (`Class.method`) или класс целиком через Rust AST без подбора контекстных строк.',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'generateAppIcons',
    label: 'Генератор иконок приложения',
    description:
        'Офлайн-генерация Android mipmap (mdpi..xxxhdpi), Play Store 512px, Web favicon и OG-изображения 1200x630.',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'backupWorkspace',
    label: 'Бэкап проекта в ZIP',
    description:
        'Создаёт чистый ZIP-бэкап проекта в .quantum/backups/ (без build/, .gradle/, node_modules/, .dart_tool/).',
    requiresWriteAccess: true,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'installAndLaunchApk',
    label: 'Установка и запуск APK',
    description:
        'Сам находит свежий APK, ставит через ADB/Shizuku/Root (или PackageInstaller), запускает, проверяет logcat на краши и снимает первый скриншот.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'deviceAppControl',
    label: 'Управление приложением (Android)',
    description:
        'Запуск, остановка, сброс данных, выдача разрешений, текущий экран и поиск пакетов через ADB, Shizuku или Root.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'tapElement',
    label: 'Тап по элементу UI (текст/id)',
    description:
        'Находит кнопку или поле в androidUiTree по тексту/contentDesc/resourceId и нажимает точно по её центру (без угадывания пикселей).',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'deviceRunFlow',
    label: 'Сценарий UI-тестов (как Maestro)',
    description:
        'Прогоняет многошаговый сценарий (tap, tapText, type, swipe, back, home, wait, assertVisible, screenshot, checkLogcat) и умеет сохранять/повторять .quantum/flows/*.json.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
  AgenticToolSpec(
    name: 'webAuditAllScreens',
    label: 'Веб-аудит всех экранов и размеров',
    description:
        'Автообход HTML-страниц/URL в матрице экранов (360×800, 412×915, 768×1024, 1280×900): консоль, HTTP-ошибки, overflow, скриншоты.',
    requiresWriteAccess: false,
    defaultEnabled: true,
    deferredByDefault: true,
  ),
];

Map<String, bool> normalizeAgenticToolSelections(
  Map<String, bool>? selections,
) {
  return {
    for (final spec in agenticToolSpecs)
      spec.name: selections?[spec.name] ?? spec.defaultEnabled,
  };
}

List<Map<String, dynamic>> filterAgenticToolsBySelection(
  List<Map<String, dynamic>> tools,
  Map<String, bool>? selections,
) {
  if (selections == null || selections.isEmpty) {
    return tools;
  }

  final knownSpecs = {
    for (final spec in agenticToolSpecs) spec.name: spec.defaultEnabled,
  };

  return tools.where((tool) {
    final function = tool['function'];
    if (function is! Map) return true;
    final toolName = function['name']?.toString();
    if (toolName == null || toolName.isEmpty) return true;
    if (selections.containsKey(toolName)) {
      return selections[toolName]!;
    }
    return knownSpecs[toolName] ?? false;
  }).toList();
}

bool isAgenticWriteTool(String toolName) {
  return agenticToolSpecs.any(
    (spec) => spec.name == toolName && spec.requiresWriteAccess,
  );
}

/// Non-coding companion tools (persona memory, reminders, clock, calculator)
/// that stay callable on demand via `searchTools` or exact name without
/// bloating coding prompts or inviting misuse as project task logs.
const Set<String> _extraDeferredToolNames = {
  'learn_user_preference',
  'remember_fact',
  'update_agent_soul',
  'schedule_task',
  'list_scheduled_tasks',
  'cancel_scheduled_task',
  'get_current_time',
  'calculator',
};

bool isAgenticToolDeferredByDefault(String toolName) {
  if (_extraDeferredToolNames.contains(toolName)) return true;
  return agenticToolSpecs.any(
    (spec) => spec.name == toolName && spec.deferredByDefault,
  );
}
