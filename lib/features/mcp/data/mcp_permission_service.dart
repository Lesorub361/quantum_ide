import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/core/storage/prefs_provider.dart';

/// User decision returned by the MCP tool-call permission guard.
/// Modeled on Edge Gallery's `McpToolCallPermissionDialog.kt`.
enum McpPermissionDecision {
  allowOnce,
  alwaysAllowTool,
  alwaysAllowServer,
  deny,
}

class McpToolCallRequestInfo {
  const McpToolCallRequestInfo({
    required this.serverId,
    required this.serverName,
    required this.serverUrl,
    required this.toolName,
    required this.arguments,
  });

  final String serverId;
  final String serverName;
  final String serverUrl;
  final String toolName;
  final Map<String, dynamic> arguments;

  String get toolKey => '$serverId::$toolName';
}

class McpPermissionState {
  const McpPermissionState({
    this.requireApproval = false,
    this.allowedTools = const {},
    this.allowedServers = const {},
  });

  /// When true, external MCP tool calls require explicit user approval
  /// unless the server or tool is in the allowlist.
  final bool requireApproval;
  final Set<String> allowedTools;
  final Set<String> allowedServers;

  bool isAutoAllowed(String serverId, String toolName) {
    if (!requireApproval) return true;
    return allowedServers.contains(serverId) ||
        allowedTools.contains('$serverId::$toolName');
  }

  McpPermissionState copyWith({
    bool? requireApproval,
    Set<String>? allowedTools,
    Set<String>? allowedServers,
  }) =>
      McpPermissionState(
        requireApproval: requireApproval ?? this.requireApproval,
        allowedTools: allowedTools ?? this.allowedTools,
        allowedServers: allowedServers ?? this.allowedServers,
      );
}

final mcpPermissionProvider =
    NotifierProvider<McpPermissionNotifier, McpPermissionState>(
  McpPermissionNotifier.new,
);

/// Global navigator/overlay context callback registered by the active UI shell
/// so [McpConnectionManager] can present [showMcpToolPermissionDialog] cleanly
/// without coupling data services to `BuildContext`.
typedef McpPermissionPrompter = Future<McpPermissionDecision> Function(
  McpToolCallRequestInfo request,
);

class McpPermissionBridge {
  McpPermissionBridge._();
  static McpPermissionPrompter? uiPrompter;
}

class McpPermissionNotifier extends Notifier<McpPermissionState> {
  static const _prefsKey = 'quantum_mcp_permissions_v1';

  @override
  McpPermissionState build() {
    try {
      final raw = ref.watch(sharedPreferencesProvider).getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        return McpPermissionState(
          requireApproval: decoded['requireApproval'] as bool? ?? false,
          allowedTools: (decoded['allowedTools'] as List?)
                  ?.map((e) => e.toString())
                  .toSet() ??
              const {},
          allowedServers: (decoded['allowedServers'] as List?)
                  ?.map((e) => e.toString())
                  .toSet() ??
              const {},
        );
      }
    } catch (_) {}
    return const McpPermissionState();
  }

  Future<void> setRequireApproval(bool value) async {
    state = state.copyWith(requireApproval: value);
    await _persist();
  }

  Future<void> allowToolAlways(String serverId, String toolName) async {
    final next = Set<String>.from(state.allowedTools)
      ..add('$serverId::$toolName');
    state = state.copyWith(allowedTools: next);
    await _persist();
  }

  Future<void> allowServerAlways(String serverId) async {
    final next = Set<String>.from(state.allowedServers)..add(serverId);
    state = state.copyWith(allowedServers: next);
    await _persist();
  }

  Future<void> clearAllowlist() async {
    state = state.copyWith(allowedTools: const {}, allowedServers: const {});
    await _persist();
  }

  Future<bool> checkOrPrompt(McpToolCallRequestInfo request) async {
    if (state.isAutoAllowed(request.serverId, request.toolName)) {
      return true;
    }
    final prompter = McpPermissionBridge.uiPrompter;
    if (prompter == null) {
      // No interactive UI available — fail closed when user explicitly enabled approval.
      return false;
    }
    final decision = await prompter(request);
    switch (decision) {
      case McpPermissionDecision.allowOnce:
        return true;
      case McpPermissionDecision.alwaysAllowTool:
        await allowToolAlways(request.serverId, request.toolName);
        return true;
      case McpPermissionDecision.alwaysAllowServer:
        await allowServerAlways(request.serverId);
        return true;
      case McpPermissionDecision.deny:
        return false;
    }
  }

  Future<void> _persist() async {
    try {
      await ref.read(sharedPreferencesProvider).setString(
            _prefsKey,
            jsonEncode({
              'requireApproval': state.requireApproval,
              'allowedTools': state.allowedTools.toList(),
              'allowedServers': state.allowedServers.toList(),
            }),
          );
    } catch (_) {}
  }
}

/// Shows a crisp Material 3 confirmation dialog displaying the server URL,
/// tool name, and formatted JSON payload before running an MCP tool call.
Future<McpPermissionDecision> showMcpToolPermissionDialog(
  BuildContext context,
  McpToolCallRequestInfo request,
) async {
  String formattedArgs;
  try {
    formattedArgs =
        const JsonEncoder.withIndent('  ').convert(request.arguments);
  } catch (_) {
    formattedArgs = request.arguments.toString();
  }
  final scheme = Theme.of(context).colorScheme;
  final result = await showDialog<McpPermissionDecision>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: const Text(
        'Разрешить вызов MCP?',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Сервер: ${request.serverName}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            Text(
              request.serverUrl,
              style: TextStyle(
                fontSize: 11,
                fontFamily: 'JetBrainsMono',
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Инструмент: ${request.toolName}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: SelectableText(
                formattedArgs,
                style: const TextStyle(
                  fontSize: 11,
                  fontFamily: 'JetBrainsMono',
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(McpPermissionDecision.deny),
          child: const Text('Отклонить'),
        ),
        TextButton(
          onPressed: () =>
              Navigator.of(ctx).pop(McpPermissionDecision.alwaysAllowTool),
          child: const Text('Всегда (инструмент)'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(ctx).pop(McpPermissionDecision.allowOnce),
          child: const Text('Разрешить'),
        ),
      ],
    ),
  );
  return result ?? McpPermissionDecision.deny;
}
