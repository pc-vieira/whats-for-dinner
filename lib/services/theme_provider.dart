import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider with ChangeNotifier {
  static const String _themePrefKey = 'theme_mode';
  late ThemeMode _themeMode;
  final SharedPreferences _prefs;

  ThemeMode get themeMode => _themeMode;

  ThemeProvider(this._prefs) {
    final savedTheme = _prefs.getString(_themePrefKey);
    if (savedTheme == 'light') {
      _themeMode = ThemeMode.light;
    } else {
      _themeMode = ThemeMode.dark; // Default
    }
  }

  bool get isDarkMode => _themeMode == ThemeMode.dark;

  Future<void> toggleTheme(bool isDark) async {
    _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    
    await _prefs.setString(_themePrefKey, isDark ? 'dark' : 'light');
  }
}

