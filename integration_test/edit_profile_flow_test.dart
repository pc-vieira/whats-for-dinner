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
  const String newPassword = 'newPassword123!';

  setUpAll(() async {
    await Firebase.initializeApp();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    themeProvider = ThemeProvider(prefs);
  });

  setUp(() async {
    await FirebaseAuth.instance.signOut();
  });

  tearDown(() async {
    await FirebaseAuth.instance.signOut();
  });

  Future<void> loginAsUser(WidgetTester tester) async {
    await tester.enterText(find.byType(TextFormField).at(0), testEmail);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), testPassword);
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign In'), warnIfMissed: false);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  }

  Future<void> loginWithPassword(WidgetTester tester, String password) async {
    await tester.enterText(find.byType(TextFormField).at(0), testEmail);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(1), password);
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign In'), warnIfMissed: false);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  }

  Future<void> navigateToEditProfile(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.person));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    await tester.tap(find.text('Edit Profile'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
  }

  group('Edit Profile Flow Integration Tests', () {
    testWidgets('Scenario: User successfully updates display name', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MyApp(themeProvider: themeProvider));
      await tester.pumpAndSettle(const Duration(seconds: 3));

      await loginAsUser(tester);
      await navigateToEditProfile(tester);

      expect(find.text('Edit Profile'), findsWidgets);

      final Finder nameField = find.byType(TextField);
      expect(nameField, findsOneWidget);

      final String originalName =
          tester.widget<TextField>(nameField).controller?.text ?? 'John Doe';

      await tester.enterText(nameField, 'Jane Doe');
      await tester.pumpAndSettle();

      final Finder saveButton = find.byKey(
        const ValueKey<String>('save_profile_button'),
      );
      await tester.tap(saveButton);
      await tester.pumpAndSettle(const Duration(seconds: 5));

      expect(find.text('Jane Doe'), findsOneWidget);

      await tester.pumpWidget(MyApp(themeProvider: themeProvider));
      await tester.pumpAndSettle(const Duration(seconds: 3));

      await tester.tap(find.byIcon(Icons.person));
      await tester.pumpAndSettle(const Duration(seconds: 2));

      expect(find.text('Jane Doe'), findsOneWidget);

      // CLEANUP
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle(const Duration(seconds: 2));
      await tester.enterText(find.byType(TextField), originalName);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey<String>('save_profile_button')),
      );
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets('Scenario: User cancels profile editing', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MyApp(themeProvider: themeProvider));
      await tester.pumpAndSettle(const Duration(seconds: 3));

      await loginAsUser(tester);
      await navigateToEditProfile(tester);

      final Finder nameField = find.byType(TextField);
      final String originalName =
          tester.widget<TextField>(nameField).controller?.text ?? 'John Doe';

      await tester.enterText(nameField, 'Jane Doe');
      await tester.pumpAndSettle();

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle(const Duration(seconds: 3));

      expect(find.text(originalName), findsOneWidget);
      expect(find.text('Jane Doe'), findsNothing);
    });

    testWidgets('Scenario: User changes password successfully', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MyApp(themeProvider: themeProvider));
      await tester.pumpAndSettle(const Duration(seconds: 3));

      await loginAsUser(tester);
      await navigateToEditProfile(tester);

      final Finder changePassButton = find.byKey(
        const ValueKey<String>('change_password_button'),
      );
      await tester.tap(changePassButton);
      await tester.pumpAndSettle(const Duration(seconds: 2));

      await tester.enterText(
        find.byKey(const ValueKey<String>('current_password_field')),
        testPassword,
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('new_password_field')),
        newPassword,
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('confirm_password_field')),
        newPassword,
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('save_password_button')),
      );
      await tester.pumpAndSettle(const Duration(seconds: 5));

      expect(find.text('Password changed successfully'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle(const Duration(seconds: 2));
      await tester.tap(find.byIcon(Icons.logout));
      await tester.pumpAndSettle(const Duration(seconds: 5));

      await loginWithPassword(tester, newPassword);
      expect(find.text("What's For Dinner"), findsOneWidget);

      // RESTORE PASSWORD
      await navigateToEditProfile(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('change_password_button')),
      );
      await tester.pumpAndSettle(const Duration(seconds: 2));

      await tester.enterText(
        find.byKey(const ValueKey<String>('current_password_field')),
        newPassword,
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('new_password_field')),
        testPassword,
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('confirm_password_field')),
        testPassword,
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('save_password_button')),
      );
      await tester.pumpAndSettle(const Duration(seconds: 5));
      expect(find.text('Password changed successfully'), findsOneWidget);
    });
  });
}
