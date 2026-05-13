import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/intelligent_recipe_finder_screen.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:whats_for_dinner/screens/recipe_detail_screen.dart';

class MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return MockHttpClient();
  }
}

class MockHttpClient extends Mock implements HttpClient {
  @override
  Future<HttpClientRequest> getUrl(Uri url) {
    return Future<HttpClientRequest>.value(MockHttpClientRequest());
  }
}

class MockHttpClientRequest extends Mock implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() {
    return Future<HttpClientResponse>.value(MockHttpClientResponse());
  }
}

class MockHttpClientResponse extends Mock implements HttpClientResponse {
  @override
  int get statusCode => 200;

  @override
  int get contentLength => 0;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable(<List<int>>[
      <int>[
        0x47,
        0x49,
        0x46,
        0x38,
        0x39,
        0x61,
        0x01,
        0x00,
        0x01,
        0x00,
        0x80,
        0x00,
        0x00,
        0xff,
        0xff,
        0xff,
        0x00,
        0x00,
        0x00,
        0x21,
        0xf9,
        0x04,
        0x01,
        0x00,
        0x00,
        0x00,
        0x00,
        0x2c,
        0x00,
        0x00,
        0x00,
        0x00,
        0x01,
        0x00,
        0x01,
        0x00,
        0x00,
        0x02,
        0x02,
        0x44,
        0x01,
        0x00,
        0x3b,
      ],
    ]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

class MockFirestoreService extends Mock implements FirestoreService {}

class MockAuthService extends Mock implements AuthService {}

class MockUser extends Mock implements User {}

void main() {
  setUpAll(() {
    HttpOverrides.global = MockHttpOverrides();
    registerFallbackValue(Uri());
  });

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
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
      ),
      home: IntelligentRecipeFinderScreen(
        firestoreService: mockFirestoreService,
        authService: mockAuthService,
      ),
    );
  }

  testWidgets('displays loading indicator initially', (
    WidgetTester tester,
  ) async {
    when(() => mockFirestoreService.getSuggestedRecipes(any())).thenAnswer((
      _,
    ) async {
      await Future<void>.delayed(const Duration(seconds: 1));
      return <Map<String, dynamic>>[];
    });
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => <String>[]);

    await tester.pumpWidget(createWidgetUnderTest());

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('displays recipes and expiring match section', (
    WidgetTester tester,
  ) async {
    final List<Map<String, Object?>> recipes = <Map<String, Object?>>[
      <String, Object?>{
        'title': 'Chicken Curry',
        'ingredients': <String>['Chicken', 'Rice'],
        'imageUrl': null,
        'prepTime': 30,
        'category': 'Dinner',
      },
    ];
    final List<String> expiring = <String>['Chicken'];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => recipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => expiring);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('Chicken Curry'), findsOneWidget);
    expect(find.text('SMART INGREDIENT MATCH'), findsOneWidget);
    expect(find.textContaining('Chicken (expires soon)'), findsOneWidget);
    expect(find.text('USE FIRST'), findsOneWidget);
  });

  testWidgets('displays empty state when no recipes found', (
    WidgetTester tester,
  ) async {
    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => <Map<String, dynamic>>[]);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => <String>[]);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('No recipes found matching your pantry.'), findsOneWidget);
    expect(find.text('SMART INGREDIENT MATCH'), findsNothing);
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
    final List<Map<String, Object>> recipes = <Map<String, Object>>[
      <String, Object>{
        'title': 'R1',
        'ingredients': <String>['I1'],
      },
      <String, Object>{
        'title': 'R2',
        'ingredients': <String>['I2'],
      },
      <String, Object>{
        'title': 'R3',
        'ingredients': <String>['I3'],
      },
    ];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => recipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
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
    final List<Map<String, Object>> recipes = <Map<String, Object>>[
      <String, Object>{
        'title': 'R1',
        'ingredients': <String>['I1'],
      },
    ];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => recipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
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
    final List<Map<String, Object>> recipes = <Map<String, Object>>[
      <String, Object>{
        'title': 'Expiring Recipe',
        'ingredients': <String>['Milk'],
      },
    ];
    final List<String> expiring = <String>['Milk'];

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
      final List<Map<String, Object>> recipes = <Map<String, Object>>[
        <String, Object>{
          'title': 'Fresh Recipe',
          'ingredients': <String>['Bread'],
        },
      ];
      final List<String> expiring = <String>['Milk'];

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
    final List<Map<String, Object>> recipes = <Map<String, Object>>[
      <String, Object>{
        'title': 'Test Recipe',
        'ingredients': <String>['I1'],
        'prepTime': 45,
        'category': 'Lunch',
      },
    ];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => recipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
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
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => <Map<String, dynamic>>[]);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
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
    final List<Map<String, dynamic>> recipes = <Map<String, List<String>>>[
      <String, List<String>>{
        // Missing title, prepTime, etc.
        'ingredients': <String>['I1'],
      },
    ];

    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => recipes);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => <String>[]);

    await tester.pumpWidget(createWidgetUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('Unknown Recipe'), findsOneWidget);
    expect(find.text('20 min'), findsOneWidget); // Default value
    expect(find.text('Main'), findsOneWidget); // Default value
  });
}
