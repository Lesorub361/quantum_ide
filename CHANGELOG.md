# 2.9.37
- Fix Android APK NDK build: удалено устаревшее поле `mparams.use_mmap = true;` в `nativeLoadDraftModel` (`packages/llama_flutter_android/android/src/main/cpp/jni_wrapper.cpp`).

# 2.9.36

## Speculative Decoding UI + пресеты Hybrid / RWKV (O(1) память)
- **Выбор draft-модели в настройках (`local_models_screen.dart`)**: выпадающий список скачанных GGUF-моделей (`Draft-модель (Speculative Decoding)`) и ползунок `Черновых токенов` (`1..8`). Web-безопасный (`m.isDownloaded` / `m.effectiveFilePath`).
- **Связка с движком**: добавлены `draftModelPath` и `draftTokens` в `LocalModelInfo`, `LocalModelStore.updateModelConfig` (с `clearDraftModel`) и автозагрузка/автовыгрузка в `LocalModelEngine` через `LlamaCluster.loadDraftModel`.
- **Новые проверенные пресеты HuggingFace (`HTTP/2 200`) в `local_model_store.dart`**:
  - `granite-4.0-micro-Q4_K_M.gguf` (`2099502528` B, Hybrid Mamba-2 + Transformer, 16K ctx).
  - `rwkv-6-world-7b-Q4_K_M.gguf` (`4776703712` B, O(1) память / линейное внимание, 32K ctx).

# 2.9.35

## Фикс сборки APK, Virtual 1M+ Infinite Context, Speculative Decoding и 4×–44× ускорение Roxum
- **Fix Android APK (`v2.9.34`)**: `nativeSetKvCacheType` перенесён ниже `jstringToStd` в `packages/llama_flutter_android/android/src/main/cpp/jni_wrapper.cpp`.
- **Speculative Decoding (`llama.h` JNI + Kotlin + Dart)**: добавлены `ClusterNative.nativeLoadDraftModel` / `nativeSetDraftTokens`, `ClusterChannel` и `LlamaCluster.loadDraftModel` / `setDraftTokens` (CPU draft-модель с Q8_0 KV, проверкой совпадения словаря и автоматическим откатом на обычный decode при ошибке или отсутствии draft-модели).
- **Virtual 1M+ Infinite Context Engine (`rust/quantum_core/src/infinite_context.rs` + `infinite_context_service.dart`)**: объединяет `redb` + `HNSW` + `Trigram` + `mmap` `.qbg` ProjectGraph, автоматически сохраняет изменения инструментов и инжектит `<infinite_context_pack>` в текущий запрос без поломки KV-кэша системного промпта; добавлено фоновое автообновление `PROJECT_MAP.md` и распознавание его в `local_model_engine.dart`.
- **4 ускорения ИИ-чата Roxum (измерено на ARMv9):**
  - `grepPacked` в `roxum_agentic_tools.dart` и `code_symbol_index.dart` + поддержка `directory` и `whole_word` в `trigram_index.rs`: `170–307 ms` → **`6–8 ms`** (**21×–44× быстрее**).
  - Асинхронный по-сессионный `redb` в `roxum_chat_notifier.dart` (`native_bridge.dart` + `stub_bridge.dart`): `86 ms` (`172 KB`) → **`21 ms`** (`11 KB`, **4.1× быстрее**, off UI thread, прозрачная миграция).
  - Параллельный `rayon` + `WalkBuilder::build_parallel(4)` в `git_engine.rs` (`1124 ms` → **`614 ms`**, быстрее CLI `683 ms`) + `_runFastGitStatus()` и loose-blob `_runFastGitDiff()`.
  - Линейный zero-regex `IncrementalMarkdown.splitBlocks`: **3.36×–4.23× быстрее** (`207 → 61 µs` на 5 KB, `2750 → 650 µs` на 200 KB) + `test/incremental_markdown_test.dart` (**4/4 passed**).

# 2.9.34

## Локальный ИИ: KV-кэш Q8_0 / Q4_0 / F16 (до 32K) + реальный ARMv9 big.LITTLE тюнинг
- **End-to-end `kvCacheType` (`q8_0` / `q4_0` / `f16`)**: прокинут из `local_model_engine.dart` через `LlamaCluster.setKvCacheType` → `ClusterChannel.kt` → `ClusterNative.kt` → `jni_wrapper.cpp` с принудительным `LLAMA_FLASH_ATTN_TYPE_ENABLED` и авто-fallback на `F16 + AUTO FA`.
  - `q8_0` (по умолчанию): в **2× меньше RAM** под KV-кэш.
  - `q4_0`: в **4× меньше RAM** под KV-кэш (открывает **16K–32K** на телефонах 6–8 GB RAM).
- **Реальные замеры на ARMv9 `4× Cortex-A520 + 4× Cortex-A720` (`Qwen2.5-0.5B Q4_K_M`):**
  - `n_threads_batch = n_threads` (исправлена просадка `17.11 → 13.10 tok/s` от лишних spin-waiting воркеров на LITTLE-ядрах).
  - `n_batch = 512`, `n_ubatch = 512`.
  - Пресеты `7B`, `14B`, `DeepSeek-R1 14B`, `32B`, `VL 7B` в `local_model_store.dart` переведены с `threads: 6` → **`threads: 4`** (`19.57 tok/s` vs `15.84 tok/s` на 6 и `8.89 tok/s` на 8!).

# 2.9.33
- Fix CI: удалён неактивированный шаблон `packages/quantum_core_ffi/hook/build.dart`, который Flutter 3.50 автоматически пытался выполнить как build hook (ошибка `output.json not found`).

# 2.9.32

## Zero-Copy NativeFinalizer, redb ACID DB, HNSW, mmap и полный Rust VtGrid
- **Zero-Copy `NativeFinalizer` FFI (`rust/quantum_core/src/zerocopy.rs`, `qc_rope_find_packed_zc`)**: `Uint32List` view напрямую над памятью Rust с авто-освобождением через Dart GC (0 `memcpy`, подключён в `find_controller.dart`).
- **`semanticSearch` TTL-снапшот + 4× unrolled SIMD `cosine` (`rust/quantum_core/src/intel.rs`)**: warm-поиск ускорен до **`38.9 ms`** (`13.3×` быстрее исходных `516.3 ms`).
- **Embedded pure-Rust ACID B-tree DB (`rust/quantum_core/src/redb_store.rs`, `redb v2.6.4`)**: транзакционное хранилище без C-зависимостей + FFI `redbPutSync` / `redbGetSync` / `redbDeleteSync` / `redbListSync`.
- **OS-level `mmap` Zero-Copy кэш (`rust/quantum_core/src/mmap_cache.rs`)**: подключён в `project_graph.rs` для чтения `.qbg` напрямую из памяти.
- **Pure-Rust HNSW Vector Index (`rust/quantum_core/src/hnsw_index.rs`)**: многослойный ANN-граф с 4× unrolled cosine.
- **`vt_grid.rs` + `packages/conduit_vt/lib/src/core/buffer/rust_grid_adapter.dart`**: `scrollback` (2000 строк), alternate screen (`CSI ?1049h/l`), видимость курсора (`CSI ?25h/l`), `snapshot_text`.
- **Шаблон Dart Build Hook** (`packages/quantum_core_ffi/hook/build.dart`) и матрица опциональных тяжёлых движков (`rust/quantum_core/ENGINES_2027.md`).
- Проверки: `cargo test --release --lib` **42 passed**, `cargo build --release` **0 ошибок/предупреждений**, `dart analyze` чистый (`quantum_core_ffi`, `find_controller.dart`, `rust_grid_adapter.dart`).

