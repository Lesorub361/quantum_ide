import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:quantum_ide/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum KeyboardSwitchType {
  off('Off', 'Silent'),
  cherryBlue('Cherry MX Blue', 'Crisp click and tactile snap'),
  holyPanda('Holy Panda / Brown', 'Deep tactile thock'),
  linearRed('Linear Red / Topre', 'Soft and quiet keystroke');

  final String title;
  final String description;
  const KeyboardSwitchType(this.title, this.description);

  String localizedTitle(AppLocalizations l10n) =>
      this == off ? l10n.keyboardSwitchOffTitle : title;

  String localizedDescription(AppLocalizations l10n) => switch (this) {
    off => l10n.keyboardSwitchOffDesc,
    cherryBlue => l10n.keyboardSwitchCherryDesc,
    holyPanda => l10n.keyboardSwitchPandaDesc,
    linearRed => l10n.keyboardSwitchLinearDesc,
  };
}

class KeyboardSoundService {
  static const _prefKeySwitch = 'quantum_keyboard_switch';
  static const _prefKeyHaptic = 'quantum_keyboard_haptic';

  static KeyboardSwitchType _currentSwitch = KeyboardSwitchType.cherryBlue;
  static bool _hapticEnabled = true;
  static bool _initialized = false;

  static KeyboardSwitchType get currentSwitch => _currentSwitch;
  static bool get hapticEnabled => _hapticEnabled;

  static Future<void> init() async {
    if (_initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedSwitch = prefs.getString(_prefKeySwitch);
      if (savedSwitch != null) {
        _currentSwitch = KeyboardSwitchType.values.firstWhere(
          (e) => e.name == savedSwitch,
          orElse: () => KeyboardSwitchType.cherryBlue,
        );
      }
      _hapticEnabled = prefs.getBool(_prefKeyHaptic) ?? true;
      _initialized = true;
    } catch (_) {}
  }

  static Future<void> setSwitch(KeyboardSwitchType type) async {
    _currentSwitch = type;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKeySwitch, type.name);
  }

  static Future<void> setHaptic(bool enabled) async {
    _hapticEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKeyHaptic, enabled);
  }

  /// Zero-overhead native tactile & system click feedback (no external audioplayers runtime).
  static void playClick() {
    if (_hapticEnabled) {
      try {
        switch (_currentSwitch) {
          case KeyboardSwitchType.cherryBlue:
            HapticFeedback.selectionClick();
            break;
          case KeyboardSwitchType.holyPanda:
            HapticFeedback.lightImpact();
            break;
          case KeyboardSwitchType.linearRed:
            HapticFeedback.selectionClick();
            break;
          case KeyboardSwitchType.off:
            HapticFeedback.selectionClick();
            break;
        }
      } catch (_) {}
    }

    if (_currentSwitch == KeyboardSwitchType.off) return;
    try {
      SystemSound.play(SystemSoundType.click);
    } catch (_) {}
  }

  static Future<void> showSwitchSelectorDialog(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (ctx) {
        final l10n = AppLocalizations.of(ctx)!;
        return StatefulBuilder(
          builder: (dialogCtx, setState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF131722),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.amberAccent.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(LucideIcons.keyboard, color: Colors.amberAccent, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.keyboardSoundAndHaptic,
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SwitchListTile(
                      title: Text(l10n.keyboardHapticTitle, style: const TextStyle(color: Colors.white, fontSize: 14)),
                      subtitle: Text(l10n.keyboardHapticSubtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                      value: _hapticEnabled,
                      activeThumbColor: Colors.amberAccent,
                      onChanged: (val) {
                        setState(() => setHaptic(val));
                        HapticFeedback.lightImpact();
                      },
                    ),
                    const Divider(color: Colors.white10),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          l10n.keyboardSwitchProfileHeader,
                          style: const TextStyle(color: Colors.white38, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    ...KeyboardSwitchType.values.map((sw) {
                      final isSelected = sw == _currentSwitch;
                      return ListTile(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        tileColor: isSelected ? Colors.amberAccent.withValues(alpha: 0.12) : null,
                        leading: Icon(
                          sw == KeyboardSwitchType.off ? LucideIcons.volume_x : LucideIcons.volume_2,
                          color: isSelected ? Colors.amberAccent : Colors.white38,
                          size: 20,
                        ),
                        title: Text(
                          sw.localizedTitle(l10n),
                          style: TextStyle(
                            color: isSelected ? Colors.amberAccent : Colors.white,
                            fontSize: 14,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          sw.localizedDescription(l10n),
                          style: const TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                        trailing: isSelected ? const Icon(LucideIcons.check, color: Colors.amberAccent, size: 18) : null,
                        onTap: () {
                          setState(() => setSwitch(sw));
                          playClick();
                        },
                      );
                    }),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(l10n.keyboardDone, style: const TextStyle(color: Colors.amberAccent)),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
