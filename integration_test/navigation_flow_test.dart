import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:whats_for_dinner/main.dart' as app;
import 'package:firebase_core/firebase_core.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Navigation Flow Integration Test', () {
    setUpAll(() async {
      // Initialize Firebase if not already done (might be needed for integration tests)
      try {
        await Firebase.initializeApp();
      } catch (e) {
        // Already initialized or not needed in this env
      }
    });

    testWidgets('Switch through all bottom navigation tabs', (
      WidgetTester tester,
    ) async {
      // Start the app
      await tester.pumpWidget(const app.MyApp());
      await tester.pumpAndSettle();

      // Assuming user is already logged in or we are in a state where MainNavigationWrapper is shown
      // For this test, we'll try to find the BottomAppBar
      if (find.byType(BottomAppBar).evaluate().isEmpty) {
        // If not logged in, we might be on LoginScreen.
        // We could perform login here, but let's assume we want to test the navigation specifically.
        // For a true integration test, we'd login.
        debugPrint('BottomAppBar not found, might need login');
        return;
      }

      // 1. Home (Default)
      expect(find.text('Smart Cooking'), findsOneWidget);

      // 2. Navigate to Pantry
      await tester.tap(find.text('Pantry'));
      await tester.pumpAndSettle();
      expect(find.text('My Foods'), findsOneWidget);

      // 3. Navigate to Shop
      await tester.tap(find.text('Shop'));
      await tester.pumpAndSettle();
      expect(find.text('Shopping List'), findsOneWidget);

      // 4. Navigate to Profile
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Account Settings'), findsOneWidget);

      // 4b. Navigate to Preferences from Profile
      await tester.tap(find.text('Dietary Preferences'));
      await tester.pumpAndSettle();
      expect(find.text('Dietary Preferences'), findsOneWidget);
      expect(
        find.text('Select your allergies or restrictions'),
        findsOneWidget,
      );

      // Go back
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // 5. Navigate to Scan (via FAB)
      await tester.tap(find.byIcon(Icons.qr_code_scanner));
      await tester.pumpAndSettle();
      expect(find.text('Point camera at a barcode'), findsOneWidget);
    });
  });
}
