import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mocktail/mocktail.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';

class MockFirebaseFirestore extends Mock implements FirebaseFirestore {}

void main() {
  group('FirestoreService.parseIngredient', () {
    late FirestoreService service;
    late MockFirebaseFirestore mockDb;

    setUp(() {
      mockDb = MockFirebaseFirestore();
      service = FirestoreService(db: mockDb);
    });

    test('should parse simple string as name', () {
      final result = service.parseIngredient('Tomato');
      expect(result['name'], 'Tomato');
      expect(result['category'], 'General');
    });

    test('should parse JSON-like string with name and quantity', () {
      final result = service.parseIngredient(
        '{"name": "Egg", "quantity": "2"}',
      );
      expect(result['name'], 'Egg');
      expect(result['quantity'], '2');
    });

    test('should parse string with multiple keys', () {
      final result = service.parseIngredient(
        '{"food": "Milk", "amount": "1", "unit": "liter"}',
      );
      expect(result['name'], 'Milk');
      expect(result['quantity'], '1');
      expect(result['unit'], 'liter');
    });

    test('should handle map input correctly', () {
      final result = service.parseIngredient({
        'name': 'Chicken',
        'category': 'Meat',
        'quantity': '500',
        'unit': 'g',
      });
      expect(result['name'], 'Chicken');
      expect(result['category'], 'Meat');
      expect(result['quantity'], '500');
      expect(result['unit'], 'g');
    });

    test('should handle nested/alternative keys in map', () {
      final result = service.parseIngredient({
        'product_name': 'Apple',
        'qty': '3',
        'type': 'Fruit',
      });
      expect(result['name'], 'Apple');
      expect(result['quantity'], '3');
      expect(result['category'], 'Fruit');
    });

    test('should return empty name for null input', () {
      final result = service.parseIngredient(null);
      expect(result['name'], '');
    });

    test('should handle non-JSON bracketed strings as plain strings', () {
      final result = service.parseIngredient('{This is not JSON}');
      expect(result['name'], '{This is not JSON}');
    });

    test('should extract notes/args from map', () {
      final result = service.parseIngredient({
        'name': 'Pasta',
        'notes': 'Whole grain',
      });
      expect(result['name'], 'Pasta');
      expect(result['args'], 'Whole grain');
    });

    test('should handle numeric values in JSON-like string', () {
      final result = service.parseIngredient(
        '{"name": "Bread", "quantity": 2}',
      );
      expect(result['name'], 'Bread');
      expect(result['quantity'], '2');
    });

    test('should fallback to toString() for unknown types', () {
      final result = service.parseIngredient(12345);
      expect(result['name'], '12345');
    });
  });
}
