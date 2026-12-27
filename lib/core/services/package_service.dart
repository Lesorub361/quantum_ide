import 'dart:io';
import 'dart:async';
import 'package:path/path.dart' as p;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/optional_package.dart';
import 'package:quantum_ide/features/terminal/presentation/notifiers/terminal_tabs_notifier.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/services/cli_installer_service.dart';

class PackageService extends StateNotifier<List<OptionalPackage>> {
  final Ref _ref;
  static const _key = 'installed_packages';
  bool _isChecking = false;

  PackageService(this._ref) : super(defaultPackages) {
    _init();
  }

  Future<void> checkActualInstallation() => _checkActualInstallation();

  Future<void> _init() async {
    await _loadState();
    await _checkActualInstallation();
  }

  List<String> _getBinarySearchDirs() {
    final home = Platform.environment['HOME'] ?? '/root';
    final pathEnv = Platform.environment['PATH'] ?? '';
    final dirs = <String>{
      '/usr/local/bin',
      '/usr/bin',
      '/bin',
      '/usr/local/lib/nodejs/bin',
      '/opt/gradle/gradle-8.13/bin',
      p.join(home, '.local', 'bin'),
      p.join(home, '.cargo', 'bin'),
      p.join(home, '.bun', 'bin'),
      p.join(home, '.pub-cache', 'bin'),
      p.join(home, 'flutter', 'bin'),
      '/root/.local/bin',
      '/root/.cargo/bin',
      '/root/.bun/bin',
      '/root/.pub-cache/bin',
      '/root/flutter/bin',
      for (final part in pathEnv.split(':'))
        if (part.trim().isNotEmpty) part.trim(),
    };
    return dirs.toList();
  }

  Future<bool> _hasCommandAsync(String cmd, List<String> searchDirs) async {
    for (final dir in searchDirs) {
      try {
        if (await File(p.join(dir, cmd)).exists()) {
          return true;
        }
      } catch (_) {}
    }
    return false;
  }

  Future<bool> _dirExistsSafe(String path) async {
    try {
      return await Directory(path).exists();
    } catch (_) {
      return false;
    }
  }

  Future<String> _getAndroidSdkPathAsync() async {
    if (await _dirExistsSafe('/root/android-sdk')) {
      return '/root/android-sdk';
    }
    if (await _dirExistsSafe('/usr/lib/android-sdk')) {
      return '/usr/lib/android-sdk';
    }
    final home = Platform.environment['HOME'] ?? '/root';
    final userSdk = p.join(home, 'Android', 'Sdk');
    if (await _dirExistsSafe(userSdk)) {
      return userSdk;
    }
    final runtime = _ref.read(runtimeServiceProvider);
    if (Platform.isAndroid) {
      final prootCandidates = [
        if (runtime.filesDir.isNotEmpty) p.join(runtime.filesDir, 'rootfs', 'ubuntu', 'root', 'android-sdk'),
        '/data/user/0/com.example.quantum_ide/files/rootfs/ubuntu/root/android-sdk',
        '/data/data/com.example.quantum_ide/files/rootfs/ubuntu/root/android-sdk',
      ];
      for (final candidate in prootCandidates) {
        if (await _dirExistsSafe(candidate)) return candidate;
      }
    }
    return Platform.environment['ANDROID_HOME'] ??
        Platform.environment['ANDROID_SDK_ROOT'] ??
        p.join(home, 'android-sdk');
  }

  static const _winPackages = <String, String>{
    'git': 'winget install -e --id Git.Git',
    'python': 'winget install -e --id Python.Python.3.12',
    'nodejs': 'winget install -e --id OpenJS.NodeJS.LTS',
    'flutter': 'winget install -e --id Google.Flutter',
    'java': 'winget install -e --id EclipseAdoptium.Temurin.17.JDK',
    'jdk17': 'winget install -e --id EclipseAdoptium.Temurin.17.JDK',
    'openjdk-17': 'winget install -e --id EclipseAdoptium.Temurin.17.JDK',
    'openjdk-21': 'winget install -e --id EclipseAdoptium.Temurin.21.JDK',
    'cmake': 'winget install -e --id Kitware.CMake',
    'cmake-3.31': 'winget install -e --id Kitware.CMake',
    'rust': 'winget install -e --id Rustlang.Rustup',
    'rust-arm64': 'winget install -e --id Rustlang.Rustup',
    'go': 'winget install -e --id GoLang.Go',
    'go-lsp': 'winget install -e --id GoLang.Go',
    'docker': 'winget install -e --id Docker.DockerDesktop',
  };

  static const _macPackages = <String, String>{
    'git': 'brew install git',
    'python': 'brew install python',
    'nodejs': 'brew install node',
    'flutter': 'brew install --cask flutter',
    'java': 'brew install openjdk@17',
    'jdk17': 'brew install openjdk@17',
    'openjdk-17': 'brew install openjdk@17',
    'openjdk-21': 'brew install openjdk@21',
    'cmake': 'brew install cmake',
    'cmake-3.31': 'brew install cmake',
    'rust': 'brew install rustup-init && rustup-init -y',
    'rust-arm64': 'brew install rustup-init && rustup-init -y',
    'go': 'brew install go',
    'go-lsp': 'brew install go gopls',
  };

