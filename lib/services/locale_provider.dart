import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleProvider extends ChangeNotifier {
  LocaleProvider(this._prefs) {
    final String? savedValue = _prefs?.getString(_localePrefKey);
    final String saved = savedValue ?? '';
    _locale = saved.isNotEmpty && supportedCodes.contains(saved)
        ? Locale(saved)
        : _deviceLocale();
  }

  LocaleProvider.unpersisted() : _prefs = null {
    _locale = _deviceLocale();
  }

  static const String _localePrefKey = 'locale';
  static const List<String> supportedCodes = <String>['en', 'pt', 'uk'];

  late Locale _locale;
  final SharedPreferences? _prefs;

  Locale get locale => _locale;

  static Locale _deviceLocale() {
    final String deviceLocale =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    return supportedCodes.contains(deviceLocale)
        ? Locale(deviceLocale)
        : const Locale('en');
  }

  Future<void> setLocale(String languageCode) async {
    if (!supportedCodes.contains(languageCode)) return;
    _locale = Locale(languageCode);
    notifyListeners();
    await _prefs?.setString(_localePrefKey, languageCode);
  }
}
