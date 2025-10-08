import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Theme mode provider
final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier();
});

/// Theme mode notifier with persistence
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  static const String _themeKey = 'theme_mode';

  ThemeModeNotifier() : super(ThemeMode.system) {
    _loadThemeMode();
  }

  /// Load theme mode from shared preferences
  Future<void> _loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final themeIndex = prefs.getInt(_themeKey) ?? 0;
      state = ThemeMode.values[themeIndex];
    } catch (e) {
      // Default to system theme if loading fails
      state = ThemeMode.system;
    }
  }

  /// Save theme mode to shared preferences
  Future<void> _saveThemeMode(ThemeMode themeMode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_themeKey, themeMode.index);
    } catch (e) {
      // Ignore save errors
    }
  }

  /// Set theme mode
  void setThemeMode(ThemeMode themeMode) {
    state = themeMode;
    _saveThemeMode(themeMode);
  }

  /// Toggle between light and dark mode
  void toggleTheme() {
    switch (state) {
      case ThemeMode.light:
        setThemeMode(ThemeMode.dark);
        break;
      case ThemeMode.dark:
        setThemeMode(ThemeMode.system);
        break;
      case ThemeMode.system:
        setThemeMode(ThemeMode.light);
        break;
    }
  }

  /// Get theme mode display name
  String getThemeModeName(ThemeMode themeMode) {
    switch (themeMode) {
      case ThemeMode.light:
        return 'روشن';
      case ThemeMode.dark:
        return 'تیره';
      case ThemeMode.system:
        return 'سیستم';
    }
  }

  /// Get theme mode icon
  IconData getThemeModeIcon(ThemeMode themeMode) {
    switch (themeMode) {
      case ThemeMode.light:
        return Icons.light_mode;
      case ThemeMode.dark:
        return Icons.dark_mode;
      case ThemeMode.system:
        return Icons.brightness_auto;
    }
  }
}

/// Theme colors provider for custom colors
final themeColorsProvider =
    StateNotifierProvider<ThemeColorsNotifier, Map<String, Color>>((ref) {
  return ThemeColorsNotifier();
});

class ThemeColorsNotifier extends StateNotifier<Map<String, Color>> {
  static const String _colorsKey = 'theme_colors';

  ThemeColorsNotifier() : super(_defaultColors) {
    _loadColors();
  }

  static const Map<String, Color> _defaultColors = {
    'primary': Color(0xFF1976D2),
    'secondary': Color(0xFF03DAC6),
    'accent': Color(0xFFFF9800),
  };

  /// Load colors from shared preferences
  Future<void> _loadColors() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final colors = <String, Color>{};

      for (final entry in _defaultColors.entries) {
        final colorValue = prefs.getInt('${_colorsKey}_${entry.key}');
        if (colorValue != null) {
          colors[entry.key] = Color(colorValue);
        } else {
          colors[entry.key] = entry.value;
        }
      }

      state = colors;
    } catch (e) {
      state = _defaultColors;
    }
  }

  /// Save colors to shared preferences
  Future<void> _saveColors() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      for (final entry in state.entries) {
        await prefs.setInt('${_colorsKey}_${entry.key}', entry.value.value);
      }
    } catch (e) {
      // Ignore save errors
    }
  }

  /// Set color
  void setColor(String key, Color color) {
    state = {...state, key: color};
    _saveColors();
  }

  /// Reset to default colors
  void resetColors() {
    state = _defaultColors;
    _saveColors();
  }
}
