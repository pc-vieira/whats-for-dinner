import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/services/app_localizations.dart';

void main() {
  group('AppLocalizations', () {
    test('tr returns correct translation for known key', () {
      final AppLocalizations appLocalizations = AppLocalizations(
        const Locale('en'),
      );

      expect(appLocalizations.tr('appTitle'), "What's For Dinner");
    });

    test('tr returns key when translation is missing', () {
      final AppLocalizations appLocalizations = AppLocalizations(
        const Locale('en'),
      );

      expect(appLocalizations.tr('nonexistent_key'), 'nonexistent_key');
    });

    test('tr falls back to English for unsupported locale', () {
      final AppLocalizations appLocalizations = AppLocalizations(
        const Locale('fr'),
      );

      expect(appLocalizations.tr('appTitle'), "What's For Dinner");
    });

    test('tr returns locale-specific translation when available', () {
      final AppLocalizations appLocalizations = AppLocalizations(
        const Locale('pt'),
      );

      expect(appLocalizations.tr('navHome'), 'Início');
    });

    test('tr returns Ukrainian translation when locale is uk', () {
      final AppLocalizations appLocalizations = AppLocalizations(
        const Locale('uk'),
      );

      expect(appLocalizations.tr('navHome'), 'Головна');
    });
  });

  group('AppLocalizationsDelegate', () {
    test('isSupported returns true for en, pt, uk', () {
      const AppLocalizationsDelegate delegate = AppLocalizationsDelegate();

      expect(delegate.isSupported(const Locale('en')), true);
      expect(delegate.isSupported(const Locale('pt')), true);
      expect(delegate.isSupported(const Locale('uk')), true);
    });

    test('isSupported returns false for unsupported locales', () {
      const AppLocalizationsDelegate delegate = AppLocalizationsDelegate();

      expect(delegate.isSupported(const Locale('fr')), false);
      expect(delegate.isSupported(const Locale('de')), false);
    });

    test('load returns AppLocalizations with correct locale', () async {
      const AppLocalizationsDelegate delegate = AppLocalizationsDelegate();

      final AppLocalizations result = await delegate.load(const Locale('pt'));
      expect(result.locale.languageCode, 'pt');
    });

    test('shouldReload returns false', () {
      const AppLocalizationsDelegate delegate = AppLocalizationsDelegate();

      expect(delegate.shouldReload(delegate), false);
    });
  });
}
