import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:whats_for_dinner/screens/add_food_screen.dart';
import 'package:whats_for_dinner/screens/my_foods_screen.dart';
import 'package:whats_for_dinner/services/camera_service.dart';
import 'package:whats_for_dinner/services/database_helper.dart';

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

class TestApp extends StatelessWidget {
  final CameraService cameraService;

  const TestApp({super.key, required this.cameraService});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "What's For Dinner",
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: _TestHomePage(cameraService: cameraService),
    );
  }
}

class _TestHomePage extends StatelessWidget {
  final CameraService cameraService;

  const _TestHomePage({required this.cameraService});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text("What's For Dinner"),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.restaurant_menu, size: 80, color: Colors.green),
              const SizedBox(height: 20),
              const Text(
                'Manage your food and recipes',
                style: TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 30),
              ElevatedButton.icon(
                key: const ValueKey('view_recipes_button'),
                onPressed: () {},
                icon: const Icon(Icons.storage),
                label: const Text('View Recipes'),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                key: const ValueKey('my_foods_button'),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const MyFoodsScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.fastfood),
                label: const Text('My Foods'),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                key: const ValueKey('open_camera_button'),
                onPressed: () {},
                icon: const Icon(Icons.camera),
                label: const Text('Open Camera'),
              ),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                key: const ValueKey('add_food_direct_button'),
                onPressed: () async {
                  final result = await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) =>
                          AddFoodScreen(cameraService: cameraService),
                    ),
                  );
                  if (result == true && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Food was saved successfully'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Add Food Direct'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late MockCameraService mockCameraService;
  late String tempPhotoPath;
  late Directory tempDir;

  setUp(() async {
    mockCameraService = MockCameraService();

    tempDir = Directory.systemTemp.createTempSync('food_test_');
    tempPhotoPath = '${tempDir.path}/test_meal.png';

    final validPngBytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
    );
    await File(tempPhotoPath).writeAsBytes(validPngBytes);

    mockCameraService.setPhotoPath(tempPhotoPath);

    await DatabaseHelper.instance.deleteDatabase();
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> scrollToSaveButton(WidgetTester tester) async {
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
  }

  group('Add New Food Flow', () {
    testWidgets(
      'should navigate to Add Food screen, take photo, fill form, save, and verify in database',
      (WidgetTester tester) async {
        await tester.pumpWidget(TestApp(cameraService: mockCameraService));
        await tester.pumpAndSettle();

        expect(find.text("What's For Dinner"), findsOneWidget);
        expect(
          find.byKey(const ValueKey('add_food_direct_button')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('add_food_direct_button')));
        await tester.pumpAndSettle();

        expect(find.text('Add New Food'), findsOneWidget);
        expect(find.byKey(const ValueKey('food_name_field')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('food_description_field')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('take_photo_button')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('take_photo_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('photo_preview')), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('food_name_field')),
          'Grilled Chicken Salad',
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('food_description_field')),
          'Fresh grilled chicken with mixed greens',
        );
        await tester.pumpAndSettle();

        await scrollToSaveButton(tester);

        await tester.tap(find.byKey(const ValueKey('save_food_button')));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(find.text('Food was saved successfully'), findsOneWidget);

        final foods = await DatabaseHelper.instance.getAllFoods();
        expect(foods, isNotEmpty);

        final savedFood = foods.first;
        expect(savedFood.name, 'Grilled Chicken Salad');
        expect(
          savedFood.description,
          'Fresh grilled chicken with mixed greens',
        );
        expect(savedFood.photoPath, tempPhotoPath);
        expect(savedFood.id, isNotNull);
      },
    );

    testWidgets('should verify saved food can be retrieved by ID', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(TestApp(cameraService: mockCameraService));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('add_food_direct_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('take_photo_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('food_name_field')),
        'Pasta Carbonara',
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('food_description_field')),
        'Classic Italian pasta with eggs and cheese',
      );
      await tester.pumpAndSettle();

      await scrollToSaveButton(tester);

      await tester.tap(find.byKey(const ValueKey('save_food_button')));
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();

      final foods = await DatabaseHelper.instance.getAllFoods();
      expect(foods, isNotEmpty);
      final savedFood = foods.first;

      final retrievedFood = await DatabaseHelper.instance.getFood(
        savedFood.id!,
      );
      expect(retrievedFood, isNotNull);
      expect(retrievedFood!.name, 'Pasta Carbonara');
      expect(
        retrievedFood.description,
        'Classic Italian pasta with eggs and cheese',
      );
      expect(retrievedFood.photoPath, tempPhotoPath);
    });

    testWidgets('should save multiple foods and verify all entries exist', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(TestApp(cameraService: mockCameraService));
      await tester.pumpAndSettle();

      final testFoods = [
        {'name': 'Sushi Roll', 'description': 'Fresh salmon and avocado roll'},
        {'name': 'Beef Tacos', 'description': 'Spicy beef with fresh salsa'},
        {
          'name': 'Veggie Burger',
          'description': 'Plant-based patty with fixings',
        },
      ];

      for (final foodData in testFoods) {
        await tester.dragUntilVisible(
          find.byKey(const ValueKey('add_food_direct_button')),
          find.byType(SingleChildScrollView),
          const Offset(0, -50),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('add_food_direct_button')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('take_photo_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('food_name_field')),
          foodData['name']!,
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('food_description_field')),
          foodData['description']!,
        );
        await tester.pumpAndSettle();

        await scrollToSaveButton(tester);

        await tester.tap(find.byKey(const ValueKey('save_food_button')));
        await tester.pumpAndSettle();
        await tester.pumpAndSettle();
      }

      final foods = await DatabaseHelper.instance.getAllFoods();
      expect(foods.length, 3);

      expect(foods.any((f) => f.name == 'Sushi Roll'), isTrue);
      expect(foods.any((f) => f.name == 'Beef Tacos'), isTrue);
      expect(foods.any((f) => f.name == 'Veggie Burger'), isTrue);

      for (final food in foods) {
        expect(food.photoPath, tempPhotoPath);
        expect(food.id, isNotNull);
      }
    });

    testWidgets(
      'should show validation error when saving without filling form',
      (WidgetTester tester) async {
        await tester.pumpWidget(TestApp(cameraService: mockCameraService));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('add_food_direct_button')));
        await tester.pumpAndSettle();

        await scrollToSaveButton(tester);

        await tester.tap(find.byKey(const ValueKey('save_food_button')));
        await tester.pumpAndSettle();

        expect(find.text('Please enter a food name'), findsOneWidget);
        expect(find.text('Please enter a description'), findsOneWidget);

        final foods = await DatabaseHelper.instance.getAllFoods();
        expect(foods, isEmpty);
      },
    );

    testWidgets(
      'should navigate via My Foods screen and verify food appears in list',
      (WidgetTester tester) async {
        await tester.pumpWidget(TestApp(cameraService: mockCameraService));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('add_food_direct_button')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('take_photo_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('food_name_field')),
          'Chicken Tikka Masala',
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('food_description_field')),
          'Creamy tomato curry with tender chicken',
        );
        await tester.pumpAndSettle();

        await scrollToSaveButton(tester);

        await tester.tap(find.byKey(const ValueKey('save_food_button')));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(find.text("What's For Dinner"), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('my_foods_button')));
        await tester.pumpAndSettle();

        expect(find.text('My Foods'), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 1));

        expect(find.text('Chicken Tikka Masala'), findsOneWidget);
        expect(
          find.text('Creamy tomato curry with tender chicken'),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('foods_list')), findsOneWidget);
      },
    );
  });
}
