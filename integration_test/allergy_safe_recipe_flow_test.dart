// Acceptance test for PBI #86 — Allergy-Safe Recipe Finder
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_for_dinner/main.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/recipe_data.dart';
import 'package:whats_for_dinner/services/theme_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late ThemeProvider themeProvider;

  const String testEmail = 'email@gmail.com';
  const String testPassword = 'asdasdasd';

  setUpAll(() async {
    await Firebase.initializeApp();
    await FirebaseAuth.instance.signOut();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    themeProvider = ThemeProvider(prefs);
  });

  tearDown(() async {
    await FirebaseAuth.instance.signOut();
  });

  Future<void> loginAsUser(WidgetTester tester) async {
    // Fill in email
    await tester.enterText(find.byType(TextFormField).at(0), testEmail);
    await tester.pumpAndSettle();

    // Fill in password
    await tester.enterText(find.byType(TextFormField).at(1), testPassword);
    await tester.pumpAndSettle();

    // Submit
    await tester.tap(find.byKey(const ValueKey<String>('login_submit')));
    // Wait for login and navigation to complete
    await tester.pumpAndSettle();
  }

  Future<void> ensureSampleRecipes(FirestoreService firestore) async {
    final bool hasRecipes = await firestore.hasRecipes();
    if (!hasRecipes) {
      await firestore.addRecipes(RecipeData.getRecipes());
    }
  }

  testWidgets('Allergy-safe recipe filtering flow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(MyApp(themeProvider: themeProvider));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // 1. Login
    await loginAsUser(tester);

    final String? userId = FirebaseAuth.instance.currentUser?.uid;
    expect(userId, isNotNull);

    final FirestoreService firestore = FirestoreService();
    await ensureSampleRecipes(firestore);

    // 2. Add some ingredients to the pantry to get suggestions
    // We'll add 'Beef' to match the sample recipes
    await firestore.addFood(userId!, <String, dynamic>{
      'name': 'Beef',
      'createdAt': DateTime.now(),
    });

    // 3. Navigate to Profile
    await tester.tap(find.byKey(const ValueKey<String>('nav_profile')));
    await tester.pumpAndSettle();

    expect(find.text('Profile'), findsAtLeastNWidgets(1));

    // 4. Navigate to Dietary Preferences
    await tester.tap(find.text('Dietary Preferences'));
    await tester.pumpAndSettle();

    expect(find.text('Preferences'), findsOneWidget);

    // 5. Select Soy and Eggs allergies
    await tester.tap(
      find.byKey(const ValueKey<String>('allergy_checkbox_Soy')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey<String>('allergy_checkbox_Eggs')),
    );
    await tester.pumpAndSettle();

    // 6. Save Preferences
    await tester.tap(
      find.byKey(const ValueKey<String>('save_preferences_button')),
    );
    await tester.pumpAndSettle();

    // Should be back on Profile screen
    expect(find.text('Profile'), findsAtLeastNWidgets(1));

    // 7. Navigate back to Home (Recipe Finder)
    await tester.tap(find.byKey(const ValueKey<String>('nav_home')));
    await tester.pumpAndSettle();

    expect(find.text('Smart Cooking'), findsOneWidget);

    // 8. Allow async Firestore ops to complete (allergies stream -> _loadSuggestions)
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 3)),
    );
    await tester.pumpAndSettle();

    // 9. Verify no error and home screen still shows
    expect(find.textContaining('Error'), findsNothing);
    expect(find.text('Smart Cooking'), findsOneWidget);

    // 10. Verify the main recipe finder sections render
    expect(find.text('Best Matches'), findsOneWidget);
  });
}
