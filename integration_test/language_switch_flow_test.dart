// Acceptance test for PBI #138 — Language Switch (EN/PT/UK)
// ignore_for_file: subtype_of_sealed_class
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_for_dinner/main.dart';
import 'package:whats_for_dinner/services/theme_provider.dart';
import 'package:whats_for_dinner/services/locale_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const String testEmail = 'email@gmail.com';
  const String testPassword = 'asdasdasd';

  setUpAll(() async {
    try {
      await Firebase.initializeApp();
    } catch (_) {}
    await FirebaseAuth.instance.signOut();
  });

  setUp(() async {
    await FirebaseAuth.instance.signOut();
  });

  tearDownAll(() async {
    await FirebaseAuth.instance.signOut();
  });

  Future<void> loginAsUser(WidgetTester tester) async {
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byType(TextFormField).first, testEmail);
    await tester.enterText(find.byType(TextFormField).last, testPassword);
    await tester.tap(find.byKey(const ValueKey<String>('login_submit')));
    await tester.pumpAndSettle();
  }

  group('Language Switch Flow', () {
    testWidgets('language picker opens from Profile screen', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'locale_code': 'en',
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        MyApp(
          themeProvider: ThemeProvider(prefs),
          localeProvider: LocaleProvider(prefs),
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 5));

      await loginAsUser(tester);

      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('nav_home')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('nav_profile')));
      await tester.pumpAndSettle(const Duration(seconds: 3));

      await tester.pump(const Duration(seconds: 1));
      // Scroll down to reveal the Language tile
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.language));
      await tester.pumpAndSettle();

      expect(find.text('English'), findsAtLeastNWidgets(1));
      expect(find.text('Português'), findsAtLeastNWidgets(1));
      expect(find.text('Українська'), findsAtLeastNWidgets(1));
    });

    testWidgets('switching to Portuguese updates UI language', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'locale_code': 'en',
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        MyApp(
          themeProvider: ThemeProvider(prefs),
          localeProvider: LocaleProvider(prefs),
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 5));

      await loginAsUser(tester);

      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('nav_home')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('nav_profile')));
      await tester.pumpAndSettle();

      await tester.pump(const Duration(seconds: 1));
      // Scroll down to reveal the Language tile
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.language));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Português').first);
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Go back to home and re-enter profile to verify locale change
      await tester.tap(find.byKey(const ValueKey<String>('nav_home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('nav_profile')));
      await tester.pumpAndSettle();

      expect(find.text('Configurações da Conta'), findsOneWidget);
      expect(find.text('Preferências'), findsOneWidget);
      expect(find.text('Sair'), findsOneWidget);
    });

    testWidgets('switching to Ukrainian updates UI language', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'locale_code': 'en',
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        MyApp(
          themeProvider: ThemeProvider(prefs),
          localeProvider: LocaleProvider(prefs),
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 5));

      await loginAsUser(tester);

      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('nav_home')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('nav_profile')));
      await tester.pumpAndSettle();

      await tester.pump(const Duration(seconds: 1));
      // Scroll down to reveal the Language tile
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.language));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Українська').first);
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Go back to home and re-enter profile to verify locale change
      await tester.tap(find.byKey(const ValueKey<String>('nav_home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('nav_profile')));
      await tester.pumpAndSettle();

      expect(find.text('Налаштування облікового запису'), findsOneWidget);
      expect(find.text('Вподобання'), findsOneWidget);
      expect(find.text('Вийти'), findsOneWidget);
    });

    testWidgets('language persists after navigation', (
      WidgetTester tester,
    ) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'locale_code': 'en',
      });
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        MyApp(
          themeProvider: ThemeProvider(prefs),
          localeProvider: LocaleProvider(prefs),
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 5));

      await loginAsUser(tester);

      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('nav_home')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('nav_profile')));
      await tester.pumpAndSettle();

      await tester.pump(const Duration(seconds: 1));
      // Scroll down to reveal the Language tile
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.language));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Português').first);
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // Navigate away and back to verify locale persists
      await tester.tap(find.byKey(const ValueKey<String>('nav_home')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('nav_profile')));
      await tester.pumpAndSettle();

      expect(find.text('Configurações da Conta'), findsOneWidget);
      expect(find.text('Preferências'), findsOneWidget);
    });
  });
}
