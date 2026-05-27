import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:whats_for_dinner/models/food.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';

void main() {
  group('Quantity Monitor Database Unit & Integration Tests (25 Tests)', () {
    late FakeFirebaseFirestore fakeDb;
    late FirestoreService firestoreService;
    const String userId = 'test_user_id';

    setUp(() {
      fakeDb = FakeFirebaseFirestore();
      firestoreService = FirestoreService(db: fakeDb);
    });

    // Deduction (logConsumption)
    test(
      '1. Deducting stock successfully updates quantity and logs activity',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 10.0,
          totalQuantity: 10.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        await firestoreService.logConsumption(
          userId,
          'food_1',
          3.0,
          'Used 3 units',
        );

        final DocumentSnapshot<Map<String, dynamic>> snapshot = await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .get();

        expect(snapshot.data()?['quantity'], 7.0);
        expect(snapshot.data()?['totalQuantity'], 10.0);
      },
    );

    test(
      '2. Deducting exact stock amount deletes the item from the pantry',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 10.0,
          totalQuantity: 10.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        await firestoreService.logConsumption(
          userId,
          'food_1',
          10.0,
          'Used all',
        );

        final DocumentSnapshot<Map<String, dynamic>> snapshot = await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .get();

        expect(snapshot.exists, isFalse);
      },
    );

    test(
      '3. Deducting stock creates a log in consumption_logs subcollection with correct fields',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 10.0,
          totalQuantity: 10.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        await firestoreService.logConsumption(
          userId,
          'food_1',
          4.0,
          'Log testing',
        );

        final QuerySnapshot<Map<String, dynamic>> logs = await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .collection('consumption_logs')
            .get();

        expect(logs.docs.length, 1);
        final Map<String, dynamic> logData = logs.docs.first.data();
        expect(logData['amount'], 4.0);
        expect(logData['description'], 'Log testing');
        expect(logData['isRestock'], isNull);
        expect(logData['timestamp'], isNotNull);
      },
    );

    test(
      '4. Deducting more than available stock throws an exception',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 5.0,
          totalQuantity: 5.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        expect(
          () => firestoreService.logConsumption(
            userId,
            'food_1',
            6.0,
            'Too much',
          ),
          throwsA(
            isA<Exception>().having(
              (Exception e) => e.toString(),
              'message',
              contains('Not enough stock'),
            ),
          ),
        );

        final DocumentSnapshot<Map<String, dynamic>> snapshot = await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .get();
        expect(snapshot.data()?['quantity'], 5.0);
      },
    );

    test(
      '5. Deducting stock for a non-existent item throws an exception',
      () async {
        expect(
          () => firestoreService.logConsumption(
            userId,
            'non_existent',
            2.0,
            'test',
          ),
          throwsA(
            isA<Exception>().having(
              (Exception e) => e.toString(),
              'message',
              contains('Food item not found'),
            ),
          ),
        );
      },
    );

    test(
      '6. Deducting stock database transaction maintains atomic consistency (does not update quantity if error occurs)',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 10.0,
          totalQuantity: 10.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        try {
          await firestoreService.logConsumption(
            userId,
            'food_1',
            15.0,
            'Invalid',
          );
        } catch (_) {}

        final DocumentSnapshot<Map<String, dynamic>> snapshot = await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .get();
        expect(snapshot.data()?['quantity'], 10.0);
      },
    );

    // Restock (restock)
    test(
      '7. Restocking stock increments current quantity and increments totalQuantity',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 5.0,
          totalQuantity: 10.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        await firestoreService.restock(userId, 'food_1', 5.0, 'Restock 5');

        final DocumentSnapshot<Map<String, dynamic>> snapshot = await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .get();

        expect(snapshot.data()?['quantity'], 10.0);
        expect(snapshot.data()?['totalQuantity'], 15.0);
      },
    );

    test('8. Restocking stock logs activity with a negative amount', () async {
      final Food food = Food(
        id: 'food_1',
        name: 'Rice',
        description: 'White Rice',
        quantity: 5.0,
        totalQuantity: 10.0,
        userId: userId,
      );
      await fakeDb
          .collection('users')
          .doc(userId)
          .collection('foods')
          .doc('food_1')
          .set(food.toMap());

      await firestoreService.restock(userId, 'food_1', 3.0, 'Restock rice');

      final QuerySnapshot<Map<String, dynamic>> logs = await fakeDb
          .collection('users')
          .doc(userId)
          .collection('foods')
          .doc('food_1')
          .collection('consumption_logs')
          .get();

      expect(logs.docs.length, 1);
      expect(logs.docs.first.data()['amount'], -3.0);
    });

    test(
      '9. Restocking stock logs activity with isRestock set to true',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 5.0,
          totalQuantity: 10.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        await firestoreService.restock(userId, 'food_1', 3.0, 'Restock rice');

        final QuerySnapshot<Map<String, dynamic>> logs = await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .collection('consumption_logs')
            .get();

        expect(logs.docs.first.data()['isRestock'], true);
      },
    );

    test(
      '10. Restocking stock for a non-existent item throws an exception',
      () async {
        expect(
          () =>
              firestoreService.restock(userId, 'non_existent', 3.0, 'Restock'),
          throwsA(
            isA<Exception>().having(
              (Exception e) => e.toString(),
              'message',
              contains('Food item not found'),
            ),
          ),
        );
      },
    );

    // Undo (undoConsumption)
    test(
      '11. Undoing a regular consumption log restores current quantity and keeps totalQuantity unchanged',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 7.0,
          totalQuantity: 10.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        final DocumentReference<Map<String, dynamic>> logRef = fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .collection('consumption_logs')
            .doc('log_1');
        await logRef.set(<String, dynamic>{
          'amount': 3.0,
          'timestamp': FieldValue.serverTimestamp(),
          'description': 'Ate rice',
        });

        await firestoreService.undoConsumption(userId, 'food_1', 'log_1');

        final DocumentSnapshot<Map<String, dynamic>> snapshot = await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .get();

        expect(snapshot.data()?['quantity'], 10.0);
        expect(snapshot.data()?['totalQuantity'], 10.0);
      },
    );

    test(
      '12. Undoing a restock log decrements current quantity and decrements totalQuantity',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 10.0,
          totalQuantity: 15.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        final DocumentReference<Map<String, dynamic>> logRef = fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .collection('consumption_logs')
            .doc('log_1');
        await logRef.set(<String, dynamic>{
          'amount': -5.0,
          'timestamp': FieldValue.serverTimestamp(),
          'description': 'Restocked',
          'isRestock': true,
        });

        await firestoreService.undoConsumption(userId, 'food_1', 'log_1');

        final DocumentSnapshot<Map<String, dynamic>> snapshot = await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .get();

        expect(snapshot.data()?['quantity'], 5.0);
        expect(snapshot.data()?['totalQuantity'], 10.0);
      },
    );

    test(
      '13. Undoing a consumption log successfully deletes the log document',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 7.0,
          totalQuantity: 10.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        final DocumentReference<Map<String, dynamic>> logRef = fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .collection('consumption_logs')
            .doc('log_1');
        await logRef.set(<String, dynamic>{
          'amount': 3.0,
          'timestamp': FieldValue.serverTimestamp(),
          'description': 'Ate rice',
        });

        await firestoreService.undoConsumption(userId, 'food_1', 'log_1');

        final DocumentSnapshot<Map<String, dynamic>> logSnapshot = await logRef
            .get();
        expect(logSnapshot.exists, isFalse);
      },
    );

    test('14. Undoing a log that doesn\'t exist throws an exception', () async {
      final Food food = Food(
        id: 'food_1',
        name: 'Rice',
        description: 'White Rice',
        quantity: 10.0,
        totalQuantity: 10.0,
        userId: userId,
      );
      await fakeDb
          .collection('users')
          .doc(userId)
          .collection('foods')
          .doc('food_1')
          .set(food.toMap());

      expect(
        () => firestoreService.undoConsumption(
          userId,
          'food_1',
          'non_existent_log',
        ),
        throwsA(
          isA<Exception>().having(
            (Exception e) => e.toString(),
            'message',
            contains('Food item or log not found'),
          ),
        ),
      );
    });

    test(
      '15. Undoing a log for a food item that doesn\'t exist throws an exception',
      () async {
        expect(
          () =>
              firestoreService.undoConsumption(userId, 'non_existent', 'log_1'),
          throwsA(
            isA<Exception>().having(
              (Exception e) => e.toString(),
              'message',
              contains('Food item or log not found'),
            ),
          ),
        );
      },
    );

    test(
      '16. Clamping check: Undoing a restock log when current quantity is lower than deduction clamps new quantity and totalQuantity to 0',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 2.0,
          totalQuantity: 4.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        final DocumentReference<Map<String, dynamic>> logRef = fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .collection('consumption_logs')
            .doc('log_1');
        await logRef.set(<String, dynamic>{
          'amount': -5.0,
          'timestamp': FieldValue.serverTimestamp(),
          'description': 'Restocked',
          'isRestock': true,
        });

        await firestoreService.undoConsumption(userId, 'food_1', 'log_1');

        final DocumentSnapshot<Map<String, dynamic>> snapshot = await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .get();

        expect(snapshot.data()?['quantity'], 0.0);
        expect(snapshot.data()?['totalQuantity'], 0.0);
      },
    );

    // Reset Total (resetTotalQuantity)
    test(
      '17. Resetting total quantity updates totalQuantity to match quantity exactly',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 4.0,
          totalQuantity: 10.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        await firestoreService.resetTotalQuantity(userId, 'food_1');

        final DocumentSnapshot<Map<String, dynamic>> snapshot = await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .get();

        expect(snapshot.data()?['totalQuantity'], 4.0);
        expect(snapshot.data()?['quantity'], 4.0);
      },
    );

    test(
      '18. Resetting total quantity for a non-existent item throws an exception',
      () async {
        expect(
          () => firestoreService.resetTotalQuantity(userId, 'non_existent'),
          throwsA(
            isA<Exception>().having(
              (Exception e) => e.toString(),
              'message',
              contains('Food item not found'),
            ),
          ),
        );
      },
    );

    // Streams (foodStream and consumptionLogsStream)
    test('19. foodStream emits initial food item data', () async {
      final Food food = Food(
        id: 'food_1',
        name: 'Rice',
        description: 'White Rice',
        quantity: 5.0,
        totalQuantity: 10.0,
        userId: userId,
      );
      await fakeDb
          .collection('users')
          .doc(userId)
          .collection('foods')
          .doc('food_1')
          .set(food.toMap());

      final Stream<DocumentSnapshot<Map<String, dynamic>>> stream =
          firestoreService.foodStream(userId, 'food_1');

      final DocumentSnapshot<Map<String, dynamic>> firstEvent =
          await stream.first;
      expect(firstEvent.exists, isTrue);
      expect(firstEvent.data()?['name'], 'Rice');
      expect(firstEvent.data()?['quantity'], 5.0);
    });

    test(
      '20. foodStream emits real-time updates when quantity is modified',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 5.0,
          totalQuantity: 10.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        final Stream<DocumentSnapshot<Map<String, dynamic>>> stream =
            firestoreService.foodStream(userId, 'food_1');

        final List<DocumentSnapshot<Map<String, dynamic>>> results =
            <DocumentSnapshot<Map<String, dynamic>>>[];
        final StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>
        subscription = stream.listen(results.add);

        await Future<void>.delayed(const Duration(milliseconds: 50));

        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .update(<String, dynamic>{'quantity': 8.0});
        await Future<void>.delayed(const Duration(milliseconds: 50));

        await subscription.cancel();

        expect(results.length, greaterThanOrEqualTo(2));
        expect(results.first.data()?['quantity'], 5.0);
        expect(results.last.data()?['quantity'], 8.0);
      },
    );

    test(
      '21. foodStream emits null/empty stream gracefully if document is deleted',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 5.0,
          totalQuantity: 10.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        final Stream<DocumentSnapshot<Map<String, dynamic>>> stream =
            firestoreService.foodStream(userId, 'food_1');

        final List<DocumentSnapshot<Map<String, dynamic>>> results =
            <DocumentSnapshot<Map<String, dynamic>>>[];
        final StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>
        subscription = stream.listen(results.add);

        await Future<void>.delayed(const Duration(milliseconds: 50));

        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .delete();
        await Future<void>.delayed(const Duration(milliseconds: 50));

        await subscription.cancel();

        expect(results.length, greaterThanOrEqualTo(2));
        expect(results.first.exists, isTrue);
        expect(results.last.exists, isFalse);
      },
    );

    test(
      '22. consumptionLogsStream returns empty list if no logs exist',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 5.0,
          totalQuantity: 10.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        final Stream<QuerySnapshot<Map<String, dynamic>>> stream =
            firestoreService.consumptionLogsStream(userId, 'food_1');

        final QuerySnapshot<Map<String, dynamic>> snapshot = await stream.first;
        expect(snapshot.docs, isEmpty);
      },
    );

    test(
      '23. consumptionLogsStream returns logs sorted by timestamp descending',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 5.0,
          totalQuantity: 10.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        final CollectionReference<Map<String, dynamic>> logsColl = fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .collection('consumption_logs');

        final DateTime baseTime = DateTime(2026, 5, 27, 10, 0, 0);

        await logsColl.doc('log_1').set(<String, dynamic>{
          'amount': 1.0,
          'description': 'Oldest',
          'timestamp': Timestamp.fromDate(
            baseTime.subtract(const Duration(minutes: 10)),
          ),
        });

        await logsColl.doc('log_2').set(<String, dynamic>{
          'amount': 2.0,
          'description': 'Newest',
          'timestamp': Timestamp.fromDate(baseTime),
        });

        final Stream<QuerySnapshot<Map<String, dynamic>>> stream =
            firestoreService.consumptionLogsStream(userId, 'food_1');

        final QuerySnapshot<Map<String, dynamic>> snapshot = await stream.first;
        expect(snapshot.docs.length, 2);
        expect(snapshot.docs[0].id, 'log_2');
        expect(snapshot.docs[1].id, 'log_1');
      },
    );

    test(
      '24. consumptionLogsStream emits new values in real-time when logs are added',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 5.0,
          totalQuantity: 10.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        final Stream<QuerySnapshot<Map<String, dynamic>>> stream =
            firestoreService.consumptionLogsStream(userId, 'food_1');

        final List<QuerySnapshot<Map<String, dynamic>>> results =
            <QuerySnapshot<Map<String, dynamic>>>[];
        final StreamSubscription<QuerySnapshot<Map<String, dynamic>>>
        subscription = stream.listen(results.add);

        await Future<void>.delayed(const Duration(milliseconds: 50));

        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .collection('consumption_logs')
            .doc('log_1')
            .set(<String, dynamic>{
              'amount': 1.0,
              'description': 'Log 1',
              'timestamp': FieldValue.serverTimestamp(),
            });

        await Future<void>.delayed(const Duration(milliseconds: 50));
        await subscription.cancel();

        expect(results.length, greaterThanOrEqualTo(2));
        expect(results.first.docs, isEmpty);
        expect(results.last.docs.length, 1);
        expect(results.last.docs.first.data()['description'], 'Log 1');
      },
    );

    test(
      '25. consumptionLogsStream emits new values in real-time when logs are undone/deleted',
      () async {
        final Food food = Food(
          id: 'food_1',
          name: 'Rice',
          description: 'White Rice',
          quantity: 5.0,
          totalQuantity: 10.0,
          userId: userId,
        );
        await fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .set(food.toMap());

        final CollectionReference<Map<String, dynamic>> logsColl = fakeDb
            .collection('users')
            .doc(userId)
            .collection('foods')
            .doc('food_1')
            .collection('consumption_logs');

        await logsColl.doc('log_1').set(<String, dynamic>{
          'amount': 1.0,
          'description': 'Log 1',
          'timestamp': FieldValue.serverTimestamp(),
        });

        final Stream<QuerySnapshot<Map<String, dynamic>>> stream =
            firestoreService.consumptionLogsStream(userId, 'food_1');

        final List<QuerySnapshot<Map<String, dynamic>>> results =
            <QuerySnapshot<Map<String, dynamic>>>[];
        final StreamSubscription<QuerySnapshot<Map<String, dynamic>>>
        subscription = stream.listen(results.add);

        await Future<void>.delayed(const Duration(milliseconds: 50));

        await logsColl.doc('log_1').delete();
        await Future<void>.delayed(const Duration(milliseconds: 50));

        await subscription.cancel();

        expect(results.length, greaterThanOrEqualTo(2));
        expect(results.first.docs.length, 1);
        expect(results.last.docs, isEmpty);
      },
    );
  });
}
