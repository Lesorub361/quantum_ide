import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

/// Управляет текущей выбранной вкладкой левого бокового меню (проводник файлов, поиск, настройки и т.д.)
final drawerTabProvider = StateProvider<int>((ref) => 0);
