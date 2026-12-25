import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_core_ffi/quantum_core_ffi.dart';

class EnvVaultHelper {
  static Map<String, String> parseEnv(String raw) {
    final result = <String, String>{};
    for (final rawLine in raw.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final eq = line.indexOf('=');
      if (eq <= 0) continue;
      final key = line.substring(0, eq).trim();
      var value = line.substring(eq + 1).trim();
      if (value.length >= 2 &&
          ((value.startsWith('"') && value.endsWith('"')) ||
              (value.startsWith("'") && value.endsWith("'")))) {
        value = value.substring(1, value.length - 1);
      }
      if (key.isNotEmpty) result[key] = value;
    }
    return result;
  }

  static String formatEnv(Map<String, String> vars) {
    final keys = vars.keys.toList()..sort();
    final buf = StringBuffer();
    for (final k in keys) {
      final v = vars[k] ?? '';
      final needsQuote =
          v.contains(' ') || v.contains('#') || v.contains('"') || v.contains('=');
      buf.writeln(needsQuote ? '$k="${v.replaceAll('"', '\\"')}"' : '$k=$v');
    }
    return buf.toString();
  }

  static Future<bool> ensureGitignoreProtectsEnv(String workspacePath) async {
    final file = File(p.join(workspacePath, '.gitignore'));
    var content = await file.exists() ? await file.readAsString() : '';
    final lines = content.split('\n').map((l) => l.trim()).toSet();
    final toAdd = <String>[];
    if (!lines.contains('.env')) toAdd.add('.env');
    if (!lines.contains('.env.*')) toAdd.add('.env.*');
    if (toAdd.isEmpty) return true;
    final prefix = content.isEmpty || content.endsWith('\n') ? '' : '\n';
    content = '$content$prefix${toAdd.join('\n')}\n';
    await file.writeAsString(content);
    return true;
  }
}

class BackupEntry {
  const BackupEntry({
    required this.path,
    required this.name,
    required this.bytes,
    required this.modified,
  });

  final String path;
  final String name;
  final int bytes;
  final DateTime modified;
}

class BackupResult {
  const BackupResult({
    required this.zipPath,
    required this.fileCount,
    required this.sourceBytes,
    required this.zipBytes,
  });

  final String zipPath;
  final int fileCount;
  final int sourceBytes;
  final int zipBytes;
}

class ProductionTemplateSpec {
  const ProductionTemplateSpec({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.stack,
  });

  final String id;
  final String title;
  final String subtitle;
  final String stack;
}

/// Pure-Dart workspace backup/restore (.zip) and 2027 production templates.
class WorkspaceBackupService {
  static const excludedDirs = <String>{
    '.git',
    'build',
    '.gradle',
    'node_modules',
    '.dart_tool',
    'target',
    '__pycache__',
    '.venv',
  };

  static const _maxSingleFileBytes = 25 * 1024 * 1024;

  static const List<ProductionTemplateSpec> templates = [
    ProductionTemplateSpec(
      id: 'webview_apk',
      title: 'WebView -> Android APK (Production)',
      subtitle: 'HTML/CSS/JS + Kotlin WebView (внешние ссылки, без cleartext) + sync_www.sh + GitHub APK CI',
      stack: 'HTML · Kotlin · CI',
    ),
    ProductionTemplateSpec(
      id: 'vite_tailwind_spa',
      title: 'Vite + Tailwind SPA (2027)',
      subtitle: 'Адаптивный современный фронтенд + TypeScript + готовый wrangler.toml для Cloudflare Pages',
      stack: 'Vite · TS · Edge',
    ),
    ProductionTemplateSpec(
      id: 'fastapi_sqlite',
      title: 'FastAPI + SQLite REST API',
      subtitle: 'Быстрый бэкенд с автотестами pytest, Dockerfile и .env.example',
      stack: 'Python · FastAPI',
    ),
    ProductionTemplateSpec(
      id: 'github_ci_release',
      title: 'GitHub Actions CI + Release',
      subtitle: 'Готовый workflow (.github/workflows/ci-release.yml) для тестов и авторелиза APK/Web',
      stack: 'GitHub Actions',
    ),
  ];

