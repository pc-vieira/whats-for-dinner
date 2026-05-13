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

  const String testEmail = 'email@gmail.com';
  const String testPassword = 'asdasdasd';

  setUpAll(() async {
    await Firebase.initializeApp();
    await FirebaseAuth.instance.signOut();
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

    await tester.tap(find.text('Sign In'), warnIfMissed: false);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  }

  group('Authentication', () {
    testWidgets('should show login screen on app launch', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle(const Duration(seconds: 3));

      expect(find.text("What's For Dinner"), findsOneWidget);
      expect(find.text('Sign in to continue'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
    });

    testWidgets('should login and show home screen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle(const Duration(seconds: 3));

      await loginAsUser(tester);

      expect(find.text("What's For Dinner"), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('my_foods_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('view_recipes_button')),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.logout), findsOneWidget);
    });

    testWidgets('should logout and return to login screen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle(const Duration(seconds: 3));

      await loginAsUser(tester);

      await tester.tap(find.byIcon(Icons.logout));
      await tester.pumpAndSettle(const Duration(seconds: 5));

      expect(find.text('Sign in to continue'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
    });
  });

  group('Add New Food Flow', () {
    testWidgets('should navigate to Add Food screen, fill form, and save', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle(const Duration(seconds: 3));

      await loginAsUser(tester);

      await tester.tap(find.byKey(const ValueKey<String>('my_foods_button')));
      await tester.pumpAndSettle();

      expect(find.text('My Foods'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('add_food_fab')));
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
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets(
      'should show validation error when saving without filling form',
      (WidgetTester tester) async {
        await tester.pumpWidget(const MyApp());
        await tester.pumpAndSettle(const Duration(seconds: 3));

        await loginAsUser(tester);

        await tester.tap(find.byKey(const ValueKey<String>('my_foods_button')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey<String>('add_food_fab')));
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
        expect(find.text('Please enter a description'), findsOneWidget);
      },
    );
  });
}
