// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'QuantumIDE';

  @override
  String get explorer => 'Explorateur';

  @override
  String get newFile => 'Nouveau fichier';

  @override
  String get newFolder => 'Nouveau dossier';

  @override
  String get refresh => 'Actualiser';

  @override
  String get rename => 'Renommer';

  @override
  String get delete => 'Supprimer';

  @override
  String get cancel => 'Annuler';

  @override
  String get save => 'Enregistrer';

  @override
  String get create => 'Créer';

  @override
  String get projectNotOpened => 'Projet non ouvert';

  @override
  String get selectFileToStart =>
      'Sélectionnez un fichier dans l\'explorateur pour commencer';

  @override
  String get openExplorer => 'Ouvrir l\'explorateur';

  @override
  String get confirmDelete => 'Confirmer la suppression';

  @override
  String areYouSureDelete(String name) {
    return 'Êtes-vous sûr de vouloir supprimer $name ?';
  }

  @override
  String get terminal => 'Terminal';

  @override
  String get run => 'Exécuter';

  @override
  String get build => 'Bâtir';

  @override
  String get aiAgent => 'Agent IA';

  @override
  String get servers => 'Serveurs';

  @override
  String get buildLogs => 'Registres de création';

  @override
  String get appLogs => 'Journaux de l\'application';

  @override
  String get copy => 'Copier';

  @override
  String get stop => 'Arrêt';

  @override
  String get hotReload => 'Rechargement à chaud';

  @override
  String get clear => 'Effacer';

  @override
  String get runProject => 'Exécuter le projet';

  @override
  String get pubGet => 'Pub Obtenir';

  @override
  String get setupSdk => 'Configurer le SDK';

  @override
  String get clean => 'Nettoyer';

  @override
  String get buildApk => 'Compiler l\'APK';

  @override
  String get welcomeMessage => 'Bienvenue dans votre environnement premium.';

  @override
  String get typeRunToStart => 'Tapez run pour démarrer votre projet.';

  @override
  String get settings => 'Paramètres';

  @override
  String get interfaceAndLocalization => 'Interface & Localisation';

  @override
  String get language => 'Langue';

  @override
  String get theme => 'Thème';

  @override
  String get darkTheme => 'Thème sombre';

  @override
  String get lightTheme => 'Thème clair';

  @override
  String get colorPalette => 'Palette de couleurs';

  @override
  String get customColor => 'Couleur personnalisée';

  @override
  String get accentColor => 'Couleur d\'accentuation';

  @override
  String get projectIcon => 'Icône du projet';

  @override
  String get defaultAccent => 'Par défaut';

  @override
  String get codeEditor => 'Éditeur de code';

  @override
  String get editorFontSize => 'Taille de police de l\'éditeur';

  @override
  String get autoCompletion => 'Saisie automatique';

  @override
  String get showCodeHints => 'Afficher les indices de code';

  @override
  String get aiAutoCompletion => 'Saisie automatique par IA';

  @override
  String get geminiCodeGeneration => 'Génération de code par Gemini';

  @override
  String get wordWrap => 'Retour à la ligne';

  @override
  String get wordWrapDescription => 'Retour à la ligne souple dans l\'éditeur';

  @override
  String get lineNumbers => 'Numéros de ligne';

  @override
  String get showLineNumbers => 'Afficher les numéros de ligne';

  @override
  String get minimap => 'Minicarte';

  @override
  String get showMinimap => 'Afficher la minicarte de l\'éditeur';

  @override
  String get autoSave => 'Sauvegarde automatique';

  @override
  String get autoSaveDescription => 'Enregistrer les modifications après 2s';

  @override
  String get terminalFontSize => 'Taille de police du terminal';

  @override
  String get terminalTheme => 'Thème du terminal';

  @override
  String get toolsAndAi => 'Outils & IA';

  @override
  String get aiProviders => 'Fournisseurs d\'IA';

  @override
  String get aiProvidersSubtitle => 'Gemini, OpenAI, Ollama, etc.';

  @override
  String get ubuntuPackages => 'Paquets Ubuntu';

  @override
  String get manageCliTools => 'Gérer les outils CLI';

  @override
  String get hosts => 'Hôtes';

  @override
  String get localRemoteHosts => 'Hôtes locaux/distant';

  @override
  String get system => 'Système';

  @override
  String get showHiddenFiles => 'Afficher les fichiers cachés';

  @override
  String get showHiddenFilesDescription => 'Afficher les fichiers .*';

  @override
  String get vibration => 'Vibration';

  @override
  String get hapticFeedback => 'Retour haptique';

  @override
  String get aboutApp => 'À propos de l\'application';

  @override
  String get aboutAppSubtitle => 'Quantum IDE v1.0.0';

  @override
  String get selectPalette => 'Sélectionner la palette';

  @override
  String get close => 'Fermer';

  @override
  String get resetToDefault => 'Réinitialiser';

  @override
  String get aboutDialogContent =>
      'IDE mobile propulsée par l\'IA, construite avec Flutter.\n© 2026 Quantum IDE';

  @override
  String get ubuntuDarkPurple => 'Ubuntu Violet Foncé';

  @override
  String get pureDark => 'Sombre pur';

  @override
  String get searchProjects => 'Rechercher des projets...';

  @override
  String get open => 'Ouvrir';

  @override
  String get market => 'Marché';

  @override
  String projectsHeader(int count) {
    return 'Projets ($count)';
  }

  @override
  String get noProjects => 'Aucun projet';

  @override
  String get nothingFound => 'Rien trouvé';

  @override
  String get createFirstProject => 'Créer le premier projet';

  @override
  String get projectActions => 'Actions du projet';

  @override
  String get fixAndroidBuild => 'Corriger la compilation Android';

  @override
  String get patchAndroidBuildDescription =>
      'Correctif android-36 / AGP 8.7.3 / compileSdk 35';

  @override
  String get buildApkDescription => 'flutter build apk --debug';

  @override
  String apkBuildFixed(String name) {
    return 'Fichiers de compilation Android corrigés';
  }

  @override
  String confirmDeleteTitle(String name) {
    return 'Confirmer la suppression';
  }

  @override
  String get confirmDeleteMessage =>
      'Supprimer uniquement de la liste ou aussi les fichiers ?';

  @override
  String get deleteFromListOnly => 'De la liste uniquement';

  @override
  String get deleteFromDisk => 'Du disque';

  @override
  String get projectSettings => 'Paramètres du projet';

  @override
  String get createProject => 'Créer un projet';

  @override
  String get projectName => 'Nom du projet';

  @override
  String get projectType => 'TYPE DE PROJET';

  @override
  String get androidCompileSdkVersion => 'VERSION ANDROID compileSdk';

  @override
  String get defaultSdkVersion => 'Par défaut : 35';

  @override
  String get targetPlatforms => 'PLATEFORMES CIBLES';

  @override
  String get saveAction => 'Enregistrer';

  @override
  String get code => 'Code';

  @override
  String get preview => 'Aperçu';

  @override
  String get fastCommands => 'COMMANDES RAPIDES';

  @override
  String get serverAddress => 'Adresse du serveur';

  @override
  String copied(String value) {
    return 'Copié : $value';
  }

  @override
  String get stopServer => 'Arrêter';

  @override
  String get command => 'COMMANDE';

  @override
  String get serverStarted => 'Serveur démarré';

  @override
  String get openAddressInBrowser => 'Ouvrir cette adresse dans le navigateur';

  @override
  String get copyUrl => 'Copier l\'URL';

  @override
  String get openProjectToSeeCommands =>
      'Ouvrez un projet pour voir les commandes';

  @override
  String get running => 'En cours...';

  @override
  String get chat => 'Chat';

  @override
  String get agents => 'Agents';

  @override
  String askAiHint(String provider) {
    return 'Demander à $provider...';
  }

  @override
  String get selectModel => 'Sélectionner le modèle';

  @override
  String get clearHistory => 'Effacer l\'historique';

  @override
  String get askAboutCode => 'Poser une question sur le code';

  @override
  String get you => 'Vous';

  @override
  String workingOnFile(String file, String code, String question) {
    return 'Je travaille sur le fichier : $file.\nVoici son contenu :\n```\n$code\n```\n\nMa question : $question';
  }

  @override
  String get aiAskDialogTitle => 'Requête de l\'agent IA';

  @override
  String aiAskFolder(String name) {
    return 'Dossier : $name';
  }

  @override
  String aiAskFile(String name) {
    return 'Fichier : $name';
  }

  @override
  String get aiAskFolderHint => 'Décrivez la tâche';

  @override
  String get aiAskFileHint => 'Que doit-on faire ?';

  @override
  String get decline => 'Refuser';

  @override
  String get apply => 'Appliquer';

  @override
  String get showChanges => 'Afficher les modifications';

  @override
  String changesInFile(String name) {
    return 'Modifications dans $name';
  }

  @override
  String get noFilesFound => 'Aucun fichier trouvé';

  @override
  String get retry => 'Réessayer';

  @override
  String errorOccurred(String error) {
    return 'Erreur : $error';
  }

  @override
  String get aiProvidersInfo =>
      'Ajoutez les clés API pour différents fournisseurs d\'IA.';

  @override
  String get activeProvider => 'Fournisseur actif';

  @override
  String get requiresApiKeyLabel => 'Nécessite une clé API';

  @override
  String get localNoKey => 'Local — pas de clé';

  @override
  String get activeCaps => 'ACTIF';

  @override
  String get apiKeyLabel => 'Clé API';

  @override
  String get keySaved => 'Clé API enregistrée';

  @override
  String get urlSaved => 'URL enregistrée';

  @override
  String get serverUrlLabel => 'URL du serveur';

  @override
  String get ollamaPhoneHint =>
      'Utilisez l\'IP de votre ordinateur pour vous connecter depuis un téléphone';

  @override
  String get modelLabel => 'MODÈLE';

  @override
  String get searching => 'Recherche...';

  @override
  String get findModels => 'Trouver des modèles';

  @override
  String get searchModelHint => 'Rechercher un modèle (qwen, gemini, free...)';

  @override
  String get customModelHint => 'Ou saisissez le nom du modèle manuellement...';

  @override
  String modelInstalled(String name) {
    return 'Modèle défini sur $name';
  }

  @override
  String get modelsNotFound => 'Aucun modèle trouvé.';

  @override
  String get available => 'Disponible';

  @override
  String get quotaLimit => 'Limite de quota';

  @override
  String get unavailable => 'Indisponible';

  @override
  String get availableCaps => 'DISPONIBLE';

  @override
  String get activateProvider => 'Activer le fournisseur';

  @override
  String providerActivated(String name) {
    return '$name activé';
  }

  @override
  String get send => 'Envoyer';

  @override
  String get acceptAll => 'Acceptez tout';

  @override
  String get rejectAll => 'Rejeter tout';

  @override
  String get projectAnalysis => 'Analyse du projet';

  @override
  String problemsFound(int count, int errors, int warnings) {
    return 'Problèmes trouvés : $count';
  }

  @override
  String get fixWithAi => 'Corriger avec l\'IA';

  @override
  String runningCommand(String command) {
    return 'EXÉCUTION DE LA COMMANDE';
  }

  @override
  String applyingChange(String path) {
    return 'Application de la modification : $path...';
  }

  @override
  String fileSuccessfullyWritten(String path) {
    return 'Fichier écrit avec succès.';
  }

  @override
  String fileSuccessfullyDeleted(String path) {
    return 'Fichier supprimé avec succès.';
  }

  @override
  String commandExecutedResult(String command, String result) {
    return 'Commande exécutée.';
  }

  @override
  String commandSentToTerminal(String command) {
    return 'Commande envoyée au terminal.';
  }

  @override
  String unknownActionType(String type) {
    return 'Type d\'action inconnu : $type';
  }

  @override
  String failedToApplyAction(String error) {
    return 'Échec de l\'application de l\'action : $error';
  }

  @override
  String get noErrorsFound => 'Aucune erreur trouvée';

  @override
  String get noErrorsDescription => 'Aucun problème ou avertissement trouvé.';

  @override
  String get closeProject => 'Fermer le projet';

  @override
  String get closeProjectConfirm =>
      'Êtes-vous sûr de vouloir fermer ce projet ?';

  @override
  String get sortByName => 'Par nom';

  @override
  String get sortBySize => 'Par taille';

  @override
  String get sortByDate => 'Par date';

  @override
  String get goToDefinition => 'Aller à la définition';

  @override
  String get documentation => 'Documentation';

  @override
  String get usages => 'Utilisations';

  @override
  String get cut => 'Couper';

  @override
  String get paste => 'Coller';

  @override
  String get selectAll => 'Tout sélectionner';

  @override
  String get line => 'Ligne';

  @override
  String get column => 'Colonne';

  @override
  String get info => 'Informations';

  @override
  String get ok => 'D\'ACCORD';

  @override
  String get problems => 'Problèmes';

  @override
  String get packages => 'Paquets';

  @override
  String get tools => 'Outils';

  @override
  String get searchFiles => 'Rechercher des fichiers...';

  @override
  String get imageLoadError => 'Erreur lors du chargement de l\'image';

  @override
  String get unsaved => 'Non enregistré';

  @override
  String get saved => 'Enregistré';

  @override
  String lineCol(int line, int col) {
    return 'Lig $line, Col $col';
  }

  @override
  String get noOpenFiles => 'Aucun fichier ouvert dans l\'éditeur';

  @override
  String get fileNotFoundOnDisk => 'Fichier non trouvé sur le disque';

  @override
  String parsingError(String error) {
    return 'Erreur d\'analyse : $error';
  }

  @override
  String get outlineEmptyOrUnsupported => 'Structure vide ou non supportée';

  @override
  String outlineHeader(String filename) {
    return 'Structure : $filename';
  }

  @override
  String get projectFolderNotFound => 'Dossier du projet non trouvé';

  @override
  String get rootFiles => '[Fichiers à la racine]';

  @override
  String scanningError(String error) {
    return 'Erreur de numérisation : $error';
  }

  @override
  String get deleteFileConfirmTitle => 'Supprimer le fichier';

  @override
  String deleteFileConfirmMessage(String name, String size) {
    return 'Êtes-vous sûr de vouloir supprimer ce fichier ?';
  }

  @override
  String get fileDeletedSuccess => 'Fichier supprimé avec succès';

  @override
  String deleteFileError(String error) {
    return 'Erreur de suppression : $error';
  }

  @override
  String get diskSpaceAnalysis => 'Analyse de l\'espace disque...';

  @override
  String get projectFolderEmpty => 'Dossier du projet vide';

  @override
  String get projectSize => 'Taille du projet :';

  @override
  String get folderDistribution => 'Répartition par dossiers';

  @override
  String get topHeavyFiles => 'Top 10 des fichiers volumineux';

  @override
  String get noHeavyFiles => 'Aucun fichier volumineux';

  @override
  String get searchPlaceholder => 'Rechercher dans le contenu...';

  @override
  String get searchCaseSensitive => 'Sensible à la casse';

  @override
  String get searchWholeWord => 'Mot entier';

  @override
  String get searchRegex => 'Expression régulière';

  @override
  String get searchInvalidRegex => 'Expression régulière invalide';

  @override
  String get searchNoMatches => 'Aucune correspondance trouvée';

  @override
  String searchMatchesFound(int matches, int files) {
    return 'Correspondances trouvées dans les fichiers';
  }

  @override
  String searchError(String error) {
    return 'Erreur de recherche : $error';
  }

  @override
  String get searchingInProgress => 'Recherche en cours...';

  @override
  String get searchPrompt => 'Entrez la requête de recherche';

  @override
  String get apkSigner => 'Signeur d\'APK';

  @override
  String get createKeystore => 'Créer un Keystore';

  @override
  String get stepSelectApk => 'Étape 1 : Sélectionner l\'APK';

  @override
  String get selectApk => 'Sélectionner l\'APK';

  @override
  String get selectCustomPath => 'Spécifier un chemin personnalisé...';

  @override
  String get apkPathHint => 'Chemin complet vers le fichier APK';

  @override
  String get stepSelectKeystore => 'Étape 2 : Sélectionner le Keystore';

  @override
  String get selectKeystore => 'Sélectionner le Keystore';

  @override
  String get keystorePathHint =>
      'Chemin complet vers le fichier .jks/.keystore';

  @override
  String get stepSignSettings => 'Étape 3 : Paramètres de signature';

  @override
  String get keystorePassword => 'Mot de passe du Keystore';

  @override
  String get keyAlias => 'Alias de clé';

  @override
  String get keyAliasPassword => 'Mot de passe de l\'alias de clé';

  @override
  String get outputApkName => 'Nom du fichier APK de sortie';

  @override
  String get signApkButton => 'Signer l\'APK';

  @override
  String get install => 'Installer';

  @override
  String get refreshProjectFiles => 'Actualiser les fichiers du projet';

  @override
  String get newKeystoreParams => 'Paramètres du nouveau Keystore';

  @override
  String get keystoreFilenameHint => 'Nom du fichier (ex. release.jks)';

  @override
  String get storePasswordHint =>
      'Mot de passe du Keystore (minimum 6 caractères)';

  @override
  String get keyAliasHint => 'Alias de la clé (ex. key)';

  @override
  String get developerInfoDn => 'Informations développeur (DN)';

  @override
  String get devNameCn => 'Nom et prénom (CN)';

  @override
  String get devUnitOu => 'Unité organisationnelle (OU)';

  @override
  String get devOrgO => 'Organisation (O)';

  @override
  String get devCityL => 'Ville ou localité (L)';

  @override
  String get devStateS => 'État ou province (S)';

  @override
  String get devCountryC => 'Code pays (C)';

  @override
  String get genKeystoreButton => 'Générer le Keystore';

  @override
  String get logSignGen => 'JOURNAL DE SIGNATURE ET GÉNÉRATION';

  @override
  String get clearLog => 'Effacer le journal';

  @override
  String get logPlaceholder => 'Le journal de signature s\'affichera ici.';

  @override
  String signProjectScanError(String error) {
    return 'Erreur de numérisation du projet : $error';
  }

  @override
  String signKeystoreSelected(String path) {
    return 'Keystore sélectionné : $path';
  }

  @override
  String signFilePickError(String error) {
    return 'Erreur de sélection du fichier : $error';
  }

  @override
  String get signNoOpenProject => 'Aucun projet ouvert';

  @override
  String get signNoApkSelected => 'Aucun APK sélectionné';

  @override
  String get signNoKeystoreSelected => 'Aucun Keystore sélectionné';

  @override
  String get signFillAllFields => 'Remplissez tous les champs de signature';

  @override
  String signApkProgress(String apk) {
    return 'Signature de l\'APK : $apk...';
  }

  @override
  String signKeyFile(String key, String alias) {
    return 'Fichier de clé : $key (alias : $alias)';
  }

  @override
  String get signRunningApksigner => 'Exécution d\'apksigner...';

  @override
  String get signVerifying => 'Vérification de la signature...';

  @override
  String get signSuccess => 'APK signé avec succès !';

  @override
  String get signVerifyFailed => 'Échec de la vérification de la signature.';

  @override
  String signError(String error) {
    return 'Erreur lors de la signature : $error';
  }

  @override
  String get genKeystoreFillFields =>
      'Remplissez les champs de génération de clé';

  @override
  String genKeystoreProgress(String name) {
    return 'Génération du Keystore : $name...';
  }

  @override
  String genKeystoreSuccess(String name) {
    return 'Keystore créé avec succès à : $name';
  }

  @override
  String get genKeystoreFailed => 'Échec de la création du Keystore.';

  @override
  String genKeystoreError(String error) {
    return 'Erreur lors de la génération du Keystore : $error';
  }

  @override
  String installApkProgress(String apk) {
    return 'Démarrage de l\'installation de l\'APK : $apk';
  }

  @override
  String installApkResult(String msg) {
    return 'Résultat de l\'installation : $msg';
  }

  @override
  String installApkNotFound(String path) {
    return 'Fichier APK non trouvé : $path';
  }

  @override
  String installApkError(String error) {
    return 'Erreur d\'installation : $error';
  }

  @override
  String get glassmorphismEffects => 'Effets de verre (Glassmorphism)';

  @override
  String get glassOpacity => 'Opacité du verre';

  @override
  String get backdropBlur => 'Flou d\'arrière-plan';

  @override
  String get editorFontFamily => 'Police de l\'éditeur';

  @override
  String get fontLigatures => 'Ligatures de police';

  @override
  String get fontLigaturesDescription =>
      'Activer les ligatures de police dans le code';

  @override
  String get selectFontFamily => 'Sélectionner la police';

  @override
  String get selectLanguage => 'Sélectionner la langue';

  @override
  String get format => 'Formater';

  @override
  String get liveShare => 'Partage en Direct';

  @override
  String get hostSession => 'Créer une Session';

  @override
  String get joinSession => 'Rejoindre la Session';

  @override
  String get stopSession => 'Arrêter la Session';

  @override
  String get disconnectSession => 'Se déconnecter';

  @override
  String get sessionActive => 'Session active';

  @override
  String get hostingAt => 'Hébergé sur :';

  @override
  String get connectedTo => 'Connecté à :';

  @override
  String get userName => 'Votre Nom';

  @override
  String get usersList => 'Participants';

  @override
  String get messagePlaceholder => 'Tapez un message...';

  @override
  String get connectError => 'Erreur de connexion';

  @override
  String get invalidAddress => 'Adresse invalide';

  @override
  String get joinLink => 'Adresse IP de la session';

  @override
  String get localIps => 'IPs Locales :';

  @override
  String get wasmPlugins => 'Extensions WASM';

  @override
  String get installPlugin => 'Installer l\'extension (.wasm)';

  @override
  String get noPluginsInstalled => 'Aucun plugin WASM installé';

  @override
  String get pluginEnabled => 'Extension activée';

  @override
  String get pluginDisabled => 'Extension désactivée';

  @override
  String get runWasmAction => 'Exécuter l\'action WASM';

  @override
  String get noActiveSelection =>
      'Aucun texte sélectionné. Appliquer à tout le fichier ?';

  @override
  String get applyToSelection => 'Appliquer à la sélection';

  @override
  String get applyToDocument => 'Appliquer au document';

  @override
  String get logs => 'Journaux';

  @override
  String get clearLogs => 'Effacer les logs';

  @override
  String get deletePlugin => 'Supprimer le plugin';

  @override
  String get resetToDefaults => 'Réinitialiser';

  @override
  String get welcomeTitle => 'Bienvenue !';

  @override
  String get welcomeSubtitle =>
      'Choisissez un projet sur lequel travailler ou créez-en un nouveau';

  @override
  String get lastActiveProject => 'Dernier projet actif';

  @override
  String get runTooltip => 'Lancer';

  @override
  String get actionsTooltip => 'Actes';

  @override
  String get packagesTooltip => 'Forfaits';

  @override
  String get extensionsAndTools => 'Extensions et Outils';

  @override
  String get searchExtensionsHint => 'Rechercher des extensions...';

  @override
  String get searchPubdevHint =>
      'Rechercher des bibliothèques sur pub.dev (ex. dio)...';

  @override
  String get tabAll => 'Tout';

  @override
  String get tabInstalled => 'Installé';

  @override
  String get tabLanguagesAndAi => 'Langues et IA';

  @override
  String get tabTools => 'Outils';

  @override
  String get tabBuild => 'Compiler';

  @override
  String get tabSdkPlatforms => 'Plateformes SDK';

  @override
  String get tabPubLibraries => 'Bibliothèques Pub';

  @override
  String get readyToBuildApk => 'Prêt à compiler l\'APK?';

  @override
  String get installAndroidSdkJava => 'Installer Android SDK et Java 17';

  @override
  String get sdkSetupDescription =>
      'Cela configurera le SDK, les compilateurs, zipalign, apksigner, optimisera les paramètres réseau de Gradle et préparera votre environnement pour la compilation de projets.';

  @override
  String get initializingDevEnvironment =>
      'Initialisation de l\'environnement de développement...';

  @override
  String get viewAction => 'Voir';

  @override
  String get startSdkSetup => 'Démarrer la configuration de l\'environnement';

  @override
  String get buildIssues => 'Problèmes de compilation?';

  @override
  String get restoreAndroidGradleEnv =>
      'Restaurer l\'environnement Android et Gradle';

  @override
  String get wrenchFixDescription =>
      'Corrige automatiquement les erreurs du démon AAPT2, définit les autorisations de projet correctes, restaure le binaire du compilateur de ressources et configure les threads Gradle.';

  @override
  String get runningWrenchFix =>
      'Exécution de la correction de l\'environnement de compilation...';

  @override
  String get startWrenchFix => 'Exécuter la correction (Wrench Fix)';

  @override
  String get statusInstalledCaps => 'INSTALLÉ';

  @override
  String get reinstallOrUpdateTooltip => 'Réinstaller / Mettre à jour';

  @override
  String updatingPackage(String name) {
    return 'Mise à jour de $name...';
  }

  @override
  String installingPackage(String name) {
    return 'Installation de $name...';
  }

  @override
  String get installAction => 'Installer';

  @override
  String get searchPubdevTitle => 'Rechercher des bibliothèques Flutter';

  @override
  String get searchPubdevDescription =>
      'Entrez le nom de la bibliothèque (ex. dio, bloc, riverpod) dans la recherche ci-dessus et appuyez sur Entrée';

  @override
  String loadError(String error) {
    return 'Erreur de chargement: $error';
  }

  @override
  String get addAction => 'Ajouter';

  @override
  String get openProjectToInstallLibraries =>
      'Veuillez d\'abord ouvrir un projet pour ajouter des bibliothèques.';

  @override
  String installingLibrary(String name) {
    return 'Installation de la bibliothèque $name...';
  }

  @override
  String importError(String error) {
    return 'Erreur d\'importation: $error';
  }

  @override
  String get filesImportedSuccessfully => 'Fichiers importés avec succès';

  @override
  String get dragFilesHereToImport =>
      'Faites glisser des fichiers ici pour les importer';

  @override
  String selectedCount(int count) {
    return 'Sélectionné: $count';
  }

  @override
  String get selectAllTooltip => 'Tout sélectionner';

  @override
  String get copyTooltip => 'Copier';

  @override
  String copiedCount(int count) {
    return 'Objets copiés: $count';
  }

  @override
  String get cutTooltip => 'Couper';

  @override
  String cutCount(int count) {
    return 'Objets coupés: $count';
  }

  @override
  String get zipTooltip => 'Compresser en ZIP';

  @override
  String get deleteTooltip => 'Supprimer';

  @override
  String foldersCount(int count) {
    return 'Dossiers: $count';
  }

  @override
  String get askAiAction => 'Demander à l\'IA';

  @override
  String get explainAiAction => 'IA: Expliquer';

  @override
  String get documentAiAction => 'IA: Documenter';

  @override
  String get testAiAction => 'IA: Générer des tests';

  @override
  String get optimizeAiAction => 'IA: Optimiser';

  @override
  String pasteCount(int count) {
    return 'Coller ($count)';
  }

  @override
  String get archiveNameHint => 'Nom de l\'archive';

  @override
  String get compressAction => 'Compresser';

  @override
  String get archiveCreatedSuccessfully => 'Archive créée avec succès !';

  @override
  String compressionError(String error) {
    return 'Erreur de compression: $error';
  }

  @override
  String get archiveExtractedSuccessfully => 'Archive extraite avec succès !';

  @override
  String extractionError(String error) {
    return 'Erreur d\'extraction: $error';
  }

  @override
  String get deleteSelectedTitle => 'Supprimer la sélection ?';

  @override
  String deleteSelectedConfirmation(int count) {
    return 'Êtes-vous sûr de vouloir supprimer $count éléments ?';
  }

  @override
  String get selectedElementsDeleted => 'Éléments sélectionnés supprimés !';

  @override
  String deleteError(String error) {
    return 'Erreur de suppression: $error';
  }

  @override
  String get filesPastedSuccessfully => 'Fichiers collés avec succès !';

  @override
  String pasteError(String error) {
    return 'Erreur de collage: $error';
  }

  @override
  String get repositoryNotFound => 'Dépôt non trouvé';

  @override
  String get initGitRepoDescription =>
      'Initialisez un dépôt Git local pour suivre les modifications.';

  @override
  String get initGitAction => 'Initialiser Git';

  @override
  String get gitConflicted => 'CONFLITS';

  @override
  String get gitStaged => 'INDEXÉ';

  @override
  String get gitModified => 'MODIFIÉ';

  @override
  String get gitUntracked => 'NON SUIVI';

  @override
  String get commitMessageHint => 'Message de commit...';

  @override
  String get resetChangesTitle => 'Réinitialiser les modifications ?';

  @override
  String get resetChangesConfirmation =>
      'Êtes-vous sûr de vouloir réinitialiser définitivement toutes les modifications non validées dans ce fichier ?';

  @override
  String get resetAction => 'Réinitialiser';

  @override
  String get changesReset => 'Modifications réinitialisées';

  @override
  String resetError(String error) {
    return 'Erreur de réinitialisation: $error';
  }

  @override
  String get normalView => 'Vue normale';

  @override
  String get splitView => 'Vue fractionnée (Side-by-Side)';

  @override
  String get stagedMessage => 'Fichier indexé';

  @override
  String get unstagedMessage => 'Fichier désindexé';

  @override
  String stageError(String error) {
    return 'Erreur d\'indexation: $error';
  }

  @override
  String get failedToLoadChanges => 'Échec du chargement des modifications';

  @override
  String get noChanges => 'Aucune modification';

  @override
  String get fileIdenticalToHead => 'Ce fichier est identique à HEAD';

  @override
  String get runTerminalTooltip => 'Lancer';

  @override
  String get restartTerminalTooltip => 'Redémarrer';

  @override
  String get consoleSubTab => 'Console';

  @override
  String get signApkSubTab => 'Signer l\'APK';

  @override
  String get copiedToClipboard => 'Copié dans le presse-papiers';

  @override
  String get back => 'Retour';

  @override
  String get tryChangingSearchQuery =>
      'Essayez de modifier la requête de recherche';

  @override
  String get incomingBranch => 'Branche entrante';

  @override
  String get resolveConflictsBeforeSaving =>
      'Veuillez résoudre tous les conflits avant d\'enregistrer !';

  @override
  String get fileSavedAndStaged =>
      'Fichier enregistré avec succès et indexé dans Git';

  @override
  String saveError(String error) {
    return 'Erreur d\'enregistrement : $error';
  }

  @override
  String get acceptMerge => 'Accepter la fusion';

  @override
  String get errorLoadingConflictFile =>
      'Erreur lors du chargement du fichier de conflit';

  @override
  String get conflictsNotFound => 'Aucun conflit trouvé';

  @override
  String get noConflictMarkersFound =>
      'Aucun marqueur de conflit Git standard trouvé dans ce fichier.';

  @override
  String get backToGit => 'Retour à Git';

  @override
  String get conflictBlock => 'Bloc de conflit';

  @override
  String get currentChangesOurs => 'Modifications actuelles (Ours / HEAD)';

  @override
  String incomingChanges(String branch) {
    return 'Modifications entrantes ($branch)';
  }

  @override
  String get useThisVersion => 'Utiliser cette version';

  @override
  String get mergeResultEditable => 'Résultat de la fusion (Modifiable)';

  @override
  String get chooseVersionOrWriteHint =>
      'Choisissez l\'une des versions ci-dessus ou écrivez votre propre résolution...';

  @override
  String get markAsResolvedHint =>
      '* Pour marquer ce bloc comme résolu, saisissez ou choisissez du texte.';

  @override
  String get emptyLabel => '(Vide)';

  @override
  String get stageAction => 'Index';

  @override
  String get unstageAction => 'Désindexer';

  @override
  String get cursorColor => 'COULEUR DU CURSEUR';

  @override
  String get or => 'OU';

  @override
  String get ipCopiedToClipboard => 'IP copiée dans le presse-papiers';

  @override
  String editingFile(String file) {
    return 'Modification : $file';
  }

  @override
  String get viewingProject => 'Visualisation du projet';

  @override
  String get noProblemsFound =>
      'Aucun problème trouvé dans l\'espace de travail';

  @override
  String get problemsList => 'Liste des problèmes';

  @override
  String get sendToAi => 'Envoyer à l\'IA';

  @override
  String get helpMeFixErrors =>
      'Veuillez m\'aider à corriger les erreurs de compilation suivantes dans mon projet :';

  @override
  String lineColumn(int line, int col) {
    return 'Ligne $line, Colonne $col';
  }

  @override
  String get decreaseFontSize => 'Diminuer la taille de la police';

  @override
  String get increaseFontSize => 'Augmenter la taille de la police';

  @override
  String get undo => 'Annuler';

  @override
  String get redo => 'Rétablir';

  @override
  String get moveLeft => 'Déplacer à gauche';

  @override
  String get moveUp => 'Déplacer vers le haut';

  @override
  String get moveDown => 'Déplacer vers le bas';

  @override
  String get moveRight => 'Déplacer à droite';

  @override
  String get edit => 'Modifier';

  @override
  String get packagesAndEnv => 'Forfaits et environnement';

  @override
  String packagesInstalledCount(int count, int total) {
    return 'Installés : $count/$total';
  }

  @override
  String get flutterProject => 'Projet Flutter';

  @override
  String get pythonProject => 'Projet Python';

  @override
  String get nodejsProject => 'Projet Node.js';

  @override
  String get dartProject => 'Projet Dart';

  @override
  String get webProject => 'Projet Web';

  @override
  String get androidProject => 'Projet Android';

  @override
  String get rustProject => 'Projet Rust';

  @override
  String get genericProject => 'Projet';

  @override
  String get runPC => 'Exécuter (PC)';

  @override
  String get runMob => 'Exécuter (Mobile)';

  @override
  String get startServer => 'Démarrer le serveur';

  @override
  String get buildAPK => 'Créer l\'APK';

  @override
  String get startTheProject => 'Démarrer le projet';

  @override
  String get outputCopied => 'Sortie copiée';

  @override
  String get console => 'Console';

  @override
  String get signApk => 'Signer l\'APK';

  @override
  String get buildPC => 'Créer (PC)';

  @override
  String get resetPlugins => 'Réinitialiser les plugins';

  @override
  String get resetPluginsConfirmation =>
      'Cela supprimera tous les plugins personnalisés installés et restaurera les plugins par défaut. Continuer ?';

  @override
  String get resetPluginsTitle => 'Réinitialiser les plugins ?';

  @override
  String get installWasm => 'Installer .wasm';

  @override
  String get availableActions => 'Actions disponibles :';

  @override
  String get logsTerminal => 'Terminal de logs';

  @override
  String get noLogsCaptured => 'Aucun log capturé pour le moment';

  @override
  String get installWasmPluginTitle => 'Installer le plugin WASM';

  @override
  String get selectWasmFile => 'Sélectionner le fichier .wasm';

  @override
  String get pluginName => 'Nom du plugin';

  @override
  String get nameRequired => 'Le nom est obligatoire';

  @override
  String get pluginDescription => 'Description';

  @override
  String get descriptionRequired => 'La description est obligatoire';

  @override
  String get exposedActions => 'Actions exposées';

  @override
  String get add => 'Ajouter';

  @override
  String get pickWasmFileFirst => 'Veuillez d\'abord choisir un fichier .wasm';

  @override
  String get pluginInstalledSuccessfully => 'Plugin installé avec succès';

  @override
  String failedToInstall(String error) {
    return 'Échec de l\'installation : $error';
  }

  @override
  String get mcpServersTitle => 'Modules IA : serveurs MCP';

  @override
  String activeServers(int count) {
    return 'Serveurs actifs ($count)';
  }

  @override
  String get repository => 'Dépôt';

  @override
  String get noMcpServers => 'Aucun serveur MCP ajouté';

  @override
  String get goToRepository => 'Aller au référentiel';

  @override
  String get addManually => 'Ajouter manuellement';

  @override
  String get addServerManually => 'Ajouter un serveur manuellement';

  @override
  String get installed => 'INSTALLÉ';

  @override
  String packageDetail(String detail) {
    return 'Contenu : $detail';
  }

  @override
  String authParam(String key) {
    return 'Paramètre d\'authentification : $key';
  }

  @override
  String enterValueFor(String key) {
    return 'Entrez la valeur pour $key';
  }

  @override
  String enterLabel(String label) {
    return 'Entrez $label.';
  }

  @override
  String installPreset(String name) {
    return 'Installer : $name';
  }

  @override
  String get serverName => 'Nom du serveur';

  @override
  String get exampleLocalSearch => 'Par exemple : recherche locale';

  @override
  String get connectionType => 'Type de connexion';

  @override
  String get stdioLocal => 'Stdio (processus local)';

  @override
  String get sseHttp => 'SSE (flux HTTP)';

  @override
  String get startCommand => 'Démarrer la commande';

  @override
  String get exampleStartCommand => 'Par exemple : node ou npx ou python3';

  @override
  String get argsSpace => 'Arguments (séparés par un espace)';

  @override
  String get searchFilesHint =>
      'Rechercher des fichiers... (tapez \"#\" pour les symboles)';

  @override
  String get searchSymbolsHint => 'Rechercher des symboles dans le code...';

  @override
  String get modeFiles => 'MODE : FICHIERS';

  @override
  String get modeSymbols => 'MODE : SYMBOLES';

  @override
  String resultsCount(int count) {
    return 'Résultats : $count';
  }

  @override
  String get noResults => 'Aucun résultat trouvé';

  @override
  String confirmDeleteMultiple(int count) {
    return 'Etes-vous sûr de vouloir supprimer les éléments $count ?';
  }

  @override
  String get archiveExtracted => 'Archive extraite avec succès !';

  @override
  String get archiveCreated => 'Archive créée avec succès !';

  @override
  String get compressToZip => 'Compresser en ZIP';

  @override
  String folderLabel(String name) {
    return 'Dossier';
  }

  @override
  String fileLabel(String name) {
    return 'Fichier : $name';
  }

  @override
  String get whatShouldAiDoFolder => 'Que devrait faire l’IA avec ce dossier ?';

  @override
  String get whatShouldAiDoFile => 'Que doit faire l’IA avec ce fichier ?';

  @override
  String get askAi => 'Demandez à l\'IA';

  @override
  String get askAiDesc => 'Chat interactif avec l\'assistant IA';

  @override
  String get explainStructure => 'IA : Expliquez la structure';

  @override
  String get explainStructureDesc => 'Résumé détaillé du code ou des dossiers';

  @override
  String get addDoc => 'IA : ajouter de la documentation';

  @override
  String get addDocDesc => 'Générer des docstrings et des commentaires';

  @override
  String get generateTests => 'IA : générer des tests';

  @override
  String get generateTestsDesc => 'Écrire des tests unitaires pour le code';

  @override
  String get optimizeCode => 'IA : optimiser';

  @override
  String get optimizeCodeDesc => 'Suggérer des améliorations de performances';

  @override
  String get newFileDesc => 'Créer un fichier dans ce dossier';

  @override
  String get newFolderDesc => 'Créer un sous-dossier';

  @override
  String get removeFromBookmarks => 'Supprimer des favoris';

  @override
  String get removeFromBookmarksDesc =>
      'Supprimer le fichier de l\'accès rapide';

  @override
  String get addToBookmarks => 'Ajouter aux favoris';

  @override
  String get addToBookmarksDesc => 'Épingler le fichier pour un accès rapide';

  @override
  String get copyDesc => 'Ajouter au presse-papier';

  @override
  String get cutDesc => 'Déplacer des fichiers';

  @override
  String get pasteDesc => 'Coller les éléments copiés';

  @override
  String get renameDesc => 'Changer le nom de l\'élément';

  @override
  String get extractZip => 'Extraire le code postal';

  @override
  String get extractZipDesc => 'Extraire les fichiers des archives';

  @override
  String get compressZip => 'Compresser en ZIP';

  @override
  String get compressZipDesc => 'Créer une archive ZIP';

  @override
  String get compressSelectedZip => 'Compresser la sélection en ZIP';

  @override
  String get compressSelectedZipDesc =>
      'Créer une archive à partir des éléments sélectionnés';

  @override
  String get deleteDesc => 'Suppression définitive';

  @override
  String get empty => 'vide';

  @override
  String get nameFolderHint => 'folder_name';

  @override
  String get nameFileHint => 'file_name.txt';

  @override
  String get itemMoved => 'Article déplacé avec succès';

  @override
  String moveError(String error) {
    return 'Erreur de déplacement : $error';
  }

  @override
  String get image => 'IMAGE';

  @override
  String get document => 'DOCUMENT';

  @override
  String get failedToLoadImage => 'Échec du chargement de l\'image';

  @override
  String failedToReadFile(String error) {
    return 'Échec de la lecture du fichier : $error';
  }

  @override
  String get aiSettings => 'Paramètres IA';

  @override
  String get provider => 'Fournisseur';

  @override
  String get model => 'Modèle';

  @override
  String get apiKey => 'Clé API';

  @override
  String get customBaseUrl => 'URL de base personnalisée';

  @override
  String defaultHint(String url) {
    return 'Par défaut : $url';
  }

  @override
  String get chatWithAi => 'CHATTER AVEC L\'IA';

  @override
  String get chatHistory => 'Historique des discussions';

  @override
  String get newChat => 'Nouvelle discussion';

  @override
  String get internetAccess => 'Accès Internet';

  @override
  String get mcpServers => 'Serveurs MCP';

  @override
  String get manualMode => 'Mode manuel';

  @override
  String get safeAutopilot => 'Pilote automatique sécurisé';

  @override
  String get fullAutonomy => 'Autonomie totale';

  @override
  String get agentsNotInstalled => 'Agents non installés';

  @override
  String get installGeminiCliInSettings =>
      'Installez gemini-cli dans les paramètres';

  @override
  String get stopAgent => 'ARRÊTER L\'AGENT';

  @override
  String get withChanges => 'avec des changements';

  @override
  String get attachOpenFile => 'Joindre un fichier ouvert';

  @override
  String get noHistoryFound => 'Aucun historique trouvé';

  @override
  String get untitled => 'Sans titre';

  @override
  String messagesCount(int count) {
    return 'Messages $count';
  }

  @override
  String get systemEnv => 'Environnement système';

  @override
  String get fixEnvironmentArm64 => 'Correction de l\'environnement (ARM64)';

  @override
  String get environment => 'Environnement';

  @override
  String get collapseAll => 'Réduire tout';

  @override
  String get elementMovedToRoot => 'Élément déplacé à la racine';

  @override
  String get bookmarks => 'Signets';

  @override
  String get noActiveWasmPlugins => 'Aucun plugin WASM actif';

  @override
  String get selectPluginAction => 'Sélectionnez l\'action du plugin';

  @override
  String get noSelection => 'Aucune sélection';

  @override
  String get applyPluginToFile =>
      'Appliquer l\'action du plugin à l\'ensemble du fichier ?';

  @override
  String get pluginExecutedSuccess => 'Plugin exécuté avec succès';

  @override
  String executionError(String error) {
    return 'Erreur d\'exécution : $error';
  }

  @override
  String get quickSearch => 'Recherche rapide (Ctrl+P)';

  @override
  String get saveTooltip => 'Sauvegarder';

  @override
  String get runWasmPlugin => 'Exécuter le plugin WASM';

  @override
  String get aiChat => 'Chat IA';

  @override
  String get home => 'Maison';

  @override
  String get pendingDiff => 'En attente de différence';

  @override
  String get keep => 'Garder';

  @override
  String get reject => 'Rejeter';

  @override
  String get keepAll => 'Gardez tout';

  @override
  String ranAction(String content) {
    return 'A couru : $content';
  }

  @override
  String get created => 'Créé';

  @override
  String get deleted => 'Supprimé';

  @override
  String get edited => 'Édité';

  @override
  String get taskExecution => 'Exécution des tâches';

  @override
  String stepNumber(int step, int total) {
    return 'Étape $step/$total';
  }

  @override
  String filesChangedCount(int count) {
    return '$count fichier(s)';
  }

  @override
  String commandsExecutedCount(int count) {
    return 'Commandes $count exécutées';
  }

  @override
  String get changesAccepted => 'Modifications acceptées et cachées';

  @override
  String undoneChanges(int count) {
    return 'Annulation des modifications du fichier $count';
  }

  @override
  String discardedFileChanges(String file) {
    return 'Modifications ignorées dans $file';
  }

  @override
  String get thinking => 'Pensée...';

  @override
  String get planner => 'PLANIFICATEUR';

  @override
  String get coder => 'CODEUR';

  @override
  String get validator => 'VALIDATEUR';

  @override
  String get aiAgentRole => 'AGENT IA';

  @override
  String get resubmit => 'Soumettre à nouveau';

  @override
  String get rollbackHistoryToStep =>
      'Historique de restauration et code à cette étape';

  @override
  String get confirmRollback => 'Confirmer la restauration';

  @override
  String get rollbackConfirmationText =>
      'Toutes les modifications de code apportées après ce message seront annulées et les messages suivants supprimés. Continuer?';

  @override
  String get yesRollback => 'Oui, restauration';

  @override
  String get changesApplied => 'Modifications appliquées';

  @override
  String get codeCopied => 'Code copié dans le presse-papier';

  @override
  String get outOfScope => 'Hors de portée !';

  @override
  String get low => 'Faible';

  @override
  String get medium => 'Moyen';

  @override
  String get high => 'Haut';

  @override
  String get applied => 'Appliqué';

  @override
  String get resolveConflictTooltip => 'Résoudre le conflit';

  @override
  String get panel1 => 'PANNEAU 1';

  @override
  String get panel2 => 'PANNEAU 2';

  @override
  String get localWebServer => 'Serveur Web local';

  @override
  String get webServerDesc =>
      'Démarrez le serveur Web pour prévisualiser les résultats de construction de votre projet directement dans l\'EDI.';

  @override
  String get startWebServer => 'Démarrer le serveur Web';

  @override
  String get stopWebServer => 'Arrêter le serveur Web';

  @override
  String get copyAll => 'Copier tout';

  @override
  String get clearTerminal => 'Effacer le terminal';

  @override
  String get openInExternalBrowser => 'Ouvrir dans un navigateur externe';

  @override
  String get search => 'Rechercher';

  @override
  String get structure => 'Structure';

  @override
  String get disk => 'Disque';

  @override
  String get plugins => 'Plugins';

  @override
  String get added => 'ajouté';

  @override
  String get removed => 'supprimé';

  @override
  String get modified => 'modifié';

  @override
  String selectedObjectsCount(int count) {
    return 'Objets sélectionnés: $count';
  }

  @override
  String get explainFolderPreset =>
      'Expliquer le but et la structure de ce dossier.';

  @override
  String get explainFilePreset =>
      'Expliquer en détail le but et la logique de fonctionnement de ce fichier.';

  @override
  String get addDocFolderPreset =>
      'Ajouter de la documentation, des docstrings et des commentaires détaillés au code dans tous les fichiers de ce dossier.';

  @override
  String get addDocFilePreset =>
      'Ajouter une documentation claire, des docstrings et des commentaires détaillés au code dans ce fichier.';

  @override
  String get generateTestsFolderPreset =>
      'Écrire des tests unitaires pour les fichiers de ce dossier.';

  @override
  String get generateTestsFilePreset =>
      'Écrire des tests unitaires complets pour le code de ce fichier.';

  @override
  String get optimizeFolderPreset =>
      'Analyser le code de ce dossier et suggérer des optimisations de performances et de lisibilité.';

  @override
  String get optimizeFilePreset =>
      'Analyser le code de ce fichier et suggérer des options pour optimiser les performances, la lisibilité et l\'architecture.';

  @override
  String get deleteSelected => 'Supprimer la sélection';

  @override
  String get manual => 'Manuel';

  @override
  String get autoSafe => 'Auto:Sécurisé';

  @override
  String get autoFull => 'Auto:Complet';

  @override
  String filesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'fichiers',
      one: 'fichier',
    );
    return '$count $_temp0';
  }

  @override
  String get localAiEngineTitle => 'MOTEUR D\'IA LOCALE';

  @override
  String get ollamaRunningLocally => 'Ollama fonctionne localement';

  @override
  String get ollamaRunningLocallyDesc =>
      'Assurez-vous qu\'Ollama fonctionne sur votre système. Vous pouvez le démarrer avec \"ollama serve\" et télécharger les modèles requis avec \"ollama pull <modèle>\".';

  @override
  String get lmStudioRunningLocally => 'LM Studio fonctionne localement';

  @override
  String get lmStudioRunningLocallyDesc =>
      'Assurez-vous que le serveur LM Studio fonctionne. Vous pouvez activer le Serveur Local dans l\'application LM Studio et charger le modèle requis.';

  @override
  String get ollamaNotDetected => 'Ollama non détecté';

  @override
  String get ollamaNotDetectedDesc =>
      'Installez Ollama sur votre appareil et assurez-vous qu\'il fonctionne. L\'URL peut être modifiée ci-dessus.';

  @override
  String get checkConnection => 'Vérifier la connexion';

  @override
  String get availableOllamaModels => 'MODÈLES OLLAMA DISPONIBLES';

  @override
  String get llamaServerInstallRequired =>
      'Installation de llama-server requise';

  @override
  String get llamaServerInstallRequiredDesc =>
      'Le moteur llama-server est requis pour exécuter des modèles d\'IA locaux. Cliquez sur le bouton ci-dessous pour l\'installer automatiquement.';

  @override
  String get installing => 'Installation...';

  @override
  String get installLlamaServerRuntime => 'Installer Llama Server Runtime';

  @override
  String get ollamaModelsTitle => 'MODÈLES OLLAMA';

  @override
  String get localAiModelsTitle => 'MODÈLES D\'IA LOCAUX';

  @override
  String get serverStatusAndControl => 'STATUT ET CONTRÔLE DU SERVEUR';

  @override
  String get downloadOllamaModelPrompt =>
      'Téléchargez au moins un modèle Ollama pour commencer.';

  @override
  String get downloadModelToStartServerPrompt =>
      'Téléchargez au moins un modèle ci-dessus pour démarrer le serveur local.';

  @override
  String get localLlamaServerLabel => 'Serveur local llama-server';

  @override
  String get connected => 'Connecté';

  @override
  String get runningPort8080 => 'En cours d\'exécution (port 8080)';

  @override
  String get starting => 'Démarrage...';

  @override
  String get stopped => 'Arrêté';

  @override
  String get start => 'Démarrer';

  @override
  String gbFormat(String size) {
    return '$size Go';
  }

  @override
  String ramGbFormat(String size) {
    return '~$size Go de RAM';
  }

  @override
  String get select => 'Sélectionner';

  @override
  String get download => 'Télécharger';

  @override
  String get refreshPreview => 'Actualiser l\'aperçu';

  @override
  String inFolder(String folder) {
    return 'dans $folder';
  }

  @override
  String get llamaServerBuiltIn => 'llama-server (intégré)';

  @override
  String get localAiDisplayName => 'IA locale';

  @override
  String get notRequired => 'non requis';

  @override
  String get mcpGithubDesc =>
      'Intégration avec les dépôts, tickets (issues) et PR sur GitHub.';

  @override
  String get mcpGoogleSearchDesc =>
      'Permet à l\'agent IA d\'effectuer des recherches Google en direct.';

  @override
  String get mcpFetchDesc =>
      'Télécharge des pages Web et les convertit automatiquement en Markdown.';

  @override
  String get mcpPostgresDesc =>
      'Connecter, lire la structure des tables et exécuter des requêtes SQL sur PostgreSQL.';

  @override
  String get mcpPostgresArg => 'Chaîne de connexion (postgresql://...)';

  @override
  String get mcpSqliteDesc =>
      'Connecter et inspecter les bases de données SQLite dans votre projet.';

  @override
  String get mcpSqliteArg => 'Chemin vers le fichier DB SQLite (ex: db.sqlite)';

  @override
  String get mcpMemoryDesc =>
      'Stockage sémantique de mémoire à long terme pour votre agent IA.';

  @override
  String get mcpBraveSearchDesc =>
      'Permet à l\'agent IA d\'effectuer des recherches Web à l\'aide de l\'API Brave.';

  @override
  String get mcpPuppeteerDesc =>
      'Automatisation du navigateur, génération de captures d\'écran, clics et scraping Web.';

  @override
  String get mcpFirecrawlDesc =>
      'Convertit n\'importe quel site Web en Markdown propre ou en JSON structuré.';

  @override
  String get mcpNotionDesc =>
      'Lire et modifier des pages, bases de données et commentaires dans Notion.';

  @override
  String get mcpSlackDesc =>
      'Permet de lire des canaux, de discuter et d\'envoyer des notifications dans Slack.';

  @override
  String get mcpGitDesc =>
      'Afficher les commits, comparer les versions, rechercher des commits et inspecter les fichiers localement via Git.';

  @override
  String get mcpGitlabDesc =>
      'Gérer les projets GitLab, les tickets, les PR et les pipelines de CI/CD.';

  @override
  String get mcpSentryDesc =>
      'Récupérer les journaux d\'erreurs et inspecter les plantages de votre application sur Sentry.';

  @override
  String get mcpAirtableDesc =>
      'Lire, créer et mettre à jour des enregistrements dans les bases de datos et tables Airtable.';

  @override
  String get mcpSequentialThinkingDesc =>
      'Organiser les réflexions de l\'agent IA pour une résolution structurée des problèmes.';

  @override
  String get phantomProcessesTitle => 'Processus fantômes (Android 12/13+)';

  @override
  String get phantomProcessesVersion =>
      'Configuration ADB requise pour une compilation stable';

  @override
  String get phantomProcessesError =>
      'Dans Android 12+, le tueur de processus système (Phantom Process Killer) interrompt les builds (Gradle/Java/Node/Dart) si la limite dépasse 32 processus actifs.\n\nPour le désactiver, exécutez via ADB sur votre PC :\n\nadb shell \"/system/bin/device_config put activity_manager max_phantom_processes 2147483647\"\n\nadb shell \"/system/bin/settings put global settings_enable_monitor_phantom_procs false\"';

  @override
  String androidJarCorruptError(String api) {
    return 'android.jar est corrompu ($api). Cliquez sur \"Corriger l\'environnement\" pour réinstaller.';
  }

  @override
  String get androidSdkPlatformsHealthy => 'android-35 / android-36 — sains';

  @override
  String checkFailed(String error) {
    return 'Échec de la vérification : $error';
  }

  @override
  String get analyzingTaskAndPlanning =>
      'Analyse de la tâche et planification...';

  @override
  String agentStepLimitExceeded(int limit) {
    return '🤖 Limite d\'étapes de l\'agent ($limit) dépassée. Autopilote arrêté.';
  }

  @override
  String get generatingCodeChanges => 'Génération des modifications de code...';

  @override
  String get executionPlanConstructed =>
      '📝 Plan d\'exécution construit. Transition vers le rôle de Coder...';

  @override
  String get verifyingImplementation =>
      'Vérification de la correction de l\'implémentation...';

  @override
  String blockedUnsafeActions(String blockedText) {
    return '❌ Actions non sécurisées bloquées hors de la portée de l\'espace de travail:\n$blockedText';
  }

  @override
  String get awaitingApprovalHighRisk =>
      '⚠️ En attente d\'approbation: Actions à haut risque détectées ou l\'autopilote est restreint. Veuillez les approuver dans le panneau IA.';

  @override
  String autopilotStepSummary(
    int step,
    String actionsListText,
    String results,
  ) {
    return '🤖 Autopilote (étape $step): Auto-approbation des actions:\n$actionsListText\n\nRésultats:\n$results';
  }

  @override
  String get runningStaticAnalysis =>
      'Exécution de l\'analyse statique du projet (dart analyze)...';

  @override
  String agentFailedToFixErrors(int maxAttempts, String errorReport) {
    return '⚠️ L\'agent n\'a pas réussi à corriger les erreurs après $maxAttempts tentatives.\n\n**Erreurs restantes:**\n$errorReport\n\nVeuillez décrire le problème ou le corriger manuellement.';
  }

  @override
  String get fixingCompilationErrors =>
      'Correction des erreurs de compilation...';

  @override
  String readingFile(String path) {
    return 'Lecture du fichier $path...';
  }

  @override
  String savingFile(String path) {
    return 'Enregistrement du fichier $path...';
  }

  @override
  String deletingFile(String path) {
    return 'Suppression du fichier $path...';
  }

  @override
  String runningCommandStatus(String command) {
    return 'Exécution de la commande \"$command\"...';
  }

  @override
  String searchingCode(String query) {
    return 'Recherche dans le code: \"$query\"...';
  }

  @override
  String listingDirectory(String path) {
    return 'Affichage du répertoire $path...';
  }

  @override
  String findingSymbols(String query) {
    return 'Recherche de symboles: \"$query\"...';
  }

  @override
  String searchingWeb(String query) {
    return 'Recherche sur le web: \"$query\"...';
  }

  @override
  String fetchingWebPage(String path) {
    return 'Téléchargement de la page web: $path...';
  }

  @override
  String get executingAction => 'Exécution de l\'action...';

  @override
  String runningCommandLabel(String command) {
    return '🤖 Exécution de la commande: $command...';
  }

  @override
  String applyingChangeLabel(String path) {
    return '🤖 Application du changement: $path...';
  }

  @override
  String commandSentToTerminalLabel(String command) {
    return '🤖 Commande \"$command\" envoyée au terminal.';
  }

  @override
  String runningCommandResultLabel(String command, String result) {
    return 'Commande \"$command\" exécutée. Résultat:\n$result';
  }

  @override
  String fileNotFound(String path) {
    return 'Fichier non trouvé: $path';
  }

  @override
  String fileContentsHeader(String path, int lineCount, String truncated) {
    return 'Contenu du fichier `$path` ($lineCount lignes):\n\n```\n$truncated\n```';
  }

  @override
  String fileTruncatedSuffix(int lineCount) {
    return '... [tronqué à 8000 caractères de $lineCount lignes]';
  }

  @override
  String get safetyGuardFileOutsideWorkspace =>
      'Erreur: Tentative de modification de fichier en dehors de la portée du projet.';

  @override
  String get commandRefPathOutsideWorkspace =>
      'Erreur de sécurité: La commande fait référence à un chemin en dehors de la portée du projet.';

  @override
  String commandBlockedUnsafe(String blocked) {
    return 'Erreur de sécurité: La commande contient une instruction bloquée \"$blocked\".';
  }

  @override
  String aiSearchNoMatches(String query) {
    return 'Aucune correspondance trouvée pour \"$query\".';
  }

  @override
  String aiSearchMatchesFound(int matchCount, String query, String results) {
    return 'Trouvé $matchCount correspondances pour \"$query\":\n\n$results';
  }

  @override
  String searchSymbolsNoMatches(String query) {
    return 'Aucun symbole trouvé correspondant à \"$query\".';
  }

  @override
  String searchSymbolsMatchesFound(int count, String query, String results) {
    return 'Trouvé $count symboles correspondant à \"$query\":\n\n$results';
  }

  @override
  String searchSymbolsItem(String type, String name, String path, int line) {
    return '- [$type] $name (fichier: $path, ligne: $line)';
  }

  @override
  String directoryNotFound(String path) {
    return 'Répertoire non trouvé: $path';
  }

  @override
  String get directoryEmpty => 'Le répertoire est vide.';

  @override
  String directoryContentsHeader(String items) {
    return 'Contenu du répertoire:\n\n$items';
  }

  @override
  String get mcpMissingParams =>
      'Erreur: Le nom du serveur MCP ou de l\'outil n\'est pas spécifié.';

  @override
  String unknownAction(String type) {
    return 'Type d\'action inconnu: $type';
  }

  @override
  String failedToApplyActionWithError(String error) {
    return 'Échec de l\'application de l\'action: $error';
  }

  @override
  String get searchQueryEmpty => 'Erreur: La requête de recherche est vide.';

  @override
  String get workspaceNotFound => 'Erreur: Espace de travail introuvable.';

  @override
  String get webPreviewStopped => 'Aperçu Web arrêté';

  @override
  String get webPreviewStartInstructions =>
      'Démarrez le serveur et cliquez sur le bouton de lecture.';

  @override
  String get modelDescQwen1_5b =>
      'Modèle optimisé pour le codage. Très rapide, adapté à tous les appareils.';

  @override
  String get modelDescQwen7b =>
      'Modèle puissant pour les tâches de codage complexes. Nécessite un appareil performant.';

  @override
  String get modelDescLlama1b =>
      'Modèle de langage léger de Meta. Vitesse d\'exécution élevée.';

  @override
  String get modelDescLlama3b =>
      'Modèle équilibré de Meta. Bonne compréhension du contexte.';

  @override
  String get modelDescOllamaQwen1_5b =>
      'Modèle de codage léger et rapide d\'Alibaba.';

  @override
  String get modelDescOllamaQwen7b =>
      'Modèle puissant pour un large éventail de tâches de programmation.';

  @override
  String get modelDescOllamaLlama1b =>
      'Modèle compact de Meta, idéal pour les tâches légères.';

  @override
  String get modelDescOllamaLlama3b =>
      'Modèle équilibré de Meta pour les tâches générales et les dialogues.';

  @override
  String get modelDescOllamaDeepseek1_3b =>
      'Modèle de codage spécialisé de DeepSeek.';

  @override
  String get modelDescOllamaDeepseek6_7b =>
      'Modèle de codage hautement efficace de DeepSeek.';

  @override
  String get modelDescOllamaMistral7b =>
      'Modèle polyvalent d\'usage général avec une bonne compréhension du code.';

  @override
  String get modelDescOllamaGemma2b =>
      'Modèle compact efficace et précis de Google.';

  @override
  String get modelDescOllamaGemma9b =>
      'Modèle de langage puissant d\'usage général de Google.';

  @override
  String collabSessionCreated(int port) {
    return 'Session créée sur le port $port.';
  }

  @override
  String collabSessionCreateError(String error) {
    return 'Erreur lors de la création de la session : $error';
  }

  @override
  String collabUserDisconnected(String name) {
    return 'L\'utilisateur $name s\'est déconnecté.';
  }

  @override
  String collabConnectError(String url, String error) {
    return 'Erreur de connexion à $url : $error';
  }

  @override
  String get collabConnectionLost => 'Connexion à la session perdue.';

  @override
  String collabUserJoined(String name) {
    return 'L\'utilisateur $name a rejoint la session.';
  }

  @override
  String get collabJoinedAsGuest =>
      'Vous avez rejoint la session en tant qu\'invité.';

  @override
  String collabUserLeft(String name) {
    return 'L\'utilisateur $name a quitté la session.';
  }

  @override
  String get webPreviewNotSupported =>
      'L\'aperçu web n\'est pas pris en charge sur cette plateforme';

  @override
  String get webPreviewNotSupportedDesc =>
      'L\'affichage WebView intégré n\'est pas pris en charge sur cette plateforme. Utilisez le bouton en haut à droite pour l\'ouvrir dans un navigateur externe.';

  @override
  String get debugger => 'Débogueur';

  @override
  String get startDebugging => 'Lancer le débogage';

  @override
  String get stopDebugging => 'Arrêter le débogage';

  @override
  String get continue_ => 'Continuer';

  @override
  String get stepOver => 'Passer';

  @override
  String get stepIn => 'Entrer';

  @override
  String get stepOut => 'Sortir';

  @override
  String get pause => 'Pause';

  @override
  String get restart => 'Redémarrer';

  @override
  String get callStack => 'Pile d\'appels';

  @override
  String get variables => 'Variables';

  @override
  String get breakpoints => 'Points d\'arrêt';

  @override
  String get output => 'Sortie';

  @override
  String get launchConfiguration => 'Configuration de lancement';

  @override
  String get programToDebug => 'Programme à déboguer';

  @override
  String get noStackFrames => 'Pas de pile d\'appels';

  @override
  String get noVariables => 'Pas de variables';

  @override
  String get noOutput => 'Pas de sortie';

  @override
  String get localModels => 'Modèles locaux';

  @override
  String get all => 'Tous';

  @override
  String get downloaded => 'Téléchargés';

  @override
  String get vision => 'Vision';

  @override
  String get uncensored => 'Non censuré';

  @override
  String get noModelsFound => 'Aucun modèle trouvé';

  @override
  String get unload => 'Décharger';

  @override
  String get load => 'Charger';

  @override
  String get attachImage => 'Joindre une image';

  @override
  String get modeChat => 'Chat';

  @override
  String get modeRefactor => 'Refactoriser';

  @override
  String get modeAutopilot => 'Pilote automatique';

  @override
  String get quickPromptRefactor => 'Refactoriser';

  @override
  String get quickPromptRefactorText => 'Refactoriser ce code';

  @override
  String get quickPromptExplain => 'Expliquer';

  @override
  String get quickPromptExplainText => 'Expliquez comment fonctionne ce code';

  @override
  String get quickPromptFixErrors => 'Corriger les erreurs';

  @override
  String get quickPromptFixErrorsText =>
      'Rechercher et corriger les erreurs dans ce code';

  @override
  String get quickPromptOptimize => 'Optimiser';

  @override
  String get quickPromptOptimizeText => 'Optimiser les performances de ce code';

  @override
  String get quickPromptWriteTests => 'Écrire des tests';

  @override
  String get quickPromptWriteTestsText =>
      'Écrire des tests unitaires pour ce code';

  @override
  String get actionReadingFile => 'Lecture du fichier';

  @override
  String get actionViewingFolder => 'Exploration du dossier';

  @override
  String get actionSearchingCode => 'Recherche dans le code';

  @override
  String get actionFindingSymbol => 'Recherche de symbole';

  @override
  String get actionCreatingFile => 'Création du fichier';

  @override
  String get actionEditingFile => 'Édition du fichier';

  @override
  String get actionDeletingFile => 'Suppression du fichier';

  @override
  String get actionRunningCommand => 'Exécution de la commande';

  @override
  String get actionWebSearch => 'Recherche sur le web';

  @override
  String get actionFetchingPage => 'Chargement de la page';

  @override
  String get actionMcpTool => 'Outil MCP';

  @override
  String get actionExecuting => 'Exécution de l\'action';

  @override
  String get sessionRestored => 'Session restaurée';

  @override
  String sessionRestoredDetail(int count, int files) {
    return '$count messages chargés depuis `.quantum/chat_history.json`.\nMémoire de l\'agent : $files fichiers en contexte.\nReprenez là où vous en étiez.';
  }

  @override
  String get signInWithGitHub => 'Se connecter avec GitHub';

  @override
  String get gitHubToken => 'Jeton d\'accès personnel GitHub';

  @override
  String get gitHubTokenHint =>
      'Collez le GitHub Personal Access Token (avec autorisations repo)';

  @override
  String get connectGitHubDesc =>
      'Connectez-vous pour parcourir vos dépôts, cloner des projets et lancer la compilation cloud.';

  @override
  String get cloneAndOpen => 'Cloner et ouvrir';

  @override
  String get cloningRepository => 'Clonage du dépôt...';

  @override
  String repoClonedSuccess(String path) {
    return 'Dépôt cloné avec succès dans $path';
  }

  @override
  String get cloneFailed =>
      'Échec du clonage du dépôt. Vérifiez la connexion ou les autorisations du jeton.';

  @override
  String get cloudBuildApk => 'Publier & Compiler l\'APK dans le Cloud';

  @override
  String get cloudBuildApkDesc =>
      'Créez une étiquette de version, poussez les modifications et déclenchez GitHub Actions pour compiler l\'APK.';

  @override
  String get releaseTagName => 'Étiquette de version';

  @override
  String get releaseTagNameHint => 'ex. v1.0.0';

  @override
  String get releaseCommitMsg => 'Message de commit';

  @override
  String get releaseCommitMsgHint => 'ex. chore: préparer la version v1.0.0';

  @override
  String get releaseNotes => 'Notes de version / Quoi de neuf';

  @override
  String get releaseNotesHint =>
      'Décrivez ce qui a été ajouté, corrigé ou amélioré...';

  @override
  String get publishReleaseBtn => 'Publier la version & compiler l\'APK';

  @override
  String get releasingAndPushing =>
      'Création du tag et envoi vers GitHub Actions...';

  @override
  String releaseTriggeredSuccess(String tag) {
    return 'Version $tag créée et envoyée ! Compilation APK lancée sur GitHub Actions.';
  }

  @override
  String releaseTriggerFailed(String error) {
    return 'Échec de l\'envoi de la version : $error';
  }

  @override
  String get setupCiCdWorkflow =>
      'Ajouter le workflow CI/CD de compilation Cloud';

  @override
  String get setupCiCdWorkflowSuccess =>
      'Workflow APK GitHub Actions ajouté (.github/workflows/build-apk.yml) !';

  @override
  String get sessionsTitle => 'SÉANCES';

  @override
  String get sessionRunning => 'En cours';

  @override
  String get sessionExited => 'Arrêté';

  @override
  String get newSession => 'Nouvelle session';

  @override
  String get terminalMenu => 'Menu du terminal';

  @override
  String get splitScreen => 'Diviser l\'écran';

  @override
  String get mergeScreen => 'Fusionner l\'écran';

  @override
  String get keepScreenOn => 'Garder l\'écran allumé';

  @override
  String get keepScreenOnActive => 'Écran allumé (actif)';

  @override
  String get interruptProcess => 'Interrompre (Ctrl+C)';

  @override
  String get selectTextInTerminal => 'Sélectionner du texte dans le terminal';

  @override
  String get closeSelection => 'Fermer ✕';

  @override
  String get keypadKb => 'Clavier';

  @override
  String get keypadMore => 'Plus';

  @override
  String get installApk => 'Installer l\'APK';

  @override
  String get projectSync => 'Synchronisation du projet';

  @override
  String get projectSynced => 'Projet synchronisé';

  @override
  String get syncFailed => 'Échec de la synchronisation';

  @override
  String get syncing => 'Synchronisation...';

  @override
  String get shareProjectSyncLogs => 'Quantum IDE - Journal de synchronisation';

  @override
  String get files => 'Fichiers';

  @override
  String get editor => 'Éditeur';

  @override
  String get closeOthers => 'Fermer les autres';

  @override
  String get closeToRight => 'Fermer à droite';

  @override
  String get copyPath => 'Copier le chemin';

  @override
  String get insert => 'Insérer';

  @override
  String get addCustomMcp => 'Ajouter un MCP personnalisé';

  @override
  String get unifiedThemeTitle => 'Thème unifié (Terminal + Éditeur + IDE)';

  @override
  String get unifiedThemeSubtitle =>
      'Appliquer la palette du terminal à l\'éditeur et à l\'interface';

  @override
  String get palettesAndPresets =>
      'Palettes, arrière-plan et préréglages (Conduit)';

  @override
  String get codeCrafterEngine => 'Moteur Flutter CodeCrafter';

  @override
  String get codeCrafterEngineSubtitle =>
      'Utiliser l\'éditeur flutter_code_crafter (LSP, pliage, points d\'arrêt, IA)';

  @override
  String get thinkingAgent => 'Réflexions de l\'agent';

  @override
  String get thinkingNow => 'Réflexion…';

  @override
  String get generatingResponse => 'Génération de la réponse…';

  @override
  String get runningAgentStep => 'Exécution de l\'étape…';

  @override
  String get exploredLabel => 'Exploré';

  @override
  String get acceptFile => 'Accepter le fichier';

  @override
  String get revertFile => 'Annuler les modifications';

  @override
  String conduitPreviewTitle(String label) {
    return 'Aperçu : $label';
  }

  @override
  String get conduitTabTerminal => 'Terminal';

  @override
  String get conduitTabCode => 'Code';

  @override
  String get conduitTabApp => 'Application';

  @override
  String get conduitAppearanceTitle => 'Apparence du terminal (Conduit)';

  @override
  String get conduitAppearanceSubtitle =>
      'Choisissez la palette, la police et la taille du texte. Le pincement à deux doigts est aussi pris en charge.';

  @override
  String get conduitQuickPresets => 'Préréglages rapides (1 clic)';

  @override
  String conduitFontSizeLabel(String size) {
    return 'Taille de police : $size';
  }

  @override
  String get conduitFontLabel => 'Police';

  @override
  String get conduitHardwareKeyboardTitle =>
      'Clavier physique (masquer à l\'écran)';

  @override
  String get conduitHardwareKeyboardSubtitle =>
      'Pour claviers USB / Bluetooth : ne pas afficher le clavier virtuel Android au toucher';

  @override
  String conduitPaletteAndBg(int count) {
    return 'Palette et fond du terminal ($count)';
  }

  @override
  String get keyboardSoundAndHaptic => 'Son et haptique';

  @override
  String get keyboardHapticTitle => 'Retour haptique';

  @override
  String get keyboardHapticSubtitle => 'Micro-vibration à chaque touche';

  @override
  String get keyboardSwitchProfileHeader => 'PROFIL DE SWITCHS CLAVIER';

  @override
  String get keyboardSwitchOffTitle => 'Désactivé';

  @override
  String get keyboardSwitchOffDesc => 'Silencieux';

  @override
  String get keyboardSwitchCherryDesc => 'Clic net et sonore';

  @override
  String get keyboardSwitchPandaDesc => 'Son tactile profond';

  @override
  String get keyboardSwitchLinearDesc => 'Frappe douce et silencieuse';

  @override
  String get keyboardDone => 'Terminé';

  @override
  String get networkInspectorTitle => 'Inspecteur réseau';

  @override
  String get networkClearRequests => 'Effacer les requêtes';

  @override
  String get networkHistoryCleared => 'Historique réseau effacé';

  @override
  String get networkSearchHint => 'Rechercher par URL ou chemin...';

  @override
  String get networkNoRequests => 'Aucune requête HTTP enregistrée';

  @override
  String get networkNoRequestsHint =>
      'Les requêtes effectuées via le client réseau apparaîtront ici';

  @override
  String get networkCurlCopied => 'Commande cURL copiée dans le presse-papiers';

  @override
  String get networkOverview => 'Aperçu';

  @override
  String get networkStatusLabel => 'Statut';

  @override
  String get networkDurationLabel => 'Durée';

  @override
  String get networkTimestampLabel => 'Horodatage';

  @override
  String get networkErrorLabel => 'Erreur';

  @override
  String get networkRequestHeaders => 'En-têtes de requête';

  @override
  String get networkRequestBody => 'Corps de requête';

  @override
  String get networkResponseHeaders => 'En-têtes de réponse';

  @override
  String get networkResponseBody => 'Corps de réponse';

  @override
  String get networkNoBody => 'Aucun corps';

  @override
  String get networkEmpty => 'Vide';

  @override
  String get adbUsbCheckDone => 'Vérification USB terminée';

  @override
  String get adbNoUsbDevices =>
      'Aucun périphérique USB physique détecté. Vérifiez le câble Type-C et activez OTG.';

  @override
  String get adbUsbDebuggingDisabled =>
      'Téléphone connecté en USB, mais le débogage USB est désactivé sur l\'autre appareil.';

  @override
  String get adbUsbConfirmPermission =>
      'Acceptez la boîte de dialogue Android d\'accès USB et appuyez à nouveau sur « Connecter USB ».';

  @override
  String get adbUsbOtgActive =>
      'Pont USB-OTG actif ! Confirmez le débogage (clé RSA) sur l\'autre téléphone.';

  @override
  String adbUsbOtgError(String error) {
    return 'Erreur USB OTG : $error';
  }

  @override
  String get adbProtocolFault =>
      'Erreur de protocole ADB :\n1. Désactivez le VPN sur le téléphone.\n2. Sous Android 11+, utilisez d\'abord « Appairer par code ».\n3. Le serveur ADB a été redémarré.';

  @override
  String adbConnectFailedDetail(String target) {
    return 'Échec de connexion à $target :\n1. Désactivez le VPN.\n2. Vérifiez que les deux téléphones sont sur le même Wi-Fi.\n3. Vérifiez que le débogage sans fil est actif.';
  }

  @override
  String get adbOutdatedNoPair =>
      'ADB obsolète (sans commande \'pair\' pour Android 11+). Mettez à jour ADB ci-dessous.';

  @override
  String adbUpgradeSuccess(String version) {
    return '✅ ADB mis à jour avec succès :\n$version';
  }

  @override
  String adbUpgradeError(String error) {
    return 'Erreur de mise à jour ADB : $error';
  }

  @override
  String get adbEnterIpPort =>
      'Indiquez l\'IP et le port (ex. 192.168.1.15:5555)';

  @override
  String adbWifiTimeout(String target) {
    return 'Délai dépassé pour $target. Vérifiez l\'IP, le port et l\'isolation AP.';
  }

  @override
  String adbResponsePrefix(String res) {
    return 'Réponse ADB : $res';
  }

  @override
  String get adbEnterIpPortAndCode =>
      'Indiquez IP:port et le code à 6 chiffres';

  @override
  String get adbPairedSuccess =>
      '✅ Appareil appairé ! Passez en « Connexion directe » et saisissez le port principal.';

  @override
  String adbPairTimeout(String target) {
    return 'Aucune réponse de $target lors de l\'appairage. Gardez la fenêtre du code ouverte.';
  }

  @override
  String adbReconnectDone(String id) {
    return 'Reconnexion de $id effectuée';
  }

  @override
  String get adbServerRestarted => 'Serveur ADB redémarré avec succès';

  @override
  String get adbNoTargetDevice =>
      'Aucun appareil cible sélectionné ou connecté';

  @override
  String get adbXiaomiRestricted =>
      'Erreur Xiaomi : activez « Installer via USB » dans les options développeur.';

  @override
  String get adbHostInstallAndroidOnly =>
      'L\'installation locale d\'APK n\'est prise en charge que sur Android';

  @override
  String adbHostInstallLaunched(String path) {
    return 'Installateur système Android lancé pour $path';
  }

  @override
  String adbEnvChecked(String version) {
    return '✅ ADB vérifié et prêt :\n$version';
  }

  @override
  String devtoolsMatchesCount(int count) {
    return '$count correspondances';
  }

  @override
  String get devtoolsMatchesFound => 'Correspondances trouvées :';

  @override
  String get devtoolsCopied => 'Copié !';

  @override
  String get devtoolsJsonFormatted => '✅ JSON valide formaté avec succès';

  @override
  String get devtoolsJsonMinified => '⚡ JSON minifié sur une seule ligne';

  @override
  String devtoolsJsonSyntaxError(String error) {
    return '❌ Erreur de syntaxe JSON : $error';
  }

  @override
  String get devtoolsJwtInvalidFormat =>
      'Format JWT invalide (3 parties séparées par des points attendues).';

  @override
  String devtoolsJwtDecodeError(String error) {
    return 'Erreur de décodage du jeton : $error';
  }

  @override
  String get devtoolsJwtPasteHint => 'Coller le jeton JWT';

  @override
  String devtoolsJwtExpired(String date) {
    return 'Jeton EXPIRÉ : $date';
  }

  @override
  String devtoolsJwtActiveUntil(String date) {
    return 'Jeton ACTIF jusqu\'au : $date';
  }

  @override
  String get devtoolsSourceText => 'Texte source';

  @override
  String get serversAndRun => 'Serveurs et exécution';

  @override
  String get sftpEnterHost => 'Saisissez l\'adresse du serveur (Hôte / IP)';

  @override
  String sftpConnectError(String error) {
    return 'Erreur de connexion SSH/SFTP : $error';
  }

  @override
  String sftpNavigateError(String error) {
    return 'Erreur de navigation : $error';
  }

  @override
  String get sftpDisconnect => 'Déconnecter';

  @override
  String get sftpConnectTitle => 'Connexion SFTP';

  @override
  String get sftpConnectSubtitle => 'Gestion distante des fichiers du serveur';

  @override
  String get sftpConnecting => 'Connexion...';

  @override
  String get sftpConnectButton => 'Se connecter au serveur';

  @override
  String get sftpFolder => 'Dossier';

  @override
  String sftpFileInfo(String name, String size) {
    return 'Fichier : $name ($size)';
  }

  @override
  String get commandPalette => 'Palette de commandes';

  @override
  String get formatCode => 'Formater le code';

  @override
  String get zenMode => 'Mode Zen';

  @override
  String get exitZenMode => 'Quitter Zen';

  @override
  String get editorCodeMode => 'Mode éditeur (Code)';

  @override
  String get markdownPreview => 'Aperçu Markdown';

  @override
  String get aiChatAgent => 'Agent de chat IA';

  @override
  String get saveCloseGoHome =>
      'Enregistrer, fermer le projet et revenir à l\'accueil';

  @override
  String get screenAndUsb => 'Écran et USB';

  @override
  String get nextGenIdeSubtitle =>
      'Environnement de développement nouvelle génération';

  @override
  String get systemMonitoring => 'SURVEILLANCE SYSTÈME';

  @override
  String get recentProjectsHeader => 'PROJETS RÉCENTS';

  @override
  String get noRecentProjects => 'Aucun projet récent';

  @override
  String get gitStatusHeader => 'STATUT GIT';

  @override
  String branchLabel(String branch) {
    return 'Branche : $branch';
  }

  @override
  String changedFilesCount(int count) {
    return 'Fichiers modifiés : $count';
  }

  @override
  String pathCopied(String name) {
    return 'Chemin copié : $name';
  }

  @override
  String get quickSnippets => 'Extraits de code rapides';

  @override
  String goToLineRange(int total) {
    return 'Aller à la ligne (1–$total)';
  }

  @override
  String get lineNumberHint => 'Numéro de ligne...';

  @override
  String get goToAction => 'Aller';

  @override
  String get cursorLeft => 'Curseur à gauche';

  @override
  String get cursorRight => 'Curseur à droite';

  @override
  String get findInFileShortcut => 'Rechercher dans le fichier (Ctrl+F)';

  @override
  String get colorPickerTooltip => 'Sélecteur de couleur';

  @override
  String get keyboardSoundTooltip => 'Son du clavier (ASMR)';

  @override
  String get cleanBuildCache => 'Nettoyer le cache de build';

  @override
  String get buildCacheAlreadyEmpty => 'Le cache de build est déjà vide';

  @override
  String get cleanBuildCacheTitle => 'Nettoyer le cache de build ?';

  @override
  String cleanBuildCacheConfirm(String size) {
    return 'Seuls les dossiers temporaires (build, .dart_tool, android/.gradle, android/app/build) seront supprimés.\n\nEspace libéré : $size\nLe code source du projet ne sera pas affecté.';
  }

  @override
  String cleanBuildCacheDone(String size) {
    return 'Cache de build nettoyé ($size)';
  }

  @override
  String get downloadFromGitMenu => 'Télécharger depuis Git (fichier/dossier)';

  @override
  String get insertAction => 'Insérer';

  @override
  String get minimizeWindow => 'Réduire';

  @override
  String get restoreWindow => 'Restaurer';

  @override
  String get fullscreenWindow => 'Plein écran';

  @override
  String get previewScreenMode => 'Écran';

  @override
  String get previewPhoneMode => 'Téléphone';

  @override
  String get previewTabletMode => 'Tablette';

  @override
  String get previewRotate => 'Pivoter';

  @override
  String get previewAuto => 'Auto';

  @override
  String get wakelockEnabledMsg =>
      'Écran maintenu allumé (pendant les builds/commandes)';

  @override
  String get wakelockDisabledMsg => 'Maintien de l\'écran désactivé';

  @override
  String get terminalAppearanceTooltip => 'Fond, palette et police';

  @override
  String get terminalHubTooltip =>
      'Quantum Terminal Hub (IA, Chemins, Processus)';

  @override
  String selectedCharsCount(int count) {
    return 'Caractères sélectionnés : $count';
  }

  @override
  String get selectTextHint =>
      'Sélectionnez le texte dans le terminal (appui long ou glisser)';

  @override
  String get emptyTerminalOutput => '(Sortie du terminal vide)';

  @override
  String get filterAll => 'Tout';

  @override
  String get filterErrors => 'Erreurs';

  @override
  String get filterWarnings => 'Avert.';

  @override
  String get filterInfo => 'Informations';

  @override
  String get errorCopied => 'Erreur copiée';

  @override
  String get webStatic => 'Web (Statique)';

  @override
  String get autoReloadLabel => 'Rechargement automatique';

  @override
  String get browserLabel => 'Navigateur';

  @override
  String get apkNotBuiltYet =>
      'L\'APK n\'est pas encore compilé. Cliquez d\'abord sur Build APK.';

  @override
  String get apkOutdatedTitle => 'APK obsolète';

  @override
  String apkOutdatedMessage(String fileName) {
    return 'Les fichiers du projet ont été modifiés depuis le dernier build APK ($fileName).\n\nIl est recommandé de recompiler. Installer l\'APK existant quand même ?';
  }

  @override
  String get installAnyway => 'Installer quand même';

  @override
  String installingApkWithoutAdb(String fileName, String size) {
    return 'Installation de $fileName ($size)...';
  }

  @override
  String installStartedNatively(String method) {
    return 'Installation démarrée nativement ($method)';
  }

  @override
  String installErrorMsg(String message) {
    return 'Erreur d\'installation : $message';
  }

  @override
  String get buildDoctorLabel => 'Docteur SDK';

  @override
  String get acceleratorsLabel => 'Accélérateurs';

  @override
  String get selectBuildLabel => 'Commandes Build ▾';

  @override
  String get buildCommandsTitle => 'Commandes de build';

  @override
  String get buildProfileTooltip => 'Profil de build';

  @override
  String get buildProfileTurbo => 'Turbo';

  @override
  String get buildProfileSafe => 'Sûr';

  @override
  String get buildProfileTurboDesc => 'Turbo (cache+moule)';

  @override
  String get buildProfileSafeDesc => 'Sûr (Anti-Crash)';

  @override
  String get buildWebToApk => 'Compiler APK (Web→APK)';

  @override
  String errorDiagnosticsCount(int count) {
    return 'Diagnostic d\'erreurs ($count)';
  }

  @override
  String tipPrefix(String tip) {
    return '💡 Conseil : $tip';
  }

  @override
  String get sendTextToPhoneTitle => 'Envoyer du texte au téléphone';

  @override
  String get enterTextToSendHint => 'Entrez le texte à envoyer...';

  @override
  String get sendAction => 'Envoyer';

  @override
  String get noCompiledApksFound =>
      'Aucun fichier APK compilé trouvé.\nCompilez d\'abord le projet avec « Build APK » dans le terminal.';

  @override
  String get installApkOnPhoneTitle => 'Installer l\'APK sur le téléphone';

  @override
  String get selectApkToInstallViaAdb =>
      'Sélectionnez un fichier à installer via USB/ADB :';

  @override
  String installingApkOnDevice(String name, String device) {
    return 'Installation de $name sur $device...';
  }

  @override
  String noLogcatEntriesForFilter(String level) {
    return 'Aucune entrée logcat pour le filtre $level';
  }

  @override
  String logcatFetchError(String error) {
    return 'Erreur de récupération logcat : $error';
  }

  @override
  String get wifiAdbConnectTitle => 'Connexion ADB Wi-Fi';

  @override
  String get directConnection => 'Connexion directe';

  @override
  String get pairingAndroid11 => 'Appairage (Android 11+)';

  @override
  String get ipAddressLabel => 'Adresse IP';

  @override
  String get pairingPortLabel => 'Port d\'appairage';

  @override
  String get portLabel => 'Port';

  @override
  String get pairingCode6Digits => 'Code d\'appairage (6 chiffres)';

  @override
  String get enterIpPortCodeError =>
      'Entrez l\'IP, le port d\'appairage et le code à 6 chiffres';

  @override
  String get enterIpPortError => 'Entrez l\'adresse IP et le port';

  @override
  String get pairingInProgress => 'Appairage en cours...';

  @override
  String connectingToTarget(String target) {
    return 'Connexion à $target...';
  }

  @override
  String pairingNextStepHint(String result) {
    return '$result\nEntrez maintenant le port principal de débogage Wi-Fi et appuyez sur « Connecter ».';
  }

  @override
  String get pairAction => 'Appairer';

  @override
  String get connectAction => 'Connecter';

  @override
  String get noDevicesConnected => 'Aucun appareil connecté';

  @override
  String get selectDevice => 'Sélectionner un appareil';

  @override
  String get connectUsbOtgTooltip => 'Connecter USB (câble OTG)';

  @override
  String get connectWifiTooltip => 'Connecter en Wi-Fi';

  @override
  String get installBuiltApkTooltip =>
      'Installer l\'APK compilé sur le téléphone';

  @override
  String get fixAdbTooltip => 'Réparer et vérifier ADB';

  @override
  String get refreshDevicesTooltip => 'Actualiser la liste des appareils';

  @override
  String get connectPhoneInstructionsTitle =>
      'Connectez votre téléphone par USB ou Wi-Fi';

  @override
  String get connectPhoneInstructionsBody =>
      'Pour afficher l\'écran, envoyer des clics et installer des APK sur un second téléphone :\n\n1. Reliez les téléphones avec un câble Type-C (OTG).\n2. Confirmez l\'invite Android « Autoriser l\'accès au périphérique USB ».\n3. Activez « Débogage USB » dans les options développeur du téléphone cible.\n4. Ou connectez-vous au même réseau Wi-Fi.';

  @override
  String get connectViaUsbOtg => 'Connecter via USB (OTG)';

  @override
  String get viaWifiAction => 'Par Wi-Fi';

  @override
  String get rsaConfirmationRequired => 'Confirmation de clé RSA requise';

  @override
  String get rsaConfirmationInstructions =>
      'Déverrouillez l\'écran du second téléphone.\nDans la boîte de dialogue Android, cochez « Toujours autoriser depuis cet ordinateur » et appuyez sur OK.';

  @override
  String get checkStatusAction => 'Vérifier le statut';

  @override
  String deviceOfflineTitle(String id) {
    return 'Téléphone hors ligne ($id)';
  }

  @override
  String get deviceOfflineInstructions =>
      'Rebranchez le câble Type-C ou appuyez sur Reconnecter USB.';

  @override
  String get reconnectUsbAction => 'Reconnecter USB';

  @override
  String capturingScreen(String title) {
    return 'Capture d\'écran $title...';
  }

  @override
  String get pauseStreamTooltip => 'Mettre en pause';

  @override
  String get resumeStreamTooltip => 'Reprendre le flux';

  @override
  String get takeScreenshotTooltip => 'Enregistrer une capture dans le projet';

  @override
  String screenshotSaved(String path) {
    return 'Capture enregistrée :\n$path';
  }

  @override
  String screenshotError(String error) {
    return 'Erreur de capture : $error';
  }

  @override
  String get refreshRateTooltip => 'Fréquence de rafraîchissement';

  @override
  String get fpsFast => '5 FPS (rapide)';

  @override
  String get fpsStandard => '2 FPS (standard)';

  @override
  String get fpsEco => '1 FPS (éco)';

  @override
  String get navBackTooltip => 'Retour';

  @override
  String get navHomeTooltip => 'Accueil';

  @override
  String get navRecentsTooltip => 'Récents';

  @override
  String get navTextInputTooltip => 'Saisie de texte';

  @override
  String get navVolumeDownTooltip => 'Volume -';

  @override
  String get navVolumeUpTooltip => 'Volume +';

  @override
  String get navPowerTooltip => 'Alimentation (Écran On/Off)';

  @override
  String get logcatFilterHint => 'Filtrer par texte, tag ou PID...';

  @override
  String get logcatAllLevels => 'Tous les niveaux';

  @override
  String get logcatErrorsLevel => 'Erreurs (E)';

  @override
  String get logcatWarningsLevel => 'Avertissements (W)';

  @override
  String get logcatInfoLevel => 'Infos (I)';

  @override
  String get logcatDebugLevel => 'Débogage (D)';

  @override
  String get stopLiveStreamTooltip => 'Arrêter le flux en direct';

  @override
  String get startLiveStreamTooltip => 'Démarrer le flux en direct';

  @override
  String get clearDeviceLogsTooltip => 'Effacer les journaux (adb logcat -c)';

  @override
  String get copyAllLogsTooltip => 'Copier tous les journaux';

  @override
  String get logsCopiedToClipboard => 'Journaux copiés dans le presse-papiers';

  @override
  String get waitingForNewLogs => 'En attente de nouveaux journaux...';

  @override
  String get logsEmptyTapPlay =>
      'Journaux vides. Appuyez sur Play pour démarrer.';

  @override
  String get buildFailedTitle => 'Échec du build';

  @override
  String get buildSucceededTitle => 'Build prêt';

  @override
  String get buildInProgressTitle => 'Build en cours…';

  @override
  String gradleQuietHeartbeat(int seconds) {
    return 'Gradle travaille, aucune sortie depuis ${seconds}s — normal pour les longues étapes';
  }

  @override
  String get sizeInspectorLabel => 'Inspecteur de taille';

  @override
  String get workspaceDirNotSelected => 'Répertoire de travail non sélectionné';

  @override
  String get selectValidKeystoreFile =>
      'Sélectionnez un fichier de clé valide (.jks)';

  @override
  String keyCopiedToAndroid(String fileName) {
    return '✓ Clé $fileName copiée dans android/ et android/app/';
  }

  @override
  String get keyPropertiesCreated =>
      '✓ Fichier android/key.properties créé avec vos mots de passe';

  @override
  String get projectReadyForReleaseApk =>
      '✓ Le projet est prêt pour les builds Release APK automatiques !';

  @override
  String keyConfiguredInProject(String fileName) {
    return '✓ Clé $fileName configurée dans le projet !';
  }

  @override
  String keyConfigError(String error) {
    return 'Erreur de configuration de clé : $error';
  }

  @override
  String get applyKeyToProjectButton =>
      'Appliquer la clé au projet (Configurer key.properties)';

  @override
  String get buildTargetDialogTitle => 'Cible de build et ressources';

  @override
  String projectLabel(String name) {
    return 'Projet : $name';
  }

  @override
  String get buildTargetDialogSubtitle =>
      'Configurer l\'architecture cible et l\'optimisation des cœurs';

  @override
  String get deviceHardwareResources => 'Ressources matérielles de l\'appareil';

  @override
  String cpuCoresCount(int count) {
    return '$count cœurs CPU';
  }

  @override
  String get memoryLabel => 'Mémoire';

  @override
  String memoryFreeOfTotal(int free, int total) {
    return '$free MB libres / $total MB';
  }

  @override
  String get gradleWorkersLabel => 'Workers Gradle';

  @override
  String workersOfCoresJvm(int workers, int cores, int heapMb) {
    return '$workers sur $cores cœurs (JVM ${heapMb}M)';
  }

  @override
  String get performanceProfileLabel => 'Profil de performance :';

  @override
  String get build4xFaster => 'Build 4x plus rapide';

  @override
  String workersCountLabel(int count) {
    return 'Travailleurs $count';
  }

  @override
  String get modeTurboMax => 'Turbo (maximum)';

  @override
  String get modeAutoBalanced => 'Auto (Équilibré)';

  @override
  String get modeEco2Cores => 'Éco (2 cœurs)';

  @override
  String get targetArchAndFormat => 'Architecture cible et format :';

  @override
  String get commandCopiedToClipboard =>
      'Commande copiée dans le presse-papiers';

  @override
  String get startBuildButton => 'Lancer le build';

  @override
  String get targetArm64D8Title => 'APK ARM64 avec D8 (Rapide · sans R8)';

  @override
  String get targetArm64D8Desc =>
      'Build APK Release ultra-rapide avec D8 pur sans compression R8 (2x plus rapide, moins de RAM).';

  @override
  String get targetArm64D8Badge => '⚡ D8 Rapide · 2.5 min';

  @override
  String get targetArm64R8Title => 'APK ARM64 avec R8 (64-bit · compression)';

  @override
  String get targetArm64R8Desc =>
      'APK Release avec compression R8 complète du code et des ressources pour Android moderne.';

  @override
  String get targetArm64R8Badge => 'Sortie R8 · 4-8 min';

  @override
  String get targetAabD8Title => 'AppBundle AAB avec D8 (Rapide · sans R8)';

  @override
  String get targetAabD8Desc =>
      'Build AAB rapide pour Google Play avec D8 pur sans attendre R8 (2x plus rapide).';

  @override
  String get targetAabD8Badge => '⚡Google Play D8 · 4 min';

  @override
  String get targetAabR8Title =>
      'AppBundle AAB avec R8 (Google Play · compression)';

  @override
  String get targetAabR8Desc =>
      'Bundle pour Google Play Store avec compression et minification R8 complètes.';

  @override
  String get targetArm32Title => 'APKARMv7 (32 bits)';

  @override
  String get targetArm32Desc =>
      'Pour les anciens smartphones et appareils ARM 32 bits.';

  @override
  String get targetX8664Desc =>
      'Pour les émulateurs Android Studio, Genymotion et tablettes/PC x86.';

  @override
  String get targetX8664Badge => 'Émulateurs';

  @override
  String get targetSplitTitle => 'Split APKs (toutes architectures)';

  @override
  String get targetSplitDesc =>
      'Génère 3 APK distincts (arm64, armv7, x86_64) à la racine du projet.';

  @override
  String get targetSplitBadge => '3 fichiers APK';

  @override
  String get targetDebugDesc =>
      'Build de débogage pour des tests rapides avec hot reload.';

  @override
  String get targetDebugBadge => 'Déboguer';

  @override
  String get hubTabAiAssistant => 'Assistant IA';

  @override
  String get hubTabInsertPath => 'Insérer chemin';

  @override
  String get hubTabHistory => 'Historique';

  @override
  String get hubTabProcesses => 'Processus';

  @override
  String get terminalErrorDetected => 'Erreur détectée dans le terminal !';

  @override
  String get analyzeWithAi => 'Analyser avec l\'IA';

  @override
  String get naturalLangCmdGen =>
      'Générateur de commandes en langage naturel :';

  @override
  String get cmdGenHint =>
      'Ex. : compile l\'apk pour toutes les architectures ou vide le cache...';

  @override
  String get quickSmartScenarios => 'Scénarios rapides intelligents :';

  @override
  String get searchProjectFilesHint => 'Rechercher des fichiers du projet...';

  @override
  String get insertIntoTerminal => 'Insérer dans le terminal';

  @override
  String get editInMicro => 'Éditer dans Micro';

  @override
  String get searchCmdHistoryHint => 'Rechercher dans l\'historique...';

  @override
  String get executeCmd => 'Exécuter';

  @override
  String get emergencyKillBgTasks =>
      'Arrêt d\'urgence des tâches en arrière-plan :';

  @override
  String get killGradleDaemons => 'Arrêter les démons Gradle';

  @override
  String get killGradleDaemonsDesc =>
      'Libère 1,5–3 Go de RAM des Gradle Daemons bloqués';

  @override
  String get killNodeProcesses => 'Arrêter les processus Node.js';

  @override
  String get killNodeProcessesDesc =>
      'Tue les serveurs locaux et scripts bloqués';

  @override
  String get cleanRamAndDiskCache => 'Nettoyer le cache RAM et disque';

  @override
  String get cleanRamAndDiskCacheDesc =>
      'Exécute sync, drop_caches et apt-get clean';

  @override
  String get interactiveTuiTools => 'Outils TUI interactifs :';

  @override
  String get touchEditor => 'Éditeur tactile';

  @override
  String get cpuMonitor => 'Moniteur CPU';

  @override
  String get buildApkArm64Chip => 'Compiler APK ARM64 ⚡ (64-bit)';

  @override
  String get buildApkArmv7Chip => 'Compiler APK ARMv7 (32-bit)';

  @override
  String get buildApkX8664Chip => 'Compiler APK x86_64';

  @override
  String get buildAabChip => 'Compiler AppBundle (AAB Google Play)';

  @override
  String get buildSplitApksChip => 'Compiler Split APKs (v7/v8/x64)';

  @override
  String get visualGitLazygit => 'Git Visuel (Lazygit)';

  @override
  String get touchEditorMicro => 'Éditeur Tactile (Micro)';

  @override
  String get systemDoctorChip => 'Diagnostic système (Doctor)';

  @override
  String get openProjectFilesSubtitle => 'Ouvrir les fichiers du projet';

  @override
  String get addFileToProjectSubtitle => 'Ajouter un fichier au projet';

  @override
  String get phoneControlMirrorSubtitle => 'Contrôle du téléphone et miroir';

  @override
  String get cliAndBuildSubtitle => 'Ligne de commande et build';

  @override
  String get installingApkEllipsis => 'Installation de l\'APK...';

  @override
  String get installedSuccessCheck => '✓ Installé avec succès';

  @override
  String installErrorWithMsg(String message) {
    return 'Erreur d\'installation : $message';
  }

  @override
  String shareBuildText(String fileName) {
    return 'Build QuantumIDE : $fileName';
  }

  @override
  String shareFileError(String error) {
    return 'Impossible de partager le fichier : $error';
  }

  @override
  String get appBundleReadyTitle => 'Google Play AppBundle prêt';

  @override
  String get apkBuildFinishedTitle => 'Compilation APK terminée';

  @override
  String sizeStatLabel(String size) {
    return 'Taille : $size';
  }

  @override
  String timeStatLabel(String duration) {
    return 'Durée : $duration';
  }

  @override
  String get pathCopiedToClipboard => 'Chemin copié dans le presse-papiers';

  @override
  String get installingEllipsis => 'Installation...';

  @override
  String get shareAction => 'Partager';

  @override
  String get appSizeInspectorTitle =>
      'Inspecteur de taille (App Size Inspector)';

  @override
  String get analyzingArchive => 'Analyse du contenu de l\'archive...';

  @override
  String get failedToAnalyzePackage =>
      'Impossible d\'analyser la structure du paquet';

  @override
  String get nativeLibsSo => 'Bibliothèques natives (.so)';

  @override
  String get dexBytecode => 'Code DEX (bytecode)';

  @override
  String get assetsAndAiModels => 'Assets & modèles IA';

  @override
  String get resourcesUiImages => 'Ressources (UI & images)';

  @override
  String get manifestAndSignature => 'Manifeste et signature';

  @override
  String get largestFilesInArchive => 'Plus gros fichiers dans l\'archive :';

  @override
  String get tipSplitPerAbi =>
      'Divisez l\'APK par ABI (`flutter build apk --split-per-abi`). Réduit la taille de 50–65 % en excluant les architectures inutilisées.';

  @override
  String get tipR8Minify =>
      'Activez la minification R8 (`minifyEnabled true`, `shrinkResources true`) dans `build.gradle` pour supprimer le code inutilisé.';

  @override
  String get tipHeavyAssets =>
      'Modèles ou assets lourds détectés dans assets/. Envisagez de les télécharger à la demande ou de quantifier en INT8.';

  @override
  String get tipBuildSizeOptimal => 'La taille du build est optimale.';

  @override
  String get sizeOptimizationTips => 'Conseils d\'optimisation de la taille :';

  @override
  String get enterRepoOwnerRepoError =>
      'Saisissez le dépôt au format « propriétaire/dépôt »';

  @override
  String get pathIsFileNotFolder =>
      'Le chemin spécifié est un fichier, pas un dossier';

  @override
  String get failedToLoadRepoContents =>
      'Impossible de charger le contenu du dépôt';

  @override
  String downloadingFileProgress(String fileName) {
    return 'Téléchargement de $fileName...';
  }

  @override
  String fileSavedInSubdir(String fileName, String subDir) {
    return '✓ Fichier $fileName enregistré dans $subDir/ !';
  }

  @override
  String downloadErrorMsg(String error) {
    return 'Erreur de téléchargement : $error';
  }

  @override
  String get couldNotDownload => 'Téléchargement impossible';

  @override
  String downloadingFolderProgress(String folderName) {
    return 'Téléchargement du dossier $folderName...';
  }

  @override
  String downloadedFilesProgress(int count, String current) {
    return '$count fichiers téléchargés ($current)...';
  }

  @override
  String folderSavedSuccess(String folderName, int count) {
    return '✓ Dossier $folderName ($count fichiers) enregistré !';
  }

  @override
  String folderDownloadError(String error) {
    return 'Erreur de téléchargement du dossier : $error';
  }

  @override
  String get folderEmptyOrNetworkError => 'Dossier vide ou erreur réseau';

  @override
  String get downloadFromGitTitle =>
      'Télécharger depuis Git (fichier ou dossier)';

  @override
  String get repoOwnerRepoLabel => 'Dépôt (owner/repo) :';

  @override
  String get repoHintExample => 'ex. : flutter/flutter ou user/repo';

  @override
  String get branchFieldLabel => 'Branche :';

  @override
  String get openAction => 'Ouvrir';

  @override
  String get myReposLabel => 'Mes dépôts : ';

  @override
  String get saveToProjectFolderLabel => 'Enregistrer dans le dossier : ';

  @override
  String get projectRootSubdirHint =>
      'racine du projet (ou sous-dossier, ex. lib/models)';

  @override
  String get backAction => 'Retour';

  @override
  String get loadingGithubFiles => 'Chargement des fichiers depuis GitHub...';

  @override
  String get enterRepoAndTapOpen =>
      'Saisissez un dépôt et appuyez sur « Ouvrir »';

  @override
  String get folderEmptyOrNotLoaded => 'Dossier vide ou fichiers non chargés';

  @override
  String get downloadFolderBtn => 'Dossier';

  @override
  String get downloadFileBtn => 'Fichier';

  @override
  String get chatExportedCopied => 'Chat complet, raisonnement et logs copiés';

  @override
  String attachFileFailed(String error) {
    return 'Échec de la pièce jointe : $error';
  }

  @override
  String get scrollToBottomLabel => 'Bas';

  @override
  String get newChatTooltip => 'Nouveau chat';

  @override
  String get chatHistoryTitle => 'Historique des chats';

  @override
  String get moreTooltip => 'Plus';

  @override
  String get copyFullChatTooltip => 'Copier tout le chat et les logs';

  @override
  String get mcpServersLabel => 'Serveurs MCP';

  @override
  String get apiProvidersLabel => 'Fournisseurs API';

  @override
  String get clearChatTooltip => 'Effacer le chat';

  @override
  String get collapseTooltip => 'Réduire';

  @override
  String get expandTooltip => 'Développer';

  @override
  String get editingMessageBanner => 'Modification du message';

  @override
  String get hideFileFromContext => 'Masquer le fichier du contexte';

  @override
  String get describeTaskForAgentHint => 'Décrivez une tâche pour l\'agent...';

  @override
  String get askAboutCodeHint =>
      'Posez une question sur le code ou le projet...';

  @override
  String get attachFileTooltip => 'Joindre un fichier';

  @override
  String get attachPhotoTooltip => 'Joindre une photo';

  @override
  String get stopGenerationTooltip => 'Arrêter la génération';

  @override
  String get agentModeTooltip =>
      'Mode Agent (modifie les fichiers et exécute des commandes)';

  @override
  String get askModeTooltip =>
      'Mode Ask (réponses uniquement sans modifier les fichiers)';

  @override
  String get connectApiLabel => 'Connecter API';

  @override
  String get tokenUsageAndLimitsTooltip => 'Utilisation des tokens et limites';

  @override
  String get tokenTelemetryTitle => 'Télémétrie des tokens et limites';

  @override
  String get refreshOpenRouterLimits => 'Actualiser les limites OpenRouter';

  @override
  String get promptTokensLabel => 'Tokens d\'entrée (Prompt)';

  @override
  String get completionTokensLabel => 'Tokens de sortie (Completion)';

  @override
  String get totalSessionTokensLabel => 'Total de la session';

  @override
  String get sessionCostLabel => 'Coût de la session';

  @override
  String spentTotalAndToday(String total, String daily) {
    return 'Dépensé total : \$$total • Aujourd\'hui : \$$daily';
  }

  @override
  String remainingLimitLabel(String remaining) {
    return 'Limite restante : \$$remaining';
  }

  @override
  String freeRequestsTodayLabel(int remaining, int limit) {
    return 'Requêtes gratuites aujourd\'hui : $remaining / $limit';
  }

  @override
  String get selectModelTitle => 'Choisir un modèle';

  @override
  String get refreshModelsTooltip => 'Actualiser la liste des modèles';

  @override
  String allModelsCount(int count) {
    return 'Tous ($count)';
  }

  @override
  String freeModelsCount(int count) {
    return 'Gratuits ($count)';
  }

  @override
  String get configureApiButton => 'Configurer l\'API';

  @override
  String get undoAction => 'Annuler';

  @override
  String get acceptAction => 'Accepter';

  @override
  String get undoFileTooltip => 'Annuler le fichier';

  @override
  String get acceptFileTooltip => 'Accepter le fichier';

  @override
  String get connectAiProviderTitle => 'Connecter un fournisseur IA';

  @override
  String get connectAiProviderDesc =>
      'Ajoutez une clé API OpenRouter, Gemini, OpenAI, Anthropic ou un serveur local compatible OpenAI pour utiliser Roxum AI.';

  @override
  String get configureApiOpenRouterBtn => 'Configurer API / OpenRouter';

  @override
  String get roxumAgentEmptyDesc =>
      'Lit les fichiers, modifie le code avec aperçu diff, vérifie les diagnostics et exécute des commandes.';

  @override
  String get roxumAskEmptyDesc =>
      'Répond aux questions sur le code et l\'architecture sans modifier les fichiers.';

  @override
  String get copyAction => 'Copier';

  @override
  String get editAction => 'Modifier';

  @override
  String get retryAction => 'Réessayer';

  @override
  String appliedToFile(String fileName) {
    return 'Appliqué à $fileName';
  }

  @override
  String get continueExecutionPrompt =>
      'Continue la tâche là où tu t\'es arrêté et termine-la.';

  @override
  String get continueExecutionBtn => 'Continuer l\'exécution';

  @override
  String get retryResponseTooltip => 'Régénérer la réponse';

  @override
  String get copyResponseTooltip => 'Copier la réponse';

  @override
  String get responseCopied => 'Réponse copiée';

  @override
  String get editAndSendAction => 'Modifier et envoyer';

  @override
  String get retryRequestAction => 'Renvoyer la requête';

  @override
  String get roxumToolsAndKernelTitle => 'Outils et Noyau Roxum Agent';

  @override
  String get rootAccessNotFoundWarning =>
      'Accès Root (su) non détecté, mais le mode Noyau propre est activé.';

  @override
  String get customKernelRootTitle =>
      'Noyau propre (Root — sans télécharger Ubuntu)';

  @override
  String get customKernelActiveDesc =>
      'Actif : les commandes et le terminal s\'exécutent directement sur le noyau (Root/su)';

  @override
  String get customKernelDisabledDesc =>
      'Désactivé : utilise le sandbox Ubuntu 24.04 (PRoot)';

  @override
  String get coreIdeToolsHeader => 'OUTILS PRINCIPAUX DE L\'IDE';

  @override
  String get extraToolsHeader => 'OUTILS SUPPLÉMENTAIRES';

  @override
  String messagesCountSubtitle(int count) {
    return 'Messages $count';
  }

  @override
  String get deleteChatTooltip => 'Supprimer le chat';

  @override
  String get providersAndApiTitle => 'Fournisseurs et API';

  @override
  String get checkLimitsBtn => 'Vérifier les limites';

  @override
  String keyLabel(String label) {
    return 'Clé : $label';
  }

  @override
  String get localAiCustomOpenAiTitle => 'IA Locale / Custom OpenAI';

  @override
  String get serverUrlHintLabel =>
      'URL du serveur (ex. http://10.61.156.225:8080/v1)';

  @override
  String get bearerTokenLabel => 'Bearer Token / API Key (si requis)';

  @override
  String get autoFindModelsBtn => 'Détecter les modèles automatiquement';

  @override
  String get otherCloudProvidersTitle => 'Autres fournisseurs cloud';

  @override
  String get noChangedFilesToAnalyze => 'Aucun fichier modifié à analyser';

  @override
  String get tokenRemoteBtn => 'Jeton / Remote';

  @override
  String get runningGitOperation => 'Opération Git en cours...';

  @override
  String get connectGithubBtn => 'Connecter GitHub';

  @override
  String get gitAndVersionControlTitle => 'GIT ET CONTRÔLE DE VERSION';

  @override
  String get createNewBranchTooltip => 'Créer une nouvelle branche';

  @override
  String get openCommitGraphTooltip => 'Ouvrir le graphe des commits';

  @override
  String get refreshGitStatusTooltip => 'Actualiser le statut Git';

  @override
  String get moreGitCommandsTooltip => 'Plus de commandes Git';

  @override
  String get stashChangesAction => 'Mettre en Stash';

  @override
  String get downloadFromGithubAction => 'Télécharger depuis GitHub';

  @override
  String get gitSettingsTokenAction => 'Paramètres Git / Jeton';

  @override
  String get gitCheatsheetAction => 'Aide-mémoire Git';

  @override
  String get syncActionTooltip => 'Pull + Push en une action';

  @override
  String get fetchActionTooltip =>
      'Vérifier les mises à jour distantes (git fetch)';

  @override
  String get pullActionTooltip =>
      'Tirer les changements (appui long — Pull --rebase)';

  @override
  String get pushActionTooltip =>
      'Pousser les commits (appui long — Force Push)';

  @override
  String get gitTabChanges => 'Modifications';

  @override
  String get gitTabHistory => 'Historique';

  @override
  String get gitTabBranches => 'Succursales';

  @override
  String get gitTabReleases => 'Versions';

  @override
  String commitMsgStagedHint(int count) {
    return 'Message de commit ($count indexés)...';
  }

  @override
  String get commitMsgAutoHint =>
      'Message de commit (ou laisser pour auto-description)...';

  @override
  String get generateCommitMsgTooltip => 'Générer un message de commit';

  @override
  String commitStagedBtn(int count) {
    return 'Validation ($count)';
  }

  @override
  String commitAllBtn(int count) {
    return 'Commit tout ($count)';
  }

  @override
  String get commitAndPushBtn => 'Valider + Pousser';

  @override
  String get filterChangedFilesHint => 'Filtrer les fichiers modifiés...';

  @override
  String mergeConflictsHeader(int count) {
    return 'CONFLITS DE FUSION ($count)';
  }

  @override
  String get markResolvedTooltip => 'Marquer résolu (git add)';

  @override
  String stagedHeader(int count) {
    return 'INDEXÉS ($count)';
  }

  @override
  String get unstageAllBtn => 'Tout désindexer';

  @override
  String get stagedEmptyHint =>
      'L\'index est vide — appuyez sur « + » ou « Commit tout ».';

  @override
  String get openFileInEditorTooltip => 'Ouvrir dans l\'éditeur';

  @override
  String get unstageTooltip => 'Désindexer (Unstage)';

  @override
  String workingChangesHeader(int count) {
    return 'MODIFICATIONS ($count)';
  }

  @override
  String get discardAllTooltip => 'Annuler toutes les modifications';

  @override
  String get stageAllBtn => 'Tout indexer';

  @override
  String get addToGitignoreTooltip => 'Ajouter à .gitignore';

  @override
  String get discardFileTooltip => 'Annuler les modifications du fichier';

  @override
  String get stageFileTooltip => 'Indexer le fichier (Stage)';

  @override
  String showing150OfFiles(int count) {
    return 'Affichage de 150 sur $count fichiers. Ajoutez build/ et .dart_tool/ à .gitignore';
  }

  @override
  String get workingTreeCleanTitle => 'Arbre de travail propre';

  @override
  String noUncommittedChangesOnBranch(String branch) {
    return 'Aucune modification non validée sur la branche « $branch ».';
  }

  @override
  String pushCommitsCount(int count) {
    return 'Pousser $count commit(s)';
  }

  @override
  String pullCommitsCount(int count) {
    return 'Tirer $count commit(s)';
  }

  @override
  String popStashCount(int count) {
    return 'Appliquer Stash ($count)';
  }

  @override
  String get newBranchBtn => 'Nouvelle branche';

  @override
  String get viewDiffAction => 'Voir les différences (Diff)';

  @override
  String get openInCodeEditorAction => 'Ouvrir dans l\'éditeur';

  @override
  String get discardChangesAction => 'Annuler les modifications';

  @override
  String get resetFileToLastCommitSubtitle => 'Réinitialiser au dernier commit';

  @override
  String get copyRelativePathAction => 'Copier le chemin relatif';

  @override
  String pathCopiedValue(String path) {
    return 'Chemin copié : $path';
  }

  @override
  String get searchCommitsHint => 'Rechercher commits, SHA, auteur, tags...';

  @override
  String get graphBtnLabel => 'Graphe';

  @override
  String get commitsNotFound => 'Aucun commit trouvé';

  @override
  String get copyFullShaTooltip => 'Copier le SHA complet';

  @override
  String get shaCopiedToClipboard => 'SHA copié dans le presse-papiers';

  @override
  String get revertActionLabel => 'Revert (annuler)';

  @override
  String get branchFromHereLabel => 'Branche depuis ici';

  @override
  String get tagCommitLabel => 'Taguer le commit';

  @override
  String get resetToCommitLabel => 'Reset vers le commit...';

  @override
  String affectedFilesHeader(int count) {
    return 'FICHIERS AFFECTÉS ($count)';
  }

  @override
  String get fullCommitDiffHeader => 'DIFF COMPLET DU COMMIT';

  @override
  String get loadingDiffEllipsis => 'Chargement du diff...';

  @override
  String get searchBranchesHint => 'Rechercher des branches...';

  @override
  String get newShortBtn => 'Nouvelle';

  @override
  String get remoteRepoNotConnected => 'Dépôt distant non connecté';

  @override
  String get renameCurrentBranchTooltip => 'Renommer la branche actuelle';

  @override
  String pushCountBtn(int count) {
    return 'Pousser ($count)';
  }

  @override
  String get pushBranchBtn => 'Pousser la branche';

  @override
  String get branchTreeBtn => 'Arbre des branches';

  @override
  String localBranchesHeader(int count) {
    return 'BRANCHES LOCALES ($count)';
  }

  @override
  String get branchesNotFound => 'Aucune branche trouvée';

  @override
  String get currentBranchHeadSubtitle => 'Branche actuelle (HEAD)';

  @override
  String get tapToSwitchSubtitle => 'Appuyez pour basculer';

  @override
  String get switchBranchBtn => 'Basculer';

  @override
  String mergeIntoCurrentTooltip(String branch, String current) {
    return 'Fusionner $branch dans la branche actuelle ($current)';
  }

  @override
  String deleteBranchTooltip(String branch) {
    return 'Supprimer la branche $branch';
  }

  @override
  String remoteBranchesHeader(int count) {
    return 'BRANCHES DISTANTES ($count)';
  }

  @override
  String stashStorageHeader(int count) {
    return 'CACHE ($count)';
  }

  @override
  String get stashEmptyDesc =>
      'Le Stash est vide. Permet de mettre de côté des modifications avant de changer de branche.';

  @override
  String onBranchLabel(String branch) {
    return 'sur $branch';
  }

  @override
  String get remoteOriginTitle => 'Dépôt distant (Origin)';

  @override
  String get changeActionBtn => 'Modifier';

  @override
  String get remoteOriginNotSet =>
      'Origin distant non défini. Appuyez sur « Modifier » pour connecter GitHub.';

  @override
  String authorLabel(String name, String email) {
    return 'Auteur : $name <$email>';
  }

  @override
  String githubConnectedUser(String user) {
    return 'GitHub connecté$user';
  }

  @override
  String get githubTokenNotConnected => 'Jeton GitHub non connecté';

  @override
  String get signInBtn => 'Connexion';

  @override
  String get releaseAndCloudBuildTitle => 'Release & Build APK Cloud';

  @override
  String get releaseAndCloudBuildDesc =>
      'Crée un tag Git sémantique (vX.Y.Z) et pousse vers GitHub pour lancer GitHub Actions.';

  @override
  String get releaseAndApkBtn => 'Publier Release + APK';

  @override
  String get addTagBtn => '+ Balise';

  @override
  String versionTagsHeader(int count) {
    return 'TAGS DE VERSION ($count)';
  }

  @override
  String get noTagsCreatedYet => 'Aucun tag créé';

  @override
  String deleteTagTooltip(String tag) {
    return 'Supprimer le tag $tag';
  }

  @override
  String get switchAndMergeBranchesTitle => 'Changer et fusionner les branches';

  @override
  String get createBranchBtn => 'Créer une branche';

  @override
  String get mergeIntoCurrentBtn => 'Merge dans l\'actuelle';

  @override
  String newBranchFromRefTitle(String ref) {
    return 'Nouvelle branche depuis $ref';
  }

  @override
  String get createNewBranchTitle => 'Créer une nouvelle branche';

  @override
  String get branchNameExampleHint => 'ex. : feat/new-ui ou fix/auth';

  @override
  String get createAndSwitchBtn => 'Créer et basculer';

  @override
  String get renameBranchTitle => 'Renommer la branche';

  @override
  String get renameBtn => 'Renommer';

  @override
  String deleteBranchQuestion(String branch) {
    return 'Supprimer la branche $branch ?';
  }

  @override
  String get localBranchWillBeDeleted => 'La branche locale sera supprimée.';

  @override
  String get deleteBtn => 'Supprimer';

  @override
  String resetToCommitTitle(String hash) {
    return 'Reset vers le commit $hash';
  }

  @override
  String get resetSoftSubtitle =>
      'Déplacer HEAD en gardant les modifications dans l\'index (Staged)';

  @override
  String get resetMixedSubtitle =>
      'Déplacer HEAD en gardant les fichiers modifiés dans la copie de travail';

  @override
  String get resetHardSubtitle =>
      'Réinitialiser complètement le code (les modifications non enregistrées seront perdues !)';

  @override
  String get stashChangesDialogTitle => 'Mettre en Stash';

  @override
  String get stashDescOptionalHint => 'Description du Stash (optionnel)...';

  @override
  String get toStashBtn => 'Mettre en Stash';

  @override
  String get noDiffData => 'Aucune donnée diff';

  @override
  String get gitAndGithubSettingsTitle => 'Paramètres Git et GitHub';

  @override
  String get createOnGithubTab => 'Créer sur GitHub';

  @override
  String get existingUrlTab => 'URL existante';

  @override
  String get githubPatLabel => 'Jeton personnel GitHub (PAT) :';

  @override
  String get githubPatDesc =>
      'Requis pour pousser du code et créer des dépôts (droits repo et workflow).';

  @override
  String get pasteFromClipboardTooltip => 'Coller du presse-papiers';

  @override
  String tokenValidMsg(String login) {
    return '✓ Jeton valide (@$login)';
  }

  @override
  String get tokenCheckWarning => '⚠ Échec de vérification du jeton';

  @override
  String get checkTokenBtn => 'Vérifier le jeton';

  @override
  String get newGithubRepoNameLabel => 'Nom du nouveau dépôt GitHub :';

  @override
  String get repoDescOptionalLabel => 'Description du dépôt (optionnel) :';

  @override
  String get shortProjectDescHint => 'Brève description du projet...';

  @override
  String get repoPrivacyLabel => 'Confidentialité du dépôt :';

  @override
  String get privateRepoLabel => 'Privé';

  @override
  String get privateRepoDesc => 'Caché de tous. Vous seul voyez le code.';

  @override
  String get publicRepoLabel => 'Publique';

  @override
  String get publicRepoDesc => 'Ouvert à tous sur internet.';

  @override
  String get remoteUrlOriginLabel => 'Dépôt distant (Remote URL origin) :';

  @override
  String get remoteUrlHint => 'https://github.com/utilisateur/depot.git';

  @override
  String get commitAuthorNameLabel => 'Nom de l\'auteur (user.name) :';

  @override
  String get commitAuthorEmailLabel => 'Email de l\'auteur (user.email) :';

  @override
  String get enterValidPatForRepo =>
      'Saisissez et vérifiez un jeton GitHub (PAT) pour créer un dépôt';

  @override
  String get enterRepoNameError => 'Saisissez le nom du dépôt';

  @override
  String repoCreatedAndPushed(String name, String visibility) {
    return '✓ Dépôt « $name » ($visibility) créé et poussé sur GitHub !';
  }

  @override
  String get failedToCreateGithubRepo =>
      'Impossible de créer le dépôt sur GitHub';

  @override
  String get creatingEllipsis => 'Création...';

  @override
  String createAndPushBtn(String visibility) {
    return 'Créer et Push ($visibility)';
  }

  @override
  String get saveBtn => 'Enregistrer';

  @override
  String get saveAndPushBtn => 'Enregistrer et Push';

  @override
  String get forcePushQuestion => 'Exécuter Force Push ?';

  @override
  String get forcePushDesc =>
      'Exécute git push --force-with-lease en toute sécurité (utile après Amend ou Reset).';

  @override
  String get discardFileQuestion => 'Annuler les modifications du fichier ?';

  @override
  String discardFileDesc(String file) {
    return 'Toutes les modifications non enregistrées dans « $file » seront annulées.';
  }

  @override
  String get discardBtn => 'Annuler';

  @override
  String get discardAllQuestion => 'Annuler TOUTES les modifications ?';

  @override
  String get discardAllDesc =>
      'Exécutera git reset --hard HEAD && git clean -fd. Toutes les modifications non validées seront supprimées.';

  @override
  String get discardAllBtn => 'Tout annuler';

  @override
  String get createVersionTagTitle => 'Créer un tag de version';

  @override
  String get tagNameExampleLabel => 'Nom du tag (ex. v1.0.1)';

  @override
  String get descriptionLabel => 'Description';

  @override
  String get pushTagToGithubLabel =>
      'Pousser le tag sur GitHub (git push --tags)';

  @override
  String get createTagBtn => 'Créer le tag';

  @override
  String get releaseAndBuildModalTitle =>
      'Publier et compiler APK sur GitHub Actions';

  @override
  String get releaseTagLabel => 'Tag de release (vX.Y.Z)';

  @override
  String get releaseNotesLabel => 'Notes de version';

  @override
  String get pushingToGithubEllipsis => 'Envoi vers GitHub...';

  @override
  String get commitTagAndBuildBtn => 'Commit, taguer et lancer le build';

  @override
  String get gitGuideModalTitle => 'Fonctionnement de Git dans Quantum IDE';

  @override
  String get gitGuideModalBody =>
      '1. Copie de travail → Index (Staged) :\n   • Les fichiers modifiés (M) et nouveaux (U) s\'affichent dans « Modifications ».\n   • Appuyez sur un fichier pour voir le Diff ou « + » pour l\'indexer.\n\n2. Commit & Conventional Commits :\n   • Choisissez un préfixe (feat:, fix:, refactor:) ou « ✨ AI ».\n   • « Amend » complète le dernier commit.\n\n3. Historique et graphe :\n   • Appuyez sur un commit pour voir le patch, Cherry-pick, Revert ou Reset.\n\n4. Branches et Stash :\n   • Changez de branche, fusionnez et gérez le Stash dans « Branches ».';

  @override
  String get gitRepoNotInitialized => 'Dépôt Git non initialisé';

  @override
  String get gitRepoNotInitializedDesc =>
      'Initialisez Git dans ce projet pour suivre les changements, gérer les branches et pousser sur GitHub.';

  @override
  String get gitInitBtn => 'Initialiser Git (git init)';

  @override
  String get selectedPathIsDirectoryError =>
      'Le chemin sélectionné est un dossier. Veuillez sélectionner un fichier à l\'intérieur.';

  @override
  String get mcpCatAll => 'Tous';

  @override
  String get mcpCatReasoning => 'Raisonnement';

  @override
  String get mcpCatSearchWeb => 'Recherche & Web';

  @override
  String get mcpCatDev => 'Développement';

  @override
  String get mcpCatFiles => 'Fichiers';

  @override
  String get mcpCatCloud => 'Nuage';

  @override
  String get mcpDescDartFlutter =>
      'Serveur MCP officiel Dart/Flutter : analyse de code, tests, pub.dev, symboles et formatage (PRoot / Desktop).';

  @override
  String get mcpDescContext7 =>
      'Documentation à jour et exemples d\'API pour Flutter, Dart, Riverpod, JS, Python et autres bibliothèques.';

  @override
  String get mcpDescFlutterSdk =>
      'Accès direct à la documentation et au code source flutter/flutter : widgets, API, issues.';

  @override
  String get mcpDescDartSdk =>
      'Documentation et code source de dart-lang/sdk : langage Dart, bibliothèques principales et analyseur.';

  @override
  String get mcpDescFlutterPackages =>
      'Paquets officiels flutter/packages : go_router, webview, camera, path_provider, etc.';

  @override
  String get mcpDescRiverpod =>
      'Documentation et code source de Riverpod — gestion d\'état pour Flutter.';

  @override
  String get mcpDescSeqThinking =>
      'Serveur local pour raisonnement logique étape par étape, décomposition et planification de tâches complexes.';

  @override
  String get mcpDescMemoryGraph =>
      'Graphe de connaissances pour conserver faits, entités et décisions architecturales entre les sessions.';

  @override
  String get mcpDescExa =>
      'Recherche neuronale en direct sur le web, documentation et exemples de code sans configuration locale.';

  @override
  String get mcpDescDeepWiki =>
      'Explorez l\'architecture, les modules et la documentation de tout dépôt GitHub public.';

  @override
  String get mcpNameGitMcpAny => 'GitMCP : Tout dépôt';

  @override
  String get mcpDescGitMcpAny =>
      'Accès dynamique à la documentation et au code source de tout dépôt GitHub à la demande.';

  @override
  String get mcpNameGithubToken => 'GitHub MCP (Jeton)';

  @override
  String get mcpDescGithubToken =>
      'Travaillez avec PRs, issues, branches et recherche de code sur GitHub (requiert GITHUB_PERSONAL_ACCESS_TOKEN).';

  @override
  String get mcpDescFilesystem =>
      'Accès MCP local standard aux fichiers de projet dans /root/projects.';

  @override
  String get mcpDescFirebase =>
      'Gérez Firestore, Authentication, Remote Config, Hosting et Crashlytics via Firebase CLI.';

  @override
  String get mcpNameStitchUi => 'Stitch UI MCP (Clé API)';

  @override
  String get mcpDescStitchUi =>
      'Générez des écrans UI modernes et des maquettes via Google Stitch (requiert X-Goog-Api-Key).';

  @override
  String get mcpDescMsLearn =>
      'Documentation officielle Microsoft : Azure, .NET, TypeScript, Windows et outils de développement.';

  @override
  String get mcpDescCloudflare =>
      'Documentation Cloudflare Workers, Pages, R2 et D1 pour déployer des apps web et APIs.';

  @override
  String get mcpDartBuiltInPkg => 'dart mcp-server (intégré au SDK Flutter)';

  @override
  String mcpCheckComponentsFailed(String error) {
    return 'Impossible de vérifier les composants : $error';
  }

  @override
  String get mcpInstallingStack =>
      'Installation de la pile MCP via npm (peut prendre 1-2 min)…';

  @override
  String get mcpStackInstalled => 'Pile MCP installée avec succès ✓';

  @override
  String mcpInstallErrorCode(int code, String output) {
    return 'Erreur d\'installation (code $code) : $output';
  }

  @override
  String mcpInstallError(String error) {
    return 'Erreur d\'installation : $error';
  }

  @override
  String mcpInstallingSingle(String name) {
    return 'Installation de $name…';
  }

  @override
  String mcpSingleInstalled(String name) {
    return '$name installé ✓';
  }

  @override
  String mcpSingleInstallErrorCode(String name, int code, String output) {
    return 'Erreur d\'installation de $name (code $code) : $output';
  }

  @override
  String mcpSingleInstallError(String name, String error) {
    return 'Erreur d\'installation de $name : $error';
  }

  @override
  String mcpKeyForTitle(String name) {
    return 'Clé pour $name';
  }

  @override
  String mcpSpecifyEnvVar(String key) {
    return 'Indiquez la variable d\'environnement $key :';
  }

  @override
  String mcpSpecifyHttpHeader(String key) {
    return 'Indiquez l\'en-tête HTTP $key :';
  }

  @override
  String get mcpConnectBtn => 'Connecter';

  @override
  String get mcpAddCustomServerTitle => 'Ajouter un serveur MCP personnalisé';

  @override
  String get mcpServerNameLabel => 'Nom du serveur';

  @override
  String get mcpStdioCommandLabel =>
      'Commande (ex. dart mcp-server ou npx -y ...)';

  @override
  String get mcpHttpUrlLabel => 'URL (HTTP / SSE diffusable)';

  @override
  String get mcpEnvVarsLabel =>
      'Variables d\'environnement (KEY=VALUE, optionnel)';

  @override
  String get mcpAuthHeadersLabel =>
      'En-têtes d\'authentification (Header: Value, optionnel)';

  @override
  String get mcpAddAndConnectBtn => 'Ajouter et connecter';

  @override
  String get mcpCatalogAndServersTitle => 'Catalogue et serveurs MCP';

  @override
  String mcpActiveToolsSummary(int connected, int tools) {
    return '$connected actifs • $tools outils';
  }

  @override
  String get mcpNotConnectedBadge => 'Non connecté';

  @override
  String get mcpEcosystemSubtitle =>
      'Gérez l\'écosystème Model Context Protocol : catalogue de serveurs pour Flutter et le développement, composants locaux et connexions personnalisées.';

  @override
  String get mcpServersTab => 'Serveurs MCP';

  @override
  String get mcpComponentsTab => 'Composants';

  @override
  String get mcpSearchHint =>
      'Rechercher des serveurs MCP (nom, tags, description)…';

  @override
  String get mcpAddCustomCardTitle => '+ Ajouter un serveur MCP personnalisé';

  @override
  String get mcpAddCustomCardSubtitle =>
      'Connectez n\'importe quel script local (Dart / Node.js / Python) ou serveur HTTP / SSE distant.';

  @override
  String get mcpCustomServersHeader => 'SERVEURS PERSONNALISÉS';

  @override
  String get mcpStatusDisconnected => 'Déconnecté';

  @override
  String mcpStatusConnectedTools(int count) {
    return 'Activé • $count outils';
  }

  @override
  String get mcpStatusConnecting => 'Connexion…';

  @override
  String get mcpStatusError => 'Erreur';

  @override
  String get mcpStatusEnabled => 'Activé';

  @override
  String get mcpReconnectTooltip => 'Reconnecter';

  @override
  String get mcpInstallAllBtn => 'Installer toute la pile MCP en 1 clic';

  @override
  String get mcpRefreshStatusBtn => 'Actualiser le statut';

  @override
  String get mcpCheckingStatus => 'Vérification…';

  @override
  String get mcpInstalledStatus => 'Installé';

  @override
  String get mcpMissingStatus => 'Manquant';

  @override
  String get mcpReadyBtn => 'Prêt';

  @override
  String get mcpInstallBtn => 'Installer';

  @override
  String get roxumThinking => 'Réflexion...';

  @override
  String roxumThoughtFor(String duration) {
    return 'A réfléchi $duration';
  }

  @override
  String get roxumThought => 'Réflexion';

  @override
  String roxumGroupAnalyzed(int count) {
    return '$count fichiers analysés';
  }

  @override
  String roxumGroupSearched(int count) {
    return '$count recherches effectuées';
  }

  @override
  String roxumGroupExplored(int count) {
    return '$count chemins explorés';
  }

  @override
  String roxumCompletedSteps(int total) {
    return '$total étapes terminées';
  }

  @override
  String roxumCompletedStepsFailed(int total, int failed) {
    return '$total étapes terminées · $failed en erreur';
  }

  @override
  String get roxumOutputTruncated => '[… tronqué …]';

  @override
  String get roxumRunningEllipsis => 'en cours…';

  @override
  String get roxumVerbAnalyzed => 'Analysé';

  @override
  String get roxumVerbCreated => 'Créé';

  @override
  String get roxumVerbEdited => 'Modifié';

  @override
  String get roxumVerbSearched => 'Recherché';

  @override
  String get roxumVerbExplored => 'Exploré';

  @override
  String get roxumVerbCheckedDiagnostics => 'Diagnostics vérifiés';

  @override
  String get roxumVerbCheckedEnvironment => 'Environnement vérifié';

  @override
  String get roxumVerbInstalled => 'Installé';

  @override
  String get roxumVerbRan => 'Lancé';

  @override
  String get roxumVerbExecuted => 'Exécuté';

  @override
  String get roxumFileUpdatedNoDiff => 'Fichier mis à jour sans diff texte';

  @override
  String get roxumNewFileCreated => 'Nouveau fichier créé';

  @override
  String roxumShowMoreLines(int count) {
    return 'Afficher $count lignes de plus';
  }

  @override
  String get roxumCollapse => 'Réduire';

  @override
  String get roxumCopiedCheck => 'Copié ✓';

  @override
  String cpuLoadWithBuild(String total, String build, String ide) {
    return 'Processeur $total% · build $build% · IDE $ide%';
  }

  @override
  String cpuLoadIdle(String total, String ide) {
    return 'Processeur $total% · IDE $ide%';
  }

  @override
  String buildCoresAndRam(String cores, int totalCores, String ram) {
    return 'Build utilisant $cores sur $totalCores cœurs · RAM $ram';
  }

  @override
  String get requiredComponentsTitle => 'Composants requis';

  @override
  String projectNameTypeLabel(String name, String type) {
    return 'Projet : $name ($type)';
  }

  @override
  String missingComponentsDesc(int count) {
    return 'Des composants manquants ont été détectés pour le bon fonctionnement et la compilation de ce projet ($count) :';
  }

  @override
  String get notInstalledLabel => 'Non installé';

  @override
  String get installAllOneClick => 'Tout installer en 1 clic';

  @override
  String installingComponentsTerminal(int count) {
    return 'Installation des composants lancée dans le terminal ($count)';
  }

  @override
  String get laterAction => 'Plus tard';

  @override
  String get allSettingsCategory => 'Tous les paramètres';

  @override
  String get terminalAndBuildCategory => 'Terminal et Build';

  @override
  String get editorSyntaxThemeTitle => 'Thème de syntaxe de l\'éditeur';

  @override
  String get formatOnSaveTitle => 'Formater à l\'enregistrement';

  @override
  String get formatOnSaveSubtitle =>
      'Formater automatiquement le code avec LSP lors de l\'enregistrement';

  @override
  String get keyboardSoundTitle => 'Son du clavier (Switchs ASMR)';

  @override
  String get keyboardSoundSubtitle =>
      'Choisissez les switchs mécaniques (Cherry Blue, Holy Panda) et le retour';

  @override
  String get terminalApkSdkHeader => 'Terminal, Build APK et SDK';

  @override
  String get customizeUiVirtualKeysTitle =>
      'Personnaliser l\'UI et les touches virtuelles';

  @override
  String get customizeUiVirtualKeysSubtitle =>
      'Configurer la hauteur des boutons, la police, l\'ordre et les onglets';

  @override
  String get terminalFontFamilyTitle => 'Police du terminal';

  @override
  String get deviceScreenSimulatorTitle => 'Simulateur d\'écrans';

  @override
  String get deviceScreenSimulatorSubtitle =>
      'Prévisualiser l\'UI sur différentes tailles de téléphones et tablettes';

  @override
  String get aiAgentApiKeysHeader => 'Agent IA et clés API';

  @override
  String get apiKeyNotSet => 'Non défini';

  @override
  String get apiKeyNotSetAllModels => 'Non défini (accès à tous les modèles)';

  @override
  String get freeBackgroundRamTitle =>
      'Libérer la RAM en arrière-plan (Gradle / LSP)';

  @override
  String freeBackgroundRamSubtitle(
    String appRam,
    String freeGb,
    String totalGb,
  ) {
    return 'Quantum IDE utilise $appRam • Libre sur l\'appareil : $freeGb sur $totalGb Go';
  }

  @override
  String get freeRamBadge => 'LIBÉRER';

  @override
  String get backgroundDaemonsStoppedMsg =>
      'Démons Gradle/Kotlin arrêtés, mémoire libérée';

  @override
  String get networkInspectorSubtitle =>
      'Inspecter les requêtes HTTP/REST et exporter en cURL';

  @override
  String get systemLogsTitle => 'Journaux système (Talker)';

  @override
  String get systemLogsSubtitle =>
      'Diagnostics de l\'IDE et journaux d\'exécution';

  @override
  String get stackWebSummary => 'Préinstallé : Node.js, npm, Git';

  @override
  String get stackPythonSummary =>
      'Python 3 préinstallé ; installe : pip, venv';

  @override
  String get stackAndroidSummary =>
      'JDK 17 et Flutter préinstallés ; installe si nécessaire';

  @override
  String get stackJava21Summary => 'Installe : openjdk-21-jdk-headless';

  @override
  String get stackCppSummary =>
      'Clang/CMake préinstallé ; installe : gcc, g++, make, gdb';

  @override
  String get stackGoSummary => 'Installe : golang-go';

  @override
  String get stackRustSummary => 'Installe : rustc, cargo';

  @override
  String get stackPhpSummary => 'Installe : php-cli, composer';

  @override
  String get enablingNativeRootLog =>
      'Activation de l\'exécution directe sur le noyau (Mode Root)...';

  @override
  String get nativeRootReadyLog =>
      '✓ Environnement noyau natif prêt sans télécharger Ubuntu.';

  @override
  String get linuxEnvUpdateAvailable =>
      'Mise à jour de l\'environnement Linux disponible';

  @override
  String get ubuntu2404UpdateSubtitle =>
      'Nouvelle image Ubuntu 24.04 LTS + Flutter 3.50.0';

  @override
  String currentEnvSummary(String os, String glibc, String flutter) {
    return 'Environnement actuel : $os · GLIBC $glibc · Flutter $flutter';
  }

  @override
  String get glibcUpgradeNote =>
      '• GLIBC 2.31 → GLIBC 2.39 (requis pour Dart 3.14 / Flutter 3.50+)';

  @override
  String get includedToolsNote =>
      '• Inclus : Git, Node.js, Python 3, Clang/CMake, JDK 17, Flutter 3.50';

  @override
  String get projectsPreservedNote =>
      'Vos projets (/root/projects), .ssh, .gitconfig, .gemini et paramètres seront conservés automatiquement.';

  @override
  String get updateToUbuntu2404Btn => 'Mettre à jour vers Ubuntu 24.04';

  @override
  String get nativeRootModeStatus =>
      'Mode : Exécution directe sur le noyau de l\'appareil (Root / Sans Ubuntu)';

  @override
  String get executionModeHeader => 'Mode d\'exécution';

  @override
  String get ubuntuProotSubtitle =>
      'Télécharger le conteneur Ubuntu (sans Root)';

  @override
  String get nativeKernelRootTitle => 'Noyau natif (Root)';

  @override
  String get nativeKernelRootActive =>
      '✓ Root actif : exécuter sans télécharger Ubuntu';

  @override
  String get nativeKernelRootSubtitle =>
      'Directement sur le noyau sans télécharger Ubuntu';

  @override
  String get preinstalledStacksNote =>
      'Déjà inclus dans l\'image : Git, Node.js, Python 3, Clang/CMake, JDK 17 et Flutter. Sélectionnez les ajouts à installer (déjà installés ignorés) :';

  @override
  String get launchOnNativeKernelBtn =>
      'Lancer sur le noyau natif (Sans Ubuntu)';

  @override
  String get inImageBadge => 'Inclus';

  @override
  String get sdExportError => 'Erreur d\'exportation sur carte SD';

  @override
  String sdProjectUpdated(String name, int files, String apkPart, String dest) {
    return 'Projet « $name » mis à jour sur SD : $files fichiers$apkPart ($dest)';
  }

  @override
  String sdAllUpdated(int projects, int files, String apkPart, String dest) {
    return 'Mis à jour sur SD : $projects projets, $files fichiers$apkPart ($dest)';
  }

  @override
  String projectOpenedPath(String path) {
    return 'Projet ouvert : $path';
  }

  @override
  String get gitAndGithubTooltip => 'Git et GitHub (Cloner / Dépôts)';

  @override
  String get gitAndGithubLabel => 'Git et GitHub';

  @override
  String get packagesAndSdkLabel => 'Paquets et SDK';

  @override
  String get devToolsTooltip =>
      'Outils développeur (SQLite, SFTP, Serveurs, DevTools)';

  @override
  String get devToolsTitle => 'Outils développeur';

  @override
  String get updateOnSdTooltip => 'Mettre à jour sur SD';

  @override
  String openFolderInManagerWithPath(String path) {
    return 'Ouvrir le dossier dans le gestionnaire de fichiers ($path)';
  }

  @override
  String get openFolderInManagerTooltip =>
      'Ouvrir le dossier dans le gestionnaire de fichiers';

  @override
  String get showInFileManagerLabel =>
      'Afficher dans le gestionnaire de fichiers';

  @override
  String get checkingUpdatesMsg => 'Recherche de mises à jour QuantumIDE...';

  @override
  String upToDateVersionMsg(String version) {
    return 'QuantumIDE v$version • À jour';
  }

  @override
  String get updateAvailableTitle => 'Mise à jour disponible';

  @override
  String currentVersionOneClick(String version) {
    return 'Version actuelle : v$version • Mise à jour en 1 clic';
  }

  @override
  String get hideTooltip => 'Masquer';

  @override
  String get downloadingEllipsis => 'Téléchargement...';

  @override
  String get updateAppBtn => 'Mettre à jour';

  @override
  String get detailsBtn => 'Détails';

  @override
  String get recommendedComponentsTitle => 'Composants recommandés';

  @override
  String get recommendedComponentsSubtitle => 'Vulkan 3D, Box64 et Build APK';

  @override
  String get recommendedComponentsDesc =>
      'Pour des performances maximales, l\'accélération 3D Vulkan, l\'émulation x86_64 et des builds APK fiables, il est recommandé d\'installer :';

  @override
  String get requiredBadge => 'Requis';

  @override
  String get doNotShowOnStartup => 'Ne plus afficher au démarrage';

  @override
  String get openPackageManagerBtn => 'Ouvrir le Gestionnaire de paquets';

  @override
  String get recommendedEnvComponentsTitle =>
      'Composants d\'environnement recommandés';

  @override
  String availableCountBadge(int count) {
    return '$count disponibles';
  }

  @override
  String get recommendedEnvComponentsDesc =>
      'Vulkan 3D, Box64, Build Environment Fix et outils de signature APK pour Android.';

  @override
  String get configurePackagesBtn => 'Configurer les paquets';

  @override
  String get quantumIdeUpdateTitle => 'Mise à jour QuantumIDE';

  @override
  String versionLabel(String version, String size) {
    return 'Version : v$version$size';
  }

  @override
  String get whatsNewLabel => 'Nouveautés :';

  @override
  String get downloadAndInstallBtn => 'Télécharger et installer';

  @override
  String get filterAllProjects => 'Tous les projets';

  @override
  String get filterRustScripts => 'Rust / Scripts';

  @override
  String get devToolPackagesTitle => 'Paquets et SDK (Market)';

  @override
  String get devToolPackagesSubtitle =>
      'Installer compilateurs, bibliothèques et outils Linux';

  @override
  String get devToolServersTitle => 'Serveurs locaux';

  @override
  String get devToolServersSubtitle =>
      'Gérer les serveurs web actifs et les ports';

  @override
  String get devToolSqliteTitle => 'Inspecteur de base de données (SQLite)';

  @override
  String get devToolSqliteSubtitle =>
      'Parcourir les tables et exécuter des requêtes SQL';

  @override
  String get devToolSftpTitle => 'Accès distant (SFTP / SSH)';

  @override
  String get devToolSftpSubtitle =>
      'Se connecter aux serveurs distants et transférer des fichiers';

  @override
  String get devToolUtilsTitle => 'Utilitaires d\'ingénierie (DevTools)';

  @override
  String get devToolUtilsSubtitle =>
      'Formateur JSON, testeur Regex, générateur de hash et couleurs';

  @override
  String get devToolRestTitle => 'Client REST API';

  @override
  String get devToolRestSubtitle =>
      'Envoyer des requêtes HTTP (GET/POST/PUT/DELETE) et voir les réponses';

  @override
  String get devToolNetworkTitle => 'Inspecteur réseau (Network)';

  @override
  String get devToolNetworkSubtitle =>
      'Surveiller les requêtes HTTP/API, statuts, en-têtes et latence';

  @override
  String get devToolFilesTitle => 'Explorateur de fichiers';

  @override
  String get devToolFilesSubtitle =>
      'Parcourir les répertoires et accéder rapidement aux fichiers';

  @override
  String get devToolsSheetSubtitle =>
      'Les utilitaires supplémentaires sont regroupés ici pour garder l\'espace de travail épuré.';

  @override
  String get updateProjectsOnSdTooltip =>
      'Mettre à jour les projets sur carte SD';

  @override
  String get sortByNameTooltip => 'Trier : par nom';

  @override
  String get sortByDateTooltip => 'Trier : par date';

  @override
  String get tplFlutterSubtitle => 'Android, iOS, Web et Desktop avec Dart';

  @override
  String get tplAndroidKotlinSubtitle =>
      'Application Android native (Kotlin + Gradle)';

  @override
  String get tplAndroidJavaSubtitle =>
      'Application Android native (Java + Gradle)';

  @override
  String get tplNodeSubtitle => 'REST API, Express et npm';

  @override
  String get tplPythonSubtitle => 'Scripts, FastAPI, automatisation et IA';

  @override
  String get tplRustSubtitle => 'Code système avec Cargo / Rust';

  @override
  String get enterProjectNameError => 'Entrez un nom de projet';

  @override
  String get projectTypeSection => 'TYPE DE PROJET';

  @override
  String get projectNameSection => 'NOM DU PROJET';

  @override
  String get projectLocationSection => 'DOSSIER D\'EMPLACEMENT';

  @override
  String get chooseFolderTooltip => 'Choisir un dossier';

  @override
  String get domainOrgSection => 'DOMAINE (ORG)';

  @override
  String get targetPlatformsSection => 'PLATEFORMES CIBLES';

  @override
  String get unknown => 'Inconnu';

  @override
  String errorPrefix(String message) {
    return 'Erreur : $message';
  }

  @override
  String get packageDescriptionFlutter =>
      'Kit d’outils Google pour créer des applications natives avec Dart et Flutter. L’installateur choisit une version compatible avec l’image Ubuntu.';

  @override
  String get packageDescriptionNodejs =>
      'Runtime JavaScript et gestionnaire de packages npm pour les outils, serveurs et CLI modernes';

  @override
  String get packageDescriptionPython =>
      'Langage de programmation généraliste (python3, pip, venv)';

  @override
  String get packageDescriptionRustArm64 =>
      'Compilateur Rust, Cargo et rust-analyzer pour développer et compiler des applications Android ARM64.';

  @override
  String get packageDescriptionBuildEssential =>
      'GCC, G++, Make et en-têtes essentiels pour la compilation de plugins C/C++ et natifs';

  @override
  String get packageDescriptionGoLsp =>
      'Compilateur Google Go et serveur de langue officiel Gopls pour une prise en charge complète du langage Go';

  @override
  String get packageDescriptionAntigravityCli =>
      'CLI officiel Google Antigravity pour la génération de code autonome et l’orchestration d’agents.';

  @override
  String get packageDescriptionClaudeCode =>
      'Assistant CLI officiel Anthropic : modifie le projet et exécute des commandes dans le terminal.';

  @override
  String get packageDescriptionDeepseekHarness =>
      'Exécuteur d\'agents autonome DeepSeek pour la refactorisation, le raisonnement et la génération de tests complexes';

  @override
  String get packageDescriptionAndroidSdk =>
      'Base essentielle pour les builds Android (Java 17, cmdline-tools, platform-tools, Android 34)';

  @override
  String get packageDescriptionAndroidSdkToolsArm64 =>
      'Suite complète d\'outils de construction Android ARM64 natifs (34.0.0, 35.0.0, 35.0.1, 36.0.0), aapt2, aapt, zipalign, aidl et ADB';

  @override
  String get packageDescriptionOpenjdk17 =>
      'JDK Java 17 standard pour les versions Android/Flutter Gradle (préinstallé dans l\'image Ubuntu 24.04 ; peut être commuté par défaut)';

  @override
  String get packageDescriptionOpenjdk21 =>
      'JDK Java 21 moderne requis pour Android Gradle Plugin 8.5+, Gradle 8.10+ et les versions Flutter modernes';

  @override
  String get packageDescriptionApkSigningTools =>
      'Outils pour signer les versions APK, aligner les binaires et convertir les AAB App Bundles en APK universel';

  @override
  String get packageDescriptionBuildFix =>
      'Corrige les erreurs du démon AAPT2, répare les binaires AAPT/zipalign, nettoie les anciens indicateurs de VM, active AndroidX/Jetifier et applique les correctifs NDK et IPv4 Gradle';

  @override
  String get packageDescriptionFlutterReleaseEngine =>
      'Environnement QEMU x86_64 et bibliothèques glibc pour exécuter gen_snapshot sur ARM64 et compiler des APK/AAB de production.';

  @override
  String get packageDescriptionNdkR27b =>
      'Kit de développement natif Android avec ARM64 Clang/LLVM et ndk-build (Flutter par défaut)';

  @override
  String get packageDescriptionNdkR28b =>
      'Android NDK r28b pour ARM64 avec alignement des pages mémoire de 16 Ko. Requis par les plugins Flutter récents, dont la caméra et la reconnaissance vocale.';

  @override
  String get packageDescriptionMoldLinker =>
      'Editeur de liens hautes performances (jusqu\'à 4 fois plus rapide que LLD) pour une compilation C/C++ rapide sur ARM';

  @override
  String get packageDescriptionDesktopBuildTools =>
      'Bibliothèques et outils C++ essentiels (clang, cmake, ninja, GTK 3, libsecret) requis pour compiler les applications Flutter Desktop';

  @override
  String get packageDescriptionPlatformAndroid36 =>
      'Android 16.0 API niveau 36 (dernière version stable)';

  @override
  String get packageDescriptionPlatformAndroid35 =>
      'API Android 15.0 niveau 35';

  @override
  String get packageDescriptionPlatformAndroid34 =>
      'Android 14.0 API niveau 34 (recommandé)';

  @override
  String get packageDescriptionTypescriptLsp =>
      'Fournit la saisie semi-automatique, le survol, les diagnostics et un aperçu du code pour les projets JavaScript et TypeScript';

  @override
  String get packageDescriptionHtmlCssLsp =>
      'Fournit la saisie semi-automatique, une aide aux balises et une validation CSS pour les fichiers HTML et CSS';

  @override
  String get packageDescriptionYamlJsonLsp =>
      'Fournit une prise en charge de la saisie semi-automatique, de la validation et des schémas pour les fichiers de configuration (YAML, JSON, Pubspec)';

  @override
  String get packageDescriptionMarkdownLsp =>
      'Fournit une saisie semi-automatique intelligente, un suivi des liens, une prise en charge des liens wiki et un formatage pour les documents Markdown';

  @override
  String get packageDescriptionVueLsp =>
      'Fournit la saisie semi-automatique, le formatage, les diagnostics et la vérification de modèles Vue 3 (serveur de langage Volar)';

  @override
  String get packageDescriptionPhpLsp =>
      'Fournit la saisie semi-automatique PHP, une aide à la signature, des diagnostics de code et un formatage (Intelephense)';

  @override
  String get packageDescriptionPythonLsp =>
      'Fournit une vérification de type, des importations automatiques, des complétions automatiques et des diagnostics pour les projets Python (Pyright)';

  @override
  String get packageDescriptionClangdLsp =>
      'Fournit une saisie semi-automatique rapide, des erreurs de compilation, une définition goto et une refactorisation pour C et C++';

  @override
  String get packageDescriptionJavaLsp =>
      'Eclipse JDT Language Server pour la complétion, les erreurs et l\'analyse du code Java';

  @override
  String get packageDescriptionKotlinLsp =>
      'Kotlin Language Server pour la saisie semi-automatique du code, les diagnostics et les informations de survol';

  @override
  String get packageDescriptionGit =>
      'Système de contrôle de version distribué';

  @override
  String get packageDescriptionGitLfs =>
      'Extension Git pour la gestion des versions des actifs volumineux, des APK et des pondérations des modèles d\'IA';

  @override
  String get packageDescriptionGhCli =>
      'Outil de ligne de commande officiel pour les problèmes GitHub, les demandes d\'extraction et le clonage de référentiels';

  @override
  String get packageDescriptionRipgrep =>
      'Utilitaire de recherche récursive ultra-rapide pour la recherche instantanée de symboles et de textes dans l\'espace de travail';

  @override
  String get packageDescriptionBun =>
      'Runtime, bundler et gestionnaire de packages tout-en-un incroyablement rapides pour JavaScript et TypeScript';

  @override
  String get packageDescriptionPnpm =>
      'Gestionnaire de packages rapide et économe en espace disque pour les projets Web modernes';

  @override
  String get packageDescriptionUv =>
      'Installateur et résolveur de packages Python extrêmement rapides écrits en Rust';

  @override
  String get packageDescriptionProtobufCompiler =>
      'Compilateur de tampons de protocole et en-têtes pour les versions gRPC et de sérialisation binaire';

  @override
  String get packageDescriptionSqliteDev =>
      'En-têtes et bibliothèques natifs (libsqlite3-dev, libssl-dev, libffi-dev) pour les builds Drift, SQLite et FFI';

  @override
  String get packageDescriptionBox64Emulator =>
      'Permet d\'exécuter des exécutables Linux x86_64 avec une accélération matérielle complète Vulkan 1.4 et OpenGL sur ARM64 Android';

  @override
  String get packageDescriptionVulkanGraphics =>
      'Accélération 3D GPU dans PRoot Linux : Vulkan, pilotes Turnip pour Adreno et couche Zink OpenGL.';

  @override
  String get packageDescriptionBuildClean =>
      'Nettoie le projet avec flutter clean et réinitialise le cache Gradle et l’état de compilation.';

  @override
  String get packageDescriptionQuantumIdeUpdate =>
      'Met à jour Quantum IDE depuis GitHub, répare les dépendances et vérifie l’environnement de développement.';

  @override
  String get packageDescriptionGradle813 =>
      'Installe la distribution Gradle 8.13 et pré-met en cache le wrapper pour des builds APK rapides hors ligne/en ligne';

  @override
  String get packageDescriptionCmake331 =>
      'Outil de construction natif ARM64 pour C++ et Android NDK modernes';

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
  String get packageGroupAndroidPlatform => 'Plateforme du SDK Android';

  @override
  String get packageGroupAndroidNdk => 'Kit NDK Android';

  @override
  String get packageGroupJavaOpenjdk => 'JavaOpenJDK';

  @override
  String get packageCategoryBuildTools => 'Outils de compilation';

  @override
  String get packageCategoryLanguages => 'Langages';

  @override
  String get packageCategoryAiTools => 'Outils d’IA';

  @override
  String get packageCategoryIdePlugins => 'Extensions IDE';

  @override
  String get packageCategorySdkPlatforms => 'Plateformes SDK';

  @override
  String get packageCategorySystem => 'Système';

  @override
  String get packageCategoryWeb => 'Web';

  @override
  String get packageCategoryTools => 'Outils';

  @override
  String get packagesSearchHint => 'Rechercher des packages…';

  @override
  String get noPackagesFound => 'Aucun package trouvé';

  @override
  String packageVersionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# versions',
      one: '# version',
      zero: 'Aucune version',
    );
    return '$_temp0';
  }

  @override
  String get installedStatus => 'Installé';

  @override
  String get packageNameGradle813 => 'Gradle 8.13 & Build Accelerator';

  @override
  String get packageNameCmake331 => 'CMake 3.31.0 & Ninja (ARM64 Native)';

  @override
  String get packageStatusInstalled => 'Installé';

  @override
  String get packageStatusNotInstalled => 'Non installé';

  @override
  String get packageSectionAbout => 'À PROPOS DE CE PACKAGE';

  @override
  String get packageSectionBinaries => 'COMMANDES ET BINAIRES FOURNIS';

  @override
  String get packageSectionSystemPath => 'EMPLACEMENT SYSTÈME';

  @override
  String get packageSectionInstallCommand => 'COMMANDE D’INSTALLATION';

  @override
  String get packageCopiedCommand =>
      'Commande d’installation copiée dans le presse-papiers.';

  @override
  String get packageUpdateReinstallAction =>
      'Mettre à jour / réinstaller le package';

  @override
  String get packageInstallNotDetected =>
      'La commande a réussi, mais le package installé n’a pas été détecté. Vérifiez le journal et les chemins d’installation.';

  @override
  String get packageRequiresUbuntu =>
      'Ce package nécessite Ubuntu/apt, mais le rootfs Ubuntu avec accès root n’est pas prêt. Démarrez ou réparez Ubuntu PRoot dans les paramètres de l’environnement.';

  @override
  String packageInstallStarted(String name) {
    return 'Démarrage de l’installation : $name…';
  }

  @override
  String packageInstallSucceeded(String name) {
    return 'Le package $name a été installé.';
  }

  @override
  String packageInstallExitCode(int code) {
    return 'Le processus s’est terminé avec le code $code.';
  }

  @override
  String packageInstallingName(String name) {
    return 'Installation : $name';
  }

  @override
  String packageUpdatingName(String name) {
    return 'Mise à jour : $name';
  }

  @override
  String get packageRunningStatus => 'En cours…';

  @override
  String get packageErrorStatus => 'Erreur';

  @override
  String get packageStopAction => 'Arrêter';

  @override
  String get packageRetryAction => 'Réessayer';

  @override
  String get packageEnvironmentRootfs =>
      'Environnement : Native Root + Ubuntu (installation avec apt)';

  @override
  String get packageEnvironmentNative =>
      'Environnement : Android Native Root Kernel (sans Ubuntu)';

  @override
  String get packageEnvironmentProot => 'Environnement : Android PRoot';

  @override
  String get packageCheckUpdatesTooltip =>
      'Rechercher les mises à jour des packages et de la CLI';

  @override
  String get packageCheckingUpdates =>
      'Vérification des mises à jour des packages et des agents CLI…';

  @override
  String get packageCheckUpdatesComplete =>
      'Inventaire des packages et vérification des mises à jour terminées.';

  @override
  String packageEnvCurrent(String glibc) {
    return 'L\'environnement Linux est à jour (Ubuntu 24.04 / GLIBC $glibc)';
  }

  @override
  String packageEnvSummary(String os, String glibc, String flutter) {
    return 'Système d\'exploitation : $os · GLIBC : $glibc · Flutter : $flutter';
  }

  @override
  String get packageBaseImageIncludes =>
      'L\'image de base comprend Git, Node.js, Python 3, Clang/CMake, JDK 17 et Flutter.';

  @override
  String get packageMigrationToUbuntuTitle =>
      'Mise à niveau vers Ubuntu 24.04 + Flutter 3.50';

  @override
  String get packageMigrationStartedTitle =>
      'Mise à jour de l\'environnement Linux';

  @override
  String get packageMigrationWhatChanges => 'Ce qui va changer :';

  @override
  String get packageMigrationUbuntu => 'Ubuntu 20.04 → Ubuntu 24.04 LTS';

  @override
  String get packageMigrationGlibc =>
      'GLIBC 2.31 → GLIBC 2.39 (requis par Dart 3.14)';

  @override
  String get packageMigrationFlutter => 'Flutter 3.47.8 → Flutter 3.50.0';

  @override
  String get packageMigrationWhatPreserved => 'Ce qui sera conservé :';

  @override
  String get packageMigrationProjectFiles =>
      'Projets (/root/projects), .ssh, .gitconfig et .gemini';

  @override
  String get packageMigrationIdeSettings =>
      'Paramètres IDE et dossiers d\'espace de travail ouverts';

  @override
  String get systemCleanerTitle =>
      'Supprimer les fichiers indésirables du système';

  @override
  String get systemCleanerSubtitle =>
      'Caches Gradle, Dart, npm et APT, ainsi que fichiers temporaires';

  @override
  String get systemCleanAction => 'Faire le ménage';

  @override
  String get systemCleanerDialogTitle => 'Nettoyage du système';

  @override
  String get systemCleanerScanProgress =>
      'Analyse des caches et des fichiers temporaires…';

  @override
  String systemCleanerScanError(String error) {
    return 'Échec de l\'analyse : $error';
  }

  @override
  String systemCleanerFreedSpace(String size) {
    return 'Libéré $size';
  }

  @override
  String systemCleanerDeleteSelected(String size) {
    return 'Supprimer ($size)';
  }

  @override
  String get systemCleanerNothingSelected => 'Rien à supprimer';

  @override
  String get packageCliAgentsSubtitle =>
      'Agents terminaux autonomes : Antigravity CLI, Claude Code et DeepSeek Harness';

  @override
  String get packageCheckingOfficialCliUpdates =>
      'Vérification des mises à jour officielles de l\'agent CLI…';

  @override
  String get packageCliChecking => 'Vérification…';

  @override
  String get packageCliUpdates => 'Mises à jour';

  @override
  String packageCliUpdateAvailable(String version) {
    return 'La version v$version est disponible. Appuyez pour mettre à jour.';
  }

  @override
  String get packageCliUpdate => 'Mise à jour';

  @override
  String get packageCliUpToDate => 'À jour';

  @override
  String packageCliUpdateToVersion(String version) {
    return 'Mise à jour vers v$version';
  }

  @override
  String get packageImageBadge => 'En image';

  @override
  String get packageDetailsAction => 'Détails';

  @override
  String packageMegabytesFormat(String size) {
    return '$size Mo';
  }

  @override
  String packageKilobytesFormat(String size) {
    return '$size Ko';
  }

  @override
  String get packageCliAgentsTitle => 'Agents CLI de développement';

  @override
  String get packageInstallStopped =>
      'Installation annulée par l\'utilisateur.';

  @override
  String get uiKeyboard62384 => 'Clavier';

  @override
  String get uiMoreCommandsPanelSettings8759b =>
      'Plus de commandes et de paramètres de panneau';

  @override
  String get uiConfigureButtons9a374 => 'Configurer les boutons';

  @override
  String get uiAddTerminalButton47a06 => 'Ajouter un bouton de terminal';

  @override
  String get uiButtonLabel0195c => 'Étiquette du bouton';

  @override
  String get uiCommand2e689 => 'Commande';

  @override
  String get uiCanceldc4f0 => 'Annuler';

  @override
  String get uiAdd9f176 => 'Ajouter';

  @override
  String get uiTerminalActionBarSetup17a1f =>
      'Configuration de la barre d\'action du terminal';

  @override
  String get uiResetDefaults665e5 => 'Réinitialiser les valeurs par défaut';

  @override
  String get uiShowMoreGridButtona2edf =>
      'Afficher le bouton \"Plus\" (Grille)';

  @override
  String get uiSingleRowCompactMode92ca3 => 'Mode compact à une rangée';

  @override
  String get uiSingleHorizontalScrollStrip5e672 =>
      'Bande de défilement horizontale unique';

  @override
  String get uiAddCustomCommandScript6db3f =>
      'Ajouter une commande/un script personnalisé';

  @override
  String get uiKeysListToggleVisibilityDeleteabd7a =>
      'Liste des clés (basculer la visibilité/supprimer) :';

  @override
  String get uiDelete1da4c => 'Supprimer';

  @override
  String get uiTabAutocomplete12f43 => 'Onglet / Saisie semi-automatique';

  @override
  String get uiToggleCtrl33dbb => 'Basculer Ctrl';

  @override
  String get uiToggleAltc76a1 => 'Basculer Alt';

  @override
  String get uiEnterConfirm5ac42 => 'Entrer / Confirmer';

  @override
  String get uiInterruptProcessCtrlC56fb7 =>
      'Interrompre le processus (Ctrl+C)';

  @override
  String get uiToolsAiHubb6905 => 'Outils et centre d\'IA';

  @override
  String get uiInsertFilePathf0308 => 'Insérer le chemin du fichier';

  @override
  String get uiPasteFromClipboard2b29e => 'Coller depuis le presse-papiers';

  @override
  String get uiLeft89404 => 'Gauche';

  @override
  String get uiUpa7dd0 => 'En haut';

  @override
  String get uiDowna7bb5 => 'Vers le bas';

  @override
  String get uiRightb91a5 => 'Droite';

  @override
  String get uiToggleShift32db6 => 'Basculer Maj';

  @override
  String get uiKeyboardHoldToConfigureButtons8f18c =>
      'Clavier (maintenir enfoncé pour configurer les boutons)';

  @override
  String get uiAllCommandsShortcutsSymbolsb9ee8 =>
      'Toutes les commandes, raccourcis et symboles';

  @override
  String get uiDeleteCharacterBackspaceDelete705cc =>
      'Supprimer un caractère (Retour arrière / Supprimer)';

  @override
  String get uiUpCommandHistoryeb8c9 => 'Haut (Historique des commandes)';

  @override
  String get uiEndOfLineEnd71bb5 => 'Fin de ligne (Fin)';

  @override
  String get uiToggleKeyboard18f57 => 'Basculer le clavier';

  @override
  String get uiSelectAll10b05 => 'Sélectionner tout';

  @override
  String get uiCopyAll506de => 'Copier tout';

  @override
  String get uiTextSelectione6353 => 'Sélection de texte';

  @override
  String get uiClearCL03c75 => 'Effacer (C-L)';

  @override
  String get uiCZSuspendd0ad6 => 'CZ (Suspendre)';

  @override
  String get uiCALineStartc4d32 => 'C-A (démarrage de ligne)';

  @override
  String get uiCELineEnd324f3 => 'C-E (fin de ligne)';

  @override
  String get uiCUEraseLine3c811 => 'C-U (effacer la ligne)';

  @override
  String get uiCWEraseWord685aa => 'CW (Effacer le mot)';

  @override
  String get uiGitLogGraph84767 => 'journal git (graphique)';

  @override
  String get uiAdditionalKeysCommands1a7e8 =>
      'Touches et commandes supplémentaires';

  @override
  String get uiConfigureTerminalKeysPluginsd5e7d =>
      'Configurer les clés et plugins du terminal';

  @override
  String get uiToggleMoreButtonAddCustomCommandsd8427 =>
      'Activez le bouton \"Plus\", ajoutez des commandes personnalisées, gérez les clés du plugin';

  @override
  String get uiNavigationSelectioned302 => 'NAVIGATION & SÉLECTION';

  @override
  String get uiQuickCommandsf08e6 => 'COMMANDES RAPIDES';

  @override
  String get uiSpecialSymbolsff833 => 'SYMBOLES SPÉCIAUX';

  @override
  String get uiSaveFiledbfef => 'Enregistrer le fichier';

  @override
  String get uiSaveCurrentActiveFileChangesTod8990 =>
      'Enregistrer les modifications actuelles du fichier actif sur le disque';

  @override
  String get uiFormatDocument1a258 => 'Formater le document';

  @override
  String get uiFormatCodeInTheCurrentActiveb5bb7 =>
      'Formater le code dans le document actif actuel à l\'aide de LSP';

  @override
  String get uiToggleWordWrap7d3fb =>
      'Activer/désactiver le retour à la ligne automatique';

  @override
  String get uiToggleLineWrappingInTheEditor56e99 =>
      'Activer le retour à la ligne dans la fenêtre de l\'éditeur';

  @override
  String get uiToggleLineNumbers5e54e => 'Basculer les numéros de ligne';

  @override
  String get uiShowOrHideEditorLineNumbers4cb24 =>
      'Afficher ou masquer la colonne des numéros de ligne de l\'éditeur';

  @override
  String get uiToggleMinimap38a12 => 'Basculer la mini-carte';

  @override
  String get uiShowOrHideTheVisualEditor8467e =>
      'Afficher ou masquer l\'aperçu de la carte de code de l\'éditeur visuel';

  @override
  String get uiToggleFormatOnSave7f677 =>
      'Activer le format lors de l\'enregistrement';

  @override
  String get uiAutomaticallyFormatFilesWheneverTheyAre74794 =>
      'Formater automatiquement les fichiers chaque fois qu\'ils sont enregistrés';

  @override
  String get uiRunProject29d45 => 'Exécuter le projet';

  @override
  String get uiBuildAndRunTheCurrentFlutter2f5f7 =>
      'Créer et exécuter le projet Flutter/Dart actuel';

  @override
  String get uiStopRunningProjecta1132 => 'Arrêter l\'exécution du projet';

  @override
  String get uiStopTheCurrentlyRunningProjectProcess066a2 =>
      'Arrêter le processus de projet en cours d\'exécution';

  @override
  String get uiOpenSettingsb138c => 'Ouvrir les paramètres';

  @override
  String get uiGoToTheGlobalApplicationSettingsd5510 =>
      'Accédez à l\'écran des paramètres globaux de l\'application';

  @override
  String get uiShowTerminalPanel131cb => 'Afficher le panneau des terminaux';

  @override
  String get uiOpenTheBottomPanelWithThe2724a =>
      'Ouvrez le panneau inférieur avec la vue du terminal';

  @override
  String get uiCloseCurrentEditorTab12f57 => 'Fermer l\'onglet Éditeur actuel';

  @override
  String get uiCloseTheActiveFileAndTab26f3a =>
      'Fermez le fichier actif et le panneau d\'onglets';

  @override
  String get uiToggleThemeMode537f5 => 'Basculer le mode thème';

  @override
  String get uiSwitchBetweenLightAndDarkVisual03aec =>
      'Basculez entre les thèmes visuels clairs et sombres';

  @override
  String get uiFindAndReplace06715 => 'Rechercher et remplacer';

  @override
  String get uiOpenFindAndReplacePanelCtrl64b41 =>
      'Ouvrir le panneau Rechercher et remplacer (Ctrl+H)';

  @override
  String get uiFindInFile1eeed => 'Rechercher dans le fichier';

  @override
  String get uiOpenFindPanelCtrlF7e5fe =>
      'Ouvrir le panneau de recherche (Ctrl+F)';

  @override
  String get uiCutLine15cab => 'Ligne de coupe';

  @override
  String get uiCutTheCurrentLine334fa => 'Couper la ligne actuelle';

  @override
  String get uiDuplicateLineaa8ff => 'Ligne en double';

  @override
  String get uiDuplicateTheCurrentLineBelowd1f09 =>
      'Dupliquer la ligne actuelle ci-dessous';

  @override
  String get uiDeleteLine7f02d => 'Supprimer la ligne';

  @override
  String get uiDeleteTheCurrentLinef4b3a => 'Supprimer la ligne actuelle';

  @override
  String get uiMoveLineUpc6ad9 => 'Déplacer la file vers le haut';

  @override
  String get uiMoveTheCurrentLineUpceaab =>
      'Déplacer la ligne actuelle vers le haut';

  @override
  String get uiMoveLineDown01fee => 'Déplacer la ligne vers le bas';

  @override
  String get uiMoveTheCurrentLineDownd3235 =>
      'Déplacer la ligne actuelle vers le bas';

  @override
  String get uiSelectAll4a529 => 'Sélectionner tout';

  @override
  String get uiSelectAllTextInFileaa7c5 =>
      'Sélectionnez tout le texte du fichier';

  @override
  String get uiMultiCursorAllOccurrences883f5 =>
      'Multi-curseur : toutes les occurrences';

  @override
  String get uiAddCursorToAllOccurrencesOf9f787 =>
      'Ajouter un curseur à toutes les occurrences du texte sélectionné';

  @override
  String get uiFoldAll650bc => 'Pliez tout';

  @override
  String get uiFoldAllCodeBlocksInFile82e26 =>
      'Pliez tous les blocs de code dans le fichier';

  @override
  String get uiUnfoldAllfc26c => 'Déplier tout';

  @override
  String get uiUnfoldAllFoldedCodeBlocks6a4c5 =>
      'Dépliez tous les blocs de code pliés';

  @override
  String get uiRunTests052c8 => 'Exécuter des tests';

  @override
  String get uiRunTestsForTheCurrentProjectefe70 =>
      'Exécuter des tests pour le projet en cours';

  @override
  String get uiClearTerminal9f2c2 => 'Effacer le terminal';

  @override
  String get uiClearTerminalOutput33d3e => 'Effacer la sortie du terminal';

  @override
  String get uiTogglePanele75e6 => 'Basculer le panneau';

  @override
  String get uiHideShowBottomPanel99368 =>
      'Masquer/afficher le panneau inférieur';

  @override
  String get uiShowProblems5f204 => 'Afficher les problèmes';

  @override
  String get uiOpenProblemsPanelErrorsAndWarningse89fc =>
      'Ouvrir le panneau des problèmes (erreurs et avertissements)';

  @override
  String get uiTypeACommandc4b0f => 'Tapez une commande...';

  @override
  String get uiCommandsafff5 => 'COMMANDES';

  @override
  String get uiCopyPath9ffa1 => 'Copier le chemin';

  @override
  String get uiShareFile54019 => 'Partager un fichier';

  @override
  String get uiAddTerminalKey0d160 => 'Ajouter une clé de terminal';

  @override
  String get uiKeyLabelEGGitRun9cda2 =>
      'Étiquette de clé (par exemple, Git, Run)';

  @override
  String get uiCommandOrSymbolc316d => 'Commande ou symbole';

  @override
  String get uiRow9f8a4 => 'Rangée:';

  @override
  String get uiRow105c7e => 'Rangée 1';

  @override
  String get uiRow27982b => 'Rangée 2';

  @override
  String get uiUiKeypadCustomizer6655b =>
      'Personnalisateur d\'interface utilisateur et de clavier';

  @override
  String get uiResetDefaults384cd => 'Réinitialiser les valeurs par défaut';

  @override
  String get uiSave0d1a0 => 'Sauvegarder';

  @override
  String get uiVirtualKeysc3b8c => 'Clés virtuelles';

  @override
  String get uiTerminalTabsef0e0 => 'Onglets des terminaux';

  @override
  String get uiSidebar055e3 => 'Barre latérale';

  @override
  String get uiBottomNav94f09 => 'Navigation inférieure';

  @override
  String get uiAiPromptJson4f27f => 'Invite IA et JSON';

  @override
  String get uiLiveKeypadPreviewf1975 => 'APERÇU DU CLAVIER EN DIRECT :';

  @override
  String get uiButtonHeight2342f => 'Hauteur du bouton';

  @override
  String get uiFontSize8ed0a => 'Taille de la police';

  @override
  String get uiCompact1RowModebef73 => 'Mode compact à 1 rang';

  @override
  String get uiShowMoreGridButton281ad =>
      'Afficher le bouton \"Plus\" (Grille)';

  @override
  String get uiAddCustomKeyCommandb7ac6 =>
      'Ajouter une clé/commande personnalisée';

  @override
  String get uiTerminal04873 => 'Terminal';

  @override
  String get uiRun495ff => 'Courir';

  @override
  String get uiBuildLogs62f5a => 'Journaux de construction';

  @override
  String get uiAppLogsAdb6bf9c => 'Journaux d\'applications et BAD';

  @override
  String get uiProblemsa6e96 => 'Problèmes';

  @override
  String get uiDebugger320c7 => 'Débogueur';

  @override
  String get uiScreenUsbeb3a8 => 'Écran et USB';

  @override
  String get uiExplorer13140 => 'Explorateur';

  @override
  String get uiSearchc3592 => 'Recherche';

  @override
  String get uiStructure3acc1 => 'Structure';

  @override
  String get uiDiskAnalyzere7b49 => 'Analyseur de disque';

  @override
  String get uiProblems475df => 'Problèmes';

  @override
  String get uiPreview2379f => 'Aperçu';

  @override
  String get uiPackages44da3 => 'Forfaits';

  @override
  String get uiRun77b4f => 'Courir';

  @override
  String get uiBuildApk81122 => 'Créer un APK';

  @override
  String get uiLiveShare69662 => 'Partage en direct';

  @override
  String get uiPlugins14dda => 'Plugins';

  @override
  String get uiIdeLogsa8477 => 'Journaux IDE';

  @override
  String get uiShowMobileBottomNavigationd7bd8 =>
      'Afficher la navigation inférieure mobile';

  @override
  String get uiButtonFilesdabbe => 'Bouton \"Fichiers\"';

  @override
  String get uiButtonEditora3327 => 'Bouton \"Editeur\"';

  @override
  String get uiButtonTerminale0a43 => 'Bouton \"Terminal\"';

  @override
  String get uiCopyPromptForAiAgentdc01b => 'Copier l\'invite pour l\'agent IA';

  @override
  String get uiSort3f40d => 'Trier';

  @override
  String get uiFullUiCustomizerTabsCodeForAi7289f =>
      '🎨 Personnalisateur complet de l\'interface utilisateur, onglets et code pour l\'IA';

  @override
  String get uiHideToLeaveMoreSpaceForCustom9fa67 =>
      'Masquer pour laisser plus d\'espace pour les touches de commande personnalisées';

  @override
  String get uiUiLayoutSavedToQuantumPluginsUic1bc3 =>
      'Disposition de l\'interface utilisateur enregistrée dans .quantum/plugins/ui_layout.json !';

  @override
  String get uiPromptAndJsonCopiedPasteIntoInf87e6 =>
      '📋 Invite et JSON copiés ! Collez dans l\'agent du terminal.';

  @override
  String get uiLiveTweakUiExportLayoutForAi9b7b3 =>
      'Ajustement en direct de l\'interface utilisateur et de la présentation d\'exportation pour l\'agent IA';

  @override
  String get uiReorderToggleKeysDragHandleToReorderc1c30 =>
      'RÉORGANISER ET TOUCHES BASCULEMENT (Faites glisser la poignée pour réorganiser) :';

  @override
  String get uiTerminalPanelTabsToggleVisibilityDragTo20305 =>
      'ONGLETS DU PANNEAU DE TERMINAL (basculez la visibilité et faites glisser pour réorganiser) :';

  @override
  String get uiSidebarActivityBarToggleVisibilityDragToa0a51 =>
      'BARRE D\'ACTIVITÉ DE LA BARRE LATÉRALE (basculer la visibilité et faire glisser pour réorganiser) :';

  @override
  String get uiQuickSwitcherBarAtTheBottomOf700dd =>
      'Barre de commutation rapide en bas de l\'écran';

  @override
  String get uiRunAnAgentAgyClaudeInThe65167 =>
      'Exécutez un agent (agy / Claude) dans le terminal QuantumIDE et demandez-lui de changer l\'interface utilisateur — il édite directement le plugin JSON et se met à jour en direct !';

  @override
  String get uiCustomizeButtonsTabs4f9c2 =>
      'Personnaliser les boutons et les onglets';

  @override
  String uiAgentLayoutPrompt(String json) {
    return '# Instruction pour l\'agent IA dans le terminal (agy / Antigravity) :\nEnregistrez la configuration de disposition de l\'interface utilisateur JSON suivante dans :\n`.quantum/plugins/ui_layout.json`\n(ou dans `/root/.quantum/plugins/ui_layout.json`)\nQZLINEBREAK QuantumIDE appliquera instantanément la disposition en temps réel !\nQZLINEBREAK ```json\n$json\n``` QZLINEBREAK';
  }

  @override
  String uiLayoutKeyHeightFont(String height, String font) {
    return 'Hauteur : ${height}px | Police : ${font}px';
  }

  @override
  String uiActiveKeysCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# touches actives',
      one: '# touche active',
      zero: 'Aucune touche active',
    );
    return '$_temp0';
  }

  @override
  String get scrBackToQuantumide799b18 => 'Retour à QuantumIDE';

  @override
  String get scrBranchConversation681a60 => 'Conversation de branche';

  @override
  String get scrViewAgentRun2ffcd0 => 'Afficher l\'exécution de l\'agent';

  @override
  String get scrOpenSidebar24d219 => 'Ouvrir la barre latérale';

  @override
  String get scrNewChat364e70 => 'Nouvelle discussion';

  @override
  String get scrListeningSpeakYourMessage9f5f5f =>
      '🎙️ À l\'écoute... Dites votre message';

  @override
  String get scrAttachFiles137135 => 'Joindre des fichiers';

  @override
  String get scrSearchChats9ad51d => 'Rechercher des discussions';

  @override
  String get scrRenameChat3c1a5c => 'Renommer la discussion';

  @override
  String get scrChatTitleebf6ab => 'Titre du chat';

  @override
  String get scrTableMarkdownCopiedToClipboardab1079 =>
      'Démarquage du tableau copié dans le presse-papiers';

  @override
  String get scrTableCopiedAsCsvExcelFormat5b8991 =>
      'Tableau copié au format CSV (format Excel)';

  @override
  String get scrShareImageeed2ce => 'Partager l\'image';

  @override
  String get scrSaveImage26b59e => 'Enregistrer l\'image';

  @override
  String get scrExpandTable2bc101 => 'Développer le tableau';

  @override
  String get scrCopyTableff4bcd => 'Copier le tableau';

  @override
  String get scrSearchWithinTable32a106 => 'Rechercher dans le tableau…';

  @override
  String get scrEditMessage96116a => 'Modifier le message';

  @override
  String get scrMessageCopiedToClipboard06eaef =>
      'Message copié dans le presse-papier';

  @override
  String get scrCopyResponse462164 => 'Copier la réponse';

  @override
  String get scrParametersCopied1560cd => 'Paramètres copiés';

  @override
  String get scrOutputCopied4f221e => 'Sortie copiée';

  @override
  String get scrEditResend7e7f2d => 'Modifier et renvoyer';

  @override
  String get scrImageDeletedSuccessfullyddd079 => 'Image supprimée avec succès';

  @override
  String get scrRefreshGallery876b9a => 'Actualiser la galerie';

  @override
  String get scrQrPreviewbb98ca => 'Aperçu QR';

  @override
  String get scrReloadPage6e41ee => 'Recharger la page';

  @override
  String get scrMobileLivePreviewQre25d8e => 'Aperçu en direct sur mobile (QR)';

  @override
  String get scrOpenInBrowser56c8f9 => 'Ouvrir dans le navigateur';

  @override
  String get scrNoFileSelectedf76f1c => 'Aucun fichier sélectionné';

  @override
  String get scrCopiedUrlToClipboard12c5db =>
      'URL copiée dans le presse-papiers';

  @override
  String get scrNetworkAdapter79a3f5 => 'Adaptateur réseau';

  @override
  String get scrCopyUrl1ad646 => 'Copier l\'URL';

  @override
  String get scrNoFilesOpenToPreview231b60 =>
      'Aucun fichier ouvert pour prévisualiser';

  @override
  String get scrLivePreviewa62da9 => 'Aperçu en direct';

  @override
  String get scrDeviceSimulatorIphoneGalaxyIpada43ef6 =>
      'Simulateur d\'appareil (iPhone, Galaxy, iPad)';

  @override
  String get scrGhpXxxxxxxxxxxxGithubPatXxxx888987 =>
      'ghp_xxxxxxxxxxxx / github_pat_xxxx';

  @override
  String get scrOpenrouterApiKeySkOrV14cb859 =>
      'Clé API OpenRouter (sk-or-v1-...)';

  @override
  String get scrGoogleGeminiApiKey8b5435 => 'Clé API Google Gemini';

  @override
  String get scrDeepseekApiKeyce51a0 => 'Clé API DeepSeek';

  @override
  String get scrOpenaiApiKeyed0504 => 'Clé API OpenAI';

  @override
  String get scrAnthropicClaudeApiKeye0b9b6 => 'Clé API Anthropique Claude';

  @override
  String get scrGroqApiKey1edb3d => 'Clé API Groq';

  @override
  String get scrXaiGrokApiKey055efa => 'Clé API xAI (Grok)';

  @override
  String get scrMistralApiKey81c3ad => 'Clé API Mistral';

  @override
  String get scrTabAutocompletef85f02 => 'Onglet / Saisie semi-automatique';

  @override
  String get scrHoldCtrl0c459a => 'Maintenir Ctrl';

  @override
  String get scrHoldAlt9544e9 => 'Maintenez Alt';

  @override
  String get scrHoldShift2f4dec => 'Maintenir Shift';

  @override
  String get scrEnterConfirma7e58b => 'Entrer / Confirmer';

  @override
  String get scrPasteFromClipboard361c71 => 'Coller depuis le presse-papiers';

  @override
  String get scrInterruptProcessCtrlC046af5 =>
      'Interrompre le processus (Ctrl+C)';

  @override
  String get scrUpHistory76d36e => 'Haut (Historique)';

  @override
  String get scrSearchLogs1b1751 => 'Rechercher des journaux...';

  @override
  String get scrNewTaskCronJob2ce82a => 'Nouvelle tâche/tâche Cron';

  @override
  String get scrRecurringDailyCronJob06610e =>
      'Travail Cron quotidien récurrent';

  @override
  String get scrAddTask44e578 => 'Ajouter une tâche';

  @override
  String get scrNoActiveTasksOrReminders9e9616 =>
      'Aucune tâche active ni rappel';

  @override
  String get scrTaskTitleEGDrinkWaterbc0391 =>
      'Titre de la tâche (par exemple, boire de l\'eau)';

  @override
  String get scrPromptInstructionEGRemindMe42bd2d =>
      'Invite/instruction (par exemple, rappelez-moi de boire de l\'eau)';

  @override
  String get scrTelegramBridgeConfiguredc1f885 => 'Pont Telegram configuré !';

  @override
  String get scrBotTokenFromBotfather7028e0 => 'Jeton de robot (de @BotFather)';

  @override
  String get scrAllowedChatIdOptionalFilter79d0a1 =>
      'ID de chat autorisé (filtre facultatif)';

  @override
  String get scrLeaveBlankToAllowAnyChat92a58a =>
      'Laissez vide pour autoriser toute discussion ou restreindre votre identifiant Telegram.';

  @override
  String get scrMcpMarketplace3cd9c7 => 'Marché MCP';

  @override
  String get scrReconnectAllc27d36 => 'Reconnecter tout';

  @override
  String get scrStorageAccessFrameworkSaf50ac11 =>
      'Cadre d\'accès au stockage (SAF)';

  @override
  String get scrAgentMemoryRecall2bfa1b => 'Mémoire et rappel des agents';

  @override
  String get scrEnableLongTermRagMemoryStore73f349 =>
      'Activer le stockage de mémoire RAG à long terme';

  @override
  String get scr2Threadsf113dd => '2 fils';

  @override
  String get scr4Threadsa924fa => '4 fils';

  @override
  String get scr6Threadsf8fb37 => '6 fils';

  @override
  String get scr8Threads5795d5 => '8 fils';

  @override
  String get scrCpu0aa1cde => 'Processeur (0)';

  @override
  String get scr8Layers4c8ecb => '8 couches';

  @override
  String get scr16Layers09879c => '16 couches';

  @override
  String get scr24Layers3619b2 => '24 couches';

  @override
  String get scr32Layers81c43f => '32 couches';

  @override
  String get scr10Fast09026f => '10 (rapide)';

  @override
  String get scr20Balancedb48e84 => '20 (équilibré)';

  @override
  String get scr30High257fd3 => '30 (élevé)';

  @override
  String get scr50Ultra377fcc => '50 (Ultra)';

  @override
  String get scr11Squarefb20a9 => 'Carré 1:1';

  @override
  String get scr169Landscapecbee15 => '16:9 Paysage';

  @override
  String get scr916Portrait9942b6 => '9:16 Portrait';

  @override
  String get scrEulerA1c4180 => 'Euler A.';

  @override
  String get scrDpm2m9fb4d2 => 'DPM++ 2M';

  @override
  String get scrImportGgufModel49311e => 'Importer GGUF / Modèle';

  @override
  String get scrPersonaName4a8baf => 'Nom du personnage';

  @override
  String get scrEGPythonExpert4fca29 => 'par ex. Expert Python';

  @override
  String get scrSystemPromptInstructions6f7595 =>
      'Instructions d\'invite du système';

  @override
  String get scrYouAreAnExpertPythonEngineerc7c260 =>
      'Vous êtes un ingénieur Python expert...';

  @override
  String get scrWipeAllAppDataa3403e =>
      'Effacer toutes les données de l\'application ?';

  @override
  String get scrWipeEverything68c59b => 'Essuyez tout';

  @override
  String get scrAllChatHistoryWipedCleanly0d53ed =>
      'Tout l’historique des discussions a été effacé proprement.';

  @override
  String get scrVersion100Build19ef9ff => 'Version 1.0.0 (version 1)';

  @override
  String get scrWipeAllLocalData4d16fb => 'Effacer toutes les données locales';

  @override
  String get scrHermesMemoryUpdatedSuccessfully843899 =>
      'Mémoire Hermès mise à jour avec succès !';

  @override
  String get scrResetEvolutionMemory3ece62 =>
      'Réinitialiser la mémoire d\'évolution ?';

  @override
  String get scrMemoryResetToCleanDefaults07ce20 =>
      'Réinitialisation de la mémoire pour nettoyer les valeurs par défaut.';

  @override
  String get scrResetMemoryToDefaultsf56fd0 =>
      'Réinitialiser la mémoire aux valeurs par défaut';

  @override
  String get scrSystemPersonas7d1565 => 'Personnages système';

  @override
  String get scrMakeDefault99e945 => 'Par défaut';

  @override
  String get scrGenerationParametersSaved461ab5 =>
      'Paramètres de génération enregistrés !';

  @override
  String get scrGlobalSystemPromptOptionalbe8e4d =>
      'Invite système globale (facultatif)';

  @override
  String get scrDefaultGlobalInstructionsPrependedToAll00ce2d =>
      'Instructions globales par défaut ajoutées à toutes les discussions...';

  @override
  String get scrMakeDefaultProvideraed357 => 'Créer un fournisseur par défaut';

  @override
  String get scrProviderTyped67c82 => 'Type de fournisseur';

  @override
  String get scrDisplayName8d6b34 => 'Nom d\'affichage';

  @override
  String get scrBaseUrl1dbd61 => 'URL de base';

  @override
  String get scrModelNameId66e1ea => 'Nom/ID du modèle';

  @override
  String get scrEGGpt4oOpencodeZenbf7902 => 'par ex. gpt-4o, opencode-zen';

  @override
  String get scrAutoExtractedAccessTokenFromCallback773cab =>
      '✨ Jeton d\'accès automatiquement extrait de l\'URL de rappel !';

  @override
  String get scrFastmcpCalcfa794d => 'Calcul FastMCP';

  @override
  String get scrPcToolsSse983c70 => 'Outils PC (SSE)';

  @override
  String get scrNotionMcpfddf9b => 'Notion MCP';

  @override
  String get scrGithubMcp8d959f => 'GitHub MCP';

  @override
  String get scrLinearMcp548d2e => 'MCP linéaire';

  @override
  String get scrLocalMemory1c25a1 => 'Mémoire locale';

  @override
  String get scrServerNameOptional44927d => 'Nom du serveur (facultatif)';

  @override
  String get scrEGLinearMcpNotionMcp27e6f7 =>
      'par ex. MCP linéaire / Notion MCP / GitHub MCP';

  @override
  String get scrServerUrl1d5d1e => 'URL du serveur';

  @override
  String get scrHeaderKeyName981a3b => 'Nom de la clé d\'en-tête';

  @override
  String get scrEGXApiKeyNotion114800 => 'par ex. Clé X-API, version Notion';

  @override
  String get scrPasteTokene4e79a => 'Coller le jeton';

  @override
  String get scrOauthAuthorizationUrlPortal502dee =>
      'URL/portail d\'autorisation OAuth';

  @override
  String get scrAccessTokenOrRedirectCallbackUrl27da2d =>
      'Jeton d\'accès OU URL de rappel de redirection';

  @override
  String get scrPasteAutoExtractToken52b272 =>
      'Coller et extraire automatiquement le jeton';

  @override
  String get scrToggleMcpServers51b281 => 'Basculer les serveurs MCP';

  @override
  String get scrOpenInEditore7f612 => 'Ouvrir dans l\'éditeur';

  @override
  String get scrFileDoesNotExist45372e => 'Le fichier n\'existe pas';

  @override
  String get scrExtractZipe03f9b => 'Extraire le code postal';

  @override
  String get scrCompressToZiped33ff => 'Compresser en ZIP';

  @override
  String get scrClosePreviewed326d => 'Fermer l\'aperçu';

  @override
  String get scrSortFiles0251b8 => 'Trier les fichiers';

  @override
  String get scrSearchInFolder463d56 => 'Rechercher dans le dossier...';

  @override
  String get scrScanProject997f01 => 'Projet de numérisation';

  @override
  String get scrPreviousMatch2504a1 => 'Match précédent';

  @override
  String get scrNextMatch7b9643 => 'Prochain match';

  @override
  String get scrToggleReplacebcfb9c => 'Basculer Remplacer';

  @override
  String get scrReplaceCurrentae13d7 => 'Remplacer le courant';

  @override
  String get scrReplaceAll9bc1c6 => 'Remplacer tout';

  @override
  String get scrOpenAtLeast2FilesTo71f9ee =>
      'Ouvrez au moins 2 fichiers pour utiliser la vue fractionnée';

  @override
  String get scrForcePush87477f => 'Forcer la poussée';

  @override
  String get scrOpenASqliteDatabase26ac1f =>
      'Ouvrir une base de données SQLite';

  @override
  String get scrBrowseFiles91b808 => 'Parcourir les fichiers';

  @override
  String get scrSelectFromTableName9c24ea => 'SELECT * FROM nom_table';

  @override
  String get scrRegularExpression469415 => 'Expression régulière';

  @override
  String get scrICaseInsensitive618b07 => 'i (insensible à la casse)';

  @override
  String get scrMMultiLine4c31cd => 'm (multiligne)';

  @override
  String get scrSDotAll6c8dc6 => 's (Point-Tout)';

  @override
  String get scrTestStringa5103f => 'Chaîne de test';

  @override
  String get scrEnterRegexPattern4f16a7 =>
      'Entrez le modèle d\'expression régulière...';

  @override
  String get scrEnterTestStringcc7e1a => 'Entrez la chaîne de test...';

  @override
  String get scrEnterTextf211cc => 'Saisissez le texte...';

  @override
  String get scrRetrySetupbdcb0f => 'Réessayer la configuration';

  @override
  String get scrCopiedToClipboard0e7383 => 'Copié dans le presse-papiers';

  @override
  String get scrSendRequest590b37 => 'Envoyer la demande';

  @override
  String get scrRequestBodyJsonf8d74a => 'Corps de la requête (JSON)';

  @override
  String get scrCopyResponsefab0fa => 'Copier la réponse';

  @override
  String get scrCodeCopiedToClipboard7b46fa =>
      'Code copié dans le presse-papier';

  @override
  String get scrAuto30278b => 'Actualiser la page';

  @override
  String get scrAutoef590d => 'Cloner par URL';

  @override
  String get scrAutob3fd71 => 'Créer un token dans le navigateur (1 clic)';

  @override
  String get scrAutoa3cf8d =>
      'Cloner un référentiel public à l\'aide d\'un lien';

  @override
  String get scrAuto90edc1 => 'Cloner vers l\'URL/le propriétaire/le dépôt';

  @override
  String get scrAuto9da8b4 => 'Télécharger en entier';

  @override
  String get scrAuto8051f2 =>
      'Rechercher dans les référentiels ou coller l\'URL...';

  @override
  String get scrAuto9b55d0 => 'Branche (facultatif, par exemple principal)';

  @override
  String get scrAutocb2447 => 'Coller depuis le presse-papiers';

  @override
  String get scrAutoaf4603 => 'Vérifier les mises à jour des packages';

  @override
  String get scrAuto22b8b5 => 'Paquet de mise à jour';

  @override
  String get scrAuto35b97b => 'Créer un plugin';

  @override
  String get scrAutobd829e => 'Modifier le code';

  @override
  String get scrAuto3aac83 => 'Supprimer le plugin ?';

  @override
  String get scrAuto6331bf => 'Supprimer le plugin';

  @override
  String get scrAuto5f6218 => 'Nom du plugin';

  @override
  String get scrAutocf8a38 => 'Markdown copié dans le presse-papiers';

  @override
  String get scrAutof5f69b => 'Ouvrir l\'éditeur';

  @override
  String get scrAutoedd9ba => 'Copier la démarque';

  @override
  String get scrAuto780f33 => 'Texte d\'erreur copié';

  @override
  String get scrAuto7f8ef7 => 'Entrée copiée';

  @override
  String get scrAuto042814 => 'Mémoire d\'arrière-plan effacée';

  @override
  String get scrAuto86485c => 'Journaux copiés dans le tampon';

  @override
  String get scrAutoa51b48 => 'Recherche par journaux...';

  @override
  String get scrAutoe0dd3d => 'HEX copié';

  @override
  String get scrAuto8341cd => 'Insérer HEX';

  @override
  String get scrAuto051263 => 'Insérer une couleur()';

  @override
  String get scrAutob9a1cb => 'Copier HEX';

  @override
  String get scrAuto1d8f49 => 'Le commit SHA a été copié !';

  @override
  String get scrAutof671df => 'DIFF ET CHANGEMENTS DANS LES FICHIERS :';

  @override
  String get scrAutocee413 => 'Git Graph (Toutes les branches)';

  @override
  String get scrAuto181337 => 'Aucun commit trouvé';

  @override
  String get scrAuto10a0b9 => 'Copier SHA';

  @override
  String get scrAuto6c9b40 => 'Mettre à jour l\'arborescence Git';

  @override
  String get scrAuto80a8ba =>
      'Recherche par message, auteur, SHA ou fil de discussion...';

  @override
  String get scrAuto198429 => 'Mettre à jour les données';

  @override
  String get apkBuildTab => 'Build APK';

  @override
  String get apkBuildSetTitle => 'Outils de compilation APK Flutter';

  @override
  String get apkBuildSetSubtitle =>
      'Uniquement les outils nécessaires pour compiler un APK de production sur cet appareil.';

  @override
  String get apkBuildCheckAction => 'Vérifier';

  @override
  String get apkBuildAllReady => 'Tous les outils sont installés.';

  @override
  String apkBuildMissingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '# outils manquants',
      one: '# outil manquant',
      zero: 'Tous les outils sont installés',
    );
    return '$_temp0';
  }

  @override
  String get apkBuildInstallAndCheck => 'Installer et vérifier';

  @override
  String get apkBuildLogToggle => 'Afficher le journal complet';
}
