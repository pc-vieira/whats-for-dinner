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

  testWidgets('Scenario: User deducts a portion via custom amount', (
    WidgetTester tester,
  ) async {
    // Given I currently have "1000g of Rice" logged in my digital pantry
    final Food rice = Food(
      id: 'rice_id',
      name: 'Rice',
      description: 'White Rice',
      quantity: 1000,
      totalQuantity: 1000,
      unit: 'g',
      userId: 'test_user',
    );
    await fakeDb
        .collection('users')
        .doc('test_user')
        .collection('foods')
        .doc('rice_id')
        .set(rice.toMap());

    await tester.pumpWidget(createWidgetUnderTest(rice));
    await tester.pumpAndSettle();

    // Verify initial state shows 1000g
    expect(find.text('1000'), findsOneWidget);

    // When I manually log that I consumed "250g" via custom amount dialog
    final Finder customBtnFinder = find.byKey(
      const ValueKey<String>('custom_amount_btn'),
    );
    await tester.ensureVisible(customBtnFinder);
    await tester.pumpAndSettle();
    await tester.tap(customBtnFinder);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('custom_amount_input')),
      '250',
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('custom_amount_submit')),
    );
    await tester.pumpAndSettle();

    // Then the Quantity Monitor should instantly update the remaining stock of Rice to "750g"
    expect(find.text('750'), findsOneWidget);

    // Verify database is updated
    final DocumentSnapshot<Map<String, dynamic>> doc = await fakeDb
        .collection('users')
        .doc('test_user')
        .collection('foods')
        .doc('rice_id')
        .get();
    expect(doc.data()?['quantity'], 750.0);
  });

  testWidgets(
    'Scenario: User deducts the exact amount — item is auto-removed',
    (WidgetTester tester) async {
      // Given I currently have "500ml of Milk" logged in my digital pantry
      final Food milk = Food(
        id: 'milk_id',
        name: 'Milk',
        description: 'Whole Milk',
        quantity: 500,
        totalQuantity: 500,
        unit: 'ml',
        userId: 'test_user',
      );
      await fakeDb
          .collection('users')
          .doc('test_user')
          .collection('foods')
          .doc('milk_id')
          .set(milk.toMap());

      await tester.pumpWidget(createWidgetUnderTest(milk));
      await tester.pumpAndSettle();

      // When I log that I used "500ml" via custom amount dialog
      final Finder customBtnFinder = find.byKey(
        const ValueKey<String>('custom_amount_btn'),
      );
      await tester.ensureVisible(customBtnFinder);
      await tester.pumpAndSettle();
      await tester.tap(customBtnFinder);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('custom_amount_input')),
        '500',
      );
      await tester.tap(
        find.byKey(const ValueKey<String>('custom_amount_submit')),
      );
      await tester.pumpAndSettle();

      // Then the item should be deleted from the database
      final DocumentSnapshot<Map<String, dynamic>> doc = await fakeDb
          .collection('users')
          .doc('test_user')
          .collection('foods')
          .doc('milk_id')
          .get();
      expect(doc.exists, isFalse);
    },
  );

  testWidgets('Scenario: User tries to deduct more than available', (
    WidgetTester tester,
  ) async {
    // Given I currently have "3 eggs" logged in my digital pantry
    final Food eggs = Food(
      id: 'eggs_id',
      name: 'Eggs',
      description: 'Brown Eggs',
      quantity: 3,
      totalQuantity: 3,
      unit: 'items',
      userId: 'test_user',
    );
    await fakeDb
        .collection('users')
        .doc('test_user')
        .collection('foods')
        .doc('eggs_id')
        .set(eggs.toMap());

    await tester.pumpWidget(createWidgetUnderTest(eggs));
    await tester.pumpAndSettle();

    // When I try to log that I used "5 eggs" via custom amount dialog
    final Finder customBtnFinder = find.byKey(
      const ValueKey<String>('custom_amount_btn'),
    );
    await tester.ensureVisible(customBtnFinder);
    await tester.pumpAndSettle();
    await tester.tap(customBtnFinder);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('custom_amount_input')),
      '5',
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('custom_amount_submit')),
    );
    await tester.pumpAndSettle();

    // Then the system should show an error "Not enough stock"
    expect(
      find.byKey(const ValueKey<String>('error_snackbar')),
      findsOneWidget,
    );
    expect(find.text('Not enough stock'), findsOneWidget);

    // And the quantity of eggs should remain "3"
    expect(find.text('3'), findsOneWidget);
    final DocumentSnapshot<Map<String, dynamic>> doc = await fakeDb
        .collection('users')
        .doc('test_user')
        .collection('foods')
        .doc('eggs_id')
        .get();
    expect(doc.data()?['quantity'], 3.0);
  });

  testWidgets('Scenario: User undoes a recent deduction', (
    WidgetTester tester,
  ) async {
    // Given I logged a consumption of "250g of Rice" moments ago (initially had 1000g)
    final Food rice = Food(
      id: 'rice_id',
      name: 'Rice',
      description: 'White Rice',
      quantity: 1000,
      totalQuantity: 1000,
      unit: 'g',
      userId: 'test_user',
    );
    await fakeDb
        .collection('users')
        .doc('test_user')
        .collection('foods')
        .doc('rice_id')
        .set(rice.toMap());

    await tester.pumpWidget(createWidgetUnderTest(rice));
    await tester.pumpAndSettle();

    // Log 250g via custom amount dialog
    final Finder customBtnFinder = find.byKey(
      const ValueKey<String>('custom_amount_btn'),
    );
    await tester.ensureVisible(customBtnFinder);
    await tester.pumpAndSettle();
    await tester.tap(customBtnFinder);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('custom_amount_input')),
      '250',
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('custom_amount_submit')),
    );
    await tester.pumpAndSettle();

    // Verify stock is 750g
    expect(find.text('750'), findsOneWidget);

    // Scroll undo button into view
    final Finder undoBtnFinder = find.byKey(
      const ValueKey<String>('undo_btn_0'),
    );
    await tester.ensureVisible(undoBtnFinder);
    await tester.pumpAndSettle();

    // When I tap "Undo" on the recent activity
    await tester.tap(undoBtnFinder);
    await tester.pumpAndSettle();

    // Then the stock of Rice should return to "1000g"
    expect(find.text('1000'), findsOneWidget);
    final DocumentSnapshot<Map<String, dynamic>> doc = await fakeDb
        .collection('users')
        .doc('test_user')
        .collection('foods')
        .doc('rice_id')
        .get();
    expect(doc.data()?['quantity'], 1000.0);
  });

  testWidgets('Scenario: User restocks an ingredient and undoes it', (
    WidgetTester tester,
  ) async {
    // Given I currently have "2 pieces of Tomatoes" in my digital pantry
    final Food tomatoes = Food(
      id: 'tomatoes_id',
      name: 'Tomatoes',
      description: 'Fresh Tomatoes',
      quantity: 2,
      totalQuantity: 2,
      unit: 'items',
      userId: 'test_user',
    );
    await fakeDb
        .collection('users')
        .doc('test_user')
        .collection('foods')
        .doc('tomatoes_id')
        .set(tomatoes.toMap());

    await tester.pumpWidget(createWidgetUnderTest(tomatoes));
    await tester.pumpAndSettle();

    // Verify initial stock
    expect(find.text('2'), findsOneWidget);

    // When I tap "Restock" button, enter "3" and submit
    final Finder restockBtnFinder = find.byKey(
      const ValueKey<String>('restock_btn'),
    );
    await tester.ensureVisible(restockBtnFinder);
    await tester.pumpAndSettle();
    await tester.tap(restockBtnFinder);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('custom_restock_input')),
      '3',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('custom_restock_description')),
      'Bought fresh tomatoes',
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('custom_restock_submit')),
    );
    await tester.pumpAndSettle();

    // Then the stock of Tomatoes should update to "5" (2 + 3)
    expect(find.text('5'), findsOneWidget);

    // Verify database is updated
    final DocumentSnapshot<Map<String, dynamic>> doc = await fakeDb
        .collection('users')
        .doc('test_user')
        .collection('foods')
        .doc('tomatoes_id')
        .get();
    expect(doc.data()?['quantity'], 5.0);
    expect(doc.data()?['totalQuantity'], 5.0);

    // When I tap "Undo" on the restock activity
    final Finder undoBtnFinder = find.byKey(
      const ValueKey<String>('undo_btn_0'),
    );
    await tester.ensureVisible(undoBtnFinder);
    await tester.pumpAndSettle();
    await tester.tap(undoBtnFinder);
    await tester.pumpAndSettle();

    // Then the stock of Tomatoes should return to "2"
    expect(find.text('2'), findsOneWidget);
    final DocumentSnapshot<Map<String, dynamic>> docUndone = await fakeDb
        .collection('users')
        .doc('test_user')
        .collection('foods')
        .doc('tomatoes_id')
        .get();
    expect(docUndone.data()?['quantity'], 2.0);
    expect(docUndone.data()?['totalQuantity'], 2.0);
  });

  testWidgets('Scenario: User deducts via custom amount with description', (
    WidgetTester tester,
  ) async {
    // Given I have a food item with 20 items
    final Food customFood = Food(
      id: 'custom_food_id',
      name: 'Custom Food',
      description: 'Test Food',
      quantity: 20,
      totalQuantity: 20,
      unit: 'items',
      userId: 'test_user',
    );
    await fakeDb
        .collection('users')
        .doc('test_user')
        .collection('foods')
        .doc('custom_food_id')
        .set(customFood.toMap());

    await tester.pumpWidget(createWidgetUnderTest(customFood));
    await tester.pumpAndSettle();

    // Verify initial state
    expect(find.text('20'), findsOneWidget);

    // When I deduct 5 items via the custom amount dialog
    final Finder customBtnFinder = find.byKey(
      const ValueKey<String>('custom_amount_btn'),
    );
    await tester.ensureVisible(customBtnFinder);
    await tester.pumpAndSettle();
    await tester.tap(customBtnFinder);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey<String>('custom_amount_input')),
      '5',
    );
    await tester.enterText(
      find.byKey(const ValueKey<String>('custom_amount_description')),
      'Used for cooking',
    );
    await tester.tap(
      find.byKey(const ValueKey<String>('custom_amount_submit')),
    );
    await tester.pumpAndSettle();

    // Then stock should decrease by 5 (from 20 to 15)
    expect(find.text('15'), findsOneWidget);

    // Verify database updates
    final DocumentSnapshot<Map<String, dynamic>> doc = await fakeDb
        .collection('users')
        .doc('test_user')
        .collection('foods')
        .doc('custom_food_id')
        .get();
    expect(doc.data()?['quantity'], 15.0);
  });

  testWidgets('Scenario: User resets total quantity to current quantity', (
    WidgetTester tester,
  ) async {
    // Given I have a food item with quantity 2 and totalQuantity 10
    final Food rice = Food(
      id: 'rice_id',
      name: 'Rice',
      description: 'White Rice',
      quantity: 2,
      totalQuantity: 10,
      unit: 'items',
      userId: 'test_user',
    );
    await fakeDb
        .collection('users')
        .doc('test_user')
        .collection('foods')
        .doc('rice_id')
        .set(rice.toMap());

    await tester.pumpWidget(createWidgetUnderTest(rice));
    await tester.pumpAndSettle();

    // Verify initial stock of 2
    expect(find.text('2'), findsOneWidget);

    // When I tap "Custom Amount..." to open the deduction dialog
    final Finder customBtnFinder = find.byKey(
      const ValueKey<String>('custom_amount_btn'),
    );
    await tester.ensureVisible(customBtnFinder);
    await tester.pumpAndSettle();
    await tester.tap(customBtnFinder);
    await tester.pumpAndSettle();

    // And tap the "Reset Total" button inside the dialog
    final Finder resetBtnFinder = find.byKey(
      const ValueKey<String>('reset_total_btn'),
    );
    await tester.tap(resetBtnFinder);
    await tester.pumpAndSettle();

    // Verify database updates
    final DocumentSnapshot<Map<String, dynamic>> doc = await fakeDb
        .collection('users')
        .doc('test_user')
        .collection('foods')
        .doc('rice_id')
        .get();
    expect(doc.data()?['totalQuantity'], 2.0);
  });
}
