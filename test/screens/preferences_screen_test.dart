import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/preferences_screen.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MockFirestoreService extends Mock implements FirestoreService {}

class MockAuthService extends Mock implements AuthService {}

class MockUser extends Mock implements User {}

void main() {
  late MockFirestoreService mockFirestoreService;
  late MockAuthService mockAuthService;
  late MockUser mockUser;

  setUp(() {
    mockFirestoreService = MockFirestoreService();
    mockAuthService = MockAuthService();
    mockUser = MockUser();

    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(() => mockUser.uid).thenReturn('test_user');
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      home: PreferencesScreen(
        firestoreService: mockFirestoreService,
        authService: mockAuthService,
      ),
    );
  }

  group('PreferencesScreen', () {
    testWidgets('loads and displays user allergies', (tester) async {
      when(
        () => mockFirestoreService.getUserAllergiesStream('test_user'),
      ).thenAnswer((_) => Stream.value(['Peanuts', 'Dairy']));

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump(); // Start stream
      await tester.pump(); // Update state

      final peanutCheckbox = tester.widget<CheckboxListTile>(
        find.byKey(const ValueKey('allergy_checkbox_Peanuts')),
      );
      final dairyCheckbox = tester.widget<CheckboxListTile>(
        find.byKey(const ValueKey('allergy_checkbox_Dairy')),
      );
      final eggsCheckbox = tester.widget<CheckboxListTile>(
        find.byKey(const ValueKey('allergy_checkbox_Eggs')),
      );

      expect(peanutCheckbox.value, isTrue);
      expect(dairyCheckbox.value, isTrue);
      expect(eggsCheckbox.value, isFalse);
    });

    testWidgets('saves allergies when save button is pressed', (tester) async {
      when(
        () => mockFirestoreService.getUserAllergiesStream('test_user'),
      ).thenAnswer((_) => Stream.value([]));
      when(
        () => mockFirestoreService.updateUserAllergies(any(), any()),
      ).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump(); // Start stream
      await tester.pump(); // Update state to show content

      // Instead of pumpAndSettle, we pump until loading is gone
      int count = 0;
      while (tester.any(find.byType(CircularProgressIndicator)) && count < 10) {
        await tester.pump(const Duration(milliseconds: 100));
        count++;
      }

      expect(
        find.text('Select your allergies so we can filter recipes for you:'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('allergy_checkbox_Peanuts')));
      await tester.pump();

      final saveButtonFinder = find.byIcon(Icons.save);
      await tester.tap(saveButtonFinder);
      await tester.pump(); // Start save process
      await tester.pump(); // Process save completion
      await tester.pump(
        const Duration(milliseconds: 100),
      ); // Handle navigation if any

      verify(
        () =>
            mockFirestoreService.updateUserAllergies('test_user', ['Peanuts']),
      ).called(1);
    });
  });
}
