/// Permission model: modes + allow/deny patterns like `shell(flutter *)`.
library;

import 'tool.dart';

enum PermissionMode {
  /// Read-only tools run freely, everything else asks.
  ask,

  /// Reads and workspace edits run freely; exec/network ask.
  autoEdit,

  /// Everything runs except deny patterns.
  autonomous,
}

enum Decision { allow, allowAlways, deny }

sealed class PermissionCheck {
  const PermissionCheck();
}

class PermissionAllowed extends PermissionCheck {
  const PermissionAllowed();
}

class PermissionNeedsConfirmation extends PermissionCheck {
  const PermissionNeedsConfirmation();
}

class PermissionDenied extends PermissionCheck {
  const PermissionDenied(this.reason);
  final String reason;
}

class PermissionPolicy {
  PermissionPolicy({
    this.mode = PermissionMode.ask,
    List<String> allow = const [],
    List<String> deny = const [],
    Set<String> alwaysConfirm = const {},
  }) : _alwaysConfirm = {...alwaysConfirm},
       _allow = allow.map(_Pattern.parse).toList(),
       _deny = deny.map(_Pattern.parse).toList();

  PermissionMode mode;
  final List<_Pattern> _allow;
  final List<_Pattern> _deny;
  final Set<String> _alwaysConfirm;
  final _sessionApproved = <String>{};

  /// Remembers an "always allow" decision for the rest of the session.
  void approveForSession(String toolName) => _sessionApproved.add(toolName);

  PermissionCheck check(Tool tool, Map<String, Object?> args) {
    final name = tool.spec.name;
    final described = tool.describeCall(args);

    for (final p in _deny) {
      if (p.matches(name, described)) {
        return PermissionDenied('Blocked by deny rule "${p.source}".');
      }
    }
    if (_sessionApproved.contains(name)) return const PermissionAllowed();
    // Forced confirmation (e.g. third-party MCP tools) beats every mode.
    if (_alwaysConfirm.contains(name)) {
      return const PermissionNeedsConfirmation();
    }
    if (tool.risk == ToolRisk.read) return const PermissionAllowed();
    for (final p in _allow) {
      if (p.matches(name, described)) return const PermissionAllowed();
    }

    return switch (mode) {
      PermissionMode.autonomous => const PermissionAllowed(),
      PermissionMode.autoEdit =>
        tool.risk == ToolRisk.write
            ? const PermissionAllowed()
            : const PermissionNeedsConfirmation(),
      PermissionMode.ask => const PermissionNeedsConfirmation(),
    };
  }
}

class _Pattern {
  _Pattern(this.source, this.toolName, this.argRegex);

  final String source;
  final String toolName;
  final RegExp? argRegex;

  /// `name` matches every call of the tool; `name(glob)` matches calls whose
  /// description (e.g. the shell command) matches the glob.
  factory _Pattern.parse(String source) {
    final m = RegExp(r'^\s*([\w.\-]+)\s*(?:\((.*)\))?\s*$').firstMatch(source);
    if (m == null) return _Pattern(source, source.trim(), null);
    final glob = m.group(2);
    return _Pattern(
      source,
      m.group(1)!,
      glob == null
          ? null
          : RegExp(
              '^${glob.split('*').map(RegExp.escape).join('.*')}\$',
              dotAll: true,
            ),
    );
  }

  bool matches(String name, String described) {
    if (name != toolName) return false;
    final r = argRegex;
    return r == null || r.hasMatch(described.trim());
  }
}
