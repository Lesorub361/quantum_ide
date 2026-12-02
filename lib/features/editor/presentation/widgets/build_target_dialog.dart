import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:quantum_ide/core/services/build_resource_optimizer.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';

class BuildTargetDialog extends StatefulWidget {
  final Function(String command, String displayCmd, BuildTargetType target)
      onStartBuild;
  final String? initialProjectName;

  const BuildTargetDialog({
    super.key,
    required this.onStartBuild,
    this.initialProjectName,
  });

  @override
  State<BuildTargetDialog> createState() => _BuildTargetDialogState();
}

class _BuildTargetDialogState extends State<BuildTargetDialog> {
  late SystemHardwareProfile _hardware;
  BuildTargetType _selectedTarget = BuildTargetType.arm64;
  BuildPerformanceMode _selectedMode = BuildPerformanceMode.balanced;
  late int _workers;

  @override
  void initState() {
    super.initState();
    _hardware = BuildResourceOptimizer.detectHardware();
    final config = BuildResourceOptimizer.computeResourceConfig(
      hardware: _hardware,
      mode: _selectedMode,
    );
    _workers = config.workers;
  }

  void _onModeChanged(BuildPerformanceMode mode) {
    setState(() {
      _selectedMode = mode;
      final config = BuildResourceOptimizer.computeResourceConfig(
        hardware: _hardware,
        mode: mode,
      );
      _workers = config.workers;
    });
  }

