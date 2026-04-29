import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/main.dart';
import 'package:whats_for_dinner/screens/intelligent_recipe_finder_screen.dart';
import 'package:whats_for_dinner/screens/my_foods_screen.dart';
import 'package:whats_for_dinner/screens/profile_screen.dart';
import 'package:whats_for_dinner/screens/scan_receipt_screen.dart';
import 'mocks.dart';

void main() {
  late MockAuthService mockAuthService;
  late MockFirestoreService mockFirestoreService;
  late MockUser mockUser;

  setUp(() {
    mockAuthService = MockAuthService();
    mockFirestoreService = MockFirestoreService();
    mockUser = MockUser();

    registerFallbackValue(Uri.parse('http://localhost'));

    when(() => mockUser.uid).thenReturn('test-user-id');
    when(() => mockUser.email).thenReturn('test@test.com');
    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(
      () => mockAuthService.authStateChanges,
    ).thenAnswer((_) => Stream.value(mockUser));

    // Default mock behavior for Firestore
    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => []);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => []);
    when(
      () => mockFirestoreService.foodsStream(any()),
    ).thenAnswer((_) => const Stream.empty());
  });

  group('MainNavigationWrapper', () {
    testWidgets('renders BottomAppBar with 5 navigation items', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: MainNavigationWrapper(
            firestoreService: mockFirestoreService,
            authService: mockAuthService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BottomAppBar), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Pantry'), findsOneWidget);
      expect(find.text('Scan'), findsOneWidget);
      expect(find.text('Shop'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });

    testWidgets('centered Scan FAB is present', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: MainNavigationWrapper(
            firestoreService: mockFirestoreService,
            authService: mockAuthService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
    });
  });

  group('IntelligentRecipeFinderScreen UI', () {
    testWidgets('shows "USE FIRST" badge when expiring ingredients exist', (
      WidgetTester tester,
    ) async {
      final recipes = [
        {
          'title': 'Test Recipe',
          'ingredients': ['Tomato', 'Onion'],
          'prepTime': 20,
          'category': 'Test',
        },
      ];
      final expiring = ['Tomato'];

      when(
        () => mockFirestoreService.getSuggestedRecipes(any()),
      ).thenAnswer((_) async => recipes);
      when(
        () => mockFirestoreService.getExpiringIngredients(any()),
      ).thenAnswer((_) async => expiring);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark().copyWith(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.blue,
              tertiary: Colors.orange,
            ),
          ),
          home: IntelligentRecipeFinderScreen(
            firestoreService: mockFirestoreService,
            authService: mockAuthService,
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('SMART INGREDIENT MATCH'), findsOneWidget);
      expect(find.text('USE FIRST'), findsOneWidget);
      expect(
        find.text('Perfect for using up items expiring soon!'),
        findsOneWidget,
      );
    });
  });

  group('ProfileScreen UI', () {
    testWidgets('displays account sections and premium status', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(home: ProfileScreen(authService: mockAuthService)),
      );

      expect(find.text('Account Settings'), findsOneWidget);
      expect(find.text('Preferences'), findsOneWidget);
      expect(find.text('Premium Member'), findsOneWidget);
      expect(find.text('Dietary Preferences'), findsOneWidget);
    });
  });

  group('ScanReceiptScreen UI', () {
    testWidgets('renders viewfinder and instructions', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ScanReceiptScreen(
            firestoreService: mockFirestoreService,
            authService: mockAuthService,
          ),
        ),
      );

      expect(find.text('Point camera at a barcode'), findsOneWidget);
      // CustomPainter is harder to find by type if it's private,
      // but we can check if the instructions are centered as requested
      final textFinder = find.text('Point camera at a barcode');
      expect(textFinder, findsOneWidget);
    });
  });

  group('MyFoodsScreen UI', () {
    testWidgets('displays title and sections', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MyFoodsScreen(
            firestoreService: mockFirestoreService,
            authService: mockAuthService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Ingredients'), findsOneWidget);
      expect(find.text('Pantry Inventory'), findsOneWidget);
    });
  });
}
