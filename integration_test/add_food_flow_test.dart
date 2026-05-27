// Acceptance test for PBI #85 — Smart Inventory Management
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:whats_for_dinner/main.dart';
import 'package:whats_for_dinner/services/camera_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_for_dinner/services/theme_provider.dart';

class MockCameraService implements CameraService {
  String? _fakePhotoPath;

  void setPhotoPath(String path) {
    _fakePhotoPath = path;
  }

  @override
  Future<String?> takePhoto() async {
    return _fakePhotoPath;
  }

  @override
  Future<String?> pickFromGallery() async {
    return _fakePhotoPath;
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late MockCameraService mockCameraService;
  late String tempPhotoPath;
  late Directory tempDir;
  late ThemeProvider themeProvider;

  const String testEmail = 'email@gmail.com';
  const String testPassword = 'asdasdasd';

  setUpAll(() async {
    await Firebase.initializeApp();
    await FirebaseAuth.instance.signOut();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    themeProvider = ThemeProvider(prefs);
  });

  setUp(() async {
    mockCameraService = MockCameraService();

    tempDir = Directory.systemTemp.createTempSync('food_test_');
    tempPhotoPath = '${tempDir.path}/test_meal.png';

    final Uint8List validPngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    );
    await File(tempPhotoPath).writeAsBytes(validPngBytes);

    mockCameraService.setPhotoPath(tempPhotoPath);
  });

  tearDown(() async {
    await FirebaseAuth.instance.signOut();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> loginAsUser(WidgetTester tester) async {
    await tester.enterText(find.byType(TextFormField).at(0), testEmail);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(1), testPassword);
    await tester.pumpAndSettle();

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey<String>('login_submit')));
    await tester.pumpAndSettle();
  }

  group('Authentication', () {
    testWidgets('should show login screen on app launch', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MyApp(themeProvider: themeProvider));
      await tester.pumpAndSettle(const Duration(seconds: 1));

      expect(find.text("What's For Dinner"), findsOneWidget);
      expect(find.text('Sign in to continue'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('login_submit')),
        findsOneWidget,
      );
    });

    testWidgets('should login and show home screen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MyApp(themeProvider: themeProvider));
      await tester.pumpAndSettle(const Duration(seconds: 1));

      await loginAsUser(tester);

      expect(find.text('Smart Cooking'), findsOneWidget);
      expect(find.text('Recipe Finder'), findsOneWidget);
    });

    testWidgets('should logout and return to login screen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MyApp(themeProvider: themeProvider));
      await tester.pumpAndSettle(const Duration(seconds: 1));

      await loginAsUser(tester);

      await tester.tap(find.byKey(const ValueKey<String>('nav_profile')));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.logout));
      await tester.pumpAndSettle();

      expect(find.text('Sign in to continue'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('login_submit')),
        findsOneWidget,
      );
    });
  });

  group('Add New Food Flow', () {
    testWidgets('should navigate to Add Food screen, fill form, and save', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MyApp(themeProvider: themeProvider));
      await tester.pumpAndSettle(const Duration(seconds: 1));

      await loginAsUser(tester);

      await tester.tap(find.byKey(const ValueKey<String>('nav_pantry')));
      await tester.pumpAndSettle();

      expect(find.text('Pantry Inventory'), findsOneWidget);

      await tester.tap(find.byKey(const Key('add_food_button')));
      await tester.pumpAndSettle();

      expect(find.text('Add New Food'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('food_name_field')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('food_description_field')),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey<String>('food_name_field')),
        'Grilled Chicken Salad',
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('food_description_field')),
        'Fresh grilled chicken with mixed greens',
      );
      await tester.pumpAndSettle();

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('save_food_button')));
      await tester.pumpAndSettle();
    });

    testWidgets('should allow selecting a unit from dropdown', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(MyApp(themeProvider: themeProvider));
      await tester.pumpAndSettle(const Duration(seconds: 1));

      await loginAsUser(tester);

      await tester.tap(find.byKey(const ValueKey<String>('nav_pantry')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('add_food_button')));
      await tester.pumpAndSettle();

      expect(find.text('Add New Food'), findsOneWidget);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('unit_dropdown')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('g').last);
      await tester.pumpAndSettle();

      expect(find.text('g'), findsWidgets);
    });

    testWidgets(
      'should show validation error when saving without filling form',
      (WidgetTester tester) async {
        await tester.pumpWidget(MyApp(themeProvider: themeProvider));
        await tester.pumpAndSettle(const Duration(seconds: 1));

        await loginAsUser(tester);

        await tester.tap(find.byKey(const ValueKey<String>('nav_pantry')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('add_food_button')));
        await tester.pumpAndSettle();

        await tester.drag(
          find.byType(SingleChildScrollView),
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey<String>('save_food_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Please enter a food name'), findsOneWidget);
      },
    );
  });
}
