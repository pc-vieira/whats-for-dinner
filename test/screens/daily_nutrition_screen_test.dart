import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/daily_nutrition_screen.dart';
import 'package:whats_for_dinner/services/app_localizations.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/nutrition_service.dart';

class MockNutritionService extends Mock implements NutritionService {}

class MockAuthService extends Mock implements AuthService {}

class MockUser extends Mock implements User {}

class MockDocumentSnapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

void main() {
  late MockNutritionService mockNutritionService;
  late MockAuthService mockAuthService;
  late MockUser mockUser;
  late MockDocumentSnapshot mockSnapshot;

  /// Stubs [nutritionLogStream] to emit [mockSnapshot] with the given [meals].
  /// When [exists] is false the snapshot is treated as an empty day.
  void stubNutritionLog({
    bool exists = false,
    List<Map<String, dynamic>> meals = const <Map<String, dynamic>>[],
  }) {
    when(
      () => mockNutritionService.nutritionLogStream(
        userId: any(named: 'userId'),
        date: any(named: 'date'),
      ),
    ).thenAnswer(
      (_) =>
          Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockSnapshot),
    );
    when(() => mockSnapshot.exists).thenReturn(exists);
    when(() => mockSnapshot.data())
        .thenReturn(<String, dynamic>{'meals': meals});
  }

  setUpAll(() {
    registerFallbackValue(DateTime.now());
  });

  setUp(() {
    mockNutritionService = MockNutritionService();
    mockAuthService = MockAuthService();
    mockUser = MockUser();
    mockSnapshot = MockDocumentSnapshot();

    when(() => mockUser.uid).thenReturn('test-user-id');
    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(
      () => mockNutritionService.getCalorieGoal(any()),
    ).thenAnswer((_) async => 2000);

    stubNutritionLog();
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
      ],
      home: DailyNutritionScreen(
        nutritionService: mockNutritionService,
        authService: mockAuthService,
      ),
    );
  }

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();
  }

  /// Builds a fully-populated meal map, defaulting every numeric field to a
  /// safe non-null value so partial data must be supplied explicitly.
  Map<String, dynamic> buildMeal({
    String title = 'Meal',
    String category = 'General',
    int calories = 100,
    int protein = 10,
    int carbs = 20,
    int fat = 5,
    Timestamp? loggedAt,
  }) {
    return <String, dynamic>{
      'title': title,
      'category': category,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      if (loggedAt != null) 'loggedAt': loggedAt,
    };
  }

  group('DailyNutritionScreen', () {
    // ── Authentication ────────────────────────────────────────────────────

    testWidgets('shows sign-in prompt when user is not authenticated', (
      WidgetTester tester,
    ) async {
      when(() => mockAuthService.currentUser).thenReturn(null);

      await pumpScreen(tester);

      // AppBar title is always present
      expect(find.text('Daily Nutrition'), findsOneWidget);
      // Body shows the localised sign-in message
      expect(find.text('Please sign in to get suggestions'), findsOneWidget);
      // Stream must never be opened for an unauthenticated user
      verifyNever(
        () => mockNutritionService.nutritionLogStream(
          userId: any(named: 'userId'),
          date: any(named: 'date'),
        ),
      );
    });

    // ── Initial render ────────────────────────────────────────────────────

    testWidgets('renders screen title and date header on first load', (
      WidgetTester tester,
    ) async {
      await pumpScreen(tester);

      expect(find.text('Daily Nutrition'), findsOneWidget);
      // Date label always begins with "Today," when viewing the current day.
      expect(find.textContaining('Today,'), findsOneWidget);
    });

    testWidgets('renders default 2000 kcal goal when no custom goal is set', (
      WidgetTester tester,
    ) async {
      await pumpScreen(tester);

      expect(find.text('/ 2000 kcal'), findsOneWidget);
    });

    testWidgets('renders three zero macro values when no meals are logged', (
      WidgetTester tester,
    ) async {
      await pumpScreen(tester);

      // Protein, carbs, and fat columns all show "0g"
      expect(find.text('0g'), findsNWidgets(3));
    });

    testWidgets('shows empty-state message when no meals are logged', (
      WidgetTester tester,
    ) async {
      await pumpScreen(tester);

      expect(find.text('No meals logged yet today'), findsOneWidget);
    });

    // ── Calorie goal ──────────────────────────────────────────────────────

    testWidgets('loads calorie goal from service for the signed-in user', (
      WidgetTester tester,
    ) async {
      when(
        () => mockNutritionService.getCalorieGoal('test-user-id'),
      ).thenAnswer((_) async => 2350);

      await pumpScreen(tester);

      verify(() => mockNutritionService.getCalorieGoal('test-user-id'))
          .called(1);
      expect(find.text('/ 2350 kcal'), findsOneWidget);
    });
    // ── Meal rendering & totals ───────────────────────────────────────────

    testWidgets('renders logged meals and sums calorie and macro totals', (
      WidgetTester tester,
    ) async {
      stubNutritionLog(
        exists: true,
        meals: <Map<String, dynamic>>[
          buildMeal(
            title: 'Grilled Salmon Bowl',
            category: 'Fish',
            calories: 540,
            protein: 42,
            carbs: 38,
            fat: 22,
            loggedAt: Timestamp.fromDate(DateTime(2026, 5, 25, 12, 30)),
          ),
          buildMeal(
            title: 'Beef Pho',
            category: 'Beef',
            calories: 420,
            protein: 30,
            carbs: 45,
            fat: 12,
            loggedAt: Timestamp.fromDate(DateTime(2026, 5, 25, 19)),
          ),
        ],
      );

      await pumpScreen(tester);

      // Summed totals
      expect(find.text('960'), findsOneWidget);
      expect(find.text('/ 2000 kcal'), findsOneWidget);
      expect(find.text('72g'), findsOneWidget); // protein
      expect(find.text('83g'), findsOneWidget); // carbs
      expect(find.text('34g'), findsOneWidget); // fat

      // Individual meal cards
      expect(find.text('Grilled Salmon Bowl'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('540 kcal'), findsOneWidget);
      expect(find.text('Beef Pho'), findsOneWidget);
      expect(find.text('Dinner'), findsOneWidget);
      expect(find.text('420 kcal'), findsOneWidget);
    });

    testWidgets(
        'falls back to zero totals and "Just Added" label for partial meal data',
        (WidgetTester tester) async {
      stubNutritionLog(
        exists: true,
        meals: <Map<String, dynamic>>[
          <String, dynamic>{'title': 'Mystery Plate'},
        ],
      );

      await pumpScreen(tester);

      expect(find.text('Mystery Plate'), findsOneWidget);
      expect(find.text('Just Added'), findsOneWidget);
      expect(find.text('0 kcal'), findsOneWidget);
      // All three macro columns still show '0g'
      expect(find.text('0g'), findsNWidgets(3));
    });

    // ── Meal-time labels ──────────────────────────────────────────────────

    testWidgets('labels a meal logged before 11:00 as Breakfast', (
      WidgetTester tester,
    ) async {
      stubNutritionLog(
        exists: true,
        meals: <Map<String, dynamic>>[
          buildMeal(
            loggedAt: Timestamp.fromDate(DateTime(2026, 5, 25, 8, 15)),
          ),
        ],
      );

      await pumpScreen(tester);

      expect(find.text('Breakfast'), findsOneWidget);
    });

    testWidgets('labels a meal logged between 11:00 and 15:00 as Lunch', (
      WidgetTester tester,
    ) async {
      stubNutritionLog(
        exists: true,
        meals: <Map<String, dynamic>>[
          buildMeal(
            loggedAt: Timestamp.fromDate(DateTime(2026, 5, 25, 13)),
          ),
        ],
      );

      await pumpScreen(tester);

      expect(find.text('Lunch'), findsOneWidget);
    });

    testWidgets('labels a meal logged between 15:00 and 20:00 as Dinner', (
      WidgetTester tester,
    ) async {
      stubNutritionLog(
        exists: true,
        meals: <Map<String, dynamic>>[
          buildMeal(
            loggedAt: Timestamp.fromDate(DateTime(2026, 5, 25, 18, 45)),
          ),
        ],
      );

      await pumpScreen(tester);

      expect(find.text('Dinner'), findsOneWidget);
    });

    testWidgets('labels a meal logged at 20:00 or later as Snack', (
      WidgetTester tester,
    ) async {
      stubNutritionLog(
        exists: true,
        meals: <Map<String, dynamic>>[
          buildMeal(
            loggedAt: Timestamp.fromDate(DateTime(2026, 5, 25, 21, 10)),
          ),
        ],
      );

      await pumpScreen(tester);

      expect(find.text('Snack'), findsOneWidget);
    });
  });
}