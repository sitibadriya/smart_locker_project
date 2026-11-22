import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the user's appearance preference locally; it never writes to Firebase.
class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final ThemeController instance = ThemeController._();

  static const _key = 'smart_locker_theme_mode';
  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    _mode = switch (saved) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    _mode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    });
  }
}

class ThemeModeButton extends StatelessWidget {
  const ThemeModeButton({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final mode = ThemeController.instance.mode;
    final label = switch (mode) {
      ThemeMode.light => 'Terang',
      ThemeMode.dark => 'Gelap',
      ThemeMode.system => 'Ikuti perangkat',
    };
    return PopupMenuButton<ThemeMode>(
      tooltip: 'Pengaturan tema',
      initialValue: mode,
      onSelected: ThemeController.instance.setMode,
      itemBuilder: (context) => const [
        PopupMenuItem(value: ThemeMode.light, child: ListTile(
          dense: true, leading: Icon(Icons.light_mode_outlined), title: Text('Terang'))),
        PopupMenuItem(value: ThemeMode.dark, child: ListTile(
          dense: true, leading: Icon(Icons.dark_mode_outlined), title: Text('Gelap'))),
        PopupMenuItem(value: ThemeMode.system, child: ListTile(
          dense: true, leading: Icon(Icons.settings_brightness_outlined), title: Text('Ikuti perangkat'))),
      ],
      child: compact
          ? const Icon(Icons.contrast_rounded)
          : Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.contrast_rounded, size: 19),
              const SizedBox(width: 8),
              Text(label),
              const Icon(Icons.arrow_drop_down),
            ]),
    );
  }
}
