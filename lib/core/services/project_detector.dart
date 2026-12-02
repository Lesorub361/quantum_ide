import 'dart:io';
import 'package:path/path.dart' as p;
import '../../models/project_model.dart';
import '../utils/shell_utils.dart';

/// Определяет тип проекта по содержимому директории.
class ProjectDetector {
  /// Анализирует директорию [path] и возвращает [ProjectType].
  static Future<ProjectType> detect(String path) async {
    if (path.isEmpty) return ProjectType.other;

    // Flutter / Dart
    if (await File(p.join(path, 'pubspec.yaml')).exists()) {
      final pubspec = await File(p.join(path, 'pubspec.yaml')).readAsString();
      if (pubspec.contains('flutter:')) return ProjectType.flutter;
      return ProjectType.dart;
    }

    // Node.js
    if (await File(p.join(path, 'package.json')).exists()) {
      return ProjectType.nodejs;
    }

    // Python
    if (await File(p.join(path, 'main.py')).exists() ||
        await File(p.join(path, 'app.py')).exists() ||
        await File(p.join(path, 'manage.py')).exists() ||
        await File(p.join(path, 'requirements.txt')).exists()) {
      return ProjectType.python;
    }

    // Web (HTML)
    if (await File(p.join(path, 'index.html')).exists() ||
        await File(p.join(path, 'index.htm')).exists()) {
      return ProjectType.web;
    }

    // Shell
    if (await File(p.join(path, 'main.sh')).exists() ||
        await File(p.join(path, 'run.sh')).exists()) {
      return ProjectType.shell;
    }

    // Android Java / Kotlin
    if (await File(p.join(path, 'build.gradle')).exists() ||
        await File(p.join(path, 'build.gradle.kts')).exists()) {
      final mainDir = Directory(p.join(path, 'app', 'src', 'main'));
      if (await mainDir.exists()) {
        final kotlinDir = Directory(p.join(mainDir.path, 'kotlin'));
        if (await kotlinDir.exists()) return ProjectType.androidKotlin;
        final javaDir = Directory(p.join(mainDir.path, 'java'));
        if (await javaDir.exists()) {
          bool hasKotlin = false;
          try {
            await for (final entity in javaDir.list(recursive: true)) {
              if (entity is File && entity.path.endsWith('.kt')) {
                hasKotlin = true;
                break;
              }
            }
          } catch (_) {}
          if (hasKotlin) return ProjectType.androidKotlin;
          return ProjectType.androidJava;
        }
      }
      return ProjectType.androidKotlin;
    }

    // Rust
    if (await File(p.join(path, 'Cargo.toml')).exists()) {
      return ProjectType.rust;
    }

    return ProjectType.other;
  }

