import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/preferences_screen.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';

class MockAuthService extends Mock implements AuthServiceInterface {}

class MockFirestoreService extends Mock implements FirestoreService {}

class MockUser extends Mock implements User {}

void main() {
  late MockAuthService mockAuthService;
  late MockFirestoreService mockFirestoreService;
  late MockUser mockUser;

  setUp(() {
    mockAuthService = MockAuthService();
    mockFirestoreService = MockFirestoreService();
    mockUser = MockUser();

    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(() => mockUser.uid).thenReturn('user123');
    when(
      () => mockFirestoreService.getUserAllergiesStream(any()),
    ).thenAnswer((_) => Stream.value(['Peanuts', 'Dairy']));
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      home: PreferencesScreen(
        authService: mockAuthService,
        firestoreService: mockFirestoreService,
        availableAllergies: const ['Peanuts', 'Dairy', 'Eggs'],
      ),
    );
  }

  group('PreferencesScreen Widget Tests', () {
    testWidgets('displays loading indicator initially', (
      WidgetTester tester,
    ) async {
      final completer = Completer<List<String>>();
      when(
        () => mockFirestoreService.getUserAllergiesStream(any()),
      ).thenAnswer((_) => Stream.fromFuture(completer.future));

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump(); // Trigger initState

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete([]); // Cleanup
      await tester.pumpAndSettle();
    });

    testWidgets('displays list of allergies after loading', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump(); // Trigger initState
      await tester.pump(); // Allow stream to emit
      await tester.pump(); // Allow setState to trigger rebuild

      expect(find.text('Peanuts'), findsOneWidget);
      expect(find.text('Dairy'), findsOneWidget);
      expect(find.text('Eggs'), findsOneWidget);

      // Check if Peanuts is checked
      final peanutsCheckbox = tester.widget<CheckboxListTile>(
        find.ancestor(
          of: find.text('Peanuts'),
          matching: find.byType(CheckboxListTile),
        ),
      );
      expect(peanutsCheckbox.value, isTrue);

      // Check if Eggs is unchecked
      final eggsCheckbox = tester.widget<CheckboxListTile>(
        find.ancestor(
          of: find.text('Eggs'),
          matching: find.byType(CheckboxListTile),
        ),
      );
      expect(eggsCheckbox.value, isFalse);
    });

    testWidgets('toggling allergy updates state', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump();
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text('Eggs'));
      await tester.pump();

      final eggsCheckbox = tester.widget<CheckboxListTile>(
        find.ancestor(
          of: find.text('Eggs'),
          matching: find.byType(CheckboxListTile),
        ),
      );
      expect(eggsCheckbox.value, isTrue);
    });

    testWidgets('save button calls firestore service', (
      WidgetTester tester,
    ) async {
      when(
        () => mockFirestoreService.updateUserAllergies(any(), any()),
      ).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump();
      await tester.pump();
      await tester.pump();
      await tester.pump();
      await tester.pump();

      final saveButton = find.text('Save Preferences');
      expect(saveButton, findsOneWidget);
      await tester.tap(saveButton);
      await tester.pump(); // Trigger save
      await tester.pump(); // Start save async
      await tester.pump(); // Finish save

      verify(
        () => mockFirestoreService.updateUserAllergies('user123', any()),
      ).called(1);
    });

    testWidgets('shows success snackbar after saving', (
      WidgetTester tester,
    ) async {
      when(
        () => mockFirestoreService.updateUserAllergies(any(), any()),
      ).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pump();
      await tester.pump();
      await tester.pump();
      await tester.pump();
      await tester.pump();

      final saveButton = find.text('Save Preferences');
      expect(saveButton, findsOneWidget);
      await tester.tap(saveButton);
      await tester.pump(); // Trigger save
      await tester.pump(); // Show snackbar
      await tester.pump(); // Rebuild

      expect(find.text('Preferences saved successfully'), findsOneWidget);
    });
  });
}
