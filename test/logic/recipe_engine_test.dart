import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/logic/recipe_engine.dart';

void main() {
  group('RecipeEngine - parseIngredient', () {
    test('should parse simple string ingredient', () {
      final Map<String, String> result = RecipeEngine.parseIngredient('Milk');
      expect(result['name'], 'Milk');
      expect(result['category'], 'General');
    });

    test('should parse JSON-like string ingredient', () {
      final String input =
          '{"name": "Egg", "quantity": "2", "unit": "pcs", "category": "Dairy"}';
      final Map<String, String> result = RecipeEngine.parseIngredient(input);
      expect(result['name'], 'Egg');
      expect(result['quantity'], '2');
      expect(result['unit'], 'pcs');
      expect(result['category'], 'Dairy');
    });

    test('should parse Map ingredient', () {
      final Map<String, dynamic> input = <String, dynamic>{
        'name': 'Flour',
        'amount': 500,
        'measure': 'g',
        'type': 'Baking',
      };
      final Map<String, String> result = RecipeEngine.parseIngredient(input);
      expect(result['name'], 'Flour');
      expect(result['quantity'], '500');
      expect(result['unit'], 'g');
      expect(result['category'], 'Baking');
    });

    test('should return empty result for null input', () {
      final Map<String, String> result = RecipeEngine.parseIngredient(null);
      expect(result['name'], '');
    });

    test('should handle numeric values in JSON-like string', () {
      final String input = '{"name": "Rice", "quantity": 1.5}';
      final Map<String, String> result = RecipeEngine.parseIngredient(input);
      expect(result['name'], 'Rice');
      expect(result['quantity'], '1.5');
    });
  });

  group('RecipeEngine - suggestRecipes', () {
    final List<Map<String, Object>> mockRecipes = <Map<String, Object>>[
      <String, Object>{
        'id': 'r1',
        'title': 'Omelette',
        'ingredients': <Map<String, String>>[
          <String, String>{'name': 'Egg', 'quantity': '2'},
          <String, String>{'name': 'Milk', 'quantity': '1'},
        ],
      },
      <String, Object>{
        'id': 'r2',
        'title': 'Peanut Toast',
        'ingredients': <Map<String, String>>[
          <String, String>{'name': 'Bread', 'quantity': '2'},
          <String, String>{'name': 'Peanut Butter', 'quantity': '1'},
        ],
      },
    ];

    final List<Map<String, dynamic>> mockPantry = <Map<String, dynamic>>[
      <String, dynamic>{
        'name': 'Egg',
        'quantity': '2',
        'expirationDate': DateTime.now().add(const Duration(days: 1)),
      },
      <String, dynamic>{
        'name': 'Milk',
        'quantity': '1',
        'expirationDate': DateTime.now().add(const Duration(days: 10)),
      },
    ];

    test('should suggest recipes matching pantry items', () {
      final List<Map<String, dynamic>> results = RecipeEngine.suggestRecipes(
        recipes: mockRecipes,
        pantryItems: mockPantry,
        userAllergies: <String>[],
      );

      expect(results.length, 2);
      expect(results.first['title'], 'Omelette');
      expect(results.first['matchingCount'], 2);
    });

    test('should filter out recipes with allergens', () {
      final List<Map<String, dynamic>> results = RecipeEngine.suggestRecipes(
        recipes: mockRecipes,
        pantryItems: <Map<String, dynamic>>[
          <String, String>{'name': 'Bread'},
          <String, String>{'name': 'Peanut Butter'},
        ],
        userAllergies: <String>['Peanuts'],
      );

      expect(results.length, 1);
      expect(results.first['title'], 'Omelette');
    });

    test('should prioritize recipes with expiring ingredients', () {
      final List<Map<String, dynamic>> pantryWithExpiring =
          <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'Egg',
              'expirationDate': DateTime.now().add(
                const Duration(days: 1),
              ), // Expiring
            },
            <String, dynamic>{
              'name': 'Bread',
              'expirationDate': DateTime.now().add(const Duration(days: 10)),
            },
            <String, dynamic>{
              'name': 'Peanut Butter',
              'expirationDate': DateTime.now().add(const Duration(days: 10)),
            },
          ];

      final List<Map<String, dynamic>> recipes = <Map<String, dynamic>>[
        ...mockRecipes,
        <String, Object>{
          'id': 'r3',
          'title': 'Plain Toast',
          'ingredients': <Map<String, String>>[
            <String, String>{'name': 'Bread'},
          ],
        },
      ];

      final List<Map<String, dynamic>> results = RecipeEngine.suggestRecipes(
        recipes: recipes,
        pantryItems: pantryWithExpiring,
        userAllergies: <String>[],
      );

      // Omelette should be first because it uses Egg (expiring)
      expect(results.first['title'], 'Omelette');
      expect(results.first['expiringMatchCount'], 1);
    });

    test('should return all recipes even when no ingredients match', () {
      final List<Map<String, dynamic>> results = RecipeEngine.suggestRecipes(
        recipes: mockRecipes,
        pantryItems: <Map<String, String>>[
          <String, String>{'name': 'Water'},
        ],
        userAllergies: <String>[],
      );

      expect(results.length, mockRecipes.length);
      expect(
        results.every(
          (Map<String, dynamic> r) =>
              r['matchingCount'] == 0 && r['lowQuantityCount'] == 0,
        ),
        isTrue,
      );
    });

    test(
      'should discard expired pantry items completely from recipe matching',
      () {
        final List<Map<String, dynamic>> results = RecipeEngine.suggestRecipes(
          recipes: mockRecipes,
          pantryItems: <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'Egg',
              'quantity': '2',
              'expirationDate': DateTime.now().subtract(
                const Duration(days: 1),
              ),
            },
            <String, dynamic>{
              'name': 'Milk',
              'quantity': '1',
              'expirationDate': DateTime.now().add(const Duration(days: 10)),
            },
          ],
          userAllergies: <String>[],
        );

        final Map<String, dynamic> omelette = results.firstWhere(
          (Map<String, dynamic> r) => r['title'] == 'Omelette',
        );
        expect(omelette['matchingCount'], 1);
        expect(
          (omelette['missingIngredients'] as List<dynamic>).any(
            (dynamic i) => i['name'] == 'Egg',
          ),
          isTrue,
        );
      },
    );
  });

  group('RecipeEngine - unit equivalents', () {
    test('should recognize kg/g equivalence', () {
      final List<Map<String, Object>> recipes = <Map<String, Object>>[
        <String, Object>{
          'id': 'r1',
          'title': 'Beef Stew',
          'ingredients': <Map<String, String>>[
            <String, String>{'name': 'Beef', 'quantity': '500', 'unit': 'g'},
          ],
        },
      ];

      final List<Map<String, dynamic>> pantry = <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'Beef',
          'quantity': '1',
          'unit': 'kg',
          'expirationDate': DateTime.now().add(const Duration(days: 10)),
        },
      ];

      final List<Map<String, dynamic>> results = RecipeEngine.suggestRecipes(
        recipes: recipes,
        pantryItems: pantry,
        userAllergies: <String>[],
      );

      expect(results.first['matchingCount'], 1);
      expect(results.first['lowQuantityCount'], 0);
      final dynamic matchingIng = results.first['matchingIngredients'].first;
      expect(matchingIng['availableQty'], '1000');
    });

    test('should recognize L/ml equivalence', () {
      final List<Map<String, Object>> recipes = <Map<String, Object>>[
        <String, Object>{
          'id': 'r1',
          'title': 'Milkshake',
          'ingredients': <Map<String, String>>[
            <String, String>{'name': 'Milk', 'quantity': '1.5', 'unit': 'L'},
          ],
        },
      ];

      final List<Map<String, dynamic>> pantry = <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'Milk',
          'quantity': '2000',
          'unit': 'ml',
          'expirationDate': DateTime.now().add(const Duration(days: 10)),
        },
      ];

      final List<Map<String, dynamic>> results = RecipeEngine.suggestRecipes(
        recipes: recipes,
        pantryItems: pantry,
        userAllergies: <String>[],
      );

      expect(results.first['matchingCount'], 1);
      expect(results.first['lowQuantityCount'], 0);
      final dynamic matchingIng = results.first['matchingIngredients'].first;
      expect(matchingIng['availableQty'], '2');
    });

    test('should detect low quantity across different units', () {
      final List<Map<String, Object>> recipes = <Map<String, Object>>[
        <String, Object>{
          'id': 'r1',
          'title': 'Beef Stew',
          'ingredients': <Map<String, String>>[
            <String, String>{'name': 'Beef', 'quantity': '1.5', 'unit': 'kg'},
          ],
        },
      ];

      final List<Map<String, dynamic>> pantry = <Map<String, dynamic>>[
        <String, dynamic>{
          'name': 'Beef',
          'quantity': '800',
          'unit': 'g',
          'expirationDate': DateTime.now().add(const Duration(days: 10)),
        },
      ];

      final List<Map<String, dynamic>> results = RecipeEngine.suggestRecipes(
        recipes: recipes,
        pantryItems: pantry,
        userAllergies: <String>[],
      );

      expect(results.first['matchingCount'], 0);
      expect(results.first['lowQuantityCount'], 1);
      final dynamic lowQtyIng = results.first['lowQuantityIngredients'].first;
      expect(lowQtyIng['availableQty'], '0.8');
    });
  });
}
