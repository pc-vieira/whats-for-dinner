import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
    const userId = 'test_user';

    test('addFood should call FirestoreService.addFood', () async {
      final Map<String, dynamic> foodData = {'name': 'Apple'};
      when(
        () => mockFirestoreService.addFood(any(), any()),
      ).thenAnswer((_) async => FakeDocumentReference());

      await inventoryService.addFood(userId, foodData);

      verify(() => mockFirestoreService.addFood(userId, any())).called(1);
    });

    test('deleteFood should call FirestoreService.deleteFood', () async {
      const foodId = 'food_123';
      when(
        () => mockFirestoreService.deleteFood(any(), any()),
      ).thenAnswer((_) async {});

      await inventoryService.deleteFood(userId, foodId);

      verify(() => mockFirestoreService.deleteFood(userId, foodId)).called(1);
    });

    test('getLowStockItems should return items below threshold', () async {
      final mockSnapshot = MockQuerySnapshot();
      final mockDoc1 = MockQueryDocumentSnapshot();
      final mockDoc2 = MockQueryDocumentSnapshot();

      when(() => mockDoc1.id).thenReturn('id1');
      when(
        () => mockDoc1.data(),
      ).thenReturn({'name': 'Milk', 'quantity': '0.5', 'threshold': 1.0});

      when(() => mockDoc2.id).thenReturn('id2');
      when(
        () => mockDoc2.data(),
      ).thenReturn({'name': 'Eggs', 'quantity': '12', 'threshold': 6.0});

      when(() => mockSnapshot.docs).thenReturn([mockDoc1, mockDoc2]);
      when(
        () => mockFirestoreService.foodsStream(userId),
      ).thenAnswer((_) => Stream.value(mockSnapshot));

      final results = await inventoryService.getLowStockItems(userId);

      expect(results.length, 1);
      expect(results.first['name'], 'Milk');
    });

    test(
      'getExpiringIngredients should call FirestoreService.getExpiringIngredients',
      () async {
        final expected = ['Milk', 'Eggs'];
        when(
          () => mockFirestoreService.getExpiringIngredients(any()),
        ).thenAnswer((_) async => expected);

        final results = await inventoryService.getExpiringIngredients(userId);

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
