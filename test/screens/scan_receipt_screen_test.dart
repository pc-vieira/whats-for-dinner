// ignore_for_file: subtype_of_sealed_class
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/screens/scan_receipt_screen.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/receipt_parser_service.dart';
import 'package:whats_for_dinner/services/naive_bayes_classifier.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_for_dinner/services/theme_provider.dart';
import 'package:provider/provider.dart';
import '../mocks.dart';

void main() {
  late MockAuthService mockAuthService;
  late MockFirestoreService mockFirestoreService;
  late MockUser mockUser;
  late MockSharedPreferences mockPrefs;

  setUp(() async {
    mockAuthService = MockAuthService();
    mockFirestoreService = MockFirestoreService();
    mockUser = MockUser();
    mockPrefs = MockSharedPreferences();

    SharedPreferences.setMockInitialValues(<String, Object>{});
    registerFallbackValue(Uri.parse('http://localhost'));

    when(() => mockPrefs.getString(any<String>())).thenReturn(null);
    when(
      () => mockPrefs.setString(any<String>(), any<String>()),
    ).thenAnswer((_) async => true);

    when(() => mockUser.uid).thenReturn('test-user-id');
    when(() => mockUser.email).thenReturn('test@test.com');
    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(
      () => mockAuthService.authStateChanges,
    ).thenAnswer((_) => Stream<User?>.value(mockUser));

    when(() => mockFirestoreService.foodsStream(any())).thenAnswer(
      (_) => const Stream<QuerySnapshot<Map<String, dynamic>>>.empty(),
    );
    when(() => mockFirestoreService.shoppingListStream(any())).thenAnswer(
      (_) => const Stream<QuerySnapshot<Map<String, dynamic>>>.empty(),
    );
    when(
      () => mockFirestoreService.getSuggestedRecipes(any()),
    ).thenAnswer((_) async => <Map<String, dynamic>>[]);
    when(
      () => mockFirestoreService.getExpiringIngredients(any()),
    ).thenAnswer((_) async => <String>[]);
    when(
      () => mockFirestoreService.autoRefillStream(any()),
    ).thenAnswer((_) => Stream<bool>.value(false));
    when(
      () => mockFirestoreService.getUserAllergiesStream(any()),
    ).thenAnswer((_) => const Stream<List<String>>.empty());
    when(() => mockFirestoreService.recipesStream()).thenAnswer(
      (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(
        MockQuerySnapshot(),
      ),
    );

    final MockCollectionReference mockRecipesRef = MockCollectionReference();
    final MockQuerySnapshot mockSnapshot = MockQuerySnapshot();
    when(() => mockSnapshot.docs).thenReturn(
      <QueryDocumentSnapshot<Map<String, dynamic>>>[],
    );
    when(() => mockFirestoreService.recipes).thenReturn(mockRecipesRef);
    when(() => mockRecipesRef.get()).thenAnswer((_) async => mockSnapshot);

    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    const MethodChannel methodChannel = MethodChannel(
      'dev.steenbakker.mobile_scanner/scanner/method',
    );
    messenger.setMockMethodCallHandler(methodChannel, (
      MethodCall methodCall,
    ) async {
      if (methodCall.method == 'state') return 1;
      if (methodCall.method == 'start') {
        return <String, double>{'width': 640.0, 'height': 480.0};
      }
      if (methodCall.method == 'stop') return null;
      return null;
    });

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
  });

  ReceiptParserService _parserWithClassifier() {
    return ReceiptParserService.withClassifier();
  }

  testWidgets('renders barcode scanner with scan food title', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: false),
        home: ScanReceiptScreen(
          parserService: _parserWithClassifier(),
          firestoreService: mockFirestoreService,
          authService: mockAuthService,
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Scan Food'), findsOneWidget);
  });

  testWidgets('renders instructions for barcode mode', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: false),
        home: ScanReceiptScreen(
          parserService: _parserWithClassifier(),
          firestoreService: mockFirestoreService,
          authService: mockAuthService,
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Point camera at a barcode'), findsOneWidget);
  });

  testWidgets('renders mode tabs with Barcode and Receipt labels', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: false),
        home: ScanReceiptScreen(
          parserService: _parserWithClassifier(),
          firestoreService: mockFirestoreService,
          authService: mockAuthService,
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.byKey(const ValueKey<String>('barcode_mode_tab')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('receipt_mode_tab')),
      findsOneWidget,
    );
    expect(find.text('Barcode'), findsOneWidget);
    expect(find.text('Receipt'), findsOneWidget);
  });

  testWidgets('renders flash toggle button in barcode mode', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: false),
        home: ScanReceiptScreen(
          parserService: _parserWithClassifier(),
          firestoreService: mockFirestoreService,
          authService: mockAuthService,
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byIcon(Icons.flash_off), findsOneWidget);
  });

  testWidgets('tapping receipt mode tab gracefully handles no camera', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: false),
        home: ScanReceiptScreen(
          parserService: _parserWithClassifier(),
          firestoreService: mockFirestoreService,
          authService: mockAuthService,
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byKey(const ValueKey<String>('receipt_mode_tab')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Should still be on the screen without crash
    expect(
      find.byKey(const ValueKey<String>('receipt_mode_tab')),
      findsOneWidget,
    );
  });

  testWidgets('tapping barcode tab when already active is a no-op', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: false),
        home: ScanReceiptScreen(
          parserService: _parserWithClassifier(),
          firestoreService: mockFirestoreService,
          authService: mockAuthService,
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byKey(const ValueKey<String>('barcode_mode_tab')));
    await tester.pump();

    expect(find.text('Point camera at a barcode'), findsOneWidget);
  });

  testWidgets('does not show review button when no items scanned', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: false),
        home: ScanReceiptScreen(
          parserService: _parserWithClassifier(),
          firestoreService: mockFirestoreService,
          authService: mockAuthService,
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      find.byKey(const ValueKey<String>('review_items_button')),
      findsNothing,
    );
  });
}
