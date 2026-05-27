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
    const String userId = 'test_user_allergy';

    group('Allergy Persistence', () {
      test(
        'updateUserAllergies and getUserAllergiesStream work correctly',
        () async {
          final List<String> allergies = <String>['Peanuts', 'Dairy'];

          await firestoreService.updateUserAllergies(userId, allergies);

          final Stream<List<String>> stream = firestoreService
              .getUserAllergiesStream(userId);
          final List<String> result = await stream.first;

          expect(result, containsAll(allergies));
          expect(result.length, 2);
        },
      );

      test('getUserAllergiesStream returns empty list for new user', () async {
        final Stream<List<String>> stream = firestoreService
            .getUserAllergiesStream('non_existent_user');
        final List<String> result = await stream.first;

        expect(result, isEmpty);
      });
    });

    group('getSuggestedRecipes Filtering', () {
      setUp(() async {
        // Setup shared data for these tests
        // Common pantry items
        await firestoreService.addFood(userId, <String, dynamic>{
          'name': 'Rice',
        });
        await firestoreService.addFood(userId, <String, dynamic>{
          'name': 'Chicken',
        });

        // Sample recipes
        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'Chicken Curry',
          'ingredients': <String>['Chicken', 'Rice', 'Curry Paste'],
        });
        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'Peanut Chicken',
          'ingredients': <String>['Chicken', 'Peanut Sauce', 'Rice'],
        });
        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'Cheesy Rice',
          'ingredients': <String>['Rice', 'Cheese', 'Butter'],
        });
      });

      test('Returns all matching recipes when no allergies are set', () async {
        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);

        // All three recipes match 'Rice' or 'Chicken'
        expect(suggestions.length, 3);
        final List<dynamic> titles = suggestions
            .map((Map<String, dynamic> s) => s['title'])
            .toList();
        expect(
          titles,
          containsAll(<dynamic>[
            'Chicken Curry',
            'Peanut Chicken',
            'Cheesy Rice',
          ]),
        );
      });

      test('Filters out recipe with Peanuts allergy', () async {
        await firestoreService.updateUserAllergies(userId, <String>['Peanuts']);

        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);

        expect(suggestions.length, 2);
        final List<dynamic> titles = suggestions
            .map((Map<String, dynamic> s) => s['title'])
            .toList();
        expect(titles, containsAll(<dynamic>['Chicken Curry', 'Cheesy Rice']));
        expect(titles, isNot(contains('Peanut Chicken')));
      });

      test('Filters out recipe with Dairy allergy', () async {
        await firestoreService.updateUserAllergies(userId, <String>['Dairy']);

        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);

        // 'Cheesy Rice' has 'Cheese' and 'Butter' which are Dairy keywords
        expect(suggestions.length, 2);
        final List<dynamic> titles = suggestions
            .map((Map<String, dynamic> s) => s['title'])
            .toList();
        expect(
          titles,
          containsAll(<dynamic>['Chicken Curry', 'Peanut Chicken']),
        );
        expect(titles, isNot(contains('Cheesy Rice')));
      });

      test('Filters multiple allergens', () async {
        await firestoreService.updateUserAllergies(userId, <String>[
          'Peanuts',
          'Dairy',
        ]);

        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);

        expect(suggestions.length, 1);
        expect(suggestions.first['title'], 'Chicken Curry');
      });

      test('Case insensitive and substring keyword matching', () async {
        // 'Egg' is a keyword for 'Eggs' allergy
        // 'Mayonnaise' is also a keyword for 'Eggs'

        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'Egg Salad',
          'ingredients': <String>['Egg', 'Mayonnaise', 'Mustard'],
        });
        await firestoreService.addFood(userId, <String, dynamic>{
          'name': 'Mustard',
        });

        await firestoreService.updateUserAllergies(userId, <String>['Eggs']);

        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);
        final List<dynamic> titles = suggestions
            .map((Map<String, dynamic> s) => s['title'])
            .toList();

        expect(titles, isNot(contains('Egg Salad')));
      });

      test('Filters out recipe with Gluten allergy', () async {
        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'Wheat Pasta',
          'ingredients': <String>['Pasta', 'Wheat Flour', 'Tomato Sauce'],
        });
        await firestoreService.updateUserAllergies(userId, <String>['Gluten']);

        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);
        final List<dynamic> titles = suggestions
            .map((Map<String, dynamic> s) => s['title'])
            .toList();

        expect(titles, isNot(contains('Wheat Pasta')));
      });

      test('Filters out recipe with Soy allergy', () async {
        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'Tofu Stir Fry',
          'ingredients': <String>['Tofu', 'Soy Sauce', 'Broccoli'],
        });
        await firestoreService.updateUserAllergies(userId, <String>['Soy']);

        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);
        final List<dynamic> titles = suggestions
            .map((Map<String, dynamic> s) => s['title'])
            .toList();

        expect(titles, isNot(contains('Tofu Stir Fry')));
      });

      test('Filters out recipe with Sesame allergy', () async {
        await firestoreService.addRecipe(<String, dynamic>{
          'title': 'Sesame Chicken',
          'ingredients': <String>['Chicken', 'Sesame Seeds', 'Tahini'],
        });
        await firestoreService.updateUserAllergies(userId, <String>['Sesame']);

        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);
        final List<dynamic> titles = suggestions
            .map((Map<String, dynamic> s) => s['title'])
            .toList();

        expect(titles, isNot(contains('Sesame Chicken')));
      });

      test('Does not filter recipes without allergens', () async {
        await firestoreService.updateUserAllergies(userId, <String>[
          'Shellfish',
          'Soy',
          'Sesame',
        ]);

        final List<Map<String, dynamic>> suggestions = await firestoreService
            .getSuggestedRecipes(userId);

        // None of the base recipes have these allergens
        expect(suggestions.length, 3);
      });
    });
  });
}
