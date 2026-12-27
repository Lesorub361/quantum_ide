import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:quantum_ide/core/services/adb_device_service.dart';
import 'package:quantum_ide/features/ai_assistant/roxum/roxum_chat_notifier.dart';

class DeviceHubPanel extends ConsumerStatefulWidget {
  const DeviceHubPanel({super.key});

  @override
  ConsumerState<DeviceHubPanel> createState() => _DeviceHubPanelState();
}

class _DeviceHubPanelState extends ConsumerState<DeviceHubPanel> {
  bool _busy = false;
  String _status = '';
  String _output = '';
  Uint8List? _lastShot;

  Future<void> _captureScreen() async {
    setState(() {
      _busy = true;
      _status = 'Снимаю скриншот…';
    });
    try {
      final bytes = await ref
          .read(adbDeviceServiceProvider.notifier)
          .captureScreenFrame();
      if (!mounted) return;
      setState(() {
        _lastShot = bytes;
        _status = bytes != null
            ? 'Скриншот получен (${(bytes.length / 1024).round()} КБ)'
            : 'Не удалось снять экран (проверьте Shizuku или ADB)';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = 'Ошибка: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _runShell(String label, String cmd) async {
    setState(() {
      _busy = true;
      _status = '$label…';
    });
    try {
      final res = await ref
          .read(adbDeviceServiceProvider.notifier)
          .runTargetShell(cmd);
      if (!mounted) return;
      setState(() {
        _status = '${res.ok ? 'OK' : 'Ошибка'} · ${res.method}';
        _output = res.output.trim().isEmpty ? '(пусто)' : res.output.trim();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = 'Ошибка: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _sendPromptAndClose(String prompt) {
    ref.read(roxumChatProvider.notifier).sendPrompt(prompt);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Задача отправлена агенту в чат')),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final adb = ref.watch(adbDeviceServiceProvider);
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Устройство (Shizuku / ADB)'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(LucideIcons.cpu),
              title: Text(
                adb.hasConnectedDevice
                    ? 'Подключено: ${adb.selectedDevice?.id ?? "device"}'
                    : 'Локальный режим (Shizuku / Root / self)',
              ),
              subtitle: _status.isNotEmpty
                  ? Text(_status)
                  : const Text('Быстрые инструменты инспекции экрана и логов'),
            ),
          ),
          if (_busy) const LinearProgressIndicator(minHeight: 2),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _busy ? null : _captureScreen,
                icon: const Icon(LucideIcons.cpu, size: 15),
                label: const Text('Скриншот'),
              ),
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _sendPromptAndClose(
                        'Сделай скриншот экрана через captureDeviceScreen и опиши, что на нём происходит и есть ли UI-проблемы.',
                      ),
                icon: const Icon(LucideIcons.sparkles, size: 15),
                label: const Text('Скриншот → в чат'),
              ),
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _runShell(
                        'UI-дерево',
                        'uiautomator dump /sdcard/qide_ui.xml >/dev/null 2>&1 && '
                            'cat /sdcard/qide_ui.xml | tr ">" "\\n" | '
                            'grep -E "text=|content-desc=" | head -n 40',
                      ),
                icon: const Icon(LucideIcons.wrench, size: 15),
                label: const Text('Инспектор UI'),
              ),
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _runShell(
                        'Ошибки Logcat',
                        'logcat -d -t 250 | grep -iE "FATAL|Exception|ANR|AndroidRuntime|flutter" | tail -n 50',
                      ),
                icon: const Icon(LucideIcons.shield_alert, size: 15),
                label: const Text('Ошибки Logcat'),
              ),
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _runShell(
                        'Текущее окно',
                        'dumpsys window | grep -E "mCurrentFocus|mFocusedApp" | head -n 6',
                      ),
                icon: const Icon(LucideIcons.compass, size: 15),
                label: const Text('Активное окно'),
              ),
              OutlinedButton.icon(
                onPressed: _busy
                    ? null
                    : () => _sendPromptAndClose(
                        'Проверь logcat через crashAnalyze и inspectAppLogs, найди ошибки и предложи исправление.',
                      ),
                icon: const Icon(LucideIcons.zap, size: 15),
                label: const Text('Разобрать ошибки ИИ'),
              ),
            ],
          ),
          if (_lastShot != null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                constraints: const BoxConstraints(maxHeight: 360),
                color: Colors.black,
                child: InteractiveViewer(
                  maxScale: 4.0,
                  child: Image.memory(_lastShot!, fit: BoxFit.contain),
                ),
              ),
            ),
          ],
          if (_output.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: SelectableText(
                _output,
                style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
