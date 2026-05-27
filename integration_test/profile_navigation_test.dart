// Acceptance test for PBI #119 — Edit Profile
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_for_dinner/main.dart';
import 'package:whats_for_dinner/services/theme_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late ThemeProvider themeProvider;

  const String testEmail = 'email@gmail.com';
  const String testPassword = 'asdasdasd';

  setUpAll(() async {
    await Firebase.initializeApp();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    themeProvider = ThemeProvider(prefs);
  });

  setUp(() async {
    await FirebaseAuth.instance.signOut();
  });

  Future<void> loginAsUser(WidgetTester tester) async {
    await tester.enterText(find.byType(TextFormField).at(0), testEmail);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), testPassword);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('login_submit')));
    await tester.pumpAndSettle();
  }

  group('Profile Navigation Integration Tests', () {
    testWidgets('should navigate to profile screen and back', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MyApp(themeProvider: themeProvider));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      await loginAsUser(tester);

      // Tap profile icon (assuming it's in the app bar or bottom nav)
      // Note: In this app, the profile icon is on the HomeScreen
      await tester.tap(find.byKey(const ValueKey<String>('nav_profile')));
      await tester.pumpAndSettle();

      expect(find.text('Profile'), findsAtLeastNWidgets(1));
      expect(find.text('Account Settings'), findsOneWidget);
    });

    testWidgets('should navigate to preferences from profile', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MyApp(themeProvider: themeProvider));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      await loginAsUser(tester);

      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dietary Preferences'));
      await tester.pumpAndSettle();

      expect(find.text('Preferences'), findsOneWidget);
      expect(
        find.text('Select your allergies so we can filter recipes for you:'),
        findsOneWidget,
      );
    });

    testWidgets('should toggle an allergy in preferences and go back', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MyApp(themeProvider: themeProvider));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      await loginAsUser(tester);

      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dietary Preferences'));
      await tester.pumpAndSettle();

      // Tap Peanuts (assuming it's there)
      await tester.tap(find.text('Peanuts'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(find.text('Profile'), findsAtLeastNWidgets(1));
    });

    testWidgets('should logout from profile screen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MyApp(themeProvider: themeProvider));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      await loginAsUser(tester);

      await tester.tap(find.byIcon(Icons.person_outline));
      await tester.pumpAndSettle();

      // There is a logout button in the app bar of ProfileScreen
      await tester.tap(find.byIcon(Icons.logout));
      await tester.pumpAndSettle(const Duration(seconds: 1));

      expect(find.text('Sign in to continue'), findsOneWidget);
    });
  });
}
