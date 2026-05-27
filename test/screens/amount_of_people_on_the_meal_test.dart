// ignore_for_file: subtype_of_sealed_class
import 'dart:async';
import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/intelligent_recipe_finder_screen.dart';
import 'package:whats_for_dinner/screens/recipe_detail_screen.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';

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

class MockCollectionReference extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

class MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

class MockQueryDocumentSnapshot extends Mock
    implements QueryDocumentSnapshot<Map<String, dynamic>> {}

class MockDocumentSnapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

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

    final MockDocumentSnapshot mockRecipeDoc = MockDocumentSnapshot();
    when(() => mockRecipeDoc.data()).thenReturn(<String, dynamic>{});
    when(() => mockFirestoreService.getRecipeStream(any<String>())).thenAnswer(
      (_) =>
          Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockRecipeDoc),
    );

    when(() => mockFirestoreService.foodsStream(any<String>())).thenAnswer(
      (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(
        mockRecipesSnapshot,
      ),
    );
    when(
      () => mockFirestoreService.shoppingListStream(any<String>()),
    ).thenAnswer(
      (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(
        mockRecipesSnapshot,
      ),
    );
    when(
      () => mockFirestoreService.getUserAllergiesStream(any<String>()),
    ).thenAnswer((_) => Stream<List<String>>.value(<String>[]));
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
      theme: ThemeData(
        useMaterial3: false,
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

  testWidgets(
    'guest count can be adjusted on RecipeDetailScreen and adjusts quantities',
    (WidgetTester tester) async {
      final List<Map<String, dynamic>> recipes = <Map<String, dynamic>>[
        <String, dynamic>{
          'title': 'Test Recipe',
          'ingredients': <Map<String, String>>[
            <String, String>{'name': 'Flour', 'quantity': '200', 'unit': 'g'},
            <String, String>{'name': 'Eggs', 'quantity': '2', 'unit': ''},
          ],
          'matchingIngredients': <Map<String, String>>[
            <String, String>{
              'name': 'Flour',
              'quantity': '200',
              'unit': 'g',
              'availableQuantity': '1000',
            },
          ],
          'missingIngredients': <Map<String, String>>[
            <String, String>{'name': 'Eggs', 'quantity': '2', 'unit': ''},
          ],
          'lowQuantityIngredients': <Map<String, String>>[],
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

      // Navigate to details - scroll first to avoid hit test issues
      await tester.ensureVisible(find.text('View Details'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View Details'));
      await tester.pumpAndSettle();

      // Verify on detail screen
      expect(find.byType(RecipeDetailScreen), findsOneWidget);
      expect(find.text('Guests'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);

      // Verify initial quantities: 200 * 1 = 200, 2 * 1 = 2
      expect(find.textContaining('200 g'), findsOneWidget);
      expect(find.textContaining('2'), findsAtLeastNWidgets(1));

      // Increment guests to 3
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();

      // Check guest count in the selector
      expect(find.text('3'), findsOneWidget);

      // Verify adjusted quantities: 200 * 3 = 600, 2 * 3 = 6
      expect(find.textContaining('600 g'), findsOneWidget);
      expect(find.textContaining('6'), findsAtLeastNWidgets(1));
    },
  );

  testWidgets('ingredient status updates when guest count changes', (
    WidgetTester tester,
  ) async {
    final List<Map<String, dynamic>> recipes = <Map<String, dynamic>>[
      <String, dynamic>{
        'title': 'Test Recipe',
        'ingredients': <Map<String, String>>[
          <String, String>{'name': 'Milk', 'quantity': '200', 'unit': 'ml'},
        ],
        'matchingIngredients': <Map<String, String>>[
          <String, String>{
            'name': 'Milk',
            'quantity': '200',
            'unit': 'ml',
            'availableQuantity': '500',
          },
        ],
        'missingIngredients': <Map<String, String>>[],
        'lowQuantityIngredients': <Map<String, String>>[],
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

    // Navigate to details
    await tester.ensureVisible(find.text('View Details'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View Details'));
    await tester.pumpAndSettle();

    // Initial state: 200ml needed, 500ml available -> In Pantry
    expect(find.textContaining('200 ml'), findsOneWidget);
    expect(find.text('In Pantry'), findsOneWidget);

    // Increase guests to 3: 200 * 3 = 600ml needed, 500ml available -> Low Quantity
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    expect(find.text('3'), findsOneWidget);
    expect(find.textContaining('600 ml'), findsOneWidget);
    expect(find.text('Low Quantity'), findsOneWidget);

    // Decrease guests to 2: 200 * 2 = 400ml needed, 500ml available -> In Pantry
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();

    expect(find.text('2'), findsOneWidget);
    expect(find.textContaining('400 ml'), findsOneWidget);
    expect(find.text('In Pantry'), findsOneWidget);
  });
}
