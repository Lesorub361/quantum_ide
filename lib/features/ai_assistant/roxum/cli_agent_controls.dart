import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/core/models/agent_activity_item.dart';
import 'package:quantum_ide/core/services/cli_installer_service.dart';
import 'package:quantum_ide/core/services/runtime_service.dart';
import 'package:quantum_ide/core/services/settings_service.dart';
import 'package:quantum_ide/core/services/workspace_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_brand_icon.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/ai_connection.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/cli_agent_config.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/cli_builtin_mcp_bridge.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_ai_client.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';
import 'package:quantum_ide/features/terminal/presentation/notifiers/terminal_tabs_notifier.dart';
import 'package:quantum_ide/shared/providers/panel_provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Top composer bar shown instead of the Roxum API model pill and stale Roxum
/// context bar whenever an external CLI agent (`agy`, `claude`, `dsh`) is active.
class CliAgentTopBar extends ConsumerWidget {
  final Widget modePill;
  final AgentKind kind;
  final Color textColor;
  final Color mutedColor;
  final Color accentColor;
  final Color surfaceColor;
  final bool isDark;

  const CliAgentTopBar({
    super.key,
    required this.modePill,
    required this.kind,
    required this.textColor,
    required this.mutedColor,
    required this.accentColor,
    required this.surfaceColor,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatState = ref.watch(roxumChatProvider);
    final notifier = ref.read(roxumChatProvider.notifier);
    final config = notifier.cliConfigFor(kind);
    final activeSessionId =
        chatState.currentSession.cliSessionIds[kind.stableId];
    final hasSession = activeSessionId != null && activeSessionId.isNotEmpty;
    final shortSession = hasSession
        ? (activeSessionId.length > 8
              ? activeSessionId.substring(0, 8)
              : activeSessionId)
        : '';

    final lastUsage = chatState.currentSession.turns.reversed
        .where((t) => t.cliAgentId == kind.stableId && t.usage.totalTokens > 0)
        .map((t) => t.usage)
        .firstOrNull;
    final modelLabel = config.model.trim().isEmpty
        ? 'По умолчанию (${kind.command})'
        : config.model.trim();
    final perm = config.permissionMode;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Real CLI session strip (never shows stale Roxum API telemetry).
        Container(
          padding: const EdgeInsets.fromLTRB(12, 7, 10, 6),
          decoration: BoxDecoration(
            color: textColor.withValues(alpha: isDark ? 0.025 : 0.02),
            border: Border(
              bottom: BorderSide(color: textColor.withValues(alpha: 0.07)),
            ),
          ),
          child: Row(
            children: [
              Icon(kind.icon, size: 12.5, color: kind.brandColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  [
                    kind.title,
                    if (kind == AgentKind.antigravity &&
                        chatState.agyAccount?.signedIn == true &&
                        chatState.agyAccount!.email.isNotEmpty)
                      chatState.agyAccount!.email,
                    if (config.effort != 'default' &&
                        (kind == AgentKind.antigravity ||
                            kind == AgentKind.claudeCode))
                      'effort: ${CliAgentConfig.effortLabel(config.effort)}',
                    if (config.continueSession && hasSession)
                      'сессия #$shortSession'
                    else if (config.continueSession)
                      'новая сессия',
                    if (lastUsage != null && lastUsage.totalTokens > 0)
                      '↓${RoxumModelOption.formatTokenCount(lastUsage.promptTokens)} ↑${RoxumModelOption.formatTokenCount(lastUsage.completionTokens)}',
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: mutedColor,
                  ),
                ),
              ),
              if (hasSession && !chatState.isGenerating) ...[
                const SizedBox(width: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => notifier.resetCliSession(kind),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    child: Text(
                      'Сброс сессии',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: accentColor,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (kind == AgentKind.antigravity)
          _AgyQuotaStrip(
            quota: chatState.agyQuota,
            isLoading: chatState.isLoadingAgyQuota,
            activeModelId: config.model,
            textColor: textColor,
            mutedColor: mutedColor,
            accentColor: accentColor,
            isDark: isDark,
            onTap: () => showAgyQuotaSheet(
              context: context,
              ref: ref,
              accentColor: accentColor,
            ),
            onRefresh: () => notifier.refreshAgyQuota(force: true),
          )
        else
          Builder(
            builder: (_) {
              final provider = notifier.cliProviderFor(kind);
              final orLimits =
                  provider != null &&
                      CliAgentCommandBuilder.isOpenRouterConnection(provider)
                  ? chatState.openRouterLimits
                  : null;
              final limitText = orLimits?.limitRemainingUsd != null
                  ? '\$${orLimits!.limitRemainingUsd!.toStringAsFixed(2)}'
                  : (orLimits?.freeDailyRemaining != null &&
                            orLimits?.freeDailyLimit != null
                        ? '${orLimits!.freeDailyRemaining}/${orLimits.freeDailyLimit} free'
                        : '');
              final label = provider != null
                  ? 'Провайдер: ${provider.name}${limitText.isNotEmpty ? ' · $limitText' : ''}'
                  : 'Подписка CLI · Настроить провайдер / вход';
              final activeColor = provider != null ? accentColor : mutedColor;
              return Container(
                decoration: BoxDecoration(
                  color: textColor.withValues(alpha: isDark ? 0.018 : 0.015),
                  border: Border(
                    bottom: BorderSide(
                      color: textColor.withValues(alpha: 0.06),
                    ),
                  ),
                ),
                child: InkWell(
                  onTap: () => showCliAgentSettingsSheet(
                    context: context,
                    ref: ref,
                    kind: kind,
                    accentColor: accentColor,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 5, 10, 5),
                    child: Row(
                      children: [
                        Icon(
                          provider != null
                              ? LucideIcons.key_round
                              : LucideIcons.user,
                          size: 11.5,
                          color: activeColor,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.2,
                              fontWeight: provider != null
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: activeColor,
                            ),
                          ),
                        ),
                        Icon(
                          LucideIcons.chevron_right,
                          size: 12,
                          color: mutedColor,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        // Controls strip: [Agent pill] [Model pill] [Permission pill] [Tools]
        Padding(
          padding: const EdgeInsets.fromLTRB(9, 6, 9, 4),
          child: Row(
            children: [
              modePill,
              const SizedBox(width: 6),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: chatState.isGenerating
                      ? null
                      : () => showCliModelPickerSheet(
                          context: context,
                          ref: ref,
                          kind: kind,
                          accentColor: accentColor,
                        ),
                  child: Container(
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: textColor.withValues(alpha: 0.055),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: textColor.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AiBrandLogo(
                          spec: AiBrandResolver.resolveModel(
                            modelId: config.model.isNotEmpty
                                ? config.model
                                : kind.command,
                            name: modelLabel,
                            provider:
                                notifier.cliProviderFor(kind)?.kind ??
                                kind.stableId,
                          ),
                          size: 16,
                          circularFrame: false,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            modelLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: textColor.withValues(alpha: 0.9),
                            ),
                          ),
                        ),
                        if (CliAgentCommandBuilder.supportsModelDiscovery(
                              kind,
                            ) &&
                            chatState.isLoadingCliModels) ...[
                          const SizedBox(width: 4),
                          const SizedBox(
                            width: 10,
                            height: 10,
                            child: CircularProgressIndicator(strokeWidth: 1.5),
                          ),
                        ] else ...[
                          const SizedBox(width: 2),
                          Icon(
                            LucideIcons.chevron_down,
                            size: 12,
                            color: mutedColor,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Tooltip(
                message: 'Режим разрешений CLI: ${perm.title}',
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: chatState.isGenerating
                      ? null
                      : () => showCliPermissionPickerSheet(
                          context: context,
                          ref: ref,
                          kind: kind,
                        ),
                  child: Container(
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: perm.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: perm.color.withValues(alpha: 0.42),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(perm.icon, size: 12, color: perm.color),
                        const SizedBox(width: 4),
                        Text(
                          perm.shortLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: perm.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Tooltip(
                message: 'Настройки, effort и инструменты ${kind.command}',
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => showCliAgentSettingsSheet(
                    context: context,
                    ref: ref,
                    kind: kind,
                    accentColor: accentColor,
                  ),
                  child: Container(
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: textColor.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: textColor.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.wrench,
                          size: 12.5,
                          color: textColor.withValues(alpha: 0.85),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Опции',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: textColor.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

void _openCliInTerminal(WidgetRef ref, AgentKind kind, [String? customCmd]) {
  final cmd = customCmd ?? kind.command;
  final panel = ref.read(panelProvider.notifier);
  panel.selectTab(PanelTab.terminal);
  panel.openPanel();
  ref.read(terminalTabsProvider.notifier).sendCommand(cmd);
}

class _AgyQuotaStrip extends StatelessWidget {
  final AgyQuotaSnapshot? quota;
  final bool isLoading;
  final String activeModelId;
  final Color textColor;
  final Color mutedColor;
  final Color accentColor;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onRefresh;

  const _AgyQuotaStrip({
    required this.quota,
    required this.isLoading,
    required this.activeModelId,
    required this.textColor,
    required this.mutedColor,
    required this.accentColor,
    required this.isDark,
    required this.onTap,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final group = quota?.groupForModel(activeModelId);
    final fiveH = group?.fiveHourBucket;
    final weekly = group?.weeklyBucket;

    return Container(
      decoration: BoxDecoration(
        color: textColor.withValues(alpha: isDark ? 0.018 : 0.015),
        border: Border(
          bottom: BorderSide(color: textColor.withValues(alpha: 0.06)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 5, 6, 5),
                child: group != null && (fiveH != null || weekly != null)
                    ? Row(
                        children: [
                          Icon(
                            LucideIcons.gauge,
                            size: 12,
                            color: (weekly ?? fiveH)!.statusColor,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    group.shortName,
                                    style: TextStyle(
                                      fontSize: 10.2,
                                      fontWeight: FontWeight.w700,
                                      color: textColor.withValues(alpha: 0.78),
                                    ),
                                  ),
                                  if (fiveH != null) ...[
                                    const SizedBox(width: 8),
                                    _QuotaMiniChip(
                                      bucket: fiveH,
                                      textColor: textColor,
                                      mutedColor: mutedColor,
                                    ),
                                  ],
                                  if (weekly != null) ...[
                                    const SizedBox(width: 8),
                                    _QuotaMiniChip(
                                      bucket: weekly,
                                      textColor: textColor,
                                      mutedColor: mutedColor,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          if (isLoading)
                            const SizedBox(
                              width: 11,
                              height: 11,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.6,
                              ),
                            )
                          else
                            Icon(
                              LucideIcons.gauge,
                              size: 12,
                              color: quota?.error != null
                                  ? const Color(0xFFF59E0B)
                                  : mutedColor,
                            ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              isLoading
                                  ? 'Загружаю квоту agy…'
                                  : (quota?.error != null
                                        ? 'Квота: ошибка загрузки (нажмите)'
                                        : 'Квота agy (5ч / неделя) — нажмите'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.2,
                                fontWeight: FontWeight.w500,
                                color: quota?.error != null
                                    ? const Color(0xFFF59E0B)
                                    : mutedColor,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          InkWell(
            onTap: isLoading ? null : onRefresh,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 5, 10, 5),
              child: isLoading && group != null
                  ? const SizedBox(
                      width: 11,
                      height: 11,
                      child: CircularProgressIndicator(strokeWidth: 1.5),
                    )
                  : Icon(LucideIcons.refresh_cw, size: 11.5, color: mutedColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuotaMiniChip extends StatelessWidget {
  final AgyQuotaBucket bucket;
  final Color textColor;
  final Color mutedColor;

  const _QuotaMiniChip({
    required this.bucket,
    required this.textColor,
    required this.mutedColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = bucket.statusColor;
    final reset = bucket.formatResetCountdownShort();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          bucket.shortLabel,
          style: TextStyle(fontSize: 10, color: mutedColor),
        ),
        const SizedBox(width: 4),
        SizedBox(
          width: 30,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: bucket.remainingFraction,
              minHeight: 4.5,
              backgroundColor: textColor.withValues(alpha: 0.12),
              valueColor: AlwaysStoppedAnimation<Color>(c),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '${bucket.remainingPercent}%',
          style: TextStyle(
            fontSize: 10.2,
            fontWeight: FontWeight.w700,
            color: c,
          ),
        ),
        if (reset.isNotEmpty) ...[
          const SizedBox(width: 3),
          Text('· $reset', style: TextStyle(fontSize: 9.6, color: mutedColor)),
        ],
      ],
    );
  }
}

Future<void> showAgyQuotaSheet({
  required BuildContext context,
  required WidgetRef ref,
  required Color accentColor,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final notifier = ref.read(roxumChatProvider.notifier);
  unawaited(notifier.refreshAgyQuota());

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: scheme.surfaceContainerHigh,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return Consumer(
        builder: (modalCtx, modalRef, _) {
          final st = modalRef.watch(roxumChatProvider);
          final quota = st.agyQuota;
          final loading = st.isLoadingAgyQuota;
          final activeModel = notifier
              .cliConfigFor(AgentKind.antigravity)
              .model;
          final activeGroup = quota?.groupForModel(activeModel);
          final height = MediaQuery.sizeOf(ctx).height;
          String two(int v) => v.toString().padLeft(2, '0');
          final updatedLabel = quota != null
              ? 'Обновлено ${two(quota.fetchedAt.toLocal().hour)}:${two(quota.fetchedAt.toLocal().minute)}'
              : 'Лимит за 5 часов и недельный лимит';

          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: height * 0.8),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: scheme.onSurface.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AgentKind.antigravity.brandColor.withValues(
                            alpha: 0.16,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          LucideIcons.gauge,
                          size: 18,
                          color: AgentKind.antigravity.brandColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Квота Antigravity CLI',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              loading
                                  ? 'Обновляю через agy usage…'
                                  : updatedLabel,
                              style: TextStyle(
                                fontSize: 11,
                                color: scheme.onSurface.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Обновить (agy usage)',
                        onPressed: loading
                            ? null
                            : () => notifier.refreshAgyQuota(force: true),
                        icon: loading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(LucideIcons.refresh_cw, size: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (loading && (quota == null || quota.isEmpty))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Запрашиваю лимиты аккаунта…',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: scheme.onSurface.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (quota == null || quota.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFF59E0B)
                              .withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        quota?.error ?? 'Нет данных о квоте. Нажмите обновить.',
                        style: const TextStyle(fontSize: 12),
                      ),
                    )
                  else ...[
                    for (final g in quota.groups) ...[
                      Builder(
                        builder: (_) {
                          final isActive = identical(g, activeGroup);
                          return Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: scheme.onSurface.withValues(alpha: 0.04),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isActive
                                    ? accentColor.withValues(alpha: 0.45)
                                    : scheme.onSurface.withValues(alpha: 0.1),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        g.name,
                                        style: const TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (isActive)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: accentColor.withValues(
                                            alpha: 0.15,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Text(
                                          'Активная',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: accentColor,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                if (g.description.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    g.description,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: scheme.onSurface.withValues(
                                        alpha: 0.58,
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 10),
                                for (var i = 0; i < g.buckets.length; i++) ...[
                                  if (i > 0) const SizedBox(height: 10),
                                  _QuotaBucketTile(bucket: g.buckets[i]),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                    if (quota.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        '5-часовой лимит сглаживает нагрузку по окну, а недельный привязан к тарифу аккаунта и тратится пропорционально стоимости токенов.',
                        style: TextStyle(
                          fontSize: 11,
                          color: scheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          if (!context.mounted) return;
                          showAgyAccountSheet(
                            context: context,
                            ref: ref,
                            accentColor: accentColor,
                          );
                        },
                        icon: const Icon(LucideIcons.user, size: 14),
                        label: Text(
                          st.agyAccount?.signedIn == true &&
                                  st.agyAccount!.email.isNotEmpty
                              ? st.agyAccount!.email
                              : 'Аккаунт / Войти',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () {
                          _openCliInTerminal(
                            ref,
                            AgentKind.antigravity,
                            'agy usage',
                          );
                          Navigator.pop(ctx);
                        },
                        icon: const Icon(LucideIcons.terminal, size: 14),
                        label: const Text('Открыть agy usage'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

class _QuotaBucketTile extends StatelessWidget {
  final AgyQuotaBucket bucket;

  const _QuotaBucketTile({required this.bucket});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final c = bucket.statusColor;
    final countdown = bucket.formatResetCountdown();
    final localAt = bucket.formatResetLocal();
    final resetSummary = localAt.isNotEmpty
        ? 'Сброс: $localAt · $countdown'
        : (bucket.remainingPercent >= 100 ? 'Лимит полностью свободен' : '');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                bucket.title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              '${bucket.remainingPercent}%',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: c,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: bucket.remainingFraction,
            minHeight: 7,
            backgroundColor: scheme.onSurface.withValues(alpha: 0.12),
            valueColor: AlwaysStoppedAnimation<Color>(c),
          ),
        ),
        if (resetSummary.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            resetSummary,
            style: TextStyle(
              fontSize: 10.5,
              color: scheme.onSurface.withValues(alpha: 0.62),
            ),
          ),
        ],
      ],
    );
  }
}

Future<void> showCliModelPickerSheet({
  required BuildContext context,
  required WidgetRef ref,
  required AgentKind kind,
  required Color accentColor,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final notifier = ref.read(roxumChatProvider.notifier);
  final customCtrl = TextEditingController(
    text: notifier.cliConfigFor(kind).model,
  );
  if (CliAgentCommandBuilder.supportsModelDiscovery(kind) &&
      (ref
              .read(roxumChatProvider)
              .cliDiscoveredModels[kind.stableId]
              ?.isEmpty ??
          true)) {
    unawaited(notifier.refreshCliModels(kind));
  }

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: scheme.surfaceContainerHigh,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: Consumer(
          builder: (context, modalRef, _) {
            final st = modalRef.watch(roxumChatProvider);
            final cfg = notifier.cliConfigFor(kind);
            final models = notifier.cliModelsFor(kind);
            final height = MediaQuery.sizeOf(ctx).height;
            return ConstrainedBox(
              constraints: BoxConstraints(maxHeight: height * 0.72),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: scheme.onSurface.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
                    child: Row(
                      children: [
                        Icon(kind.icon, size: 18, color: kind.brandColor),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Модель ${kind.title}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                CliAgentCommandBuilder.supportsModelDiscovery(
                                          kind,
                                        ) &&
                                        st.isLoadingCliModels
                                    ? 'Загружаю список моделей (${kind.command})…'
                                    : (notifier.cliProviderFor(kind) != null
                                          ? 'Провайдер: ${notifier.cliProviderFor(kind)!.name} · моделей: ${models.length}'
                                          : 'Доступно моделей: ${models.length}'),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: scheme.onSurface.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (CliAgentCommandBuilder.supportsModelDiscovery(kind))
                          IconButton(
                            tooltip: 'Обновить список моделей',
                            onPressed: st.isLoadingCliModels
                                ? null
                                : () => notifier.refreshCliModels(kind),
                            icon: st.isLoadingCliModels
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(LucideIcons.refresh_cw, size: 16),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: customCtrl,
                            style: const TextStyle(fontSize: 13),
                            decoration: InputDecoration(
                              isDense: true,
                              hintText:
                                  'Свой ID модели (или пусто = по умолч.)',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 9,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () {
                            notifier.updateCliAgentConfig(
                              kind,
                              cfg.copyWith(model: customCtrl.text.trim()),
                            );
                            Navigator.pop(ctx);
                          },
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      children: [
                        ListTile(
                          dense: true,
                          leading: Icon(
                            LucideIcons.sparkles,
                            size: 16,
                            color: kind.brandColor,
                          ),
                          title: const Text(
                            'По умолчанию (выбор самого CLI)',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            'Не передавать флаг --model',
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                          trailing: cfg.model.isEmpty
                              ? Icon(
                                  LucideIcons.circle_check,
                                  size: 18,
                                  color: accentColor,
                                )
                              : null,
                          onTap: () {
                            notifier.updateCliAgentConfig(
                              kind,
                              cfg.copyWith(model: ''),
                            );
                            Navigator.pop(ctx);
                          },
                        ),
                        if (models.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Text(
                              CliAgentCommandBuilder.supportsModelDiscovery(
                                    kind,
                                  )
                                  ? (st.isLoadingCliModels
                                        ? 'Загружаю реальные модели из `${kind.command}`…'
                                        : (st.cliModelsErrors[kind.stableId] ??
                                              'Модели не загружены. Нажмите ↻ выше, подключите провайдера или введите ID вручную.'))
                                  : '`${kind.command}` не отдаёт список моделей. Выберите «По умолчанию», подключите провайдера или введите ID вручную.',
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurface.withValues(alpha: 0.65),
                              ),
                            ),
                          ),
                        for (final grp in () {
                          final allGroups = CliAgentModelInfo.groupModels(
                            models,
                          );
                          return [
                            ...allGroups.where(
                              (g) => g.variants.any(
                                (v) => v.model.id == cfg.model,
                              ),
                            ),
                            ...allGroups.where(
                              (g) => !g.variants.any(
                                (v) => v.model.id == cfg.model,
                              ),
                            ),
                          ];
                        }())
                          if (!grp.hasModes)
                            ListTile(
                              dense: true,
                              selected: cfg.model == grp.primary.id,
                              selectedTileColor: accentColor.withValues(
                                alpha: 0.08,
                              ),
                              leading: AiBrandLogo(
                                spec: AiBrandResolver.resolveModel(
                                  modelId: grp.primary.id,
                                  name: grp.primary.label,
                                  provider:
                                      notifier.cliProviderFor(kind)?.kind ??
                                      kind.stableId,
                                ),
                                size: 24,
                              ),
                              title: Text(
                                grp.primary.label,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                grp.primary.id,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: scheme.onSurface.withValues(
                                    alpha: 0.55,
                                  ),
                                ),
                              ),
                              trailing: cfg.model == grp.primary.id
                                  ? Icon(
                                      LucideIcons.circle_check,
                                      size: 18,
                                      color: accentColor,
                                    )
                                  : null,
                              onTap: () {
                                notifier.updateCliAgentConfig(
                                  kind,
                                  cfg.copyWith(model: grp.primary.id),
                                );
                                Navigator.pop(ctx);
                              },
                            )
                          else
                            Builder(
                              builder: (_) {
                                final activeVariant = grp.variants
                                    .where((v) => v.model.id == cfg.model)
                                    .firstOrNull;
                                final isGroupSelected = activeVariant != null;
                                return Container(
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  padding: const EdgeInsets.fromLTRB(
                                    10,
                                    8,
                                    10,
                                    9,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isGroupSelected
                                        ? accentColor.withValues(alpha: 0.08)
                                        : scheme.onSurface.withValues(
                                            alpha: 0.03,
                                          ),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isGroupSelected
                                          ? accentColor.withValues(alpha: 0.45)
                                          : scheme.onSurface.withValues(
                                              alpha: 0.09,
                                            ),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      InkWell(
                                        borderRadius: BorderRadius.circular(8),
                                        onTap: () {
                                          final pick =
                                              activeVariant?.model ??
                                              grp.variants.first.model;
                                          notifier.updateCliAgentConfig(
                                            kind,
                                            cfg.copyWith(model: pick.id),
                                          );
                                          Navigator.pop(ctx);
                                        },
                                        child: Row(
                                          children: [
                                            AiBrandLogo(
                                              spec:
                                                  AiBrandResolver.resolveModel(
                                                    modelId: grp.primary.id,
                                                    name: grp.baseLabel,
                                                    provider:
                                                        notifier
                                                            .cliProviderFor(
                                                              kind,
                                                            )
                                                            ?.kind ??
                                                        kind.stableId,
                                                  ),
                                              size: 24,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    grp.baseLabel,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                  Text(
                                                    '${grp.variants.length} реж.${isGroupSelected ? ' · активен: ${activeVariant.mode}' : ''}',
                                                    style: TextStyle(
                                                      fontSize: 10.5,
                                                      color: isGroupSelected
                                                          ? accentColor
                                                          : scheme.onSurface
                                                                .withValues(
                                                                  alpha: 0.55,
                                                                ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (isGroupSelected)
                                              Icon(
                                                LucideIcons.circle_check,
                                                size: 18,
                                                color: accentColor,
                                              ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          for (final v in grp.variants)
                                            ChoiceChip(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              materialTapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                              label: Text(
                                                v.mode.isEmpty
                                                    ? v.model.id
                                                    : v.mode,
                                                style: const TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              selected: cfg.model == v.model.id,
                                              onSelected: (_) {
                                                notifier.updateCliAgentConfig(
                                                  kind,
                                                  cfg.copyWith(
                                                    model: v.model.id,
                                                  ),
                                                );
                                                Navigator.pop(ctx);
                                              },
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        ),
      );
    },
  );
  customCtrl.dispose();
}

Future<void> showCliPermissionPickerSheet({
  required BuildContext context,
  required WidgetRef ref,
  required AgentKind kind,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final notifier = ref.read(roxumChatProvider.notifier);
  final current = notifier.cliConfigFor(kind).permissionMode;

  final picked = await showModalBottomSheet<CliPermissionMode>(
    context: context,
    useSafeArea: true,
    backgroundColor: scheme.surfaceContainerHigh,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.onSurface.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Режим разрешений · ${kind.title}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                switch (kind) {
                  AgentKind.antigravity => 'В headless-режиме agy не может показать диалог подтверждения. Для запуска команд выберите «Bypass» или настройте allow-правила в settings.json.',
                  AgentKind.claudeCode =>
                    'Передаётся как --permission-mode в Claude Code CLI.',
                  AgentKind.deepseekHarness => 'Передаётся как --permission-mode <preset> --approval-policy never в dsh 0.3.0-rc.5 (--profile headless). Модель задаётся в ~/.dsh/settings.yaml.',
                  AgentKind.geminiCli => 'Передаётся как --yolo / --approval-mode auto_edit / --approval-mode plan / --sandbox в Gemini CLI.',
                  AgentKind.opencode => 'Режимы Bypass/Auto/Edits передают --auto в opencode run; режим Plan добавляет инструкцию «только чтение».',
                  AgentKind.codex => 'Bypass передаёт --dangerously-bypass-approvals-and-sandbox; Auto/Edits используют -s workspace-write; Plan/Sandbox используют -s read-only.',
                  AgentKind.native => '',
                },
                style: TextStyle(
                  fontSize: 11.5,
                  color: scheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
              const SizedBox(height: 10),
              for (final mode in CliPermissionMode.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.pop(ctx, mode),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: mode == current
                            ? mode.color.withValues(alpha: 0.14)
                            : scheme.onSurface.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: mode == current
                              ? mode.color.withValues(alpha: 0.45)
                              : scheme.onSurface.withValues(alpha: 0.1),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: mode.color.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            alignment: Alignment.center,
                            child: Icon(mode.icon, size: 17, color: mode.color),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mode.title,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  mode.subtitle,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: scheme.onSurface.withValues(
                                      alpha: 0.65,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (mode == current)
                            Icon(
                              LucideIcons.circle_check,
                              size: 18,
                              color: mode.color,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );

  if (picked != null) {
    final cfg = notifier.cliConfigFor(kind);
    await notifier.updateCliAgentConfig(
      kind,
      cfg.copyWith(permissionMode: picked),
    );
  }
}

Future<void> showCliAgentSettingsSheet({
  required BuildContext context,
  required WidgetRef ref,
  required AgentKind kind,
  required Color accentColor,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) =>
        _CliAgentSettingsSheetBody(kind: kind, accentColor: accentColor),
  );
}

class _CliAgentSettingsSheetBody extends ConsumerStatefulWidget {
  final AgentKind kind;
  final Color accentColor;

  const _CliAgentSettingsSheetBody({
    required this.kind,
    required this.accentColor,
  });

  @override
  ConsumerState<_CliAgentSettingsSheetBody> createState() =>
      _CliAgentSettingsSheetBodyState();
}

class _CliAgentSettingsSheetBodyState
    extends ConsumerState<_CliAgentSettingsSheetBody> {
  late final TextEditingController _extraArgsCtrl;
  CliToolsSnapshot? _tools;
  bool _loadingTools = false;
  String? _version;
  String? _busyMcp;

  @override
  void initState() {
    super.initState();
    final cfg = ref.read(roxumChatProvider.notifier).cliConfigFor(widget.kind);
    _extraArgsCtrl = TextEditingController(text: cfg.extraArgs);
    _loadInfo();
  }

  @override
  void dispose() {
    _extraArgsCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInfo() async {
    final notifier = ref.read(roxumChatProvider.notifier);
    setState(() => _loadingTools = true);
    try {
      final verFuture = notifier.detectCliVersion(widget.kind).then((ver) {
        if (mounted && ver.isNotEmpty) {
          setState(() => _version = ver);
        }
      });
      final toolsFuture = notifier.loadCliTools(widget.kind).then((tools) {
        if (mounted) {
          setState(() => _tools = tools);
        }
      });
      await Future.wait([
        verFuture,
        toolsFuture,
        if (widget.kind == AgentKind.antigravity) ...[
          notifier.refreshAgyQuota(),
          notifier.refreshAgyAccount(),
        ],
      ]);
    } finally {
      if (mounted) setState(() => _loadingTools = false);
    }
  }

  Future<void> _toggleMcp(CliMcpServerEntry srv, bool enable) async {
    setState(() => _busyMcp = srv.name);
    try {
      await ref
          .read(roxumChatProvider.notifier)
          .toggleAgyMcpServer(srv.name, enable);
      await _loadInfo();
    } finally {
      if (mounted) setState(() => _busyMcp = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final kind = widget.kind;
    final chatState = ref.watch(roxumChatProvider);
    final notifier = ref.read(roxumChatProvider.notifier);
    final cfg = notifier.cliConfigFor(kind);
    final sessionId = chatState.currentSession.cliSessionIds[kind.stableId];
    final height = MediaQuery.sizeOf(context).height;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: height * 0.85),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.onSurface.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: kind.brandColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Icon(kind.icon, size: 18, color: kind.brandColor),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          kind.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          _version != null
                              ? 'Версия: $_version'
                              : 'Команда: ${kind.command}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Обновить',
                    onPressed: _loadingTools ? null : _loadInfo,
                    icon: _loadingTools
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(LucideIcons.refresh_cw, size: 16),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Model & permissions summary cards
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: scheme.onSurface.withValues(alpha: 0.1),
                  ),
                ),
                leading: AiBrandLogo(
                  spec: AiBrandResolver.resolveModel(
                    modelId: cfg.model.isNotEmpty ? cfg.model : kind.command,
                    name: cfg.model,
                    provider:
                        notifier.cliProviderFor(kind)?.kind ?? kind.stableId,
                  ),
                  size: 22,
                ),
                title: const Text(
                  'Модель',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  cfg.model.isEmpty
                      ? 'По умолчанию (${kind.command})'
                      : cfg.model,
                  style: const TextStyle(fontSize: 11.5),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () => showCliModelPickerSheet(
                  context: context,
                  ref: ref,
                  kind: kind,
                  accentColor: widget.accentColor,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: cfg.permissionMode.color.withValues(alpha: 0.4),
                  ),
                ),
                tileColor: cfg.permissionMode.color.withValues(alpha: 0.09),
                leading: Icon(
                  cfg.permissionMode.icon,
                  size: 16,
                  color: cfg.permissionMode.color,
                ),
                title: const Text(
                  'Режим разрешений',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  cfg.permissionMode.title,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: cfg.permissionMode.color,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                onTap: () => showCliPermissionPickerSheet(
                  context: context,
                  ref: ref,
                  kind: kind,
                ),
              ),
              if (kind != AgentKind.antigravity &&
                  kind != AgentKind.native) ...[
                const SizedBox(height: 8),
                Builder(
                  builder: (_) {
                    final bound = notifier.cliProviderFor(kind);
                    final isOr =
                        bound != null &&
                        CliAgentCommandBuilder.isOpenRouterConnection(bound);
                    final orLimits = isOr ? chatState.openRouterLimits : null;
                    final auth = CliAgentCommandBuilder.authCommandsFor(kind);
                    final pColor = bound != null
                        ? widget.accentColor
                        : kind.brandColor;
                    final pSub = bound != null
                        ? [
                            bound.name,
                            bound.kindLabel,
                            bound.maskedApiKey,
                            if (orLimits?.limitRemainingUsd != null)
                              'остаток \$${orLimits!.limitRemainingUsd!.toStringAsFixed(2)}',
                            if (orLimits?.freeDailyRemaining != null &&
                                orLimits?.freeDailyLimit != null)
                              'free ${orLimits!.freeDailyRemaining}/${orLimits.freeDailyLimit}',
                          ].join(' · ')
                        : 'Используется подписка / вход самого ${kind.command}';
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: pColor.withValues(alpha: 0.35),
                            ),
                          ),
                          tileColor: pColor.withValues(alpha: 0.08),
                          leading: Icon(
                            LucideIcons.key_round,
                            size: 16,
                            color: pColor,
                          ),
                          title: const Text(
                            'Провайдер ИИ (из подключённых)',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            pSub,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.2,
                              color: bound != null ? pColor : null,
                            ),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                          ),
                          onTap: () => showCliProviderPickerSheet(
                            context: context,
                            ref: ref,
                            kind: kind,
                            accentColor: widget.accentColor,
                          ),
                        ),
                        if (auth.note.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            auth.note,
                            style: TextStyle(
                              fontSize: 11,
                              color: scheme.onSurface.withValues(alpha: 0.62),
                            ),
                          ),
                        ],
                        if (auth.loginCmd != null ||
                            auth.statusCmd != null ||
                            auth.logoutCmd != null) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (auth.loginCmd != null)
                                OutlinedButton.icon(
                                  onPressed: () {
                                    _openCliInTerminal(
                                      ref,
                                      kind,
                                      auth.loginCmd!,
                                    );
                                    Navigator.pop(context);
                                  },
                                  icon: const Icon(
                                    LucideIcons.user,
                                    size: 13.5,
                                  ),
                                  label: Text('Войти (${kind.command})'),
                                ),
                              if (auth.statusCmd != null)
                                OutlinedButton.icon(
                                  onPressed: () {
                                    _openCliInTerminal(
                                      ref,
                                      kind,
                                      auth.statusCmd!,
                                    );
                                    Navigator.pop(context);
                                  },
                                  icon: const Icon(
                                    LucideIcons.gauge,
                                    size: 13.5,
                                  ),
                                  label: const Text('Статус / квота'),
                                ),
                              if (auth.logoutCmd != null)
                                OutlinedButton.icon(
                                  onPressed: () {
                                    _openCliInTerminal(
                                      ref,
                                      kind,
                                      auth.logoutCmd!,
                                    );
                                    Navigator.pop(context);
                                  },
                                  icon: const Icon(
                                    LucideIcons.log_out,
                                    size: 13.5,
                                  ),
                                  label: const Text('Выйти'),
                                ),
                            ],
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
              if (kind == AgentKind.antigravity) ...[
                const SizedBox(height: 8),
                Builder(
                  builder: (_) {
                    final acc = chatState.agyAccount;
                    final signedIn = acc?.signedIn == true;
                    final accColor = signedIn
                        ? const Color(0xFF22C55E)
                        : const Color(0xFFF59E0B);
                    final accSubtitle =
                        chatState.isLoadingAgyAccount && acc == null
                        ? 'Проверяю статус входа…'
                        : signedIn
                        ? [
                            acc!.email,
                            if (acc.method.isNotEmpty) acc.method,
                          ].join(' · ')
                        : (acc?.rawStatus.isNotEmpty == true
                              ? acc!.rawStatus
                              : 'Не выполнен вход — нажмите для входа по коду');
                    return ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: accColor.withValues(alpha: 0.35),
                        ),
                      ),
                      tileColor: accColor.withValues(alpha: 0.08),
                      leading: Icon(
                        signedIn ? LucideIcons.user : LucideIcons.key_round,
                        size: 16,
                        color: accColor,
                      ),
                      title: const Text(
                        'Аккаунт Antigravity (Google)',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        accSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: signedIn ? accColor : null,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                      ),
                      onTap: () => showAgyAccountSheet(
                        context: context,
                        ref: ref,
                        accentColor: widget.accentColor,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                Builder(
                  builder: (_) {
                    final quota = chatState.agyQuota;
                    final grp = quota?.groupForModel(cfg.model);
                    final fiveH = grp?.fiveHourBucket;
                    final weekly = grp?.weeklyBucket;
                    final summaryColor =
                        (weekly ?? fiveH)?.statusColor ?? kind.brandColor;
                    final subtitle = chatState.isLoadingAgyQuota && grp == null
                        ? 'Загружаю через agy usage…'
                        : grp != null
                        ? [
                            grp.shortName,
                            if (fiveH != null) '5ч: ${fiveH.remainingPercent}%',
                            if (weekly != null)
                              'Нед: ${weekly.remainingPercent}%${weekly.formatResetCountdownShort().isNotEmpty ? ' (${weekly.formatResetCountdownShort()})' : ''}',
                          ].join(' · ')
                        : (quota?.error ?? 'Нажмите, чтобы посмотреть лимиты');
                    return ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: summaryColor.withValues(alpha: 0.35),
                        ),
                      ),
                      tileColor: summaryColor.withValues(alpha: 0.08),
                      leading: Icon(
                        LucideIcons.gauge,
                        size: 16,
                        color: summaryColor,
                      ),
                      title: const Text(
                        'Квота аккаунта',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: grp != null ? summaryColor : null,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                      ),
                      onTap: () => showAgyQuotaSheet(
                        context: context,
                        ref: ref,
                        accentColor: widget.accentColor,
                      ),
                    );
                  },
                ),
              ],
              if (kind == AgentKind.antigravity ||
                  kind == AgentKind.claudeCode) ...[
                const SizedBox(height: 14),
                Text(
                  'УРОВЕНЬ РАССУЖДЕНИЙ (EFFORT)',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: scheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final e in CliAgentConfig.effortOptions)
                      ChoiceChip(
                        label: Text(
                          CliAgentConfig.effortLabel(e),
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        selected: cfg.effort == e,
                        onSelected: (_) => notifier.updateCliAgentConfig(
                          kind,
                          cfg.copyWith(effort: e),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              if (kind != AgentKind.native) ...[
                const SizedBox(height: 6),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Карточки инструментов (JSON-поток)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Показывать вызовы инструментов, рассуждения и токены в чате',
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  value: cfg.useStreamJson,
                  onChanged: (v) => notifier.updateCliAgentConfig(
                    kind,
                    cfg.copyWith(useStreamJson: v),
                  ),
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Встроенные инструменты Quantum IDE (MCP)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    CliBuiltinMcpBridge.instance.isRunning
                        ? 'Активно: ${CliBuiltinMcpBridge.instance.endpointUrl} (проекты, чтение, поиск, git)'
                        : 'Подключить MCP-мост (файлы, поиск, git) в конфиги CLI',
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  value: CliBuiltinMcpBridge.instance.isRunning,
                  onChanged: (v) async {
                    if (v) {
                      final ws = ref.read(workspaceProvider).currentPath ?? '';
                      final filesDir = ref
                          .read(runtimeServiceProvider)
                          .filesDir;
                      final updated = await CliBuiltinMcpBridge.instance
                          .exportToCliConfigs(
                            workspace: ws,
                            androidFilesDir: filesDir,
                          );
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            updated.isEmpty
                                ? 'MCP-мост запущен: ${CliBuiltinMcpBridge.instance.endpointUrl}'
                                : 'MCP-мост подключён (${updated.length} конфиг.)',
                          ),
                        ),
                      );
                    } else {
                      await CliBuiltinMcpBridge.instance.stop();
                    }
                    if (mounted) setState(() {});
                  },
                ),
                SwitchListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Продолжать сессию в этом чате',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    sessionId != null && sessionId.isNotEmpty
                        ? 'Текущий ID: $sessionId'
                        : 'Сохраняет контекст между сообщениями',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: scheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  value: cfg.continueSession,
                  onChanged: (v) => notifier.updateCliAgentConfig(
                    kind,
                    cfg.copyWith(continueSession: v),
                  ),
                ),
                if (sessionId != null && sessionId.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => notifier.resetCliSession(kind),
                      icon: const Icon(LucideIcons.refresh_cw, size: 14),
                      label: const Text('Начать новую сессию CLI'),
                    ),
                  ),
              ],
              if (kind == AgentKind.claudeCode) ...[
                const SizedBox(height: 12),
                Text(
                  'РАЗРЕШЁННЫЕ ИНСТРУМЕНТЫ (--allowedTools)',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: scheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final tool in CliAgentConfig.claudeDefaultTools)
                      FilterChip(
                        label: Text(
                          tool,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        selected: cfg.allowedTools.contains(tool),
                        onSelected: (on) {
                          final next = List<String>.from(cfg.allowedTools);
                          if (on) {
                            if (!next.contains(tool)) next.add(tool);
                          } else {
                            next.remove(tool);
                          }
                          notifier.updateCliAgentConfig(
                            kind,
                            cfg.copyWith(allowedTools: next),
                          );
                        },
                      ),
                  ],
                ),
              ],
              if (kind == AgentKind.antigravity) ...[
                const SizedBox(height: 12),
                Text(
                  'MCP-СЕРВЕРЫ, АГЕНТЫ И ПЛАГИНЫ (AGY)',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: scheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(height: 6),
                if (_loadingTools && _tools == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Читаю MCP, агенты и плагины…',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.onSurface.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (_tools?.error != null)
                  Text(
                    _tools!.error!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Colors.redAccent,
                    ),
                  )
                else ...[
                  if ((_tools?.mcpServers ?? const []).isEmpty)
                    Text(
                      'MCP-серверы не настроены (добавьте через `agy mcp add` в терминале).',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurface.withValues(alpha: 0.6),
                      ),
                    )
                  else
                    for (final srv in _tools!.mcpServers)
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          srv.name,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          srv.detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11),
                        ),
                        value: srv.enabled,
                        onChanged: _busyMcp == srv.name
                            ? null
                            : (v) => _toggleMcp(srv, v),
                      ),
                  if ((_tools?.agents ?? const []).isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Агенты: ${_tools!.agents.join(', ')}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                  if ((_tools?.plugins ?? const []).isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Плагины: ${_tools!.plugins.join(', ')}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ],
              ],
              if (kind != AgentKind.antigravity &&
                  kind != AgentKind.native) ...[
                const SizedBox(height: 12),
                Text(
                  'MCP, СКИЛЛЫ, АГЕНТЫ И ПЛАГИНЫ (${kind.command.toUpperCase()})',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: scheme.onSurface.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(height: 6),
                if (_loadingTools && _tools == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Читаю MCP, скиллы, плагины и статус входа…',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.onSurface.withValues(alpha: 0.65),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (_tools?.error != null)
                  Text(
                    _tools!.error!,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Colors.redAccent,
                    ),
                  )
                else ...[
                  if ((_tools?.authSummary ?? '').isNotEmpty) ...[
                    Text(
                      'Статус входа: ${_tools!.authSummary.replaceAll('\n', ' · ')}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface.withValues(alpha: 0.78),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  Text(
                    (_tools?.mcpServers ?? const []).isEmpty
                        ? 'MCP-серверы: нет'
                        : 'MCP-серверы (${_tools!.mcpServers.length}): ${_tools!.mcpServers.map((s) => s.name).join(', ')}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: scheme.onSurface.withValues(alpha: 0.72),
                    ),
                  ),
                  if ((_tools?.skills ?? const []).isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Скиллы (${_tools!.skills.length}): ${_tools!.skills.join(', ')}',
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurface.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                  if ((_tools?.agents ?? const []).isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Агенты (${_tools!.agents.length}): ${_tools!.agents.join(', ')}',
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurface.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                  if ((_tools?.plugins ?? const []).isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Плагины / расширения (${_tools!.plugins.length}): ${_tools!.plugins.join(', ')}',
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurface.withValues(alpha: 0.72),
                      ),
                    ),
                  ],
                  if ((_tools?.rawSummary ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: scheme.onSurface.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 140),
                        child: SingleChildScrollView(
                          child: SelectableText(
                            _tools!.rawSummary.trim(),
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
              const SizedBox(height: 14),
              Text(
                'ДОПОЛНИТЕЛЬНЫЕ АРГУМЕНТЫ CLI',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: scheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _extraArgsCtrl,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontFamily: 'monospace',
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: kind == AgentKind.deepseekHarness
                            ? 'Напр.: --patch ~/.dsh/patch.yml'
                            : 'Напр.: --add-dir /root/shared',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 9,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      notifier.updateCliAgentConfig(
                        kind,
                        cfg.copyWith(extraArgs: _extraArgsCtrl.text.trim()),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Аргументы сохранены'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    child: const Text('Сохр.'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      _openCliInTerminal(ref, kind);
                      Navigator.pop(context);
                    },
                    icon: const Icon(LucideIcons.terminal, size: 14),
                    label: Text('Открыть ${kind.command} в терминале'),
                  ),
                  if (kind == AgentKind.antigravity)
                    OutlinedButton.icon(
                      onPressed: () {
                        _openCliInTerminal(ref, kind, 'agy update');
                        Navigator.pop(context);
                      },
                      icon: const Icon(LucideIcons.refresh_cw, size: 14),
                      label: const Text('Обновить agy'),
                    ),
                  if (kind == AgentKind.deepseekHarness)
                    OutlinedButton.icon(
                      onPressed: () {
                        _openCliInTerminal(
                          ref,
                          kind,
                          'cat ~/.dsh/settings.yaml 2>/dev/null || ls -la ~/.dsh',
                        );
                        Navigator.pop(context);
                      },
                      icon: const Icon(LucideIcons.settings_2, size: 14),
                      label: const Text('Открыть settings.yaml'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showCliProviderPickerSheet({
  required BuildContext context,
  required WidgetRef ref,
  required AgentKind kind,
  required Color accentColor,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final notifier = ref.read(roxumChatProvider.notifier);
  final connections = AiConnection.allFromSettings(ref.read(settingsProvider));
  final currentCfg = notifier.cliConfigFor(kind);
  final currentId = currentCfg.providerConnectionId;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: scheme.surfaceContainerHigh,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      final height = MediaQuery.sizeOf(ctx).height;
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: height * 0.72),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.onSurface.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Icon(LucideIcons.key_round, size: 18, color: accentColor),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Провайдер для ${kind.title}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Подключённые провайдеры чата передаются в CLI через env-переменные',
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 6),
                children: [
                  ListTile(
                    dense: true,
                    selected: currentId.isEmpty,
                    selectedTileColor: accentColor.withValues(alpha: 0.08),
                    leading: Icon(
                      LucideIcons.user,
                      size: 16,
                      color: kind.brandColor,
                    ),
                    title: const Text(
                      'Подписка / вход самого CLI',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Не подменять ключи — использовать аккаунт ${kind.command}',
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                    trailing: currentId.isEmpty
                        ? Icon(
                            LucideIcons.circle_check,
                            size: 18,
                            color: accentColor,
                          )
                        : null,
                    onTap: () {
                      notifier.updateCliAgentConfig(
                        kind,
                        currentCfg.copyWith(providerConnectionId: ''),
                      );
                      Navigator.pop(ctx);
                    },
                  ),
                  if (connections.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Пока нет подключённых провайдеров. Добавьте API-ключ в настройках ИИ — он автоматически появится здесь.',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurface.withValues(alpha: 0.65),
                        ),
                      ),
                    )
                  else
                    for (final conn in connections)
                      ListTile(
                        dense: true,
                        selected: currentId == conn.id,
                        selectedTileColor: accentColor.withValues(alpha: 0.08),
                        leading: Icon(
                          LucideIcons.key_round,
                          size: 16,
                          color: scheme.onSurface.withValues(alpha: 0.72),
                        ),
                        title: Text(
                          conn.name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${conn.kindLabel} · ${conn.maskedApiKey}${conn.models.isNotEmpty ? ' · ${conn.models.length} мод.' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                        trailing: currentId == conn.id
                            ? Icon(
                                LucideIcons.circle_check,
                                size: 18,
                                color: accentColor,
                              )
                            : null,
                        onTap: () {
                          final rawFirst = conn.models.isNotEmpty
                              ? conn.models.first.trim()
                              : '';
                          final firstModel = kind == AgentKind.opencode
                              ? CliAgentCommandBuilder.qualifyOpencodeModel(
                                  rawFirst,
                                  conn,
                                )
                              : rawFirst;
                          final nextModel =
                              currentCfg.model.trim().isEmpty &&
                                  firstModel.isNotEmpty
                              ? firstModel
                              : currentCfg.model;
                          notifier.updateCliAgentConfig(
                            kind,
                            currentCfg.copyWith(
                              providerConnectionId: conn.id,
                              model: nextModel,
                            ),
                          );
                          if (CliAgentCommandBuilder.supportsModelDiscovery(
                            kind,
                          )) {
                            unawaited(notifier.refreshCliModels(kind));
                          }
                          if (CliAgentCommandBuilder.isOpenRouterConnection(
                            conn,
                          )) {
                            unawaited(notifier.refreshOpenRouterLimits());
                          }
                          Navigator.pop(ctx);
                        },
                      ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

Future<void> showAgyAccountSheet({
  required BuildContext context,
  required WidgetRef ref,
  required Color accentColor,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => _AgyAccountSheetBody(accentColor: accentColor),
  );
}

class _AgyAccountSheetBody extends ConsumerStatefulWidget {
  final Color accentColor;

  const _AgyAccountSheetBody({required this.accentColor});

  @override
  ConsumerState<_AgyAccountSheetBody> createState() =>
      _AgyAccountSheetBodyState();
}

class _AgyAccountSheetBodyState extends ConsumerState<_AgyAccountSheetBody> {
  final TextEditingController _codeCtrl = TextEditingController();
  StreamingCommand? _loginHandle;
  bool _startingLogin = false;
  bool _sendingCode = false;
  bool _loggingOut = false;
  String? _authUrl;
  String? _loginResult;
  bool _loginSuccess = false;
  final List<String> _logLines = [];
  final StringBuffer _urlScanBuf = StringBuffer();

  @override
  void initState() {
    super.initState();
    unawaited(ref.read(roxumChatProvider.notifier).refreshAgyAccount());
  }

  @override
  void dispose() {
    _loginHandle?.cancel();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _startLoginFlow({required bool logoutFirst}) async {
    if (_startingLogin || _loginHandle != null) return;
    final notifier = ref.read(roxumChatProvider.notifier);
    setState(() {
      _startingLogin = true;
      _authUrl = null;
      _loginResult = null;
      _loginSuccess = false;
      _logLines.clear();
      _urlScanBuf.clear();
      _codeCtrl.clear();
    });
    try {
      if (logoutFirst) {
        final msg = await notifier.logoutAgyAccount();
        if (!mounted) return;
        if (msg.isNotEmpty) {
          setState(() => _logLines.add(msg));
        }
      }
      final handle = notifier.startAgyLoginNoBrowser(
        onLine: (line, {bool isError = false, bool replace = false}) {
          final clean = CliAgentCommandBuilder.stripAnsi(line).trim();
          if (clean.isEmpty || clean.startsWith('ERROR: logging before')) {
            return;
          }
          if (!mounted) return;
          setState(() {
            _urlScanBuf.writeln(clean);
            final extracted = AgyAccountInfo.extractAuthUrl(
              _urlScanBuf.toString(),
            );
            final isUrlLine =
                clean.startsWith('https://') &&
                (clean.contains('accounts.google.com') ||
                    clean.contains('oauth'));
            _authUrl ??= extracted;
            // Do not repeat the long OAuth URL inside the diagnostic log box.
            if (isUrlLine && _authUrl != null) return;
            if (replace && _logLines.isNotEmpty) {
              _logLines[_logLines.length - 1] = clean;
            } else {
              _logLines.add(clean);
              if (_logLines.length > 40) _logLines.removeAt(0);
            }
          });
        },
      );
      setState(() {
        _loginHandle = handle;
        _startingLogin = false;
      });
      final code = await handle.exitCode;
      if (!mounted) return;
      final unsupportedLogin = _logLines.any(
        (l) => l.toLowerCase().contains('unexpected argument "login"'),
      );
      final ok = code == 0 && !unsupportedLogin;
      final lastErrLine = _logLines.lastWhere(
        (l) =>
            !l.startsWith('https://') &&
            !l.toLowerCase().startsWith('paste the authorization code') &&
            !l.toLowerCase().startsWith('open this url') &&
            !l.toLowerCase().startsWith('signed out of'),
        orElse: () => '',
      );
      setState(() {
        _loginHandle = null;
        _sendingCode = false;
        _loginSuccess = ok;
        _loginResult = ok
            ? 'Вход выполнен успешно! Обновляю аккаунт и квоту…'
            : (unsupportedLogin
                  ? 'Ваша версия agy (или обёртка) не поддерживает `agy login --no-browser`. Обновите официальный CLI (antigravity.google/cli/install.sh) или запустите `agy` без аргументов в терминале.'
                  : (code == 130
                        ? 'Вход отменён.'
                        : (lastErrLine.isNotEmpty
                              ? 'Ошибка (код $code): $lastErrLine'
                              : 'Процесс входа завершился с кодом $code.')));
      });
      if (ok) {
        await Future.wait([
          notifier.refreshAgyAccount(),
          notifier.refreshAgyQuota(force: true),
          notifier.refreshCliModels(AgentKind.antigravity),
        ]);
      } else {
        unawaited(notifier.refreshAgyAccount());
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _startingLogin = false;
        _loginHandle = null;
        _loginSuccess = false;
        _loginResult = 'Ошибка запуска входа: $e';
      });
    }
  }

  Future<void> _submitCode() async {
    final handle = _loginHandle;
    final code = _codeCtrl.text.trim();
    if (handle == null || code.isEmpty || _sendingCode) return;
    setState(() => _sendingCode = true);
    final sent = await handle.writeStdin(code, closeAfter: false);
    if (!mounted) return;
    setState(() {
      _sendingCode = false;
      if (sent) {
        _logLines.add('Код отправлен, проверяю авторизацию…');
      } else {
        _loginResult = 'Не удалось отправить код в процесс agy.';
      }
    });
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
    setState(() {
      _loggingOut = true;
      _loginResult = null;
      _loginSuccess = false;
    });
    try {
      await _loginHandle?.cancel();
      _loginHandle = null;
      final msg = await ref.read(roxumChatProvider.notifier).logoutAgyAccount();
      if (!mounted) return;
      setState(() {
        _authUrl = null;
        _loginResult = msg.isNotEmpty ? msg : 'Выход из аккаунта выполнен.';
      });
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  Future<void> _openAuthUrl() async {
    final raw = _authUrl;
    if (raw == null || raw.isEmpty) return;
    final uri = Uri.tryParse(raw);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Не удалось открыть браузер — скопируйте ссылку вручную',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final st = ref.watch(roxumChatProvider);
    final notifier = ref.read(roxumChatProvider.notifier);
    final acc = st.agyAccount;
    final signedIn = acc?.signedIn == true;
    final loginActive = _loginHandle != null;
    final statusColor = signedIn
        ? const Color(0xFF22C55E)
        : const Color(0xFFF59E0B);
    final height = MediaQuery.sizeOf(context).height;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: height * 0.85),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.onSurface.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      signedIn ? LucideIcons.user : LucideIcons.key_round,
                      size: 18,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Аккаунт Antigravity CLI',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          st.isLoadingAgyAccount
                              ? 'Проверяю agy login --status…'
                              : (signedIn
                                    ? 'Вход выполнен'
                                    : 'Вход не выполнен'),
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Проверить статус',
                    onPressed: st.isLoadingAgyAccount
                        ? null
                        : () => notifier.refreshAgyAccount(),
                    icon: st.isLoadingAgyAccount
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(LucideIcons.refresh_cw, size: 16),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      signedIn ? acc!.email : 'Нет активного аккаунта',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: signedIn ? statusColor : scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      signedIn
                          ? (acc!.method.isNotEmpty
                                ? acc.method
                                : 'Google OAuth')
                          : (acc?.rawStatus ??
                                'Войдите через ссылку и код подтверждения.'),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurface.withValues(alpha: 0.68),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: (_startingLogin || loginActive || _loggingOut)
                        ? null
                        : () => _startLoginFlow(logoutFirst: signedIn),
                    icon: const Icon(LucideIcons.key_round, size: 14),
                    label: Text(
                      signedIn
                          ? 'Сменить аккаунт (по коду)'
                          : 'Войти по ссылке и коду',
                    ),
                  ),
                  if (signedIn)
                    OutlinedButton.icon(
                      onPressed: (_loggingOut || _startingLogin)
                          ? null
                          : _logout,
                      icon: const Icon(LucideIcons.log_out, size: 14),
                      label: const Text('Выйти'),
                    ),
                  if (loginActive)
                    OutlinedButton(
                      onPressed: () {
                        _loginHandle?.cancel();
                        setState(() {
                          _loginHandle = null;
                          _loginResult = 'Вход отменён.';
                        });
                      },
                      child: const Text('Отменить вход'),
                    ),
                ],
              ),
              if (_startingLogin || loginActive) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.onSurface.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: widget.accentColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_authUrl == null) ...[
                        Row(
                          children: [
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Получаю ссылку для входа (agy login --no-browser)…',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: scheme.onSurface.withValues(alpha: 0.72),
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        const Text(
                          '1. Перейдите по ссылке и подтвердите вход:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          _authUrl!,
                          maxLines: 3,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontFamily: 'monospace',
                            color: widget.accentColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            FilledButton.tonalIcon(
                              onPressed: _openAuthUrl,
                              icon: const Icon(
                                LucideIcons.external_link,
                                size: 14,
                              ),
                              label: const Text('Открыть ссылку'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: _authUrl!),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Ссылка скопирована'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                              icon: const Icon(LucideIcons.copy, size: 14),
                              label: const Text('Копировать'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      const Text(
                        '2. Вставьте код подтверждения из браузера:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _codeCtrl,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _submitCode(),
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontFamily: 'monospace',
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: 'Код авторизации',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 9,
                                ),
                                suffixIcon: IconButton(
                                  tooltip: 'Вставить из буфера',
                                  onPressed: () async {
                                    final clip = await Clipboard.getData(
                                      Clipboard.kTextPlain,
                                    );
                                    if (clip?.text != null && mounted) {
                                      _codeCtrl.text = clip!.text!.trim();
                                    }
                                  },
                                  icon: const Icon(
                                    LucideIcons.clipboard_paste,
                                    size: 16,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton(
                            onPressed: (!loginActive || _sendingCode)
                                ? null
                                : _submitCode,
                            child: _sendingCode
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Войти'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              if (_loginResult != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color:
                        (_loginSuccess
                                ? const Color(0xFF22C55E)
                                : const Color(0xFFF59E0B))
                            .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _loginResult!,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: _loginSuccess
                          ? const Color(0xFF22C55E)
                          : const Color(0xFFF59E0B),
                    ),
                  ),
                ),
              ],
              if (_logLines.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: scheme.onSurface.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 160),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        _logLines.join('\n'),
                        style: const TextStyle(
                          fontSize: 10,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  _openCliInTerminal(
                    ref,
                    AgentKind.antigravity,
                    'agy login --no-browser',
                  );
                  Navigator.pop(context);
                },
                icon: const Icon(LucideIcons.terminal, size: 14),
                label: const Text('Открыть agy login в терминале'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
