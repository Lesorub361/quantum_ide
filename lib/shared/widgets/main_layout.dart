import 'package:flutter/material.dart';
import 'package:quantum_ide/features/mcp/data/mcp_permission_service.dart';

class MainLayout extends StatefulWidget {
  final Widget child;

  const MainLayout({super.key, required this.child});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  late final McpPermissionPrompter _prompter;

  @override
  void initState() {
    super.initState();
    _prompter = (request) async {
      if (!mounted) return McpPermissionDecision.deny;
      return showMcpToolPermissionDialog(context, request);
    };
    McpPermissionBridge.uiPrompter = _prompter;
  }

  @override
  void dispose() {
    if (McpPermissionBridge.uiPrompter == _prompter) {
      McpPermissionBridge.uiPrompter = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: widget.child,
    );
  }
}
