import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_ide/models/optional_package.dart';
import 'package:quantum_ide/features/home/presentation/widgets/package_install_dialog.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';

class PackageDetailsDialog extends ConsumerWidget {
  final OptionalPackage package;

  const PackageDetailsDialog({
    super.key,
    required this.package,
  });

  static String getPackageCategory(
    String category,
    AppLocalizations l10n,
  ) => switch (category) {
    'Build Tools' => l10n.packageCategoryBuildTools,
    'Languages' => l10n.packageCategoryLanguages,
    'AI Tools' => l10n.packageCategoryAiTools,
    'IDE Plugins' => l10n.packageCategoryIdePlugins,
    'SDK Platforms' => l10n.packageCategorySdkPlatforms,
    'System' => l10n.packageCategorySystem,
    'Web' => l10n.packageCategoryWeb,
    _ => l10n.packageCategoryTools,
  };

  static Future<void> show(BuildContext context, OptionalPackage package) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => PackageDetailsDialog(package: package),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'AI Tools':
        return const Color(0xFFA855F7);
      case 'Languages':
        return const Color(0xFF10B981);
      case 'Web':
        return const Color(0xFF38BDF8);
      case 'Build Tools':
        return const Color(0xFFF59E0B);
      case 'SDK Platforms':
        return const Color(0xFFEC4899);
      case 'System':
        return const Color(0xFF6366F1);
      default:
        return const Color(0xFF06B6D4);
    }
  }

  List<String> _getBinariesForPackage(OptionalPackage pkg) {
    switch (pkg.id) {
      case 'python':
        return ['python3', 'python', 'pip3', 'pip', 'venv'];
      case 'nodejs':
        return ['node', 'npm', 'npx'];
      case 'git':
        return ['git'];
      case 'git-lfs':
        return ['git-lfs'];
      case 'flutter':
        return ['flutter', 'dart'];
      case 'antigravity-cli':
        return ['agy', 'antigravity'];
      case 'claude-code':
        return ['claude'];
      case 'deepseek-harness':
        return ['dsh'];
      case 'ollama-cli':
        return ['ollama'];
      case 'kilocode-cli':
        return ['kilocode'];
      case 'opencode-ai':
        return ['opencode', 'opencode-ai'];
      case 'local-ai-qwen':
        return ['llama-server', 'llama-cli'];
      case 'build-essential':
        return ['gcc', 'g++', 'make', 'clang'];
      case 'android-sdk':
        return ['sdkmanager', 'adb', 'platforms', 'cmdline-tools'];
      case 'openjdk-21':
        return ['java (v21)', 'javac', 'jar'];
      case 'gradle-8.13':
        return ['gradle'];
      case 'apk-signing-tools':
        return ['apksigner', 'zipalign', 'bundletool', 'aapt'];
      case 'cmake-3.22':
      case 'cmake-3.31':
        return ['cmake', 'ctest'];
      case 'protobuf-compiler':
        return ['protoc', 'libprotobuf'];
      case 'sqlite-dev':
        return ['sqlite3', 'libsqlite3.so', 'libssl.so'];
      case 'java-lsp':
        return ['jdtls'];
      case 'kotlin-lsp':
        return ['kotlin-language-server'];
      case 'xml-lsp':
        return ['lemminx'];
      case 'typescript-lsp':
        return ['typescript-language-server', 'tsserver'];
      case 'html-css-lsp':
        return ['vscode-html-language-server', 'vscode-css-language-server'];
      case 'yaml-json-lsp':
        return ['yaml-language-server', 'vscode-json-language-server'];
      case 'markdown-lsp':
        return ['marksman'];
      case 'vue-lsp':
        return ['vue-language-server'];
      case 'php-lsp':
        return ['intelephense'];
      case 'python-lsp':
        return ['pyright', 'pyright-langserver'];
      case 'clangd-lsp':
        return ['clangd'];
      case 'rust-lsp':
        return ['rustc', 'cargo', 'rust-analyzer'];
      case 'go-lsp':
        return ['go', 'gopls'];
      case 'ripgrep':
        return ['rg'];
      case 'gh-cli':
        return ['gh'];
      case 'uv':
        return ['uv', 'uvx'];
      case 'bun':
        return ['bun', 'bunx'];
      case 'pnpm':
        return ['pnpm', 'pnpx'];
      case 'desktop-build-tools':
        return ['clang', 'cmake', 'ninja'];
      case 'flutter-distributor':
        return ['flutter_distributor'];
      default:
        if (pkg.id.startsWith('ndk-')) {
          return ['clang', 'clang++', 'ndk-build', 'toolchains'];
        }
        if (pkg.id.startsWith('build-tools-')) {
          return ['aapt2', 'd8', 'apksigner', 'zipalign'];
        }
        if (pkg.id.startsWith('platform-')) {
          return ['android.jar', 'framework-res.apk'];
        }
        return [pkg.id];
    }
  }

  String _getInstallPath(OptionalPackage pkg) {
    if (pkg.id.startsWith('ndk-')) {
      final ver = pkg.id.replaceFirst('ndk-', '');
      return '/root/android-sdk/ndk/$ver';
    }
    if (pkg.id.startsWith('build-tools-')) {
      final ver = pkg.id.replaceFirst('build-tools-', '');
      return '/root/android-sdk/build-tools/$ver';
    }
    if (pkg.id.startsWith('platform-')) {
      final ver = pkg.id.replaceFirst('platform-', '');
      return '/root/android-sdk/platforms/$ver';
    }
    switch (pkg.id) {
      case 'android-sdk':
        return '/root/android-sdk (cmdline-tools, platform-tools)';
      case 'flutter':
        return '/root/flutter & /usr/local/bin';
      case 'openjdk-21':
        return '/usr/lib/jvm/java-21-openjdk-arm64';
      case 'gradle-8.13':
        return '/opt/gradle/gradle-8.13/bin/gradle';
      case 'local-ai-qwen':
        return '/opt/llama.cpp & /usr/local/bin';
      case 'java-lsp':
        return '/usr/share/jdtls & /usr/local/bin/jdtls';
      case 'kotlin-lsp':
        return '/usr/share/kotlin-language-server & /usr/local/bin';
      case 'xml-lsp':
        return '/usr/share/lemminx & /usr/local/bin/lemminx';
      case 'uv':
        return '/root/.local/bin/uv & /usr/local/bin/uv';
      case 'bun':
        return '/root/.bun/bin/bun & /usr/local/bin/bun';
      case 'flutter-distributor':
        return '/root/.pub-cache/bin/flutter_distributor';
      default:
        return '/usr/local/bin & /usr/bin';
    }
  }

  static String getPackageName(OptionalPackage pkg, AppLocalizations l10n) {
    return switch (pkg.id) {
      'flutter' => l10n.packageNameFlutter,
      'nodejs' => l10n.packageNameNodejs,
      'python' => l10n.packageNamePython,
      'rust-arm64' => l10n.packageNameRustArm64,
      'build-essential' => l10n.packageNameBuildEssential,
      'go-lsp' => l10n.packageNameGoLsp,
      'antigravity-cli' => l10n.packageNameAntigravityCli,
      'claude-code' => l10n.packageNameClaudeCode,
      'deepseek-harness' => l10n.packageNameDeepseekHarness,
      'android-sdk' => l10n.packageNameAndroidSdk,
      'android-sdk-tools-arm64' => l10n.packageNameAndroidSdkToolsArm64,
      'openjdk-17' => l10n.packageNameOpenjdk17,
      'openjdk-21' => l10n.packageNameOpenjdk21,
      'gradle-8.13' => l10n.packageNameGradle813,
      'apk-signing-tools' => l10n.packageNameApkSigningTools,
      'build-fix' => l10n.packageNameBuildFix,
      'flutter-release-engine' => l10n.packageNameFlutterReleaseEngine,
      'cmake-3.31' => l10n.packageNameCmake331,
      'ndk-r27b' => l10n.packageNameNdkR27b,
      'ndk-r28b' => l10n.packageNameNdkR28b,
      'mold-linker' => l10n.packageNameMoldLinker,
      'desktop-build-tools' => l10n.packageNameDesktopBuildTools,
      'platform-android-36' => l10n.packageNamePlatformAndroid36,
      'platform-android-35' => l10n.packageNamePlatformAndroid35,
      'platform-android-34' => l10n.packageNamePlatformAndroid34,
      'typescript-lsp' => l10n.packageNameTypescriptLsp,
      'html-css-lsp' => l10n.packageNameHtmlCssLsp,
      'yaml-json-lsp' => l10n.packageNameYamlJsonLsp,
      'markdown-lsp' => l10n.packageNameMarkdownLsp,
      'vue-lsp' => l10n.packageNameVueLsp,
      'php-lsp' => l10n.packageNamePhpLsp,
      'python-lsp' => l10n.packageNamePythonLsp,
      'clangd-lsp' => l10n.packageNameClangdLsp,
      'java-lsp' => l10n.packageNameJavaLsp,
      'kotlin-lsp' => l10n.packageNameKotlinLsp,
      'git' => l10n.packageNameGit,
      'git-lfs' => l10n.packageNameGitLfs,
      'gh-cli' => l10n.packageNameGhCli,
      'ripgrep' => l10n.packageNameRipgrep,
      'bun' => l10n.packageNameBun,
      'pnpm' => l10n.packageNamePnpm,
      'uv' => l10n.packageNameUv,
      'protobuf-compiler' => l10n.packageNameProtobufCompiler,
      'sqlite-dev' => l10n.packageNameSqliteDev,
      'box64-emulator' => l10n.packageNameBox64Emulator,
      'vulkan-graphics' => l10n.packageNameVulkanGraphics,
      'build-clean' => l10n.packageNameBuildClean,
      'quantum-ide-update' => l10n.packageNameQuantumIdeUpdate,
      _ => pkg.name,
    };
  }

  static String getPackageDescription(
    OptionalPackage pkg,
    AppLocalizations l10n,
  ) {
    return switch (pkg.id) {
      'flutter' => l10n.packageDescriptionFlutter,
      'nodejs' => l10n.packageDescriptionNodejs,
      'python' => l10n.packageDescriptionPython,
      'rust-arm64' => l10n.packageDescriptionRustArm64,
      'build-essential' => l10n.packageDescriptionBuildEssential,
      'go-lsp' => l10n.packageDescriptionGoLsp,
      'antigravity-cli' => l10n.packageDescriptionAntigravityCli,
      'claude-code' => l10n.packageDescriptionClaudeCode,
      'deepseek-harness' => l10n.packageDescriptionDeepseekHarness,
      'android-sdk' => l10n.packageDescriptionAndroidSdk,
      'android-sdk-tools-arm64' => l10n.packageDescriptionAndroidSdkToolsArm64,
      'openjdk-17' => l10n.packageDescriptionOpenjdk17,
      'openjdk-21' => l10n.packageDescriptionOpenjdk21,
      'gradle-8.13' => l10n.packageDescriptionGradle813,
      'apk-signing-tools' => l10n.packageDescriptionApkSigningTools,
      'build-fix' => l10n.packageDescriptionBuildFix,
      'flutter-release-engine' => l10n.packageDescriptionFlutterReleaseEngine,
      'cmake-3.31' => l10n.packageDescriptionCmake331,
      'ndk-r27b' => l10n.packageDescriptionNdkR27b,
      'ndk-r28b' => l10n.packageDescriptionNdkR28b,
      'mold-linker' => l10n.packageDescriptionMoldLinker,
      'desktop-build-tools' => l10n.packageDescriptionDesktopBuildTools,
      'platform-android-36' => l10n.packageDescriptionPlatformAndroid36,
      'platform-android-35' => l10n.packageDescriptionPlatformAndroid35,
      'platform-android-34' => l10n.packageDescriptionPlatformAndroid34,
      'typescript-lsp' => l10n.packageDescriptionTypescriptLsp,
      'html-css-lsp' => l10n.packageDescriptionHtmlCssLsp,
      'yaml-json-lsp' => l10n.packageDescriptionYamlJsonLsp,
      'markdown-lsp' => l10n.packageDescriptionMarkdownLsp,
      'vue-lsp' => l10n.packageDescriptionVueLsp,
      'php-lsp' => l10n.packageDescriptionPhpLsp,
      'python-lsp' => l10n.packageDescriptionPythonLsp,
      'clangd-lsp' => l10n.packageDescriptionClangdLsp,
      'java-lsp' => l10n.packageDescriptionJavaLsp,
      'kotlin-lsp' => l10n.packageDescriptionKotlinLsp,
      'git' => l10n.packageDescriptionGit,
      'git-lfs' => l10n.packageDescriptionGitLfs,
      'gh-cli' => l10n.packageDescriptionGhCli,
      'ripgrep' => l10n.packageDescriptionRipgrep,
      'bun' => l10n.packageDescriptionBun,
      'pnpm' => l10n.packageDescriptionPnpm,
      'uv' => l10n.packageDescriptionUv,
      'protobuf-compiler' => l10n.packageDescriptionProtobufCompiler,
      'sqlite-dev' => l10n.packageDescriptionSqliteDev,
      'box64-emulator' => l10n.packageDescriptionBox64Emulator,
      'vulkan-graphics' => l10n.packageDescriptionVulkanGraphics,
      'build-clean' => l10n.packageDescriptionBuildClean,
      'quantum-ide-update' => l10n.packageDescriptionQuantumIdeUpdate,
      _ => pkg.description,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final categoryColor = _getCategoryColor(package.category);
    final isInstalled = package.isInstalled;
    final statusColor = isInstalled ? const Color(0xFF10B981) : Colors.white38;
    final binaries = _getBinariesForPackage(package);
    final installPath = _getInstallPath(package);
    final detailedDesc = getPackageDescription(package, l10n);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
        decoration: BoxDecoration(
          color: const Color(0xFF131722),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isInstalled
                ? const Color(0xFF10B981).withValues(alpha: 0.3)
                : categoryColor.withValues(alpha: 0.25),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.6),
              blurRadius: 30,
              offset: const Offset(0, 10),
            ),
            BoxShadow(
              color: categoryColor.withValues(alpha: 0.08),
              blurRadius: 40,
              spreadRadius: 5,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.02),
                  border: Border(
                    bottom: BorderSide(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Icon
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            categoryColor.withValues(alpha: 0.25),
                            categoryColor.withValues(alpha: 0.05),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: categoryColor.withValues(alpha: 0.4),
                          width: 1.2,
                        ),
                      ),
                      child: Icon(package.icon, color: categoryColor, size: 20),
                    ),
                    const SizedBox(width: 10),
                    // Titles and badges
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                             getPackageName(package, l10n),
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              // Category
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: categoryColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: categoryColor.withValues(alpha: 0.35),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  getPackageCategory(package.category, l10n),
                                  style: GoogleFonts.inter(
                                    color: categoryColor,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              // Version
                              if (package.version != null && package.version!.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                  decoration: BoxDecoration(
                                    color: Colors.cyanAccent.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: Colors.cyanAccent.withValues(alpha: 0.3),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Text(
                                    package.version!,
                                    style: GoogleFonts.jetBrainsMono(
                                      color: Colors.cyanAccent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              // Status badge
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: statusColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: statusColor.withValues(alpha: 0.35),
                                    width: 0.8,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isInstalled ? LucideIcons.badge_check : LucideIcons.circle_dashed,
                                      color: statusColor,
                                      size: 11,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isInstalled
                                          ? l10n.packageStatusInstalled
                                          : l10n.packageStatusNotInstalled,
                                      style: GoogleFonts.inter(
                                        color: statusColor,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Close button
                    IconButton(
                      icon: const Icon(LucideIcons.x, color: Colors.white54, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),

              // Scrollable Details
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // About section
                      _buildSectionHeader(l10n.packageSectionAbout, LucideIcons.info, categoryColor),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                        ),
                        child: Text(
                          detailedDesc,
                          style: GoogleFonts.inter(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 13,
                            height: 1.45,
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Provided binaries
                      _buildSectionHeader(l10n.packageSectionBinaries, LucideIcons.terminal, categoryColor),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: binaries.map((bin) {
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E2433),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(LucideIcons.chevron_right, size: 12, color: Colors.cyanAccent),
                                const SizedBox(width: 4),
                                Text(
                                  bin,
                                  style: GoogleFonts.jetBrainsMono(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),

                      const SizedBox(height: 16),

                      // Install path
                      _buildSectionHeader(l10n.packageSectionSystemPath, LucideIcons.folder, categoryColor),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.03),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
                        ),
                        child: Row(
                          children: [
                            const Icon(LucideIcons.hard_drive, size: 14, color: Colors.white54),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                installPath,
                                style: GoogleFonts.jetBrainsMono(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Installation Command Preview
                      _buildSectionHeader(l10n.packageSectionInstallCommand, LucideIcons.code, categoryColor),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0B0E14),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'bash command',
                                  style: GoogleFonts.jetBrainsMono(
                                    color: Colors.white38,
                                    fontSize: 10,
                                  ),
                                ),
                                InkWell(
                                  onTap: () {
                                    Clipboard.setData(ClipboardData(text: package.command));
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(l10n.packageCopiedCommand),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                                  borderRadius: BorderRadius.circular(6),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                    child: Row(
                                      children: [
                                        const Icon(LucideIcons.copy, size: 12, color: Colors.cyanAccent),
                                        const SizedBox(width: 4),
                                        Text(
                                          l10n.copyAction,
                                          style: GoogleFonts.inter(
                                            color: Colors.cyanAccent,
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            SelectableText(
                              package.command,
                              maxLines: 4,
                              style: GoogleFonts.jetBrainsMono(
                                color: const Color(0xFF86EFAC),
                                fontSize: 11,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Actions Footer
              Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.02),
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white70,
                          side: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Text(
                          l10n.close,
                          style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        icon: Icon(
                          isInstalled ? LucideIcons.refresh_cw : LucideIcons.download,
                          size: 15,
                        ),
                        label: Text(
                          isInstalled
                              ? l10n.packageUpdateReinstallAction
                              : l10n.installAction,
                          style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();
                          PackageInstallDialog.show(context, package, isUpdate: isInstalled);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isInstalled ? const Color(0xFF059669) : theme.colorScheme.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 6),
        Text(
          title,
          style: GoogleFonts.inter(
            color: Colors.white54,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
      ],
    );
  }
}