# 2.9.31

## Масштабное ускорение Rust-движка (Zero-JSON + SIMD + Trigram Index)
UI остался на Flutter (Impeller/Skia), а тяжёлые операции ускорены на чистом Rust без раздувания APK (+0 новых тяжёлых крейтов, совместимо с `arm64-v8a`, `armeabi-v7a`, `x86_64`).

### Результаты замеров (до → после)
| Компонент | Было | Стало | Ускорение |
|---|---|---|---|
| **Поиск по проекту** (`trigram_index.rs` + `qc_grep_packed`) | `230.6–323.3 ms` | **`5.2–11.1 ms`** | **29×–44× быстрее** |
| **Поиск в редакторе** (`rope_doc.rs`, SIMD `memchr::memmem`) | Dart `1.0–13.5 ms` / JSON `6.8–89.4 ms` | **`0.09–2.0 ms`** | **6.3×–11.2× vs Dart, 39×–79× vs JSON** |
| **Парсер терминала** (`conduit_vt`, `qc_vt_parse_batch_packed`) | Dart `4.1–5.8 ms` / JSON `1.0–13.1 ms` | **`0.27–2.76 ms`** | **2.1×–15.9× vs Dart, 3.6×–4.8× vs JSON** |
| **Сетка экрана терминала** (`vt_grid.rs`, dirty-row `u32`) | Dart `EscapeParser` (no-op) `7.08 ms` | **`4.56 ms`** (полная сетка + цвета + скролл) | **1.55× быстрее пустого парсера** |
| **Правки в больших файлах** (`ropey`, 10 вставок в 4 MB) | Dart `98.8 ms` | **`0.57 ms`** | **174× быстрее** |
| **`semanticSearch`** (`intel.rs`) | `516–592 ms` | **`228–231 ms`** | **2.2×–2.6× быстрее** |
| **`ProjectGraphIndex`** (`project_graph.rs`, кэш `.qbg` `QBG1`) | Dart `354 ms` cold (sync на UI) | **`162 ms`** cold (async) | **2.18× быстрее** |
| **`SymbolIndexer.scanWorkspace`** | Dart `853 ms` | **Rust `412 ms`** (1000 файлов: `3.8×`) | **2.1×–3.8× быстрее** |

### Изменения
- **Новый `rust/quantum_core/src/trigram_index.rs`**: чистый Rust inverted trigram index (подход Google Code Search / Zoekt) с автоподключением в `run_grep_packed` и `global_search_panel.dart`.
- **Новый `rust/quantum_core/src/vt_grid.rs`**: нативная сетка терминала на `vte` с отслеживанием и бинарным `u32` экспортом только изменённых строк.
- **Новый `rust/quantum_core/src/project_graph.rs`**: параллельный разбор графа проекта (`rayon`), линейные сканеры без regex, компактный бинарный кэш `.quantum_ide/project_graph.qbg` (magic `QBG1`) и сохранение пользовательских заметок в `PROJECT_MAP.md`.
- **`rust/quantum_core/src/vt_batch.rs` + `packages/conduit_vt/lib/src/core/escape/parser.dart`**: zero-JSON бинарный поток операций VT100 с ASCII fast-path.
- **`rust/quantum_core/src/rope_doc.rs` + `packages/code_forge/lib/code_forge/find_controller.dart`**: zero-JSON SIMD `memchr::memmem` поиск, возвращающий плоский `Uint32List` пар `[startChar, endChar]`.
- **`rust/quantum_core/src/intel.rs`**: `Arc<CachedDoc>`, одиночный параллельный `rayon stat`, предвычисленные `tf`/`path_tokens`, токенизация строк только для топ-K результатов.
- **`lib/core/services/symbol_indexer_service.dart`**: `scanWorkspace` переведён на параллельный вызов Rust `indexWorkspaceSymbols` + `glob` (с Dart fallback).
- **LSP Frame Parser и SSE streaming**: осознанно оставлены на Dart — на замерах малых чанков Dart оказался быстрее из-за отсутствия FFI/JSON накладных расходов.

### Проверки
- `cargo test --release --lib`: **38 passed, 0 failed**
- `cargo build --release`: **0 ошибок, 0 предупреждений**
- `packages/quantum_core_ffi`: `dart analyze` чистый, `dart test` **3/3 passed**

# 1.7.2

## LSP: Kotlin и XML заработали, аудит всех языковых серверов
- **Kotlin (`LspService`)**: время инициализации JVM-сервера поднято с 45с до 150с (в PRoot на телефоне Kotlin LS физически не успевал проиндексироваться), в `initialize` добавлены `workspaceFolders` и полноценные `capabilities` (completion/hover/definition/references/diagnostics), перед стартом прибиваются висячие JVM-инстансы с локами индекса, бинарь резолвится по абсолютным гостевым путям (cargo/go/npm/share) вместо зависимости от PATH. Добавлен маппинг расширения `kts`.
- **XML (`lemminx` + локальный конфиг)**: расширение `xml/xsd/svg/plist` больше не проваливается в пустой сервер. Добавлен нативный XML-сервер LemMinX: новый optional-пакет `xml-lsp` (aarch64/x86_64, без Java, с фолбэками URL), детекция в менеджере пакетов и `deviceTap`-стиль запуска по абсолютному пути из zip. Одновременно добавлен `LanguageConfig 'xml'` с Android-тегами (`LinearLayout`, `ConstraintLayout`, `RecyclerView`…), атрибутами (`android:layout_width`, `layout_weight`, constraints…) и сниппетами — локальные подсказки работают даже без установленного сервера, а внутри тега после пробела предлагаются именно атрибуты.
- **Аудит остальных серверов**: добавлены пропущенные расширения (`htm`, `mjs/cjs/mts/cts`, `scss/less`, `cc/cxx`, `pyw`); исправлен `python-lsp` (линковался только `pyright`, а серверу нужен `pyright-langserver`); `rust-analyzer` и `gopls` теперь находятся в `~/.cargo/bin` и `~/go/bin` (поиск + PATH гостя `:/root/.cargo/bin:/root/go/bin`); кэш доступности бинарей больше не запоминает `false` навсегда (установка пакета на лету подхватывается без перезапуска); трекинг `didOpen` — повторное открытие файла шлёт `didChange`, после рестарта сервера документы открываются заново; null-safe парсинг `label/detail/kind` в completions.