  static const _archPackages = <String, String>{
    'git': 'sudo pacman -S --noconfirm git',
    'python': 'sudo pacman -S --noconfirm python python-pip',
    'nodejs': 'sudo pacman -S --noconfirm nodejs npm',
    'java': 'sudo pacman -S --noconfirm jdk17-openjdk',
    'jdk17': 'sudo pacman -S --noconfirm jdk17-openjdk',
    'openjdk-17': 'sudo pacman -S --noconfirm jdk17-openjdk',
    'openjdk-21': 'sudo pacman -S --noconfirm jdk21-openjdk',
    'cmake': 'sudo pacman -S --noconfirm cmake ninja',
    'cmake-3.31': 'sudo pacman -S --noconfirm cmake ninja',
    'rust': 'sudo pacman -S --noconfirm rustup && rustup default stable',
    'rust-arm64': 'sudo pacman -S --noconfirm rustup && rustup default stable',
    'go': 'sudo pacman -S --noconfirm go',
    'go-lsp': 'sudo pacman -S --noconfirm go gopls',
  };

  static const _dnfPackages = <String, String>{
    'git': 'sudo dnf install -y git',
    'python': 'sudo dnf install -y python3 python3-pip',
    'nodejs': 'sudo dnf install -y nodejs npm',
    'java': 'sudo dnf install -y java-17-openjdk-devel',
    'jdk17': 'sudo dnf install -y java-17-openjdk-devel',
    'openjdk-17': 'sudo dnf install -y java-17-openjdk-devel',
    'openjdk-21': 'sudo dnf install -y java-21-openjdk-devel',
    'cmake': 'sudo dnf install -y cmake ninja-build',
    'cmake-3.31': 'sudo dnf install -y cmake ninja-build',
    'rust': 'sudo dnf install -y rust cargo',
    'rust-arm64': 'sudo dnf install -y rust cargo',
    'go': 'sudo dnf install -y golang',
    'go-lsp': 'sudo dnf install -y golang',
  };

  static const _zypPackages = <String, String>{
    'git': 'sudo zypper install -y git',
    'python': 'sudo zypper install -y python3 python3-pip',
    'nodejs': 'sudo zypper install -y nodejs npm',
    'java': 'sudo zypper install -y java-17-openjdk-devel',
    'jdk17': 'sudo zypper install -y java-17-openjdk-devel',
    'openjdk-17': 'sudo zypper install -y java-17-openjdk-devel',
    'openjdk-21': 'sudo zypper install -y java-21-openjdk-devel',
    'cmake': 'sudo zypper install -y cmake ninja',
    'cmake-3.31': 'sudo zypper install -y cmake ninja',
  };

  String _translateCommandForPC(String cmd, {String packageId = ''}) {
    if (Platform.isWindows) {
      return _winPackages[packageId] ?? cmd;
    }

    if (Platform.isMacOS && _macPackages.containsKey(packageId)) {
      return _macPackages[packageId]!;
    }

    if (Platform.isLinux) {
      if (File('/usr/bin/pacman').existsSync() && _archPackages.containsKey(packageId)) {
        return _archPackages[packageId]!;
      }
      if (File('/usr/bin/dnf').existsSync() && _dnfPackages.containsKey(packageId)) {
        return _dnfPackages[packageId]!;
      }
      if (File('/usr/bin/zypper').existsSync() && _zypPackages.containsKey(packageId)) {
        return _zypPackages[packageId]!;
      }
    }

    // Always strip Android PRoot-specific APT prelude (systemd pin, dpkg
    // force-remove) on Desktop Linux — even when running as root.
    final stripped = stripProotAptPrefix(cmd);
    final hadAptPrefix = stripped.length != cmd.length;
    String translated = stripped;

    final isRoot = (Platform.environment['USER'] == 'root') || (Platform.environment['HOME'] == '/root');
    if (hadAptPrefix &&
        (translated.startsWith('apt-get install') ||
            translated.startsWith('apt install'))) {
      translated = isRoot
          ? '(apt-get update -o Acquire::Retries=1 2>/dev/null || true) && $translated'
          : '(sudo apt-get update -o Acquire::Retries=1 2>/dev/null || true) && $translated';
    }

    if (isRoot) {
      return translated;
    }

    translated = translated.replaceAll(
      RegExp(r'(?<!sudo )apt-get update'),
      'sudo apt-get update',
    );
    translated = translated.replaceAll(
      RegExp(r'(?<!sudo )apt update'),
      '(sudo apt-get update -o Acquire::Retries=1 2>/dev/null || sudo apt update 2>/dev/null || true)',
    );
    translated = translated.replaceAll(
      RegExp(r'(?<!sudo )apt-get install'),
      'sudo apt-get install',
    );
    translated = translated.replaceAll(
      RegExp(r'(?<!sudo )apt install'),
      'sudo apt install',
    );

    // `$HOME` also expands inside double-quoted paths; `~/...` does not.
    translated = translated.replaceAll('/root/android-sdk', r'$HOME/Android/Sdk');
    translated = translated.replaceAll('/root/flutter', r'$HOME/flutter');
    translated = translated.replaceAll('/root/.bashrc', r'$HOME/.bashrc');
    translated = translated.replaceAll('/root/.profile', r'$HOME/.profile');
    translated = translated.replaceAll('/root/projects', r'$HOME/projects');
    translated = translated.replaceAll('/root/', r'$HOME/');

    final arch = Platform.version.toLowerCase();
    if (!arch.contains('arm') && !arch.contains('aarch64')) {
      translated = translated.replaceAll('arm64', 'x64');
    }

    translated = translated.replaceAll('npm install -g', 'sudo npm install -g');
    translated = translated.replaceAll('npm i -g', 'sudo npm i -g');

    translated = translated.replaceAll('| bash', '| sudo bash');
    translated = translated.replaceAll('cp -f build/bin/', 'sudo cp -f build/bin/');
    translated = translated.replaceAll('mkdir -p /usr/local/bin /usr/local/lib', 'sudo mkdir -p /usr/local/bin /usr/local/lib');
    translated = translated.replaceAll('chmod +x /usr/local/bin/', 'sudo chmod +x /usr/local/bin/');
    translated = translated.replaceAll('cp bin/llama-server /usr/bin', 'sudo cp bin/llama-server /usr/bin');
    translated = translated.replaceAll('cp bin/llama-cli /usr/bin', 'sudo cp bin/llama-cli /usr/bin');
    translated = translated.replaceAll('cp {} /usr/bin/', 'sudo cp {} /usr/bin/');
    translated = translated.replaceAll('cp {} /usr/lib/', 'sudo cp {} /usr/lib/');
    translated = translated.replaceAll('cp -a {} /usr/lib/', 'sudo cp -a {} /usr/lib/');
    translated = translated.replaceAll('cp -a {} /usr/local/lib/', 'sudo cp -a {} /usr/local/lib/');
    translated = translated.replaceAll('mv /usr/share/', 'sudo mv /usr/share/');
    translated = translated.replaceAll('mv /tmp/aapt2_download/aapt2 /usr/bin/', 'sudo mv /tmp/aapt2_download/aapt2 /usr/bin/');
    translated = translated.replaceAll('chmod +x /usr/bin/', 'sudo chmod +x /usr/bin/');
    translated = translated.replaceAll('ln -sf /root/', 'sudo ln -sf ~/');
    translated = translated.replaceAll('ln -sf ', 'sudo ln -sf ');
    translated = translated.replaceAll('chown -R root:root', 'chown -R \$(id -u):\$(id -g)');

    return translated;
  }

