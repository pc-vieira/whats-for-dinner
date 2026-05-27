// Acceptance test for PBI #84 — UI/UX Navigation Flow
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

  group('Navigation Flow Integration Test', () {
    setUpAll(() async {
      try {
        await Firebase.initializeApp();
      } catch (e) {
        // Already initialized or not needed in this env
      }
      await FirebaseAuth.instance.signOut();
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      themeProvider = ThemeProvider(prefs);
    });

    /// Wait for the auth state to resolve and the UI to render.
    /// Uses [runAsync] so that real Firebase Auth can emit before we pump.
    Future<void> resolveAuth(WidgetTester tester) async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 5)),
      );
      for (int i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 500));
        // Stop once we see either the login form or the main nav bar.
        if (find.byType(TextFormField).evaluate().isNotEmpty ||
            find.byType(BottomAppBar).evaluate().isNotEmpty) {
          break;
        }
      }
    }

    Future<void> loginAsUser(WidgetTester tester) async {
      await tester.enterText(find.byType(TextFormField).at(0), testEmail);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.enterText(find.byType(TextFormField).at(1), testPassword);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const ValueKey<String>('login_submit')));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 5)),
      );
      await tester.pump(const Duration(seconds: 3));
    }

    testWidgets('Switch through all bottom navigation tabs', (
      WidgetTester tester,
    ) async {
      // Start the app
      await tester.pumpWidget(MyApp(themeProvider: themeProvider));
      await resolveAuth(tester);

      if (find.byType(BottomAppBar).evaluate().isEmpty) {
        await loginAsUser(tester);
        await resolveAuth(tester);
      }

      // 1. Home (Default)
      expect(find.text('Smart Cooking'), findsOneWidget);

      // 2. Navigate to Pantry
      await tester.tap(find.text('Pantry'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Pantry Inventory'), findsOneWidget);

      // 3. Navigate to Shop
      await tester.tap(find.text('Shop'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Shopping List'), findsOneWidget);

      // 4. Navigate to Profile
      await tester.tap(find.text('Profile'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Account Settings'), findsOneWidget);

      // 4b. Navigate to Preferences from Profile
      await tester.tap(find.text('Dietary Preferences'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Preferences'), findsOneWidget);
      expect(
        find.text('Select your allergies so we can filter recipes for you:'),
        findsOneWidget,
      );

      // Go back
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump(const Duration(seconds: 2));

      // 5. Navigate to Scan (via FAB)
      await tester.tap(find.byIcon(Icons.qr_code_scanner));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Point camera at a barcode'), findsOneWidget);
    });

    testWidgets('all bottom nav items are visible and tappable', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MyApp(themeProvider: themeProvider));
      await resolveAuth(tester);

      if (find.byType(BottomAppBar).evaluate().isEmpty) {
        await loginAsUser(tester);
        await resolveAuth(tester);
      }

      expect(find.byType(BottomAppBar), findsOneWidget);

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Pantry'), findsOneWidget);
      expect(find.text('Scan'), findsOneWidget);
      expect(find.text('Shop'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      await tester.tap(find.text('Scan'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Point camera at a barcode'), findsOneWidget);

      await tester.tap(find.text('Shop'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Shopping List'), findsOneWidget);

      await tester.tap(find.text('Home'));
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('Smart Cooking'), findsOneWidget);
    });
  });
}