## Агент Roxum: токены, субагенты, устройство, память
- **MCP больше не съедает 10k+ токенов на шаг**: все MCP-инструменты отложены за `searchTools` без порога >4, в промпте только серверы и число инструментов, `searchTools` по умолчанию без схем, в ядре `quantum_agent` лимит активированных отложенных инструментов (8, LRU-вытеснение). Серверы можно закрепить булавкой в MCP-центре («всегда загружать схемы»).
- **Живые субагенты**: ход `delegateSubagent` и `delegateWorktreeAgent` стримится в карточку (вызовы инструментов по мере выполнения), карточка раскрывается во время работы, показывает полное задание родителя, отчёт и кнопку «Открыть полностью» с диалогом сессии.
- **Новые инструменты**: `registerProject`, `gitCommit`, `httpRequest`, `screenshotDiff`, ADB-ввод `deviceTap/deviceSwipe/deviceText/deviceKeyEvent` (с фолбэком на Shizuku), долгоживущие `backgroundProcess` (start/stop/logs/list/clear), `captureWebPreview` (headless WebView → PNG с vision-маркером). Оживлян мёртвый `replaceInProject` в каталоге, удалён фейковый `code_sandbox`.
- **Память и задачи в главном агенте**: Hermes (`learn_user_preference/remember_fact/update_agent_soul`) и cron (`schedule_task/list_scheduled_tasks/cancel_scheduled_task`) подключены в Roxum (раньше были только в старом чате).
- **7 новых встроенных скиллов**: `flutter-performance`, `android-release-signing`, `accessibility-i18n`, `api-integration-dio`, `git-worktree-workflow`, `ui-visual-review`, `security-privacy`.
- **Подтверждения**: опция «Confirm Destructive Tools» в Настройках → Agent tools — writes/shell/installs/git/device-input спрашиваются через `ConfirmActionSheet` с «разрешить навсегда» на сессию (по умолчанию выключено, поведение прежнее).

## Проекты и интерфейс
- **Проекты на Android не пропадают с главной**: при старте сканируются `projects/` и легаси `rootfs/ubuntu/root/projects` с авторегистрацией папок, созданных агентом/терминалом; кнопка рескана в шапке списка проектов; загрузка сохранённого списка устойчива к битым записям; проект регистрируется в списке до инициализации файлов.
- **Чат Roxum**: промежуточная речь шагов больше не пропадает при запуске инструмента (компактная наррация по хронологии, финальный ответ — карточкой), копирование хода копирует весь таймлайн, код-блоки с подсветкой синтаксиса (`flutter_highlight`), длинные ошибки сворачиваются в превью, чип модели не обрезается кнопкой отправки, в футере хода — разбивка «система/инструменты/история» и процент кэша промпта.
- **Критический фикс белого экрана**: `ref.read` внутри `dispose()` Roxum-панели и DeviceMirror бросал в Riverpod 3 («using ref when unmounted») и заливал экран белой error-заливкой при закрытии/разворачивании чата и копировании в редакторе. Нотифаеры теперь сохраняются в полях состояния в `initState`.
- **Клавиатурная панель**: на узких экранах чип позиции скрывается (дублирует статус-бар) и кнопки символов ужаты — лента символов больше не сжимается до одного символа у края.
- **Подсказки редактора (`code_forge`)**: карточка документации подсказки, панель код-действий и hover-карточка клампятся к правому краю вьюпорта редактора и не уезжают за экран при курсоре у края.

## Пакеты и сборка
- Обновлены: `permission_handler 13.1`, `go_router 18.2`, `desktop_drop 0.8`, `dio_smart_retry 7`, `flutter_local_notifications 23.2` (миграция на named-API), `fl_chart 1.3`, `dartssh2 4.4`, `archive/crypto/drift/file_picker/http/markdown/mcp_dart/sqflite/talker/uuid`. `google_fonts 9` и `flex_color_scheme 9` сознательно оставлены на прежних мажорных (переехали на типы форка `material_ui`, несовместимые с темами приложения).
- **Riverpod 3.5**: миграция на legacy-импорты (`StateNotifier/StateProvider/ChangeNotifierProvider`), `valueOrNull` → `value` по всему проекту и тестам.
- Android: `compileSdk 37` (требование новых библиотек, `targetSdk` остался 36), включён AGP 9 built-in Kotlin, линковка `pyright-langserver`, PATH гостя дополнен cargo/go bin.

# 1.7.1

## Исправления провайдеров ИИ, редактора кода и агента Roxum
- **Единый список провайдеров (`AiConnection.allFromSettings` + `AiConnectionsSheet` + `SettingsPage`)**: ключи, сохранённые в старых версиях IDE (`openrouterApiKey`, `openaiApiKey`, `anthropicApiKey`, `geminiApiKey`, `deepseekApiKey`, `groqApiKey`, `xaiApiKey`, `mistralApiKey`, кастомный URL), теперь сразу отображаются в «Провайдеры» и в Настройках с маской ключа, живым счётчиком активных моделей (`Все модели сервера · N активно`), кнопкой редактирования, чистым удалением без «воскрешения» и переключателем «Все модели сервера (авто-каталог)». Добавление нового провайдера больше не скрывает старые.
- **Автодополнение при наборе кода (`StableEditorWidget` + `EditorSuggestionEngine`)**: исправлен баг, из-за которого при обычном буферизованном вводе в `CodeForge` (`dirtyRegion == null`) подсказки сбрасывались и всплывали только при удалении строки; добавлена поддержка Android IME composing (`imeComposition.displayText`), улучшена классификация символов (`keyword` / `class` / `fn` / `prop` / `var` / `snip`) и сортировка префиксов.
- **Окно подсказок (`CodeForge` + `StableEditorWidget`)**: список предложений теперь строго ограничен областью редактора выше клавиатуры и панелей, автоматически переворачивается вверх при нехватке места снизу, окрашивается в активную тему/палитру и отображает цветные семантические Lucide-иконки.
- **Таб-бар, иконки файлов и `TAB` (`EditorTabBar` + `FileIconHelper` + `Breadcrumbs` + `KeyboardAccessoryBar`)**: добавлен автоскролл к активной вкладке, корректный масштаб глифов шрифта `Seti` (чёткие иконки `.dart`/`.json`/`.yaml` во вкладках, заголовке и хлебных крошках), разделитель перед кнопкой «ИИ» и принятие открытой подсказки автодополнения по кнопке `TAB` с визуальной подсветкой.
- **Фиксы Roxum по разбору реальной сессии**: точное отображение числа замечаний `flutter analyze` в сводке «Проверено IDE», авто-маскировка токенов/API-ключей при экспорте чата, корректные заголовки `api.github.com` в `fetchWebPage` (устранение HTTP 403) и явное указание символьных смещений в описании `readOutput`.

# 1.7.0

