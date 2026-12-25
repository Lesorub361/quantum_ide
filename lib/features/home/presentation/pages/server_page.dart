import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path/path.dart' as p;
import 'package:quantum_ide/core/services/project_detector.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/core/utils/path_mapper.dart';
import 'package:quantum_ide/features/terminal/presentation/notifiers/terminal_tabs_notifier.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:quantum_ide/models/project_model.dart';

// ─── Providers ───────────────────────────────────────────────────────────────

final _serverProjectTypeProvider = FutureProvider<ProjectType>((ref) async {
  final workspace = ref.watch(workspaceProvider);
  final path = workspace.currentPath;
  if (path == null) return ProjectType.other;
  return ProjectDetector.detect(path);
});

final _serverRunningProvider = StateProvider<bool>((ref) => false);

// ─── Main Page ────────────────────────────────────────────────────────────────

class ServerPage extends ConsumerStatefulWidget {
  const ServerPage({super.key});

  @override
  ConsumerState<ServerPage> createState() => _ServerPageState();
}

class _ServerPageState extends ConsumerState<ServerPage> {
  bool _showPreview = false;
  bool _showRawCommand = false;

  void _copyUrl(String url) {
    final cs = Theme.of(context).colorScheme;
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.copied(url)),
        backgroundColor: cs.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  String _toGuestPath(String hostPath) {
    final runtime = ref.read(runtimeServiceProvider);
    return PathMapper.mapToGuest(hostPath, runtime.appDirectory);
  }

  void _runCommand(String command) {
    ref.read(terminalTabsProvider.notifier).sendCommand(command);
  }

  void _stopServer() {
    ref.read(terminalTabsProvider.notifier).sendCommand('', interrupt: true);
    ref.read(_serverRunningProvider.notifier).state = false;
    setState(() => _showPreview = false);
  }

