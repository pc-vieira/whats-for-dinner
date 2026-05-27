import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/logic/recipe_engine.dart';

void main() {
  group('RecipeEngine.parseIngredient', () {
    test('should parse simple string as name', () {
      final Map<String, String> result = RecipeEngine.parseIngredient('Tomato');
      expect(result['name'], 'Tomato');
      expect(result['category'], 'General');
    });

    test('should parse JSON-like string with name and quantity', () {
      final Map<String, String> result = RecipeEngine.parseIngredient(
        '{"name": "Egg", "quantity": "2"}',
      );
      expect(result['name'], 'Egg');
      expect(result['quantity'], '2');
    });

    test('should parse string with multiple keys', () {
      final Map<String, String> result = RecipeEngine.parseIngredient(
        '{"food": "Milk", "amount": "1", "unit": "liter"}',
      );
      expect(result['name'], 'Milk');
      expect(result['quantity'], '1');
      expect(result['unit'], 'liter');
    });

    test('should handle map input correctly', () {
      final Map<String, String> result = RecipeEngine.parseIngredient(
        <String, dynamic>{
          'name': 'Chicken',
          'category': 'Meat',
          'quantity': '500',
          'unit': 'g',
        },
      );
      expect(result['name'], 'Chicken');
      expect(result['category'], 'Meat');
      expect(result['quantity'], '500');
      expect(result['unit'], 'g');
    });

    test('should handle nested/alternative keys in map', () {
      final Map<String, String> result = RecipeEngine.parseIngredient(
        <String, dynamic>{'product_name': 'Apple', 'qty': '3', 'type': 'Fruit'},
      );
      expect(result['name'], 'Apple');
      expect(result['quantity'], '3');
      expect(result['category'], 'Fruit');
    });

    test('should return empty name for null input', () {
      final Map<String, String> result = RecipeEngine.parseIngredient(null);
      expect(result['name'], '');
    });

    test('should handle non-JSON bracketed strings as plain strings', () {
      final Map<String, String> result = RecipeEngine.parseIngredient(
        '{This is not JSON}',
      );
      expect(result['name'], '{This is not JSON}');
    });

    test('should extract notes/args from map', () {
      final Map<String, String> result = RecipeEngine.parseIngredient(
        <String, dynamic>{'name': 'Pasta', 'notes': 'Whole grain'},
      );
      expect(result['name'], 'Pasta');
      expect(result['args'], 'Whole grain');
    });

    test('should handle numeric values in JSON-like string', () {
      final Map<String, String> result = RecipeEngine.parseIngredient(
        '{"name": "Bread", "quantity": 2}',
      );
      expect(result['name'], 'Bread');
      expect(result['quantity'], '2');
    });

    test('should fallback to toString() for unknown types', () {
      final Map<String, String> result = RecipeEngine.parseIngredient(12345);
      expect(result['name'], '12345');
    });
  });
}