## Следующее поколение ИИ-агента Roxum (7 крупных улучшений)
- **Живая петля отладки с телефоном (Live Device Debug Loop)**: добавлены 3 нативных инструмента в `RoxumAgenticTools` — `inspectAppLogs` (свежий Android `logcat` через Shizuku/ADB + логи Run/AppLogs терминала), `captureDeviceScreen` (живой скриншот экрана телефона `screencap` с авто-прикреплением в vision) и `hotReloadApp` (отправка Hot Reload `r` / Hot Restart `R` в активный Flutter Run терминал).
- **Умные `@`-упоминания и Контекст-метр**: при вводе `@` (или по кнопке `@`) в чате Roxum открывается меню быстрого контекста (`@terminal`, `@errors`, `@diff`, `@file`, `@skill`), а в полоске контекста появилась кнопка «Сжать» (`/compact`) в 1 тап.
- **Inline AI Edit (`Ctrl+K` / кнопка ✨ ИИ в таб-баре редактора) + Hunk-by-Hunk Diff**: новый `InlineAiEditSheet` редактирует выделенный фрагмент или блок вокруг курсора с живым красно-зелёным diff и применением прямо в буфер редактора; карточки правок в чате поддерживают точечный откат (`↩ Блок`) и обсуждение (`Обсудить`) каждого отдельного блока изменений (`DiffHunkService`).
- **Авто-карта репозитория (Repo Map)**: `CodeSymbolIndex.buildRepoMap` строит компактную карту ключевых файлов, классов и провайдеров и подставляет её в frozen system prompt с 1-го шага без лишних вызовов поиска.
- **Хуки и Guardrails (`.quantum/hooks.json`)**: `RoxumProjectHooks` блокирует опасные команды (`rm -rf /`, `git push --force`, `git reset --hard`) и правку секретных файлов (`.env`, `*.jks`, `*.keystore`, SSH-ключи), поддерживает пост-хуки (`dart format`, `flutter gen-l10n`) и управляется переключателями во вкладке «Скиллы / MCP».
- **Параллельные пишущие субагенты в `git worktree` (`delegateWorktreeAgent`)**: `WorktreeSubagentTool` запускает автономных пишущих субагентов в изолированных ветках `qide-agent-*` для параллельной разработки и чистого слияния.
- **Автообучение `/learn` + Голосовой ввод (Android)**: команда `/learn` (глобальные правила, правила проекта или генерация `SKILL.md`), кнопка «Запомнить» на ходах чата (`RoxumLearnedRules`) и нативная кнопка микрофона на Android (`VoiceInputService` + `RecognizerIntent` в `MainActivity.kt`).

## Исправления UI, тем, провайдеров, MCP и стабильности
- **Карточка последнего проекта (HomePage)**: убрано наложение кнопки «Открыть» на бейдж «ПОСЛЕДНИЙ АКТИВНЫЙ ПРОЕКТ», кнопки быстрого перехода (`Редактор`, `Запуск`, `Сборка`, `Терминал`) и кнопка «Создать» на узких экранах больше не обрезаются.
- **Провайдеры ИИ (`AiConnectionsSheet`)**: добавлены пресеты **OpenAI Compatible** и **Claude Compatible**, явный переключатель формата API (`OpenAI Compatible`, `Claude Compatible`, `OpenAI Responses`, `Gemini`), заголовки вынесены над полями ввода без обрезки текста, а на сохранённых карточках отображаются бейдж протокола и `baseUrl`.
- **Единый фон и палитры (Everforest и др.)**: выбор палитры в оформлении теперь сразу синхронизирует всю IDE (`syncAppWithTerminalPalette = true`), фон и гуттер редактора кода (`CodeForge`) окрашиваются в цвет активной темы, а в терминале, панели проблем, `DeviceMirrorPanel`, `StatusBar` и диалогах убраны захардкоженные чёрные цвета.
- **Поле ввода чата Roxum**: убрана двойная яркая синяя рамка (`filled: false` и сброс всех границ `InputDecorationTheme` внутри `TextField`), обновлён аккуратный фокусный контур единой карточки ввода.
- **Переключатели (`Switch`)**: исправлены невидимые синие-на-синем тумблеры в `AppTheme` и 8 экранах настроек/модалок (чёткий белый бегунок на акцентном треке и контрастная рамка в выключенном состоянии).
- **MCP → вкладка «Компоненты»**: установленные серверы теперь отображают живой статус (`Запущен · N инстр.`, `Установлен · выкл.`, `Ошибка запуска`) и кнопки 1-клик управления (`Запустить`, `Ключ и запуск`, `Выкл.`, `Переподкл.`).
- **RemoteSkills HTTP 403**: проверка новых релизов GitHub-скиллов сначала использует web-редирект `github.com/<repo>/releases/latest` (без лимитов GitHub API 60 req/hr на мобильных NAT IP) с мягким фолбэком.
- **Стабильность `DeviceMirrorPanel`**: устранено асинхронное исключение `Cannot use "ref" after the widget was disposed` в `_initDevice` / `_fetchNextFrame` / `_fetchLogcat`.

# 1.6.1

- Встроен официальный AI-скилл **Material 3 Expressive** (`v0.2.0`) с 18 справочниками `references/`, шаблонами `templates/` и скриптами анализа/оценки UI.
- Добавлен менеджер и автообновление GitHub Agent Skills (`agentskills.io`) прямо в IDE (вкладка «Скиллы / MCP», `/skills update`, `/skills install owner/repo`).
- Расширен `useSkill(name, file)` для чтения `references/` и `templates/` по требованию.

# 1.6.0

## Современный дизайн 2026/2027 и единая палитра Material 3
- Переписана генерация темы `AppTheme.fromConduitPalette`: все поверхности (`surfaceContainerLowest..Highest`), меню, диалоги, чипы и боковые панели строго следуют выбранной палитре в Dark и Light режимах без утечек старой палитры `mandyRed`.
- Полностью переработана Главная страница (`HomePage` + `home_modern_widgets.dart`): Hero Bento с быстрым стартом и поиском, исправленные метрики CPU/RAM на Android, современные карточки проектов с единым набором действий на телефоне и ПК, запоминание скрытых баннеров обновлений.
- Обновлён Проводник (`FileDrawer` + `FileTreeNode`): по умолчанию скрыты `build/`, `dist/`, `target/`, `__pycache__`; исправлены прозрачные имена файлов при поиске и лишняя левая направляющая; добавлена 1-клик кнопка скрытых файлов; починен порядок секций Activity Bar и жест закрытия нижней панели.
- Исправлена ошибка показа устаревшего changelog при проверке обновлений (`app_update_service.dart`).

## Скриншоты AI-агента без квадратов («тофу»)
- В `captureUiPreview` (`roxum_agentic_tools.dart`) добавлена авто-загрузка настоящих шрифтов (`Roboto` всех начертаний, `MaterialIcons-Regular.otf` и пользовательских шрифтов из `pubspec.yaml`) через `FontLoader`, обёртка `RepaintBoundary` и двойная прокачка анимаций — кириллица и иконки рендерятся корректно.
- Кнопка прокрутки вниз в чате Roxum перенесена в правый нижний угол, чтобы не перекрывать кнопку «Открыть» на превью.