  @override
  Widget build(BuildContext context) {
    final workspacePath = ref.watch(workspaceProvider).currentPath;
    final projectTypeAsync = ref.watch(_serverProjectTypeProvider);
    final isRunning = ref.watch(_serverRunningProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: projectTypeAsync.when(
          loading: () => Center(
            child: CircularProgressIndicator(color: theme.colorScheme.primary),
          ),
          error: (_, _) => _noProjectView(),
          data: (type) {
            if (workspacePath == null) return _noProjectView();
            final guestPath = _toGuestPath(workspacePath);
            final config = ProjectDetector.runConfig(type, guestPath);
            return _buildMain(workspacePath, type, config, isRunning);
          },
        ),
      ),
    );
  }

  Widget _buildMain(
    String path,
    ProjectType type,
    RunConfig config,
    bool isRunning,
  ) {
    return Column(
      children: [
        _buildTopNav(config, isRunning),
        Expanded(
          child: _showPreview && config.supportsPreview
              ? _buildWebPreview(config.port ?? 8080)
              : _buildDashboard(path, type, config, isRunning),
        ),
      ],
    );
  }

  // ─── Clean Top Bar ─────────────────────────────────────────────────────────
  Widget _buildTopNav(RunConfig config, bool isRunning) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow.withValues(alpha: 0.75),
        border: Border(
          bottom: BorderSide(color: cs.onSurface.withValues(alpha: 0.07)),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: Icon(LucideIcons.arrow_left, size: 18, color: cs.onSurface),
            tooltip: l10n.back,
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/');
              }
            },
          ),
          const SizedBox(width: 2),
          Text(
            l10n.serversAndRun,
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(width: 10),
          // Live ONLINE / OFFLINE pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: (isRunning
                      ? const Color(0xFF10B981)
                      : cs.onSurface.withValues(alpha: 0.35))
                  .withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: (isRunning
                        ? const Color(0xFF10B981)
                        : cs.onSurface.withValues(alpha: 0.25))
                    .withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isRunning
                        ? const Color(0xFF34D399)
                        : cs.onSurface.withValues(alpha: 0.4),
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  isRunning ? 'ONLINE' : 'OFFLINE',
                  style: GoogleFonts.inter(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: isRunning
                        ? const Color(0xFF34D399)
                        : cs.onSurface.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          if (config.supportsPreview)
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _showPreview = !_showPreview),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _showPreview
                      ? cs.primary.withValues(alpha: 0.16)
                      : cs.onSurface.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _showPreview
                        ? cs.primary.withValues(alpha: 0.45)
                        : cs.onSurface.withValues(alpha: 0.09),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _showPreview ? LucideIcons.layout_grid : LucideIcons.globe,
                      size: 13.5,
                      color: _showPreview ? cs.primary : cs.onSurfaceVariant,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _showPreview ? 'Панель' : l10n.preview,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _showPreview ? cs.primary : cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ─── Modern Dashboard ──────────────────────────────────────────────────────
  Widget _buildDashboard(
    String path,
    ProjectType type,
    RunConfig config,
    bool isRunning,
  ) {
    final cs = Theme.of(context).colorScheme;
    final typeColor = Color(config.color);
    final l10n = AppLocalizations.of(context)!;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 720;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // 1. Modern Hero Server Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        cs.surfaceContainerHigh.withValues(alpha: 0.92),
                        cs.surfaceContainerLow.withValues(alpha: 0.95),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isRunning
                          ? const Color(0xFF10B981).withValues(alpha: 0.4)
                          : cs.onSurface.withValues(alpha: 0.09),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: typeColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: typeColor.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                config.icon,
                                style: const TextStyle(fontSize: 18),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        p.basename(path),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: cs.onSurface,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: typeColor.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        ProjectDetector.typeLabel(type),
                                        style: GoogleFonts.inter(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: typeColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  path,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.jetBrainsMono(
                                    fontSize: 10.5,
                                    color: cs.onSurfaceVariant.withValues(alpha: 0.65),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      if (config.port != null) ...[
                        const SizedBox(height: 14),
                        _portAddressStrip(config.port!, config.supportsPreview),
                      ],

                      const SizedBox(height: 16),

                      // Primary Start / Stop Action Row
                      Row(
                        children: [
                          Expanded(
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  if (isRunning) {
                                    _stopServer();
                                    return;
                                  }
                                  _runCommand(config.command);
                                  ref.read(_serverRunningProvider.notifier).state = true;
                                  if (config.supportsPreview) {
                                    Future.delayed(const Duration(seconds: 2), () {
                                      if (mounted) setState(() => _showPreview = true);
                                    });
                                  }
                                  context.push('/terminal');
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  padding: const EdgeInsets.symmetric(vertical: 13),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: isRunning
                                          ? const [
                                              Color(0xFFEF4444),
                                              Color(0xFFDC2626),
                                            ]
                                          : const [
                                              Color(0xFF10B981),
                                              Color(0xFF059669),
                                            ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(
                                        color: (isRunning
                                                ? const Color(0xFFEF4444)
                                                : const Color(0xFF10B981))
                                            .withValues(alpha: 0.28),
                                        blurRadius: 14,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        isRunning
                                            ? LucideIcons.square
                                            : LucideIcons.play,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        isRunning ? l10n.stopServer : config.label,
                                        style: GoogleFonts.inter(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                              side: BorderSide(
                                color: cs.onSurface.withValues(alpha: 0.14),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => context.push('/terminal'),
                            icon: const Icon(LucideIcons.terminal, size: 15),
                            label: Text(
                              l10n.terminal,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 2. Quick Commands Section
                if (config.extraCommands.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.only(left: 2, bottom: 10),
                    child: Text(
                      l10n.fastCommands.toUpperCase(),
                      style: GoogleFonts.inter(
                        color: cs.onSurfaceVariant.withValues(alpha: 0.55),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ),
                  if (wide)
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: config.extraCommands.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisExtent: 60,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                      ),
                      itemBuilder: (context, index) =>
                          _commandTile(config.extraCommands[index]),
                    )
                  else
                    for (final cmd in config.extraCommands)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _commandTile(cmd),
                      ),
                ],

                // 3. Subtle collapsible command inspector
                const SizedBox(height: 12),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _showRawCommand = !_showRawCommand),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLow.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: cs.onSurface.withValues(alpha: 0.07),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              LucideIcons.code,
                              size: 14,
                              color: cs.onSurfaceVariant.withValues(alpha: 0.6),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Команда запуска',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              _showRawCommand
                                  ? LucideIcons.chevron_up
                                  : LucideIcons.chevron_down,
                              size: 14,
                              color: cs.onSurfaceVariant.withValues(alpha: 0.6),
                            ),
                          ],
                        ),
                        if (_showRawCommand) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.35),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: SelectableText(
                              config.command,
                              style: GoogleFonts.jetBrainsMono(
                                fontSize: 11,
                                color: const Color(0xFF93C5FD),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _portAddressStrip(int port, bool supportsPreview) {
    final cs = Theme.of(context).colorScheme;
    final url = 'http://localhost:$port';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: cs.onSurface.withValues(alpha: 0.045),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Icon(LucideIcons.globe, size: 15, color: cs.primary),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              url,
              style: GoogleFonts.jetBrainsMono(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: cs.primary,
              ),
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => _copyUrl(url),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                LucideIcons.copy,
                size: 14,
                color: cs.onSurfaceVariant,
              ),
            ),
          ),
          if (supportsPreview)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _showPreview = true),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  LucideIcons.external_link,
                  size: 14,
                  color: cs.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _commandTile(RunCommand cmd) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: () {
          _runCommand(cmd.command);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('▶ ${cmd.label}'),
              backgroundColor: cs.primary,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              duration: const Duration(seconds: 1),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  LucideIcons.terminal,
                  color: cs.primary,
                  size: 14,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  cmd.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: cs.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                LucideIcons.chevron_right,
                color: cs.onSurfaceVariant.withValues(alpha: 0.45),
                size: 15,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Web Preview ───────────────────────────────────────────────────────────
  Widget _buildWebPreview(int port) {
    final cs = Theme.of(context).colorScheme;
    final url = 'http://localhost:$port';
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            border: Border(
              bottom: BorderSide(color: cs.onSurface.withValues(alpha: 0.07)),
            ),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.lock, color: const Color(0xFF34D399), size: 13),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: cs.onSurface.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text(
                    url,
                    style: GoogleFonts.jetBrainsMono(
                      color: cs.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: Icon(
                  LucideIcons.refresh_cw,
                  color: cs.onSurfaceVariant,
                  size: 15,
                ),
                onPressed: () => setState(() {}),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: Container(
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.all(24),
              constraints: const BoxConstraints(maxWidth: 400),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: cs.onSurface.withValues(alpha: 0.08)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      LucideIcons.globe,
                      color: Color(0xFF34D399),
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    AppLocalizations.of(context)!.serverStarted,
                    style: GoogleFonts.inter(
                      color: cs.onSurface,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    url,
                    style: GoogleFonts.jetBrainsMono(
                      color: cs.primary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppLocalizations.of(context)!.openAddressInBrowser,
                    style: GoogleFonts.inter(
                      color: cs.onSurfaceVariant,
                      fontSize: 12,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.tonalIcon(
                    onPressed: () => _copyUrl(url),
                    icon: const Icon(LucideIcons.copy, size: 14),
                    label: Text(AppLocalizations.of(context)!.copyUrl),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─── No Project ────────────────────────────────────────────────────────────
  Widget _noProjectView() {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
          child: Row(
            children: [
              IconButton(
                icon: Icon(LucideIcons.arrow_left, size: 18, color: cs.onSurface),
                tooltip: l10n.back,
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/');
                  }
                },
              ),
              const SizedBox(width: 4),
              Text(
                l10n.serversAndRun,
                style: GoogleFonts.inter(
                  color: cs.onSurface,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerLow,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: cs.onSurface.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Icon(
                      LucideIcons.folder_open,
                      color: cs.onSurfaceVariant.withValues(alpha: 0.5),
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    l10n.projectNotOpened,
                    style: GoogleFonts.inter(
                      color: cs.onSurface,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.openProjectToSeeCommands,
                    style: GoogleFonts.inter(
                      color: cs.onSurfaceVariant,
                      fontSize: 13,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
