import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/logic/recipe_engine.dart';

void main() {
  group('RecipeEngine - parseIngredient', () {
    test('should parse simple string ingredient', () {
      final result = RecipeEngine.parseIngredient('Milk');
      expect(result['name'], 'Milk');
      expect(result['category'], 'General');
    });

    test('should parse JSON-like string ingredient', () {
      final input =
          '{"name": "Egg", "quantity": "2", "unit": "pcs", "category": "Dairy"}';
      final result = RecipeEngine.parseIngredient(input);
      expect(result['name'], 'Egg');
      expect(result['quantity'], '2');
      expect(result['unit'], 'pcs');
      expect(result['category'], 'Dairy');
    });

    test('should parse Map ingredient', () {
      final input = {
        'name': 'Flour',
        'amount': 500,
        'measure': 'g',
        'type': 'Baking',
      };
      final result = RecipeEngine.parseIngredient(input);
      expect(result['name'], 'Flour');
      expect(result['quantity'], '500');
      expect(result['unit'], 'g');
      expect(result['category'], 'Baking');
    });

    test('should return empty result for null input', () {
      final result = RecipeEngine.parseIngredient(null);
      expect(result['name'], '');
    });

    test('should handle numeric values in JSON-like string', () {
      final input = '{"name": "Rice", "quantity": 1.5}';
      final result = RecipeEngine.parseIngredient(input);
      expect(result['name'], 'Rice');
      expect(result['quantity'], '1.5');
    });
  });

  group('RecipeEngine - suggestRecipes', () {
    final mockRecipes = [
      {
        'id': 'r1',
        'title': 'Omelette',
        'ingredients': [
          {'name': 'Egg', 'quantity': '2'},
          {'name': 'Milk', 'quantity': '50ml'},
        ],
      },
      {
        'id': 'r2',
        'title': 'Peanut Toast',
        'ingredients': [
          {'name': 'Bread', 'quantity': '2 slices'},
          {'name': 'Peanut Butter', 'quantity': '1 tbsp'},
        ],
      },
    ];

    final mockPantry = [
      {
        'name': 'Egg',
        'expirationDate': DateTime.now().add(const Duration(days: 1)),
      },
      {
        'name': 'Milk',
        'expirationDate': DateTime.now().add(const Duration(days: 10)),
      },
    ];

    test('should suggest recipes matching pantry items', () {
      final results = RecipeEngine.suggestRecipes(
        recipes: mockRecipes,
        pantryItems: mockPantry,
        userAllergies: [],
      );

      expect(results.length, 1);
      expect(results.first['title'], 'Omelette');
      expect(results.first['matchingCount'], 2);
    });

    test('should filter out recipes with allergens', () {
      final results = RecipeEngine.suggestRecipes(
        recipes: mockRecipes,
        pantryItems: [
          {'name': 'Bread'},
          {'name': 'Peanut Butter'},
        ],
        userAllergies: ['Peanuts'],
      );

      expect(results, isEmpty);
    });

    test('should prioritize recipes with expiring ingredients', () {
      final pantryWithExpiring = [
        {
          'name': 'Egg',
          'expirationDate': DateTime.now().add(
            const Duration(days: 1),
          ), // Expiring
        },
        {
          'name': 'Bread',
          'expirationDate': DateTime.now().add(const Duration(days: 10)),
        },
        {
          'name': 'Peanut Butter',
          'expirationDate': DateTime.now().add(const Duration(days: 10)),
        },
      ];

      final recipes = [
        ...mockRecipes,
        {
          'id': 'r3',
          'title': 'Plain Toast',
          'ingredients': [
            {'name': 'Bread'},
          ],
        },
      ];

      final results = RecipeEngine.suggestRecipes(
        recipes: recipes,
        pantryItems: pantryWithExpiring,
        userAllergies: [],
      );

      // Omelette should be first because it uses Egg (expiring)
      expect(results.first['title'], 'Omelette');
      expect(results.first['expiringMatchCount'], 1);
    });

    test('should return empty list when no recipes match', () {
      final results = RecipeEngine.suggestRecipes(
        recipes: mockRecipes,
        pantryItems: [
          {'name': 'Water'},
        ],
        userAllergies: [],
      );

      expect(results, isEmpty);
    });
  });
}