## Кастомизация UI, Conduit-терминал и Настройки
- Удалён мёртвый код старого терминального бара (`quantum_terminal_action_bar.dart`) и неиспользуемого PTY-агента в `EditorNotifier`.
- `UiCustomizerModal` переписан под новый **Conduit-терминал**: виртуальные клавиши, ряды, высота, размер шрифта и видимость панели применяются в реальном времени; убраны мёртвые вкладки (`Bottom Nav`, `aiAgent`, `run`/`build`); добавлена кнопка «Настроить через Roxum ИИ».
- Все шрифты в редакторе, Conduit-терминале и Настройках переведены на единый офлайн-реестр `bundled_fonts.dart` (`JetBrainsMono`, `FiraCode`, `AtkynsonMonoNerdFontMono`, `cascadia`, `hack` и др.).
- В Настройки и Conduit Appearance добавлены стиль курсора (`block`/`bar`/`underline`), плотность фона терминала, режим аппаратной клавиатуры, переключатель AI Ghost Text, безопасные границы шрифта (`8..28`), реальная привязка `autoSave` и восстановление выбранного CLI-агента.
- Исправлен `Terminal Hub` (`QuantumTerminalToolsModal`): AI-анализ ошибок и генерация команд теперь открывают Roxum ИИ на телефоне и ПК.

## Рабочие плагины, расширения и AI-нативность Roxum
- Улучшен `QuantumPluginService`: детерминированное слияние раскладок с приоритетом `ui_layout_custom`, поддержка сниппетов (`snippets`), отслеживание ошибок JSON (`pluginErrors`), регистронезависимые иконки (`CustomIconResolver`) и расширенный реестр иконок.
- Подключены все поверхности плагинов: `customButtons` в шапке редактора и Command Palette (`>`), `customBots` как переключаемые AI-персоны в чате Roxum, `snippets` в автодополнении `CodeForge` и панели Snippets.
- Починены все 4 встроенных инструмента в `ExtensionsPanel`:
  - **Todo Tree**: точный поиск только по комментариям + переход прямо к файлу и строке в редакторе.
  - **Test Runner**: парсинг `flutter test --machine` / `dart test --reporter json` с длительностью, ошибками и кнопкой «Починить ИИ».
  - **Dependency Checker**: корректный разбор `pubspec.yaml` + живой `flutter/dart pub outdated --json` и поддержка `package.json`.
  - **Snippets**: вставка полного шаблона кода прямо в редактор (встроенные + плагины).
- Добавлена 3-я вкладка **«Скиллы / MCP»** и кнопки «Создать / улучшить с Roxum».
- В Roxum открыт доступ к `.quantum/plugins` и `.quantum/skills`, добавлены 5 нативных инструментов (`listPlugins`, `getPluginSchema`, `upsertPlugin`, `togglePlugin`, `deletePlugin`) и встроенный скилл `quantum-plugin-author`.

# 1.5.26

## Новое ядро ИИ-агента (`quantum_agent`)
- Переписан движок агента (`packages/quantum_agent`) и подключён единым `AgentEngine` без дубликатов во все чаты (Roxum IDE + PocketStrike).
- Тройная защита от зацикливания: точный повтор, серия однотипных пустых поисков (включая `grep`/`find` в shell с `cd ... &&`) и повторяющиеся ошибки; автоматическая эскалация со сводкой.
- Умный `ContextManager`: компактное сжатие старых результатов инструментов и фактическая сводка пропущенных шагов.
- Полные логи сборок больше не теряются: порог `_runShell` поднят до 40 000 символов, длинный вывод сохраняется и дочитывается агентом через `readOutput`.
- Прогрессивная загрузка скиллов (`useSkill` + каталог из `~/.quantum/skills` и проекта), поиск схем инструментов и MCP (`searchTools`), живое планирование (`updatePlan`), хуки (`AgentHooks`).
- Расширен `checkEnvironment` (проверка `uname -m`, `qemu-x86_64`, `gen_snapshot` и флага `use_integer_division` для `android-arm-release`), обновлён системный промпт с протоколом диагностики сборок `-v` и ARM64.

## Интерфейс чата
- Карточка живого плана выполнения (`updatePlan`) с прогресс-баром и статусами шагов прямо в ходе чата.
- Слэш-команды с автодополнением при вводе `/`: `/plan`, `/compact`, `/skills`, `/mcp`, `/undo`.
- Кнопка «Откатить» в футере хода для быстрого отката всех правок конкретного хода.
- Увеличен лимит вывода инструментов в экспорте чата (3000 символов с сохранением хвоста ошибок).

# 1.5.25

## Агент
- Подсказка «вызови инструмент» повторяется до 3 раз и не отключается после первого вызова.
- Лимит шагов 30 с предупреждением при исчерпании.
- Обрыв потока ловится и повторяется один раз; провайдеры используют устойчивый DNS-клиент.
- Responses API больше не теряет аргументы инструментов.
- Ошибки инструментов показываются красными; вывод dart analyze ограничен.
- Отмена правки после восстановления сессии больше не стирает файл.

## Интерфейс
- Чат: исправлено переполнение ряда кнопок, клавиатура, автопрокрутка, раскрытие шагов.
- Редактор: подсветка текущей строки, обводка скобок, миникарта, гуттер и вкладки по палитре.
- Проводник: цвета git по палитре и состояние конфликтов.
- Все шрифты встроены — интерфейс работает офлайн.
- PocketStrike доступен из меню «Инструменты».

# 1.5.2

## Производительность и красный экран ошибок
- Исправлен крик Riverpod «Tried to modify a provider while the widget tree
  was building»: `EditorNotifier` мог менять состояние во время `initState`
  редактора `code_forge`; теперь обновление отложено в `Future.microtask`.
- Локальная копия `code_forge` (`packages/code_forge`): курсор больше не
  запрашивает кадр 60 раз в секунду — мигание через Timer 2 Гц.
- `hitTest` редактора больше не падает на ещё неразложенном RenderBox
  (`Null check operator` в `MouseTracker`).
- Проводник редактора обёрнут в `RepaintBoundary` — перерисовки редактора не
  тянут дерево файлов.
- `QuantumPluginService` больше не падает из‑за недоступного
  `/root/.quantum/plugins` на ПК.

## Рабочий ИИ-агент
- Модели, которые присылают `tool_calls` внутри `message` (Ollama и локальные
  OpenAI-совместимые серверы), больше не вызывают инструменты с пустыми
  аргументами: `ToolCallFragmentBuilder` кодирует `Map`, а провайдер читает и
  `delta`, и `message`.
- Агент больше не запрещает повторное чтение файла (чтение и так сокращается до
  outline). После записи файла кэш чтения сбрасывается.
