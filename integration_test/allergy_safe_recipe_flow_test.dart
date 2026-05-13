import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:whats_for_dinner/main.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/recipe_data.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const String testEmail = 'test@example.com';
  const String testPassword = 'password123';

  setUpAll(() async {
    await Firebase.initializeApp();
    // Ensure we start logged out
    await FirebaseAuth.instance.signOut();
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
    await tester.tap(find.text('Sign In'));
    // Wait for login and navigation to complete
    await tester.pumpAndSettle(const Duration(seconds: 5));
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
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle(const Duration(seconds: 3));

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

    expect(find.text('Profile'), findsOneWidget);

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
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // Should be back on Profile screen
    expect(find.text('Profile'), findsOneWidget);

    // 7. Navigate back to Home (Recipe Finder)
    await tester.tap(find.byKey(const ValueKey<String>('nav_home')));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Smart Cooking'), findsOneWidget);

    // 8. Verify that 'Beef Asado' (Soy) and 'Beef Lo Mein' (Egg) are NOT present
    // and 'Beef Pho' or 'Beef Rendang' (Safe) ARE present
    expect(find.text('Beef Pho'), findsOneWidget);
    expect(find.text('Beef Rendang'), findsOneWidget);
    expect(find.text('Beef Asado'), findsNothing);
    expect(find.text('Beef Lo Mein'), findsNothing);
  });
}
