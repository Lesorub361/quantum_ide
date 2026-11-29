import 'dart:async';

import 'package:flutter/widgets.dart';

/// Отдаёт два значения высоты экранной клавиатуры:
///
/// * `raw` — актуальное значение на каждом кадре анимации (дёшево использовать
///   для позиционирования оверлеев и панелей);
/// * `settled` — значение, которое меняется один раз, когда анимация
///   клавиатуры закончилась (нет изменений [settleDelay]).
///
/// Тяжёлые виджеты (редактор кода на тысячи строк) должны использовать
/// `settled`: вместо ~16 полных layout-проходов за анимацию клавиатуры будет один.
class SettledKeyboardInset extends StatefulWidget {
  const SettledKeyboardInset({
    super.key,
    required this.builder,
    this.settleDelay = const Duration(milliseconds: 90),
  });

  final Widget Function(BuildContext context, double raw, double settled)
      builder;
  final Duration settleDelay;

  @override
  State<SettledKeyboardInset> createState() => _SettledKeyboardInsetState();
}

class _SettledKeyboardInsetState extends State<SettledKeyboardInset> {
  double? _settled;
  double _latestRaw = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final raw = MediaQuery.viewInsetsOf(context).bottom;
    _latestRaw = raw;
    _settled ??= raw;
    if (raw == _settled) {
      _timer?.cancel();
      _timer = null;
    } else {
      _timer?.cancel();
      _timer = Timer(widget.settleDelay, () {
        if (!mounted) return;
        setState(() => _settled = _latestRaw);
      });
    }
    return widget.builder(context, raw, _settled!);
  }
}
