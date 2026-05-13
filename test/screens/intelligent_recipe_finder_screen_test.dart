import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/intelligent_recipe_finder_screen.dart';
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
      theme: ThemeData.dark(),
      home: IntelligentRecipeFinderScreen(
        firestoreService: mockFirestoreService,
        authService: mockAuthService,
      ),
    );
  }

  testWidgets('should display loading indicator initially', (tester) async {
    // We don't complete the futures yet
    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) => Future.delayed(const Duration(seconds: 1), () => []));
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) => Future.delayed(const Duration(seconds: 1), () => []));

    await tester.pumpWidget(createWidgetUnderTest());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle(); // Clear pending futures
  });

  testWidgets('should display recipes when suggestions are loaded', (
    tester,
  ) async {
    final mockRecipes = [
      {
        'id': 'r1',
        'title': 'Test Pasta',
        'ingredients': ['Pasta', 'Tomato'],
        'matchingCount': 2,
        'averageRating': 4.5,
      },
    ];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => mockRecipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => []);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('Test Pasta'), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
  });

  testWidgets('should display expiring ingredients warning if present', (
    tester,
  ) async {
    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => []);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => ['Milk']);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('SMART INGREDIENT MATCH'), findsOneWidget);
    expect(find.textContaining('Milk'), findsOneWidget);
  });

  testWidgets('should display error message on failure', (tester) async {
    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenThrow(Exception('Firestore error'));

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.textContaining('Firestore error'), findsOneWidget);
  });

  testWidgets('displays error when user is not logged in', (
    WidgetTester tester,
  ) async {
    when(() => mockAuthService.currentUser).thenReturn(null);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('Please sign in to get suggestions'), findsOneWidget);
  });

  testWidgets('displays correct number of recipe cards', (
    WidgetTester tester,
  ) async {
    final recipes = [
      {
        'title': 'R1',
        'ingredients': ['I1'],
      },
      {
        'title': 'R2',
        'ingredients': ['I2'],
      },
      {
        'title': 'R3',
        'ingredients': ['I3'],
      },
    ];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => recipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => []);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('R1'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('R2'), findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('R3'), findsOneWidget);

    expect(find.text('View Details'), findsAtLeastNWidgets(1));
  });

  testWidgets('navigates to RecipeDetailScreen on tap', (
    WidgetTester tester,
  ) async {
    final recipes = [
      {
        'title': 'R1',
        'ingredients': ['I1'],
      },
    ];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => recipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => []);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    final viewDetails = find.text('View Details');
    await tester.ensureVisible(viewDetails);
    await tester.tap(viewDetails);
    await tester.pumpAndSettle();

    expect(find.byType(RecipeDetailScreen), findsOneWidget);
    expect(find.text('Ingredient Breakdown'), findsOneWidget);
  });

  testWidgets('displays "USE FIRST" badge for expiring ingredients', (
    WidgetTester tester,
  ) async {
    final recipes = [
      {
        'title': 'Expiring Recipe',
        'ingredients': ['Milk'],
      },
    ];
    final expiring = ['Milk'];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => recipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => expiring);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('USE FIRST'), findsOneWidget);
  });

  testWidgets(
    'does not display "USE FIRST" badge for non-expiring ingredients',
    (WidgetTester tester) async {
      final recipes = [
        {
          'title': 'Fresh Recipe',
          'ingredients': ['Bread'],
        },
      ];
      final expiring = ['Milk'];

      when(
        () => mockFirestoreService.getSuggestedRecipes(any()),
      ).thenAnswer((_) async => recipes);
      when(
        () => mockFirestoreService.getExpiringIngredients(any()),
      ).thenAnswer((_) async => expiring);

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      expect(find.text('USE FIRST'), findsNothing);
    },
  );

  testWidgets('displays generic error message when service fails', (
    WidgetTester tester,
  ) async {
    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenThrow(Exception('Firestore failed'));

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.textContaining('Error loading suggestions'), findsOneWidget);
  });

  testWidgets('displays recipe category and prep time', (
    WidgetTester tester,
  ) async {
    final recipes = [
      {
        'title': 'Test Recipe',
        'ingredients': ['I1'],
        'prepTime': 45,
        'category': 'Lunch',
      },
    ];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => recipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => []);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('45 min'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
  });

  testWidgets('search bar is present and interactable', (
    WidgetTester tester,
  ) async {
    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => []);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => []);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    final searchBar = find.byType(TextField);
    expect(searchBar, findsOneWidget);

    await tester.enterText(searchBar, 'Pasta');
    expect(find.text('Pasta'), findsOneWidget);
  });

  testWidgets('handles missing fields in recipe map gracefully', (
    WidgetTester tester,
  ) async {
    final recipes = [
      {
        // Missing title, prepTime, etc.
        'ingredients': ['I1'],
      },
    ];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => recipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => []);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('Unknown Recipe'), findsOneWidget);
    expect(find.text('20 min'), findsOneWidget); // Default value
    expect(find.text('Main'), findsOneWidget); // Default value
  });
}