- Если модель отвечает текстом «сейчас поправлю»/`I'll fix` вместо вызова
  инструмента, движок один раз требует реальный tool call.
- Агент явно сообщает, что для правок нужен открытый проект, вместо записи в
  `Directory.current`.
- Таймаут шага поднят с 90 с до 240 с.
- Инструменты `checkEnvironment`, `installPackages`, `activeEditorFile`,
  `currentlySelectedText`, `getFileInfo` включены по умолчанию; локальные GGUF
  модели больше не обещают поддержку инструментов, которой нет.

## Интерфейс планшета 1280×800
- Home: «Создать проект» — главная кнопка, навигация разбита на секции
  «Проект / Инструменты / Система», у последнего проекта появились быстрые
  действия «Редактор · Запуск · Сборка · Терминал».
- Исправлен пустой список проектов: последний проект больше не исчезает из
  сетки.
- Панели запуска и сборки: вместо ряда разноцветных кнопок — две основные,
  «Ещё» и «Стоп»; полный список открывается одним листом.
- Activity bar редактора: 4 основных раздела, остальные — в «⋯».
- Верхняя панель редактора: Widget Preview и «Сохранить и выйти» убраны в
  меню «⋯».
- На широком экране скрыта лишняя полоса undo/copy под редактором.

## Исправления
- 196 строк вида `'AppLocalizations.of(context)!.key'` в 49 файлах выводились
  на экран как текст — теперь это реальные локализованные строки.
- Удалены мёртвые файлы: `build_diagnostics_service.dart`,
  `lsp_autocomplete_service.dart`, `service_providers.dart`.
- Установка pub-пакета работает и без заранее открытого workspace: берётся
  последний проект.

# 1.5.0

## Один редактор
- `code_forge` 12.1.0 — единственный редактор кода: rope-буфер, отрисовка только
  видимых строк, сворачивание, миниатюра, поиск/замена, LSP.
- Удалены `flutter_code_crafter`, `re_editor` и `CodeForgeEditorWidget` с
  дублирующим контроллером. Текст больше не копируется между редакторами.
- Автодополнение: `EditorSuggestionEngine` (LSP + ключевые слова + слова файла +
  Emmet + элементы после точки) пишет прямо в `suggestionsNotifier`.
- AI ghost text: `InlineCompletionService` через провайдеры Roxum.
- Undo/redo на `UndoRedoController` (code_forge), панель клавиатуры и статус-бар
  переведены на `CodeForgeController`.
- Удалены мёртвые сервисы и 36 файлов, не достижимых из `main.dart`.

# 1.4.3

# Changelog

## 1.4.2
- **Исправление зацикливания Roxum-агента (620k токенов за один ход)**:
  - `ALREADY READ` теперь возвращается при КАЖДОМ повторном чтении неизменённого файла (раньше только один раз, после чего снова выдавался весь файл — отсюда 5 перечитываний `todo_item.dart`). Добавлен компактный outline объявлений, чтобы модель могла править код без повторного дампа.
  - Loop guard в `AgentEngine` нормализует чтения по пути файла: `readFile(path)`, `readFile(path, L1-60)` и `readFile(path, L100-200)` считаются одним и тем же вызовом и пресекаются после 3 повторов.
  - Лимит шагов Roxum снижен с 48 до 24.
  - Пустой ответ после tool-вызовов больше не предлагает «повторить запрос», а показывает проверенные изменения и диагностику.

## 1.4.1
- **Исправление CI-сборки APK после слияния PocketStrike**:
  - Лицензии NDK принимаются после установки пакета `ndk;28.2.13676358` (ранее принимались до установки, из-за чего сборка падала).
  - Патч `proguard-android.txt` → `proguard-android-optimize.txt` применяется после `flutter pub get`.
  - Удалён конфликтующий `ndk abiFilters = arm64-v8a` (конфликтовал с `--split-per-abi`).
  - Добавлен `--android-skip-build-dependency-validation` для обхода предупреждений Gradle/AGP/Kotlin.

## 1.4.0
- **Слияние PocketStrike AI workstation (feat/pocketstrike-full-merge)**:
  - Встроен PocketStrike — офлайн-ИИ рабочая станция на нативном GGUF инференсе (llama.cpp, ARM NEON) внутри QuantumIDE, доступна по роуту `/pocketstrike` со своим навигатором (без коллизий с основными путями IDE).
  - Локальные quantized модели SmolLM2 135M/360M, Llama 3.2 1B/3B, Qwen 2.5 0.5B, DeepSeek-R1-Distill 1.5B с 1-тап загрузкой из HuggingFace и загрузкой в RAM.
  - Многошаговый ReAct-агент с встроенными инструментами (файловая система, устройство, Android автоматизация, cron-задачи).
  - Model Context Protocol (MCP) клиент с маркетплейсом серверов (Brave Search, GitHub, Puppeteer, PostgreSQL и др.).
  - Генерация изображений по команде `/image ...` (Pollinations / FLUX-совместимый движок) и галерея с預росмотром.
  - Система自我развивающейся памяти Hermes (`USER.md`, `MEMORY.md`, `SOUL.md`) между сессиями.
  - Фоновый 24/7 Telegram-релей и автономный ассистент на телефоне.
  - Добавлены зависимости: `llama_flutter_android`, `flutter_background_service`, `image`, `flutter_markdown`, `markdown`, `flutter_local_notifications`.
  - Кнопка «Pocket» в нижней навигации Android для быстрого перехода в работустанцию.
  - Веб-заглушки для Android-only нативного рантайма (web-сборка сохранена).
- **Версия поднята до 1.4.0 (build 350)**.

## 1.2.267
- **Стабильность сборки APK / AAB и защита от вылетов (OOM / Android LMK)**:
  - Унифицированы лимиты памяти (`jvmHeap`, `dartHeap`, `workers`) в `BuildResourceOptimizer` и `_quantum_tune_gradle()` для устройств с ограниченной свободной RAM (исключены вылеты приложения на финальной стадии R8 / упаковки).
  - Добавлены `-Dorg.gradle.vfs.watch=false`, `-Dkotlin.daemon.jvm.options=-Xmx512m` и `CMAKE_BUILD_PARALLEL_LEVEL` для предотвращения ухода в swap при сборке C++/NDK плагинов.
  - Убраны глобальные `GLIBC_TUNABLES` и медленные `BOX64_*` флаги из общих переменных сборки (теперь они применяются точечно только к `gen_snapshot` через `/etc/box64.box64rc`), что ускоряет OpenJDK, Gradle, R8, Kotlin и `clang++`.