  void _triggerBuild() {
    final cmd = BuildResourceOptimizer.generateBuildCommand(
      target: _selectedTarget,
      mode: _selectedMode,
      customWorkers: _workers,
    );
    final displayCmd = BuildResourceOptimizer.getDisplayCommand(_selectedTarget);

    Navigator.of(context).pop();
    widget.onStartBuild(cmd, displayCmd, _selectedTarget);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final config = BuildResourceOptimizer.computeResourceConfig(
      hardware: _hardware,
      mode: _selectedMode,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.35),
                  ),
                ),
                child: const Icon(
                  LucideIcons.hammer,
                  size: 20,
                  color: Color(0xFFF59E0B),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.buildTargetDialogTitle,
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      widget.initialProjectName != null
                          ? l10n.projectLabel(widget.initialProjectName!)
                          : l10n.buildTargetDialogSubtitle,
                      style: GoogleFonts.inter(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.x, size: 18, color: Colors.white60),
                onPressed: () => Navigator.of(context).pop(),
                splashRadius: 18,
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Hardware & Auto-Tuning Summary Card
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF1E2230),
                  Color(0xFF181B26),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.cyanAccent.withValues(alpha: 0.22),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      LucideIcons.cpu,
                      size: 16,
                      color: Colors.cyanAccent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l10n.deviceHardwareResources,
                      style: GoogleFonts.inter(
                        color: Colors.cyanAccent,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.cyanAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        l10n.cpuCoresCount(_hardware.cpuCores),
                        style: GoogleFonts.jetBrainsMono(
                          color: Colors.cyanAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _buildStatItem(
                        LucideIcons.memory_stick,
                        l10n.memoryLabel,
                        l10n.memoryFreeOfTotal(
                          _hardware.availableRamMb,
                          _hardware.totalRamMb,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _buildStatItem(
                        LucideIcons.zap,
                        l10n.gradleWorkersLabel,
                        l10n.workersOfCoresJvm(
                          _workers,
                          _hardware.cpuCores,
                          config.jvmHeapMb,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Performance Mode Selector
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.performanceProfileLabel,
                style: GoogleFonts.inter(
                  color: Colors.white70,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                _workers == 4
                    ? l10n.build4xFaster
                    : l10n.workersCountLabel(_workers),
                style: GoogleFonts.inter(
                  color: const Color(0xFFF59E0B),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildModeChip(
                  mode: BuildPerformanceMode.turbo,
                  title: l10n.modeTurboMax,
                  icon: LucideIcons.flame,
                  color: Colors.deepOrangeAccent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildModeChip(
                  mode: BuildPerformanceMode.balanced,
                  title: l10n.modeAutoBalanced,
                  icon: LucideIcons.check_check,
                  color: const Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildModeChip(
                  mode: BuildPerformanceMode.safe,
                  title: l10n.modeEco2Cores,
                  icon: LucideIcons.shield,
                  color: Colors.blueAccent,
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          // Target Selection Label
          Text(
            l10n.targetArchAndFormat,
            style: GoogleFonts.inter(
              color: Colors.white70,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),

          // Target list
          _buildTargetCard(
            target: BuildTargetType.arm64D8,
            title: l10n.targetArm64D8Title,
            subtitle: l10n.targetArm64D8Desc,
            badge: l10n.targetArm64D8Badge,
            badgeColor: const Color(0xFF10B981),
            icon: LucideIcons.zap,
          ),
          const SizedBox(height: 8),
          _buildTargetCard(
            target: BuildTargetType.arm64,
            title: l10n.targetArm64R8Title,
            subtitle: l10n.targetArm64R8Desc,
            badge: l10n.targetArm64R8Badge,
            badgeColor: Colors.amber,
            icon: LucideIcons.package,
          ),
          const SizedBox(height: 8),
          _buildTargetCard(
            target: BuildTargetType.aabD8,
            title: l10n.targetAabD8Title,
            subtitle: l10n.targetAabD8Desc,
            badge: l10n.targetAabD8Badge,
            badgeColor: Colors.tealAccent,
            icon: LucideIcons.rocket,
          ),
          const SizedBox(height: 8),
          _buildTargetCard(
            target: BuildTargetType.aab,
            title: l10n.targetAabR8Title,
            subtitle: l10n.targetAabR8Desc,
            badge: 'Google Play R8',
            badgeColor: Colors.purpleAccent,
            icon: LucideIcons.rocket,
          ),
          const SizedBox(height: 8),
          _buildTargetCard(
            target: BuildTargetType.arm32,
            title: l10n.targetArm32Title,
            subtitle: l10n.targetArm32Desc,
            badge: '32-bit ARM',
            badgeColor: Colors.blueAccent,
            icon: LucideIcons.smartphone,
          ),
          const SizedBox(height: 8),
          _buildTargetCard(
            target: BuildTargetType.x86_64,
            title: 'APK x86_64',
            subtitle: l10n.targetX8664Desc,
            badge: l10n.targetX8664Badge,
            badgeColor: Colors.cyanAccent,
            icon: LucideIcons.monitor,
          ),
          const SizedBox(height: 8),
          _buildTargetCard(
            target: BuildTargetType.split,
            title: l10n.targetSplitTitle,
            subtitle: l10n.targetSplitDesc,
            badge: l10n.targetSplitBadge,
            badgeColor: Colors.orangeAccent,
            icon: LucideIcons.boxes,
          ),
          const SizedBox(height: 8),
          _buildTargetCard(
            target: BuildTargetType.debug,
            title: 'Debug APK (ARM64)',
            subtitle: l10n.targetDebugDesc,
            badge: l10n.targetDebugBadge,
            badgeColor: Colors.yellow,
            icon: LucideIcons.bug,
          ),

          const SizedBox(height: 16),

          // Command Preview
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Row(
              children: [
                const Icon(LucideIcons.terminal, size: 14, color: Colors.white54),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    BuildResourceOptimizer.getDisplayCommand(_selectedTarget),
                    style: GoogleFonts.jetBrainsMono(
                      color: Colors.white70,
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                InkWell(
                  onTap: () {
                    Clipboard.setData(
                      ClipboardData(
                        text: BuildResourceOptimizer.generateBuildCommand(
                          target: _selectedTarget,
                          mode: _selectedMode,
                          customWorkers: _workers,
                        ),
                      ),
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n.commandCopiedToClipboard),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(4),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(LucideIcons.copy, size: 14, color: Colors.white60),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Action Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white70,
                    side: BorderSide(
                      color: Colors.white.withValues(alpha: 0.15),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    l10n.cancel,
                    style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: _triggerBuild,
                  icon: const Icon(LucideIcons.play, size: 16),
                  label: Text(
                    l10n.startBuildButton,
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFF59E0B),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 13, color: Colors.white54),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(color: Colors.white54, fontSize: 10.5),
              ),
              Text(
                value,
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildModeChip({
    required BuildPerformanceMode mode,
    required String title,
    required IconData icon,
    required Color color,
  }) {
    final isSelected = _selectedMode == mode;
    return InkWell(
      onTap: () => _onModeChanged(mode),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected
                ? color
                : Colors.white.withValues(alpha: 0.08),
            width: isSelected ? 1.4 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: isSelected ? color : Colors.white60),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                style: GoogleFonts.inter(
                  color: isSelected ? color : Colors.white70,
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTargetCard({
    required BuildTargetType target,
    required String title,
    required String subtitle,
    required String badge,
    required Color badgeColor,
    required IconData icon,
  }) {
    final isSelected = _selectedTarget == target;

    return InkWell(
      onTap: () => setState(() => _selectedTarget = target),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFF59E0B).withValues(alpha: 0.12)
              : const Color(0xFF141720),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFF59E0B).withValues(alpha: 0.7)
                : Colors.white.withValues(alpha: 0.06),
            width: isSelected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFFF59E0B).withValues(alpha: 0.22)
                    : Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                icon,
                size: 16,
                color: isSelected ? const Color(0xFFF59E0B) : Colors.white70,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: badgeColor.withValues(alpha: 0.3),
                            width: 0.5,
                          ),
                        ),
                        child: Text(
                          badge,
                          style: GoogleFonts.inter(
                            color: badgeColor,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      color: Colors.white54,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isSelected
                  ? LucideIcons.circle_dot
                  : LucideIcons.circle,
              size: 16,
              color: isSelected ? const Color(0xFFF59E0B) : Colors.white24,
            ),
          ],
        ),
      ),
    );
  }
}
