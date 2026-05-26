import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_for_dinner/services/locale_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocaleProvider', () {
    test('defaults to device locale when no preference saved', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final LocaleProvider provider = LocaleProvider(prefs);

      final String deviceCode =
          WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      expect(
        provider.locale.languageCode,
        LocaleProvider.supportedCodes.contains(deviceCode)
            ? deviceCode
            : 'en',
      );
    });

    test('loads saved locale from preferences', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'locale': 'pt',
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final LocaleProvider provider = LocaleProvider(prefs);

      expect(provider.locale.languageCode, 'pt');
    });

    test('falls back to en for unsupported saved locale', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'locale': 'fr',
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final LocaleProvider provider = LocaleProvider(prefs);

      expect(provider.locale.languageCode, 'en');
    });

    test('unpersisted constructor defaults to device locale', () async {
      final LocaleProvider provider = LocaleProvider.unpersisted();

      final String deviceCode =
          WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      expect(
        provider.locale.languageCode,
        LocaleProvider.supportedCodes.contains(deviceCode)
            ? deviceCode
            : 'en',
      );
    });

    test('setLocale updates locale and saves to preferences', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final LocaleProvider provider = LocaleProvider(prefs);

      await provider.setLocale('pt');
      expect(provider.locale.languageCode, 'pt');
      expect(prefs.getString('locale'), 'pt');
    });

    test('setLocale ignores unsupported language code', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final LocaleProvider provider = LocaleProvider(prefs);
      final String original = provider.locale.languageCode;

      await provider.setLocale('fr');
      expect(provider.locale.languageCode, original);
    });

    test('setLocale notifies listeners', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final LocaleProvider provider = LocaleProvider(prefs);

      bool notified = false;
      provider.addListener(() {
        notified = true;
      });

      await provider.setLocale('pt');
      expect(notified, true);
    });

    test('locale getter returns current locale', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final LocaleProvider provider = LocaleProvider(prefs);

      expect(provider.locale, isA<Locale>());
    });
  });
}
