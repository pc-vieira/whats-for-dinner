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

  testWidgets(
    'guest count can be adjusted on RecipeDetailScreen and adjusts quantities',
    (WidgetTester tester) async {
      final List<Map<String, Object>> recipes = <Map<String, Object>>[
        <String, Object>{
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
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pump();
      expect(find.text('200 g'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      // Increment guests to 3
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.add));
      await tester.pump();

      // Check guest count in the selector
      expect(find.text('3'), findsOneWidget);

      // Verify adjusted quantities: 200 * 3 = 600, 2 * 3 = 6
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pump();
      expect(find.text('600 g'), findsOneWidget);
      expect(find.text('6'), findsOneWidget);
    },
  );

  testWidgets('ingredient status updates when guest count changes', (
    WidgetTester tester,
  ) async {
    final List<Map<String, Object>> recipes = <Map<String, Object>>[
      <String, Object>{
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
        'missingIngredients': <dynamic>[],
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

    // Navigate to details
    await tester.tap(find.text('View Details'));
    await tester.pumpAndSettle();

    // Initial state: 200ml needed, 500ml available -> In Pantry
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pump();
    expect(find.text('200 ml'), findsOneWidget);
    expect(find.text('In Pantry'), findsOneWidget);

    // Increase guests to 3: 200 * 3 = 600ml needed, 500ml available -> Low Quantity
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    expect(find.text('3'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pump();
    expect(find.text('600 ml'), findsOneWidget);
    expect(find.text('Low Quantity'), findsOneWidget);

    // Decrease guests to 2: 200 * 2 = 400ml needed, 500ml available -> In Pantry
    await tester.tap(find.byIcon(Icons.remove));
    await tester.pump();

    expect(find.text('2'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pump();
    expect(find.text('400 ml'), findsOneWidget);
    expect(find.text('In Pantry'), findsOneWidget);
  });
}
