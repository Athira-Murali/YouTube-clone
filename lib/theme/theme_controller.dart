import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController() : super(ThemeMode.system);
  static const _keyThemeMode = 'app_theme_mode';

  Future<void> loadSavedThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyThemeMode);
    setThemeMode(_themeModeFromString(raw), persist: false);
  }

  Future<void> setThemeMode(ThemeMode mode, {bool persist = true}) async {
    if (value == mode) return;
    value = mode;
    if (!persist) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThemeMode, mode.name);
  }

  ThemeMode _themeModeFromString(String? raw) {
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }
}
