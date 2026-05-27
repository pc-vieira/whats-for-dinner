import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:whats_for_dinner/models/food.dart';

void main() {
  group('Food Model Tests', () {
    final DateTime now = DateTime.now();
    final Map<String, String> foodMap = <String, String>{
      'name': 'Pasta',
      'description': 'Delicious Italian pasta',
      'photoPath': 'assets/pasta.jpg',
      'userId': 'user123',
      'createdAt': now.toIso8601String(),
    };

    test('should create Food from map with ISO string', () {
      final Food food = Food.fromMap('id123', foodMap);

      expect(food.id, 'id123');
      expect(food.name, 'Pasta');
      expect(food.description, 'Delicious Italian pasta');
      expect(food.photoPath, 'assets/pasta.jpg');
      expect(food.userId, 'user123');
      expect(food.createdAt.year, now.year);
      expect(food.createdAt.month, now.month);
    });

    test('should create Food from map with Timestamp', () {
      final Timestamp timestamp = Timestamp.fromDate(now);
      final Map<String, dynamic> mapWithTimestamp = Map<String, dynamic>.from(
        foodMap,
      );
      mapWithTimestamp['createdAt'] = timestamp;

      final Food food = Food.fromMap('id123', mapWithTimestamp);

      expect(food.createdAt, now);
    });

    test('should default createdAt to now if missing from map', () {
      final Map<String, dynamic> mapWithoutDate = Map<String, dynamic>.from(
        foodMap,
      );
      mapWithoutDate.remove('createdAt');

      final Food food = Food.fromMap('id123', mapWithoutDate);

      // Verify it's recent (within 1 second)
      expect(
        DateTime.now().difference(food.createdAt).inSeconds,
        lessThanOrEqualTo(1),
      );
    });

    test('should convert Food to map correctly', () {
      final Food food = Food(
        id: 'id123',
        name: 'Pizza',
        description: 'Cheesy pizza',
        photoPath: 'assets/pizza.jpg',
        userId: 'user456',
        createdAt: now,
      );

      final Map<String, dynamic> map = food.toMap();

      expect(map['name'], 'Pizza');
      expect(map['description'], 'Cheesy pizza');
      expect(map['photoPath'], 'assets/pizza.jpg');
      expect(map['userId'], 'user456');
      expect(map['createdAt'], now.toIso8601String());
    });

    test('should create Food from map with expirationDate as String', () {
      final Map<String, dynamic> mapWithExpiration = Map<String, dynamic>.from(
        foodMap,
      );
      mapWithExpiration['expirationDate'] = '2025-12-31T23:59:59.000';

      final Food food = Food.fromMap('id123', mapWithExpiration);

      expect(food.expirationDate, isNotNull);
      expect(food.expirationDate!.year, 2025);
      expect(food.expirationDate!.month, 12);
      expect(food.expirationDate!.day, 31);
    });

    test('should copyWith correctly', () {
      final Food food = Food(
        id: 'id123',
        name: 'Salad',
        description: 'Green salad',
        userId: 'user789',
      );

      final Food updatedFood = food.copyWith(name: 'Caesar Salad', id: 'id456');

      expect(updatedFood.name, 'Caesar Salad');
      expect(updatedFood.id, 'id456');
      expect(updatedFood.description, food.description);
      expect(updatedFood.userId, food.userId);
      expect(updatedFood.createdAt, food.createdAt);
    });

    test(
      'should parse totalQuantity, servingSize, and dinnerPrep from map',
      () {
        final Map<String, dynamic> customMap =
            Map<String, dynamic>.from(foodMap)..addAll(<String, dynamic>{
              'quantity': 10.0,
              'totalQuantity': 15.0,
              'servingSize': 1.5,
              'dinnerPrep': 2.5,
            });

        final Food food = Food.fromMap('id123', customMap);

        expect(food.quantity, 10.0);
        expect(food.totalQuantity, 15.0);
        expect(food.servingSize, 1.5);
        expect(food.dinnerPrep, 2.5);
      },
    );

    test(
      'should fallback totalQuantity to quantity in fromMap if totalQuantity is missing',
      () {
        final Map<String, dynamic> customMap = Map<String, dynamic>.from(
          foodMap,
        )..addAll(<String, dynamic>{'quantity': 10.0});

        final Food food = Food.fromMap('id123', customMap);

        expect(food.quantity, 10.0);
        expect(food.totalQuantity, 10.0);
      },
    );

    test(
      'should serialize totalQuantity, servingSize, and dinnerPrep to map correctly',
      () {
        final Food food = Food(
          id: 'id123',
          name: 'Pizza',
          description: 'Cheesy pizza',
          quantity: 10.0,
          totalQuantity: 15.0,
          servingSize: 1.5,
          dinnerPrep: 2.5,
          createdAt: now,
        );

        final Map<String, dynamic> map = food.toMap();

        expect(map['quantity'], 10.0);
        expect(map['totalQuantity'], 15.0);
        expect(map['servingSize'], 1.5);
        expect(map['dinnerPrep'], 2.5);
      },
    );

    test(
      'should fallback totalQuantity to quantity in toMap if totalQuantity is null',
      () {
        final Food food = Food(
          id: 'id123',
          name: 'Pizza',
          description: 'Cheesy pizza',
          quantity: 10.0,
          totalQuantity: null,
          createdAt: now,
        );

        final Map<String, dynamic> map = food.toMap();

        expect(map['quantity'], 10.0);
        expect(map['totalQuantity'], 10.0);
      },
    );

    test('should copyWith servingSize and dinnerPrep correctly', () {
      final Food food = Food(
        id: 'id123',
        name: 'Salad',
        description: 'Green salad',
        servingSize: 1.0,
        dinnerPrep: 2.0,
      );

      final Food updatedFood = food.copyWith(servingSize: 1.5, dinnerPrep: 2.5);

      expect(updatedFood.servingSize, 1.5);
      expect(updatedFood.dinnerPrep, 2.5);
    });

    test('should copyWith totalQuantity correctly', () {
      final Food food = Food(
        id: 'id123',
        name: 'Salad',
        description: 'Green salad',
        quantity: 5.0,
        totalQuantity: 10.0,
      );

      final Food updatedFood = food.copyWith(totalQuantity: 12.0);

      expect(updatedFood.totalQuantity, 12.0);
      expect(updatedFood.quantity, 5.0);
    });
  });
}