- **Поддержка Java / Kotlin (`gradlew`) и ускорение Flutter-сборки**:
  - Кнопки сборки Java и Kotlin в `SidebarBuildPanel` переведены на обёртку `gradlew` (вместо `bash ./gradlew`), благодаря чему автоматически применяются нативный `/usr/bin/aapt2`, `--console=plain`, настройка памяти и `Build Doctor`.
  - Убран флаг `-v` из штатного `flutter build`, добавлен кэш-маркер `/tmp/.quantum_healed_ok` и умный повтор с `BOX64_DYNAREC=0` только при реальном сбое нативного/Box64 рантайма.
  - Добавлен GitHub Actions workflow (`build-gen-snapshot.yml`) для автоматической сборки нативного ARM64 `gen_snapshot` и его авто-подхвата в `quantum-heal-x64`.
- **Оптимизация UI логов и очистка диагностики**:
  - Кэширован парсинг логов и ошибок в `BeautifulLogsViewer`, добавлено батчирование обновлений в `BuildProgressTracker`.
  - Удалены неиспользуемые legacy-файлы `xterm` (`terminal_selection_overlay.dart`, `terminal_text_selection_modal.dart`), убраны 2 ложные ошибки анализатора и 200+ предупреждений `deprecated_member_use` для `material.dart`.

## 1.2.235
- **Conduit Terminal Reflow & Pinch-to-Zoom Artifacts Fix (`conduit_vt`, `ConduitTerminalSurface`)**:
  - Fixed ghost character artifacts (`' ' : : #`, `⠋`, `⠙`, `⠸`, `□`) appearing after pinching to zoom in and out by zeroing stale cells in [`BufferLine.resize`](packages/conduit_vt/lib/src/core/buffer/line.dart) and [`_LineBuilder`](packages/conduit_vt/lib/src/core/reflow.dart), tracking cursor coordinates across `reflow()` with `CellAnchor` in [`Buffer.resize`](packages/conduit_vt/lib/src/core/buffer/buffer.dart), and triggering immediate repaints in [`RenderTerminal`](packages/conduit_vt/lib/src/ui/render.dart) and [`Terminal.resize`](packages/conduit_vt/lib/src/terminal.dart).
  - Quantized pinch-to-zoom font steps in [`ConduitTerminalSurface`](lib/features/terminal/conduit/conduit_terminal_surface.dart), removed duplicate pinch/tap wrappers in [`terminal_panel_content.dart`](lib/features/terminal/presentation/widgets/terminal_panel_content.dart), and debounced PTY resize in [`dedicated_terminal_notifier.dart`](lib/features/terminal/presentation/notifiers/dedicated_terminal_notifier.dart).
- **Multi-Line Wrapped URL Opening & Smooth Selection Handles (`Buffer`, `TerminalView`, `QuantumLinkDetector`)**:
  - Added multi-line URL stitching (`findUrlRangeAt` / `getUrlAt`) in [`Buffer`](packages/conduit_vt/lib/src/core/buffer/buffer.dart) and [`QuantumLinkDetector.findLinkInBuffer`](lib/features/terminal/engine/quantum_link_detector.dart) so tapping or long-pressing any line of a multi-line wrapped URL (including `agy` OAuth links) opens and selects the full unbroken URL without `\n` breaks.
  - Fixed selection handle dragging in [`TerminalView`](packages/conduit_vt/lib/src/terminal_view.dart) and [`RenderTerminal`](packages/conduit_vt/lib/src/ui/render.dart) with finger-offset tracking, viewport edge auto-scroll, and toolbar suppression while dragging.

## 1.2.234
- **Redesigned Professional Git UI & Workflow (`GitPanel`, `GitGraphPage`)**:
  - Replaced cluttered stacked toolbars and clipped horizontal buttons with a clean compact header, full-width segmented quick-action bar (`Sync`, `Fetch`, `Pull`, `Push`, `Stash`), overflow menu, and streamlined tabs (`Изменения`, `История`, `Ветки`, `Релизы`).
  - Upgraded **Changes** composer & file rows with clearer staging state, diff summary stats (`+N / -M`), clean working tree summary card with latest commit preview, and context actions.
  - Upgraded **Branches & Stash** manager with search bar, active `HEAD` tracking card (upstream / ahead-behind / push & graph shortcuts), expandable local & remote branch lists with one-tap Switch / Merge / Rename / Delete / Fetch / Checkout, and Stash cards (`Diff`, `Apply`, `Pop`, `Drop`).
- **Unified Git Theme & `ConduitPalette` Synchronization (`GitThemeColors`)**:
  - Added [`GitThemeColors`](lib/features/git/presentation/widgets/git_theme.dart) resolving active `ConduitPalette` when `syncAppWithTerminalPalette` is enabled and falling back to Material 3 `ColorScheme`.
  - Applied dynamic theme/background/accent colors across all Git screens and dialogs: [`GitPanel`](lib/features/git/presentation/widgets/git_panel.dart), [`GitGraphPage`](lib/features/git/presentation/pages/git_graph_page.dart), [`GitDownloadDialog`](lib/features/git/presentation/widgets/git_download_dialog.dart), [`GitDiffPage`](lib/features/git/presentation/pages/git_diff_page.dart), [`DiffViewerPage`](lib/features/git/presentation/pages/diff_viewer_page.dart), and [`GitMergeConflictPage`](lib/features/git/presentation/pages/git_merge_conflict_page.dart).

## 1.2.233
- **PRoot `localhost` DNS Fix for `agy` & Go Binaries (`/etc/hosts` + `/etc/nsswitch.conf`)**:
  - Fixed `Failed to start: listen tcp: lookup localhost on 8.8.8.8:53: no such host` when running `agy` in PRoot.
  - Added [`_writeHostsFile`](lib/core/services/runtime_service.dart) (`127.0.0.1 localhost ...` / `::1 localhost`) and [`_writeNsswitchConf`](lib/core/services/runtime_service.dart) (`hosts: files dns`), bind-mounted them in `init-host` and Android [`ProcessManager`](android/app/src/main/kotlin/com/example/quantum_ide/ProcessManager.kt), and generated them in [`BootstrapManager.writeResolvConf`](android/app/src/main/kotlin/com/example/quantum_ide/BootstrapManager.kt).
- **Editor Accessory Bar Theme Consistency (`KeyboardAccessoryBar`)**:
  - Replaced hardcoded black/slate backgrounds (`#0D0F14`, `#131722`, `#141720`, `#161927`) in [`KeyboardAccessoryBar`](lib/features/editor/presentation/widgets/keyboard_accessory_bar.dart) (toolbar with Undo/Redo/Arrows/Copy/Search, symbol keys, line/col pill, snippet sheet, and go-to-line dialog) with active `ConduitPalette` (`resolveConduitPalette`) and `Theme.of(context).colorScheme` colors.

