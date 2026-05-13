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
    const userId = 'test_user_intelligent';

    test('getExpiringIngredients returns items expiring within 3 days', () async {
      final now = DateTime.now();

      // Expiring in 1 day
      await firestoreService.addFood(userId, {
        'name': 'Milk',
        'expirationDate': Timestamp.fromDate(now.add(const Duration(days: 1))),
      });

      // Expiring in 5 days (not soon)
      await firestoreService.addFood(userId, {
        'name': 'Eggs',
        'expirationDate': Timestamp.fromDate(now.add(const Duration(days: 5))),
      });

      // Expired (should probably be included as "soon" or handled separately, but code says 0 <= days <= 3)
      await firestoreService.addFood(userId, {
        'name': 'Old Bread',
        'expirationDate': Timestamp.fromDate(
          now.subtract(const Duration(days: 1)),
        ),
      });

      final expiring = await firestoreService.getExpiringIngredients(userId);

      expect(expiring, contains('Milk'));
      expect(expiring, isNot(contains('Eggs')));
      expect(expiring, isNot(contains('Old Bread')));
      expect(expiring.length, 1);
    });

    test('getSuggestedRecipes prioritizes expiring ingredients', () async {
      final now = DateTime.now();

      // 1. Setup Pantry
      // Expiring item
      await firestoreService.addFood(userId, {
        'name': 'Chicken',
        'expirationDate': Timestamp.fromDate(now.add(const Duration(days: 1))),
      });
      // Normal item
      await firestoreService.addFood(userId, {'name': 'Rice'});

      // 2. Setup Recipes
      // Recipe with normal item
      await firestoreService.addRecipe({
        'title': 'Simple Rice',
        'ingredients': ['Rice'],
      });
      // Recipe with expiring item
      await firestoreService.addRecipe({
        'title': 'Chicken Delight',
        'ingredients': ['Chicken'],
      });
      // Recipe with both
      await firestoreService.addRecipe({
        'title': 'Chicken and Rice',
        'ingredients': ['Chicken', 'Rice'],
      });

      final suggestions = await firestoreService.getSuggestedRecipes(userId);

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
      await firestoreService.updateUserAllergies(userId, ['Peanuts']);

      // 2. Setup Pantry
      await firestoreService.addFood(userId, {'name': 'Chicken'});

      // 3. Setup Recipes
      await firestoreService.addRecipe({
        'title': 'Safe Chicken',
        'ingredients': ['Chicken'],
      });
      await firestoreService.addRecipe({
        'title': 'Peanut Chicken',
        'ingredients': ['Chicken', 'Peanuts'],
      });

      final suggestions = await firestoreService.getSuggestedRecipes(userId);

      expect(suggestions.length, 1);
      expect(suggestions.first['title'], 'Safe Chicken');
    });

    test(
      'getSuggestedRecipes returns empty when no pantry items match',
      () async {
        await firestoreService.addFood(userId, {'name': 'Salt'});
        await firestoreService.addRecipe({
          'title': 'Steak',
          'ingredients': ['Beef'],
        });

        final suggestions = await firestoreService.getSuggestedRecipes(userId);
        expect(suggestions, isEmpty);
      },
    );

    test(
      'getSuggestedRecipes handles complex ingredient strings/maps',
      () async {
        // Pantry has "Tomato"
        await firestoreService.addFood(userId, {'name': 'Tomato'});

        // Recipe has complex ingredient
        await firestoreService.addRecipe({
          'title': 'Tomato Soup',
          'ingredients': [
            {'name': '2 Large Tomatoes', 'category': 'Vegetable'},
          ],
        });

        final suggestions = await firestoreService.getSuggestedRecipes(userId);

        expect(suggestions.length, 1);
        expect(suggestions.first['title'], 'Tomato Soup');
      },
    );

    test('getExpiringIngredients handles String ISO dates', () async {
      final now = DateTime.now();
      final expiringDate = now.add(const Duration(days: 1)).toIso8601String();

      await firestoreService.addFood(userId, {
        'name': 'Milk',
        'expirationDate': expiringDate,
      });

      final expiring = await firestoreService.getExpiringIngredients(userId);
      expect(expiring, contains('Milk'));
    });

    test('getExpiringIngredients handles Timestamp dates', () async {
      final now = DateTime.now();
      final expiringDate = Timestamp.fromDate(now.add(const Duration(days: 1)));

      await firestoreService.addFood(userId, {
        'name': 'Milk',
        'expirationDate': expiringDate,
      });

      final expiring = await firestoreService.getExpiringIngredients(userId);
      expect(expiring, contains('Milk'));
    });

    test('getExpiringIngredients boundary check (3 days)', () async {
      final now = DateTime.now();

      // Exactly 3 days from now
      await firestoreService.addFood(userId, {
        'name': 'Limit',
        'expirationDate': Timestamp.fromDate(now.add(const Duration(days: 3))),
      });

      final expiring = await firestoreService.getExpiringIngredients(userId);
      expect(expiring, contains('Limit'));
    });

    test(
      'getSuggestedRecipes matches ingredients case-insensitively',
      () async {
        await firestoreService.addFood(userId, {'name': 'CHICKEN'});
        await firestoreService.addRecipe({
          'title': 'Chicken Curry',
          'ingredients': ['chicken'],
        });

        final suggestions = await firestoreService.getSuggestedRecipes(userId);
        expect(suggestions.length, 1);
        expect(suggestions.first['title'], 'Chicken Curry');
      },
    );

    test('getSuggestedRecipes matches partial ingredient names', () async {
      await firestoreService.addFood(userId, {'name': 'Tomato'});
      await firestoreService.addRecipe({
        'title': 'Tomato & Basil',
        'ingredients': ['Cherry Tomato'],
      });

      final suggestions = await firestoreService.getSuggestedRecipes(userId);
      expect(suggestions.length, 1);
    });

    test('getSuggestedRecipes filters multiple allergens', () async {
      await firestoreService.updateUserAllergies(userId, ['Dairy', 'Peanuts']);
      await firestoreService.addFood(userId, {'name': 'Chicken'});

      await firestoreService.addRecipe({
        'title': 'Peanut Chicken',
        'ingredients': ['Chicken', 'Peanut Butter'],
      });
      await firestoreService.addRecipe({
        'title': 'Cheesy Chicken',
        'ingredients': ['Chicken', 'Cheese'],
      });
      await firestoreService.addRecipe({
        'title': 'Plain Chicken',
        'ingredients': ['Chicken'],
      });

      final suggestions = await firestoreService.getSuggestedRecipes(userId);
      expect(suggestions.length, 1);
      expect(suggestions.first['title'], 'Plain Chicken');
    });

    test('getSuggestedRecipes handles empty ingredient lists', () async {
      await firestoreService.addFood(userId, {'name': 'Chicken'});
      await firestoreService.addRecipe({
        'title': 'Ghost Recipe',
        'ingredients': [],
      });

      final suggestions = await firestoreService.getSuggestedRecipes(userId);
      expect(suggestions, isEmpty);
    });

    test(
      'getSuggestedRecipes sorting - more expiring matches come first',
      () async {
        final now = DateTime.now();
        final exp = Timestamp.fromDate(now.add(const Duration(days: 1)));

        await firestoreService.addFood(userId, {
          'name': 'Onion',
          'expirationDate': exp,
        });
        await firestoreService.addFood(userId, {
          'name': 'Garlic',
          'expirationDate': exp,
        });

        await firestoreService.addRecipe({
          'title': 'One Expiring',
          'ingredients': ['Onion'],
        });
        await firestoreService.addRecipe({
          'title': 'Two Expiring',
          'ingredients': ['Onion', 'Garlic'],
        });

        final suggestions = await firestoreService.getSuggestedRecipes(userId);
        expect(suggestions[0]['title'], 'Two Expiring');
        expect(suggestions[1]['title'], 'One Expiring');
      },
    );

    test(
      'getSuggestedRecipes sorting - total matching count is tie-breaker',
      () async {
        await firestoreService.addFood(userId, {'name': 'Chicken'});
        await firestoreService.addFood(userId, {'name': 'Salt'});
        await firestoreService.addFood(userId, {'name': 'Pepper'});

        await firestoreService.addRecipe({
          'title': 'Two Matches',
          'ingredients': ['Chicken', 'Salt'],
        });
        await firestoreService.addRecipe({
          'title': 'Three Matches',
          'ingredients': ['Chicken', 'Salt', 'Pepper'],
        });

        final suggestions = await firestoreService.getSuggestedRecipes(userId);
        expect(suggestions[0]['title'], 'Three Matches');
        expect(suggestions[1]['title'], 'Two Matches');
      },
    );

    test('getSuggestedRecipes parses ingredients from JSON strings', () async {
      await firestoreService.addFood(userId, {'name': 'Beef'});
      await firestoreService.addRecipe({
        'title': 'JSON Steak',
        'ingredients': ['{"name": "Beef", "quantity": "200g"}'],
      });

      final suggestions = await firestoreService.getSuggestedRecipes(userId);
      expect(suggestions.length, 1);
      expect(suggestions.first['title'], 'JSON Steak');
    });

    test('getSuggestedRecipes parses ingredients from nested Maps', () async {
      await firestoreService.addFood(userId, {'name': 'Pasta'});
      await firestoreService.addRecipe({
        'title': 'Map Pasta',
        'ingredients': [
          {'item': 'Pasta', 'amount': 500},
        ],
      });

      final suggestions = await firestoreService.getSuggestedRecipes(userId);
      expect(suggestions.length, 1);
      expect(suggestions.first['title'], 'Map Pasta');
    });

    test(
      'getSuggestedRecipes handles null ingredient names gracefully',
      () async {
        await firestoreService.addFood(userId, {'name': 'Rice'});
        await firestoreService.addRecipe({
          'title': 'Broken Recipe',
          'ingredients': [
            null,
            {'name': 'Rice'},
          ],
        });

        final suggestions = await firestoreService.getSuggestedRecipes(userId);
        expect(suggestions.length, 1);
        expect(suggestions.first['title'], 'Broken Recipe');
      },
    );
  });
}
