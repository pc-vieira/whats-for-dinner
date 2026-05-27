import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/inventory_service.dart';

class MockFirestoreService extends Mock implements FirestoreService {}

// ignore: subtype_of_sealed_class
class MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

// ignore: subtype_of_sealed_class
class MockQueryDocumentSnapshot extends Mock
    implements QueryDocumentSnapshot<Map<String, dynamic>> {}

void main() {
  late InventoryService inventoryService;
  late MockFirestoreService mockFirestoreService;

  setUp(() {
    mockFirestoreService = MockFirestoreService();
    inventoryService = InventoryService(firestoreService: mockFirestoreService);
  });

  group('InventoryService', () {
    const String userId = 'test_user';

    test('addFood should call FirestoreService.addFood', () async {
      final Map<String, dynamic> foodData = <String, dynamic>{'name': 'Apple'};
      when(
        () => mockFirestoreService.addFood(
          any<String>(),
          any<Map<String, dynamic>>(),
        ),
      ).thenAnswer((_) async => FakeDocumentReference());

      await inventoryService.addFood(userId, foodData);

      verify(
        () => mockFirestoreService.addFood(userId, any<Map<String, dynamic>>()),
      ).called(1);
    });

    test('deleteFood should call FirestoreService.deleteFood', () async {
      const String foodId = 'food_123';
      when(
        () => mockFirestoreService.deleteFood(any<String>(), any<String>()),
      ).thenAnswer((_) async {});

      await inventoryService.deleteFood(userId, foodId);

      verify(() => mockFirestoreService.deleteFood(userId, foodId)).called(1);
    });

    test('getLowStockItems should return items below threshold', () async {
      final MockQuerySnapshot mockSnapshot = MockQuerySnapshot();
      final MockQueryDocumentSnapshot mockDoc1 = MockQueryDocumentSnapshot();
      final MockQueryDocumentSnapshot mockDoc2 = MockQueryDocumentSnapshot();

      when(() => mockDoc1.id).thenReturn('id1');
      when(() => mockDoc1.data()).thenReturn(<String, dynamic>{
        'name': 'Milk',
        'quantity': '0.5',
        'threshold': 1.0,
      });

      when(() => mockDoc2.id).thenReturn('id2');
      when(() => mockDoc2.data()).thenReturn(<String, dynamic>{
        'name': 'Eggs',
        'quantity': '12',
        'threshold': 6.0,
      });

      when(() => mockSnapshot.docs).thenReturn(
        <QueryDocumentSnapshot<Map<String, dynamic>>>[mockDoc1, mockDoc2],
      );
      when(() => mockFirestoreService.foodsStream(userId)).thenAnswer(
        (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(mockSnapshot),
      );

      final List<Map<String, dynamic>> results = await inventoryService
          .getLowStockItems(userId);

      expect(results.length, 1);
      expect(results.first['name'], 'Milk');
    });

    test('getFoodsStream delegates to FirestoreService.foodsStream', () {
      final Stream<QuerySnapshot<Map<String, dynamic>>> testStream =
          const Stream<QuerySnapshot<Map<String, dynamic>>>.empty();
      when(
        () => mockFirestoreService.foodsStream(userId),
      ).thenAnswer((_) => testStream);

      final Stream<QuerySnapshot<Map<String, dynamic>>> result =
          inventoryService.getFoodsStream(userId);

      expect(result, testStream);
      verify(() => mockFirestoreService.foodsStream(userId)).called(1);
    });

    test('getLowStockItems handles missing quantity field', () async {
      final MockQuerySnapshot mockSnapshot = MockQuerySnapshot();
      final MockQueryDocumentSnapshot mockDoc = MockQueryDocumentSnapshot();

      when(() => mockDoc.id).thenReturn('id3');
      when(() => mockDoc.data()).thenReturn(<String, dynamic>{
        'name': 'Salt',
        // no quantity field
      });

      when(
        () => mockSnapshot.docs,
      ).thenReturn(<QueryDocumentSnapshot<Map<String, dynamic>>>[mockDoc]);
      when(() => mockFirestoreService.foodsStream(userId)).thenAnswer(
        (_) => Stream<QuerySnapshot<Map<String, dynamic>>>.value(mockSnapshot),
      );

      final List<Map<String, dynamic>> results = await inventoryService
          .getLowStockItems(userId);

      expect(results.length, 1);
      expect(results.first['name'], 'Salt');
    });

    test(
      'getExpiringIngredients should call FirestoreService.getExpiringIngredients',
      () async {
        final List<String> expected = <String>['Milk', 'Eggs'];
        when(
          () => mockFirestoreService.getExpiringIngredients(any<String>()),
        ).thenAnswer((_) async => expected);

        final List<String> results = await inventoryService
            .getExpiringIngredients(userId);

        expect(results, expected);
        verify(
          () => mockFirestoreService.getExpiringIngredients(userId),
        ).called(1);
      },
    );
  });
}

// ignore: subtype_of_sealed_class
class FakeDocumentReference extends Fake
    implements DocumentReference<Map<String, dynamic>> {}
