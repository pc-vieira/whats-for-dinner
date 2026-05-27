import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/models/food.dart';
import 'package:whats_for_dinner/screens/food_detail_screen.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';

class MockFirestoreService extends Mock implements FirestoreService {}

class MockAuthService extends Mock implements AuthService {}

class MockUser extends Mock implements User {}

void main() {
  late MockFirestoreService mockFirestoreService;
  late MockAuthService mockAuthService;
  late MockUser mockUser;

  setUp(() {
    mockFirestoreService = MockFirestoreService();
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
        firestoreService: mockFirestoreService,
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

      await tester.pumpWidget(createWidgetUnderTest(food));

      expect(find.text('Banana'), findsOneWidget);
      expect(find.text('A yellow fruit'), findsOneWidget);
      expect(find.text('5 pcs'), findsOneWidget);
      expect(find.text('Fresh Items'), findsOneWidget);
    });

    testWidgets('renders "Expiring Soon" pill', (WidgetTester tester) async {
      final Food food = Food(
        name: 'Eggs',
        description: '',
        userId: 'test_user',
        expirationDate: DateTime.now().add(const Duration(days: 1)),
      );

      await tester.pumpWidget(createWidgetUnderTest(food));
      expect(find.text('Expiring Soon'), findsOneWidget);
    });

    testWidgets('renders "Expired" pill', (WidgetTester tester) async {
      final Food food = Food(
        name: 'Old Milk',
        description: '',
        userId: 'test_user',
        expirationDate: DateTime.now().subtract(const Duration(days: 1)),
      );

      await tester.pumpWidget(createWidgetUnderTest(food));
      expect(find.text('Expired'), findsOneWidget);
    });

    testWidgets('deletes food when confirmed', (WidgetTester tester) async {
      final Food food = Food(
        id: '1',
        name: 'Milk',
        description: '',
        userId: 'test_user',
      );

      when(
        () => mockFirestoreService.deleteFood(any<String>(), any<String>()),
      ).thenAnswer((_) async {});

      await tester.pumpWidget(createWidgetUnderTest(food));

      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();

      expect(find.text('Delete Item?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      verify(() => mockFirestoreService.deleteFood('test_user', '1')).called(1);
    });
  });
}
