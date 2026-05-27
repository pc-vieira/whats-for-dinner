// ignore_for_file: subtype_of_sealed_class
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:whats_for_dinner/screens/recipe_detail_screen.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/auth_service.dart';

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

class MockDocumentSnapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

class MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

class MockQueryDocumentSnapshot extends Mock
    implements QueryDocumentSnapshot<Map<String, dynamic>> {}

class MockDocumentReference extends Mock
    implements DocumentReference<Map<String, dynamic>> {}

void main() {
  setUpAll(() {
    HttpOverrides.global = MockHttpOverrides();
    registerFallbackValue(<String, dynamic>{});
  });

  late MockFirestoreService mockFirestoreService;
  late MockAuthService mockAuthService;
  late MockUser mockUser;

  setUp(() {
    mockFirestoreService = MockFirestoreService();
    mockAuthService = MockAuthService();
    mockUser = MockUser();

    when(() => mockUser.uid).thenReturn('test-uid');
    when(() => mockUser.email).thenReturn('tester@example.com');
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
    when(() => mockFirestoreService.shoppingListStream(any())).thenAnswer(
      (Invocation _) =>
          Stream<QuerySnapshot<Map<String, dynamic>>>.value(emptySnapshot),
    );
    when(
      () => mockFirestoreService.addToShoppingList(any(), any()),
    ).thenAnswer((Invocation _) async => MockDocumentReference());
    when(
      () => mockFirestoreService.addMultipleToShoppingList(any(), any()),
    ).thenAnswer((Invocation _) async {});
  });

  Widget createWidgetUnderTest(Map<String, dynamic> recipe) {
    return MaterialApp(
      theme: ThemeData(useMaterial3: false),
      home: RecipeDetailScreen(
        recipe: recipe,
        firestoreService: mockFirestoreService,
        authService: mockAuthService,
      ),
    );
  }

  testWidgets('renders Community Reviews section', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));

    final Map<String, String> recipe = <String, String>{
      'id': 'recipe1',
      'title': 'Test Recipe',
    };

    final MockDocumentSnapshot mockDoc = MockDocumentSnapshot();
    when(() => mockDoc.data()).thenReturn(<String, dynamic>{
      'averageRating': 4.5,
      'reviews': <Map<String, Object>>[
        <String, Object>{
          'rating': 5,
          'comment': 'Great!',
          'authorName': 'user1',
          'createdAt': Timestamp.now(),
        },
      ],
    });

    when(() => mockFirestoreService.getRecipeStream('recipe1')).thenAnswer(
      (_) => Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockDoc),
    );

    await tester.pumpWidget(createWidgetUnderTest(recipe));
    await tester.pumpAndSettle();

    // Scroll down past the Start Cooking button to reach reviews
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();

    expect(find.text('Community Reviews'), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('Great!'), findsOneWidget);
    expect(find.text('user1'), findsOneWidget);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('adds a review on submit', (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1600));

    final Map<String, String> recipe = <String, String>{
      'id': 'recipe1',
      'title': 'Test Recipe',
    };

    final MockDocumentSnapshot mockDoc = MockDocumentSnapshot();
    when(() => mockDoc.data()).thenReturn(<String, dynamic>{});

    when(() => mockFirestoreService.getRecipeStream('recipe1')).thenAnswer(
      (_) => Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockDoc),
    );

    when(
      () => mockFirestoreService.addReview('recipe1', any()),
    ).thenAnswer((_) => Future<void>.value());

    await tester.pumpWidget(createWidgetUnderTest(recipe));
    await tester.pumpAndSettle();

    // Scroll down to reach the review form past the start cooking button
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -600));
    await tester.pumpAndSettle();

    // Select 4th star
    final Finder stars = find.byIcon(Icons.star_border);
    expect(stars, findsWidgets);
    await tester.tap(stars.at(3)); // 0-indexed, so 4th star
    await tester.pump();

    // Enter comment
    await tester.enterText(find.byType(TextField), 'Very tasty!');
    await tester.pump();

    // Scroll to submit button
    final Finder submitButton = find.text('Submit Review');
    await tester.ensureVisible(submitButton);
    await tester.pumpAndSettle();

    // Submit
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    verify(() => mockFirestoreService.addReview('recipe1', any())).called(1);
    expect(find.text('Review saved successfully!'), findsOneWidget);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('shows "Add All Missing" button when missing ingredients exist', (
    WidgetTester tester,
  ) async {
    final Map<String, dynamic> recipe = <String, dynamic>{
      'id': 'recipe1',
      'title': 'Test Recipe',
      'ingredients': <String>['Milk', 'Eggs'],
    };

    final MockDocumentSnapshot mockDoc = MockDocumentSnapshot();
    when(() => mockDoc.data()).thenReturn(<String, dynamic>{});
    when(() => mockFirestoreService.getRecipeStream('recipe1')).thenAnswer(
      (_) => Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockDoc),
    );

    // Mock foodsStream to return empty list (so ingredients are missing)
    final MockQuerySnapshot mockFoodsSnapshot = MockQuerySnapshot();
    when(
      () => mockFoodsSnapshot.docs,
    ).thenReturn(<MockQueryDocumentSnapshot>[]);
    when(() => mockFirestoreService.foodsStream(any())).thenAnswer(
      (Invocation _) =>
          Stream<QuerySnapshot<Map<String, dynamic>>>.value(mockFoodsSnapshot),
    );
    when(
      () => mockFirestoreService.getUserAllergiesStream(any()),
    ).thenAnswer((Invocation _) => Stream<List<String>>.value(<String>[]));

    await tester.pumpWidget(createWidgetUnderTest(recipe));
    await tester.pumpAndSettle();

    expect(find.text('Add All Missing'), findsOneWidget);
  });

  testWidgets('tapping individual add button calls service', (
    WidgetTester tester,
  ) async {
    final Map<String, dynamic> recipe = <String, dynamic>{
      'id': 'recipe1',
      'title': 'Test Recipe',
      'ingredients': <String>['Milk'],
    };

    final MockDocumentSnapshot mockDoc = MockDocumentSnapshot();
    when(() => mockDoc.data()).thenReturn(<String, dynamic>{});
    when(() => mockFirestoreService.getRecipeStream('recipe1')).thenAnswer(
      (_) => Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockDoc),
    );

    // Mock foodsStream to return empty list
    final MockQuerySnapshot mockFoodsSnapshot = MockQuerySnapshot();
    when(
      () => mockFoodsSnapshot.docs,
    ).thenReturn(<MockQueryDocumentSnapshot>[]);
    when(() => mockFirestoreService.foodsStream(any())).thenAnswer(
      (Invocation _) =>
          Stream<QuerySnapshot<Map<String, dynamic>>>.value(mockFoodsSnapshot),
    );
    when(
      () => mockFirestoreService.getUserAllergiesStream(any()),
    ).thenAnswer((Invocation _) => Stream<List<String>>.value(<String>[]));
    when(
      () => mockFirestoreService.addToShoppingList(any(), any()),
    ).thenAnswer((Invocation _) async => MockDocumentReference());

    await tester.binding.setSurfaceSize(const Size(800, 1200));
    await tester.pumpWidget(createWidgetUnderTest(recipe));
    await tester.pumpAndSettle();

    final Finder cartIcon = find.byIcon(Icons.add_shopping_cart_outlined);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();

    expect(cartIcon, findsOneWidget);

    await tester.tap(cartIcon);
    await tester.pumpAndSettle();

    verify(
      () => mockFirestoreService.addToShoppingList(any(), any()),
    ).called(1);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets(
    'tapping individual add button updates missing icon and cart button to checkmark',
    (WidgetTester tester) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'recipe1',
        'title': 'Test Recipe',
        'ingredients': <String>['Milk'],
      };

      final MockDocumentSnapshot mockDoc = MockDocumentSnapshot();
      when(() => mockDoc.data()).thenReturn(<String, dynamic>{});
      when(() => mockFirestoreService.getRecipeStream('recipe1')).thenAnswer(
        (_) => Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockDoc),
      );

      final MockQuerySnapshot mockFoodsSnapshot = MockQuerySnapshot();
      when(
        () => mockFoodsSnapshot.docs,
      ).thenReturn(<MockQueryDocumentSnapshot>[]);
      when(() => mockFirestoreService.foodsStream(any())).thenAnswer(
        (Invocation _) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(
          mockFoodsSnapshot,
        ),
      );
      when(
        () => mockFirestoreService.getUserAllergiesStream(any()),
      ).thenAnswer((Invocation _) => Stream<List<String>>.value(<String>[]));
      when(
        () => mockFirestoreService.addToShoppingList(any(), any()),
      ).thenAnswer((Invocation _) async => MockDocumentReference());

      await tester.binding.setSurfaceSize(const Size(800, 1200));
      await tester.pumpWidget(createWidgetUnderTest(recipe));
      await tester.pumpAndSettle();

      final Finder cancelIcon = find.byIcon(Icons.cancel_outlined);
      final Finder cartIcon = find.byIcon(Icons.add_shopping_cart_outlined);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(cancelIcon, findsOneWidget);
      expect(cartIcon, findsOneWidget);

      await tester.tap(cartIcon);
      await tester.pumpAndSettle();

      // Verify icons updated to shopping_cart_checkout
      expect(find.byIcon(Icons.shopping_cart_checkout), findsNWidgets(2));
      expect(find.byIcon(Icons.cancel_outlined), findsNothing);
      expect(find.byIcon(Icons.add_shopping_cart_outlined), findsNothing);

      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets(
    'Add All Missing button disappears when all missing ingredients are added',
    (WidgetTester tester) async {
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'recipe1',
        'title': 'Test Recipe',
        'ingredients': <String>['Milk', 'Sugar'],
      };

      final MockDocumentSnapshot mockDoc = MockDocumentSnapshot();
      when(() => mockDoc.data()).thenReturn(<String, dynamic>{});
      when(() => mockFirestoreService.getRecipeStream('recipe1')).thenAnswer(
        (_) => Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockDoc),
      );

      final MockQuerySnapshot mockFoodsSnapshot = MockQuerySnapshot();
      when(
        () => mockFoodsSnapshot.docs,
      ).thenReturn(<MockQueryDocumentSnapshot>[]);
      when(() => mockFirestoreService.foodsStream(any())).thenAnswer(
        (Invocation _) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(
          mockFoodsSnapshot,
        ),
      );
      when(
        () => mockFirestoreService.getUserAllergiesStream(any()),
      ).thenAnswer((Invocation _) => Stream<List<String>>.value(<String>[]));
      when(
        () => mockFirestoreService.addMultipleToShoppingList(any(), any()),
      ).thenAnswer((Invocation _) async {});

      await tester.pumpWidget(createWidgetUnderTest(recipe));
      await tester.pumpAndSettle();

      expect(find.text('Add All Missing'), findsOneWidget);

      await tester.tap(find.text('Add All Missing'));
      await tester.pumpAndSettle();

      // Verify Add All Missing button is gone
      expect(find.text('Add All Missing'), findsNothing);
    },
  );

  testWidgets(
    'tapping individual add button adds only the missing quantity (needed - available) to shopping list',
    (WidgetTester tester) async {
      // 2 guests. Needed: 5 per guest = 10 total needed.
      // Available in pantry: 4.0.
      // Quantity to buy should be 10 - 4 = 6.
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'recipe1',
        'title': 'Test Recipe',
        'ingredients': <Map<String, dynamic>>[
          <String, dynamic>{'name': 'Milk', 'quantity': 5.0, 'unit': 'l'},
        ],
      };

      final MockDocumentSnapshot mockDoc = MockDocumentSnapshot();
      when(() => mockDoc.data()).thenReturn(<String, dynamic>{});
      when(() => mockFirestoreService.getRecipeStream('recipe1')).thenAnswer(
        (_) => Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockDoc),
      );

      final MockQuerySnapshot mockFoodsSnapshot = MockQuerySnapshot();
      final MockQueryDocumentSnapshot foodDoc = MockQueryDocumentSnapshot();
      when(() => foodDoc.id).thenReturn('food_milk');
      when(() => foodDoc.data()).thenReturn(<String, dynamic>{
        'name': 'Milk',
        'quantity': 4.0,
        'unit': 'l',
      });
      when(
        () => mockFoodsSnapshot.docs,
      ).thenReturn(<MockQueryDocumentSnapshot>[foodDoc]);

      when(() => mockFirestoreService.foodsStream(any())).thenAnswer(
        (Invocation _) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(
          mockFoodsSnapshot,
        ),
      );
      when(
        () => mockFirestoreService.getUserAllergiesStream(any()),
      ).thenAnswer((Invocation _) => Stream<List<String>>.value(<String>[]));

      Map<String, dynamic>? addedItemData;
      when(
        () => mockFirestoreService.addToShoppingList(any(), any()),
      ).thenAnswer((Invocation inv) async {
        addedItemData = inv.positionalArguments[1] as Map<String, dynamic>;
      });

      await tester.binding.setSurfaceSize(const Size(800, 1200));
      // Pass 2 guests
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: RecipeDetailScreen(
            recipe: recipe,
            firestoreService: mockFirestoreService,
            authService: mockAuthService,
            numGuests: 2,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final Finder cartIcon = find.byIcon(Icons.add_shopping_cart_outlined);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(cartIcon, findsOneWidget);

      await tester.tap(cartIcon);
      await tester.pumpAndSettle();

      // Verify addedItemData has quantity: 6.0
      expect(addedItemData, isNotNull);
      expect(addedItemData!['quantity'], equals(6));

      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets(
    'tapping Start Cooking when ingredients are low shows warning dialog',
    (WidgetTester tester) async {
      // 1 guest. Needed: 5. Available: 2. This is low quantity!
      final Map<String, dynamic> recipe = <String, dynamic>{
        'id': 'recipe1',
        'title': 'Test Recipe',
        'ingredients': <Map<String, dynamic>>[
          <String, dynamic>{'name': 'Milk', 'quantity': 5.0, 'unit': 'l'},
        ],
        'instructions': <String>['Mix everything.'],
      };

      final MockDocumentSnapshot mockDoc = MockDocumentSnapshot();
      when(() => mockDoc.data()).thenReturn(<String, dynamic>{});
      when(() => mockFirestoreService.getRecipeStream('recipe1')).thenAnswer(
        (_) => Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockDoc),
      );

      final MockQuerySnapshot mockFoodsSnapshot = MockQuerySnapshot();
      final MockQueryDocumentSnapshot foodDoc = MockQueryDocumentSnapshot();
      when(() => foodDoc.id).thenReturn('food_milk');
      when(() => foodDoc.data()).thenReturn(<String, dynamic>{
        'name': 'Milk',
        'quantity': 2.0,
        'unit': 'l',
      });
      when(
        () => mockFoodsSnapshot.docs,
      ).thenReturn(<MockQueryDocumentSnapshot>[foodDoc]);

      when(() => mockFirestoreService.foodsStream(any())).thenAnswer(
        (Invocation _) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(
          mockFoodsSnapshot,
        ),
      );
      when(
        () => mockFirestoreService.getUserAllergiesStream(any()),
      ).thenAnswer((Invocation _) => Stream<List<String>>.value(<String>[]));

      when(
        () => mockFirestoreService.startCooking(any(), any()),
      ).thenAnswer((_) async => <Map<String, dynamic>>[]);

      await tester.binding.setSurfaceSize(const Size(800, 1200));
      await tester.pumpWidget(createWidgetUnderTest(recipe));
      await tester.pumpAndSettle();

      // Find and tap Start Cooking button
      final Finder startCookingButton = find.text('Start Cooking');
      expect(startCookingButton, findsOneWidget);
      await tester.tap(startCookingButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify the warning dialog is shown
      expect(find.text('Warning'), findsOneWidget);
      expect(
        find.text(
          'Some ingredients have insufficient quantity. Do you want to proceed anyway?',
        ),
        findsOneWidget,
      );

      // Tap Cancel
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Verify dialog is dismissed, startCooking was NOT called
      expect(find.text('Warning'), findsNothing);
      verifyNever(() => mockFirestoreService.startCooking(any(), any()));

      // Tap Start Cooking again
      await tester.tap(startCookingButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Tap Proceed
      await tester.tap(find.text('Proceed'));
      await tester.pumpAndSettle();

      // Verify startCooking was called
      verify(() => mockFirestoreService.startCooking(any(), any())).called(1);

      await tester.binding.setSurfaceSize(null);
    },
  );
}
