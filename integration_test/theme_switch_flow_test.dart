// Acceptance test for PBI #131 — Light/Dark Mode Toggle
// ignore_for_file: subtype_of_sealed_class
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_for_dinner/main.dart';
import 'package:whats_for_dinner/services/theme_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late ThemeProvider themeProvider;

  const String testEmail = 'email@gmail.com';
  const String testPassword = 'asdasdasd';

  setUpAll(() async {
    try {
      await Firebase.initializeApp();
    } catch (_) {
      // Already initialized
    }
    await FirebaseAuth.instance.signOut();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    themeProvider = ThemeProvider(prefs);
  });

  tearDownAll(() async {
    await FirebaseAuth.instance.signOut();
  });

  Future<void> loginAsUser(WidgetTester tester) async {
    // Navigate to login form if not already there
    await tester.pumpAndSettle();
    if (find.byKey(const ValueKey('login_submit')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const ValueKey('login_submit')));
      await tester.pumpAndSettle();
    }

    await tester.enterText(find.byType(TextFormField).first, testEmail);
    await tester.enterText(find.byType(TextFormField).last, testPassword);
    await tester.tap(find.byKey(const ValueKey('login_submit')));
    await tester.pumpAndSettle();
  }

  group('Theme Switch Flow', () {
    testWidgets(
      'switching theme persists and applies app-wide without resetting navigation',
      (WidgetTester tester) async {
        await tester.pumpWidget(MyApp(themeProvider: themeProvider));
        await tester.pumpAndSettle(const Duration(seconds: 3));

        // 1. Login
        await loginAsUser(tester);

        // 2. Navigate to Profile
        await tester.tap(find.byKey(const ValueKey<String>('nav_profile')));
        await tester.pumpAndSettle();

        // 3. Verify light mode toggle exists
        final Finder switchFinder = find.byKey(
          const ValueKey<String>('light_mode_switch'),
        );
        expect(switchFinder, findsOneWidget);

        // 4. Toggle to light mode (if currently dark)
        final Switch currentSwitch = tester.widget<Switch>(
          find.descendant(of: switchFinder, matching: find.byType(Switch)),
        );
        if (!currentSwitch.value) {
          await tester.tap(switchFinder);
          await tester.pumpAndSettle(const Duration(seconds: 2));
        }

        // 5. Verify preference was persisted
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('theme_mode'), 'light');

        // 6. Verify we are still on the profile page (navigation preserved)
        expect(find.text('Profile'), findsAtLeastNWidgets(1));

        // 7. Navigate to home, then back to profile — theme should persist
        await tester.tap(find.byKey(const ValueKey<String>('nav_home')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('nav_profile')));
        await tester.pumpAndSettle();

        // 8. Switch should still reflect light mode
        final Finder switchFinder2 = find.byKey(
          const ValueKey<String>('light_mode_switch'),
        );
        final Switch afterNavSwitch = tester.widget<Switch>(
          find.descendant(of: switchFinder2, matching: find.byType(Switch)),
        );
        expect(afterNavSwitch.value, true);

        // 9. Verify navigation did not reset to home
        expect(find.text('Profile'), findsAtLeastNWidgets(1));
      },
    );
  });
}
