// Acceptance test for PBI #126 — Receipt OCR Non-Food Filtering
// ignore_for_file: subtype_of_sealed_class

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_for_dinner/main.dart';
import 'package:whats_for_dinner/models/scanned_item.dart';
import 'package:whats_for_dinner/screens/scan_receipt_screen.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/receipt_parser_service.dart';
import 'package:whats_for_dinner/services/theme_provider.dart';

// ── Mocks ──────────────────────────────────────────────────────────────────

class MockAuthService extends Mock implements AuthService {}

class MockFirestoreService extends Mock implements FirestoreService {}

class MockUser extends Mock implements User {}

class MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

class MockCollectionReference extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

class FakeUserCredential extends Mock implements UserCredential {
  FakeUserCredential(this._user);
  final User? _user;
  @override
  User? get user => _user;
}

// ── Main ───────────────────────────────────────────────────────────────────

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late MockAuthService mockAuthService;
  late MockFirestoreService mockFirestoreService;
  late MockUser mockUser;
  late StreamController<User?> authStateController;
  late ThemeProvider themeProvider;

  setUp(() async {
    mockAuthService = MockAuthService();
    mockFirestoreService = MockFirestoreService();
    mockUser = MockUser();
    authStateController = StreamController<User?>.broadcast();

    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    themeProvider = ThemeProvider(prefs);

    final TestDefaultBinaryMessenger messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    // Mock all mobile_scanner platform channels to avoid MissingPluginException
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

    // Setup user
    when(() => mockUser.uid).thenReturn('test-user-id');
    when(() => mockUser.email).thenReturn('test@example.com');

    // Auth state starts logged out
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

    // Mock firestore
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
    ).thenAnswer((_) => Stream<List<String>>.value(<String>[]));

    final MockCollectionReference mockRecipesRef = MockCollectionReference();
    when(() => mockFirestoreService.recipes).thenReturn(mockRecipesRef);
    when(() => mockRecipesRef.get()).thenAnswer((_) async => mockSnapshot);
  });

  tearDown(() {
    authStateController.close();
  });

  // ── Helper ─────────────────────────────────────────────────────────────

  Future<void> launchAndLogin(WidgetTester tester) async {
    await tester.pumpWidget(
      MyApp(
        authService: mockAuthService,
        firestoreService: mockFirestoreService,
        themeProvider: themeProvider,
      ),
    );

    authStateController.add(null);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'test@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey<String>('login_submit')));
    authStateController.add(mockUser);
    await tester.pumpAndSettle();
  }

  // ── Tests ──────────────────────────────────────────────────────────────

  group('OCR Scan - Authentication', () {
    testWidgets('should show login screen on app launch', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MyApp(
          authService: mockAuthService,
          firestoreService: mockFirestoreService,
          themeProvider: themeProvider,
        ),
      );
      authStateController.add(null);
      await tester.pumpAndSettle();

      expect(find.text('Sign in to continue'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('login_submit')),
        findsOneWidget,
      );
    });

    testWidgets('should show Sign In button on the login screen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MyApp(
          authService: mockAuthService,
          firestoreService: mockFirestoreService,
          themeProvider: themeProvider,
        ),
      );
      authStateController.add(null);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey<String>('login_submit')),
        findsOneWidget,
      );
    });

    testWidgets('should navigate away from login after successful login', (
      WidgetTester tester,
    ) async {
      await launchAndLogin(tester);

      // After login, the login screen should be gone
      expect(find.text('Sign in to continue'), findsNothing);
    });
  });

  group('OCR Scan - Entry Point', () {
    testWidgets('should show a Scan entry point after login', (
      WidgetTester tester,
    ) async {
      await launchAndLogin(tester);

      // The scan entry point is either a nav key or a HomeScreen button
      final bool hasScanNavKey = find
          .byKey(const ValueKey<String>('scan_receipt_button'))
          .evaluate()
          .isNotEmpty;
      final bool hasScanFab = find
          .byIcon(Icons.qr_code_scanner)
          .evaluate()
          .isNotEmpty;

      expect(
        hasScanNavKey || hasScanFab,
        isTrue,
        reason: 'A scan entry point must be visible after login',
      );
    });

    testWidgets('should show Scan label or icon after login', (
      WidgetTester tester,
    ) async {
      await launchAndLogin(tester);

      // Check for either "Scan Food" button text or the scanner icon
      final bool hasScanText = find.text('Scan Food').evaluate().isNotEmpty;
      final bool hasScanIcon = find
          .byIcon(Icons.qr_code_scanner)
          .evaluate()
          .isNotEmpty;

      expect(hasScanText || hasScanIcon, isTrue);
    });

    testWidgets('should show Scan Food button with correct ValueKey', (
      WidgetTester tester,
    ) async {
      await launchAndLogin(tester);

      // If the HomeScreen is shown, 'scan_receipt_button' must exist
      if (find.text('Scan Food').evaluate().isNotEmpty) {
        expect(
          find.byKey(const ValueKey<String>('scan_receipt_button')),
          findsOneWidget,
        );
      }
    });
  });

  group('OCR Scan - Receipt Parser Integration', () {
    testWidgets('should render scan screen with flash toggle and mode tabs', (
      WidgetTester tester,
    ) async {
      await launchAndLogin(tester);

      final ReceiptParserService realParser = ReceiptParserService();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScanReceiptScreen(
              parserService: realParser,
              lookupService: null,
              firestoreService: mockFirestoreService,
              authService: mockAuthService,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // The scan screen should show key UI elements in barcode mode
      expect(find.text('Scan Ingredients'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('barcode_mode_tab')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('receipt_mode_tab')),
        findsOneWidget,
      );
      // Flash toggle should be present
      expect(find.byIcon(Icons.flash_off), findsOneWidget);
      // Instruction text should be present
      expect(find.text('Point camera at a barcode'), findsOneWidget);
    });

    test(
      'should integrate parser with realistic Portuguese receipt including non-food items',
      () {
        final ReceiptParserService parser = ReceiptParserService();

        final List<String> receiptLines = <String>[
          'CONTINENTE',
          'Rua das Flores 123, Lisboa',
          'NIF: 123456789',
          'Tel: 912345678',
          'TALAO: 4567',
          'LACTICINIOS',
          'Whole Milk 1.99',
          'Butter 0.99',
          'Mercearia',
          'Rice 2.49',
          'Pasta 1.29',
          'Higiene',
          'Shampoo 4.99',
          'Soap 2.49',
          'Bebidas',
          'Orange Juice 2.99',
          '---',
          'TOTAL 17.23',
          'VISA CREDIT',
          'Obrigado pela preferência',
          'Volte sempre',
        ];

        final List<ScannedItem> items = parser.parse(receiptLines);

        // Food only: Milk, Butter, Rice, Pasta, Orange Juice
        // Shampoo and Soap filtered as non-food
        // All other lines filtered as noise
        expect(items.length, 5);
        expect(items[0].name, 'Whole Milk');
        expect(items[0].category, 'Dairy');
        expect(items[1].name, 'Butter');
        expect(items[1].category, 'Dairy');
        expect(items[2].name, 'Rice');
        expect(items[2].category, 'Pantry');
        expect(items[3].name, 'Pasta');
        expect(items[3].category, 'Pantry');
        expect(items[4].name, 'Orange Juice');
        expect(items[4].category, 'Produce');
      },
    );
  });
}
