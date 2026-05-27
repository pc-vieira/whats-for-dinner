import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/models/food.dart';
import 'package:whats_for_dinner/screens/add_food_screen.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/camera_service.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';

class MockFirestoreService extends Mock implements FirestoreService {}

class MockAuthService extends Mock implements AuthService {}

class MockCameraService extends Mock implements CameraService {}

class MockUser extends Mock implements User {}

void main() {
  late MockFirestoreService mockFirestoreService;
  late MockAuthService mockAuthService;
  late MockCameraService mockCameraService;
  late MockUser mockUser;

  setUp(() {
    mockFirestoreService = MockFirestoreService();
    mockAuthService = MockAuthService();
    mockCameraService = MockCameraService();
    mockUser = MockUser();

    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(() => mockUser.uid).thenReturn('test_user');
  });

  Widget createWidgetUnderTest() {
    return MaterialApp(
      theme: ThemeData(useMaterial3: false),
      home: AddFoodScreen(
        firestoreService: mockFirestoreService,
        authService: mockAuthService,
        cameraService: mockCameraService,
      ),
    );
  }

  Widget createWidgetUnderTestWithFoodToEdit(Food food) {
    return MaterialApp(
      theme: ThemeData(useMaterial3: false),
      home: AddFoodScreen(
        foodToEdit: food,
        firestoreService: mockFirestoreService,
        authService: mockAuthService,
        cameraService: mockCameraService,
      ),
    );
  }

  group('AddFoodScreen', () {
    testWidgets('renders all fields', (WidgetTester tester) async {
      await tester.pumpWidget(createWidgetUnderTest());
      expect(find.text('Add New Food'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('food_name_field')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('food_description_field')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('save_food_button')),
        findsOneWidget,
      );
    });

    testWidgets('shows validation error when name is empty', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(createWidgetUnderTest());
      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('save_food_button')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('save_food_button')));
      await tester.pumpAndSettle();
      expect(find.text('Please enter a food name'), findsOneWidget);
    });

    testWidgets('calls addFood when form is valid', (
      WidgetTester tester,
    ) async {
      when(
        () => mockFirestoreService.addFood(
          any<String>(),
          any<Map<String, dynamic>>(),
        ),
      ).thenAnswer((_) async => FakeDocumentReference());

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.enterText(
        find.byKey(const ValueKey<String>('food_name_field')),
        'Banana',
      );
      await tester.enterText(
        find.byKey(const ValueKey<String>('food_description_field')),
        'Yellow fruit',
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('save_food_button')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('save_food_button')));
      await tester.pumpAndSettle();

      verify(
        () => mockFirestoreService.addFood(
          'test_user',
          any<Map<String, dynamic>>(),
        ),
      ).called(1);
    });

    testWidgets('pre-fills fields when editing an existing food', (
      WidgetTester tester,
    ) async {
      final Food food = Food(
        id: '123',
        name: 'Test Food',
        description: 'Test description',
        quantity: 3.5,
        unit: 'kg',
        category: 'Dairy',
        minThreshold: 1.0,
        userId: 'test_user',
        expirationDate: DateTime.now().add(const Duration(days: 5)),
      );

      await tester.pumpWidget(createWidgetUnderTestWithFoodToEdit(food));

      expect(find.text('Edit Food'), findsOneWidget);
      expect(find.text('Test Food'), findsOneWidget);
      expect(find.text('Test description'), findsOneWidget);
      expect(find.text('Dairy'), findsOneWidget);

      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();

      expect(find.text('kg'), findsWidgets);
    });

    testWidgets('calls updateFood when editing an existing food', (
      WidgetTester tester,
    ) async {
      when(
        () => mockFirestoreService.updateFood(
          any<String>(),
          any<String>(),
          any<Map<String, dynamic>>(),
        ),
      ).thenAnswer((_) async {});

      final Food food = Food(
        id: 'edit-123',
        name: 'Edit Me',
        description: 'Will be updated',
        quantity: 2.0,
        unit: 'items',
        userId: 'test_user',
      );

      await tester.pumpWidget(createWidgetUnderTestWithFoodToEdit(food));

      await tester.ensureVisible(
        find.byKey(const ValueKey<String>('save_food_button')),
      );
      await tester.tap(find.byKey(const ValueKey<String>('save_food_button')));
      await tester.pumpAndSettle();

      verify(
        () => mockFirestoreService.updateFood(
          'test_user',
          'edit-123',
          any<Map<String, dynamic>>(),
        ),
      ).called(1);
    });

    testWidgets('picks photo from gallery', (WidgetTester tester) async {
      when(
        () => mockCameraService.pickFromGallery(),
      ).thenAnswer((_) async => 'fake/path/image.png');

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.tap(find.byKey(const ValueKey<String>('gallery_button')));
      await tester.pumpAndSettle();

      verify(() => mockCameraService.pickFromGallery()).called(1);
    });

    testWidgets(
      'calls addFood with custom serving and prep sizes when provided',
      (WidgetTester tester) async {
        when(
          () => mockFirestoreService.addFood(
            any<String>(),
            any<Map<String, dynamic>>(),
          ),
        ).thenAnswer((_) async => FakeDocumentReference());

        await tester.pumpWidget(createWidgetUnderTest());
        await tester.enterText(
          find.byKey(const ValueKey<String>('food_name_field')),
          'Banana',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('food_description_field')),
          'Yellow fruit',
        );

        // Enter custom serving and prep sizes
        await tester.enterText(
          find.byKey(const ValueKey<String>('serving_size_input')),
          '2.5',
        );
        await tester.enterText(
          find.byKey(const ValueKey<String>('dinner_prep_input')),
          '10.0',
        );

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('save_food_button')),
        );
        await tester.tap(
          find.byKey(const ValueKey<String>('save_food_button')),
        );
        await tester.pumpAndSettle();

        final List<dynamic> captured = verify(
          () => mockFirestoreService.addFood(
            'test_user',
            captureAny<Map<String, dynamic>>(),
          ),
        ).captured;

        final Map<String, dynamic> data =
            captured.first as Map<String, dynamic>;
        expect(data['servingSize'], 2.5);
        expect(data['dinnerPrep'], 10.0);
      },
    );
  });
}

// ignore: subtype_of_sealed_class
class FakeDocumentReference extends Mock
    implements DocumentReference<Map<String, dynamic>> {
  @override
  Future<DocumentSnapshot<Map<String, dynamic>>> get([
    GetOptions? options,
  ]) async {
    return MockDocumentSnapshot();
  }
}

// ignore: subtype_of_sealed_class
class MockDocumentSnapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}