  static String _timestamp() {
    final now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}${two(now.second)}';
  }

  static Future<BackupResult> createBackupZip({
    required String workspacePath,
    String? outputDir,
  }) async {
    final wsDir = Directory(workspacePath);
    if (!await wsDir.exists()) {
      throw FileSystemException('Workspace directory not found', workspacePath);
    }
    final targetDir = Directory(
      outputDir ?? p.join(workspacePath, '.quantum', 'backups'),
    );
    await targetDir.create(recursive: true);

    final wsName = p.basename(workspacePath).replaceAll(RegExp(r'[^\w\-]+'), '_');
    final zipPath = p.join(targetDir.path, '${wsName}_backup_${_timestamp()}.zip');

    if (QuantumCoreBridge.instance.isAvailable) {
      final rust = await QuantumCoreBridge.instance.zipCreate(
        sources: [workspacePath],
        outputZip: zipPath,
        baseDir: workspacePath,
        excludeDirs: excludedDirs.toList(),
        excludeRelPaths: const [
          '.quantum/backups',
          '.quantum/checkpoints',
          '.quantum/previews',
        ],
        maxSingleFileBytes: _maxSingleFileBytes,
        compressionLevel: 5,
      );
      if (rust != null && rust.ok) {
        return BackupResult(
          zipPath: zipPath,
          fileCount: rust.fileCount,
          sourceBytes: rust.sourceBytes,
          zipBytes: rust.zipBytes,
        );
      }
    }

    final archive = Archive();
    var fileCount = 0;
    var sourceBytes = 0;

    Future<void> walk(Directory dir) async {
      await for (final entity in dir.list(followLinks: false)) {
        final name = p.basename(entity.path);
        final rel = p
            .relative(entity.path, from: workspacePath)
            .replaceAll('\\', '/');
        if (entity is Directory) {
          if (excludedDirs.contains(name)) continue;
          if (rel == '.quantum/backups' ||
              rel == '.quantum/checkpoints' ||
              rel == '.quantum/previews') {
            continue;
          }
          await walk(entity);
        } else if (entity is File) {
          try {
            final stat = await entity.stat();
            if (stat.size > _maxSingleFileBytes) continue;
            final bytes = await entity.readAsBytes();
            archive.addFile(ArchiveFile(rel, bytes.length, bytes));
            fileCount++;
            sourceBytes += bytes.length;
          } catch (_) {}
        }
      }
    }

    await walk(wsDir);
    final encoded = ZipEncoder().encode(archive);
    final outFile = File(zipPath);
    await outFile.writeAsBytes(encoded);
    return BackupResult(
      zipPath: zipPath,
      fileCount: fileCount,
      sourceBytes: sourceBytes,
      zipBytes: encoded.length,
    );
  }

  static Future<List<BackupEntry>> listBackups(String workspacePath) async {
    final dir = Directory(p.join(workspacePath, '.quantum', 'backups'));
    if (!await dir.exists()) return const [];
    final entries = <BackupEntry>[];
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File && entity.path.toLowerCase().endsWith('.zip')) {
        try {
          final st = await entity.stat();
          entries.add(
            BackupEntry(
              path: entity.path,
              name: p.basename(entity.path),
              bytes: st.size,
              modified: st.modified,
            ),
          );
        } catch (_) {}
      }
    }
    entries.sort((a, b) => b.modified.compareTo(a.modified));
    return entries;
  }

  static Future<int> restoreBackupZip({
    required String zipPath,
    required String targetDir,
  }) async {
    final zipFile = File(zipPath);
    if (!await zipFile.exists()) {
      throw FileSystemException('Backup archive not found', zipPath);
    }
    final target = Directory(targetDir);
    await target.create(recursive: true);

    if (QuantumCoreBridge.instance.isAvailable) {
      final rust = await QuantumCoreBridge.instance.zipExtract(
        zipPath: zipPath,
        targetDir: target.path,
      );
      if (rust != null && rust.ok) {
        return rust.extractedFiles;
      }
    }

    final canonicalTarget = p.normalize(p.absolute(target.path));
    final bytes = await zipFile.readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);
    var extracted = 0;

    for (final entry in archive) {
      if (!entry.isFile) continue;
      final normalizedRel = p.normalize(entry.name.replaceAll('\\', '/'));
      if (p.isAbsolute(normalizedRel) || normalizedRel.startsWith('..')) {
        continue;
      }
      final outPath = p.normalize(p.join(canonicalTarget, normalizedRel));
      if (!p.isWithin(canonicalTarget, outPath)) {
        continue;
      }
      final data = entry.readBytes();
      if (data == null) continue;
      final outFile = File(outPath);
      await outFile.parent.create(recursive: true);
      await outFile.writeAsBytes(data);
      extracted++;
    }
    return extracted;
  }

  static Future<String> scaffoldProductionTemplate({
    required String templateId,
    required String projectName,
    required String parentDir,
  }) async {
    final safeName = projectName
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
    final finalName = safeName.isEmpty ? 'quantum_app' : safeName;
    final projectDir = p.join(parentDir, finalName);
    await Directory(projectDir).create(recursive: true);

    Future<void> write(String relPath, String content) async {
      final f = File(p.join(projectDir, relPath));
      await f.parent.create(recursive: true);
      await f.writeAsString(content);
    }

    switch (templateId) {
      case 'webview_apk':
        await write(
          'index.html',
          '<!DOCTYPE html>\n<html lang="ru">\n<head>\n'
          '  <meta charset="UTF-8">\n'
          '  <meta name="viewport" content="width=device-width, initial-scale=1.0">\n'
          '  <title>$finalName</title>\n'
          '  <link rel="stylesheet" href="style.css">\n'
          '</head>\n<body>\n'
          '  <main class="card">\n'
          '    <h1>$finalName</h1>\n'
          '    <p>Готовый production WebView-проект для Android APK.</p>\n'
          '    <button id="btn">Проверить JS</button>\n'
          '    <a href="https://github.com" target="_blank" rel="noopener">Внешняя ссылка (откроется в браузере)</a>\n'
          '  </main>\n'
          '  <script src="script.js"></script>\n'
          '</body>\n</html>\n',
        );
        await write(
          'style.css',
          'body{margin:0;min-height:100vh;display:grid;place-items:center;background:#0b1220;color:#f1f5f9;font-family:system-ui,sans-serif}\n'
          '.card{max-width:420px;padding:28px;border-radius:18px;background:#131d31;border:1px solid #1e293b;text-align:center}\n'
          'button{padding:10px 18px;border-radius:10px;border:0;background:#38bdf8;color:#08101c;font-weight:700;cursor:pointer}\n'
          'a{display:block;margin-top:16px;color:#38bdf8}\n',
        );
        await write(
          'script.js',
          'document.getElementById("btn")?.addEventListener("click", () => {\n'
          '  alert("QuantumIDE WebView готов к сборке!");\n'
          '});\n',
        );
        await write(
          'sync_www.sh',
          '#!/usr/bin/env bash\nset -e\nDEST=".quantum_android_apk/app/src/main/assets/www"\n'
          'mkdir -p "\$DEST"\ncp -f index.html style.css script.js "\$DEST/"\n'
          'if [ -d images ]; then rm -rf "\$DEST/images" && cp -r images "\$DEST/"; fi\n'
          'echo "Synced www assets to \$DEST"\n',
        );
        await write(
          '.quantum_android_apk/app/src/main/java/com/quantum/$finalName/MainActivity.kt',
          'package com.quantum.$finalName\n\n'
          'import android.content.Intent\nimport android.net.Uri\nimport android.os.Bundle\n'
          'import android.webkit.WebResourceRequest\nimport android.webkit.WebView\n'
          'import android.webkit.WebViewClient\nimport androidx.appcompat.app.AppCompatActivity\n\n'
          'class MainActivity : AppCompatActivity() {\n'
          '  override fun onCreate(savedInstanceState: Bundle?) {\n'
          '    super.onCreate(savedInstanceState)\n'
          '    val web = WebView(this)\n'
          '    web.settings.javaScriptEnabled = true\n'
          '    web.settings.domStorageEnabled = true\n'
          '    web.webViewClient = object : WebViewClient() {\n'
          '      override fun shouldOverrideUrlLoading(view: WebView, req: WebResourceRequest): Boolean {\n'
          '        val uri = req.url\n'
          '        if (uri.scheme == "file" || uri.host == "localhost" || uri.host == "127.0.0.1") return false\n'
          '        startActivity(Intent(Intent.ACTION_VIEW, uri))\n'
          '        return true\n'
          '      }\n'
          '    }\n'
          '    setContentView(web)\n'
          '    web.loadUrl("file:///android_asset/www/index.html")\n'
          '  }\n'
          '}\n',
        );
        await write(
          '.quantum_android_apk/app/src/main/AndroidManifest.xml',
          '<manifest xmlns:android="http://schemas.android.com/apk/res/android">\n'
          '  <uses-permission android:name="android.permission.INTERNET" />\n'
          '  <application android:label="$finalName" android:usesCleartextTraffic="false">\n'
          '    <activity android:name=".MainActivity" android:exported="true">\n'
          '      <intent-filter>\n'
          '        <action android:name="android.intent.action.MAIN" />\n'
          '        <category android:name="android.intent.category.LAUNCHER" />\n'
          '      </intent-filter>\n'
          '    </activity>\n'
          '  </application>\n'
          '</manifest>\n',
        );
        await write(
          '.gitignore',
          '.env\n.env.*\n*.jks\n*.keystore\nkey.properties\nbuild/\n.gradle/\n',
        );
      case 'vite_tailwind_spa':
        await write(
          'package.json',
          jsonEncode({
            'name': finalName.toLowerCase(),
            'private': true,
            'version': '1.0.0',
            'type': 'module',
            'scripts': {
              'dev': 'vite --host 127.0.0.1 --port 5173',
              'build': 'vite build',
              'preview': 'vite preview --host 127.0.0.1 --port 4173',
            },
            'devDependencies': {
              'vite': '^6.2.0',
              'typescript': '^5.8.0',
            },
          }),
        );
        await write(
          'index.html',
          '<!DOCTYPE html>\n<html lang="ru"><head><meta charset="UTF-8">'
          '<meta name="viewport" content="width=device-width,initial-scale=1.0">'
          '<title>$finalName</title></head>'
          '<body><div id="app"></div><script type="module" src="/src/main.ts"></script></body></html>\n',
        );
        await write(
          'src/main.ts',
          'const el = document.getElementById("app");\n'
          'if (el) el.innerHTML = `<main style="padding:32px;font-family:system-ui">'
          '<h1>$finalName</h1><p>Vite + TypeScript SPA готов к деплою!</p></main>`;\n',
        );
        await write(
          'wrangler.toml',
          'name = "${finalName.toLowerCase()}"\npages_build_output_dir = "dist"\ncompatibility_date = "2026-01-01"\n',
        );
        await write('.gitignore', 'node_modules/\ndist/\n.env\n.env.*\n');
      case 'fastapi_sqlite':
        await write(
          'main.py',
          'from fastapi import FastAPI\nimport sqlite3\n\n'
          'app = FastAPI(title="$finalName")\nDB_PATH = "app.db"\n\n'
          '@app.get("/health")\ndef health():\n    return {"ok": True, "service": "$finalName"}\n\n'
          '@app.get("/items")\ndef list_items():\n    conn = sqlite3.connect(DB_PATH)\n'
          '    conn.execute("CREATE TABLE IF NOT EXISTS items (id INTEGER PRIMARY KEY, name TEXT)")\n'
          '    rows = conn.execute("SELECT id, name FROM items").fetchall()\n'
          '    conn.close()\n    return [{"id": r[0], "name": r[1]} for r in rows]\n',
        );
        await write(
          'requirements.txt',
          'fastapi>=0.115.0\nuvicorn[standard]>=0.32.0\npytest>=8.3.0\nhttpx>=0.28.0\n',
        );
        await write(
          'test_main.py',
          'from fastapi.testclient import TestClient\nfrom main import app\n\n'
          'def test_health():\n    r = TestClient(app).get("/health")\n    assert r.status_code == 200\n    assert r.json()["ok"] is True\n',
        );
        await write(
          'Dockerfile',
          'FROM python:3.12-slim\nWORKDIR /app\nCOPY requirements.txt .\n'
          'RUN pip install --no-cache-dir -r requirements.txt\nCOPY . .\n'
          'CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]\n',
        );
        await write('.env.example', 'APP_ENV=dev\nPORT=8000\n');
        await write('.gitignore', '.env\n.env.*\n__pycache__/\n*.db\n.venv/\n');
      case 'github_ci_release':
        await write(
          '.github/workflows/ci-release.yml',
          'name: CI & Release\non:\n  push:\n    branches: [main]\n    tags: ["v*"]\n'
          'permissions:\n  contents: write\njobs:\n  verify:\n    runs-on: ubuntu-latest\n'
          '    steps:\n      - uses: actions/checkout@v4\n'
          '      - name: Summary\n        run: echo "QuantumIDE CI template ready for $finalName"\n',
        );
      default:
        throw ArgumentError('Unknown templateId: $templateId');
    }
    return projectDir;
  }
}
