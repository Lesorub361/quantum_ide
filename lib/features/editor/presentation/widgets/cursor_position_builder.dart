import 'package:code_forge/code_forge.dart';
import 'package:flutter/widgets.dart';
import 'package:quantum_ide/features/editor/utils/forge_controller_ext.dart';

/// Перестраивается только при смене позиции курсора (строка:столбец),
/// а не на каждое уведомление контроллера.
class CursorPositionBuilder extends StatefulWidget {
  const CursorPositionBuilder({
    super.key,
    required this.controller,
    required this.builder,
  });

  final CodeForgeController controller;
  final Widget Function(BuildContext context, CursorPosition position) builder;

  @override
  State<CursorPositionBuilder> createState() => _CursorPositionBuilderState();
}

class _CursorPositionBuilderState extends State<CursorPositionBuilder> {
  late CursorPosition _position;

  @override
  void initState() {
    super.initState();
    _position = widget.controller.cursorPosition;
    widget.controller.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(CursorPositionBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChanged);
      widget.controller.addListener(_onChanged);
      _position = widget.controller.cursorPosition;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    super.dispose();
  }

  void _onChanged() {
    if (!mounted) return;
    final next = widget.controller.cursorPosition;
    if (next != _position) setState(() => _position = next);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _position);
}
