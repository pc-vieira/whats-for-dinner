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

    when(() => mockUser.uid).thenReturn('test-user-id');
    when(() => mockAuthService.currentUser).thenReturn(mockUser);
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple, brightness: Brightness.dark),
      ),
      home: IntelligentRecipeFinderScreen(
        firestoreService: mockFirestoreService,
        authService: mockAuthService,
      ),
    );
  }

  testWidgets('displays loading indicator initially', (WidgetTester tester) async {
    // We need to return a future that doesn't complete immediately
    when(() => mockFirestoreService.getSuggestedRecipes(any()))
        .thenAnswer((_) async {
          await Future.delayed(const Duration(seconds: 1));
          return [];
        });
    when(() => mockFirestoreService.getExpiringIngredients(any()))
        .thenAnswer((_) async => []);

    await tester.pumpWidget(createWidgetUnderTest());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    
    // Cleanup
    await tester.pumpAndSettle();
  });

  testWidgets('displays recipes and expiring match section', (WidgetTester tester) async {
    final recipes = [
      {
        'title': 'Chicken Curry',
        'ingredients': ['Chicken', 'Rice'],
        'imageUrl': null,
        'prepTime': 30,
        'category': 'Dinner',
      }
    ];
    final expiring = ['Chicken'];

    when(() => mockFirestoreService.getSuggestedRecipes(any()))
        .thenAnswer((_) async => recipes);
    when(() => mockFirestoreService.getExpiringIngredients(any()))
        .thenAnswer((_) async => expiring);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('Chicken Curry'), findsOneWidget);
    expect(find.text('SMART INGREDIENT MATCH'), findsOneWidget);
    expect(find.textContaining('Chicken (expires soon)'), findsOneWidget);
    expect(find.text('USE FIRST'), findsOneWidget);
  });

  testWidgets('displays empty state when no recipes found', (WidgetTester tester) async {
    when(() => mockFirestoreService.getSuggestedRecipes(any()))
        .thenAnswer((_) async => []);
    when(() => mockFirestoreService.getExpiringIngredients(any()))
        .thenAnswer((_) async => []);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('No recipes found matching your pantry.'), findsOneWidget);
    expect(find.text('SMART INGREDIENT MATCH'), findsNothing);
  });

  testWidgets('displays error when user is not logged in', (WidgetTester tester) async {
    when(() => mockAuthService.currentUser).thenReturn(null);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('Please sign in to get suggestions'), findsOneWidget);
  });
}
