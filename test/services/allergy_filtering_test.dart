import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late FirestoreService firestoreService;

  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    firestoreService = FirestoreService(db: fakeFirestore);
  });

  group('FirestoreService Allergy Filtering', () {
    const userId = 'test_user_allergy';

    group('Allergy Persistence', () {
      test(
        'updateUserAllergies and getUserAllergiesStream work correctly',
        () async {
          final allergies = ['Peanuts', 'Dairy'];

          await firestoreService.updateUserAllergies(userId, allergies);

          final stream = firestoreService.getUserAllergiesStream(userId);
          final result = await stream.first;

          expect(result, containsAll(allergies));
          expect(result.length, 2);
        },
      );

      test('getUserAllergiesStream returns empty list for new user', () async {
        final stream = firestoreService.getUserAllergiesStream(
          'non_existent_user',
        );
        final result = await stream.first;

        expect(result, isEmpty);
      });
    });

    group('getSuggestedRecipes Filtering', () {
      setUp(() async {
        // Setup shared data for these tests
        // Common pantry items
        await firestoreService.addFood(userId, {'name': 'Rice'});
        await firestoreService.addFood(userId, {'name': 'Chicken'});

        // Sample recipes
        await firestoreService.addRecipe({
          'title': 'Chicken Curry',
          'ingredients': ['Chicken', 'Rice', 'Curry Paste'],
        });
        await firestoreService.addRecipe({
          'title': 'Peanut Chicken',
          'ingredients': ['Chicken', 'Peanut Sauce', 'Rice'],
        });
        await firestoreService.addRecipe({
          'title': 'Cheesy Rice',
          'ingredients': ['Rice', 'Cheese', 'Butter'],
        });
      });

      test('Returns all matching recipes when no allergies are set', () async {
        final suggestions = await firestoreService.getSuggestedRecipes(userId);

        // All three recipes match 'Rice' or 'Chicken'
        expect(suggestions.length, 3);
        final titles = suggestions.map((s) => s['title']).toList();
        expect(
          titles,
          containsAll(['Chicken Curry', 'Peanut Chicken', 'Cheesy Rice']),
        );
      });

      test('Filters out recipe with Peanuts allergy', () async {
        await firestoreService.updateUserAllergies(userId, ['Peanuts']);

        final suggestions = await firestoreService.getSuggestedRecipes(userId);

        expect(suggestions.length, 2);
        final titles = suggestions.map((s) => s['title']).toList();
        expect(titles, containsAll(['Chicken Curry', 'Cheesy Rice']));
        expect(titles, isNot(contains('Peanut Chicken')));
      });

      test('Filters out recipe with Dairy allergy', () async {
        await firestoreService.updateUserAllergies(userId, ['Dairy']);

        final suggestions = await firestoreService.getSuggestedRecipes(userId);

        // 'Cheesy Rice' has 'Cheese' and 'Butter' which are Dairy keywords
        expect(suggestions.length, 2);
        final titles = suggestions.map((s) => s['title']).toList();
        expect(titles, containsAll(['Chicken Curry', 'Peanut Chicken']));
        expect(titles, isNot(contains('Cheesy Rice')));
      });

      test('Filters multiple allergens', () async {
        await firestoreService.updateUserAllergies(userId, [
          'Peanuts',
          'Dairy',
        ]);

        final suggestions = await firestoreService.getSuggestedRecipes(userId);

        expect(suggestions.length, 1);
        expect(suggestions.first['title'], 'Chicken Curry');
      });

      test('Case insensitive and substring keyword matching', () async {
        // 'Egg' is a keyword for 'Eggs' allergy
        // 'Mayonnaise' is also a keyword for 'Eggs'

        await firestoreService.addRecipe({
          'title': 'Egg Salad',
          'ingredients': ['Egg', 'Mayonnaise', 'Mustard'],
        });
        await firestoreService.addFood(userId, {'name': 'Mustard'});

        await firestoreService.updateUserAllergies(userId, ['Eggs']);

        final suggestions = await firestoreService.getSuggestedRecipes(userId);
        final titles = suggestions.map((s) => s['title']).toList();

        expect(titles, isNot(contains('Egg Salad')));
      });

      test('Filters out recipe with Gluten allergy', () async {
        await firestoreService.addRecipe({
          'title': 'Wheat Pasta',
          'ingredients': ['Pasta', 'Wheat Flour', 'Tomato Sauce'],
        });
        await firestoreService.updateUserAllergies(userId, ['Gluten']);

        final suggestions = await firestoreService.getSuggestedRecipes(userId);
        final titles = suggestions.map((s) => s['title']).toList();

        expect(titles, isNot(contains('Wheat Pasta')));
      });

      test('Filters out recipe with Soy allergy', () async {
        await firestoreService.addRecipe({
          'title': 'Tofu Stir Fry',
          'ingredients': ['Tofu', 'Soy Sauce', 'Broccoli'],
        });
        await firestoreService.updateUserAllergies(userId, ['Soy']);

        final suggestions = await firestoreService.getSuggestedRecipes(userId);
        final titles = suggestions.map((s) => s['title']).toList();

        expect(titles, isNot(contains('Tofu Stir Fry')));
      });

      test('Filters out recipe with Sesame allergy', () async {
        await firestoreService.addRecipe({
          'title': 'Sesame Chicken',
          'ingredients': ['Chicken', 'Sesame Seeds', 'Tahini'],
        });
        await firestoreService.updateUserAllergies(userId, ['Sesame']);

        final suggestions = await firestoreService.getSuggestedRecipes(userId);
        final titles = suggestions.map((s) => s['title']).toList();

        expect(titles, isNot(contains('Sesame Chicken')));
      });

      test('Does not filter recipes without allergens', () async {
        await firestoreService.updateUserAllergies(userId, [
          'Shellfish',
          'Soy',
          'Sesame',
        ]);

        final suggestions = await firestoreService.getSuggestedRecipes(userId);

        // None of the base recipes have these allergens
        expect(suggestions.length, 3);
      });
    });
  });
}
