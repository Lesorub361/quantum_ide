// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'QuantumIDE';

  @override
  String get explorer => 'Explorador';

  @override
  String get newFile => 'Nuevo archivo';

  @override
  String get newFolder => 'Nueva carpeta';

  @override
  String get refresh => 'Actualizar';

  @override
  String get rename => 'Renombrar';

  @override
  String get delete => 'Eliminar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get create => 'Crear';

  @override
  String get projectNotOpened => 'Proyecto no abierto';

  @override
  String get selectFileToStart =>
      'Selecciona un archivo en el explorador para empezar a trabajar';

  @override
  String get openExplorer => 'Abrir Explorador';

  @override
  String get confirmDelete => 'Confirmar eliminación';

  @override
  String areYouSureDelete(String name) {
    return '¿Está seguro de que desea eliminar $name?';
  }

  @override
  String get terminal => 'Terminal';

  @override
  String get run => 'Ejecutar';

  @override
  String get build => 'Compilar';

  @override
  String get aiAgent => 'Agente IA';

  @override
  String get servers => 'Servidores';

  @override
  String get buildLogs => 'Registros de compilación';

  @override
  String get appLogs => 'Registros de la aplicación';

  @override
  String get copy => 'Copiar';

  @override
  String get stop => 'Detener';

  @override
  String get hotReload => 'Recarga rápida';

  @override
  String get clear => 'Limpiar';

  @override
  String get runProject => 'Ejecutar proyecto';

  @override
  String get pubGet => 'Pub Obtener';

  @override
  String get setupSdk => 'Configurar SDK';

  @override
  String get clean => 'Limpiar';

  @override
  String get buildApk => 'Compilar APK';

  @override
  String get welcomeMessage => 'Bienvenido a su entorno premium.';

  @override
  String get typeRunToStart => 'Escriba run para iniciar su proyecto.';

  @override
  String get settings => 'Ajustes';

  @override
  String get interfaceAndLocalization => 'Interfaz y localización';

  @override
  String get language => 'Idioma';

  @override
  String get theme => 'Tema';

  @override
  String get darkTheme => 'Tema oscuro';

  @override
  String get lightTheme => 'Tema claro';

  @override
  String get colorPalette => 'Paleta de colores';

  @override
  String get customColor => 'Color personalizado';

  @override
  String get accentColor => 'Color de acento';

  @override
  String get projectIcon => 'Icono del proyecto';

  @override
  String get defaultAccent => 'Predeterminado';

  @override
  String get codeEditor => 'Editor de código';

  @override
  String get editorFontSize => 'Tamaño de fuente del editor';

  @override
  String get autoCompletion => 'Autocompletado';

  @override
  String get showCodeHints => 'Mostrar sugerencias de código';

  @override
  String get aiAutoCompletion => 'Autocompletado con IA';

  @override
  String get geminiCodeGeneration => 'Generación de código con Gemini';

  @override
  String get wordWrap => 'Ajuste de línea';

  @override
  String get wordWrapDescription => 'Ajuste suave de líneas en el editor';

  @override
  String get lineNumbers => 'Números de línea';

  @override
  String get showLineNumbers => 'Mostrar números de línea';

  @override
  String get minimap => 'Minimapa';

  @override
  String get showMinimap => 'Mostrar minimapa del editor';

  @override
  String get autoSave => 'Guardado automático';

  @override
  String get autoSaveDescription => 'Guardar cambios después de 2s';

  @override
  String get terminalFontSize => 'Tamaño de fuente de terminal';

  @override
  String get terminalTheme => 'Tema de terminal';

  @override
  String get toolsAndAi => 'Herramientas e IA';

  @override
  String get aiProviders => 'Proveedores de IA';

  @override
  String get aiProvidersSubtitle => 'Gemini, OpenAI, Ollama, etc.';

  @override
  String get ubuntuPackages => 'Paquetes Ubuntu';

  @override
  String get manageCliTools => 'Administrar herramientas CLI';

  @override
  String get hosts => 'Servidores';

  @override
  String get localRemoteHosts => 'Servidores locales/remotos';

  @override
  String get system => 'Sistema';

  @override
  String get showHiddenFiles => 'Mostrar archivos ocultos';

  @override
  String get showHiddenFilesDescription => 'Mostrar archivos .*';

  @override
  String get vibration => 'Vibración';

  @override
  String get hapticFeedback => 'Retroalimentación háptica';

  @override
  String get aboutApp => 'Acerca de la aplicación';

  @override
  String get aboutAppSubtitle => 'Quantum IDE v1.0.0';

  @override
  String get selectPalette => 'Seleccionar paleta';

  @override
  String get close => 'Cerca';

  @override
  String get resetToDefault => 'Restablecer valores predeterminados';

  @override
  String get aboutDialogContent =>
      'IDE móvil impulsada por IA, creada con Flutter.\n© 2026 Quantum IDE';

  @override
  String get ubuntuDarkPurple => 'Ubuntu Morado Oscuro';

  @override
  String get pureDark => 'Oscuro puro';

  @override
  String get searchProjects => 'Buscar proyectos...';

  @override
  String get open => 'Abrir';

  @override
  String get market => 'Mercado';

  @override
  String projectsHeader(int count) {
    return 'Proyectos ($count)';
  }

  @override
  String get noProjects => 'Sin proyectos';

  @override
  String get nothingFound => 'Nada encontrado';

  @override
  String get createFirstProject => 'Crear primer proyecto';

  @override
  String get projectActions => 'Acciones del proyecto';

  @override
  String get fixAndroidBuild => 'Corregir compilación Android';

  @override
  String get patchAndroidBuildDescription =>
      'Parche android-36 / AGP 8.7.3 / compileSdk 35';

  @override
  String get buildApkDescription => 'flutter build apk --debug';

  @override
  String apkBuildFixed(String name) {
    return 'Archivos de compilación Android corregidos';
  }

  @override
  String confirmDeleteTitle(String name) {
    return 'Confirmar eliminación';
  }

  @override
  String get confirmDeleteMessage =>
      '¿Eliminar solo de la lista o también los archivos?';

  @override
  String get deleteFromListOnly => 'Solo de la lista';

  @override
  String get deleteFromDisk => 'Del disco';

  @override
  String get projectSettings => 'Ajustes del proyecto';

  @override
  String get createProject => 'Crear proyecto';

  @override
  String get projectName => 'Nombre del proyecto';

  @override
  String get projectType => 'TIPO DE PROYECTO';

  @override
  String get androidCompileSdkVersion => 'VERSIÓN ANDROID compileSdk';

  @override
  String get defaultSdkVersion => 'Predeterminado: 35';

  @override
  String get targetPlatforms => 'PLATAFORMAS OBJETIVO';

  @override
  String get saveAction => 'Guardar';

  @override
  String get code => 'Código';

  @override
  String get preview => 'Previsualización';

  @override
  String get fastCommands => 'COMANDOS RÁPIDOS';

  @override
  String get serverAddress => 'Dirección del servidor';

  @override
  String copied(String value) {
    return 'Copiado: $value';
  }

  @override
  String get stopServer => 'Detener';

  @override
  String get command => 'COMANDO';

  @override
  String get serverStarted => 'Servidor iniciado';

  @override
  String get openAddressInBrowser => 'Abrir esta dirección en el navegador';

  @override
  String get copyUrl => 'Copiar URL';

  @override
  String get openProjectToSeeCommands =>
      'Abra un proyecto para ver los comandos';

  @override
  String get running => 'Ejecutando...';

  @override
  String get chat => 'Charlar';

  @override
  String get agents => 'Agentes';

  @override
  String askAiHint(String provider) {
    return 'Preguntar a $provider...';
  }

  @override
  String get selectModel => 'Seleccionar modelo';

  @override
  String get clearHistory => 'Limpiar historial';

  @override
  String get askAboutCode => 'Preguntar sobre el código';

  @override
  String get you => 'Tú';

  @override
  String workingOnFile(String file, String code, String question) {
    return 'Estoy trabajando en el archivo: $file.\nAquí está su contenido:\n```\n$code\n```\n\nMi pregunta: $question';
  }

  @override
  String get aiAskDialogTitle => 'Consulta del agente IA';

  @override
  String aiAskFolder(String name) {
    return 'Carpeta: $name';
  }

  @override
  String aiAskFile(String name) {
    return 'Archivo: $name';
  }

  @override
  String get aiAskFolderHint => 'Describa la tarea';

  @override
  String get aiAskFileHint => '¿Qué necesita hacer?';

  @override
  String get decline => 'Rechazar';

  @override
  String get apply => 'Aplicar';

  @override
  String get showChanges => 'Mostrar cambios';

  @override
  String changesInFile(String name) {
    return 'Cambios en $name';
  }

  @override
  String get noFilesFound => 'No se encontraron archivos';

  @override
  String get retry => 'Reintentar';

  @override
  String errorOccurred(String error) {
    return 'Error: $error';
  }

  @override
  String get aiProvidersInfo =>
      'Añada claves API para diferentes proveedores de IA.';

  @override
  String get activeProvider => 'Proveedor activo';

  @override
  String get requiresApiKeyLabel => 'Requiere clave API';

  @override
  String get localNoKey => 'Local — sin clave';

  @override
  String get activeCaps => 'ACTIVO';

  @override
  String get apiKeyLabel => 'Clave API';

  @override
  String get keySaved => 'Clave API guardada';

  @override
  String get urlSaved => 'URL guardada';

  @override
  String get serverUrlLabel => 'URL del servidor';

  @override
  String get ollamaPhoneHint =>
      'Use la IP de su computadora para conectar desde un teléfono';

  @override
  String get modelLabel => 'MODELO';

  @override
  String get searching => 'Buscando...';

  @override
  String get findModels => 'Buscar modelos';

  @override
  String get searchModelHint => 'Buscar modelo (qwen, gemini, free...)';

  @override
  String get customModelHint => 'O ingrese el nombre del modelo manualmente...';

  @override
  String modelInstalled(String name) {
    return 'Modelo establecido: $name';
  }

  @override
  String get modelsNotFound => 'No se encontraron modelos.';

  @override
  String get available => 'Disponible';

  @override
  String get quotaLimit => 'Límite de cuota';

  @override
  String get unavailable => 'No disponible';

  @override
  String get availableCaps => 'DISPONIBLE';

  @override
  String get activateProvider => 'Activar proveedor';

  @override
  String providerActivated(String name) {
    return '$name activado';
  }

  @override
  String get send => 'Enviar';

  @override
  String get acceptAll => 'aceptar todo';

  @override
  String get rejectAll => 'Rechazar todo';

  @override
  String get projectAnalysis => 'Análisis del proyecto';

  @override
  String problemsFound(int count, int errors, int warnings) {
    return 'Problemas encontrados: $count';
  }

  @override
  String get fixWithAi => 'Corregir con IA';

  @override
  String runningCommand(String command) {
    return 'EJECUTANDO COMANDO';
  }

  @override
  String applyingChange(String path) {
    return 'Aplicando cambio: $path...';
  }

  @override
  String fileSuccessfullyWritten(String path) {
    return 'Archivo escrito correctamente.';
  }

  @override
  String fileSuccessfullyDeleted(String path) {
    return 'Archivo eliminado correctamente.';
  }

  @override
  String commandExecutedResult(String command, String result) {
    return 'Comando \"$command\" ejecutado.';
  }

  @override
  String commandSentToTerminal(String command) {
    return 'Comando enviado a la terminal.';
  }

  @override
  String unknownActionType(String type) {
    return 'Tipo de acción desconocido: $type';
  }

  @override
  String failedToApplyAction(String error) {
    return 'Error al aplicar la acción: $error';
  }

  @override
  String get noErrorsFound => 'No se encontraron errores';

  @override
  String get noErrorsDescription =>
      'No se encontraron problemas ni advertencias.';

  @override
  String get closeProject => 'Cerrar proyecto';

  @override
  String get closeProjectConfirm =>
      '¿Está seguro de que desea cerrar este proyecto?';

  @override
  String get sortByName => 'Por nombre';

  @override
  String get sortBySize => 'Por tamaño';

  @override
  String get sortByDate => 'Por fecha';

  @override
  String get goToDefinition => 'Ir a la definición';

  @override
  String get documentation => 'Documentación';

  @override
  String get usages => 'Usos';

  @override
  String get cut => 'Cortar';

  @override
  String get paste => 'Pegar';

  @override
  String get selectAll => 'Seleccionar todo';

  @override
  String get line => 'Línea';

  @override
  String get column => 'Columna';

  @override
  String get info => 'Información';

  @override
  String get ok => 'Aceptar';

  @override
  String get problems => 'Problemas';

  @override
  String get packages => 'Paquetes';

  @override
  String get tools => 'Herramientas';

  @override
  String get searchFiles => 'Buscar archivos...';

  @override
  String get imageLoadError => 'Error al cargar imagen';

  @override
  String get unsaved => 'Sin guardar';

  @override
  String get saved => 'Guardado';

  @override
  String lineCol(int line, int col) {
    return 'Lín $line, Col $col';
  }

  @override
  String get noOpenFiles => 'No hay archivos abiertos en el editor';

  @override
  String get fileNotFoundOnDisk => 'Archivo no encontrado en el disco';

  @override
  String parsingError(String error) {
    return 'Error de análisis: $error';
  }

  @override
  String get outlineEmptyOrUnsupported => 'Esquema vacío o no compatible';

  @override
  String outlineHeader(String filename) {
    return 'Estructura: $filename';
  }

  @override
  String get projectFolderNotFound => 'Carpeta del proyecto no encontrada';

  @override
  String get rootFiles => '[Archivos en raíz]';

  @override
  String scanningError(String error) {
    return 'Error de escaneo: $error';
  }

  @override
  String get deleteFileConfirmTitle => 'Eliminar archivo';

  @override
  String deleteFileConfirmMessage(String name, String size) {
    return '¿Está seguro de que desea eliminar permanentemente este archivo?';
  }

  @override
  String get fileDeletedSuccess => 'Archivo eliminado correctamente';

  @override
  String deleteFileError(String error) {
    return 'Error al eliminar: $error';
  }

  @override
  String get diskSpaceAnalysis => 'Análisis de espacio en disco...';

  @override
  String get projectFolderEmpty => 'Carpeta del proyecto vacía';

  @override
  String get projectSize => 'Tamaño del proyecto:';

  @override
  String get folderDistribution => 'Distribución por carpetas';

  @override
  String get topHeavyFiles => 'Top 10 archivos pesados';

  @override
  String get noHeavyFiles => 'No hay archivos pesados';

  @override
  String get searchPlaceholder => 'Buscar contenido...';

  @override
  String get searchCaseSensitive => 'Distinguir mayúsculas/minúsculas';

  @override
  String get searchWholeWord => 'Palabra completa';

  @override
  String get searchRegex => 'Expresión regular';

  @override
  String get searchInvalidRegex => 'Expresión regular no válida';

  @override
  String get searchNoMatches => 'No se encontraron coincidencias';

  @override
  String searchMatchesFound(int matches, int files) {
    return 'Coincidencias encontradas en archivos';
  }

  @override
  String searchError(String error) {
    return 'Error de búsqueda: $error';
  }

  @override
  String get searchingInProgress => 'Buscando...';

  @override
  String get searchPrompt => 'Ingrese la consulta de búsqueda';

  @override
  String get apkSigner => 'Firmador de APK';

  @override
  String get createKeystore => 'Crear Keystore';

  @override
  String get stepSelectApk => 'Paso 1: Seleccione el APK';

  @override
  String get selectApk => 'Seleccionar APK';

  @override
  String get selectCustomPath => 'Especificar ruta personalizada...';

  @override
  String get apkPathHint => 'Ruta completa al archivo APK';

  @override
  String get stepSelectKeystore => 'Paso 2: Seleccione el Keystore';

  @override
  String get selectKeystore => 'Seleccionar Keystore';

  @override
  String get keystorePathHint => 'Ruta completa al archivo .jks/.keystore';

  @override
  String get stepSignSettings => 'Paso 3: Configuración de firma';

  @override
  String get keystorePassword => 'Contraseña del Keystore';

  @override
  String get keyAlias => 'Alias de clave';

  @override
  String get keyAliasPassword => 'Contraseña del alias de clave';

  @override
  String get outputApkName => 'Nombre del archivo APK de salida';

  @override
  String get signApkButton => 'Firmar APK';

  @override
  String get install => 'Instalar';

  @override
  String get refreshProjectFiles => 'Actualizar archivos del proyecto';

  @override
  String get newKeystoreParams => 'Parámetros del nuevo Keystore';

  @override
  String get keystoreFilenameHint => 'Nombre de archivo (ej. release.jks)';

  @override
  String get storePasswordHint =>
      'Contraseña del Keystore (mínimo 6 caracteres)';

  @override
  String get keyAliasHint => 'Alias de la clave (ej. key)';

  @override
  String get developerInfoDn => 'Información del desarrollador (DN)';

  @override
  String get devNameCn => 'Nombre y apellidos (CN)';

  @override
  String get devUnitOu => 'Unidad organizativa (OU)';

  @override
  String get devOrgO => 'Organización (O)';

  @override
  String get devCityL => 'Ciudad o localidad (L)';

  @override
  String get devStateS => 'Estado o provincia (S)';

  @override
  String get devCountryC => 'Código de país (C)';

  @override
  String get genKeystoreButton => 'Generar Keystore';

  @override
  String get logSignGen => 'REGISTRO DE FIRMA Y GENERACIÓN';

  @override
  String get clearLog => 'Limpiar registro';

  @override
  String get logPlaceholder => 'El registro de firma se mostrará aquí.';

  @override
  String signProjectScanError(String error) {
    return 'Error de escaneo del proyecto: $error';
  }

  @override
  String signKeystoreSelected(String path) {
    return 'Keystore seleccionado: $path';
  }

  @override
  String signFilePickError(String error) {
    return 'Error al seleccionar archivo: $error';
  }

  @override
  String get signNoOpenProject => 'No hay proyecto abierto';

  @override
  String get signNoApkSelected => 'No se seleccionó APK';

  @override
  String get signNoKeystoreSelected => 'No se seleccionó Keystore';

  @override
  String get signFillAllFields => 'Complete todos los campos de firma';

  @override
  String signApkProgress(String apk) {
    return 'Firmando APK: $apk...';
  }

  @override
  String signKeyFile(String key, String alias) {
    return 'Archivo de clave: $key (alias: $alias)';
  }

  @override
  String get signRunningApksigner => 'Ejecutando apksigner...';

  @override
  String get signVerifying => 'Verificando firma...';

  @override
  String get signSuccess => '¡APK firmado correctamente!';

  @override
  String get signVerifyFailed => 'Error en la verificación de la firma.';

  @override
  String signError(String error) {
    return 'Error al firmar APK: $error';
  }

  @override
  String get genKeystoreFillFields =>
      'Complete los campos de generación de claves';

  @override
  String genKeystoreProgress(String name) {
    return 'Generando Keystore: $name...';
  }

  @override
  String genKeystoreSuccess(String name) {
    return 'Keystore creado correctamente en: $name';
  }

  @override
  String get genKeystoreFailed => 'Error al crear Keystore.';

  @override
  String genKeystoreError(String error) {
    return 'Error al generar Keystore: $error';
  }

  @override
  String installApkProgress(String apk) {
    return 'Iniciando instalación del APK: $apk';
  }

  @override
  String installApkResult(String msg) {
    return 'Resultado de la instalación: $msg';
  }

  @override
  String installApkNotFound(String path) {
    return 'Archivo APK no encontrado: $path';
  }

  @override
  String installApkError(String error) {
    return 'Error de instalación: $error';
  }

  @override
  String get glassmorphismEffects => 'Efectos de vidrio (Glassmorphism)';

  @override
  String get glassOpacity => 'Opacidad del vidrio';

  @override
  String get backdropBlur => 'Desenfoque de fondo';

  @override
  String get editorFontFamily => 'Fuente del editor';

  @override
  String get fontLigatures => 'Ligaduras tipográficas';

  @override
  String get fontLigaturesDescription =>
      'Habilitar ligaduras tipográficas en el código';

  @override
  String get selectFontFamily => 'Seleccionar fuente';

  @override
  String get selectLanguage => 'Seleccionar idioma';

  @override
  String get format => 'Formatear';

  @override
  String get liveShare => 'Desarrollo Colaborativo';

  @override
  String get hostSession => 'Crear Sesión';

  @override
  String get joinSession => 'Unirse a la Sesión';

  @override
  String get stopSession => 'Detener Sesión';

  @override
  String get disconnectSession => 'Desconectar';

  @override
  String get sessionActive => 'Sesión Activa';

  @override
  String get hostingAt => 'Hospedado en:';

  @override
  String get connectedTo => 'Conectado a:';

  @override
  String get userName => 'Tu Nombre';

  @override
  String get usersList => 'Participantes';

  @override
  String get messagePlaceholder => 'Escribe un mensaje...';

  @override
  String get connectError => 'Error de conexión';

  @override
  String get invalidAddress => 'Dirección no válida';

  @override
  String get joinLink => 'Dirección IP de la sesión';

  @override
  String get localIps => 'IPs Locales:';

  @override
  String get wasmPlugins => 'Complementos WASM';

  @override
  String get installPlugin => 'Instalar complemento (.wasm)';

  @override
  String get noPluginsInstalled => 'No hay complementos WASM instalados';

  @override
  String get pluginEnabled => 'Complemento habilitado';

  @override
  String get pluginDisabled => 'Complemento deshabilitado';

  @override
  String get runWasmAction => 'Ejecutar acción WASM';

  @override
  String get noActiveSelection =>
      '¿No hay selección de texto. Aplicar a todo el archivo?';

  @override
  String get applyToSelection => 'Aplicar a la selección';

  @override
  String get applyToDocument => 'Aplicar al documento';

  @override
  String get logs => 'Registros';

  @override
  String get clearLogs => 'Limpiar registros';

  @override
  String get deletePlugin => 'Eliminar complemento';

  @override
  String get resetToDefaults => 'Restablecer';

  @override
  String get welcomeTitle => '¡Bienvenido!';

  @override
  String get welcomeSubtitle =>
      'Elija un proyecto para trabajar o cree uno nuevo';

  @override
  String get lastActiveProject => 'Último proyecto activo';

  @override
  String get runTooltip => 'Ejecutar';

  @override
  String get actionsTooltip => 'Acciones';

  @override
  String get packagesTooltip => 'Paquetes';

  @override
  String get extensionsAndTools => 'Extensiones y Herramientas';

  @override
  String get searchExtensionsHint => 'Buscar extensiones...';

  @override
  String get searchPubdevHint =>
      'Buscar librerías en pub.dev (por ejemplo, dio)...';

  @override
  String get tabAll => 'Todo';

  @override
  String get tabInstalled => 'Instalado';

  @override
  String get tabLanguagesAndAi => 'Idiomas e IA';

  @override
  String get tabTools => 'Herramientas';

  @override
  String get tabBuild => 'Compilar';

  @override
  String get tabSdkPlatforms => 'Plataformas SDK';

  @override
  String get tabPubLibraries => 'Librerías Pub';

  @override
  String get readyToBuildApk => '¿Listo para compilar el APK?';

  @override
  String get installAndroidSdkJava => 'Instalar Android SDK y Java 17';

  @override
  String get sdkSetupDescription =>
      'Esto configurará el SDK, compiladores, zipalign, apksigner, optimizará la configuración de red de Gradle y preparará su entorno para compilar proyectos.';

  @override
  String get initializingDevEnvironment =>
      'Inicializando el entorno de desarrollo...';

  @override
  String get viewAction => 'Ver';

  @override
  String get startSdkSetup => 'Iniciar configuración del entorno';

  @override
  String get buildIssues => '¿Problemas de compilación?';

  @override
  String get restoreAndroidGradleEnv => 'Restaurar entorno Android y Gradle';

  @override
  String get wrenchFixDescription =>
      'Corrige automáticamente los errores del demonio AAPT2, establece los permisos correctos del proyecto, restaura el binario del compilador de recursos y configura los hilos de Gradle.';

  @override
  String get runningWrenchFix =>
      'Ejecutando corrección del entorno de compilación...';

  @override
  String get startWrenchFix => 'Ejecutar corrección (Wrench Fix)';

  @override
  String get statusInstalledCaps => 'INSTALADO';

  @override
  String get reinstallOrUpdateTooltip => 'Reinstalar / Actualizar';

  @override
  String updatingPackage(String name) {
    return 'Actualizando $name...';
  }

  @override
  String installingPackage(String name) {
    return 'Instalando $name...';
  }

  @override
  String get installAction => 'Instalar';

  @override
  String get searchPubdevTitle => 'Buscar librerías Flutter';

  @override
  String get searchPubdevDescription =>
      'Ingrese el nombre de la librería (por ejemplo: dio, bloc, riverpod) en la búsqueda de arriba y presione Enter';

  @override
  String loadError(String error) {
    return 'Error de carga: $error';
  }

  @override
  String get addAction => 'Añadir';

  @override
  String get openProjectToInstallLibraries =>
      'Abra un proyecto primero para añadir librerías.';

  @override
  String installingLibrary(String name) {
    return 'Instalando librería $name...';
  }

  @override
  String importError(String error) {
    return 'Error de importación: $error';
  }

  @override
  String get filesImportedSuccessfully => 'Archivos importados con éxito';

  @override
  String get dragFilesHereToImport => 'Arrastre archivos aquí para importar';

  @override
  String selectedCount(int count) {
    return 'Seleccionado: $count';
  }

  @override
  String get selectAllTooltip => 'Seleccionar todo';

  @override
  String get copyTooltip => 'Copiar';

  @override
  String copiedCount(int count) {
    return 'Objetos copiados: $count';
  }

  @override
  String get cutTooltip => 'Cortar';

  @override
  String cutCount(int count) {
    return 'Objetos cortados: $count';
  }

  @override
  String get zipTooltip => 'Comprimir en ZIP';

  @override
  String get deleteTooltip => 'Eliminar';

  @override
  String foldersCount(int count) {
    return 'Carpetas: $count';
  }

  @override
  String get askAiAction => 'Preguntar a IA';

  @override
  String get explainAiAction => 'IA: Explicar';

  @override
  String get documentAiAction => 'IA: Documentar';

  @override
  String get testAiAction => 'IA: Generar pruebas';

  @override
  String get optimizeAiAction => 'IA: Optimizar';

  @override
  String pasteCount(int count) {
    return 'Pegar ($count)';
  }

  @override
  String get archiveNameHint => 'Nombre del archivo';

  @override
  String get compressAction => 'Comprimir';

  @override
  String get archiveCreatedSuccessfully => '¡Archivo creado con éxito!';

  @override
  String compressionError(String error) {
    return 'Error de compresión: $error';
  }

  @override
  String get archiveExtractedSuccessfully =>
      '¡Archivo descomprimido con éxito!';

  @override
  String extractionError(String error) {
    return 'Error de descompresión: $error';
  }

  @override
  String get deleteSelectedTitle => '¿Eliminar seleccionado?';

  @override
  String deleteSelectedConfirmation(int count) {
    return '¿Está seguro de que desea eliminar $count elementos?';
  }

  @override
  String get selectedElementsDeleted => '¡Elementos seleccionados eliminados!';

  @override
  String deleteError(String error) {
    return 'Error al eliminar: $error';
  }

  @override
  String get filesPastedSuccessfully => '¡Archivos pegados con éxito!';

  @override
  String pasteError(String error) {
    return 'Error al pegar: $error';
  }

  @override
  String get repositoryNotFound => 'Repositorio no encontrado';

  @override
  String get initGitRepoDescription =>
      'Inicialice un repositorio Git local para rastrear cambios.';

  @override
  String get initGitAction => 'Inicializar Git';

  @override
  String get gitConflicted => 'CONFLICTOS';

  @override
  String get gitStaged => 'PREPARADO';

  @override
  String get gitModified => 'MODIFICADO';

  @override
  String get gitUntracked => 'SIN SEGUIMIENTO';

  @override
  String get commitMessageHint => 'Mensaje de commit...';

  @override
  String get resetChangesTitle => '¿Restablecer cambios?';

  @override
  String get resetChangesConfirmation =>
      '¿Está seguro de que desea restablecer permanentemente todos los cambios no confirmados en este archivo?';

  @override
  String get resetAction => 'Restablecer';

  @override
  String get changesReset => 'Cambios restablecidos';

  @override
  String resetError(String error) {
    return 'Error al restablecer: $error';
  }

  @override
  String get normalView => 'Vista normal';

  @override
  String get splitView => 'Vista dividida (Side-by-Side)';

  @override
  String get stagedMessage => 'Archivo preparado';

  @override
  String get unstagedMessage => 'Archivo quitado de preparación';

  @override
  String stageError(String error) {
    return 'Error de preparación: $error';
  }

  @override
  String get failedToLoadChanges => 'Error al cargar los cambios';

  @override
  String get noChanges => 'Sin cambios';

  @override
  String get fileIdenticalToHead => 'Este archivo es idéntico a HEAD';

  @override
  String get runTerminalTooltip => 'Ejecutar';

  @override
  String get restartTerminalTooltip => 'Reiniciar';

  @override
  String get consoleSubTab => 'Consola';

  @override
  String get signApkSubTab => 'Firmar APK';

  @override
  String get copiedToClipboard => 'Copiado al portapapeles';

  @override
  String get back => 'Atrás';

  @override
  String get tryChangingSearchQuery =>
      'Intente cambiar la consulta de búsqueda';

  @override
  String get incomingBranch => 'Rama entrante';

  @override
  String get resolveConflictsBeforeSaving =>
      '¡Por favor, resuelva todos los conflictos antes de guardar!';

  @override
  String get fileSavedAndStaged =>
      '¡Archivo guardado con éxito y preparado en el índice de Git!';

  @override
  String saveError(String error) {
    return 'Error al guardar: $error';
  }

  @override
  String get acceptMerge => 'Aceptar fusión';

  @override
  String get errorLoadingConflictFile =>
      'Error al cargar el archivo de conflicto';

  @override
  String get conflictsNotFound => 'No se encontraron conflictos';

  @override
  String get noConflictMarkersFound =>
      'No se encontraron marcadores de conflicto de Git estándar en este archivo.';

  @override
  String get backToGit => 'Volver a Git';

  @override
  String get conflictBlock => 'Bloque de conflicto';

  @override
  String get currentChangesOurs => 'Cambios actuales (Ours / HEAD)';

  @override
  String incomingChanges(String branch) {
    return 'Cambios entrantes ($branch)';
  }

  @override
  String get useThisVersion => 'Usar esta versión';

  @override
  String get mergeResultEditable => 'Resultado de la fusión (Editable)';

  @override
  String get chooseVersionOrWriteHint =>
      'Elija una de las versiones anteriores o escriba su propia resolución de fusión...';

  @override
  String get markAsResolvedHint =>
      '* Para marcar este bloque como resuelto, ingrese o elija texto.';

  @override
  String get emptyLabel => '(Vacío)';

  @override
  String get stageAction => 'Preparar';

  @override
  String get unstageAction => 'Despreparar';

  @override
  String get cursorColor => 'COLOR DEL CURSOR';

  @override
  String get or => 'O';

  @override
  String get ipCopiedToClipboard => 'IP copiada al portapapeles';

  @override
  String editingFile(String file) {
    return 'Editando: $file';
  }

  @override
  String get viewingProject => 'Viendo el proyecto';

  @override
  String get noProblemsFound =>
      'No se encontraron problemas en el espacio de trabajo';

  @override
  String get problemsList => 'Lista de problemas';

  @override
  String get sendToAi => 'Enviar a la IA';

  @override
  String get helpMeFixErrors =>
      'Por favor, ayúdame a corregir los siguientes errores de compilación en mi proyecto:';

  @override
  String lineColumn(int line, int col) {
    return 'Línea $line, Columna $col';
  }

  @override
  String get decreaseFontSize => 'Disminuir tamaño de fuente';

  @override
  String get increaseFontSize => 'Aumentar tamaño de fuente';

  @override
  String get undo => 'Deshacer';

  @override
  String get redo => 'Rehacer';

  @override
  String get moveLeft => 'Mover a la izquierda';

  @override
  String get moveUp => 'Mover arriba';

  @override
  String get moveDown => 'Mover abajo';

  @override
  String get moveRight => 'Mover a la derecha';

  @override
  String get edit => 'Editar';

  @override
  String get packagesAndEnv => 'Paquetes y entorno';

  @override
  String packagesInstalledCount(int count, int total) {
    return 'Instalados: $count/$total';
  }

  @override
  String get flutterProject => 'Proyecto Flutter';

  @override
  String get pythonProject => 'Proyecto Python';

  @override
  String get nodejsProject => 'Proyecto Node.js';

  @override
  String get dartProject => 'Proyecto Dart';

  @override
  String get webProject => 'Proyecto Web';

  @override
  String get androidProject => 'Proyecto Android';

  @override
  String get rustProject => 'Proyecto Rust';

  @override
  String get genericProject => 'Proyecto';

  @override
  String get runPC => 'Ejecutar (PC)';

  @override
  String get runMob => 'Ejecutar (Móvil)';

  @override
  String get startServer => 'Iniciar Servidor';

  @override
  String get buildAPK => 'Compilar APK';

  @override
  String get startTheProject => 'Iniciar el proyecto';

  @override
  String get outputCopied => 'Salida copiada';

  @override
  String get console => 'Consola';

  @override
  String get signApk => 'Firmar APK';

  @override
  String get buildPC => 'Compilar (PC)';

  @override
  String get resetPlugins => 'Restablecer complementos';

  @override
  String get resetPluginsConfirmation =>
      'Esto eliminará todos los complementos personalizados instalados y restaurará los predeterminados. ¿Continuar?';

  @override
  String get resetPluginsTitle => '¿Restablecer complementos?';

  @override
  String get installWasm => 'Instalar .wasm';

  @override
  String get availableActions => 'Acciones disponibles:';

  @override
  String get logsTerminal => 'Terminal de registros';

  @override
  String get noLogsCaptured => 'Aún no se han capturado registros';

  @override
  String get installWasmPluginTitle => 'Instalar complemento WASM';

  @override
  String get selectWasmFile => 'Seleccionar archivo .wasm';

  @override
  String get pluginName => 'Nombre del complemento';

  @override
  String get nameRequired => 'El nombre es obligatorio';

  @override
  String get pluginDescription => 'Descripción';

  @override
  String get descriptionRequired => 'La descripción es obligatoria';

  @override
  String get exposedActions => 'Acciones expuestas';

  @override
  String get add => 'Añadir';

  @override
  String get pickWasmFileFirst => 'Por favor, elija un archivo .wasm primero';

  @override
  String get pluginInstalledSuccessfully => 'Complemento instalado con éxito';

  @override
  String failedToInstall(String error) {
    return 'Error al instalar: $error';
  }

  @override
  String get mcpServersTitle => 'Módulos de IA: servidores MCP';

  @override
  String activeServers(int count) {
    return 'Servidores activos ($count)';
  }

  @override
  String get repository => 'Repositorio';

  @override
  String get noMcpServers => 'No se agregaron servidores MCP';

  @override
  String get goToRepository => 'Ir al repositorio';

  @override
  String get addManually => 'Agregar manualmente';

  @override
  String get addServerManually => 'Agregar servidor manualmente';

  @override
  String get installed => 'INSTALADO';

  @override
  String packageDetail(String detail) {
    return 'Paquete: $detail';
  }

  @override
  String authParam(String key) {
    return 'Parámetro de autenticación: $key';
  }

  @override
  String enterValueFor(String key) {
    return 'Introduzca el valor para $key';
  }

  @override
  String enterLabel(String label) {
    return 'Ingrese $label';
  }

  @override
  String installPreset(String name) {
    return 'Instalar: $name';
  }

  @override
  String get serverName => 'Nombre del servidor';

  @override
  String get exampleLocalSearch => 'Por ejemplo: búsqueda local';

  @override
  String get connectionType => 'Tipo de conexión';

  @override
  String get stdioLocal => 'Stdio (proceso local)';

  @override
  String get sseHttp => 'SSE (transmisión HTTP)';

  @override
  String get startCommand => 'Comando de inicio';

  @override
  String get exampleStartCommand => 'Por ejemplo: nodo o npx o python3';

  @override
  String get argsSpace => 'Argumentos (separados por espacio)';

  @override
  String get searchFilesHint =>
      'Buscar archivos... (escriba \"#\" para símbolos)';

  @override
  String get searchSymbolsHint => 'Buscar símbolos en el código...';

  @override
  String get modeFiles => 'MODO: ARCHIVOS';

  @override
  String get modeSymbols => 'MODO: SÍMBOLOS';

  @override
  String resultsCount(int count) {
    return 'Resultados: $count';
  }

  @override
  String get noResults => 'No se encontraron resultados';

  @override
  String confirmDeleteMultiple(int count) {
    return '¿Está seguro de que desea eliminar elementos $count?';
  }

  @override
  String get archiveExtracted => '¡Archivo extraído exitosamente!';

  @override
  String get archiveCreated => '¡Archivo creado exitosamente!';

  @override
  String get compressToZip => 'Comprimir a ZIP';

  @override
  String folderLabel(String name) {
    return 'Carpeta';
  }

  @override
  String fileLabel(String name) {
    return 'Archivo: $name';
  }

  @override
  String get whatShouldAiDoFolder =>
      '¿Qué debería hacer la IA con esta carpeta?';

  @override
  String get whatShouldAiDoFile => '¿Qué debería hacer la IA con este archivo?';

  @override
  String get askAi => 'Pregúntale a la IA';

  @override
  String get askAiDesc => 'Chat interactivo con asistente de IA';

  @override
  String get explainStructure => 'IA: explicar la estructura';

  @override
  String get explainStructureDesc => 'Resumen detallado de código o carpetas.';

  @override
  String get addDoc => 'AI: agregar documentación';

  @override
  String get addDocDesc => 'Generar cadenas de documentos y comentarios';

  @override
  String get generateTests => 'IA: generar pruebas';

  @override
  String get generateTestsDesc => 'Escribir pruebas unitarias para el código.';

  @override
  String get optimizeCode => 'IA: optimizar';

  @override
  String get optimizeCodeDesc => 'Sugerir mejoras de rendimiento';

  @override
  String get newFileDesc => 'Crear un archivo en esta carpeta';

  @override
  String get newFolderDesc => 'Crear una subcarpeta';

  @override
  String get removeFromBookmarks => 'Quitar de Marcadores';

  @override
  String get removeFromBookmarksDesc => 'Eliminar archivo del acceso rápido';

  @override
  String get addToBookmarks => 'Agregar a favoritos';

  @override
  String get addToBookmarksDesc => 'Anclar archivo para acceso rápido';

  @override
  String get copyDesc => 'Añadir al portapapeles';

  @override
  String get cutDesc => 'Mover archivos';

  @override
  String get pasteDesc => 'Pegar elementos copiados';

  @override
  String get renameDesc => 'Cambiar nombre del elemento';

  @override
  String get extractZip => 'Extraer ZIP';

  @override
  String get extractZipDesc => 'Extraer archivos del archivo';

  @override
  String get compressZip => 'Comprimir a ZIP';

  @override
  String get compressZipDesc => 'Crear archivo ZIP';

  @override
  String get compressSelectedZip => 'Comprimir seleccionado a ZIP';

  @override
  String get compressSelectedZipDesc =>
      'Crear archivo a partir de elementos seleccionados';

  @override
  String get deleteDesc => 'Eliminación permanente';

  @override
  String get empty => 'vacío';

  @override
  String get nameFolderHint => 'folder_name';

  @override
  String get nameFileHint => 'file_name.txt';

  @override
  String get itemMoved => 'Artículo movido correctamente';

  @override
  String moveError(String error) {
    return 'Error de movimiento: $error';
  }

  @override
  String get image => 'IMAGEN';

  @override
  String get document => 'DOCUMENTO';

  @override
  String get failedToLoadImage => 'No se pudo cargar la imagen';

  @override
  String failedToReadFile(String error) {
    return 'No se pudo leer el archivo: $error';
  }

  @override
  String get aiSettings => 'Configuración de IA';

  @override
  String get provider => 'Proveedor';

  @override
  String get model => 'Modelo';

  @override
  String get apiKey => 'Clave API';

  @override
  String get customBaseUrl => 'URL base personalizada';

  @override
  String defaultHint(String url) {
    return 'Predeterminado: $url';
  }

  @override
  String get chatWithAi => 'CHATEAR CON IA';

  @override
  String get chatHistory => 'Historial de chat';

  @override
  String get newChat => 'Nuevo chat';

  @override
  String get internetAccess => 'Acceso a Internet';

  @override
  String get mcpServers => 'Servidores MCP';

  @override
  String get manualMode => 'Modo Manual';

  @override
  String get safeAutopilot => 'Piloto automático seguro';

  @override
  String get fullAutonomy => 'Autonomía total';

  @override
  String get agentsNotInstalled => 'Agentes no instalados';

  @override
  String get installGeminiCliInSettings =>
      'Instale gemini-cli en la configuración';

  @override
  String get stopAgent => 'DETENER AGENTE';

  @override
  String get withChanges => 'con cambios';

  @override
  String get attachOpenFile => 'Adjuntar archivo abierto';

  @override
  String get noHistoryFound => 'No se encontró ningún historial';

  @override
  String get untitled => 'Intitulado';

  @override
  String messagesCount(int count) {
    return 'Mensajes $count';
  }

  @override
  String get systemEnv => 'Entorno del sistema';

  @override
  String get fixEnvironmentArm64 => 'Reparar entorno (ARM64)';

  @override
  String get environment => 'Ambiente';

  @override
  String get collapseAll => 'Contraer todo';

  @override
  String get elementMovedToRoot => 'Elemento movido a la raíz';

  @override
  String get bookmarks => 'Marcadores';

  @override
  String get noActiveWasmPlugins => 'No hay complementos WASM activos';

  @override
  String get selectPluginAction => 'Seleccionar acción de complemento';

  @override
  String get noSelection => 'Sin selección';

  @override
  String get applyPluginToFile =>
      '¿Aplicar la acción del complemento a todo el archivo?';

  @override
  String get pluginExecutedSuccess => 'Complemento ejecutado exitosamente';

  @override
  String executionError(String error) {
    return 'Error de ejecución: $error';
  }

  @override
  String get quickSearch => 'Búsqueda rápida (Ctrl+P)';

  @override
  String get saveTooltip => 'Ahorrar';

  @override
  String get runWasmPlugin => 'Ejecute el complemento WASM';

  @override
  String get aiChat => 'Chat de IA';

  @override
  String get home => 'Hogar';

  @override
  String get pendingDiff => 'Diferencia pendiente';

  @override
  String get keep => 'Mantener';

  @override
  String get reject => 'Rechazar';

  @override
  String get keepAll => 'mantener todo';

  @override
  String ranAction(String content) {
    return 'Corrió: $content';
  }

  @override
  String get created => 'Creado';

  @override
  String get deleted => 'Eliminado';

  @override
  String get edited => 'Editado';

  @override
  String get taskExecution => 'Ejecución de tareas';

  @override
  String stepNumber(int step, int total) {
    return 'Paso $step/$total';
  }

  @override
  String filesChangedCount(int count) {
    return '$count archivo(s)';
  }

  @override
  String commandsExecutedCount(int count) {
    return 'Comandos $count ejecutados';
  }

  @override
  String get changesAccepted => 'Cambios aceptados y guardados.';

  @override
  String undoneChanges(int count) {
    return 'Deshizo los cambios en el archivo $count';
  }

  @override
  String discardedFileChanges(String file) {
    return 'Cambios descartados en $file';
  }

  @override
  String get thinking => 'Pensamiento...';

  @override
  String get planner => 'PLANIFICADOR';

  @override
  String get coder => 'DESCIFRADOR';

  @override
  String get validator => 'VALIDADOR';

  @override
  String get aiAgentRole => 'AGENTE AI';

  @override
  String get resubmit => 'Reenviar';

  @override
  String get rollbackHistoryToStep =>
      'Revertir el historial y el código a este paso';

  @override
  String get confirmRollback => 'Confirmar reversión';

  @override
  String get rollbackConfirmationText =>
      'Todos los cambios de código realizados después de este mensaje se revertirán y los mensajes posteriores se eliminarán. ¿Continuar?';

  @override
  String get yesRollback => 'Sí, revertir';

  @override
  String get changesApplied => 'Cambios aplicados';

  @override
  String get codeCopied => 'Código copiado al portapapeles';

  @override
  String get outOfScope => '¡Fuera de alcance!';

  @override
  String get low => 'Bajo';

  @override
  String get medium => 'Medio';

  @override
  String get high => 'Alto';

  @override
  String get applied => 'Aplicado';

  @override
  String get resolveConflictTooltip => 'Resolver conflicto';

  @override
  String get panel1 => 'PANEL 1';

  @override
  String get panel2 => 'PANEL 2';

  @override
  String get localWebServer => 'Servidor web local';

  @override
  String get webServerDesc =>
      'Inicie el servidor web para obtener una vista previa de los resultados de la compilación de su proyecto directamente dentro del IDE.';

  @override
  String get startWebServer => 'Iniciar servidor web';

  @override
  String get stopWebServer => 'Detener el servidor web';

  @override
  String get copyAll => 'Copiar todo';

  @override
  String get clearTerminal => 'Borrar terminal';

  @override
  String get openInExternalBrowser => 'Abrir en navegador externo';

  @override
  String get search => 'Buscar';

  @override
  String get structure => 'Estructura';

  @override
  String get disk => 'Disco';

  @override
  String get plugins => 'Complementos';

  @override
  String get added => 'añadido';

  @override
  String get removed => 'eliminado';

  @override
  String get modified => 'modificado';

  @override
  String selectedObjectsCount(int count) {
    return 'Objetos seleccionados: $count';
  }

  @override
  String get explainFolderPreset =>
      'Explicar el propósito y la estructura de esta carpeta.';

  @override
  String get explainFilePreset =>
      'Explicar en detalle el propósito y la lógica de funcionamiento de este archivo.';

  @override
  String get addDocFolderPreset =>
      'Agregue documentación, cadenas de documentación y comentarios detallados al código en todos los archivos de esta carpeta.';

  @override
  String get addDocFilePreset =>
      'Agregue documentación clara, cadenas de documentación y comentarios detallados al código en este archivo.';

  @override
  String get generateTestsFolderPreset =>
      'Escribir pruebas unitarias para los archivos de esta carpeta.';

  @override
  String get generateTestsFilePreset =>
      'Escribir pruebas unitarias completas para el código de este archivo.';

  @override
  String get optimizeFolderPreset =>
      'Analice el código de esta carpeta y sugiera optimizaciones de rendimiento y legibilidad.';

  @override
  String get optimizeFilePreset =>
      'Analice el código de este archivo y sugiera opciones para optimizar el rendimiento, la legibilidad y la arquitectura.';

  @override
  String get deleteSelected => 'Eliminar seleccionados';

  @override
  String get manual => 'Manual';

  @override
  String get autoSafe => 'Auto:Seguro';

  @override
  String get autoFull => 'Auto:Completo';

  @override
  String filesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'archivos',
      one: 'archivo',
    );
    return '$count $_temp0';
  }

  @override
  String get localAiEngineTitle => 'MOTOR DE IA LOCAL';

  @override
  String get ollamaRunningLocally => 'Ollama se está ejecutando localmente';

  @override
  String get ollamaRunningLocallyDesc =>
      'Asegúrese de que Ollama se esté ejecutando en su sistema. Puede iniciarla con \"ollama serve\" y descargar los modelos necesarios con \"ollama pull <modelo>\".';

  @override
  String get lmStudioRunningLocally =>
      'LM Studio se está ejecutando localmente';

  @override
  String get lmStudioRunningLocallyDesc =>
      'Asegúrese de que el servidor de LM Studio se esté ejecutando. Puede activar el Servidor Local en la aplicación LM Studio y cargar el modelo requerido.';

  @override
  String get ollamaNotDetected => 'Ollama no detectado';

  @override
  String get ollamaNotDetectedDesc =>
      'Instale Ollama en su dispositivo y asegúrese de que se esté ejecutando. La URL se puede modificar arriba.';

  @override
  String get checkConnection => 'Verificar conexión';

  @override
  String get availableOllamaModels => 'MODELOS DE OLLAMA DISPONIBLES';

  @override
  String get llamaServerInstallRequired => 'Se requiere instalar llama-server';

  @override
  String get llamaServerInstallRequiredDesc =>
      'Se requiere el motor llama-server para ejecutar modelos de IA locales. Haga clic en el botón a continuación para instalarlo automáticamente.';

  @override
  String get installing => 'Instalando...';

  @override
  String get installLlamaServerRuntime => 'Instalar Llama Server Runtime';

  @override
  String get ollamaModelsTitle => 'MODELOS DE OLLAMA';

  @override
  String get localAiModelsTitle => 'MODELOS DE IA LOCALES';

  @override
  String get serverStatusAndControl => 'ESTADO Y CONTROL DEL SERVIDOR';

  @override
  String get downloadOllamaModelPrompt =>
      'Descargue al menos un modelo de Ollama para comenzar.';

  @override
  String get downloadModelToStartServerPrompt =>
      'Descargue al menos un modelo arriba para iniciar el servidor local.';

  @override
  String get localLlamaServerLabel => 'Servidor local llama-server';

  @override
  String get connected => 'Conectado';

  @override
  String get runningPort8080 => 'Ejecutándose (puerto 8080)';

  @override
  String get starting => 'Iniciando...';

  @override
  String get stopped => 'Detenido';

  @override
  String get start => 'Iniciar';

  @override
  String gbFormat(String size) {
    return '$size ES';
  }

  @override
  String ramGbFormat(String size) {
    return '~$size GB de RAM';
  }

  @override
  String get select => 'Seleccionar';

  @override
  String get download => 'Descargar';

  @override
  String get refreshPreview => 'Actualizar vista previa';

  @override
  String inFolder(String folder) {
    return 'en $folder';
  }

  @override
  String get llamaServerBuiltIn => 'llama-server (incorporado)';

  @override
  String get localAiDisplayName => 'IA Local';

  @override
  String get notRequired => 'no requerido';

  @override
  String get mcpGithubDesc =>
      'Integración con repositorios, problemas (issues) y PR en GitHub.';

  @override
  String get mcpGoogleSearchDesc =>
      'Permite al agente de IA realizar búsquedas en Google en tiempo real.';

  @override
  String get mcpFetchDesc =>
      'Descarga páginas web y las convierte automáticamente a Markdown.';

  @override
  String get mcpPostgresDesc =>
      'Conecta, lee la estructura de tablas y ejecuta consultas SQL en PostgreSQL.';

  @override
  String get mcpPostgresArg => 'Cadena de conexión (postgresql://...)';

  @override
  String get mcpSqliteDesc =>
      'Conecta e inspecciona bases de datos SQLite en tu proyecto.';

  @override
  String get mcpSqliteArg =>
      'Ruta al archivo DB SQLite (por ejemplo: db.sqlite)';

  @override
  String get mcpMemoryDesc =>
      'Almacenamiento de memoria semántica a largo plazo para tu agente de IA.';

  @override
  String get mcpBraveSearchDesc =>
      'Permite al agente de IA realizar búsquedas web utilizando la API de Brave.';

  @override
  String get mcpPuppeteerDesc =>
      'Automatización del navegador, generación de capturas de pantalla, clics y scraping web.';

  @override
  String get mcpFirecrawlDesc =>
      'Convierte cualquier sitio web en Markdown limpio o JSON estructurado.';

  @override
  String get mcpNotionDesc =>
      'Lee y modifica páginas, bases de datos y comentarios en Notion.';

  @override
  String get mcpSlackDesc =>
      'Permite leer canales, chatear y enviar notificaciones en Slack.';

  @override
  String get mcpGitDesc =>
      'Ver confirmaciones (commits), comparar versiones, buscar confirmaciones e inspeccionar archivos localmente vía Git.';

  @override
  String get mcpGitlabDesc =>
      'Administrar proyectos de GitLab, problemas, PR y pipelines de CI/CD.';

  @override
  String get mcpSentryDesc =>
      'Obtener registros de errores e inspeccionar fallos de tu aplicación en Sentry.';

  @override
  String get mcpAirtableDesc =>
      'Leer, crear y actualizar registros en bases de datos y tablas de Airtable.';

  @override
  String get mcpSequentialThinkingDesc =>
      'Organizar los pensamientos del agente de IA para la resolución estructurada de problemas.';

  @override
  String get phantomProcessesTitle => 'Procesos fantasma (Android 12/13+)';

  @override
  String get phantomProcessesVersion =>
      'Se requiere configuración de ADB para una compilación estable';

  @override
  String get phantomProcessesError =>
      'En Android 12+, el limitador de procesos del sistema (Phantom Process Killer) detiene las compilaciones (Gradle/Java/Node/Dart) si el límite supera los 32 procesos activos.\n\nPara desactivarlo, ejecute a través de ADB en su PC:\n\nadb shell \"/system/bin/device_config put activity_manager max_phantom_processes 2147483647\"\n\nadb shell \"/system/bin/settings put global settings_enable_monitor_phantom_procs false\"';

  @override
  String androidJarCorruptError(String api) {
    return 'android.jar está dañado ($api). Haga clic en \"Corregir entorno\" para reinstalar.';
  }

  @override
  String get androidSdkPlatformsHealthy =>
      'android-35 / android-36 — en buen estado';

  @override
  String checkFailed(String error) {
    return 'Comprobación fallida: $error';
  }

  @override
  String get analyzingTaskAndPlanning =>
      'Analizando la tarea y planificando...';

  @override
  String agentStepLimitExceeded(int limit) {
    return '🤖 Límite de pasos del agente ($limit) excedido. Piloto automático detenido.';
  }

  @override
  String get generatingCodeChanges => 'Generando cambios de código...';

  @override
  String get executionPlanConstructed =>
      '📝 Plan de ejecución construido. Transición al rol de Coder...';

  @override
  String get verifyingImplementation =>
      'Verificando la corrección de la implementación...';

  @override
  String blockedUnsafeActions(String blockedText) {
    return '❌ Acciones inseguras bloqueadas fuera del alcance del espacio de trabajo:\n$blockedText';
  }

  @override
  String get awaitingApprovalHighRisk =>
      '⚠️ Esperando aprobación: Se detectaron acciones de alto riesgo o el piloto automático está restringido. Por favor, apruébelas en el panel de IA.';

  @override
  String autopilotStepSummary(
    int step,
    String actionsListText,
    String results,
  ) {
    return '🤖 Piloto automático (paso $step): Autoaprobación de acciones:\n$actionsListText\n\nResultados:\n$results';
  }

  @override
  String get runningStaticAnalysis =>
      'Ejecutando análisis estático del proyecto (dart analyze)...';

  @override
  String agentFailedToFixErrors(int maxAttempts, String errorReport) {
    return '⚠️ El agente no pudo corregir los errores después de $maxAttempts intentos.\n\n**Errores restantes:**\n$errorReport\n\nPor favor, describa el problema o corríjalo manualmente.';
  }

  @override
  String get fixingCompilationErrors => 'Corrigiendo errores de compilación...';

  @override
  String readingFile(String path) {
    return 'Leyendo archivo $path...';
  }

  @override
  String savingFile(String path) {
    return 'Guardando archivo $path...';
  }

  @override
  String deletingFile(String path) {
    return 'Eliminando archivo $path...';
  }

  @override
  String runningCommandStatus(String command) {
    return 'Ejecutando comando \"$command\"...';
  }

  @override
  String searchingCode(String query) {
    return 'Buscando en el código: \"$query\"...';
  }

  @override
  String listingDirectory(String path) {
    return 'Listando directorio $path...';
  }

  @override
  String findingSymbols(String query) {
    return 'Buscando símbolos: \"$query\"...';
  }

  @override
  String searchingWeb(String query) {
    return 'Buscando en la web: \"$query\"...';
  }

  @override
  String fetchingWebPage(String path) {
    return 'Obteniendo página web: $path...';
  }

  @override
  String get executingAction => 'Ejecutando acción...';

  @override
  String runningCommandLabel(String command) {
    return '🤖 Ejecutando comando: $command...';
  }

  @override
  String applyingChangeLabel(String path) {
    return '🤖 Aplicando cambio: $path...';
  }

  @override
  String commandSentToTerminalLabel(String command) {
    return '🤖 Comando \"$command\" enviado a la terminal.';
  }

  @override
  String runningCommandResultLabel(String command, String result) {
    return 'Comando \"$command\" ejecutado. Resultado:\n$result';
  }

  @override
  String fileNotFound(String path) {
    return 'Archivo no encontrado: $path';
  }

  @override
  String fileContentsHeader(String path, int lineCount, String truncated) {
    return 'Contenido del archivo `$path` ($lineCount líneas):\n\n```\n$truncated\n```';
  }

  @override
  String fileTruncatedSuffix(int lineCount) {
    return '... [truncado a 8000 caracteres de $lineCount líneas]';
  }

  @override
  String get safetyGuardFileOutsideWorkspace =>
      'Error: Intento de modificación del archivo fuera del alcance del proyecto.';

  @override
  String get commandRefPathOutsideWorkspace =>
      'Error de seguridad: El comando hace referencia a una ruta fuera del alcance del proyecto.';

  @override
  String commandBlockedUnsafe(String blocked) {
    return 'Error de seguridad: El comando contiene una instrucción bloqueada \"$blocked\".';
  }

  @override
  String aiSearchNoMatches(String query) {
    return 'No se encontraron coincidencias para \"$query\".';
  }

  @override
  String aiSearchMatchesFound(int matchCount, String query, String results) {
    return 'Se encontraron $matchCount coincidencias para \"$query\":\n\n$results';
  }

  @override
  String searchSymbolsNoMatches(String query) {
    return 'No se encontraron símbolos que coincidan con \"$query\".';
  }

  @override
  String searchSymbolsMatchesFound(int count, String query, String results) {
    return 'Se encontraron $count símbolos que coinciden con \"$query\":\n\n$results';
  }

  @override
  String searchSymbolsItem(String type, String name, String path, int line) {
    return '- [$type] $name (archivo: $path, línea: $line)';
  }

  @override
  String directoryNotFound(String path) {
    return 'Directorio no encontrado: $path';
  }

  @override
  String get directoryEmpty => 'El directorio está vacío.';

  @override
  String directoryContentsHeader(String items) {
    return 'Contenido del directorio:\n\n$items';
  }

  @override
  String get mcpMissingParams =>
      'Error: El nombre del servidor MCP o de la herramienta no está especificado.';

  @override
  String unknownAction(String type) {
    return 'Tipo de acción desconocido: $type';
  }

  @override
  String failedToApplyActionWithError(String error) {
    return 'Error al aplicar la acción: $error';
  }

  @override
  String get searchQueryEmpty => 'Error: La consulta de búsqueda está vacía.';

  @override
  String get workspaceNotFound =>
      'Error: No se encontró el espacio de trabajo.';

  @override
  String get webPreviewStopped => 'Vista previa web detenida';

  @override
  String get webPreviewStartInstructions =>
      'Inicie el servidor y haga clic en el botón de reproducción.';

  @override
  String get modelDescQwen1_5b =>
      'Modelo optimizado para codificación. Muy rápido, adecuado para todos los dispositivos.';

  @override
  String get modelDescQwen7b =>
      'Modelo potente para tareas complejas de codificación. Requiere un dispositivo de alto rendimiento.';

  @override
  String get modelDescLlama1b =>
      'Modelo de lenguaje ligero de Meta. Alta velocidad de operación.';

  @override
  String get modelDescLlama3b =>
      'Modelo equilibrado de Meta. Buena comprensión del contexto.';

  @override
  String get modelDescOllamaQwen1_5b =>
      'Modelo de codificación ligero y rápido de Alibaba.';

  @override
  String get modelDescOllamaQwen7b =>
      'Modelo potente para una amplia gama de tareas de programación.';

  @override
  String get modelDescOllamaLlama1b =>
      'Modelo compacto de Meta, ideal para tareas ligeras.';

  @override
  String get modelDescOllamaLlama3b =>
      'Modelo equilibrado de Meta para tareas generales y diálogos.';

  @override
  String get modelDescOllamaDeepseek1_3b =>
      'Modelo de codificación especializado de DeepSeek.';

  @override
  String get modelDescOllamaDeepseek6_7b =>
      'Modelo de codificación altamente eficiente de DeepSeek.';

  @override
  String get modelDescOllamaMistral7b =>
      'Modelo versátil de propósito general con buena comprensión del código.';

  @override
  String get modelDescOllamaGemma2b =>
      'Modelo compacto eficiente y preciso de Google.';

  @override
  String get modelDescOllamaGemma9b =>
      'Modelo potente de lenguaje de propósito general de Google.';

  @override
  String collabSessionCreated(int port) {
    return 'Sesión creada en el puerto $port.';
  }

  @override
  String collabSessionCreateError(String error) {
    return 'Error al crear la sesión: $error';
  }

  @override
  String collabUserDisconnected(String name) {
    return 'El usuario $name se ha desconectado.';
  }

  @override
  String collabConnectError(String url, String error) {
    return 'Error al conectar a $url: $error';
  }

  @override
  String get collabConnectionLost => 'Se ha perdido la conexión con la sesión.';

  @override
  String collabUserJoined(String name) {
    return 'El usuario $name se ha unido.';
  }

  @override
  String get collabJoinedAsGuest => 'Te has unido a la sesión como invitado.';

  @override
  String collabUserLeft(String name) {
    return 'El usuario $name ha abandonado la sesión.';
  }

  @override
  String get webPreviewNotSupported =>
      'La vista previa web no es compatible con esta plataforma';

  @override
  String get webPreviewNotSupportedDesc =>
      'El WebView integrado no es compatible con esta plataforma. Use el botón de la esquina superior derecha para abrir en un navegador externo.';

  @override
  String get debugger => 'Depurador';

  @override
  String get startDebugging => 'Iniciar depuración';

  @override
  String get stopDebugging => 'Detener depuración';

  @override
  String get continue_ => 'Continuar';

  @override
  String get stepOver => 'Saltar';

  @override
  String get stepIn => 'Entrar';

  @override
  String get stepOut => 'Salir';

  @override
  String get pause => 'Pausa';

  @override
  String get restart => 'Reiniciar';

  @override
  String get callStack => 'Pila de llamadas';

  @override
  String get variables => 'variables';

  @override
  String get breakpoints => 'Puntos de interrupción';

  @override
  String get output => 'Salida';

  @override
  String get launchConfiguration => 'Configuración de lanzamiento';

  @override
  String get programToDebug => 'Programa a depurar';

  @override
  String get noStackFrames => 'Sin tramas de pila';

  @override
  String get noVariables => 'Sin variables';

  @override
  String get noOutput => 'Sin salida';

  @override
  String get localModels => 'Modelos locales';

  @override
  String get all => 'Todos';

  @override
  String get downloaded => 'Descargados';

  @override
  String get vision => 'Visión';

  @override
  String get uncensored => 'Sin censura';

  @override
  String get noModelsFound => 'No se encontraron modelos';

  @override
  String get unload => 'Descargar';

  @override
  String get load => 'Cargar';

  @override
  String get attachImage => 'Adjuntar imagen';

  @override
  String get modeChat => 'Charlar';

  @override
  String get modeRefactor => 'Refactorizar';

  @override
  String get modeAutopilot => 'Piloto automático';

  @override
  String get quickPromptRefactor => 'Refactorizar';

  @override
  String get quickPromptRefactorText => 'Refactorizar este código';

  @override
  String get quickPromptExplain => 'Explicar';

  @override
  String get quickPromptExplainText => 'Explica cómo funciona este código.';

  @override
  String get quickPromptFixErrors => 'Corregir errores';

  @override
  String get quickPromptFixErrorsText =>
      'Encuentre y corrija errores en este código';

  @override
  String get quickPromptOptimize => 'Optimizar';

  @override
  String get quickPromptOptimizeText =>
      'Optimizar el rendimiento de este código.';

  @override
  String get quickPromptWriteTests => 'Escribir pruebas';

  @override
  String get quickPromptWriteTestsText =>
      'Escribe pruebas unitarias para este código.';

  @override
  String get actionReadingFile => 'Leyendo archivo';

  @override
  String get actionViewingFolder => 'Explorando carpeta';

  @override
  String get actionSearchingCode => 'Buscando en código';

  @override
  String get actionFindingSymbol => 'Buscando símbolo';

  @override
  String get actionCreatingFile => 'Creando archivo';

  @override
  String get actionEditingFile => 'Editando archivo';

  @override
  String get actionDeletingFile => 'Eliminando archivo';

  @override
  String get actionRunningCommand => 'Ejecutando comando';

  @override
  String get actionWebSearch => 'Buscando en la web';

  @override
  String get actionFetchingPage => 'Cargando página';

  @override
  String get actionMcpTool => 'Herramienta MCP';

  @override
  String get actionExecuting => 'Ejecutando acción';

  @override
  String get sessionRestored => 'Sesión restaurada';

  @override
  String sessionRestoredDetail(int count, int files) {
    return 'Cargados $count mensajes de `.quantum/chat_history.json`.\nMemoria del agente: $files archivos en contexto.\nContinúa donde lo dejaste.';
  }

  @override
  String get signInWithGitHub => 'Iniciar sesión con GitHub';

  @override
  String get gitHubToken => 'Token de acceso personal de GitHub';

  @override
  String get gitHubTokenHint =>
      'Pegue el Personal Access Token de GitHub (con permisos de repo)';

  @override
  String get connectGitHubDesc =>
      'Inicie sesión para explorar repositorios, clonar proyectos y activar compilaciones en la nube.';

  @override
  String get cloneAndOpen => 'Clonar y abrir';

  @override
  String get cloningRepository => 'Clonando repositorio...';

  @override
  String repoClonedSuccess(String path) {
    return 'Repositorio clonado con éxito en $path';
  }

  @override
  String get cloneFailed =>
      'Error al clonar el repositorio. Verifique la conexión o los permisos del token.';

  @override
  String get cloudBuildApk => 'Publicar y compilar APK en la nube';

  @override
  String get cloudBuildApkDesc =>
      'Crea una etiqueta de versión, sube los cambios y activa GitHub Actions para compilar el APK.';

  @override
  String get releaseTagName => 'Etiqueta de versión';

  @override
  String get releaseTagNameHint => 'p. ej. v1.0.0';

  @override
  String get releaseCommitMsg => 'Mensaje de confirmación';

  @override
  String get releaseCommitMsgHint => 'p. ej. chore: preparar versión v1.0.0';

  @override
  String get releaseNotes => 'Notas de la versión / Novedades';

  @override
  String get releaseNotesHint =>
      'Describa lo que se agregó, corrigió o mejoró...';

  @override
  String get publishReleaseBtn => 'Publicar versión y compilar APK';

  @override
  String get releasingAndPushing =>
      'Creando etiqueta de versión y subiendo a GitHub Actions...';

  @override
  String releaseTriggeredSuccess(String tag) {
    return '¡Versión $tag creada y enviada! Compilación APK iniciada en GitHub Actions.';
  }

  @override
  String releaseTriggerFailed(String error) {
    return 'Error al enviar la versión: $error';
  }

  @override
  String get setupCiCdWorkflow =>
      'Agregar flujo CI/CD de compilación en la nube';

  @override
  String get setupCiCdWorkflowSuccess =>
      '¡Flujo de trabajo de APK de GitHub Actions agregado (.github/workflows/build-apk.yml)!';

  @override
  String get sessionsTitle => 'SESIONES';

  @override
  String get sessionRunning => 'En ejecución';

  @override
  String get sessionExited => 'Detenido';

  @override
  String get newSession => 'Nueva sesión';

  @override
  String get terminalMenu => 'Menú de terminal';

  @override
  String get splitScreen => 'Dividir pantalla';

  @override
  String get mergeScreen => 'Unir pantalla';

  @override
  String get keepScreenOn => 'Mantener pantalla encendida';

  @override
  String get keepScreenOnActive => 'Pantalla encendida (activo)';

  @override
  String get interruptProcess => 'Interrumpir (Ctrl+C)';

  @override
  String get selectTextInTerminal => 'Seleccionar texto en terminal';

  @override
  String get closeSelection => 'Cerrar ✕';

  @override
  String get keypadKb => 'Teclado';

  @override
  String get keypadMore => 'Más';

  @override
  String get installApk => 'Instalar APK';

  @override
  String get projectSync => 'Sincronización del proyecto';

  @override
  String get projectSynced => 'Proyecto sincronizado';

  @override
  String get syncFailed => 'Error de sincronización';

  @override
  String get syncing => 'Sincronizando...';

  @override
  String get shareProjectSyncLogs => 'Quantum IDE - Registro de sincronización';

  @override
  String get files => 'Archivos';

  @override
  String get editor => 'Editor';

  @override
  String get closeOthers => 'Cerrar otros';

  @override
  String get closeToRight => 'Cerrar a la derecha';

  @override
  String get copyPath => 'Copiar ruta';

  @override
  String get insert => 'Insertar';

  @override
  String get addCustomMcp => 'Añadir MCP personalizado';

  @override
  String get unifiedThemeTitle => 'Tema unificado (Terminal + Editor + IDE)';

  @override
  String get unifiedThemeSubtitle =>
      'Aplicar los colores de la paleta del terminal al editor y a la interfaz';

  @override
  String get palettesAndPresets => 'Paletas, fondo y preajustes (Conduit)';

  @override
  String get codeCrafterEngine => 'Motor Flutter CodeCrafter';

  @override
  String get codeCrafterEngineSubtitle =>
      'Usar el editor flutter_code_crafter (LSP, plegado, puntos de interrupción, IA)';

  @override
  String get thinkingAgent => 'Pensamientos del agente';

  @override
  String get thinkingNow => 'Pensando…';

  @override
  String get generatingResponse => 'Generando respuesta…';

  @override
  String get runningAgentStep => 'Ejecutando paso del agente…';

  @override
  String get exploredLabel => 'Explorado';

  @override
  String get acceptFile => 'Aceptar archivo';

  @override
  String get revertFile => 'Revertir archivo';

  @override
  String conduitPreviewTitle(String label) {
    return 'Vista previa: $label';
  }

  @override
  String get conduitTabTerminal => 'Terminal';

  @override
  String get conduitTabCode => 'Código';

  @override
  String get conduitTabApp => 'Aplicación';

  @override
  String get conduitAppearanceTitle => 'Apariencia del terminal (Conduit)';

  @override
  String get conduitAppearanceSubtitle =>
      'Elige paleta de fondo, fuente y tamaño de texto. También se admite pellizco con dos dedos.';

  @override
  String get conduitQuickPresets => 'Preajustes rápidos (1 clic)';

  @override
  String conduitFontSizeLabel(String size) {
    return 'Tamaño de fuente: $size';
  }

  @override
  String get conduitFontLabel => 'Fuente';

  @override
  String get conduitHardwareKeyboardTitle =>
      'Teclado físico (ocultar en pantalla)';

  @override
  String get conduitHardwareKeyboardSubtitle =>
      'Para teclados USB / Bluetooth: no mostrar el teclado virtual de Android al tocar';

  @override
  String conduitPaletteAndBg(int count) {
    return 'Paleta y fondo del terminal ($count)';
  }

  @override
  String get keyboardSoundAndHaptic => 'Sonido y vibración';

  @override
  String get keyboardHapticTitle => 'Vibración háptica';

  @override
  String get keyboardHapticSubtitle => 'Microvibración en cada pulsación';

  @override
  String get keyboardSwitchProfileHeader => 'PERFIL DE INTERRUPTORES';

  @override
  String get keyboardSwitchOffTitle => 'Desactivado';

  @override
  String get keyboardSwitchOffDesc => 'Sin sonido';

  @override
  String get keyboardSwitchCherryDesc => 'Clic nítido y sonoro';

  @override
  String get keyboardSwitchPandaDesc => 'Sonido táctil profundo';

  @override
  String get keyboardSwitchLinearDesc => 'Pulsación suave y silenciosa';

  @override
  String get keyboardDone => 'Listo';

  @override
  String get networkInspectorTitle => 'Inspector de red';

  @override
  String get networkClearRequests => 'Limpiar solicitudes';

  @override
  String get networkHistoryCleared => 'Historial de red borrado';

  @override
  String get networkSearchHint => 'Buscar por URL o ruta...';

  @override
  String get networkNoRequests => 'No hay solicitudes HTTP registradas';

  @override
  String get networkNoRequestsHint =>
      'Las solicitudes realizadas mediante el cliente de red aparecerán aquí';

  @override
  String get networkCurlCopied => 'Comando cURL copiado al portapapeles';

  @override
  String get networkOverview => 'Resumen';

  @override
  String get networkStatusLabel => 'Estado';

  @override
  String get networkDurationLabel => 'Duración';

  @override
  String get networkTimestampLabel => 'Marca de tiempo';

  @override
  String get networkErrorLabel => 'Error';

  @override
  String get networkRequestHeaders => 'Cabeceras de solicitud';

  @override
  String get networkRequestBody => 'Cuerpo de solicitud';

  @override
  String get networkResponseHeaders => 'Cabeceras de respuesta';

  @override
  String get networkResponseBody => 'Cuerpo de respuesta';

  @override
  String get networkNoBody => 'Sin cuerpo';

  @override
  String get networkEmpty => 'Vacío';

  @override
  String get adbUsbCheckDone => 'Comprobación USB completada';

  @override
  String get adbNoUsbDevices =>
      'No se encontraron dispositivos USB físicos. Revisa el cable Type-C y activa OTG en ajustes.';

  @override
  String get adbUsbDebuggingDisabled =>
      'Teléfono conectado por USB, pero la depuración USB está desactivada en el otro dispositivo.';

  @override
  String get adbUsbConfirmPermission =>
      'Acepta el diálogo de Android para permitir acceso USB y pulsa «Conectar USB» de nuevo.';

  @override
  String get adbUsbOtgActive =>
      '¡Puente USB-OTG activo! Confirma la depuración (clave RSA) en el otro teléfono.';

  @override
  String adbUsbOtgError(String error) {
    return 'Error USB OTG: $error';
  }

  @override
  String get adbProtocolFault =>
      'Fallo de protocolo ADB:\n1. Desactiva la VPN en el teléfono.\n2. En Android 11+, usa primero «Emparejar por código».\n3. El servidor ADB se reinició automáticamente.';

  @override
  String adbConnectFailedDetail(String target) {
    return 'No se pudo conectar a $target:\n1. Desactiva la VPN.\n2. Asegúrate de que ambos teléfonos estén en la misma red Wi-Fi.\n3. Comprueba que la depuración inalámbrica esté activa.';
  }

  @override
  String get adbOutdatedNoPair =>
      'ADB desactualizado (sin comando \'pair\' para Android 11+). Actualiza ADB con el botón de abajo.';

  @override
  String adbUpgradeSuccess(String version) {
    return '✅ ADB actualizado correctamente:\n$version';
  }

  @override
  String adbUpgradeError(String error) {
    return 'Error al actualizar ADB: $error';
  }

  @override
  String get adbEnterIpPort => 'Introduce IP y puerto (ej. 192.168.1.15:5555)';

  @override
  String adbWifiTimeout(String target) {
    return 'Tiempo de espera agotado para $target. Verifica la IP, el puerto y el aislamiento AP.';
  }

  @override
  String adbResponsePrefix(String res) {
    return 'Respuesta ADB: $res';
  }

  @override
  String get adbEnterIpPortAndCode =>
      'Introduce IP:puerto y el código de 6 dígitos';

  @override
  String get adbPairedSuccess =>
      '✅ ¡Dispositivo emparejado! Cambia a «Conexión directa» e introduce el puerto principal.';

  @override
  String adbPairTimeout(String target) {
    return 'Sin respuesta de $target al emparejar. Mantén abierto el diálogo del código.';
  }

  @override
  String adbReconnectDone(String id) {
    return 'Reconexión de $id completada';
  }

  @override
  String get adbServerRestarted => 'Servidor ADB reiniciado correctamente';

  @override
  String get adbNoTargetDevice => 'Ningún dispositivo seleccionado o conectado';

  @override
  String get adbXiaomiRestricted =>
      'Error Xiaomi: activa «Instalar vía USB» en Opciones de desarrollador.';

  @override
  String get adbHostInstallAndroidOnly =>
      'La instalación local de APK solo se admite en Android';

  @override
  String adbHostInstallLaunched(String path) {
    return 'Instalador del sistema Android iniciado para $path';
  }

  @override
  String adbEnvChecked(String version) {
    return '✅ ADB verificado y listo:\n$version';
  }

  @override
  String devtoolsMatchesCount(int count) {
    return '$count coincidencias';
  }

  @override
  String get devtoolsMatchesFound => 'Coincidencias encontradas:';

  @override
  String get devtoolsCopied => '¡Copiado!';

  @override
  String get devtoolsJsonFormatted => '✅ JSON válido formateado correctamente';

  @override
  String get devtoolsJsonMinified => '⚡ JSON minificado en una sola línea';

  @override
  String devtoolsJsonSyntaxError(String error) {
    return '❌ Error de sintaxis JSON: $error';
  }

  @override
  String get devtoolsJwtInvalidFormat =>
      'Formato JWT no válido (se esperan 3 partes separadas por puntos).';

  @override
  String devtoolsJwtDecodeError(String error) {
    return 'Error al decodificar el token: $error';
  }

  @override
  String get devtoolsJwtPasteHint => 'Pegar token JWT';

  @override
  String devtoolsJwtExpired(String date) {
    return 'Token EXPIRADO: $date';
  }

  @override
  String devtoolsJwtActiveUntil(String date) {
    return 'Token ACTIVO hasta: $date';
  }

  @override
  String get devtoolsSourceText => 'Texto de origen';

  @override
  String get serversAndRun => 'Servidores y ejecución';

  @override
  String get sftpEnterHost => 'Introduce la dirección del servidor (Host / IP)';

  @override
  String sftpConnectError(String error) {
    return 'Error de conexión SSH/SFTP: $error';
  }

  @override
  String sftpNavigateError(String error) {
    return 'Error de navegación: $error';
  }

  @override
  String get sftpDisconnect => 'Desconectar';

  @override
  String get sftpConnectTitle => 'Conexión SFTP';

  @override
  String get sftpConnectSubtitle => 'Gestión remota de archivos del servidor';

  @override
  String get sftpConnecting => 'Conectando...';

  @override
  String get sftpConnectButton => 'Conectar al servidor';

  @override
  String get sftpFolder => 'Carpeta';

  @override
  String sftpFileInfo(String name, String size) {
    return 'Archivo: $name ($size)';
  }

  @override
  String get commandPalette => 'Paleta de comandos';

  @override
  String get formatCode => 'Formatear código';

  @override
  String get zenMode => 'Modo Zen';

  @override
  String get exitZenMode => 'Salir de Zen';

  @override
  String get editorCodeMode => 'Modo editor (Código)';

  @override
  String get markdownPreview => 'Vista previa de Markdown';

  @override
  String get aiChatAgent => 'Agente de chat IA';

  @override
  String get saveCloseGoHome => 'Guardar, cerrar proyecto e ir al inicio';

  @override
  String get screenAndUsb => 'Pantalla y USB';

  @override
  String get nextGenIdeSubtitle => 'Entorno de desarrollo de nueva generación';

  @override
  String get systemMonitoring => 'MONITOREO DEL SISTEMA';

  @override
  String get recentProjectsHeader => 'PROYECTOS RECIENTES';

  @override
  String get noRecentProjects => 'No hay proyectos recientes';

  @override
  String get gitStatusHeader => 'ESTADO DE GIT';

  @override
  String branchLabel(String branch) {
    return 'Rama: $branch';
  }

  @override
  String changedFilesCount(int count) {
    return 'Archivos modificados: $count';
  }

  @override
  String pathCopied(String name) {
    return 'Ruta copiada: $name';
  }

  @override
  String get quickSnippets => 'Fragmentos rápidos de código';

  @override
  String goToLineRange(int total) {
    return 'Ir a la línea (1–$total)';
  }

  @override
  String get lineNumberHint => 'Número de línea...';

  @override
  String get goToAction => 'Ir';

  @override
  String get cursorLeft => 'Cursor a la izquierda';

  @override
  String get cursorRight => 'Cursor a la derecha';

  @override
  String get findInFileShortcut => 'Buscar en archivo (Ctrl+F)';

  @override
  String get colorPickerTooltip => 'Selector de color';

  @override
  String get keyboardSoundTooltip => 'Sonido de teclado (ASMR)';

  @override
  String get cleanBuildCache => 'Limpiar caché de compilación';

  @override
  String get buildCacheAlreadyEmpty => 'La caché de compilación ya está vacía';

  @override
  String get cleanBuildCacheTitle => '¿Limpiar la caché de compilación?';

  @override
  String cleanBuildCacheConfirm(String size) {
    return 'Solo se eliminarán las carpetas temporales (build, .dart_tool, android/.gradle, android/app/build).\n\nEspacio a liberar: $size\nEl código fuente del proyecto no se verá afectado.';
  }

  @override
  String cleanBuildCacheDone(String size) {
    return 'Caché de compilación limpiada ($size)';
  }

  @override
  String get downloadFromGitMenu => 'Descargar de Git (archivo/carpeta)';

  @override
  String get insertAction => 'Insertar';

  @override
  String get minimizeWindow => 'Minimizar';

  @override
  String get restoreWindow => 'Restaurar';

  @override
  String get fullscreenWindow => 'Pantalla completa';

  @override
  String get previewScreenMode => 'Pantalla';

  @override
  String get previewPhoneMode => 'Teléfono';

  @override
  String get previewTabletMode => 'Tableta';

  @override
  String get previewRotate => 'Rotar';

  @override
  String get previewAuto => 'Auto';

  @override
  String get wakelockEnabledMsg =>
      'Pantalla siempre activa (no se apagará durante compilaciones/comandos)';

  @override
  String get wakelockDisabledMsg => 'Modo de pantalla activa desactivado';

  @override
  String get terminalAppearanceTooltip => 'Fondo, paleta y fuente';

  @override
  String get terminalHubTooltip => 'Quantum Terminal Hub (IA, Rutas, Procesos)';

  @override
  String selectedCharsCount(int count) {
    return 'Caracteres seleccionados: $count';
  }

  @override
  String get selectTextHint =>
      'Selecciona texto directamente en la terminal (mantén pulsado o arrastra)';

  @override
  String get emptyTerminalOutput => '(Salida de terminal vacía)';

  @override
  String get filterAll => 'Todos';

  @override
  String get filterErrors => 'Errores';

  @override
  String get filterWarnings => 'Avisos';

  @override
  String get filterInfo => 'Información';

  @override
  String get errorCopied => 'Error copiado';

  @override
  String get webStatic => 'Web (Estático)';

  @override
  String get autoReloadLabel => 'Recarga automática';

  @override
  String get browserLabel => 'Navegador';

  @override
  String get apkNotBuiltYet =>
      'El APK aún no está compilado. Pulsa Compilar APK primero.';

  @override
  String get apkOutdatedTitle => 'APK desactualizado';

  @override
  String apkOutdatedMessage(String fileName) {
    return 'Los archivos del proyecto cambiaron desde la última compilación del APK ($fileName).\n\nSe recomienda recompilar. ¿Instalar el APK existente de todos modos?';
  }

  @override
  String get installAnyway => 'Instalar de todos modos';

  @override
  String installingApkWithoutAdb(String fileName, String size) {
    return 'Instalando $fileName ($size)...';
  }

  @override
  String installStartedNatively(String method) {
    return 'Instalación iniciada nativamente ($method)';
  }

  @override
  String installErrorMsg(String message) {
    return 'Error de instalación: $message';
  }

  @override
  String get buildDoctorLabel => 'Doctor SDK';

  @override
  String get acceleratorsLabel => 'Aceleradores';

  @override
  String get selectBuildLabel => 'Compilación ▾';

  @override
  String get buildCommandsTitle => 'Comandos de compilación';

  @override
  String get buildProfileTooltip => 'Perfil de compilación';

  @override
  String get buildProfileTurbo => 'Turbo';

  @override
  String get buildProfileSafe => 'Seguro';

  @override
  String get buildProfileTurboDesc => 'Turbo (ccache+molde)';

  @override
  String get buildProfileSafeDesc => 'Seguro (Anti-Crash)';

  @override
  String get buildWebToApk => 'Compilar APK (Web→APK)';

  @override
  String errorDiagnosticsCount(int count) {
    return 'Diagnóstico de errores ($count)';
  }

  @override
  String tipPrefix(String tip) {
    return '💡 Consejo: $tip';
  }

  @override
  String get sendTextToPhoneTitle => 'Enviar texto al teléfono';

  @override
  String get enterTextToSendHint => 'Introduce el texto a enviar...';

  @override
  String get sendAction => 'Enviar';

  @override
  String get noCompiledApksFound =>
      'No se encontraron archivos APK compilados.\nCompila primero el proyecto usando «Compilar APK» en la terminal.';

  @override
  String get installApkOnPhoneTitle => 'Instalar APK en el teléfono';

  @override
  String get selectApkToInstallViaAdb =>
      'Selecciona un archivo para instalar por USB/ADB:';

  @override
  String installingApkOnDevice(String name, String device) {
    return 'Instalando $name en $device...';
  }

  @override
  String noLogcatEntriesForFilter(String level) {
    return 'Sin entradas logcat para el filtro $level';
  }

  @override
  String logcatFetchError(String error) {
    return 'Error al obtener logcat: $error';
  }

  @override
  String get wifiAdbConnectTitle => 'Conexión ADB por Wi-Fi';

  @override
  String get directConnection => 'Conexión directa';

  @override
  String get pairingAndroid11 => 'Emparejamiento (Android 11+)';

  @override
  String get ipAddressLabel => 'Dirección IP';

  @override
  String get pairingPortLabel => 'Puerto de emparejamiento';

  @override
  String get portLabel => 'Puerto';

  @override
  String get pairingCode6Digits => 'Código de emparejamiento (6 dígitos)';

  @override
  String get enterIpPortCodeError =>
      'Introduce IP, puerto de emparejamiento y código de 6 dígitos';

  @override
  String get enterIpPortError => 'Introduce la dirección IP y el puerto';

  @override
  String get pairingInProgress => 'Emparejando...';

  @override
  String connectingToTarget(String target) {
    return 'Conectando a $target...';
  }

  @override
  String pairingNextStepHint(String result) {
    return '$result\nAhora introduce el puerto principal de depuración Wi-Fi y pulsa «Conectar».';
  }

  @override
  String get pairAction => 'Emparejar';

  @override
  String get connectAction => 'Conectar';

  @override
  String get noDevicesConnected => 'No hay dispositivos conectados';

  @override
  String get selectDevice => 'Seleccionar dispositivo';

  @override
  String get connectUsbOtgTooltip => 'Conectar USB (cable OTG)';

  @override
  String get connectWifiTooltip => 'Conectar por Wi-Fi';

  @override
  String get installBuiltApkTooltip => 'Instalar APK compilado en el teléfono';

  @override
  String get fixAdbTooltip => 'Reparar y comprobar ADB';

  @override
  String get refreshDevicesTooltip => 'Actualizar lista de dispositivos';

  @override
  String get connectPhoneInstructionsTitle =>
      'Conecta tu teléfono por USB o Wi-Fi';

  @override
  String get connectPhoneInstructionsBody =>
      'Para duplicar la pantalla, enviar toques e instalar APK en otro teléfono:\n\n1. Conecta los teléfonos con un cable Type-C (OTG).\n2. Confirma el aviso de Android «Permitir acceso al dispositivo USB».\n3. Activa «Depuración por USB» en Opciones de desarrollador del teléfono destino.\n4. O conéctate a la misma red Wi-Fi.';

  @override
  String get connectViaUsbOtg => 'Conectar por USB (OTG)';

  @override
  String get viaWifiAction => 'Por Wi-Fi';

  @override
  String get rsaConfirmationRequired => 'Se requiere confirmación de clave RSA';

  @override
  String get rsaConfirmationInstructions =>
      'Desbloquea la pantalla del segundo teléfono.\nEn el diálogo de Android marca «Permitir siempre desde este ordenador» y pulsa Aceptar.';

  @override
  String get checkStatusAction => 'Comprobar estado';

  @override
  String deviceOfflineTitle(String id) {
    return 'Teléfono sin conexión ($id)';
  }

  @override
  String get deviceOfflineInstructions =>
      'Reconecta el cable Type-C o pulsa Reconectar USB.';

  @override
  String get reconnectUsbAction => 'Reconectar USB';

  @override
  String capturingScreen(String title) {
    return 'Capturando pantalla $title...';
  }

  @override
  String get pauseStreamTooltip => 'Pausar transmisión';

  @override
  String get resumeStreamTooltip => 'Reanudar transmisión';

  @override
  String get takeScreenshotTooltip => 'Guardar captura en el proyecto';

  @override
  String screenshotSaved(String path) {
    return 'Captura guardada:\n$path';
  }

  @override
  String screenshotError(String error) {
    return 'Error de captura: $error';
  }

  @override
  String get refreshRateTooltip => 'Frecuencia de actualización';

  @override
  String get fpsFast => '5 FPS (rápido)';

  @override
  String get fpsStandard => '2 FPS (estándar)';

  @override
  String get fpsEco => '1 FPS (eco)';

  @override
  String get navBackTooltip => 'Atrás';

  @override
  String get navHomeTooltip => 'Inicio';

  @override
  String get navRecentsTooltip => 'Recientes';

  @override
  String get navTextInputTooltip => 'Entrada de texto';

  @override
  String get navVolumeDownTooltip => 'Volumen -';

  @override
  String get navVolumeUpTooltip => 'Volumen +';

  @override
  String get navPowerTooltip => 'Encendido (Pantalla On/Off)';

  @override
  String get logcatFilterHint => 'Filtrar por texto, etiqueta o PID...';

  @override
  String get logcatAllLevels => 'Todos los niveles';

  @override
  String get logcatErrorsLevel => 'Errores (E)';

  @override
  String get logcatWarningsLevel => 'Avisos (W)';

  @override
  String get logcatInfoLevel => 'Información (yo)';

  @override
  String get logcatDebugLevel => 'Depurar (D)';

  @override
  String get stopLiveStreamTooltip => 'Detener flujo en vivo';

  @override
  String get startLiveStreamTooltip => 'Iniciar flujo en vivo';

  @override
  String get clearDeviceLogsTooltip =>
      'Limpiar registros del dispositivo (adb logcat -c)';

  @override
  String get copyAllLogsTooltip => 'Copiar todos los registros';

  @override
  String get logsCopiedToClipboard => 'Registros copiados al portapapeles';

  @override
  String get waitingForNewLogs => 'Esperando nuevos registros...';

  @override
  String get logsEmptyTapPlay => 'Registros vacíos. Pulsa Play para iniciar.';

  @override
  String get buildFailedTitle => 'Error de compilación';

  @override
  String get buildSucceededTitle => 'Compilación lista';

  @override
  String get buildInProgressTitle => 'Compilando…';

  @override
  String gradleQuietHeartbeat(int seconds) {
    return 'Gradle está trabajando, sin salida durante ${seconds}s — normal en etapas largas';
  }

  @override
  String get sizeInspectorLabel => 'Inspector de tamaño';

  @override
  String get workspaceDirNotSelected => 'Directorio de trabajo no seleccionado';

  @override
  String get selectValidKeystoreFile =>
      'Selecciona un archivo de clave válido (.jks)';

  @override
  String keyCopiedToAndroid(String fileName) {
    return '✓ Clave $fileName copiada a android/ y android/app/';
  }

  @override
  String get keyPropertiesCreated =>
      '✓ Creado android/key.properties con tus contraseñas';

  @override
  String get projectReadyForReleaseApk =>
      '✓ ¡Proyecto listo para compilar Release APK automáticamente!';

  @override
  String keyConfiguredInProject(String fileName) {
    return '✓ ¡Clave $fileName configurada en el proyecto!';
  }

  @override
  String keyConfigError(String error) {
    return 'Error al configurar la clave: $error';
  }

  @override
  String get applyKeyToProjectButton =>
      'Aplicar clave al proyecto (Configurar key.properties)';

  @override
  String get buildTargetDialogTitle => 'Objetivo de compilación y recursos';

  @override
  String projectLabel(String name) {
    return 'Proyecto: $name';
  }

  @override
  String get buildTargetDialogSubtitle =>
      'Configura la arquitectura de destino y optimización de núcleos';

  @override
  String get deviceHardwareResources => 'Recursos de hardware del dispositivo';

  @override
  String cpuCoresCount(int count) {
    return '$count núcleos CPU';
  }

  @override
  String get memoryLabel => 'Memoria';

  @override
  String memoryFreeOfTotal(int free, int total) {
    return '$free MB libres / $total MB';
  }

  @override
  String get gradleWorkersLabel => 'Workers de Gradle';

  @override
  String workersOfCoresJvm(int workers, int cores, int heapMb) {
    return '$workers de $cores núcleos (JVM ${heapMb}M)';
  }

  @override
  String get performanceProfileLabel => 'Perfil de rendimiento:';

  @override
  String get build4xFaster => 'Compilación 4x más rápida';

  @override
  String workersCountLabel(int count) {
    return 'Trabajadores $count';
  }

  @override
  String get modeTurboMax => 'Turbo (Máx)';

  @override
  String get modeAutoBalanced => 'Auto (Equilibrado)';

  @override
  String get modeEco2Cores => 'Eco (2 núcleos)';

  @override
  String get targetArchAndFormat => 'Arquitectura y formato de destino:';

  @override
  String get commandCopiedToClipboard => 'Comando copiado al portapapeles';

  @override
  String get startBuildButton => 'Iniciar compilación';

  @override
  String get targetArm64D8Title => 'APK ARM64 con D8 (Rápido · sin R8)';

  @override
  String get targetArm64D8Desc =>
      'Compilación ultrarrápida de APK Release con D8 puro sin compresión R8 (2x más rápida y menos RAM).';

  @override
  String get targetArm64D8Badge => '⚡ D8 Rápido · 2.5 min';

  @override
  String get targetArm64R8Title => 'APK ARM64 con R8 (64-bit · compresión)';

  @override
  String get targetArm64R8Desc =>
      'APK Release con compresión completa R8 de código y recursos para Android moderno.';

  @override
  String get targetArm64R8Badge => 'Liberación R8 · 4-8 min';

  @override
  String get targetAabD8Title => 'AppBundle AAB con D8 (Rápido · sin R8)';

  @override
  String get targetAabD8Desc =>
      'Compilación rápida de AAB para Google Play con D8 puro sin esperar a R8 (2x más rápida).';

  @override
  String get targetAabD8Badge => '⚡Google Play D8 · 4 min';

  @override
  String get targetAabR8Title =>
      'AppBundle AAB con R8 (Google Play · compresión)';

  @override
  String get targetAabR8Desc =>
      'Paquete para Google Play Store con compresión y minificación R8 completas.';

  @override
  String get targetArm32Title => 'APK ARMv7 (32 bits)';

  @override
  String get targetArm32Desc =>
      'Para teléfonos antiguos y dispositivos ARM de 32 bits.';

  @override
  String get targetX8664Desc =>
      'Para emuladores de Android Studio, Genymotion y tablets/PC x86.';

  @override
  String get targetX8664Badge => 'Emuladores';

  @override
  String get targetSplitTitle => 'Split APKs (todas las arquitecturas)';

  @override
  String get targetSplitDesc =>
      'Genera 3 APK separados (arm64, armv7, x86_64) en la raíz del proyecto.';

  @override
  String get targetSplitBadge => '3 archivos APK';

  @override
  String get targetDebugDesc =>
      'Compilación de depuración para pruebas rápidas con hot reload.';

  @override
  String get targetDebugBadge => 'Depurar';

  @override
  String get hubTabAiAssistant => 'Asistente IA';

  @override
  String get hubTabInsertPath => 'Insertar ruta';

  @override
  String get hubTabHistory => 'Historial';

  @override
  String get hubTabProcesses => 'Procesos';

  @override
  String get terminalErrorDetected => '¡Error detectado en la terminal!';

  @override
  String get analyzeWithAi => 'Analizar con IA';

  @override
  String get naturalLangCmdGen => 'Generador de comandos en lenguaje natural:';

  @override
  String get cmdGenHint =>
      'Ej.: compila apk para todas las arquitecturas o limpia caché...';

  @override
  String get quickSmartScenarios => 'Escenarios rápidos inteligentes:';

  @override
  String get searchProjectFilesHint => 'Buscar archivos en el proyecto...';

  @override
  String get insertIntoTerminal => 'Insertar en la terminal';

  @override
  String get editInMicro => 'Editar en Micro';

  @override
  String get searchCmdHistoryHint => 'Buscar en el historial de comandos...';

  @override
  String get executeCmd => 'Ejecutar';

  @override
  String get emergencyKillBgTasks =>
      'Finalización de emergencia de tareas en segundo plano:';

  @override
  String get killGradleDaemons => 'Detener demonios de Gradle';

  @override
  String get killGradleDaemonsDesc =>
      'Libera 1.5–3 GB de RAM de Gradle Daemons atascados';

  @override
  String get killNodeProcesses => 'Detener procesos de Node.js';

  @override
  String get killNodeProcessesDesc =>
      'Detiene servidores locales y scripts atascados';

  @override
  String get cleanRamAndDiskCache => 'Limpiar caché de RAM y disco';

  @override
  String get cleanRamAndDiskCacheDesc =>
      'Ejecuta sync, drop_caches y apt-get clean';

  @override
  String get interactiveTuiTools => 'Herramientas TUI interactivas:';

  @override
  String get touchEditor => 'Editor táctil';

  @override
  String get cpuMonitor => 'Monitor de CPU';

  @override
  String get buildApkArm64Chip => 'Compilar APK ARM64 ⚡ (64-bit)';

  @override
  String get buildApkArmv7Chip => 'Compilar APK ARMv7 (32-bit)';

  @override
  String get buildApkX8664Chip => 'Compilar APK x86_64';

  @override
  String get buildAabChip => 'Compilar AppBundle (AAB Google Play)';

  @override
  String get buildSplitApksChip => 'Compilar Split APKs (v7/v8/x64)';

  @override
  String get visualGitLazygit => 'Git Visual (Lazygit)';

  @override
  String get touchEditorMicro => 'Editor Táctil (Micro)';

  @override
  String get systemDoctorChip => 'Diagnóstico del sistema (Doctor)';

  @override
  String get openProjectFilesSubtitle => 'Abrir archivos del proyecto';

  @override
  String get addFileToProjectSubtitle => 'Añadir archivo al proyecto';

  @override
  String get phoneControlMirrorSubtitle => 'Control del teléfono y espejo';

  @override
  String get cliAndBuildSubtitle => 'Línea de comandos y compilación';

  @override
  String get installingApkEllipsis => 'Instalando APK...';

  @override
  String get installedSuccessCheck => '✓ Instalado correctamente';

  @override
  String installErrorWithMsg(String message) {
    return 'Error de instalación: $message';
  }

  @override
  String shareBuildText(String fileName) {
    return 'Compilación de QuantumIDE: $fileName';
  }

  @override
  String shareFileError(String error) {
    return 'Error al compartir archivo: $error';
  }

  @override
  String get appBundleReadyTitle => 'Google Play AppBundle listo';

  @override
  String get apkBuildFinishedTitle => 'Compilación de APK completada';

  @override
  String sizeStatLabel(String size) {
    return 'Tamaño: $size';
  }

  @override
  String timeStatLabel(String duration) {
    return 'Tiempo: $duration';
  }

  @override
  String get pathCopiedToClipboard => 'Ruta copiada al portapapeles';

  @override
  String get installingEllipsis => 'Instalando...';

  @override
  String get shareAction => 'Compartir';

  @override
  String get appSizeInspectorTitle =>
      'Inspector de tamaño (App Size Inspector)';

  @override
  String get analyzingArchive => 'Analizando contenido del archivo...';

  @override
  String get failedToAnalyzePackage =>
      'No se pudo analizar la estructura del paquete';

  @override
  String get nativeLibsSo => 'Bibliotecas nativas (.so)';

  @override
  String get dexBytecode => 'Código DEX (bytecode)';

  @override
  String get assetsAndAiModels => 'Assets y modelos de IA';

  @override
  String get resourcesUiImages => 'Recursos (UI e imágenes)';

  @override
  String get manifestAndSignature => 'Manifiesto y firma';

  @override
  String get largestFilesInArchive => 'Archivos más grandes del paquete:';

  @override
  String get tipSplitPerAbi =>
      'Divide el APK por ABI (`flutter build apk --split-per-abi`). Reduce cada APK un 50–65% excluyendo arquitecturas no usadas.';

  @override
  String get tipR8Minify =>
      'Activa la minificación R8 (`minifyEnabled true`, `shrinkResources true`) en `build.gradle` para eliminar código sin usar.';

  @override
  String get tipHeavyAssets =>
      'Se detectaron modelos o assets pesados en assets/. Considera descargarlos bajo demanda o cuantizar pesos a INT8.';

  @override
  String get tipBuildSizeOptimal =>
      'El tamaño de compilación está dentro de límites óptimos.';

  @override
  String get sizeOptimizationTips => 'Consejos de optimización de tamaño:';

  @override
  String get enterRepoOwnerRepoError =>
      'Introduce el repositorio en formato «propietario/repo»';

  @override
  String get pathIsFileNotFolder =>
      'La ruta especificada es un archivo, no una carpeta';

  @override
  String get failedToLoadRepoContents =>
      'No se pudo cargar el contenido del repositorio';

  @override
  String downloadingFileProgress(String fileName) {
    return 'Descargando $fileName...';
  }

  @override
  String fileSavedInSubdir(String fileName, String subDir) {
    return '✓ ¡Archivo $fileName guardado en $subDir/!';
  }

  @override
  String downloadErrorMsg(String error) {
    return 'Error de descarga: $error';
  }

  @override
  String get couldNotDownload => 'No se pudo descargar';

  @override
  String downloadingFolderProgress(String folderName) {
    return 'Descargando carpeta $folderName...';
  }

  @override
  String downloadedFilesProgress(int count, String current) {
    return 'Descargados $count archivos ($current)...';
  }

  @override
  String folderSavedSuccess(String folderName, int count) {
    return '✓ ¡Carpeta $folderName ($count archivos) guardada!';
  }

  @override
  String folderDownloadError(String error) {
    return 'Error al descargar carpeta: $error';
  }

  @override
  String get folderEmptyOrNetworkError =>
      'La carpeta está vacía o hay error de red';

  @override
  String get downloadFromGitTitle => 'Descargar de Git (archivo o carpeta)';

  @override
  String get repoOwnerRepoLabel => 'Repositorio (owner/repo):';

  @override
  String get repoHintExample => 'ej.: flutter/flutter o user/repo';

  @override
  String get branchFieldLabel => 'Rama:';

  @override
  String get openAction => 'Abrir';

  @override
  String get myReposLabel => 'Mis repositorios: ';

  @override
  String get saveToProjectFolderLabel => 'Guardar en carpeta del proyecto: ';

  @override
  String get projectRootSubdirHint =>
      'raíz del proyecto (o subcarpeta, ej. lib/models)';

  @override
  String get backAction => 'Atrás';

  @override
  String get loadingGithubFiles => 'Cargando archivos desde GitHub...';

  @override
  String get enterRepoAndTapOpen => 'Introduce un repositorio y pulsa «Abrir»';

  @override
  String get folderEmptyOrNotLoaded => 'La carpeta está vacía o aún no cargada';

  @override
  String get downloadFolderBtn => 'Carpeta';

  @override
  String get downloadFileBtn => 'Archivo';

  @override
  String get chatExportedCopied =>
      'Chat completo, razonamiento y logs copiados';

  @override
  String attachFileFailed(String error) {
    return 'No se pudo adjuntar archivo: $error';
  }

  @override
  String get scrollToBottomLabel => 'Abajo';

  @override
  String get newChatTooltip => 'Nuevo chat';

  @override
  String get chatHistoryTitle => 'Historial de chats';

  @override
  String get moreTooltip => 'Más';

  @override
  String get copyFullChatTooltip => 'Copiar chat completo y logs';

  @override
  String get mcpServersLabel => 'Servidores MCP';

  @override
  String get apiProvidersLabel => 'Proveedores API';

  @override
  String get clearChatTooltip => 'Limpiar chat';

  @override
  String get collapseTooltip => 'Contraer';

  @override
  String get expandTooltip => 'Expandir';

  @override
  String get editingMessageBanner => 'Editando mensaje';

  @override
  String get hideFileFromContext => 'Ocultar archivo del contexto';

  @override
  String get describeTaskForAgentHint => 'Describe una tarea para el agente...';

  @override
  String get askAboutCodeHint => 'Pregunta sobre el código o proyecto...';

  @override
  String get attachFileTooltip => 'Adjuntar archivo';

  @override
  String get attachPhotoTooltip => 'Adjuntar foto';

  @override
  String get stopGenerationTooltip => 'Detener generación';

  @override
  String get agentModeTooltip =>
      'Modo Agent (edita archivos y ejecuta comandos)';

  @override
  String get askModeTooltip => 'Modo Ask (solo respuestas sin editar archivos)';

  @override
  String get connectApiLabel => 'Conectar API';

  @override
  String get tokenUsageAndLimitsTooltip => 'Uso de tokens y límites';

  @override
  String get tokenTelemetryTitle => 'Telemetría de tokens y límites';

  @override
  String get refreshOpenRouterLimits => 'Actualizar límites de OpenRouter';

  @override
  String get promptTokensLabel => 'Tokens de entrada (Prompt)';

  @override
  String get completionTokensLabel => 'Tokens de salida (Completion)';

  @override
  String get totalSessionTokensLabel => 'Total de sesión';

  @override
  String get sessionCostLabel => 'Costo de sesión';

  @override
  String spentTotalAndToday(String total, String daily) {
    return 'Gastado total: \$$total • Hoy: \$$daily';
  }

  @override
  String remainingLimitLabel(String remaining) {
    return 'Límite restante: \$$remaining';
  }

  @override
  String freeRequestsTodayLabel(int remaining, int limit) {
    return 'Solicitudes gratis hoy: $remaining / $limit';
  }

  @override
  String get selectModelTitle => 'Seleccionar modelo';

  @override
  String get refreshModelsTooltip => 'Actualizar lista de modelos';

  @override
  String allModelsCount(int count) {
    return 'Todos ($count)';
  }

  @override
  String freeModelsCount(int count) {
    return 'Gratis ($count)';
  }

  @override
  String get configureApiButton => 'Configurar API';

  @override
  String get undoAction => 'Deshacer';

  @override
  String get acceptAction => 'Aceptar';

  @override
  String get undoFileTooltip => 'Deshacer archivo';

  @override
  String get acceptFileTooltip => 'Aceptar archivo';

  @override
  String get connectAiProviderTitle => 'Conecta un proveedor de IA';

  @override
  String get connectAiProviderDesc =>
      'Añade una clave API de OpenRouter, Gemini, OpenAI, Anthropic o servidor local compatible con OpenAI para usar Roxum AI.';

  @override
  String get configureApiOpenRouterBtn => 'Configurar API / OpenRouter';

  @override
  String get roxumAgentEmptyDesc =>
      'Lee archivos, edita código con vista previa diff, revisa diagnósticos y ejecuta comandos.';

  @override
  String get roxumAskEmptyDesc =>
      'Responde preguntas sobre código y arquitectura sin modificar archivos.';

  @override
  String get copyAction => 'Copiar';

  @override
  String get editAction => 'Editar';

  @override
  String get retryAction => 'Reintentar';

  @override
  String appliedToFile(String fileName) {
    return 'Aplicado en $fileName';
  }

  @override
  String get continueExecutionPrompt =>
      'Continúa ejecutando la tarea desde donde te detuviste y termínala.';

  @override
  String get continueExecutionBtn => 'Continuar ejecución';

  @override
  String get retryResponseTooltip => 'Reintentar respuesta';

  @override
  String get copyResponseTooltip => 'Copiar respuesta';

  @override
  String get responseCopied => 'Respuesta copiada';

  @override
  String get editAndSendAction => 'Editar y enviar';

  @override
  String get retryRequestAction => 'Reintentar solicitud';

  @override
  String get roxumToolsAndKernelTitle => 'Herramientas y Kernel de Roxum Agent';

  @override
  String get rootAccessNotFoundWarning =>
      'Acceso Root (su) no detectado, pero el modo Kernel propio está activado.';

  @override
  String get customKernelRootTitle =>
      'Kernel propio (Root — sin descargar Ubuntu)';

  @override
  String get customKernelActiveDesc =>
      'Activo: comandos y terminal se ejecutan directamente en el kernel (Root/su)';

  @override
  String get customKernelDisabledDesc =>
      'Desactivado: usando sandbox Ubuntu 24.04 (PRoot)';

  @override
  String get coreIdeToolsHeader => 'HERRAMIENTAS PRINCIPALES DEL IDE';

  @override
  String get extraToolsHeader => 'HERRAMIENTAS ADICIONALES';

  @override
  String messagesCountSubtitle(int count) {
    return '$count mensajes';
  }

  @override
  String get deleteChatTooltip => 'Eliminar chat';

  @override
  String get providersAndApiTitle => 'Proveedores y API';

  @override
  String get checkLimitsBtn => 'Comprobar límites';

  @override
  String keyLabel(String label) {
    return 'Clave: $label';
  }

  @override
  String get localAiCustomOpenAiTitle => 'IA Local / Custom OpenAI';

  @override
  String get serverUrlHintLabel =>
      'URL del servidor (ej. http://10.61.156.225:8080/v1)';

  @override
  String get bearerTokenLabel => 'Bearer Token / API Key (si es necesario)';

  @override
  String get autoFindModelsBtn => 'Detectar modelos automáticamente';

  @override
  String get otherCloudProvidersTitle => 'Otros proveedores en la nube';

  @override
  String get noChangedFilesToAnalyze =>
      'No hay archivos modificados para analizar';

  @override
  String get tokenRemoteBtn => 'Token / Remoto';

  @override
  String get runningGitOperation => 'Ejecutando operación Git...';

  @override
  String get connectGithubBtn => 'Conectar GitHub';

  @override
  String get gitAndVersionControlTitle => 'GIT Y CONTROL DE VERSIONES';

  @override
  String get createNewBranchTooltip => 'Crear nueva rama';

  @override
  String get openCommitGraphTooltip => 'Abrir grafo de commits y ramas';

  @override
  String get refreshGitStatusTooltip => 'Actualizar estado Git';

  @override
  String get moreGitCommandsTooltip => 'Más comandos Git';

  @override
  String get stashChangesAction => 'Guardar en Stash';

  @override
  String get downloadFromGithubAction => 'Descargar de GitHub';

  @override
  String get gitSettingsTokenAction => 'Ajustes Git / Token';

  @override
  String get gitCheatsheetAction => 'Guía rápida de Git';

  @override
  String get syncActionTooltip => 'Pull + Push en una acción';

  @override
  String get fetchActionTooltip =>
      'Comprobar actualizaciones remotas (git fetch)';

  @override
  String get pullActionTooltip =>
      'Descargar cambios (mantener pulsado — Pull --rebase)';

  @override
  String get pushActionTooltip =>
      'Enviar commits (mantener pulsado — Force Push)';

  @override
  String get gitTabChanges => 'Cambios';

  @override
  String get gitTabHistory => 'Historial';

  @override
  String get gitTabBranches => 'Ramas';

  @override
  String get gitTabReleases => 'Versiones';

  @override
  String commitMsgStagedHint(int count) {
    return 'Mensaje de commit ($count preparados)...';
  }

  @override
  String get commitMsgAutoHint =>
      'Mensaje de commit (o dejar para auto-descripción)...';

  @override
  String get generateCommitMsgTooltip =>
      'Generar mensaje de commit según los cambios';

  @override
  String commitStagedBtn(int count) {
    return 'Confirmar ($count)';
  }

  @override
  String commitAllBtn(int count) {
    return 'Commit todo ($count)';
  }

  @override
  String get commitAndPushBtn => 'Comprometerse + Empujar';

  @override
  String get filterChangedFilesHint => 'Filtrar archivos modificados...';

  @override
  String mergeConflictsHeader(int count) {
    return 'CONFLICTOS DE FUSIÓN ($count)';
  }

  @override
  String get markResolvedTooltip => 'Marcar resuelto (git add)';

  @override
  String stagedHeader(int count) {
    return 'PREPARADOS ($count)';
  }

  @override
  String get unstageAllBtn => 'Quitar todo';

  @override
  String get stagedEmptyHint =>
      'El índice está vacío — pulsa «+» abajo o «Commit todo».';

  @override
  String get openFileInEditorTooltip => 'Abrir archivo en el editor';

  @override
  String get unstageTooltip => 'Quitar del índice (Unstage)';

  @override
  String workingChangesHeader(int count) {
    return 'CAMBIOS ($count)';
  }

  @override
  String get discardAllTooltip => 'Descartar todos los cambios';

  @override
  String get stageAllBtn => 'Preparar todo';

  @override
  String get addToGitignoreTooltip => 'Añadir a .gitignore';

  @override
  String get discardFileTooltip => 'Descartar cambios del archivo';

  @override
  String get stageFileTooltip => 'Añadir al índice (Stage)';

  @override
  String showing150OfFiles(int count) {
    return 'Mostrando 150 de $count archivos. Añade build/ y .dart_tool/ a .gitignore';
  }

  @override
  String get workingTreeCleanTitle => 'Árbol de trabajo limpio';

  @override
  String noUncommittedChangesOnBranch(String branch) {
    return 'No hay cambios sin commit en la rama «$branch».';
  }

  @override
  String pushCommitsCount(int count) {
    return 'Enviar $count commit(s)';
  }

  @override
  String pullCommitsCount(int count) {
    return 'Descargar $count commit(s)';
  }

  @override
  String popStashCount(int count) {
    return 'Aplicar Stash ($count)';
  }

  @override
  String get newBranchBtn => 'Nueva rama';

  @override
  String get viewDiffAction => 'Ver cambios (Diff)';

  @override
  String get openInCodeEditorAction => 'Abrir en editor de código';

  @override
  String get discardChangesAction => 'Descartar cambios';

  @override
  String get resetFileToLastCommitSubtitle =>
      'Restaurar archivo al último commit';

  @override
  String get copyRelativePathAction => 'Copiar ruta relativa';

  @override
  String pathCopiedValue(String path) {
    return 'Ruta copiada: $path';
  }

  @override
  String get searchCommitsHint => 'Buscar commits, SHA, autor, etiquetas...';

  @override
  String get graphBtnLabel => 'Grafo';

  @override
  String get commitsNotFound => 'No se encontraron commits';

  @override
  String get copyFullShaTooltip => 'Copiar SHA completo';

  @override
  String get shaCopiedToClipboard => 'SHA copiado al portapapeles';

  @override
  String get revertActionLabel => 'Revertir (Revert)';

  @override
  String get branchFromHereLabel => 'Rama desde aquí';

  @override
  String get tagCommitLabel => 'Etiquetar commit';

  @override
  String get resetToCommitLabel => 'Reset al commit...';

  @override
  String affectedFilesHeader(int count) {
    return 'ARCHIVOS AFECTADOS ($count)';
  }

  @override
  String get fullCommitDiffHeader => 'DIFF COMPLETO DEL COMMIT';

  @override
  String get loadingDiffEllipsis => 'Cargando diff...';

  @override
  String get searchBranchesHint => 'Buscar ramas...';

  @override
  String get newShortBtn => 'Nueva';

  @override
  String get remoteRepoNotConnected => 'Repositorio remoto no conectado';

  @override
  String get renameCurrentBranchTooltip => 'Renombrar rama actual';

  @override
  String pushCountBtn(int count) {
    return 'Enviar ($count)';
  }

  @override
  String get pushBranchBtn => 'Enviar rama';

  @override
  String get branchTreeBtn => 'Árbol de ramas';

  @override
  String localBranchesHeader(int count) {
    return 'RAMAS LOCALES ($count)';
  }

  @override
  String get branchesNotFound => 'No se encontraron ramas';

  @override
  String get currentBranchHeadSubtitle => 'Rama actual (HEAD)';

  @override
  String get tapToSwitchSubtitle => 'Toca para cambiar';

  @override
  String get switchBranchBtn => 'Cambiar';

  @override
  String mergeIntoCurrentTooltip(String branch, String current) {
    return 'Fusionar $branch en la rama actual ($current)';
  }

  @override
  String deleteBranchTooltip(String branch) {
    return 'Eliminar rama $branch';
  }

  @override
  String remoteBranchesHeader(int count) {
    return 'RAMAS REMOTAS ($count)';
  }

  @override
  String stashStorageHeader(int count) {
    return 'ALijo ($count)';
  }

  @override
  String get stashEmptyDesc =>
      'El Stash está vacío. Permite guardar cambios temporalmente antes de cambiar de rama.';

  @override
  String onBranchLabel(String branch) {
    return 'en $branch';
  }

  @override
  String get remoteOriginTitle => 'Repositorio remoto (Origin)';

  @override
  String get changeActionBtn => 'Cambiar';

  @override
  String get remoteOriginNotSet =>
      'Origin remoto no definido. Pulsa «Cambiar» para conectar GitHub.';

  @override
  String authorLabel(String name, String email) {
    return 'Autor: $name <$email>';
  }

  @override
  String githubConnectedUser(String user) {
    return 'GitHub conectado$user';
  }

  @override
  String get githubTokenNotConnected => 'Token de GitHub no conectado';

  @override
  String get signInBtn => 'Iniciar sesión';

  @override
  String get releaseAndCloudBuildTitle =>
      'Versión y compilación APK en la nube';

  @override
  String get releaseAndCloudBuildDesc =>
      'Crea una etiqueta semántica (vX.Y.Z) y hace push a GitHub para iniciar GitHub Actions.';

  @override
  String get releaseAndApkBtn => 'Publicar versión + APK';

  @override
  String get addTagBtn => '+ Etiqueta';

  @override
  String versionTagsHeader(int count) {
    return 'ETIQUETAS DE VERSIÓN ($count)';
  }

  @override
  String get noTagsCreatedYet => 'Aún no hay etiquetas';

  @override
  String deleteTagTooltip(String tag) {
    return 'Eliminar etiqueta $tag';
  }

  @override
  String get switchAndMergeBranchesTitle => 'Cambiar y fusionar ramas';

  @override
  String get createBranchBtn => 'Crear rama';

  @override
  String get mergeIntoCurrentBtn => 'Merge a la actual';

  @override
  String newBranchFromRefTitle(String ref) {
    return 'Nueva rama desde $ref';
  }

  @override
  String get createNewBranchTitle => 'Crear nueva rama';

  @override
  String get branchNameExampleHint => 'Ej.: feat/new-ui o fix/auth';

  @override
  String get createAndSwitchBtn => 'Crear y cambiar';

  @override
  String get renameBranchTitle => 'Renombrar rama';

  @override
  String get renameBtn => 'Renombrar';

  @override
  String deleteBranchQuestion(String branch) {
    return '¿Eliminar rama $branch?';
  }

  @override
  String get localBranchWillBeDeleted => 'La rama local será eliminada.';

  @override
  String get deleteBtn => 'Eliminar';

  @override
  String resetToCommitTitle(String hash) {
    return 'Reset al commit $hash';
  }

  @override
  String get resetSoftSubtitle =>
      'Mover HEAD manteniendo los cambios en Staged';

  @override
  String get resetMixedSubtitle =>
      'Mover HEAD manteniendo archivos modificados en el área de trabajo';

  @override
  String get resetHardSubtitle =>
      'Restablecer completamente el código (¡se perderán cambios no guardados!)';

  @override
  String get stashChangesDialogTitle => 'Guardar cambios en Stash';

  @override
  String get stashDescOptionalHint => 'Descripción de Stash (opcional)...';

  @override
  String get toStashBtn => 'A Stash';

  @override
  String get noDiffData => 'Sin datos diff';

  @override
  String get gitAndGithubSettingsTitle => 'Ajustes de Git y GitHub';

  @override
  String get createOnGithubTab => 'Crear en GitHub';

  @override
  String get existingUrlTab => 'URL existente';

  @override
  String get githubPatLabel => 'Token personal de GitHub (PAT):';

  @override
  String get githubPatDesc =>
      'Necesario para subir código y crear repositorios (permisos repo y workflow).';

  @override
  String get pasteFromClipboardTooltip => 'Pegar del portapapeles';

  @override
  String tokenValidMsg(String login) {
    return '✓ Token válido (@$login)';
  }

  @override
  String get tokenCheckWarning => '⚠ Error al verificar el token';

  @override
  String get checkTokenBtn => 'Verificar token';

  @override
  String get newGithubRepoNameLabel =>
      'Nombre del nuevo repositorio en GitHub:';

  @override
  String get repoDescOptionalLabel => 'Descripción del repositorio (opcional):';

  @override
  String get shortProjectDescHint => 'Breve descripción del proyecto...';

  @override
  String get repoPrivacyLabel => 'Privacidad del repositorio:';

  @override
  String get privateRepoLabel => 'Privado';

  @override
  String get privateRepoDesc => 'Oculto para todos. Solo tú ves el código.';

  @override
  String get publicRepoLabel => 'Público';

  @override
  String get publicRepoDesc => 'Abierto para todos en internet.';

  @override
  String get remoteUrlOriginLabel => 'Repositorio remoto (Remote URL origin):';

  @override
  String get remoteUrlHint => 'https://github.com/usuario/repositorio.git';

  @override
  String get commitAuthorNameLabel => 'Nombre del autor (user.name):';

  @override
  String get commitAuthorEmailLabel => 'Email del autor (user.email):';

  @override
  String get enterValidPatForRepo =>
      'Introduce y verifica un token PAT de GitHub para crear un repositorio';

  @override
  String get enterRepoNameError => 'Introduce el nombre del repositorio';

  @override
  String repoCreatedAndPushed(String name, String visibility) {
    return '✓ ¡Repositorio «$name» ($visibility) creado y subido a GitHub!';
  }

  @override
  String get failedToCreateGithubRepo =>
      'No se pudo crear el repositorio en GitHub';

  @override
  String get creatingEllipsis => 'Creando...';

  @override
  String createAndPushBtn(String visibility) {
    return 'Crear y Push ($visibility)';
  }

  @override
  String get saveBtn => 'Guardar';

  @override
  String get saveAndPushBtn => 'Guardar y Push';

  @override
  String get forcePushQuestion => '¿Ejecutar Force Push?';

  @override
  String get forcePushDesc =>
      'Ejecutará git push --force-with-lease de forma segura (útil tras Amend o Reset).';

  @override
  String get discardFileQuestion => '¿Descartar cambios del archivo?';

  @override
  String discardFileDesc(String file) {
    return 'Todos los cambios no guardados en «$file» volverán al último commit.';
  }

  @override
  String get discardBtn => 'Descartar';

  @override
  String get discardAllQuestion => '¿Descartar TODOS los cambios?';

  @override
  String get discardAllDesc =>
      'Se ejecutará git reset --hard HEAD && git clean -fd. Se borrarán los cambios sin commit.';

  @override
  String get discardAllBtn => 'Descartar todo';

  @override
  String get createVersionTagTitle => 'Crear etiqueta de versión';

  @override
  String get tagNameExampleLabel => 'Nombre de etiqueta (ej. v1.0.1)';

  @override
  String get descriptionLabel => 'Descripción';

  @override
  String get pushTagToGithubLabel =>
      'Subir etiqueta a GitHub (git push --tags)';

  @override
  String get createTagBtn => 'Crear etiqueta';

  @override
  String get releaseAndBuildModalTitle =>
      'Publicar versión y compilar APK en GitHub Actions';

  @override
  String get releaseTagLabel => 'Etiqueta de versión (vX.Y.Z)';

  @override
  String get releaseNotesLabel => 'Notas de la versión';

  @override
  String get pushingToGithubEllipsis => 'Subiendo a GitHub...';

  @override
  String get commitTagAndBuildBtn => 'Commit, etiquetar e iniciar compilación';

  @override
  String get gitGuideModalTitle => 'Cómo funciona Git en Quantum IDE';

  @override
  String get gitGuideModalBody =>
      '1. Árbol de trabajo → Índice (Staged):\n   • Archivos modificados (M) y nuevos (U) aparecen en «Cambios».\n   • Toca un archivo para ver Diff o «+» para prepararlo.\n\n2. Commit y Conventional Commits:\n   • Elige un prefijo (feat:, fix:, refactor:) o pulsa «✨ AI».\n   • «Amend» modifica el último commit sin crear uno nuevo.\n\n3. Historial y grafo:\n   • Toca un commit para ver el parche, Cherry-pick, Revert o Reset.\n\n4. Ramas y Stash:\n   • Cambia ramas locales/remotas, haz Merge y gestiona Stash en «Ramas».';

  @override
  String get gitRepoNotInitialized => 'Repositorio Git no inicializado';

  @override
  String get gitRepoNotInitializedDesc =>
      'Inicializa Git en este proyecto para rastrear cambios, gestionar ramas y subir a GitHub.';

  @override
  String get gitInitBtn => 'Inicializar Git (git init)';

  @override
  String get selectedPathIsDirectoryError =>
      'La ruta seleccionada es un directorio. Por favor, selecciona un archivo dentro de la carpeta.';

  @override
  String get mcpCatAll => 'Todos';

  @override
  String get mcpCatReasoning => 'Razonamiento';

  @override
  String get mcpCatSearchWeb => 'Búsqueda y web';

  @override
  String get mcpCatDev => 'Desarrollo';

  @override
  String get mcpCatFiles => 'Archivos';

  @override
  String get mcpCatCloud => 'Nube';

  @override
  String get mcpDescDartFlutter =>
      'Servidor MCP oficial de Dart/Flutter: análisis de código, pruebas, pub.dev, símbolos y formateo (PRoot / Desktop).';

  @override
  String get mcpDescContext7 =>
      'Documentación actualizada y ejemplos de API para Flutter, Dart, Riverpod, JS, Python y otras bibliotecas.';

  @override
  String get mcpDescFlutterSdk =>
      'Acceso directo a la documentación y código fuente de flutter/flutter: widgets, APIs, issues.';

  @override
  String get mcpDescDartSdk =>
      'Documentación y código fuente de dart-lang/sdk: lenguaje Dart, bibliotecas principales y analizador.';

  @override
  String get mcpDescFlutterPackages =>
      'Paquetes oficiales de flutter/packages: go_router, webview, camera, path_provider, etc.';

  @override
  String get mcpDescRiverpod =>
      'Documentación y código fuente de Riverpod — gestión de estado para Flutter.';

  @override
  String get mcpDescSeqThinking =>
      'Servidor local para razonamiento lógico paso a paso, descomposición y planificación de tareas complejas.';

  @override
  String get mcpDescMemoryGraph =>
      'Grafo de conocimiento para guardar hechos, entidades y decisiones arquitectónicas entre sesiones.';

  @override
  String get mcpDescExa =>
      'Búsqueda neuronal en vivo en la web, documentación y ejemplos de código sin configuración local.';

  @override
  String get mcpDescDeepWiki =>
      'Explora la arquitectura, módulos y documentación de cualquier repositorio público de GitHub.';

  @override
  String get mcpNameGitMcpAny => 'GitMCP: cualquier repositorio';

  @override
  String get mcpDescGitMcpAny =>
      'Acceso dinámico a la documentación y código fuente de cualquier repositorio de GitHub bajo demanda.';

  @override
  String get mcpNameGithubToken => 'MCP de GitHub (token)';

  @override
  String get mcpDescGithubToken =>
      'Trabaja con PRs, issues, ramas y búsqueda de código en GitHub (requiere GITHUB_PERSONAL_ACCESS_TOKEN).';

  @override
  String get mcpDescFilesystem =>
      'Acceso MCP local estándar a archivos de proyecto en /root/projects.';

  @override
  String get mcpDescFirebase =>
      'Gestiona Firestore, Authentication, Remote Config, Hosting y Crashlytics vía Firebase CLI.';

  @override
  String get mcpNameStitchUi => 'Stitch UI MCP (Clave API)';

  @override
  String get mcpDescStitchUi =>
      'Genera pantallas UI modernas y diseños con Google Stitch (requiere X-Goog-Api-Key).';

  @override
  String get mcpDescMsLearn =>
      'Documentación oficial de Microsoft: Azure, .NET, TypeScript, Windows y herramientas de desarrollo.';

  @override
  String get mcpDescCloudflare =>
      'Documentación de Cloudflare Workers, Pages, R2 y D1 para desplegar apps web y APIs.';

  @override
  String get mcpDartBuiltInPkg => 'dart mcp-server (integrado en Flutter SDK)';

  @override
  String mcpCheckComponentsFailed(String error) {
    return 'No se pudieron comprobar los componentes: $error';
  }

  @override
  String get mcpInstallingStack =>
      'Instalando pila MCP vía npm (puede tardar 1-2 min)…';

  @override
  String get mcpStackInstalled => 'Pila MCP instalada correctamente ✓';

  @override
  String mcpInstallErrorCode(int code, String output) {
    return 'Error de instalación (código $code): $output';
  }

  @override
  String mcpInstallError(String error) {
    return 'Error de instalación: $error';
  }

  @override
  String mcpInstallingSingle(String name) {
    return 'Instalando $name…';
  }

  @override
  String mcpSingleInstalled(String name) {
    return '$name instalado ✓';
  }

  @override
  String mcpSingleInstallErrorCode(String name, int code, String output) {
    return 'Error al instalar $name (código $code): $output';
  }

  @override
  String mcpSingleInstallError(String name, String error) {
    return 'Error al instalar $name: $error';
  }

  @override
  String mcpKeyForTitle(String name) {
    return 'Clave para $name';
  }

  @override
  String mcpSpecifyEnvVar(String key) {
    return 'Especifica la variable de entorno $key:';
  }

  @override
  String mcpSpecifyHttpHeader(String key) {
    return 'Especifica la cabecera HTTP $key:';
  }

  @override
  String get mcpConnectBtn => 'Conectar';

  @override
  String get mcpAddCustomServerTitle => 'Añadir servidor MCP personalizado';

  @override
  String get mcpServerNameLabel => 'Nombre del servidor';

  @override
  String get mcpStdioCommandLabel =>
      'Comando (ej. dart mcp-server o npx -y ...)';

  @override
  String get mcpHttpUrlLabel => 'URL (HTTP/SSE transmitible)';

  @override
  String get mcpEnvVarsLabel => 'Variables de entorno (KEY=VALUE, opcional)';

  @override
  String get mcpAuthHeadersLabel =>
      'Cabeceras de autenticación (Header: Value, opcional)';

  @override
  String get mcpAddAndConnectBtn => 'Añadir y conectar';

  @override
  String get mcpCatalogAndServersTitle => 'Catálogo y servidores MCP';

  @override
  String mcpActiveToolsSummary(int connected, int tools) {
    return '$connected activos • $tools herram.';
  }

  @override
  String get mcpNotConnectedBadge => 'No conectado';

  @override
  String get mcpEcosystemSubtitle =>
      'Gestiona el ecosistema Model Context Protocol: catálogo de servidores para Flutter y desarrollo, componentes locales y conexiones propias.';

  @override
  String get mcpServersTab => 'Servidores MCP';

  @override
  String get mcpComponentsTab => 'Componentes';

  @override
  String get mcpSearchHint =>
      'Buscar servidores MCP (nombre, etiquetas, descripción)…';

  @override
  String get mcpAddCustomCardTitle => '+ Añadir servidor MCP personalizado';

  @override
  String get mcpAddCustomCardSubtitle =>
      'Conecta cualquier script local (Dart / Node.js / Python) o servidor remoto HTTP / SSE.';

  @override
  String get mcpCustomServersHeader => 'SERVIDORES PERSONALIZADOS';

  @override
  String get mcpStatusDisconnected => 'Desconectado';

  @override
  String mcpStatusConnectedTools(int count) {
    return 'Activado • $count herram.';
  }

  @override
  String get mcpStatusConnecting => 'Conectando…';

  @override
  String get mcpStatusError => 'Error';

  @override
  String get mcpStatusEnabled => 'Activado';

  @override
  String get mcpReconnectTooltip => 'Reconectar';

  @override
  String get mcpInstallAllBtn => 'Instalar toda la pila MCP en 1 clic';

  @override
  String get mcpRefreshStatusBtn => 'Actualizar estado';

  @override
  String get mcpCheckingStatus => 'Comprobando…';

  @override
  String get mcpInstalledStatus => 'Instalado';

  @override
  String get mcpMissingStatus => 'Falta';

  @override
  String get mcpReadyBtn => 'Listo';

  @override
  String get mcpInstallBtn => 'Instalar';

  @override
  String get roxumThinking => 'Pensando...';

  @override
  String roxumThoughtFor(String duration) {
    return 'Pensó durante $duration';
  }

  @override
  String get roxumThought => 'Pensamiento';

  @override
  String roxumGroupAnalyzed(int count) {
    return '$count archivos analizados';
  }

  @override
  String roxumGroupSearched(int count) {
    return '$count búsquedas realizadas';
  }

  @override
  String roxumGroupExplored(int count) {
    return '$count rutas exploradas';
  }

  @override
  String roxumCompletedSteps(int total) {
    return '$total pasos completados';
  }

  @override
  String roxumCompletedStepsFailed(int total, int failed) {
    return '$total pasos completados · $failed con error';
  }

  @override
  String get roxumOutputTruncated => '[… truncado …]';

  @override
  String get roxumRunningEllipsis => 'ejecutando…';

  @override
  String get roxumVerbAnalyzed => 'Analizado';

  @override
  String get roxumVerbCreated => 'Creado';

  @override
  String get roxumVerbEdited => 'Editado';

  @override
  String get roxumVerbSearched => 'Buscado';

  @override
  String get roxumVerbExplored => 'Explorado';

  @override
  String get roxumVerbCheckedDiagnostics => 'Diagnóstico verificado';

  @override
  String get roxumVerbCheckedEnvironment => 'Entorno verificado';

  @override
  String get roxumVerbInstalled => 'Instalado';

  @override
  String get roxumVerbRan => 'Ejecutado';

  @override
  String get roxumVerbExecuted => 'Completado';

  @override
  String get roxumFileUpdatedNoDiff =>
      'Archivo actualizado sin diferencias de texto';

  @override
  String get roxumNewFileCreated => 'Nuevo archivo creado';

  @override
  String roxumShowMoreLines(int count) {
    return 'Mostrar $count líneas más';
  }

  @override
  String get roxumCollapse => 'Contraer';

  @override
  String get roxumCopiedCheck => 'Copiado ✓';

  @override
  String cpuLoadWithBuild(String total, String build, String ide) {
    return 'CPU $total% · compilación $build% · IDE $ide%';
  }

  @override
  String cpuLoadIdle(String total, String ide) {
    return 'CPU $total% · IDE $ide%';
  }

  @override
  String buildCoresAndRam(String cores, int totalCores, String ram) {
    return 'Compilación usando $cores de $totalCores núcleos · RAM $ram';
  }

  @override
  String get requiredComponentsTitle => 'Componentes necesarios';

  @override
  String projectNameTypeLabel(String name, String type) {
    return 'Proyecto: $name ($type)';
  }

  @override
  String missingComponentsDesc(int count) {
    return 'Faltan componentes para el funcionamiento completo y la compilación de este proyecto ($count):';
  }

  @override
  String get notInstalledLabel => 'No instalado';

  @override
  String get installAllOneClick => 'Instalar todo en 1 clic';

  @override
  String installingComponentsTerminal(int count) {
    return 'Instalación de componentes iniciada en la terminal ($count)';
  }

  @override
  String get laterAction => 'Más tarde';

  @override
  String get allSettingsCategory => 'Todos los ajustes';

  @override
  String get terminalAndBuildCategory => 'Terminal y Compilación';

  @override
  String get editorSyntaxThemeTitle => 'Tema de sintaxis del editor';

  @override
  String get formatOnSaveTitle => 'Formatear al guardar';

  @override
  String get formatOnSaveSubtitle =>
      'Formatear código automáticamente con LSP al guardar un archivo';

  @override
  String get keyboardSoundTitle => 'Sonido de teclado (Switches ASMR)';

  @override
  String get keyboardSoundSubtitle =>
      'Elige switches mecánicos (Cherry Blue, Holy Panda) y respuesta';

  @override
  String get terminalApkSdkHeader => 'Terminal, Compilación APK y SDK';

  @override
  String get customizeUiVirtualKeysTitle =>
      'Personalizar UI y teclas virtuales';

  @override
  String get customizeUiVirtualKeysSubtitle =>
      'Configurar altura de botones, fuente, orden y pestañas';

  @override
  String get terminalFontFamilyTitle => 'Fuente de la terminal';

  @override
  String get deviceScreenSimulatorTitle => 'Simulador de pantallas';

  @override
  String get deviceScreenSimulatorSubtitle =>
      'Previsualizar UI en tamaños de teléfono y tableta';

  @override
  String get aiAgentApiKeysHeader => 'Agente IA y claves API';

  @override
  String get apiKeyNotSet => 'No configurado';

  @override
  String get apiKeyNotSetAllModels =>
      'No configurado (acceso a todos los modelos)';

  @override
  String get freeBackgroundRamTitle =>
      'Liberar RAM en segundo plano (Gradle / LSP)';

  @override
  String freeBackgroundRamSubtitle(
    String appRam,
    String freeGb,
    String totalGb,
  ) {
    return 'Quantum IDE usa $appRam • Libre en dispositivo: $freeGb de $totalGb GB';
  }

  @override
  String get freeRamBadge => 'LIBERAR';

  @override
  String get backgroundDaemonsStoppedMsg =>
      'Demonios de Gradle/Kotlin detenidos, memoria liberada';

  @override
  String get networkInspectorSubtitle =>
      'Inspeccionar peticiones HTTP/REST y exportar cURL';

  @override
  String get systemLogsTitle => 'Registros del sistema (Talker)';

  @override
  String get systemLogsSubtitle =>
      'Diagnóstico del IDE y registros de ejecución';

  @override
  String get stackWebSummary => 'Preinstalado: Node.js, npm, Git';

  @override
  String get stackPythonSummary => 'Python 3 preinstalado; instala: pip, venv';

  @override
  String get stackAndroidSummary =>
      'JDK 17 y Flutter preinstalados; instala si es necesario';

  @override
  String get stackJava21Summary => 'Instala: openjdk-21-jdk-headless';

  @override
  String get stackCppSummary =>
      'Clang/CMake preinstalado; instala: gcc, g++, make, gdb';

  @override
  String get stackGoSummary => 'Instala: golang-go';

  @override
  String get stackRustSummary => 'Instala: rustc, cargo';

  @override
  String get stackPhpSummary => 'Instala: php-cli, composer';

  @override
  String get enablingNativeRootLog =>
      'Activando ejecución directa en el kernel del dispositivo (Modo Root)...';

  @override
  String get nativeRootReadyLog =>
      '✓ Entorno de kernel nativo listo sin descargar Ubuntu.';

  @override
  String get linuxEnvUpdateAvailable =>
      'Actualización del entorno Linux disponible';

  @override
  String get ubuntu2404UpdateSubtitle =>
      'Nueva imagen Ubuntu 24.04 LTS + Flutter 3.50.0';

  @override
  String currentEnvSummary(String os, String glibc, String flutter) {
    return 'Entorno actual: $os · GLIBC $glibc · Flutter $flutter';
  }

  @override
  String get glibcUpgradeNote =>
      '• GLIBC 2.31 → GLIBC 2.39 (requerido para Dart 3.14 / Flutter 3.50+)';

  @override
  String get includedToolsNote =>
      '• Incluye: Git, Node.js, Python 3, Clang/CMake, JDK 17, Flutter 3.50';

  @override
  String get projectsPreservedNote =>
      'Tus proyectos (/root/projects), .ssh, .gitconfig, .gemini y ajustes se conservarán automáticamente.';

  @override
  String get updateToUbuntu2404Btn => 'Actualizar a Ubuntu 24.04';

  @override
  String get nativeRootModeStatus =>
      'Modo: Ejecución directa en el kernel del dispositivo (Root / Sin Ubuntu)';

  @override
  String get executionModeHeader => 'Modo de ejecución';

  @override
  String get ubuntuProotSubtitle => 'Descargar contenedor Ubuntu (sin Root)';

  @override
  String get nativeKernelRootTitle => 'Kernel propio (Root)';

  @override
  String get nativeKernelRootActive =>
      '✓ Root activo: ejecutar sin descargar Ubuntu';

  @override
  String get nativeKernelRootSubtitle =>
      'Directamente en el kernel del dispositivo sin descargar Ubuntu';

  @override
  String get preinstalledStacksNote =>
      'Ya incluido en la imagen: Git, Node.js, Python 3, Clang/CMake, JDK 17 y Flutter. Selecciona qué más instalar (lo ya instalado se omitirá):';

  @override
  String get launchOnNativeKernelBtn =>
      'Iniciar en kernel del dispositivo (Sin Ubuntu)';

  @override
  String get inImageBadge => 'Incluido';

  @override
  String get sdExportError => 'Error al exportar a la tarjeta SD';

  @override
  String sdProjectUpdated(String name, int files, String apkPart, String dest) {
    return 'Proyecto \"$name\" actualizado en SD: $files archivos$apkPart ($dest)';
  }

  @override
  String sdAllUpdated(int projects, int files, String apkPart, String dest) {
    return 'Actualizado en SD: $projects proyectos, $files archivos$apkPart ($dest)';
  }

  @override
  String projectOpenedPath(String path) {
    return 'Proyecto abierto: $path';
  }

  @override
  String get gitAndGithubTooltip => 'Git y GitHub (Clonar / Repositorios)';

  @override
  String get gitAndGithubLabel => 'Git y GitHub';

  @override
  String get packagesAndSdkLabel => 'Paquetes y SDK';

  @override
  String get devToolsTooltip =>
      'Herramientas de desarrollo (SQLite, SFTP, Servidores, DevTools)';

  @override
  String get devToolsTitle => 'Herramientas de desarrollo';

  @override
  String get updateOnSdTooltip => 'Actualizar en SD';

  @override
  String openFolderInManagerWithPath(String path) {
    return 'Abrir carpeta en el gestor de archivos ($path)';
  }

  @override
  String get openFolderInManagerTooltip =>
      'Abrir carpeta en el gestor de archivos';

  @override
  String get showInFileManagerLabel => 'Mostrar en el gestor de archivos';

  @override
  String get checkingUpdatesMsg => 'Buscando actualizaciones de QuantumIDE...';

  @override
  String upToDateVersionMsg(String version) {
    return 'QuantumIDE v$version • Versión actualizada';
  }

  @override
  String get updateAvailableTitle => 'Actualización disponible';

  @override
  String currentVersionOneClick(String version) {
    return 'Versión actual: v$version • Actualización en 1 clic';
  }

  @override
  String get hideTooltip => 'Ocultar';

  @override
  String get downloadingEllipsis => 'Descargando...';

  @override
  String get updateAppBtn => 'Actualizar app';

  @override
  String get detailsBtn => 'Detalles';

  @override
  String get recommendedComponentsTitle => 'Componentes recomendados';

  @override
  String get recommendedComponentsSubtitle =>
      'Vulkan 3D, Box64 y Compilación APK';

  @override
  String get recommendedComponentsDesc =>
      'Para máxima velocidad, aceleración 3D Vulkan, emulación x86_64 y compilaciones APK estables, se recomienda instalar estos paquetes:';

  @override
  String get requiredBadge => 'Requerido';

  @override
  String get doNotShowOnStartup => 'No volver a mostrar al inicio';

  @override
  String get openPackageManagerBtn => 'Abrir Gestor de paquetes';

  @override
  String get recommendedEnvComponentsTitle =>
      'Componentes de entorno recomendados';

  @override
  String availableCountBadge(int count) {
    return '$count disponibles';
  }

  @override
  String get recommendedEnvComponentsDesc =>
      'Vulkan 3D, Box64, Build Environment Fix y herramientas de firma APK para Android.';

  @override
  String get configurePackagesBtn => 'Configurar paquetes';

  @override
  String get quantumIdeUpdateTitle => 'Actualización de QuantumIDE';

  @override
  String versionLabel(String version, String size) {
    return 'Versión: v$version$size';
  }

  @override
  String get whatsNewLabel => 'Novedades:';

  @override
  String get downloadAndInstallBtn => 'Descargar e instalar';

  @override
  String get filterAllProjects => 'Todos los proyectos';

  @override
  String get filterRustScripts => 'Óxido / Guiones';

  @override
  String get devToolPackagesTitle => 'Paquetes y SDK (Market)';

  @override
  String get devToolPackagesSubtitle =>
      'Instalar compiladores, bibliotecas y herramientas Linux';

  @override
  String get devToolServersTitle => 'Servidores locales';

  @override
  String get devToolServersSubtitle =>
      'Gestionar servidores web y puertos activos';

  @override
  String get devToolSqliteTitle => 'Inspector de bases de datos (SQLite)';

  @override
  String get devToolSqliteSubtitle =>
      'Explorar tablas y ejecutar consultas SQL';

  @override
  String get devToolSftpTitle => 'Acceso remoto (SFTP / SSH)';

  @override
  String get devToolSftpSubtitle =>
      'Conectar a servidores externos y transferir archivos';

  @override
  String get devToolUtilsTitle => 'Utilidades de ingeniería (DevTools)';

  @override
  String get devToolUtilsSubtitle =>
      'Formateador JSON, probador Regex, generador de hashes y colores';

  @override
  String get devToolRestTitle => 'Cliente REST API';

  @override
  String get devToolRestSubtitle =>
      'Enviar peticiones HTTP (GET/POST/PUT/DELETE) y ver respuestas';

  @override
  String get devToolNetworkTitle => 'Inspector de red (Network)';

  @override
  String get devToolNetworkSubtitle =>
      'Monitorear peticiones HTTP/API, estados, cabeceras y latencia';

  @override
  String get devToolFilesTitle => 'Explorador de archivos';

  @override
  String get devToolFilesSubtitle =>
      'Explorar directorios y acceso rápido a archivos del dispositivo';

  @override
  String get devToolsSheetSubtitle =>
      'Las utilidades adicionales están aquí para mantener el espacio de trabajo limpio.';

  @override
  String get updateProjectsOnSdTooltip => 'Actualizar proyectos en tarjeta SD';

  @override
  String get sortByNameTooltip => 'Ordenar: por nombre';

  @override
  String get sortByDateTooltip => 'Ordenar: por fecha';

  @override
  String get tplFlutterSubtitle => 'Android, iOS, Web y Desktop con Dart';

  @override
  String get tplAndroidKotlinSubtitle =>
      'App nativa de Android (Kotlin + Gradle)';

  @override
  String get tplAndroidJavaSubtitle => 'App nativa de Android (Java + Gradle)';

  @override
  String get tplNodeSubtitle => 'REST API, Express y npm';

  @override
  String get tplPythonSubtitle => 'Scripts, FastAPI, automatización e IA';

  @override
  String get tplRustSubtitle => 'Código de sistemas con Cargo / Rust';

  @override
  String get enterProjectNameError => 'Introduce un nombre de proyecto';

  @override
  String get projectTypeSection => 'TIPO DE PROYECTO';

  @override
  String get projectNameSection => 'NOMBRE DEL PROYECTO';

  @override
  String get projectLocationSection => 'CARPETA DE UBICACIÓN';

  @override
  String get chooseFolderTooltip => 'Elegir carpeta';

  @override
  String get domainOrgSection => 'DOMINIO (ORG)';

  @override
  String get targetPlatformsSection => 'PLATAFORMAS OBJETIVO';

  @override
  String get unknown => 'Desconocido';

  @override
  String errorPrefix(String message) {
    return 'Error: $message';
  }

  @override
  String get packageDescriptionFlutter =>
      'Kit de herramientas de Google para crear aplicaciones nativas con Dart y Flutter. El instalador elige una versión compatible con la imagen de Ubuntu.';

  @override
  String get packageDescriptionNodejs =>
      'Tiempo de ejecución de JavaScript y administrador de paquetes npm para herramientas, servidores y CLI modernos';

  @override
  String get packageDescriptionPython =>
      'Lenguaje de programación de propósito general (python3, pip, venv)';

  @override
  String get packageDescriptionRustArm64 =>
      'Compilador Rust, Cargo y rust-analyzer para desarrollar y compilar aplicaciones Android ARM64.';

  @override
  String get packageDescriptionBuildEssential =>
      'GCC, G++, Make y encabezados esenciales para C/C++ y compilación de complementos nativos';

  @override
  String get packageDescriptionGoLsp =>
      'Compilador de Google Go y servidor oficial de idiomas gopls para soporte completo del idioma Go';

  @override
  String get packageDescriptionAntigravityCli =>
      'CLI oficial de Google Antigravity para generación autónoma de código y orquestación de agentes.';

  @override
  String get packageDescriptionClaudeCode =>
      'Asistente CLI oficial de Anthropic: edita el proyecto y ejecuta comandos en la terminal.';

  @override
  String get packageDescriptionDeepseekHarness =>
      'Ejecutor de agente autónomo DeepSeek para refactorización, razonamiento y generación de pruebas complejas';

  @override
  String get packageDescriptionAndroidSdk =>
      'Base esencial para compilaciones de Android (Java 17, cmdline-tools, platform-tools, Android 34)';

  @override
  String get packageDescriptionAndroidSdkToolsArm64 =>
      'Paquete completo de herramientas de compilación nativas para Android ARM64 (34.0.0, 35.0.0, 35.0.1, 36.0.0), aapt2, aapt, zipalign, Aidl y ADB';

  @override
  String get packageDescriptionOpenjdk17 =>
      'Java 17 JDK estándar para compilaciones de Android/Flutter Gradle (preinstalado en la imagen de Ubuntu 24.04; se puede cambiar de forma predeterminada)';

  @override
  String get packageDescriptionOpenjdk21 =>
      'Se requiere Java 21 JDK moderno para Android Gradle Plugin 8.5+, Gradle 8.10+ y compilaciones modernas de Flutter';

  @override
  String get packageDescriptionApkSigningTools =>
      'Herramientas para firmar APK de lanzamiento, alinear archivos binarios y convertir paquetes de aplicaciones AAB en APK universal';

  @override
  String get packageDescriptionBuildFix =>
      'Corrige errores del demonio AAPT2, repara archivos binarios AAPT/zipalign, limpia indicadores de VM heredados, habilita AndroidX/Jetifier y aplica parches NDK e IPv4 para Gradle';

  @override
  String get packageDescriptionFlutterReleaseEngine =>
      'Entorno QEMU x86_64 y bibliotecas glibc para ejecutar gen_snapshot en ARM64 y compilar APK/AAB de lanzamiento.';

  @override
  String get packageDescriptionNdkR27b =>
      'Kit de desarrollo nativo de Android con ARM64 Clang/LLVM y ndk-build (predeterminado de Flutter)';

  @override
  String get packageDescriptionNdkR28b =>
      'Android NDK r28b para ARM64 con alineación de páginas de 16 KB. Necesario para complementos modernos de Flutter, como cámara y voz.';

  @override
  String get packageDescriptionMoldLinker =>
      'Vinculador de alto rendimiento (hasta 4 veces más rápido que LLD) para una compilación rápida de C/C++ en ARM';

  @override
  String get packageDescriptionDesktopBuildTools =>
      'Bibliotecas y herramientas esenciales de C++ (clang, cmake, ninja, GTK 3, libsecret) necesarias para compilar aplicaciones de Flutter Desktop';

  @override
  String get packageDescriptionPlatformAndroid36 =>
      'Android 16.0 API nivel 36 (último estable)';

  @override
  String get packageDescriptionPlatformAndroid35 => 'Android 15.0 API nivel 35';

  @override
  String get packageDescriptionPlatformAndroid34 =>
      'Android 14.0 API nivel 34 (recomendado)';

  @override
  String get packageDescriptionTypescriptLsp =>
      'Proporciona autocompletar, desplazamiento, diagnóstico y esquema de código para proyectos de JavaScript y TypeScript.';

  @override
  String get packageDescriptionHtmlCssLsp =>
      'Proporciona autocompletar, ayuda de etiquetas y validación de CSS para archivos HTML y CSS.';

  @override
  String get packageDescriptionYamlJsonLsp =>
      'Proporciona soporte de autocompletar, validación y esquema para archivos de configuración (YAML, JSON, Pubspec)';

  @override
  String get packageDescriptionMarkdownLsp =>
      'Proporciona autocompletado inteligente, seguimiento de enlaces, compatibilidad con enlaces wiki y formato para documentos Markdown.';

  @override
  String get packageDescriptionVueLsp =>
      'Proporciona autocompletar, formateo, diagnóstico y verificación de plantillas de Vue 3 (servidor de idiomas Volar)';

  @override
  String get packageDescriptionPhpLsp =>
      'Proporciona autocompletar PHP, ayuda para firmas, diagnóstico de código y formato (Intelephense)';

  @override
  String get packageDescriptionPythonLsp =>
      'Proporciona verificación de tipos, importaciones automáticas, autocompletados y diagnósticos para proyectos de Python (Pyright)';

  @override
  String get packageDescriptionClangdLsp =>
      'Proporciona autocompletado rápido, errores de compilación, definición de ir a y refactorización para C y C++.';

  @override
  String get packageDescriptionJavaLsp =>
      'Eclipse JDT Language Server para finalización, errores y análisis de código Java';

  @override
  String get packageDescriptionKotlinLsp =>
      'Kotlin Language Server para autocompletado de código, diagnóstico e información sobre el desplazamiento';

  @override
  String get packageDescriptionGit =>
      'Sistema de control de versiones distribuido';

  @override
  String get packageDescriptionGitLfs =>
      'Extensión de Git para versionar activos grandes, APK y pesos de modelos de IA';

  @override
  String get packageDescriptionGhCli =>
      'Herramienta oficial de línea de comandos para problemas de GitHub, solicitudes de extracción y clonación de repositorios';

  @override
  String get packageDescriptionRipgrep =>
      'Utilidad de búsqueda recursiva ultrarrápida para búsqueda instantánea de símbolos y texto en el espacio de trabajo';

  @override
  String get packageDescriptionBun =>
      'Tiempo de ejecución, agrupación y administrador de paquetes de JavaScript y TypeScript todo en uno increíblemente rápidos';

  @override
  String get packageDescriptionPnpm =>
      'Administrador de paquetes rápido y eficiente en espacio en disco para proyectos web modernos';

  @override
  String get packageDescriptionUv =>
      'Instalador y solucionador de paquetes Python extremadamente rápido escrito en Rust';

  @override
  String get packageDescriptionProtobufCompiler =>
      'Compilador de búferes de protocolo y encabezados para compilaciones de gRPC y serialización binaria';

  @override
  String get packageDescriptionSqliteDev =>
      'Encabezados y bibliotecas nativos (libsqlite3-dev, libssl-dev, libffi-dev) para compilaciones Drift, SQLite y FFI';

  @override
  String get packageDescriptionBox64Emulator =>
      'Permite ejecutar ejecutables de Linux x86_64 con Vulkan 1.4 completo y aceleración de hardware OpenGL en ARM64 Android';

  @override
  String get packageDescriptionVulkanGraphics =>
      'Aceleración 3D por GPU en PRoot Linux: Vulkan, controladores Turnip para Adreno y la capa Zink OpenGL.';

  @override
  String get packageDescriptionBuildClean =>
      'Limpia el proyecto con flutter clean y restablece la caché de Gradle y el estado de compilación.';

  @override
  String get packageDescriptionQuantumIdeUpdate =>
      'Actualiza Quantum IDE desde GitHub, repara dependencias y comprueba el entorno de desarrollo.';

  @override
  String get packageDescriptionGradle813 =>
      'Instala la distribución Gradle 8.13 y el contenedor de caché previo para compilaciones rápidas de APK en línea y sin conexión';

  @override
  String get packageDescriptionCmake331 =>
      'Herramienta de compilación nativa ARM64 para C++ moderno y NDK de Android';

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
  String get packageGroupAndroidPlatform => 'Plataforma del SDK de Android';

  @override
  String get packageGroupAndroidNdk => 'NDK de Android';

  @override
  String get packageGroupJavaOpenjdk => 'Java OpenJDK';

  @override
  String get packageCategoryBuildTools => 'Herramientas de compilación';

  @override
  String get packageCategoryLanguages => 'Lenguajes';

  @override
  String get packageCategoryAiTools => 'Herramientas de IA';

  @override
  String get packageCategoryIdePlugins => 'Complementos del IDE';

  @override
  String get packageCategorySdkPlatforms => 'Plataformas del SDK';

  @override
  String get packageCategorySystem => 'Sistema';

  @override
  String get packageCategoryWeb => 'Web';

  @override
  String get packageCategoryTools => 'Herramientas';

  @override
  String get packagesSearchHint => 'Buscar paquetes…';

  @override
  String get noPackagesFound => 'No se encontraron paquetes';

  @override
  String packageVersionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# versiones',
      one: '# versión',
      zero: 'Sin versiones',
    );
    return '$_temp0';
  }

  @override
  String get installedStatus => 'Instalado';

  @override
  String get packageNameGradle813 => 'Gradle 8.13 & Build Accelerator';

  @override
  String get packageNameCmake331 => 'CMake 3.31.0 & Ninja (ARM64 Native)';

  @override
  String get packageStatusInstalled => 'Instalado';

  @override
  String get packageStatusNotInstalled => 'No instalado';

  @override
  String get packageSectionAbout => 'ACERCA DE ESTE PAQUETE';

  @override
  String get packageSectionBinaries => 'COMANDOS Y BINARIOS INCLUIDOS';

  @override
  String get packageSectionSystemPath => 'UBICACIÓN DEL SISTEMA';

  @override
  String get packageSectionInstallCommand => 'COMANDO DE INSTALACIÓN';

  @override
  String get packageCopiedCommand =>
      'Comando de instalación copiado al portapapeles.';

  @override
  String get packageUpdateReinstallAction => 'Actualizar / reinstalar paquete';

  @override
  String get packageInstallNotDetected =>
      'El comando terminó correctamente, pero no se detectó el paquete. Revisa el registro y las rutas de instalación.';

  @override
  String get packageRequiresUbuntu =>
      'Este paquete requiere Ubuntu/apt, pero el rootfs de Ubuntu con acceso root no está listo. Inicia o repara Ubuntu PRoot en los ajustes del entorno.';

  @override
  String packageInstallStarted(String name) {
    return 'Iniciando instalación: $name…';
  }

  @override
  String packageInstallSucceeded(String name) {
    return 'El paquete $name se instaló correctamente.';
  }

  @override
  String packageInstallExitCode(int code) {
    return 'El proceso terminó con el código $code.';
  }

  @override
  String packageInstallingName(String name) {
    return 'Instalando: $name';
  }

  @override
  String packageUpdatingName(String name) {
    return 'Actualizando: $name';
  }

  @override
  String get packageRunningStatus => 'En ejecución…';

  @override
  String get packageErrorStatus => 'Error';

  @override
  String get packageStopAction => 'Detener';

  @override
  String get packageRetryAction => 'Reintentar';

  @override
  String get packageEnvironmentRootfs =>
      'Entorno: Native Root + Ubuntu (instalación mediante apt)';

  @override
  String get packageEnvironmentNative =>
      'Entorno: Android Native Root Kernel (sin Ubuntu)';

  @override
  String get packageEnvironmentProot => 'Entorno: Android PRoot';

  @override
  String get packageCheckUpdatesTooltip =>
      'Busque actualizaciones de paquetes y CLI';

  @override
  String get packageCheckingUpdates =>
      'Comprobando paquetes y agentes CLI en busca de actualizaciones...';

  @override
  String get packageCheckUpdatesComplete =>
      'Inventario de paquetes y verificación de actualización completadas.';

  @override
  String packageEnvCurrent(String glibc) {
    return 'El entorno Linux es actual (Ubuntu 24.04 / GLIBC $glibc)';
  }

  @override
  String packageEnvSummary(String os, String glibc, String flutter) {
    return 'SO: $os · GLIBC: $glibc · Flutter: $flutter';
  }

  @override
  String get packageBaseImageIncludes =>
      'La imagen base incluye Git, Node.js, Python 3, Clang/CMake, JDK 17 y Flutter.';

  @override
  String get packageMigrationToUbuntuTitle =>
      'Actualice a Ubuntu 24.04 + Flutter 3.50';

  @override
  String get packageMigrationStartedTitle => 'Actualización del entorno Linux';

  @override
  String get packageMigrationWhatChanges => 'Qué cambiará:';

  @override
  String get packageMigrationUbuntu => 'Ubuntu 20.04 → Ubuntu 24.04 LTS';

  @override
  String get packageMigrationGlibc =>
      'GLIBC 2.31 → GLIBC 2.39 (requerido por Dart 3.14)';

  @override
  String get packageMigrationFlutter => 'Aleteo 3.47.8 → Aleteo 3.50.0';

  @override
  String get packageMigrationWhatPreserved => 'Qué se preservará:';

  @override
  String get packageMigrationProjectFiles =>
      'Proyectos (/root/projects), .ssh, .gitconfig y .gemini';

  @override
  String get packageMigrationIdeSettings =>
      'Configuración de IDE y carpetas abiertas del espacio de trabajo';

  @override
  String get systemCleanerTitle => 'Eliminar basura del sistema';

  @override
  String get systemCleanerSubtitle =>
      'Cachés Gradle, Dart, npm y APT, además de archivos temporales';

  @override
  String get systemCleanAction => 'Limpio';

  @override
  String get systemCleanerDialogTitle => 'Limpieza del sistema';

  @override
  String get systemCleanerScanProgress =>
      'Escaneando cachés y archivos temporales...';

  @override
  String systemCleanerScanError(String error) {
    return 'Error de escaneo: $error';
  }

  @override
  String systemCleanerFreedSpace(String size) {
    return 'Liberado $size';
  }

  @override
  String systemCleanerDeleteSelected(String size) {
    return 'Eliminar ($size)';
  }

  @override
  String get systemCleanerNothingSelected => 'Nada que borrar';

  @override
  String get packageCliAgentsSubtitle =>
      'Agentes terminales autónomos: Antigravity CLI, Claude Code y DeepSeek Harness';

  @override
  String get packageCheckingOfficialCliUpdates =>
      'Buscando actualizaciones oficiales del agente CLI...';

  @override
  String get packageCliChecking => 'De cheques…';

  @override
  String get packageCliUpdates => 'Actualizaciones';

  @override
  String packageCliUpdateAvailable(String version) {
    return 'La versión v$version está disponible. Toque para actualizar.';
  }

  @override
  String get packageCliUpdate => 'Actualizar';

  @override
  String get packageCliUpToDate => 'Actualizado';

  @override
  String packageCliUpdateToVersion(String version) {
    return 'Actualización a v$version';
  }

  @override
  String get packageImageBadge => 'En imagen';

  @override
  String get packageDetailsAction => 'Detalles';

  @override
  String packageMegabytesFormat(String size) {
    return '${size}MB';
  }

  @override
  String packageKilobytesFormat(String size) {
    return '${size}KB';
  }

  @override
  String get packageCliAgentsTitle => 'Agentes CLI de desarrollo';

  @override
  String get packageInstallStopped => 'Instalación cancelada por el usuario.';

  @override
  String get uiKeyboard62384 => 'Teclado';

  @override
  String get uiMoreCommandsPanelSettings8759b =>
      'Más comandos y configuraciones del panel';

  @override
  String get uiConfigureButtons9a374 => 'Configurar botones';

  @override
  String get uiAddTerminalButton47a06 => 'Botón Agregar terminal';

  @override
  String get uiButtonLabel0195c => 'Etiqueta del botón';

  @override
  String get uiCommand2e689 => 'Dominio';

  @override
  String get uiCanceldc4f0 => 'Cancelar';

  @override
  String get uiAdd9f176 => 'Agregar';

  @override
  String get uiTerminalActionBarSetup17a1f =>
      'Configuración de la barra de acciones del terminal';

  @override
  String get uiResetDefaults665e5 => 'Restablecer valores predeterminados';

  @override
  String get uiShowMoreGridButtona2edf =>
      'Mostrar el botón \"Más\" (Cuadrícula)';

  @override
  String get uiSingleRowCompactMode92ca3 => 'Modo compacto de una sola fila';

  @override
  String get uiSingleHorizontalScrollStrip5e672 =>
      'Tira de desplazamiento horizontal única';

  @override
  String get uiAddCustomCommandScript6db3f =>
      'Agregar comando/script personalizado';

  @override
  String get uiKeysListToggleVisibilityDeleteabd7a =>
      'Lista de claves (alternar visibilidad/eliminar):';

  @override
  String get uiDelete1da4c => 'Borrar';

  @override
  String get uiTabAutocomplete12f43 => 'Pestaña / Autocompletar';

  @override
  String get uiToggleCtrl33dbb => 'Alternar control';

  @override
  String get uiToggleAltc76a1 => 'Alternar Alt';

  @override
  String get uiEnterConfirm5ac42 => 'Ingresar / Confirmar';

  @override
  String get uiInterruptProcessCtrlC56fb7 => 'Interrumpir proceso (Ctrl+C)';

  @override
  String get uiToolsAiHubb6905 =>
      'Centro de herramientas e inteligencia artificial';

  @override
  String get uiInsertFilePathf0308 => 'Insertar ruta de archivo';

  @override
  String get uiPasteFromClipboard2b29e => 'Pegar desde el portapapeles';

  @override
  String get uiLeft89404 => 'Izquierda';

  @override
  String get uiUpa7dd0 => 'Arriba';

  @override
  String get uiDowna7bb5 => 'Abajo';

  @override
  String get uiRightb91a5 => 'Bien';

  @override
  String get uiToggleShift32db6 => 'Alternar cambio';

  @override
  String get uiKeyboardHoldToConfigureButtons8f18c =>
      'Teclado (Mantenga presionado para configurar los botones)';

  @override
  String get uiAllCommandsShortcutsSymbolsb9ee8 =>
      'Todos los comandos, atajos y símbolos';

  @override
  String get uiDeleteCharacterBackspaceDelete705cc =>
      'Eliminar carácter (Retroceso / Eliminar)';

  @override
  String get uiUpCommandHistoryeb8c9 => 'Arriba (historial de comandos)';

  @override
  String get uiEndOfLineEnd71bb5 => 'Fin de línea (Fin)';

  @override
  String get uiToggleKeyboard18f57 => 'Alternar teclado';

  @override
  String get uiSelectAll10b05 => 'Seleccionar todo';

  @override
  String get uiCopyAll506de => 'Copiar todo';

  @override
  String get uiTextSelectione6353 => 'Selección de texto';

  @override
  String get uiClearCL03c75 => 'Borrar (C-L)';

  @override
  String get uiCZSuspendd0ad6 => 'C-Z (Suspender)';

  @override
  String get uiCALineStartc4d32 => 'C-A (Inicio de línea)';

  @override
  String get uiCELineEnd324f3 => 'C-E (final de línea)';

  @override
  String get uiCUEraseLine3c811 => 'C-U (Borrar línea)';

  @override
  String get uiCWEraseWord685aa => 'C-W (borrar palabra)';

  @override
  String get uiGitLogGraph84767 => 'git log (gráfico)';

  @override
  String get uiAdditionalKeysCommands1a7e8 => 'Teclas y comandos adicionales';

  @override
  String get uiConfigureTerminalKeysPluginsd5e7d =>
      'Configurar claves y complementos de terminal';

  @override
  String get uiToggleMoreButtonAddCustomCommandsd8427 =>
      'Alternar el botón \"Más\", agregar comandos personalizados, administrar claves de complementos';

  @override
  String get uiNavigationSelectioned302 => 'NAVEGACIÓN Y SELECCIÓN';

  @override
  String get uiQuickCommandsf08e6 => 'COMANDOS RÁPIDOS';

  @override
  String get uiSpecialSymbolsff833 => 'SÍMBOLOS ESPECIALES';

  @override
  String get uiSaveFiledbfef => 'Guardar archivo';

  @override
  String get uiSaveCurrentActiveFileChangesTod8990 =>
      'Guarde los cambios del archivo activo actual en el disco';

  @override
  String get uiFormatDocument1a258 => 'Dar formato al documento';

  @override
  String get uiFormatCodeInTheCurrentActiveb5bb7 =>
      'Formatear el código en el documento activo actual usando LSP';

  @override
  String get uiToggleWordWrap7d3fb => 'Alternar ajuste de palabras';

  @override
  String get uiToggleLineWrappingInTheEditor56e99 =>
      'Alternar ajuste de línea en la ventana gráfica del editor';

  @override
  String get uiToggleLineNumbers5e54e => 'Alternar números de línea';

  @override
  String get uiShowOrHideEditorLineNumbers4cb24 =>
      'Mostrar u ocultar la columna de números de línea del editor';

  @override
  String get uiToggleMinimap38a12 => 'Alternar minimapa';

  @override
  String get uiShowOrHideTheVisualEditor8467e =>
      'Mostrar u ocultar la vista previa del mapa de código del editor visual';

  @override
  String get uiToggleFormatOnSave7f677 => 'Alternar formato al guardar';

  @override
  String get uiAutomaticallyFormatFilesWheneverTheyAre74794 =>
      'Formatee archivos automáticamente cada vez que se guarden';

  @override
  String get uiRunProject29d45 => 'Ejecutar proyecto';

  @override
  String get uiBuildAndRunTheCurrentFlutter2f5f7 =>
      'Construya y ejecute el proyecto Flutter/Dart actual';

  @override
  String get uiStopRunningProjecta1132 => 'Dejar de ejecutar el proyecto';

  @override
  String get uiStopTheCurrentlyRunningProjectProcess066a2 =>
      'Detener el proceso del proyecto actualmente en ejecución';

  @override
  String get uiOpenSettingsb138c => 'Abrir configuración';

  @override
  String get uiGoToTheGlobalApplicationSettingsd5510 =>
      'Vaya a la pantalla de configuración global de la aplicación';

  @override
  String get uiShowTerminalPanel131cb => 'Mostrar panel de terminales';

  @override
  String get uiOpenTheBottomPanelWithThe2724a =>
      'Abra el panel inferior con la vista de terminal';

  @override
  String get uiCloseCurrentEditorTab12f57 =>
      'Cerrar la pestaña del editor actual';

  @override
  String get uiCloseTheActiveFileAndTab26f3a =>
      'Cerrar el archivo activo y el panel de pestañas';

  @override
  String get uiToggleThemeMode537f5 => 'Alternar modo de tema';

  @override
  String get uiSwitchBetweenLightAndDarkVisual03aec =>
      'Cambiar entre temas visuales claros y oscuros';

  @override
  String get uiFindAndReplace06715 => 'Buscar y reemplazar';

  @override
  String get uiOpenFindAndReplacePanelCtrl64b41 =>
      'Abrir el panel de buscar y reemplazar (Ctrl+H)';

  @override
  String get uiFindInFile1eeed => 'Buscar en archivo';

  @override
  String get uiOpenFindPanelCtrlF7e5fe => 'Abrir panel de búsqueda (Ctrl+F)';

  @override
  String get uiCutLine15cab => 'Línea de corte';

  @override
  String get uiCutTheCurrentLine334fa => 'Cortar la línea actual';

  @override
  String get uiDuplicateLineaa8ff => 'Línea duplicada';

  @override
  String get uiDuplicateTheCurrentLineBelowd1f09 =>
      'Duplica la línea actual a continuación';

  @override
  String get uiDeleteLine7f02d => 'Eliminar línea';

  @override
  String get uiDeleteTheCurrentLinef4b3a => 'Eliminar la línea actual';

  @override
  String get uiMoveLineUpc6ad9 => 'Mover alineación';

  @override
  String get uiMoveTheCurrentLineUpceaab =>
      'Mover la alineación actual hacia arriba';

  @override
  String get uiMoveLineDown01fee => 'Mover línea hacia abajo';

  @override
  String get uiMoveTheCurrentLineDownd3235 =>
      'Mover la línea actual hacia abajo';

  @override
  String get uiSelectAll4a529 => 'Seleccionar todo';

  @override
  String get uiSelectAllTextInFileaa7c5 =>
      'Seleccionar todo el texto en el archivo';

  @override
  String get uiMultiCursorAllOccurrences883f5 =>
      'Cursor múltiple: todas las apariciones';

  @override
  String get uiAddCursorToAllOccurrencesOf9f787 =>
      'Agregar cursor a todas las apariciones del texto seleccionado';

  @override
  String get uiFoldAll650bc => 'Doblar todo';

  @override
  String get uiFoldAllCodeBlocksInFile82e26 =>
      'Doblar todos los bloques de código en un archivo';

  @override
  String get uiUnfoldAllfc26c => 'Desplegar todo';

  @override
  String get uiUnfoldAllFoldedCodeBlocks6a4c5 =>
      'Despliegue todos los bloques de código plegados';

  @override
  String get uiRunTests052c8 => 'Ejecutar pruebas';

  @override
  String get uiRunTestsForTheCurrentProjectefe70 =>
      'Ejecutar pruebas para el proyecto actual.';

  @override
  String get uiClearTerminal9f2c2 => 'Borrar terminal';

  @override
  String get uiClearTerminalOutput33d3e => 'Borrar salida del terminal';

  @override
  String get uiTogglePanele75e6 => 'Panel de alternancia';

  @override
  String get uiHideShowBottomPanel99368 => 'Ocultar/mostrar panel inferior';

  @override
  String get uiShowProblems5f204 => 'Mostrar problemas';

  @override
  String get uiOpenProblemsPanelErrorsAndWarningse89fc =>
      'Abrir panel de problemas (errores y advertencias)';

  @override
  String get uiTypeACommandc4b0f => 'Escribe un comando...';

  @override
  String get uiCommandsafff5 => 'COMANDOS';

  @override
  String get uiCopyPath9ffa1 => 'Copiar ruta';

  @override
  String get uiShareFile54019 => 'compartir archivo';

  @override
  String get uiAddTerminalKey0d160 => 'Agregar clave de terminal';

  @override
  String get uiKeyLabelEGGitRun9cda2 =>
      'Etiqueta de clave (por ejemplo, Git, Ejecutar)';

  @override
  String get uiCommandOrSymbolc316d => 'Comando o símbolo';

  @override
  String get uiRow9f8a4 => 'Fila:';

  @override
  String get uiRow105c7e => 'Fila 1';

  @override
  String get uiRow27982b => 'Fila 2';

  @override
  String get uiUiKeypadCustomizer6655b =>
      'Personalizador de interfaz de usuario y teclado';

  @override
  String get uiResetDefaults384cd => 'Restablecer valores predeterminados';

  @override
  String get uiSave0d1a0 => 'Ahorrar';

  @override
  String get uiVirtualKeysc3b8c => 'Claves virtuales';

  @override
  String get uiTerminalTabsef0e0 => 'Pestañas de terminales';

  @override
  String get uiSidebar055e3 => 'Barra lateral';

  @override
  String get uiBottomNav94f09 => 'Navegación inferior';

  @override
  String get uiAiPromptJson4f27f => 'Aviso de IA y JSON';

  @override
  String get uiLiveKeypadPreviewf1975 => 'VISTA PREVIA DEL TECLADO EN VIVO:';

  @override
  String get uiButtonHeight2342f => 'Altura del botón';

  @override
  String get uiFontSize8ed0a => 'Tamaño de fuente';

  @override
  String get uiCompact1RowModebef73 => 'Modo compacto de 1 fila';

  @override
  String get uiShowMoreGridButton281ad =>
      'Mostrar el botón \"Más\" (Cuadrícula)';

  @override
  String get uiAddCustomKeyCommandb7ac6 =>
      'Agregar clave/comando personalizado';

  @override
  String get uiTerminal04873 => 'Terminal';

  @override
  String get uiRun495ff => 'Correr';

  @override
  String get uiBuildLogs62f5a => 'Crear registros';

  @override
  String get uiAppLogsAdb6bf9c => 'Registros de aplicaciones y ADB';

  @override
  String get uiProblemsa6e96 => 'Problemas';

  @override
  String get uiDebugger320c7 => 'Depurador';

  @override
  String get uiScreenUsbeb3a8 => 'Pantalla y USB';

  @override
  String get uiExplorer13140 => 'Explorador';

  @override
  String get uiSearchc3592 => 'Buscar';

  @override
  String get uiStructure3acc1 => 'Estructura';

  @override
  String get uiDiskAnalyzere7b49 => 'Analizador de discos';

  @override
  String get uiProblems475df => 'Problemas';

  @override
  String get uiPreview2379f => 'Avance';

  @override
  String get uiPackages44da3 => 'Paquetes';

  @override
  String get uiRun77b4f => 'Correr';

  @override
  String get uiBuildApk81122 => 'Construir APK';

  @override
  String get uiLiveShare69662 => 'Compartir en vivo';

  @override
  String get uiPlugins14dda => 'Complementos';

  @override
  String get uiIdeLogsa8477 => 'Registros IDE';

  @override
  String get uiShowMobileBottomNavigationd7bd8 =>
      'Mostrar navegación inferior móvil';

  @override
  String get uiButtonFilesdabbe => 'Botón \"Archivos\"';

  @override
  String get uiButtonEditora3327 => 'Botón \"Editor\"';

  @override
  String get uiButtonTerminale0a43 => 'Botón \"Terminal\"';

  @override
  String get uiCopyPromptForAiAgentdc01b =>
      'Solicitud de copia para el agente AI';

  @override
  String get uiSort3f40d => 'Clasificar';

  @override
  String get uiFullUiCustomizerTabsCodeForAi7289f =>
      '🎨 Personalizador de interfaz de usuario completo, pestañas y código para IA';

  @override
  String get uiHideToLeaveMoreSpaceForCustom9fa67 =>
      'Ocultar para dejar más espacio para teclas de comando personalizadas';

  @override
  String get uiUiLayoutSavedToQuantumPluginsUic1bc3 =>
      '¡Diseño de interfaz de usuario guardado en .quantum/plugins/ui_layout.json!';

  @override
  String get uiPromptAndJsonCopiedPasteIntoInf87e6 =>
      '📋 ¡Aviso y JSON copiado! Pegar en el agente de la terminal.';

  @override
  String get uiLiveTweakUiExportLayoutForAi9b7b3 =>
      'Ajuste en vivo la interfaz de usuario y exporte el diseño para el agente de IA';

  @override
  String get uiReorderToggleKeysDragHandleToReorderc1c30 =>
      'REORDENAR Y ALTERNAR TECLAS (Arrastre el controlador para reordenar):';

  @override
  String get uiTerminalPanelTabsToggleVisibilityDragTo20305 =>
      'PESTAÑAS DEL PANEL DE TERMINALES (Alternar visibilidad y arrastrar para reordenar):';

  @override
  String get uiSidebarActivityBarToggleVisibilityDragToa0a51 =>
      'BARRA DE ACTIVIDAD DE LA BARRA LATERAL (alternar visibilidad y arrastrar para reordenar):';

  @override
  String get uiQuickSwitcherBarAtTheBottomOf700dd =>
      'Barra de cambio rápido en la parte inferior de la pantalla';

  @override
  String get uiRunAnAgentAgyClaudeInThe65167 =>
      'Ejecute un agente (agy / Claude) en la terminal QuantumIDE y pídale que cambie la interfaz de usuario: edita el complemento JSON directamente y lo actualiza en vivo.';

  @override
  String get uiCustomizeButtonsTabs4f9c2 => 'Personalizar botones y pestañas';

  @override
  String uiAgentLayoutPrompt(String json) {
    return '# Instrucción para el agente de IA en la terminal (agy/Antigravity):\nGuarde la siguiente configuración de diseño de interfaz de usuario JSON en:\n`.quantum/plugins/ui_layout.json`\n(o en `/root/.quantum/plugins/ui_layout.json`)\nQZLINEBREAK ¡QuantumIDE aplicará instantáneamente el diseño en tiempo real!\nQZLINEBREAK ```json\n$json\n``` QZLINEBREAK';
  }

  @override
  String uiLayoutKeyHeightFont(String height, String font) {
    return 'Altura: ${height}px | Fuente: ${font}px';
  }

  @override
  String uiActiveKeysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# teclas activas',
      one: '# tecla activa',
      zero: 'Sin teclas activas',
    );
    return '$_temp0';
  }

  @override
  String get scrBackToQuantumide799b18 => 'Volver a QuantumIDE';

  @override
  String get scrBranchConversation681a60 => 'Conversación de rama';

  @override
  String get scrViewAgentRun2ffcd0 => 'Ver ejecución del agente';

  @override
  String get scrOpenSidebar24d219 => 'Abrir barra lateral';

  @override
  String get scrNewChat364e70 => 'Nuevo chat';

  @override
  String get scrListeningSpeakYourMessage9f5f5f =>
      '🎙️ Escuchando... Di tu mensaje';

  @override
  String get scrAttachFiles137135 => 'Adjuntar archivos';

  @override
  String get scrSearchChats9ad51d => 'Buscar chats';

  @override
  String get scrRenameChat3c1a5c => 'Cambiar el nombre del chat';

  @override
  String get scrChatTitleebf6ab => 'Título del chat';

  @override
  String get scrTableMarkdownCopiedToClipboardab1079 =>
      'Rebaja de tabla copiada al portapapeles';

  @override
  String get scrTableCopiedAsCsvExcelFormat5b8991 =>
      'Tabla copiada como CSV (formato Excel)';

  @override
  String get scrShareImageeed2ce => 'Compartir imagen';

  @override
  String get scrSaveImage26b59e => 'Salvar el imagen';

  @override
  String get scrExpandTable2bc101 => 'Expandir tabla';

  @override
  String get scrCopyTableff4bcd => 'Copiar tabla';

  @override
  String get scrSearchWithinTable32a106 => 'Buscar dentro de la tabla…';

  @override
  String get scrEditMessage96116a => 'Editar mensaje';

  @override
  String get scrMessageCopiedToClipboard06eaef =>
      'Mensaje copiado al portapapeles';

  @override
  String get scrCopyResponse462164 => 'Copiar respuesta';

  @override
  String get scrParametersCopied1560cd => 'Parámetros copiados';

  @override
  String get scrOutputCopied4f221e => 'Salida copiada';

  @override
  String get scrEditResend7e7f2d => 'Editar y reenviar';

  @override
  String get scrImageDeletedSuccessfullyddd079 =>
      'Imagen eliminada exitosamente';

  @override
  String get scrRefreshGallery876b9a => 'Actualizar galería';

  @override
  String get scrQrPreviewbb98ca => 'Vista previa QR';

  @override
  String get scrReloadPage6e41ee => 'Recargar página';

  @override
  String get scrMobileLivePreviewQre25d8e => 'Vista previa móvil en vivo (QR)';

  @override
  String get scrOpenInBrowser56c8f9 => 'Abrir en el navegador';

  @override
  String get scrNoFileSelectedf76f1c => 'Ningún archivo seleccionado';

  @override
  String get scrCopiedUrlToClipboard12c5db => 'URL copiada al portapapeles';

  @override
  String get scrNetworkAdapter79a3f5 => 'Adaptador de red';

  @override
  String get scrCopyUrl1ad646 => 'Copiar URL';

  @override
  String get scrNoFilesOpenToPreview231b60 =>
      'No hay archivos abiertos para obtener una vista previa';

  @override
  String get scrLivePreviewa62da9 => 'Vista previa en vivo';

  @override
  String get scrDeviceSimulatorIphoneGalaxyIpada43ef6 =>
      'Simulador de dispositivo (iPhone, Galaxy, iPad)';

  @override
  String get scrGhpXxxxxxxxxxxxGithubPatXxxx888987 =>
      'ghp_xxxxxxxxxxxx / github_pat_xxxx';

  @override
  String get scrOpenrouterApiKeySkOrV14cb859 =>
      'Clave API de OpenRouter (sk-or-v1-...)';

  @override
  String get scrGoogleGeminiApiKey8b5435 => 'Clave API de Google Géminis';

  @override
  String get scrDeepseekApiKeyce51a0 => 'Clave API de DeepSeek';

  @override
  String get scrOpenaiApiKeyed0504 => 'Clave API de OpenAI';

  @override
  String get scrAnthropicClaudeApiKeye0b9b6 => 'Clave API de Claude antrópico';

  @override
  String get scrGroqApiKey1edb3d => 'Clave API de Groq';

  @override
  String get scrXaiGrokApiKey055efa => 'Clave API xAI (Grok)';

  @override
  String get scrMistralApiKey81c3ad => 'Clave API Mistral';

  @override
  String get scrTabAutocompletef85f02 => 'Pestaña / Autocompletar';

  @override
  String get scrHoldCtrl0c459a => 'Mantenga presionada la tecla Ctrl';

  @override
  String get scrHoldAlt9544e9 => 'Mantenga presionada la tecla Alt';

  @override
  String get scrHoldShift2f4dec => 'Mantenga presionada la tecla Mayús';

  @override
  String get scrEnterConfirma7e58b => 'Ingresar / Confirmar';

  @override
  String get scrPasteFromClipboard361c71 => 'Pegar desde el portapapeles';

  @override
  String get scrInterruptProcessCtrlC046af5 => 'Interrumpir proceso (Ctrl+C)';

  @override
  String get scrUpHistory76d36e => 'Arriba (Historia)';

  @override
  String get scrSearchLogs1b1751 => 'Buscar registros...';

  @override
  String get scrNewTaskCronJob2ce82a => 'Nueva tarea/trabajo cron';

  @override
  String get scrRecurringDailyCronJob06610e => 'Trabajo cron diario recurrente';

  @override
  String get scrAddTask44e578 => 'Agregar tarea';

  @override
  String get scrNoActiveTasksOrReminders9e9616 =>
      'Sin tareas activas ni recordatorios';

  @override
  String get scrTaskTitleEGDrinkWaterbc0391 =>
      'Título de la tarea (por ejemplo, beber agua)';

  @override
  String get scrPromptInstructionEGRemindMe42bd2d =>
      'Aviso/Instrucción (por ejemplo, recordarme que beba agua)';

  @override
  String get scrTelegramBridgeConfiguredc1f885 =>
      '¡Puente de Telegram configurado!';

  @override
  String get scrBotTokenFromBotfather7028e0 => 'Token de robot (de @BotFather)';

  @override
  String get scrAllowedChatIdOptionalFilter79d0a1 =>
      'ID de chat permitido (filtro opcional)';

  @override
  String get scrLeaveBlankToAllowAnyChat92a58a =>
      'Déjelo en blanco para permitir cualquier chat o restringirlo a su ID de Telegram.';

  @override
  String get scrMcpMarketplace3cd9c7 => 'Mercado MCP';

  @override
  String get scrReconnectAllc27d36 => 'Reconectar todo';

  @override
  String get scrStorageAccessFrameworkSaf50ac11 =>
      'Marco de acceso al almacenamiento (SAF)';

  @override
  String get scrAgentMemoryRecall2bfa1b => 'Memoria y recuperación del agente';

  @override
  String get scrEnableLongTermRagMemoryStore73f349 =>
      'Habilitar el almacenamiento de memoria RAG a largo plazo';

  @override
  String get scr2Threadsf113dd => '2 hilos';

  @override
  String get scr4Threadsa924fa => '4 hilos';

  @override
  String get scr6Threadsf8fb37 => '6 hilos';

  @override
  String get scr8Threads5795d5 => '8 hilos';

  @override
  String get scrCpu0aa1cde => 'procesador (0)';

  @override
  String get scr8Layers4c8ecb => '8 capas';

  @override
  String get scr16Layers09879c => '16 capas';

  @override
  String get scr24Layers3619b2 => '24 capas';

  @override
  String get scr32Layers81c43f => '32 capas';

  @override
  String get scr10Fast09026f => '10 (rápido)';

  @override
  String get scr20Balancedb48e84 => '20 (equilibrado)';

  @override
  String get scr30High257fd3 => '30 (alto)';

  @override
  String get scr50Ultra377fcc => '50 (ultra)';

  @override
  String get scr11Squarefb20a9 => 'Cuadrado 1:1';

  @override
  String get scr169Landscapecbee15 => '16:9 Paisaje';

  @override
  String get scr916Portrait9942b6 => '9:16 Retrato';

  @override
  String get scrEulerA1c4180 => 'Euler A.';

  @override
  String get scrDpm2m9fb4d2 => 'DPM++ 2M';

  @override
  String get scrImportGgufModel49311e => 'Importar GGUF / Modelo';

  @override
  String get scrPersonaName4a8baf => 'Nombre de persona';

  @override
  String get scrEGPythonExpert4fca29 => 'p.ej. Experto en Python';

  @override
  String get scrSystemPromptInstructions6f7595 =>
      'Instrucciones de aviso del sistema';

  @override
  String get scrYouAreAnExpertPythonEngineerc7c260 =>
      'Eres un ingeniero experto en Python...';

  @override
  String get scrWipeAllAppDataa3403e =>
      '¿Borrar todos los datos de la aplicación?';

  @override
  String get scrWipeEverything68c59b => 'Limpiar todo';

  @override
  String get scrAllChatHistoryWipedCleanly0d53ed =>
      'Todo el historial de chat se borró limpiamente.';

  @override
  String get scrVersion100Build19ef9ff => 'Versión 1.0.0 (compilación 1)';

  @override
  String get scrWipeAllLocalData4d16fb => 'Borrar todos los datos locales';

  @override
  String get scrHermesMemoryUpdatedSuccessfully843899 =>
      '¡La memoria de Hermes se actualizó exitosamente!';

  @override
  String get scrResetEvolutionMemory3ece62 =>
      '¿Restablecer la memoria de evolución?';

  @override
  String get scrMemoryResetToCleanDefaults07ce20 =>
      'Restablecimiento de memoria para limpiar los valores predeterminados.';

  @override
  String get scrResetMemoryToDefaultsf56fd0 =>
      'Restablecer la memoria a los valores predeterminados';

  @override
  String get scrSystemPersonas7d1565 => 'Personas del sistema';

  @override
  String get scrMakeDefault99e945 => 'Establecer como predeterminado';

  @override
  String get scrGenerationParametersSaved461ab5 =>
      '¡Parámetros de generación guardados!';

  @override
  String get scrGlobalSystemPromptOptionalbe8e4d =>
      'Aviso del sistema global (opcional)';

  @override
  String get scrDefaultGlobalInstructionsPrependedToAll00ce2d =>
      'Instrucciones globales predeterminadas antepuestas a todos los chats...';

  @override
  String get scrMakeDefaultProvideraed357 => 'Hacer proveedor predeterminado';

  @override
  String get scrProviderTyped67c82 => 'Tipo de proveedor';

  @override
  String get scrDisplayName8d6b34 => 'Nombre para mostrar';

  @override
  String get scrBaseUrl1dbd61 => 'URL base';

  @override
  String get scrModelNameId66e1ea => 'Nombre/identificación del modelo';

  @override
  String get scrEGGpt4oOpencodeZenbf7902 => 'p.ej. gpt-4o, código abierto-zen';

  @override
  String get scrAutoExtractedAccessTokenFromCallback773cab =>
      '✨ ¡Token de acceso extraído automáticamente de la URL de devolución de llamada!';

  @override
  String get scrFastmcpCalcfa794d => 'Cálculo FastMCP';

  @override
  String get scrPcToolsSse983c70 => 'Herramientas de PC (SSE)';

  @override
  String get scrNotionMcpfddf9b => 'Noción MCP';

  @override
  String get scrGithubMcp8d959f => 'MCP de GitHub';

  @override
  String get scrLinearMcp548d2e => 'MCP lineal';

  @override
  String get scrLocalMemory1c25a1 => 'Memoria Local';

  @override
  String get scrServerNameOptional44927d => 'Nombre del servidor (opcional)';

  @override
  String get scrEGLinearMcpNotionMcp27e6f7 =>
      'p.ej. MCP lineal / Notion MCP / GitHub MCP';

  @override
  String get scrServerUrl1d5d1e => 'URL del servidor';

  @override
  String get scrHeaderKeyName981a3b => 'Nombre de la clave del encabezado';

  @override
  String get scrEGXApiKeyNotion114800 => 'p.ej. X-API-Key, versión de Notion';

  @override
  String get scrPasteTokene4e79a => 'Pegar ficha';

  @override
  String get scrOauthAuthorizationUrlPortal502dee =>
      'URL/Portal de autorización de OAuth';

  @override
  String get scrAccessTokenOrRedirectCallbackUrl27da2d =>
      'Token de acceso O URL de devolución de llamada de redireccionamiento';

  @override
  String get scrPasteAutoExtractToken52b272 =>
      'Pegar y extraer token automáticamente';

  @override
  String get scrToggleMcpServers51b281 => 'Alternar servidores MCP';

  @override
  String get scrOpenInEditore7f612 => 'Abrir en el editor';

  @override
  String get scrFileDoesNotExist45372e => 'El archivo no existe';

  @override
  String get scrExtractZipe03f9b => 'Extraer ZIP';

  @override
  String get scrCompressToZiped33ff => 'Comprimir a ZIP';

  @override
  String get scrClosePreviewed326d => 'Cerrar vista previa';

  @override
  String get scrSortFiles0251b8 => 'Ordenar archivos';

  @override
  String get scrSearchInFolder463d56 => 'Buscar en carpeta...';

  @override
  String get scrScanProject997f01 => 'Proyecto de escaneo';

  @override
  String get scrPreviousMatch2504a1 => 'Partido anterior';

  @override
  String get scrNextMatch7b9643 => 'Próximo partido';

  @override
  String get scrToggleReplacebcfb9c => 'Alternar reemplazar';

  @override
  String get scrReplaceCurrentae13d7 => 'Reemplazar actual';

  @override
  String get scrReplaceAll9bc1c6 => 'Reemplazar todo';

  @override
  String get scrOpenAtLeast2FilesTo71f9ee =>
      'Abra al menos 2 archivos para usar la vista dividida';

  @override
  String get scrForcePush87477f => 'Empuje forzado';

  @override
  String get scrOpenASqliteDatabase26ac1f => 'Abrir una base de datos SQLite';

  @override
  String get scrBrowseFiles91b808 => 'Explorar archivos';

  @override
  String get scrSelectFromTableName9c24ea => 'SELECCIONAR * DESDE nombre_tabla';

  @override
  String get scrRegularExpression469415 => 'Expresión regular';

  @override
  String get scrICaseInsensitive618b07 =>
      'i (no distingue entre mayúsculas y minúsculas)';

  @override
  String get scrMMultiLine4c31cd => 'm (varias líneas)';

  @override
  String get scrSDotAll6c8dc6 => 's (punto-todo)';

  @override
  String get scrTestStringa5103f => 'Cadena de prueba';

  @override
  String get scrEnterRegexPattern4f16a7 =>
      'Ingrese el patrón de expresiones regulares...';

  @override
  String get scrEnterTestStringcc7e1a => 'Introduzca la cadena de prueba...';

  @override
  String get scrEnterTextf211cc => 'Introduzca texto...';

  @override
  String get scrRetrySetupbdcb0f => 'Reintentar configuración';

  @override
  String get scrCopiedToClipboard0e7383 => 'Copiado al portapapeles';

  @override
  String get scrSendRequest590b37 => 'Enviar solicitud';

  @override
  String get scrRequestBodyJsonf8d74a => 'Cuerpo de la solicitud (JSON)';

  @override
  String get scrCopyResponsefab0fa => 'Copiar respuesta';

  @override
  String get scrCodeCopiedToClipboard7b46fa => 'Código copiado al portapapeles';

  @override
  String get scrAuto30278b => 'Actualizar página';

  @override
  String get scrAutoef590d => 'Clonar por URL';

  @override
  String get scrAutob3fd71 => 'Crear un token en el navegador (1 clic)';

  @override
  String get scrAutoa3cf8d => 'Clonar un repositorio público usando un enlace';

  @override
  String get scrAuto90edc1 => 'Clonar a URL/propietario/repositorio';

  @override
  String get scrAuto9da8b4 => 'Descargar completo';

  @override
  String get scrAuto8051f2 => 'Buscar repositorios o pegar URL...';

  @override
  String get scrAuto9b55d0 => 'Sucursal (opcional, por ejemplo principal)';

  @override
  String get scrAutocb2447 => 'Pegar desde el portapapeles';

  @override
  String get scrAutoaf4603 => 'Verificar actualizaciones de paquetes';

  @override
  String get scrAuto22b8b5 => 'Paquete de actualización';

  @override
  String get scrAuto35b97b => 'Crear un complemento';

  @override
  String get scrAutobd829e => 'Editar código';

  @override
  String get scrAuto3aac83 => '¿Eliminar el complemento?';

  @override
  String get scrAuto6331bf => 'Eliminar complemento';

  @override
  String get scrAuto5f6218 => 'Nombre del complemento';

  @override
  String get scrAutocf8a38 => 'Markdown copiado al portapapeles';

  @override
  String get scrAutof5f69b => 'editor abierto';

  @override
  String get scrAutoedd9ba => 'Copiar rebajas';

  @override
  String get scrAuto780f33 => 'Texto de error copiado';

  @override
  String get scrAuto7f8ef7 => 'Entrada copiada';

  @override
  String get scrAuto042814 => 'Memoria de fondo borrada';

  @override
  String get scrAuto86485c => 'Registros copiados al búfer';

  @override
  String get scrAutoa51b48 => 'Buscar por registros...';

  @override
  String get scrAutoe0dd3d => 'copiado HEX';

  @override
  String get scrAuto8341cd => 'Insertar hexagonal';

  @override
  String get scrAuto051263 => 'Insertar color()';

  @override
  String get scrAutob9a1cb => 'Copiar hexadecimal';

  @override
  String get scrAuto1d8f49 => '¡Se ha copiado el SHA de confirmación!';

  @override
  String get scrAutof671df => 'DIFERENCIAS Y CAMBIOS EN ARCHIVOS:';

  @override
  String get scrAutocee413 => 'Git Graph (todas las ramas)';

  @override
  String get scrAuto181337 => 'No se encontraron confirmaciones';

  @override
  String get scrAuto10a0b9 => 'Copiar SHA';

  @override
  String get scrAuto6c9b40 => 'Actualizar el árbol de Git';

  @override
  String get scrAuto80a8ba => 'Buscar por mensaje, autor, SHA o hilo...';

  @override
  String get scrAuto198429 => 'Actualizar datos';

  @override
  String get apkBuildTab => 'Compilación APK';

  @override
  String get apkBuildSetTitle => 'Herramientas para compilar APK Flutter';

  @override
  String get apkBuildSetSubtitle =>
      'Solo las herramientas necesarias para compilar un APK de lanzamiento en este dispositivo.';

  @override
  String get apkBuildCheckAction => 'Comprobar';

  @override
  String get apkBuildAllReady => 'Todas las herramientas están instaladas.';

  @override
  String apkBuildMissingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Faltan # herramientas',
      one: 'Falta # herramienta',
      zero: 'Todas las herramientas están instaladas',
    );
    return '$_temp0';
  }

  @override
  String get apkBuildInstallAndCheck => 'Instalar y comprobar';

  @override
  String get apkBuildLogToggle => 'Mostrar registro completo';
}
