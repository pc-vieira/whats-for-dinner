import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/recipe_detail_screen.dart';
import 'package:whats_for_dinner/screens/daily_nutrition_screen.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/nutrition_service.dart';
import 'package:whats_for_dinner/services/app_localizations.dart';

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

    final MockQuerySnapshot emptySnapshot = MockQuerySnapshot();
    when(() => emptySnapshot.docs).thenReturn(<MockQueryDocumentSnapshot>[]);
    when(() => mockFirestoreService.foodsStream(any())).thenAnswer(
      (Invocation _) =>
          Stream<QuerySnapshot<Map<String, dynamic>>>.value(emptySnapshot),
    );
    when(
      () => mockFirestoreService.getUserAllergiesStream(any()),
    ).thenAnswer((Invocation _) => Stream<List<String>>.value(<String>[]));
  });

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

  testWidgets('renders recipe nutrition card and breakdown', (WidgetTester tester) async {
    final Map<String, dynamic> recipe = <String, dynamic>{
      'id': 'salmon-bowl',
      'title': 'Grilled Salmon Bowl',
      'calories': 540,
      'protein': 42,
      'carbs': 38,
      'fat': 22,
    };

    final MockDocumentSnapshot mockDoc = MockDocumentSnapshot();
    when(() => mockDoc.data()).thenReturn(<String, dynamic>{});
    when(() => mockFirestoreService.getRecipeStream('salmon-bowl')).thenAnswer(
      (_) => Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockDoc),
    );

    await tester.pumpWidget(createWidgetUnderTest(recipe));
    await tester.pumpAndSettle();

    expect(find.text('Nutrition per serving'), findsOneWidget);
    expect(find.text('TOTAL CALORIES'), findsOneWidget);
    expect(find.text('540'), findsOneWidget);
    expect(find.text('PROTEIN'), findsOneWidget);
    expect(find.text('42g'), findsOneWidget);
    expect(find.text('CARBS'), findsOneWidget);
    expect(find.text('38g'), findsOneWidget);
    expect(find.text('FAT'), findsOneWidget);
    expect(find.text('22g'), findsOneWidget);

    final Finder logButton = find.byKey(const ValueKey<String>('log_meal_cook_button'));
    await tester.dragUntilVisible(
      logButton,
      find.byType(CustomScrollView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();

    expect(logButton, findsOneWidget);
  });

  testWidgets('tapping Log Meal & Cook logs meal and navigates', (WidgetTester tester) async {
    final Map<String, dynamic> recipe = <String, dynamic>{
      'id': 'salmon-bowl',
      'title': 'Grilled Salmon Bowl',
      'category': 'Fish',
      'calories': 540,
      'protein': 42,
      'carbs': 38,
      'fat': 22,
    };

    final MockDocumentSnapshot mockDoc = MockDocumentSnapshot();
    when(() => mockDoc.data()).thenReturn(<String, dynamic>{});
    when(() => mockFirestoreService.getRecipeStream('salmon-bowl')).thenAnswer(
      (_) => Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockDoc),
    );

    when(() => mockNutritionService.logMeal(
      userId: any(named: 'userId'),
      recipeTitle: any(named: 'recipeTitle'),
      category: any(named: 'category'),
      calories: any(named: 'calories'),
      protein: any(named: 'protein'),
      carbs: any(named: 'carbs'),
      fat: any(named: 'fat'),
    )).thenAnswer((_) async => {});

    when(() => mockNutritionService.nutritionLogStream(
      userId: any(named: 'userId'),
      date: any(named: 'date'),
    )).thenAnswer((_) => Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockDoc));
    when(() => mockNutritionService.getCalorieGoal(any())).thenAnswer((_) async => 2000);
    when(() => mockDoc.exists).thenReturn(false);

    await tester.pumpWidget(createWidgetUnderTest(recipe));
    await tester.pumpAndSettle();

    final Finder logButton = find.byKey(const ValueKey<String>('log_meal_cook_button'));
    await tester.dragUntilVisible(
      logButton,
      find.byType(CustomScrollView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();

    await tester.tap(logButton);
    await tester.pumpAndSettle();

    verify(() => mockNutritionService.logMeal(
      userId: 'test-user-id',
      recipeTitle: 'Grilled Salmon Bowl',
      category: 'Fish',
      calories: 540,
      protein: 42,
      carbs: 38,
      fat: 22,
    )).called(1);

    expect(find.byType(DailyNutritionScreen), findsOneWidget);
  });
}
