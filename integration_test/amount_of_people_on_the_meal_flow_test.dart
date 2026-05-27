// Acceptance test for PBI #88 — Amount of People Scaling
// ignore_for_file: subtype_of_sealed_class

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_for_dinner/main.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/theme_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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

class MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

class MockCollectionReference extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

class MockDocumentSnapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = MockHttpOverrides();
  registerFallbackValue(Uri());

  late MockFirestoreService mockFirestoreService;
  late MockAuthService mockAuthService;
  late MockUser mockUser;
  late StreamController<User?> authStateController;
  late ThemeProvider themeProvider;

  setUp(() async {
    mockFirestoreService = MockFirestoreService();
    mockAuthService = MockAuthService();
    mockUser = MockUser();
    authStateController = StreamController<User?>.broadcast();

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    themeProvider = ThemeProvider(prefs);

    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    // Mock mobile_scanner platform channels to avoid MissingPluginException on Linux
    const MethodChannel methodChannel = MethodChannel(
      'dev.steenbakker.mobile_scanner/scanner/method',
    );
    messenger.setMockMethodCallHandler(methodChannel, (
      MethodCall methodCall,
    ) async {
      if (methodCall.method == 'state') {
        return 1;
      }
      if (methodCall.method == 'start') {
        return <String, double>{'width': 640.0, 'height': 480.0};
      }
      if (methodCall.method == 'stop') {
        return null;
      }
      return null;
    });

    // Mock event channels (listen/cancel)
    const MethodChannel eventChannel = MethodChannel(
      'dev.steenbakker.mobile_scanner/scanner/event',
    );
    messenger.setMockMethodCallHandler(
      eventChannel,
      (MethodCall methodCall) async => null,
    );

    const MethodChannel orientationChannel = MethodChannel(
      'dev.steenbakker.mobile_scanner/scanner/deviceOrientation',
    );
    messenger.setMockMethodCallHandler(
      orientationChannel,
      (MethodCall methodCall) async => null,
    );

    const MethodChannel mlkitChannel = MethodChannel(
      'google_mlkit_text_recognizer',
    );
    messenger.setMockMethodCallHandler(
      mlkitChannel,
      (MethodCall methodCall) async => null,
    );

    when(() => mockUser.uid).thenReturn('test-user-id');
    when(() => mockUser.email).thenReturn('test@example.com');
    when(() => mockAuthService.currentUser).thenReturn(null);
    when(
      () => mockAuthService.authStateChanges,
    ).thenAnswer((_) => authStateController.stream);

    when(
      () => mockAuthService.signInWithEmailAndPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async {
      when(() => mockAuthService.currentUser).thenReturn(mockUser);
      return FakeUserCredential(mockUser);
    });

    when(() => mockFirestoreService.getSuggestedRecipes(any())).thenAnswer(
      (_) async => <Map<String, dynamic>>[
        <String, dynamic>{
          'title': 'Integration Pasta',
          'ingredients': <Map<String, String>>[
            <String, String>{'name': 'Pasta', 'quantity': '100', 'unit': 'g'},
            <String, String>{'name': 'Sauce', 'quantity': '1', 'unit': 'cup'},
          ],
          'matchingIngredients': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'Pasta',
              'quantity': '100',
              'unit': 'g',
              'availableQty': '100',
            },
          ],
          'lowQuantityIngredients': <Map<String, dynamic>>[],
          'missingIngredients': <Map<String, dynamic>>[
            <String, dynamic>{'name': 'Sauce', 'quantity': '1', 'unit': 'cup'},
          ],
          'imageUrl': null,
          'prepTime': 15,
          'category': 'Dinner',
        },
      ],
    );
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => <String>[]);

    when(
      () => mockFirestoreService.autoRefillStream(any()),
    ).thenAnswer((_) => Stream<bool>.value(false));

    final MockQuerySnapshot mockSnapshot = MockQuerySnapshot();
    when(
      () => mockSnapshot.docs,
    ).thenReturn(<QueryDocumentSnapshot<Map<String, dynamic>>>[]);
    when(() => mockFirestoreService.foodsStream(any())).thenAnswer(
      (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(mockSnapshot),
    );
    when(() => mockFirestoreService.shoppingListStream(any())).thenAnswer(
      (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(mockSnapshot),
    );

    final MockCollectionReference mockRecipesRef = MockCollectionReference();
    when(() => mockFirestoreService.recipes).thenReturn(mockRecipesRef);
    when(() => mockRecipesRef.get()).thenAnswer((_) async => mockSnapshot);

    final MockDocumentSnapshot mockDocSnapshot = MockDocumentSnapshot();
    when(() => mockDocSnapshot.data()).thenReturn(<String, dynamic>{});
    when(() => mockFirestoreService.getRecipeStream(any())).thenAnswer(
      (_) =>
          Stream<DocumentSnapshot<Map<String, dynamic>>>.value(mockDocSnapshot),
    );
    when(
      () => mockFirestoreService.getUserAllergiesStream(any()),
    ).thenAnswer((_) => Stream<List<String>>.value(<String>[]));
  });

  tearDown(() {
    authStateController.close();
  });

  testWidgets(
    'Integration: Adjust guests and see updated quantities in detail screen',
    (WidgetTester tester) async {
      // 1. Launch App
      await tester.pumpWidget(
        MyApp(
          authService: mockAuthService,
          firestoreService: mockFirestoreService,
          themeProvider: themeProvider,
        ),
      );
      authStateController.add(null);
      await tester.pumpAndSettle();

      // 2. Perform Login
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'test@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'password123');
      await tester.tap(find.byKey(const ValueKey<String>('login_submit')));

      // Simulate successful login event
      authStateController.add(mockUser);
      await tester.pumpAndSettle();

      // 3. Wait for Finder Screen to load (handle the loading indicator)
      // We use a loop because pumpAndSettle might not wait for async work that isn't an animation
      for (int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (find.text('Smart Cooking').evaluate().isNotEmpty) break;
      }

      // 4. Verify we are on Finder Screen
      expect(find.text('Smart Cooking'), findsOneWidget);
      expect(find.text('Integration Pasta'), findsOneWidget);

      // 5. Navigate to Details
      // Scroll the recipe card into view
      await tester.dragUntilVisible(
        find.byKey(const ValueKey<String>('view_details')),
        find.byType(CustomScrollView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('view_details')));
      await tester.pumpAndSettle();

      // 6. Verify we are on Detail Screen and guests start at 1
      expect(find.text('Guests'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);

      // 7. Adjust guests to 4 on Detail Screen
      for (int i = 0; i < 3; i++) {
        await tester.tap(find.byIcon(Icons.add).first);
        await tester.pump();
      }

      // 8. Verify quantities are scaled (100 * 4 = 400, 1 * 4 = 4)
      await tester.pump();
      expect(find.textContaining('400 g'), findsOneWidget);
      expect(find.textContaining('4 cup'), findsOneWidget);

      // 9. Adjust guests to 2 on Detail Screen
      for (int i = 0; i < 2; i++) {
        await tester.tap(find.byIcon(Icons.remove).first);
        await tester.pump();
      }

      // Verify scaled quantities for 2 guests (100 * 2 = 200, 1 * 2 = 2)
      await tester.pump();
      expect(find.textContaining('200 g'), findsOneWidget);
      expect(find.textContaining('2 cup'), findsOneWidget);
    },
  );
}

class FakeUserCredential extends Mock implements UserCredential {
  FakeUserCredential(this._user);
  final User? _user;
  @override
  User? get user => _user;
}
