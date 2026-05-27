import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/models/food.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late FirestoreService firestoreService;
  const String userId = 'test-user-id';

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    firestoreService = FirestoreService(db: fakeFirestore);
  });

  group('Shopping List Logic', () {
    test('adds multiple items in a batch', () async {
      final List<Map<String, dynamic>> items = <Map<String, dynamic>>[
        <String, dynamic>{'name': 'Flour', 'quantity': 1.0, 'unit': 'kg'},
        <String, dynamic>{'name': 'Sugar', 'quantity': 500.0, 'unit': 'g'},
      ];

      await firestoreService.addMultipleToShoppingList(userId, items);

      final QuerySnapshot<Map<String, dynamic>> snapshot = await fakeFirestore
          .collection('users')
          .doc(userId)
          .collection('shopping_list')
          .get();

      expect(snapshot.docs.length, 2);
      expect(
        snapshot.docs.any(
          (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              doc.data()['name'] == 'Flour',
        ),
        true,
      );
      expect(
        snapshot.docs.any(
          (QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              doc.data()['name'] == 'Sugar',
        ),
        true,
      );
    });

    test('handles empty batch add gracefully', () async {
      await firestoreService.addMultipleToShoppingList(
        userId,
        <Map<String, dynamic>>[],
      );
      final QuerySnapshot<Map<String, dynamic>> snapshot = await fakeFirestore
          .collection('users')
          .doc(userId)
          .collection('shopping_list')
          .get();
      expect(snapshot.docs.isEmpty, true);
    });

    test('clears only the specified user\'s shopping list', () async {
      const String otherUser = 'other-user';
      await firestoreService.addToShoppingList(userId, <String, dynamic>{
        'name': 'User Item',
      });
      await firestoreService.addToShoppingList(otherUser, <String, dynamic>{
        'name': 'Other Item',
      });

      await firestoreService.clearShoppingList(userId);

      final QuerySnapshot<Map<String, dynamic>> userSnap = await fakeFirestore
          .collection('users')
          .doc(userId)
          .collection('shopping_list')
          .get();
      final QuerySnapshot<Map<String, dynamic>> otherSnap = await fakeFirestore
          .collection('users')
          .doc(otherUser)
          .collection('shopping_list')
          .get();

      expect(userSnap.docs.isEmpty, true);
      expect(otherSnap.docs.length, 1);
    });

    test(
      'adds item to shopping list when quantity drops below threshold and auto-refill is ON',
      () async {
        // 1. Enable auto-refill
        await firestoreService.setAutoRefill(userId, true);

        // 2. Add a food item
        final Food food = Food(
          name: 'Milk',
          description: 'Fresh milk',
          quantity: 3.0,
          minThreshold: 2.0,
          category: 'Dairy',
          unit: 'L',
          userId: userId,
        );
        final DocumentReference<Map<String, dynamic>> docRef =
            await firestoreService.addFood(userId, food.toMap());
        final String foodId = docRef.id;

        // 3. Update quantity to below threshold
        await firestoreService.updateFood(
          userId,
          foodId,
          food.copyWith(quantity: 1.0).toMap(),
        );

        // 4. Verify shopping list
        final QuerySnapshot<Map<String, dynamic>> snapshot = await fakeFirestore
            .collection('users')
            .doc(userId)
            .collection('shopping_list')
            .get();

        expect(snapshot.docs.length, 1);
        expect(snapshot.docs.first.data()['name'], 'Milk');
        expect(snapshot.docs.first.data()['status'], 'Low Stock');
      },
    );

    test('does NOT add to shopping list if auto-refill is OFF', () async {
      // 1. Disable auto-refill
      await firestoreService.setAutoRefill(userId, false);

      // 2. Add a food item
      final Food food = Food(
        name: 'Milk',
        description: 'Fresh milk',
        quantity: 3.0,
        minThreshold: 2.0,
        userId: userId,
      );
      final DocumentReference<Map<String, dynamic>> docRef =
          await firestoreService.addFood(userId, food.toMap());

      // 3. Update quantity to below threshold
      await firestoreService.updateFood(
        userId,
        docRef.id,
        food.copyWith(quantity: 1.0).toMap(),
      );

      // 4. Verify shopping list is empty
      final QuerySnapshot<Map<String, dynamic>> snapshot = await fakeFirestore
          .collection('users')
          .doc(userId)
          .collection('shopping_list')
          .get();

      expect(snapshot.docs.length, 0);
    });

    test('avoids duplicate entries in shopping list', () async {
      await firestoreService.setAutoRefill(userId, true);

      final Food food = Food(
        name: 'Milk',
        description: 'Fresh milk',
        quantity: 3.0,
        minThreshold: 2.0,
        userId: userId,
      );
      final DocumentReference<Map<String, dynamic>> docRef =
          await firestoreService.addFood(userId, food.toMap());

      // Update multiple times
      await firestoreService.updateFood(
        userId,
        docRef.id,
        food.copyWith(quantity: 1.0).toMap(),
      );
      await firestoreService.updateFood(
        userId,
        docRef.id,
        food.copyWith(quantity: 0.5).toMap(),
      );

      final QuerySnapshot<Map<String, dynamic>> snapshot = await fakeFirestore
          .collection('users')
          .doc(userId)
          .collection('shopping_list')
          .get();

      expect(snapshot.docs.length, 1);
    });
  });
}
