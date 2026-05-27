import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late FirestoreService firestoreService;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    firestoreService = FirestoreService(db: fakeFirestore);
  });

  group('FirestoreService - Intelligent Recipe Finder Logic', () {
    const String userId = 'test_user_intelligent';

    test('getExpiringIngredients returns items expiring within 3 days', () async {
      final DateTime now = DateTime.now();

      // Expiring in 1 day
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Milk',
        'expirationDate': Timestamp.fromDate(now.add(const Duration(days: 1))),
      });

      // Expiring in 5 days (not soon)
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Eggs',
        'expirationDate': Timestamp.fromDate(now.add(const Duration(days: 5))),
      });

      // Expired (should probably be included as "soon" or handled separately, but code says 0 <= days <= 3)
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Old Bread',
        'expirationDate': Timestamp.fromDate(
          now.subtract(const Duration(days: 1)),
        ),
      });

      final List<String> expiring = await firestoreService
          .getExpiringIngredients(userId);

      expect(expiring, contains('Milk'));
      expect(expiring, isNot(contains('Eggs')));
      expect(expiring, isNot(contains('Old Bread')));
      expect(expiring.length, 1);
    });

    test('getSuggestedRecipes prioritizes expiring ingredients', () async {
      final DateTime now = DateTime.now();

      // 1. Setup Pantry
      // Expiring item
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Chicken',
        'expirationDate': Timestamp.fromDate(now.add(const Duration(days: 1))),
      });
      // Normal item
      await firestoreService.addFood(userId, <String, dynamic>{'name': 'Rice'});

      // 2. Setup Recipes
      // Recipe with normal item
      await firestoreService.addRecipe(<String, dynamic>{
        'title': 'Simple Rice',
        'ingredients': <String>['Rice'],
      });
      // Recipe with expiring item
      await firestoreService.addRecipe(<String, dynamic>{
        'title': 'Chicken Delight',
        'ingredients': <String>['Chicken'],
      });
      // Recipe with both
      await firestoreService.addRecipe(<String, dynamic>{
        'title': 'Chicken and Rice',
        'ingredients': <String>['Chicken', 'Rice'],
      });

      final List<Map<String, dynamic>> suggestions = await firestoreService
          .getSuggestedRecipes(userId);

      expect(suggestions.length, 3);

      // 'Chicken and Rice' has 1 expiring match ('Chicken') and 2 total matches.
      // 'Chicken Delight' has 1 expiring match and 1 total match.
      // 'Simple Rice' has 0 expiring matches and 1 total match.

      // Sorting: expiringMatchCount DESC, matchingCount DESC
      expect(suggestions[0]['title'], 'Chicken and Rice');
      expect(suggestions[1]['title'], 'Chicken Delight');
      expect(suggestions[2]['title'], 'Simple Rice');
    });

    test('getSuggestedRecipes filters out allergens', () async {
      // 1. Setup User Allergies
      await firestoreService.updateUserAllergies(userId, <String>['Peanuts']);

      // 2. Setup Pantry
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Chicken',
      });

      // 3. Setup Recipes
      await firestoreService.addRecipe(<String, dynamic>{
        'title': 'Safe Chicken',
        'ingredients': <String>['Chicken'],
      });
      await firestoreService.addRecipe(<String, dynamic>{
        'title': 'Peanut Chicken',
        'ingredients': <String>['Chicken', 'Peanuts'],
      });

      final List<Map<String, dynamic>> suggestions = await firestoreService
          .getSuggestedRecipes(userId);

      expect(suggestions.length, 1);
      expect(suggestions.first['title'], 'Safe Chicken');
    });

    test(
      'getSuggestedRecipes returns all recipes even when no pantry items match',
      () async {
        await firestoreService.addFood(userId, <String, dynamic>{
          'name': 'Salt',
        });
        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'Steak',
          'ingredients': <String>['Beef'],
        });

        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);
        expect(suggestions.length, 1);
        expect(suggestions.first['title'], 'Steak');
      },
    );

    test(
      'getSuggestedRecipes handles complex ingredient strings/maps',
      () async {
        // Pantry has "Tomato"
        await firestoreService.addFood(userId, <String, dynamic>{
          'name': 'Tomato',
        });

        // Recipe has complex ingredient
        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'Tomato Soup',
          'ingredients': <Map<String, String>>[
            <String, String>{
              'name': '2 Large Tomatoes',
              'category': 'Vegetable',
            },
          ],
        });

        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);

        expect(suggestions.length, 1);
        expect(suggestions.first['title'], 'Tomato Soup');
      },
    );

    test('getExpiringIngredients handles String ISO dates', () async {
      final DateTime now = DateTime.now();
      final String expiringDate = now
          .add(const Duration(days: 1))
          .toIso8601String();

      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Milk',
        'expirationDate': expiringDate,
      });

      final List<String> expiring = await firestoreService
          .getExpiringIngredients(userId);
      expect(expiring, contains('Milk'));
    });

    test('getExpiringIngredients handles Timestamp dates', () async {
      final DateTime now = DateTime.now();
      final Timestamp expiringDate = Timestamp.fromDate(
        now.add(const Duration(days: 1)),
      );

      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Milk',
        'expirationDate': expiringDate,
      });

      final List<String> expiring = await firestoreService
          .getExpiringIngredients(userId);
      expect(expiring, contains('Milk'));
    });

    test('getExpiringIngredients boundary check (3 days)', () async {
      final DateTime now = DateTime.now();

      // Exactly 3 days from now
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Limit',
        'expirationDate': Timestamp.fromDate(now.add(const Duration(days: 3))),
      });

      final List<String> expiring = await firestoreService
          .getExpiringIngredients(userId);
      expect(expiring, contains('Limit'));
    });

    test(
      'getSuggestedRecipes matches ingredients case-insensitively',
      () async {
        await firestoreService.addFood(userId, <String, dynamic>{
          'name': 'CHICKEN',
        });
        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'Chicken Curry',
          'ingredients': <String>['chicken'],
        });

        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);
        expect(suggestions.length, 1);
        expect(suggestions.first['title'], 'Chicken Curry');
      },
    );

    test('getSuggestedRecipes matches partial ingredient names', () async {
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Tomato',
      });
      await firestoreService.addRecipe(<String, dynamic>{
        'title': 'Tomato & Basil',
        'ingredients': <String>['Cherry Tomato'],
      });

      final List<Map<String, dynamic>> suggestions = await firestoreService
          .getSuggestedRecipes(userId);
      expect(suggestions.length, 1);
    });

    test('getSuggestedRecipes filters multiple allergens', () async {
      await firestoreService.updateUserAllergies(userId, <String>[
        'Dairy',
        'Peanuts',
      ]);
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Chicken',
      });

      await firestoreService.addRecipe(<String, dynamic>{
        'title': 'Peanut Chicken',
        'ingredients': <String>['Chicken', 'Peanut Butter'],
      });
      await firestoreService.addRecipe(<String, dynamic>{
        'title': 'Cheesy Chicken',
        'ingredients': <String>['Chicken', 'Cheese'],
      });
      await firestoreService.addRecipe(<String, dynamic>{
        'title': 'Plain Chicken',
        'ingredients': <String>['Chicken'],
      });

      final List<Map<String, dynamic>> suggestions = await firestoreService
          .getSuggestedRecipes(userId);
      expect(suggestions.length, 1);
      expect(suggestions.first['title'], 'Plain Chicken');
    });

    test('getSuggestedRecipes handles empty ingredient lists', () async {
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Chicken',
      });
      await firestoreService.addRecipe(<String, dynamic>{
        'title': 'Ghost Recipe',
        'ingredients': <dynamic>[],
      });

      final List<Map<String, dynamic>> suggestions = await firestoreService
          .getSuggestedRecipes(userId);
      expect(suggestions.length, 1);
      expect(suggestions.first['title'], 'Ghost Recipe');
    });

    test(
      'getSuggestedRecipes sorting - more expiring matches come first',
      () async {
        final DateTime now = DateTime.now();
        final Timestamp exp = Timestamp.fromDate(
          now.add(const Duration(days: 1)),
        );

        await firestoreService.addFood(userId, <String, dynamic>{
          'name': 'Onion',
          'expirationDate': exp,
        });
        await firestoreService.addFood(userId, <String, dynamic>{
          'name': 'Garlic',
          'expirationDate': exp,
        });

        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'One Expiring',
          'ingredients': <String>['Onion'],
        });
        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'Two Expiring',
          'ingredients': <String>['Onion', 'Garlic'],
        });

        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);
        expect(suggestions[0]['title'], 'Two Expiring');
        expect(suggestions[1]['title'], 'One Expiring');
      },
    );

    test(
      'getSuggestedRecipes sorting - total matching count is tie-breaker',
      () async {
        await firestoreService.addFood(userId, <String, dynamic>{
          'name': 'Chicken',
        });
        await firestoreService.addFood(userId, <String, dynamic>{
          'name': 'Salt',
        });
        await firestoreService.addFood(userId, <String, dynamic>{
          'name': 'Pepper',
        });

        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'Two Matches',
          'ingredients': <String>['Chicken', 'Salt'],
        });
        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'Three Matches',
          'ingredients': <String>['Chicken', 'Salt', 'Pepper'],
        });

        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);
        expect(suggestions[0]['title'], 'Three Matches');
        expect(suggestions[1]['title'], 'Two Matches');
      },
    );

    test('getSuggestedRecipes parses ingredients from JSON strings', () async {
      await firestoreService.addFood(userId, <String, dynamic>{'name': 'Beef'});
      await firestoreService.addRecipe(<String, dynamic>{
        'title': 'JSON Steak',
        'ingredients': <String>['{"name": "Beef", "quantity": "200g"}'],
      });

      final List<Map<String, dynamic>> suggestions = await firestoreService
          .getSuggestedRecipes(userId);
      expect(suggestions.length, 1);
      expect(suggestions.first['title'], 'JSON Steak');
    });

    test('getSuggestedRecipes parses ingredients from nested Maps', () async {
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Pasta',
      });
      await firestoreService.addRecipe(<String, dynamic>{
        'title': 'Map Pasta',
        'ingredients': <Map<String, Object>>[
          <String, Object>{'item': 'Pasta', 'amount': 500},
        ],
      });

      final List<Map<String, dynamic>> suggestions = await firestoreService
          .getSuggestedRecipes(userId);
      expect(suggestions.length, 1);
      expect(suggestions.first['title'], 'Map Pasta');
    });

    test(
      'getSuggestedRecipes handles null ingredient names gracefully',
      () async {
        await firestoreService.addFood(userId, <String, dynamic>{
          'name': 'Rice',
        });
        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'Broken Recipe',
          'ingredients': <Map<String, String>?>[
            null,
            <String, String>{'name': 'Rice'},
          ],
        });

        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);
        expect(suggestions.length, 1);
        expect(suggestions.first['title'], 'Broken Recipe');
      },
    );

    test(
      'getSuggestedRecipes discards expired pantry items from suggestions matching',
      () async {
        final DateTime now = DateTime.now();

        // Add expired Milk (expired yesterday)
        await firestoreService.addFood(userId, <String, dynamic>{
          'name': 'Milk',
          'expirationDate': Timestamp.fromDate(
            now.subtract(const Duration(days: 1)),
          ),
        });

        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'Milk Recipe',
          'ingredients': <String>['Milk'],
        });

        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);

        expect(suggestions.length, 1);
        expect(suggestions.first['title'], 'Milk Recipe');
        // Since Milk is expired, it should be treated as missing
        expect(suggestions.first['matchingCount'], 0);
        expect(
          (suggestions.first['missingIngredients'] as List<dynamic>).any(
            (dynamic i) => i['name'] == 'Milk',
          ),
          isTrue,
        );
      },
    );
  });
}
