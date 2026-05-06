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
        'expirationDate': Timestamp.fromDate(now.subtract(const Duration(days: 1))),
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
      await firestoreService.addFood(userId, {
        'name': 'Rice',
      });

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

    test('getSuggestedRecipes returns empty when no pantry items match', () async {
      await firestoreService.addFood(userId, {'name': 'Salt'});
      await firestoreService.addRecipe({
        'title': 'Steak',
        'ingredients': ['Beef'],
      });

      final suggestions = await firestoreService.getSuggestedRecipes(userId);
      expect(suggestions, isEmpty);
    });

    test('getSuggestedRecipes handles complex ingredient strings/maps', () async {
      // Pantry has "Tomato"
      await firestoreService.addFood(userId, {'name': 'Tomato'});
      
      // Recipe has complex ingredient
      await firestoreService.addRecipe({
        'title': 'Tomato Soup',
        'ingredients': [
          {'name': '2 Large Tomatoes', 'category': 'Vegetable'}
        ],
      });

      final suggestions = await firestoreService.getSuggestedRecipes(userId);
      
      expect(suggestions.length, 1);
      expect(suggestions.first['title'], 'Tomato Soup');
    });
  });
}
