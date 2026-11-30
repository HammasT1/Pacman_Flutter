import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Sound and vibration choices, saved on this device.
class GameSettings extends ChangeNotifier {
  bool music = true;
  bool effects = true;
  bool vibration = true;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      music = prefs.getBool('settings_music') ?? true;
      effects = prefs.getBool('settings_effects') ?? true;
      vibration = prefs.getBool('settings_vibration') ?? true;
    } catch (error) {
      debugPrint('Settings could not be loaded: $error');
    }
    notifyListeners();
  }

  /// Applies the changes right away, then saves them.
  Future<void> update({bool? music, bool? effects, bool? vibration}) async {
    this.music = music ?? this.music;
    this.effects = effects ?? this.effects;
    this.vibration = vibration ?? this.vibration;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.setBool('settings_music', this.music),
        prefs.setBool('settings_effects', this.effects),
        prefs.setBool('settings_vibration', this.vibration),
      ]);
    } catch (error) {
      debugPrint('Settings could not be saved: $error');
    }
  }
}

class SettingsScreen extends StatelessWidget {
  final GameSettings settings;

  const SettingsScreen({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.black,
        centerTitle: true,
        title: const Text(
          'SETTINGS',
          style: TextStyle(color: Colors.yellow, fontWeight: FontWeight.bold, letterSpacing: 4),
        ),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: settings,
          builder: (context, _) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _option(Icons.music_note, 'Music', settings.music, (on) => settings.update(music: on)),
              _option(Icons.volume_up, 'Sound effects', settings.effects, (on) => settings.update(effects: on)),
              _option(Icons.vibration, 'Vibration', settings.vibration, (on) => settings.update(vibration: on)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _option(IconData icon, String title, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile(
      secondary: Icon(icon, color: Colors.blueAccent),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      activeThumbColor: Colors.yellow,
      value: value,
      onChanged: onChanged,
    );
  }
}
