// ignore_for_file: subtype_of_sealed_class
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/intelligent_recipe_finder_screen.dart';
import 'package:whats_for_dinner/screens/recipe_detail_screen.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';

class MockFirestoreService extends Mock implements FirestoreService {}

class MockAuthService extends Mock implements AuthService {}

class MockUser extends Mock implements User {}

class MockCollectionReference extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

class MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

class MockQueryDocumentSnapshot extends Mock
    implements QueryDocumentSnapshot<Map<String, dynamic>> {}

class MockDocumentSnapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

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

    final MockCollectionReference mockRecipesCollection =
        MockCollectionReference();
    final MockQuerySnapshot mockRecipesSnapshot = MockQuerySnapshot();
    when(() => mockFirestoreService.recipes).thenReturn(mockRecipesCollection);
    when(
      () => mockRecipesCollection.get(),
    ).thenAnswer((_) async => mockRecipesSnapshot);
    when(
      () => mockRecipesSnapshot.docs,
    ).thenReturn(<QueryDocumentSnapshot<Map<String, dynamic>>>[]);
    when(
      () => mockFirestoreService.getUserAllergiesStream(any()),
    ).thenAnswer((_) => Stream<List<String>>.value(<String>[]));
    when(() => mockFirestoreService.foodsStream(any<String>())).thenAnswer(
      (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(
        mockRecipesSnapshot,
      ),
    );
    when(() => mockFirestoreService.shoppingListStream(any())).thenAnswer(
      (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(
        mockRecipesSnapshot,
      ),
    );
    when(() => mockFirestoreService.recipesStream()).thenAnswer(
      (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(
        mockRecipesSnapshot,
      ),
    );

    final MockDocumentSnapshot mockPrefsSnapshot = MockDocumentSnapshot();
    when(() => mockPrefsSnapshot.data()).thenReturn(<String, dynamic>{
      'expirationReminders': false,
      'notifyBeforeDays': 3,
    });

    when(() => mockFirestoreService.userPrefsStream(any<String>())).thenAnswer(
      (_) => Stream<DocumentSnapshot<Map<String, dynamic>>>.value(
        mockPrefsSnapshot,
      ),
    );

    when(
      () => mockFirestoreService.getExpiringFoods(any<String>(), any<int>()),
    ).thenAnswer((_) async => <Map<String, dynamic>>[]);
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      theme: ThemeData(useMaterial3: false, brightness: Brightness.dark),
      home: IntelligentRecipeFinderScreen(
        firestoreService: mockFirestoreService,
        authService: mockAuthService,
      ),
    );
  }

  testWidgets('should display loading indicator initially', (
    WidgetTester tester,
  ) async {
    // We don't complete the futures yet
    when(
      () => mockFirestoreService.getSuggestedRecipes(any<String>()),
    ).thenAnswer(
      (_) => Future<List<Map<String, dynamic>>>.delayed(
        const Duration(seconds: 1),
        () => <Map<String, dynamic>>[],
      ),
    );
    when(
      () => mockFirestoreService.getExpiringIngredients(any<String>()),
    ).thenAnswer(
      (_) => Future<List<String>>.delayed(
        const Duration(seconds: 1),
        () => <String>[],
      ),
    );

    await tester.pumpWidget(createWidgetUnderTest());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle(); // Clear pending futures
  });

  testWidgets('should display recipes when suggestions are loaded', (
    WidgetTester tester,
  ) async {
    final List<Map<String, dynamic>> mockRecipes = <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'r1',
        'title': 'Test Pasta',
        'ingredients': <String>['Pasta', 'Tomato'],
        'matchingCount': 2,
        'averageRating': 4.5,
      },
    ];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any<String>()),
    ).thenAnswer((_) async => mockRecipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any<String>()),
    ).thenAnswer((_) async => <String>[]);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('Test Pasta'), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
  });

  testWidgets('should display expiring ingredients warning if present', (
    WidgetTester tester,
  ) async {
    final DateTime expDate = DateTime.now().add(const Duration(days: 2));
    when(
      () => mockFirestoreService.getSuggestedRecipes(any<String>()),
    ).thenAnswer((_) async => <Map<String, dynamic>>[]);
    when(
      () => mockFirestoreService.getExpiringIngredients(any<String>()),
    ).thenAnswer((_) async => <String>['Milk']);
    when(
      () => mockFirestoreService.getExpiringFoods(any<String>(), any<int>()),
    ).thenAnswer(
      (_) async => <Map<String, dynamic>>[
        <String, dynamic>{'name': 'Milk', 'expirationDate': expDate},
      ],
    );

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('ITEMS EXPIRING SOON'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (Widget widget) =>
            widget is RichText && widget.text.toPlainText().contains('Milk'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('should display error message on failure', (
    WidgetTester tester,
  ) async {
    when(
      () => mockFirestoreService.getSuggestedRecipes(any<String>()),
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
    final List<Map<String, dynamic>> recipes = <Map<String, dynamic>>[
      <String, dynamic>{
        'title': 'R1',
        'ingredients': <String>['I1'],
        'matchingCount': 1,
      },
      <String, dynamic>{
        'title': 'R2',
        'ingredients': <String>['I2'],
        'matchingCount': 1,
      },
      <String, dynamic>{
        'title': 'R3',
        'ingredients': <String>['I3'],
        'matchingCount': 1,
      },
    ];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any<String>()),
    ).thenAnswer((_) async => recipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any<String>()),
    ).thenAnswer((_) async => <String>[]);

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
    final List<Map<String, dynamic>> recipes = <Map<String, dynamic>>[
      <String, dynamic>{
        'title': 'R1',
        'ingredients': <String>['I1'],
        'matchingCount': 1,
      },
    ];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any<String>()),
    ).thenAnswer((_) async => recipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any<String>()),
    ).thenAnswer((_) async => <String>[]);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    final Finder viewDetails = find.text('View Details');
    await tester.ensureVisible(viewDetails);
    await tester.tap(viewDetails);
    await tester.pumpAndSettle();

    expect(find.byType(RecipeDetailScreen), findsOneWidget);
    expect(find.text('Ingredient Breakdown'), findsOneWidget);
  });

  testWidgets('displays "USE FIRST" badge for expiring ingredients', (
    WidgetTester tester,
  ) async {
    final List<Map<String, dynamic>> recipes = <Map<String, dynamic>>[
      <String, dynamic>{
        'title': 'Expiring Recipe',
        'ingredients': <String>['Milk'],
        'matchingCount': 1,
      },
    ];
    final List<String> expiring = <String>['Milk'];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any<String>()),
    ).thenAnswer((_) async => recipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any<String>()),
    ).thenAnswer((_) async => expiring);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('USE FIRST'), findsOneWidget);
  });

  testWidgets(
    'does not display "USE FIRST" badge for non-expiring ingredients',
    (WidgetTester tester) async {
      final List<Map<String, dynamic>> recipes = <Map<String, dynamic>>[
        <String, dynamic>{
          'title': 'Fresh Recipe',
          'ingredients': <String>['Bread'],
          'matchingCount': 1,
        },
      ];
      final List<String> expiring = <String>['Milk'];

      when(
        () => mockFirestoreService.getSuggestedRecipes(any<String>()),
      ).thenAnswer((_) async => recipes);
      when(
        () => mockFirestoreService.getExpiringIngredients(any<String>()),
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
      () => mockFirestoreService.getSuggestedRecipes(any<String>()),
    ).thenThrow(Exception('Firestore failed'));

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.textContaining('Error loading suggestions'), findsOneWidget);
  });

  testWidgets('displays recipe category and prep time', (
    WidgetTester tester,
  ) async {
    final List<Map<String, dynamic>> recipes = <Map<String, dynamic>>[
      <String, dynamic>{
        'title': 'Test Recipe',
        'ingredients': <String>['I1'],
        'prepTime': 45,
        'category': 'Lunch',
        'matchingCount': 1,
      },
    ];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any<String>()),
    ).thenAnswer((_) async => recipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any<String>()),
    ).thenAnswer((_) async => <String>[]);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('45 min'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);
  });

  testWidgets('search bar is present and interactable', (
    WidgetTester tester,
  ) async {
    when(
      () => mockFirestoreService.getSuggestedRecipes(any<String>()),
    ).thenAnswer((_) async => <Map<String, dynamic>>[]);
    when(
      () => mockFirestoreService.getExpiringIngredients(any<String>()),
    ).thenAnswer((_) async => <String>[]);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    final Finder searchBar = find.byType(TextField);
    expect(searchBar, findsOneWidget);

    await tester.enterText(searchBar, 'Pasta');
    expect(find.text('Pasta'), findsOneWidget);
  });

  testWidgets('handles missing fields in recipe map gracefully', (
    WidgetTester tester,
  ) async {
    final List<Map<String, dynamic>> recipes = <Map<String, dynamic>>[
      <String, dynamic>{
        // Missing title, prepTime, etc.
        'ingredients': <String>['I1'],
        'matchingCount': 1,
      },
    ];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any<String>()),
    ).thenAnswer((_) async => recipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any<String>()),
    ).thenAnswer((_) async => <String>[]);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('Unknown Recipe'), findsOneWidget);
    expect(find.text('20 min'), findsOneWidget); // Default value
    expect(find.text('Main'), findsOneWidget); // Default value
  });
}
