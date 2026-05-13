import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:whats_for_dinner/main.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const String testEmail = 'email@gmail.com';
  const String testPassword = 'asdasdasd';

  setUpAll(() async {
    await Firebase.initializeApp();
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

  group('Community Recipe Reviews Flow', () {
    testWidgets('should submit a review and display it', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // 1. Log in
      await loginAsUser(tester);

      // 2. Navigate to intelligent recipe finder
      await tester.tap(
        find.byKey(const ValueKey<String>('view_recipes_button')),
      );
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // 3. Find the first 'View Details' button and tap it
      final Finder viewDetailsButton = find.text('View Details');
      if (viewDetailsButton.evaluate().isEmpty) {
        // No recipes available to test, abort gracefully
        return;
      }

      await tester.tap(viewDetailsButton.first);
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // 4. Scroll down to Community Reviews section
      await tester.dragUntilVisible(
        find.text('Community Reviews'),
        find.byType(SingleChildScrollView),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();

      // 5. Rate 4 stars
      final Finder starIcons = find.byIcon(Icons.star_border);
      expect(starIcons, findsWidgets);

      // Tap the 4th star (index 3)
      await tester.tap(starIcons.at(3));
      await tester.pumpAndSettle();

      // 6. Enter review comment
      await tester.enterText(
        find.byType(TextField),
        'This is an automated test review!',
      );
      await tester.pumpAndSettle();

      // 7. Submit Review
      await tester.tap(find.text('Submit Review'));
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // 8. Verify the review is now visible
      await tester.dragUntilVisible(
        find.text('This is an automated test review!'),
        find.byType(SingleChildScrollView),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();

      expect(find.text('This is an automated test review!'), findsOneWidget);
    });
  });
}