  Future<void> markPackageInstalled(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final current = (prefs.getStringList(_key) ?? []).toSet();
    current.add(id);
    await prefs.setStringList(_key, current.toList());
    state = [for (final p in state) if (p.id == id) p..isInstalled = true else p];

    try {
      if (id == 'antigravity-cli') await prefs.setString('cli_antigravity-version', '1.1.27');
      if (id == 'claude-code') await prefs.setString('cli_claude-version', '2.1.296');
      // Let refreshInstalledAgents() detect the real installed dsh version
      // instead of overwriting cli_dsh-version with a stale hardcoded number.
      if (id == 'gemini-cli') await prefs.setString('cli_gemini-version', '0.1.0');
      if (id == 'opencode-ai') await prefs.setString('cli_opencode-version', '0.1.0');
      if (id == 'codex-cli') await prefs.setString('cli_codex-version', '0.1.0');
      _ref.read(cliInstallerProvider.notifier).refreshInstalledAgents();
    } catch (_) {}

    await _checkActualInstallation();
  }

  Future<void> _checkActualInstallation() async {
    if (_isChecking) return;
    _isChecking = true;
    try {
      final runtime = _ref.read(runtimeServiceProvider);
      final isAndroid = Platform.isAndroid;
      String rootfsPath = '';
      if (isAndroid) {
        final candidatePaths = [
          if (runtime.filesDir.isNotEmpty) p.join(runtime.filesDir, 'rootfs', 'ubuntu'),
          if (runtime.filesDir.isNotEmpty) runtime.filesDir,
          '/data/user/0/com.example.quantum_ide/files/rootfs/ubuntu',
          '/data/data/com.example.quantum_ide/files/rootfs/ubuntu',
          '/data/user/0/com.quantum.ide/files/rootfs/ubuntu',
          '/data/data/com.quantum.ide/files/rootfs/ubuntu',
        ];
        for (final cp in candidatePaths) {
          if (await Directory(cp).exists()) {
            rootfsPath = cp;
            break;
          }
        }
        if (rootfsPath.isEmpty && runtime.filesDir.isNotEmpty) {
          rootfsPath = p.join(runtime.filesDir, 'rootfs', 'ubuntu');
        }
        if (rootfsPath.isEmpty) return;
      }

      final prefs = await SharedPreferences.getInstance();
      final installedIds = prefs.getStringList(_key) ?? [];

      final updatedPackages = <OptionalPackage>[];
      final sdkPath = await _getAndroidSdkPathAsync();
      final searchDirs = _getBinarySearchDirs();
      final newlyInstalledIds = <String>{};

      Future<bool> hasCmd(String cmd) => _hasCommandAsync(cmd, searchDirs);
      Future<bool> hasRootfsEntity(String relPath) async {
        if (rootfsPath.isEmpty) return false;
        try {
          final fullPath = p.join(rootfsPath, relPath);
          final type = await FileSystemEntity.type(fullPath, followLinks: false);
          return type != FileSystemEntityType.notFound;
        } catch (_) {
          return false;
        }
      }
      const cmakeDirNames = <String, String>{
        '3.6': '3.6.4111459',
        '3.10': '3.10.2.4988404',
        '3.18': '3.18.1',
        '3.22': '3.22.1',
        '3.31': '3.31.0',
      };
      const ndkDirNames = <String, String>{
        'r21e': '21.4.7075529',
        'r22b': '22.1.7171670',
        'r23b': '23.1.7779620',
        'r24': '24.0.8215888',
        'r25c': '25.1.8937393',
        'r26b': '26.1.10909125',
        'r27b': '27.0.12077973',
        'r28': '28.0.12433547',
        'r28b': '28.2.13676358',
        'r29': '29.0.14206865',
      };
      Future<bool> hasRootfsBin(String bin) async {
        const binDirs = [
          ['usr', 'bin'],
          ['usr', 'local', 'bin'],
          ['bin'],
          ['usr', 'local', 'lib', 'nodejs', 'bin'],
          ['root', '.local', 'bin'],
          ['root', 'flutter', 'bin'],
          ['usr', 'lib', 'jvm', 'java-17-openjdk-arm64', 'bin'],
          ['usr', 'lib', 'jvm', 'java-21-openjdk-arm64', 'bin'],
        ];
        for (final dir in binDirs) {
          if (await hasRootfsEntity(p.joinAll([...dir, bin]))) return true;
        }
        return false;
      }

      for (final pkg in state) {
        bool exists = false;

        if (pkg.id.startsWith('platform-android-')) {
          final version = pkg.id.replaceFirst('platform-android-', '');
          exists = await File(p.join(sdkPath, 'platforms', 'android-$version', 'android.jar')).exists() ||
              (isAndroid && await hasRootfsEntity(p.join('root', 'android-sdk', 'platforms', 'android-$version', 'android.jar')));
        } else if (pkg.id.startsWith('build-tools-')) {
          final version = pkg.id.replaceFirst('build-tools-', '');
          exists = await File(p.join(sdkPath, 'build-tools', version, 'aapt2')).exists() &&
              await File(p.join(sdkPath, 'build-tools', version, 'zipalign')).exists() ||
              (isAndroid &&
                  await hasRootfsEntity(p.join('root', 'android-sdk', 'build-tools', version, 'aapt2')) &&
                  await hasRootfsEntity(p.join('root', 'android-sdk', 'build-tools', version, 'zipalign')));
        } else if (pkg.id.startsWith('cmake-')) {
          final version = pkg.id.replaceFirst('cmake-', '');
          final dirName = cmakeDirNames[version] ?? version;
          exists = await File(p.join(sdkPath, 'cmake', dirName, 'bin', 'cmake')).exists() ||
              (isAndroid && await hasRootfsEntity(p.join('root', 'android-sdk', 'cmake', dirName, 'bin', 'cmake'))) ||
              (!isAndroid && await File('/opt/cmake-$version/bin/cmake').exists());
        } else if (pkg.id.startsWith('ndk-')) {
          final version = pkg.id.replaceFirst('ndk-', '');
          final dirName = ndkDirNames[version] ?? version;
          exists = await File(p.join(sdkPath, 'ndk', dirName, 'source.properties')).exists() ||
              await File(p.join(sdkPath, 'ndk', version, 'source.properties')).exists() ||
              await File(p.join(sdkPath, 'ndk', 'android-ndk-$version', 'source.properties')).exists() ||
              (isAndroid &&
                  (await hasRootfsEntity(p.join('root', 'android-sdk', 'ndk', dirName, 'source.properties')) ||
                      await hasRootfsEntity(p.join('root', 'android-sdk', 'ndk', version, 'source.properties')) ||
                      await hasRootfsEntity(p.join('root', 'android-sdk', 'ndk', 'android-ndk-$version', 'source.properties'))));
        } else if (!isAndroid) {
          switch (pkg.id) {
            case 'android-sdk-tools-arm64':
              exists = await hasCmd('aapt2') && await hasCmd('zipalign');
              break;
            case 'mold-linker':
              exists = await hasCmd('mold');
              break;
            case 'rust-arm64':
              exists = await hasCmd('rustc') || await hasCmd('cargo');
              break;
            case 'python':
              exists = await hasCmd('python3') || await hasCmd('python');
              break;
            case 'nodejs':
              exists = await hasCmd('node');
              break;
            case 'git':
              exists = await hasCmd('git');
              break;
            case 'git-lfs':
              exists = await hasCmd('git-lfs');
              break;
            case 'flutter':
              exists = await hasCmd('flutter');
              break;
            case 'flutter-upgrade-3.47':
              exists = installedIds.contains('flutter-upgrade-3.47');
              break;
            case 'antigravity-cli':
              exists = await hasCmd('agy') || await hasCmd('antigravity');
              break;
            case 'claude-code':
              exists = await hasCmd('claude') ||
                  await Directory('/usr/local/lib/nodejs/lib/node_modules/@anthropic-ai/claude-code').exists() ||
                  await Directory('/usr/local/lib/node_modules/@anthropic-ai/claude-code').exists();
              break;
            case 'deepseek-harness':
              exists = await hasCmd('dsh') ||
                  await hasCmd('deepseek-harness') ||
                  await Directory('/usr/lib/node_modules/@deepseek-ai/dsh').exists() ||
                  await Directory('/usr/local/lib/nodejs/lib/node_modules/@deepseek-ai/dsh').exists() ||
                  await Directory('/usr/local/lib/node_modules/@deepseek-ai/dsh').exists();
              break;
            case 'ollama-cli':
              exists = await hasCmd('ollama');
              break;
            case 'kilocode-cli':
              exists = await hasCmd('kilocode');
              break;
            case 'opencode-ai':
              exists = await hasCmd('opencode-ai') ||
                  await hasCmd('opencode') ||
                  await Directory('/usr/local/lib/nodejs/lib/node_modules/opencode-ai').exists() ||
                  await Directory('/usr/local/lib/node_modules/opencode-ai').exists();
              break;
            case 'gemini-cli':
              exists = await hasCmd('gemini') ||
                  await Directory('/usr/local/lib/nodejs/lib/node_modules/@google/gemini-cli').exists() ||
                  await Directory('/usr/local/lib/node_modules/@google/gemini-cli').exists();
              break;
            case 'codex-cli':
              exists = await hasCmd('codex') ||
                  await Directory('/usr/local/lib/nodejs/lib/node_modules/@openai/codex').exists() ||
                  await Directory('/usr/local/lib/node_modules/@openai/codex').exists();
              break;
            case 'build-essential':
              exists = await hasCmd('gcc') || await hasCmd('g++');
              break;
            case 'android-sdk':
              exists = await File(p.join(sdkPath, 'cmdline-tools', 'latest', 'bin', 'sdkmanager')).exists() ||
                  await hasCmd('sdkmanager');
              break;
            case 'openjdk-17':
              exists = await Directory('/usr/lib/jvm/java-17-openjdk-arm64').exists() ||
                  await Directory('/usr/lib/jvm/java-17-openjdk-amd64').exists();
              break;
            case 'openjdk-21':
              exists = await Directory('/usr/lib/jvm/java-21-openjdk-arm64').exists() ||
                  await Directory('/usr/lib/jvm/java-21-openjdk-amd64').exists();
              break;
            case 'gradle-8.13':
              exists = await Directory('/opt/gradle/gradle-8.13').exists() || await hasCmd('gradle');
              break;
            case 'apk-signing-tools':
              exists = await hasCmd('apksigner') && await hasCmd('zipalign');
              break;
            case 'protobuf-compiler':
              exists = await hasCmd('protoc');
              break;
            case 'sqlite-dev':
              exists = await hasCmd('sqlite3') &&
                  (await File('/usr/include/sqlite3.h').exists() || installedIds.contains('sqlite-dev'));
              break;
            case 'build-fix':
              final hasAapt = await hasCmd('aapt') || await hasCmd('aapt2');
              exists = hasAapt;
              break;
            case 'flutter-release-engine':
              exists = await hasCmd('qemu-x86_64-static') || await hasCmd('box64');
              break;
            case 'flutter-release-fix':
              final hasLd = await File('/lib64/ld-linux-x86-64.so.2').exists() ||
                  await File('/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2').exists();
              exists = hasLd;
              break;
            case 'box64-emulator':
              exists = await hasCmd('box64') ||
                  await File('/usr/local/bin/box64').exists() ||
                  await File('/usr/bin/box64').exists();
              break;
            case 'vulkan-graphics':
              exists = await hasCmd('vulkaninfo') ||
                  await File('/usr/bin/vulkaninfo').exists();
              break;
            case 'build-clean':
              exists = installedIds.contains('build-clean');
              break;
            case 'clangd-lsp':
              exists = await hasCmd('clangd');
              break;
            case 'rust-lsp':
              exists = await hasCmd('rust-analyzer') || await hasCmd('rustc');
              break;
            case 'go-lsp':
              exists = await hasCmd('gopls') || await hasCmd('go');
              break;
            case 'ripgrep':
              exists = await hasCmd('rg');
              break;
            case 'gh-cli':
              exists = await hasCmd('gh');
              break;
            case 'java-lsp':
              exists = await hasCmd('jdtls') || await Directory('/usr/share/jdtls').exists();
              break;
            case 'kotlin-lsp':
              exists = await hasCmd('kotlin-language-server') || await Directory('/usr/share/kotlin-language-server').exists();
              break;
            case 'xml-lsp':
              exists = await hasCmd('lemminx') || await Directory('/usr/share/lemminx').exists();
              break;
            case 'typescript-lsp':
              exists = await hasCmd('typescript-language-server');
              break;
            case 'html-css-lsp':
              exists = await hasCmd('html-languageserver') ||
                  await hasCmd('vscode-html-language-server') ||
                  await hasCmd('vscode-html-languageserver');
              break;
            case 'yaml-json-lsp':
              exists = await hasCmd('yaml-language-server');
              break;
            case 'markdown-lsp':
              exists = await hasCmd('marksman');
              break;
            case 'vue-lsp':
              exists = await hasCmd('vue-language-server');
              break;
            case 'php-lsp':
              exists = await hasCmd('intelephense');
              break;
            case 'python-lsp':
              exists = await hasCmd('pyright') || await hasCmd('pyright-langserver');
              break;
            case 'local-ai-qwen':
              exists = await hasCmd('llama-server') || await hasCmd('llama-cli');
              break;
            case 'llama-cpp-cluster':
              exists = await hasCmd('llama-server') &&
                  (await hasCmd('rpc-server') ||
                      await hasCmd('ggml-rpc-server'));
              break;
            case 'uv':
              exists = await hasCmd('uv');
              break;
            case 'bun':
              exists = await hasCmd('bun');
              break;
            case 'pnpm':
              exists = await hasCmd('pnpm');
              break;
            case 'desktop-build-tools':
              exists = await hasCmd('clang') && await hasCmd('cmake') && await hasCmd('ninja');
              break;
            case 'flutter-distributor':
              exists = await hasCmd('flutter_distributor');
              break;
          }
        } else {
          // Android rootfs checks (100% async)
          switch (pkg.id) {
            case 'python':
              exists = await hasRootfsBin('python3') || await hasRootfsBin('python');
              break;
            case 'nodejs':
              exists = await hasRootfsBin('node');
              break;
            case 'git':
              exists = await hasRootfsBin('git');
              break;
            case 'git-lfs':
              exists = await hasRootfsBin('git-lfs');
              break;
            case 'flutter':
              exists = await File(p.join(rootfsPath, 'root', 'flutter', 'bin', 'flutter')).exists() ||
                  await hasRootfsBin('flutter');
              break;
            case 'flutter-upgrade-3.47':
              final verFile = File(p.join(rootfsPath, 'root', 'flutter', 'version'));
              final dartVerFile = File(p.join(rootfsPath, 'root', 'flutter', 'bin', 'cache', 'dart-sdk', 'version'));
              if (await verFile.exists()) {
                final content = await verFile.readAsString();
                if (content.contains('3.47') || content.contains('3.48') || content.contains('3.49')) {
                  exists = true;
                }
              }
              if (!exists && await dartVerFile.exists()) {
                final dartContent = await dartVerFile.readAsString();
                if (dartContent.contains('3.13') || dartContent.contains('3.14') || dartContent.contains('3.15')) {
                  exists = true;
                }
              }
              break;
            case 'antigravity-cli':
              exists = await hasRootfsBin('agy') || await hasRootfsBin('antigravity');
              break;
            case 'claude-code':
              exists = await hasRootfsBin('claude') ||
                  await Directory(p.join(rootfsPath, 'usr', 'local', 'lib', 'nodejs', 'lib', 'node_modules', '@anthropic-ai', 'claude-code')).exists() ||
                  await Directory(p.join(rootfsPath, 'usr', 'local', 'lib', 'node_modules', '@anthropic-ai', 'claude-code')).exists();
              break;
            case 'deepseek-harness':
              exists = await hasRootfsBin('dsh') ||
                  await hasRootfsBin('deepseek-harness') ||
                  await Directory(p.join(rootfsPath, 'usr', 'lib', 'node_modules', '@deepseek-ai', 'dsh')).exists() ||
                  await Directory(p.join(rootfsPath, 'usr', 'local', 'lib', 'nodejs', 'lib', 'node_modules', '@deepseek-ai', 'dsh')).exists() ||
                  await Directory(p.join(rootfsPath, 'usr', 'local', 'lib', 'node_modules', '@deepseek-ai', 'dsh')).exists();
              break;
            case 'ollama-cli':
              exists = await hasRootfsBin('ollama');
              break;
            case 'kilocode-cli':
              exists = await hasRootfsBin('kilocode');
              break;
            case 'opencode-ai':
              exists = await hasRootfsBin('opencode-ai') ||
                  await hasRootfsBin('opencode') ||
                  await Directory(p.join(rootfsPath, 'usr', 'local', 'lib', 'nodejs', 'lib', 'node_modules', 'opencode-ai')).exists() ||
                  await Directory(p.join(rootfsPath, 'usr', 'local', 'lib', 'node_modules', 'opencode-ai')).exists();
              break;
            case 'gemini-cli':
              exists = await hasRootfsBin('gemini') ||
                  await Directory(p.join(rootfsPath, 'usr', 'local', 'lib', 'nodejs', 'lib', 'node_modules', '@google', 'gemini-cli')).exists() ||
                  await Directory(p.join(rootfsPath, 'usr', 'local', 'lib', 'node_modules', '@google', 'gemini-cli')).exists();
              break;
            case 'codex-cli':
              exists = await hasRootfsBin('codex') ||
                  await Directory(p.join(rootfsPath, 'usr', 'local', 'lib', 'nodejs', 'lib', 'node_modules', '@openai', 'codex')).exists() ||
                  await Directory(p.join(rootfsPath, 'usr', 'local', 'lib', 'node_modules', '@openai', 'codex')).exists();
              break;
            case 'build-essential':
              exists = await hasRootfsBin('gcc') || await hasRootfsBin('g++');
              break;
            case 'android-sdk':
              final hasJava = await hasRootfsBin('java') ||
                  await hasRootfsEntity(p.join('usr', 'lib', 'jvm', 'java-17-openjdk-arm64')) ||
                  await hasRootfsEntity(p.join('usr', 'lib', 'jvm', 'java-21-openjdk-arm64')) ||
                  await hasRootfsEntity(p.join('root', 'jdk-17'));
              final hasSdkManager = await File(p.join(sdkPath, 'cmdline-tools', 'latest', 'bin', 'sdkmanager')).exists() ||
                  await File(p.join(sdkPath, 'cmdline-tools', 'bin', 'sdkmanager')).exists() ||
                  await hasRootfsEntity(p.join('root', 'android-sdk', 'cmdline-tools', 'latest', 'bin', 'sdkmanager')) ||
                  await hasRootfsEntity(p.join('root', 'android-sdk', 'platform-tools', 'adb')) ||
                  await hasRootfsBin('sdkmanager');
              exists = hasJava && hasSdkManager;
              break;
            case 'openjdk-17':
              exists =
                  await Directory(
                    p.join(rootfsPath, 'usr', 'lib', 'jvm', 'java-17-openjdk-arm64'),
                  ).exists() ||
                  await Directory(
                    p.join(rootfsPath, 'usr', 'lib', 'jvm', 'java-17-openjdk-amd64'),
                  ).exists();
              break;
            case 'openjdk-21':
              exists = await Directory(p.join(rootfsPath, 'usr', 'lib', 'jvm', 'java-21-openjdk-arm64')).exists() ||
                  await Directory(p.join(rootfsPath, 'usr', 'lib', 'jvm', 'java-21-openjdk-amd64')).exists();
              break;
            case 'gradle-8.13':
              exists = await Directory(p.join(rootfsPath, 'opt', 'gradle', 'gradle-8.13')).exists() ||
                  await hasRootfsBin('gradle');
              break;
            case 'apk-signing-tools':
              exists = await hasRootfsBin('apksigner') && await hasRootfsBin('zipalign');
              break;
            case 'android-sdk-tools-arm64':
              var hasTools = await hasRootfsBin('aapt2') && await hasRootfsBin('zipalign');
              if (!hasTools) {
                for (final ver in ['36.0.0', '35.0.1', '35.0.0', '34.0.0']) {
                  if (await File(p.join(sdkPath, 'build-tools', ver, 'aapt2')).exists() &&
                      await File(p.join(sdkPath, 'build-tools', ver, 'zipalign')).exists()) {
                    hasTools = true;
                    break;
                  }
                }
              }
              exists = hasTools;
              break;
            case 'mold-linker':
              exists = await hasRootfsBin('mold');
              break;
            case 'rust-arm64':
              exists = await hasRootfsBin('rustc') ||
                  await File(p.join(rootfsPath, 'root', '.cargo', 'bin', 'rustc')).exists();
              break;
            case 'protobuf-compiler':
              exists = await hasRootfsBin('protoc');
              break;
            case 'sqlite-dev':
              exists = await hasRootfsBin('sqlite3') &&
                  await File(p.join(rootfsPath, 'usr', 'include', 'sqlite3.h')).exists();
              break;
            case 'build-fix':
              final hasAapt = await hasRootfsBin('aapt') || await hasRootfsBin('aapt2');
              exists = hasAapt;
              break;
            case 'flutter-release-engine':
              final hasQemu = await hasRootfsBin('qemu-x86_64-static') ||
                  await hasRootfsBin('box64') ||
                  await hasRootfsEntity(p.join('usr', 'bin', 'qemu-x86_64-static')) ||
                  await hasRootfsEntity(p.join('usr', 'local', 'bin', 'qemu-x86_64-static')) ||
                  await hasRootfsEntity(p.join('usr', 'local', 'bin', 'box64'));
              final hasLd = await hasRootfsEntity(p.join('lib64', 'ld-linux-x86-64.so.2')) ||
                  await hasRootfsEntity(p.join('lib', 'x86_64-linux-gnu', 'ld-linux-x86-64.so.2')) ||
                  await hasRootfsEntity(p.join('lib', 'x86_64-linux-gnu', 'libc.so.6')) ||
                  await hasRootfsEntity(p.join('usr', 'lib', 'x86_64-linux-gnu', 'libc.so.6'));
              exists = hasQemu && hasLd;
              break;
            case 'flutter-release-fix':
              final hasLd = await hasRootfsEntity(p.join('lib64', 'ld-linux-x86-64.so.2')) ||
                  await hasRootfsEntity(p.join('lib', 'x86_64-linux-gnu', 'ld-linux-x86-64.so.2')) ||
                  await hasRootfsEntity(p.join('lib', 'x86_64-linux-gnu', 'libc.so.6')) ||
                  await hasRootfsEntity(p.join('usr', 'lib', 'x86_64-linux-gnu', 'libc.so.6'));
              exists = hasLd;
              break;
            case 'box64-emulator':
              exists = await hasRootfsBin('box64') ||
                  await File(p.join(rootfsPath, 'usr', 'local', 'bin', 'box64')).exists() ||
                  await File(p.join(rootfsPath, 'usr', 'bin', 'box64')).exists();
              break;
            case 'vulkan-graphics':
              exists = await hasRootfsBin('vulkaninfo') ||
                  await File(p.join(rootfsPath, 'usr', 'bin', 'vulkaninfo')).exists();
              break;
            case 'build-clean':
              exists = installedIds.contains('build-clean');
              break;
            case 'clangd-lsp':
              exists = await hasRootfsBin('clangd');
              break;
            case 'rust-lsp':
              exists = await hasRootfsBin('rust-analyzer') ||
                  await File(p.join(rootfsPath, 'root', '.cargo', 'bin', 'rust-analyzer')).exists();
              break;
            case 'go-lsp':
              exists = await hasRootfsBin('gopls') ||
                  await File(p.join(rootfsPath, 'root', 'go', 'bin', 'gopls')).exists();
              break;
            case 'ripgrep':
              exists = await hasRootfsBin('rg');
              break;
            case 'gh-cli':
              exists = await hasRootfsBin('gh');
              break;
            case 'java-lsp':
              exists = await hasRootfsBin('jdtls') ||
                  await Directory(p.join(rootfsPath, 'usr', 'share', 'jdtls')).exists();
              break;
            case 'kotlin-lsp':
              exists = await hasRootfsBin('kotlin-language-server') ||
                  await Directory(p.join(rootfsPath, 'usr', 'share', 'kotlin-language-server')).exists();
              break;
            case 'xml-lsp':
              exists = await hasRootfsBin('lemminx') ||
                  await Directory(p.join(rootfsPath, 'usr', 'share', 'lemminx')).exists();
              break;
            case 'typescript-lsp':
              exists = await hasRootfsBin('typescript-language-server');
              break;
            case 'html-css-lsp':
              exists = await hasRootfsBin('vscode-html-language-server') ||
                  await hasRootfsBin('vscode-html-languageserver');
              break;
            case 'yaml-json-lsp':
              exists = await hasRootfsBin('yaml-language-server');
              break;
            case 'markdown-lsp':
              exists = await hasRootfsBin('marksman');
              break;
            case 'vue-lsp':
              exists = await hasRootfsBin('vue-language-server');
              break;
            case 'php-lsp':
              exists = await hasRootfsBin('intelephense');
              break;
            case 'python-lsp':
              exists = await hasRootfsBin('pyright-langserver') || await hasRootfsBin('pyright');
              break;
            case 'local-ai-qwen':
              exists = await hasRootfsBin('llama-server') || await hasRootfsBin('llama-cli');
              break;
            case 'llama-cpp-cluster':
              exists = await hasRootfsBin('llama-server') &&
                  (await hasRootfsBin('rpc-server') ||
                      await hasRootfsBin('ggml-rpc-server'));
              break;
            case 'uv':
              exists = await hasRootfsBin('uv') ||
                  await File(p.join(rootfsPath, 'root', '.cargo', 'bin', 'uv')).exists();
              break;
            case 'bun':
              exists = await hasRootfsBin('bun') ||
                  await File(p.join(rootfsPath, 'root', '.bun', 'bin', 'bun')).exists();
              break;
            case 'pnpm':
              exists = await hasRootfsBin('pnpm');
              break;
            case 'desktop-build-tools':
              exists = await hasRootfsBin('clang') &&
                  await hasRootfsBin('cmake') &&
                  await hasRootfsBin('ninja');
              break;
            case 'flutter-distributor':
              exists = await File(p.join(rootfsPath, 'root', '.pub-cache', 'bin', 'flutter_distributor')).exists() ||
                  await hasRootfsBin('flutter_distributor');
              break;
          }
        }

        const stickyIds = {
          'build-clean',
          'flutter-upgrade-3.47',
          'quantum-ide-update',
        };
        if (exists || (installedIds.contains(pkg.id) && stickyIds.contains(pkg.id))) {
          pkg.isInstalled = true;
          newlyInstalledIds.add(pkg.id);
        } else {
          pkg.isInstalled = false;
        }
        updatedPackages.add(pkg);
      }

      if (mounted) {
        state = updatedPackages;
      }
      await prefs.setStringList(_key, newlyInstalledIds.toList());
    } finally {
      _isChecking = false;
    }
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final installedIds = prefs.getStringList(_key) ?? [];
    
    state = [
      for (final p in state)
        if (installedIds.contains(p.id))
          p..isInstalled = true
        else
          p
    ];
  }

  Future<void> installPackage(OptionalPackage package) async {
    final terminal = _ref.read(terminalTabsProvider.notifier);
    String command = package.command;
    if (!Platform.isAndroid) {
      command = _translateCommandForPC(command, packageId: package.id);
    }

    // Mark as installing — triggers animated spinner in the UI
    state = [for (final p in state) if (p.id == package.id) p..isInstalling = true else p];

    terminal.sendCommand(command);

    // After command dispatched to terminal, reset installing indicator
    // Actual installation status will be picked up by checkActualInstallation()
    await Future.delayed(const Duration(seconds: 3));
    state = [for (final p in state) if (p.id == package.id) p..isInstalling = false else p];
    await checkActualInstallation();
  }
}

final packageServiceProvider = StateNotifierProvider<PackageService, List<OptionalPackage>>((ref) {
  return PackageService(ref);
});
