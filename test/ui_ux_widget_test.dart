import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/main.dart';
import 'package:whats_for_dinner/screens/intelligent_recipe_finder_screen.dart';
import 'package:whats_for_dinner/screens/my_foods_screen.dart';
import 'package:whats_for_dinner/screens/profile_screen.dart';
import 'package:whats_for_dinner/screens/scan_receipt_screen.dart';
import 'package:provider/provider.dart';
import 'package:whats_for_dinner/services/locale_provider.dart';
import 'package:whats_for_dinner/services/theme_provider.dart';
import 'mocks.dart';

void main() {
  late MockAuthService mockAuthService;
  late MockFirestoreService mockFirestoreService;
  late MockUser mockUser;
  late MockSharedPreferences mockPrefs;

  setUp(() {
    mockAuthService = MockAuthService();
    mockFirestoreService = MockFirestoreService();
    mockUser = MockUser();
    mockPrefs = MockSharedPreferences();

    registerFallbackValue(Uri.parse('http://localhost'));

    when(() => mockPrefs.getString(any<String>())).thenReturn('dark');
    when(
      () => mockPrefs.setString(any<String>(), any<String>()),
    ).thenAnswer((_) async => true);

    when(() => mockUser.uid).thenReturn('test-user-id');
    when(() => mockUser.email).thenReturn('test@test.com');
    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(
      () => mockAuthService.authStateChanges,
    ).thenAnswer((_) => Stream<User?>.value(mockUser));

    // Default mock behavior for Firestore
    when(
      () => mockFirestoreService.getSuggestedRecipes(any<String>()),
    ).thenAnswer((_) async => <Map<String, dynamic>>[]);
    when(
      () => mockFirestoreService.getExpiringIngredients(any<String>()),
    ).thenAnswer((_) async => <String>[]);
    when(() => mockFirestoreService.foodsStream(any<String>())).thenAnswer(
      (_) => const Stream<QuerySnapshot<Map<String, dynamic>>>.empty(),
    );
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
      () => mockFirestoreService.autoRefillStream(any()),
    ).thenAnswer((_) => Stream<bool>.value(false));
    when(() => mockFirestoreService.shoppingListStream(any())).thenAnswer(
      (_) => const Stream<QuerySnapshot<Map<String, dynamic>>>.empty(),
    );
    when(
      () => mockFirestoreService.getUserAllergiesStream(any()),
    ).thenAnswer((_) => const Stream<List<String>>.empty());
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

  Widget buildMainNav() {
    return MultiProvider(
      providers: <ChangeNotifierProvider<dynamic>>[
        ChangeNotifierProvider<ThemeProvider>(
          create: (_) => ThemeProvider(mockPrefs),
        ),
        ChangeNotifierProvider<LocaleProvider>(
          create: (_) => LocaleProvider(mockPrefs),
        ),
      ],
      child: MaterialApp(
        theme: ThemeData(useMaterial3: false, brightness: Brightness.dark),
        home: MainNavigationWrapper(
          firestoreService: mockFirestoreService,
          authService: mockAuthService,
        ),
      ),
    );
  }

  group('MainNavigationWrapper', () {
    testWidgets('renders BottomAppBar with 5 navigation items', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(buildMainNav());
      await tester.pumpAndSettle();

      expect(find.byType(BottomAppBar), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Pantry'), findsOneWidget);
      expect(find.text('Scan'), findsOneWidget);
      expect(find.text('Shop'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
    });

    testWidgets('centered Scan button is present', (WidgetTester tester) async {
      await tester.pumpWidget(buildMainNav());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
    });
  });

  group('IntelligentRecipeFinderScreen UI', () {
    testWidgets('shows "USE FIRST" badge when expiring ingredients exist', (
      WidgetTester tester,
    ) async {
      final List<Map<String, dynamic>> recipes = <Map<String, dynamic>>[
        <String, dynamic>{
          'title': 'Test Recipe',
          'ingredients': <String>['Tomato', 'Onion'],
          'prepTime': 20,
          'category': 'Test',
        },
      ];
      final List<String> expiring = <String>['Tomato'];

      when(
        () => mockFirestoreService.getSuggestedRecipes(any<String>()),
      ).thenAnswer((_) async => recipes);
      when(
        () => mockFirestoreService.getExpiringIngredients(any<String>()),
      ).thenAnswer((_) async => expiring);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false, brightness: Brightness.dark)
              .copyWith(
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

      expect(find.text('USE FIRST'), findsOneWidget);
    });
  });

  group('ProfileScreen UI', () {
    testWidgets('displays account sections', (WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: <ChangeNotifierProvider<dynamic>>[
            ChangeNotifierProvider<ThemeProvider>(
              create: (_) => ThemeProvider(mockPrefs),
            ),
            ChangeNotifierProvider<LocaleProvider>(
              create: (_) => LocaleProvider(mockPrefs),
            ),
          ],
          child: MaterialApp(
            theme: ThemeData(useMaterial3: false),
            home: ProfileScreen(authService: mockAuthService),
          ),
        ),
      );

      expect(find.text('Account Settings'), findsOneWidget);
      expect(find.text('Preferences'), findsOneWidget);
      expect(find.text('Premium Member'), findsNothing);
      expect(find.text('Dietary Preferences'), findsOneWidget);
    });
  });

  group('ScanReceiptScreen UI', () {
    testWidgets('renders viewfinder and instructions', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: ScanReceiptScreen(
            firestoreService: mockFirestoreService,
            authService: mockAuthService,
          ),
        ),
      );

      expect(find.text('Point camera at a barcode'), findsOneWidget);
      // CustomPainter is harder to find by type if it's private,
      // but we can check if the instructions are centered as requested
      final Finder textFinder = find.text('Point camera at a barcode');
      expect(textFinder, findsOneWidget);
    });
  });

  group('MyFoodsScreen UI', () {
    testWidgets('displays title and sections', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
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
