// ignore_for_file: subtype_of_sealed_class

import 'dart:async';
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

class MockFirestoreService extends Mock implements FirestoreService {}

class MockAuthService extends Mock implements AuthService {}

class MockUser extends Mock implements User {}

class MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

class MockCollectionReference extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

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

    when(() => mockUser.uid).thenReturn('test-user-id');
    when(() => mockUser.email).thenReturn('test@example.com');

    // Setup initial auth state
    when(() => mockAuthService.currentUser).thenReturn(null);
    when(
      () => mockAuthService.authStateChanges,
    ).thenAnswer((_) => authStateController.stream);

    // Mock login
    when(
      () => mockAuthService.signInWithEmailAndPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async {
      when(() => mockAuthService.currentUser).thenReturn(mockUser);
      return FakeUserCredential(mockUser);
    });

    // Mock firestore calls
    when(() => mockFirestoreService.getSuggestedRecipes(any())).thenAnswer(
      (_) async => <Map<String, dynamic>>[
        <String, dynamic>{
          'title': 'Integration Chicken',
          'ingredients': <String>['Chicken'],
          'imageUrl': null,
          'prepTime': 20,
          'category': 'Test',
        },
      ],
    );
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => <String>['Chicken']);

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
    when(
      () => mockFirestoreService.getUserAllergiesStream(any()),
    ).thenAnswer((_) => Stream<List<String>>.value(<String>[]));

    final MockCollectionReference mockRecipesRef = MockCollectionReference();
    when(() => mockFirestoreService.recipes).thenReturn(mockRecipesRef);
    when(() => mockRecipesRef.get()).thenAnswer((_) async => mockSnapshot);
  });

  tearDown(() {
    authStateController.close();
  });

  testWidgets('Full flow: Login and navigate to Intelligent Recipe Finder', (
    WidgetTester tester,
  ) async {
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

    // 2. Verify Login Screen
    expect(find.text('Sign in to continue'), findsOneWidget);

    // 3. Perform Login
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'test@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.pump();

    await tester.tap(find.text('Sign In'));

    // Simulate successful login event
    authStateController.add(mockUser);

    // Wait for transition
    await tester.pumpAndSettle();

    // 4. Verify Home Screen
    expect(find.text('Smart Cooking'), findsOneWidget);
    expect(find.text('Integration Chicken'), findsOneWidget);

    // 5. Navigate to Pantry
    await tester.tap(find.text('Pantry'));
    await tester.pumpAndSettle();
    expect(find.text('Pantry Inventory'), findsOneWidget);

    // 6. Navigate back to Home
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Smart Cooking'), findsOneWidget);
  });
}

class FakeUserCredential extends Mock implements UserCredential {
  FakeUserCredential(this._user);
  final User? _user;
  @override
  User? get user => _user;
}
