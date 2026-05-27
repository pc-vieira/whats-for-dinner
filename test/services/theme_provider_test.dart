import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_for_dinner/services/theme_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemeProvider Unit Tests', () {
    test('Initial theme is dark when no preference is saved', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final ThemeProvider themeProvider = ThemeProvider(prefs);

      expect(themeProvider.themeMode, ThemeMode.dark);
      expect(themeProvider.isDarkMode, true);
    });

    test('Initial theme is light when light preference is saved', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'theme_mode': 'light',
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final ThemeProvider themeProvider = ThemeProvider(prefs);

      expect(themeProvider.themeMode, ThemeMode.light);
      expect(themeProvider.isDarkMode, false);
    });

    test('toggleTheme updates theme and saves to preferences', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final ThemeProvider themeProvider = ThemeProvider(prefs);

      // Change to light
      await themeProvider.toggleTheme(false);
      expect(themeProvider.themeMode, ThemeMode.light);
      expect(themeProvider.isDarkMode, false);
      expect(prefs.getString('theme_mode'), 'light');

      // Change back to dark
      await themeProvider.toggleTheme(true);
      expect(themeProvider.themeMode, ThemeMode.dark);
      expect(themeProvider.isDarkMode, true);
      expect(prefs.getString('theme_mode'), 'dark');
    });

    test('toggleTheme notifies listeners', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final ThemeProvider themeProvider = ThemeProvider(prefs);

      bool notified = false;
      themeProvider.addListener(() {
        notified = true;
      });

      await themeProvider.toggleTheme(false);
      expect(notified, true);
    });
  });
}
