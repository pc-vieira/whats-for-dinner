import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/daily_nutrition_screen.dart';
import 'package:whats_for_dinner/screens/recipe_detail_screen.dart';
import 'package:whats_for_dinner/services/app_localizations.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/nutrition_service.dart';

class MockFirestoreService extends Mock implements FirestoreService {}

class MockAuthService extends Mock implements AuthService {}

class MockNutritionService extends Mock implements NutritionService {}

class MockUser extends Mock implements User {}

class MockDocumentSnapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

class MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

class MockQueryDocumentSnapshot extends Mock
    implements QueryDocumentSnapshot<Map<String, dynamic>> {}

void main() {
  late MockFirestoreService mockFirestoreService;
  late MockAuthService mockAuthService;
  late MockNutritionService mockNutritionService;
  late MockUser mockUser;

  setUpAll(() {
    registerFallbackValue(DateTime.now());
  });

  setUp(() {
    mockFirestoreService = MockFirestoreService();
    mockAuthService = MockAuthService();
    mockNutritionService = MockNutritionService();
    mockUser = MockUser();

    when(() => mockUser.uid).thenReturn('test-user-id');
    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(
      () => mockNutritionService.getCalorieGoal(any()),
    ).thenAnswer((_) async => 2000);

    final MockQuerySnapshot emptySnapshot = MockQuerySnapshot();
    when(() => emptySnapshot.docs)
        .thenReturn(<MockQueryDocumentSnapshot>[]);
    when(() => mockFirestoreService.foodsStream(any())).thenAnswer(
      (_) =>
          Stream<QuerySnapshot<Map<String, dynamic>>>.value(emptySnapshot),
    );
    when(
      () => mockFirestoreService.getUserAllergiesStream(any()),
    ).thenAnswer((_) => Stream<List<String>>.value(<String>[]));
  });

  /// Stubs [getRecipeStream] for [recipeId] so the community-reviews
  /// StreamBuilder has a document to render (with no reviews by default).
  void stubRecipeStream({
    required String recipeId,
    Map<String, dynamic> data = const <String, dynamic>{},
  }) {
    final MockDocumentSnapshot mockDoc = MockDocumentSnapshot();
    when(() => mockDoc.data()).thenReturn(data);
    when(() => mockFirestoreService.getRecipeStream(recipeId)).thenAnswer(
      (_) =>
          Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockDoc),
    );
  }

  Widget createWidgetUnderTest(Map<String, dynamic> recipe) {
    return MaterialApp(
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
      ],
      home: RecipeDetailScreen(
        recipe: recipe,
        firestoreService: mockFirestoreService,
        authService: mockAuthService,
        nutritionService: mockNutritionService,
      ),
    );
  }

  Future<void> pumpScreen(
    WidgetTester tester,
    Map<String, dynamic> recipe,
  ) async {
    await tester.pumpWidget(createWidgetUnderTest(recipe));
    await tester.pumpAndSettle();
  }

  /// Scrolls until the log-meal button is visible.
  Future<void> revealLogButton(WidgetTester tester) async {
    final Finder logButton =
        find.byKey(const ValueKey<String>('log_meal_cook_button'));
    await tester.dragUntilVisible(
      logButton,
      find.byType(CustomScrollView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
  }

  /// Stubs [nutritionLogStream] so the DailyNutritionScreen that is pushed
  /// after a successful log can render without errors.
  void stubNutritionLogStream() {
    final MockDocumentSnapshot nutritionDoc = MockDocumentSnapshot();
    when(() => nutritionDoc.exists).thenReturn(false);
    when(
      () => mockNutritionService.nutritionLogStream(
        userId: any(named: 'userId'),
        date: any(named: 'date'),
      ),
    ).thenAnswer(
      (_) =>
          Stream<DocumentSnapshot<Map<String, dynamic>>>.value(nutritionDoc),
    );
  }

  group('RecipeDetailScreen nutrition', () {
    // ── Nutrition card display ────────────────────────────────────────────

    testWidgets('renders nutrition section heading', (
      WidgetTester tester,
    ) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'salmon-bowl',
        'title': 'Grilled Salmon Bowl',
        'calories': 540,
        'protein': 42,
        'carbs': 38,
        'fat': 22,
      };
      stubRecipeStream(recipeId: 'salmon-bowl');

      await pumpScreen(tester, recipe);

      expect(find.text('Nutrition per serving'), findsOneWidget);
    });

    testWidgets('renders calorie value and all macro values', (
      WidgetTester tester,
    ) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'salmon-bowl',
        'title': 'Grilled Salmon Bowl',
        'calories': 540,
        'protein': 42,
        'carbs': 38,
        'fat': 22,
      };
      stubRecipeStream(recipeId: 'salmon-bowl');

      await pumpScreen(tester, recipe);

      expect(find.text('540'), findsOneWidget);
      expect(find.text('42g'), findsOneWidget);
      expect(find.text('38g'), findsOneWidget);
      expect(find.text('22g'), findsOneWidget);
    });

    testWidgets('renders macro labels using correct ALL-CAPS text', (
      WidgetTester tester,
    ) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'salmon-bowl',
        'title': 'Grilled Salmon Bowl',
        'calories': 540,
        'protein': 42,
        'carbs': 38,
        'fat': 22,
      };
      stubRecipeStream(recipeId: 'salmon-bowl');

      await pumpScreen(tester, recipe);

      // These come from context.tr('protein').toUpperCase() etc.
      expect(find.text('PROTEIN'), findsOneWidget);
      expect(find.text('CARBS'), findsOneWidget);
      expect(find.text('FAT'), findsOneWidget);
    });

    testWidgets('renders zero values when recipe macros are absent', (
      WidgetTester tester,
    ) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'simple-soup',
        'title': 'Simple Soup',
      };
      stubRecipeStream(recipeId: 'simple-soup');

      await pumpScreen(tester, recipe);

      expect(find.text('0'), findsOneWidget);   // calories
      expect(find.text('0g'), findsNWidgets(3)); // protein, carbs, fat
    });

    // ── Calorie goal / progress indicator ────────────────────────────────

    testWidgets('fetches calorie goal on startup for authenticated user', (
      WidgetTester tester,
    ) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'salmon-bowl',
        'title': 'Grilled Salmon Bowl',
        'calories': 540,
      };
      stubRecipeStream(recipeId: 'salmon-bowl');

      await pumpScreen(tester, recipe);

      verify(() => mockNutritionService.getCalorieGoal('test-user-id'))
          .called(1);
    });

    testWidgets('skips calorie goal fetch when user is signed out', (
      WidgetTester tester,
    ) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'salmon-bowl',
        'title': 'Grilled Salmon Bowl',
        'calories': 540,
      };
      when(() => mockAuthService.currentUser).thenReturn(null);
      stubRecipeStream(recipeId: 'salmon-bowl');

      await pumpScreen(tester, recipe);

      verifyNever(() => mockNutritionService.getCalorieGoal(any()));
    });

    testWidgets('progress indicator value equals calories / goal (clamped)', (
      WidgetTester tester,
    ) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'power-bowl',
        'title': 'Power Bowl',
        'calories': 600,
      };
      when(
        () => mockNutritionService.getCalorieGoal('test-user-id'),
      ).thenAnswer((_) async => 1200);
      stubRecipeStream(recipeId: 'power-bowl');

      await pumpScreen(tester, recipe);

      final CircularProgressIndicator indicator =
          tester.widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator).first,
          );
      expect(indicator.value, 0.5);
    });

    testWidgets('clamps progress indicator to 1.0 when calories exceed goal', (
      WidgetTester tester,
    ) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'mega-meal',
        'title': 'Mega Meal',
        'calories': 2500,
      };
      stubRecipeStream(recipeId: 'mega-meal');

      await pumpScreen(tester, recipe);

      final CircularProgressIndicator indicator =
          tester.widget<CircularProgressIndicator>(
            find.byType(CircularProgressIndicator).first,
          );
      expect(indicator.value, 1.0);
    });

    testWidgets('still renders nutrition section when goal fetch throws', (
      WidgetTester tester,
    ) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'salmon-bowl',
        'title': 'Grilled Salmon Bowl',
        'calories': 540,
      };
      when(() => mockNutritionService.getCalorieGoal(any()))
          .thenThrow(Exception('boom'));
      stubRecipeStream(recipeId: 'salmon-bowl');

      await pumpScreen(tester, recipe);

      expect(find.text('Nutrition per serving'), findsOneWidget);
      expect(find.text('540'), findsOneWidget);
    });

    // ── Log Meal button ───────────────────────────────────────────────────

    testWidgets('log meal button is visible after scrolling', (
      WidgetTester tester,
    ) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'salmon-bowl',
        'title': 'Grilled Salmon Bowl',
        'calories': 540,
      };
      stubRecipeStream(recipeId: 'salmon-bowl');

      await pumpScreen(tester, recipe);
      await revealLogButton(tester);

      expect(
        find.byKey(const ValueKey<String>('log_meal_cook_button')),
        findsOneWidget,
      );
      expect(find.text('Log Meal & Cook'), findsOneWidget);
    });

    testWidgets('tapping log meal logs the meal and navigates to nutrition screen',
        (WidgetTester tester) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'salmon-bowl',
        'title': 'Grilled Salmon Bowl',
        'category': 'Fish',
        'calories': 540,
        'protein': 42,
        'carbs': 38,
        'fat': 22,
      };
      stubRecipeStream(recipeId: 'salmon-bowl');
      stubNutritionLogStream();

      when(
        () => mockNutritionService.logMeal(
          userId: any(named: 'userId'),
          recipeTitle: any(named: 'recipeTitle'),
          category: any(named: 'category'),
          calories: any(named: 'calories'),
          protein: any(named: 'protein'),
          carbs: any(named: 'carbs'),
          fat: any(named: 'fat'),
        ),
      ).thenAnswer((_) async {});

      await pumpScreen(tester, recipe);
      await revealLogButton(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('log_meal_cook_button')),
      );
      await tester.pumpAndSettle();

      verify(
        () => mockNutritionService.logMeal(
          userId: 'test-user-id',
          recipeTitle: 'Grilled Salmon Bowl',
          category: 'Fish',
          calories: 540,
          protein: 42,
          carbs: 38,
          fat: 22,
        ),
      ).called(1);
      expect(find.byType(DailyNutritionScreen), findsOneWidget);
      expect(find.text('Meal logged successfully!'), findsOneWidget);
    });

    testWidgets('uses default values when recipe nutrition fields are missing',
        (WidgetTester tester) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'fallback-recipe',
      };
      stubRecipeStream(recipeId: 'fallback-recipe');
      stubNutritionLogStream();

      when(
        () => mockNutritionService.logMeal(
          userId: any(named: 'userId'),
          recipeTitle: any(named: 'recipeTitle'),
          category: any(named: 'category'),
          calories: any(named: 'calories'),
          protein: any(named: 'protein'),
          carbs: any(named: 'carbs'),
          fat: any(named: 'fat'),
        ),
      ).thenAnswer((_) async {});

      await pumpScreen(tester, recipe);
      await revealLogButton(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('log_meal_cook_button')),
      );
      await tester.pumpAndSettle();

      verify(
        () => mockNutritionService.logMeal(
          userId: 'test-user-id',
          recipeTitle: 'Meal',
          category: 'General',
          calories: 0,
          protein: 0,
          carbs: 0,
          fat: 0,
        ),
      ).called(1);
    });

    testWidgets('shows sign-in message instead of logging when signed out', (
      WidgetTester tester,
    ) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'salmon-bowl',
        'title': 'Grilled Salmon Bowl',
        'calories': 540,
      };
      when(() => mockAuthService.currentUser).thenReturn(null);
      stubRecipeStream(recipeId: 'salmon-bowl');

      await pumpScreen(tester, recipe);
      await revealLogButton(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('log_meal_cook_button')),
      );
      await tester.pumpAndSettle();

      verifyNever(
        () => mockNutritionService.logMeal(
          userId: any(named: 'userId'),
          recipeTitle: any(named: 'recipeTitle'),
          category: any(named: 'category'),
          calories: any(named: 'calories'),
          protein: any(named: 'protein'),
          carbs: any(named: 'carbs'),
          fat: any(named: 'fat'),
        ),
      );
      expect(find.text('Please sign in to get suggestions'), findsOneWidget);
    });

    testWidgets('shows error snackbar and does not navigate when logging fails',
        (WidgetTester tester) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'salmon-bowl',
        'title': 'Grilled Salmon Bowl',
        'category': 'Fish',
        'calories': 540,
      };
      stubRecipeStream(recipeId: 'salmon-bowl');

      when(
        () => mockNutritionService.logMeal(
          userId: any(named: 'userId'),
          recipeTitle: any(named: 'recipeTitle'),
          category: any(named: 'category'),
          calories: any(named: 'calories'),
          protein: any(named: 'protein'),
          carbs: any(named: 'carbs'),
          fat: any(named: 'fat'),
        ),
      ).thenThrow(Exception('network down'));

      await pumpScreen(tester, recipe);
      await revealLogButton(tester);
      await tester.tap(
        find.byKey(const ValueKey<String>('log_meal_cook_button')),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Failed to log meal: Exception: network down'),
        findsOneWidget,
      );
      expect(find.byType(DailyNutritionScreen), findsNothing);
    });
  });
}