  /// Возвращает конфигурацию запуска для типа проекта.
  static RunConfig runConfig(ProjectType type, String guestPath) {
    // Quote the guest path once as a single POSIX shell word: double quotes
    // alone do not neutralize command substitution ($(...) or backticks).
    final dir = shellQuote(guestPath);
    switch (type) {
      case ProjectType.flutter:
        return RunConfig(
          label: 'Flutter Run (web)',
          command: 'cd $dir && flutter run -d web-server --web-port 8080',
          port: 8080,
          supportsPreview: true,
          icon: '🐦',
          color: 0xFF027DFD,
          extraCommands: [
            RunCommand('Build Debug APK', 'cd $dir && flutter build apk --debug'),
            RunCommand('Build Release APK', 'cd $dir && flutter build apk --release'),
            RunCommand('Flutter Test', 'cd $dir && flutter test'),
            RunCommand('Pub Get', 'cd $dir && flutter pub get'),
          ],
        );
      case ProjectType.dart:
        return RunConfig(
          label: 'Dart Run',
          command: 'cd $dir && dart bin/main.dart',
          port: null,
          supportsPreview: false,
          icon: '🎯',
          color: 0xFF00B4AB,
          extraCommands: [
            RunCommand('Dart Compile', 'cd $dir && dart compile exe bin/main.dart'),
            RunCommand('Dart Test', 'cd $dir && dart test'),
          ],
        );
      case ProjectType.python:
        return RunConfig(
          label: 'Python Run',
          command: 'cd $dir && python3 main.py',
          port: null,
          supportsPreview: false,
          icon: '🐍',
          color: 0xFF3776AB,
          extraCommands: [
            RunCommand('Flask Dev Server', 'cd $dir && python3 -m flask run --port 5000'),
            RunCommand('Django Dev Server', 'cd $dir && python3 manage.py runserver 8000'),
            RunCommand('HTTP Server', 'cd $dir && python3 -m http.server 8080'),
            RunCommand('Install deps', 'cd $dir && pip3 install -r requirements.txt'),
          ],
        );
      case ProjectType.nodejs:
        return RunConfig(
          label: 'Node.js Run',
          command: 'cd $dir && node index.js',
          port: 3000,
          supportsPreview: false,
          icon: '🟩',
          color: 0xFF339933,
          extraCommands: [
            RunCommand('npm start', 'cd $dir && npm start'),
            RunCommand('npm install', 'cd $dir && npm install'),
            RunCommand('npm run dev', 'cd $dir && npm run dev'),
          ],
        );
      case ProjectType.web:
        return RunConfig(
          label: 'Web Server',
          command: 'cd $dir && python3 -m http.server 8080',
          port: 8080,
          supportsPreview: true,
          icon: '🌐',
          color: 0xFFE34F26,
          extraCommands: [
            RunCommand('Live Reload (npx)', 'cd $dir && npx live-server --port=8080'),
          ],
        );
      case ProjectType.shell:
        return RunConfig(
          label: 'Shell Script',
          command: 'cd $dir && chmod +x main.sh && ./main.sh',
          port: null,
          supportsPreview: false,
          icon: '🔧',
          color: 0xFF4EAA25,
          extraCommands: [],
        );
      case ProjectType.androidKotlin:
        return RunConfig(
          label: 'Gradle Build (Debug APK - Kotlin)',
          command: 'cd $dir && chmod +x ./gradlew 2>/dev/null; bash ./gradlew assembleDebug',
          port: null,
          supportsPreview: false,
          icon: '🤖',
          color: 0xFF7F52FF,
          extraCommands: [
            RunCommand('Build Debug APK (KT)', 'cd $dir && chmod +x ./gradlew 2>/dev/null; bash ./gradlew assembleDebug'),
            RunCommand('Build Release APK (KT)', 'cd $dir && chmod +x ./gradlew 2>/dev/null; bash ./gradlew assembleRelease'),
            RunCommand('Install Debug APK (KT)', 'cd $dir && chmod +x ./gradlew 2>/dev/null; bash ./gradlew installDebug'),
            RunCommand('Clean Project (KT)', 'cd $dir && chmod +x ./gradlew 2>/dev/null; bash ./gradlew clean'),
          ],
        );
      case ProjectType.androidJava:
        return RunConfig(
          label: 'Gradle Build (Debug APK - Java)',
          command: 'cd $dir && chmod +x ./gradlew 2>/dev/null; bash ./gradlew assembleDebug',
          port: null,
          supportsPreview: false,
          icon: '☕',
          color: 0xFFF89820,
          extraCommands: [
            RunCommand('Build Debug APK (Java)', 'cd $dir && chmod +x ./gradlew 2>/dev/null; bash ./gradlew assembleDebug'),
            RunCommand('Build Release APK (Java)', 'cd $dir && chmod +x ./gradlew 2>/dev/null; bash ./gradlew assembleRelease'),
            RunCommand('Install Debug APK (Java)', 'cd $dir && chmod +x ./gradlew 2>/dev/null; bash ./gradlew installDebug'),
            RunCommand('Clean Project (Java)', 'cd $dir && chmod +x ./gradlew 2>/dev/null; bash ./gradlew clean'),
          ],
        );
      case ProjectType.rust:
        return RunConfig(
          label: 'Cargo Run',
          command: 'cd $dir && cargo run',
          port: null,
          supportsPreview: false,
          icon: '🦀',
          color: 0xFFDEA584,
          extraCommands: [
            RunCommand('Cargo Build', 'cd $dir && cargo build'),
            RunCommand('Cargo Check', 'cd $dir && cargo check'),
            RunCommand('Cargo Test', 'cd $dir && cargo test'),
          ],
        );
      default:
        return RunConfig(
          label: 'List Files',
          command: 'cd $dir && ls -la',
          port: null,
          supportsPreview: false,
          icon: '📁',
          color: 0xFF607D8B,
          extraCommands: [],
        );
    }
  }

  static String typeLabel(ProjectType type) => switch (type) {
    ProjectType.flutter => 'Flutter',
    ProjectType.dart => 'Dart',
    ProjectType.python => 'Python',
    ProjectType.nodejs => 'Node.js',
    ProjectType.web => 'HTML/CSS/JS',
    ProjectType.shell => 'Shell',
    ProjectType.androidJava => 'Android (Java)',
    ProjectType.androidKotlin => 'Android (Kotlin)',
    ProjectType.rust => 'Rust',
    _ => 'Other',
  };
}

class RunConfig {
  final String label;
  final String command;
  final int? port;
  final bool supportsPreview;
  final String icon;
  final int color;
  final List<RunCommand> extraCommands;

  const RunConfig({
    required this.label,
    required this.command,
    required this.port,
    required this.supportsPreview,
    required this.icon,
    required this.color,
    required this.extraCommands,
  });
}

class RunCommand {
  final String label;
  final String command;
  const RunCommand(this.label, this.command);
}