## 1.2.232
- **Ubuntu 24.04 `/lib -> usr/lib` Auto-Repair & `GLIBC_2.38` Mismatch Recovery**:
  - Updated [`isGuestLibcBroken`](lib/core/services/runtime_service.dart) and [`_repairGuestLibcIfBroken`](lib/core/services/runtime_service.dart) to detect BOTH missing `/lib` (`execve("/usr/bin/bash"): Function not implemented`, `basename: required file not found`) AND broken `/lib` directories downgraded to Ubuntu 20.04 `glibc 2.31` on Ubuntu 24.04 (`libc.so.6: version 'GLIBC_2.38' not found`). Restores `/lib -> usr/lib` + `usr/lib/ld-linux-aarch64.so.1` purely in Dart (without shelling out to `cp`), strips `2.31` leftovers, and blocks downloading `libc6_2.31` onto Ubuntu 24.04.
  - Updated [`_generateQuantumHealX64Script`](lib/core/services/runtime_service.dart) (`quantum-heal-x64`, used by `flutter-release-engine`, `flutter-release-fix`, and `build-fix`) to extract `libc6:amd64` `.deb` archives into a temporary staging directory instead of `/` and prefer Ubuntu 24.04 `libc6_2.39` first, preventing `dpkg -x` from overwriting `/lib -> usr/lib`.
- **Clean `flutter()` Gradle Config Wrapper (`BASHRC_VERSION=33`)**:
  - Updated [`RuntimeService`](lib/core/services/runtime_service.dart) `.bashrc` and `.zshrc` `flutter()` wrappers to create `/root/.gradle` alongside `~/.gradle` and verify `[ -d "$(dirname "$gp")" ]` and `[ -w "$gp" ]` before writing `gradle.properties`, eliminating `bash: /root/.gradle/gradle.properties: No such file or directory` stderr spam.
- **Antigravity CLI (`agy`) Flag Compatibility**:
  - Removed the injected `--settings '{"enableTerminalSandbox":false}'` flag from `.bashrc`/`.zshrc` `agy()` wrappers and [`CliAuthService`](lib/core/services/cli_auth_service.dart) (`flags provided but not defined: -settings`).

## 1.2.231
- **Ubuntu 24.04 Migration & Rootfs Cleanup (`EACCES` / `errno = 13` Fix)**:
  - Added [`_forceDeleteDirectory`](lib/core/services/runtime_service.dart) (`chmod -R u+rwX` + `rm -rf` with non-symlink-following Dart fallback) for `migrateToUbuntu2404()`, `reset()`, and `preserved_home` cleanup.
  - Updated Android [`BootstrapManager.deleteRecursively`](android/app/src/main/kotlin/com/example/quantum_ide/BootstrapManager.kt) to avoid following symlinks (`Os.lstat` / `S_ISLNK`) and restore owner permissions (`Os.chmod`) prior to deletion.
  - Preserved symlinks and avoided `followLinks: true` when backing up/restoring `/root` files during migration.
- **CodeCrafter Editor Blank/Gray Screen Fix**:
  - Fixed `CodeCrafterController` throwing on `null` language IDs (`pubspec.lock`, `gradle.properties`, plain-text files) which triggered release `RenderErrorBox(0xF0C0C0C0)` while keeping only the line-number gutter visible.
  - Cleared stale `_langId` on switching to plain-text files, added parser/bounds guards across `buildTextSpan`, `Gutter`, and `CodeArea`, replaced `double.maxFinite` / negative widths and empty `ThemeData()`, and wired proper `didUpdateWidget` / `dispose` cleanup.
  - Extended `CodeCrafterEditorWrapper._resolveLanguage` for `pubspec.lock`, `podfile.lock`, `Dockerfile`, `Makefile`, `.properties`, `.gradle`/`.groovy`, `.ini`/`.cfg`/`.conf`/`.toml`/`.env`, `.arb`, and `.plist`.
- **PRoot Terminal TLS / `x509` Certificate Verification Fix**:
  - Added `_repairCaCertificatesIfNeeded()` in `RuntimeService.init()` to merge guest Mozilla CAs with Android host system/user CA certificates (`/apex/com.android.conscrypt/cacerts`, `/system/etc/security/cacerts`, `/data/misc/user/0/cacerts-added`) into `/etc/ssl/certs/ca-certificates.crt`.
  - Exported `SSL_CERT_FILE`, `SSL_CERT_DIR`, `REQUESTS_CA_BUNDLE`, `CURL_CA_BUNDLE`, `NODE_EXTRA_CA_CERTS`, and `GIT_SSL_CAINFO` across `.bashrc` (`BASHRC_VERSION=32`), `init-host`, `RuntimeService.env`, and Android `ProcessManager`.

## 1.2.230
- **CodeCrafter LSP Bridge (`LspBridgeConfig`)**: connected QuantumIDE's shared `LspService` to `CodeCrafter` for live red/yellow error underlines (`publishDiagnostics`), LSP autocomplete with symbol icons, and hover documentation popups without spawning duplicate LSP processes.
- **Word Autocomplete Fallback**: improved word-based suggestions when LSP is not ready or unavailable (case-insensitive matching, proper cursor prefix filtering).

## 1.2.229
- **Autocomplete Overlay & Theme Consistency**: styled `SuggestionStyle` and `HoverDetailsStyle` in `CodeCrafterEditorWrapper` to match the active palette, removed hardcoded dark backgrounds in `Breadcrumbs` and AI chat code blocks.
- **Runtime Stability Fixes**:
  - Fixed `Bad state: Cannot use "ref" after the widget was disposed` in `StableEditorWidgetState.dispose`.
  - Handled HTTP `402`/`401` errors in `flutter_code_crafter` AI inline completion with a 5-minute cooldown instead of uncaught async exceptions.
  - Guarded `/root/android-sdk` permission checks (`PathAccessException`) in `PackageService` on desktop Linux.
  - Caught missing binary `ProcessException` errors during `McpService` auto-connect.

## 1.2.226 – 1.2.228
- Enabled `CodeCrafter` as the default editor with `allLanguages` syntax highlighting and adaptive `editorTheme`.
- Added explicit `GptMarkdownStyleSheet` styling in Roxum Chat for headings, inline code, tables, and links.
- Split Roxum Chat code-block actions into terminal execution vs editor insertion, and added anti-hallucination tool guards in `RoxumAiClient`.

## 1.2.53
- Fixed Dart VM release engine crash on Redmi/Xiaomi devices by properly patching PRoot Flutter Engine snapshotter.
- Cleaned up Gradle flags to ensure seamless compatibility with GitHub Actions CI/CD builders.
- Full multi-stack build support with ready-to-build templates for Flutter, Kotlin, and Java projects.
- Integrated Box64 emulator for on-device execution of x86/x86_64 binaries.

## 1.2.52
- Performance optimizations to reduce CPU and RAM usage.
- Editor: replaced heavy `ref.watch(aiProvider)` rebuilds with targeted listeners.
- File reading optimized: binary check + `readAsString` for text files.
- AI sessions saving debounced to reduce disk IO.
- Workspace switching now properly clears old project files.
- Terminal: improved text selection behavior and copy/paste handling.
- Terminal: fixed encoding-related character display issues.
- Auto-save debounce increased and save-on-background enforced.
- Max open editor tabs limited to prevent memory growth.

## 1.2.1
- Stable release with improvements and bug fixes.
