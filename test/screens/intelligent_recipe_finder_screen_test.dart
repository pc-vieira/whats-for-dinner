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
}
