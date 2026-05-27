import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/models/food.dart';
import 'package:whats_for_dinner/screens/food_detail_screen.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';

class MockAuthService extends Mock implements AuthService {}

class MockUser extends Mock implements User {}

void main() {
  late FakeFirebaseFirestore fakeDb;
  late FirestoreService firestoreService;
  late MockAuthService mockAuthService;
  late MockUser mockUser;

  setUp(() {
    fakeDb = FakeFirebaseFirestore();
    firestoreService = FirestoreService(db: fakeDb);
    mockAuthService = MockAuthService();
    mockUser = MockUser();

    when(() => mockAuthService.currentUser).thenReturn(mockUser);
    when(() => mockUser.uid).thenReturn('test_user');
  });

  Widget createWidgetUnderTest(Food food) {
    return MaterialApp(
      theme: ThemeData(useMaterial3: false),
      home: FoodDetailScreen(
        food: food,
        firestoreService: firestoreService,
        authService: mockAuthService,
      ),
    );
  }

  group('FoodDetailScreen', () {
    testWidgets('renders food details correctly', (WidgetTester tester) async {
      final Food food = Food(
        id: '1',
        name: 'Banana',
        description: 'A yellow fruit',
        quantity: 5,
        unit: 'pcs',
        userId: 'test_user',
        expirationDate: DateTime.now().add(const Duration(days: 5)),
      );

      // Seed database
      await fakeDb
          .collection('users')
          .doc('test_user')
          .collection('foods')
          .doc('1')
          .set(food.toMap());

      await tester.pumpWidget(createWidgetUnderTest(food));
      await tester.pumpAndSettle();

      expect(find.text('Banana'), findsOneWidget);
      expect(find.text('A yellow fruit'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('pcs'), findsAtLeastNWidgets(1));
      expect(find.text('Expires in 5 days'), findsOneWidget);
    });

    testWidgets('renders "Expired" subtitle', (WidgetTester tester) async {
      final Food food = Food(
        id: '2',
        name: 'Old Milk',
        description: '',
        userId: 'test_user',
        expirationDate: DateTime.now().subtract(const Duration(days: 1)),
      );

      await fakeDb
          .collection('users')
          .doc('test_user')
          .collection('foods')
          .doc('2')
          .set(food.toMap());

      await tester.pumpWidget(createWidgetUnderTest(food));
      await tester.pumpAndSettle();
      expect(find.text('Expired'), findsOneWidget);
    });

    testWidgets('deletes food when confirmed', (WidgetTester tester) async {
      final Food food = Food(
        id: '1',
        name: 'Milk',
        description: '',
        userId: 'test_user',
      );

      await fakeDb
          .collection('users')
          .doc('test_user')
          .collection('foods')
          .doc('1')
          .set(food.toMap());

      // Use a Navigator so that Navigator.pop works after auto-deletion
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: Builder(
            builder: (BuildContext context) => Scaffold(
              body: ElevatedButton(
                key: const ValueKey<String>('go_to_detail'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (BuildContext context) => FoodDetailScreen(
                        food: food,
                        firestoreService: firestoreService,
                        authService: mockAuthService,
                      ),
                    ),
                  );
                },
                child: const Text('Go'),
              ),
            ),
          ),
        ),
      );

      // Navigate to the detail screen
      await tester.tap(find.byKey(const ValueKey<String>('go_to_detail')));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.byIcon(Icons.delete_outline),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Delete Item?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      final DocumentSnapshot<Map<String, dynamic>> doc = await fakeDb
          .collection('users')
          .doc('test_user')
          .collection('foods')
          .doc('1')
          .get();
      expect(doc.exists, isFalse);
    });
  });
}
