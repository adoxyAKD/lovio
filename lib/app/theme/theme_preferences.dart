import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemePreferences {
  static const String _keyPresetId = 'lovio_theme_preset_id';
  static const String _keyThemeMode = 'lovio_theme_mode';

  static String _normalizePresetId(String? id) {
    if (id == null || id == 'blush_default' || id == 'indigo_default') {
      return 'indigo_gradient_default';
    }
    return id;
  }

  static ThemeMode _parseThemeMode(String? modeStr) {
    switch (modeStr) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      case 'light':
      default:
        return ThemeMode.light;
    }
  }

  /// Loads both preset ID and theme mode in a single SharedPreferences pass.
  static Future<({String presetId, ThemeMode themeMode})> loadInitial() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (
        presetId: _normalizePresetId(prefs.getString(_keyPresetId)),
        themeMode: _parseThemeMode(prefs.getString(_keyThemeMode)),
      );
    } catch (_) {
      return (
        presetId: 'indigo_gradient_default',
        themeMode: ThemeMode.light,
      );
    }
  }

  static Future<String> getSavedPresetId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return _normalizePresetId(prefs.getString(_keyPresetId));
    } catch (_) {
      return 'indigo_gradient_default';
    }
  }

  static Future<void> savePresetId(String presetId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyPresetId, presetId);
    } catch (_) {}
  }

  static Future<ThemeMode> getSavedThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return _parseThemeMode(prefs.getString(_keyThemeMode));
    } catch (_) {
      return ThemeMode.light;
    }
  }

  static Future<void> saveThemeMode(ThemeMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyThemeMode, mode.name);
    } catch (_) {}
  }
}

