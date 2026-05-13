import 'package:cloud_firestore/cloud_firestore.dart';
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

  group('FirestoreService', () {
    const String userId = 'test_user_123';

    test('addFood adds a document to user foods collection', () async {
      final Map<String, Object> foodData = <String, Object>{'name': 'Apple', 'calories': 95};

      final DocumentReference<Object?> docRef = await firestoreService.addFood(userId, foodData);
      final DocumentSnapshot<Object?> docSnapshot = await docRef.get();

      expect(docSnapshot.exists, true);
      expect(docSnapshot.data(), foodData);
    });

    test(
      'foodsStream returns a stream of foods ordered by createdAt descending',
      () async {
        final Map<String, Object> food1 = <String, Object>{'name': 'Apple', 'createdAt': 1};
        final Map<String, Object> food2 = <String, Object>{'name': 'Banana', 'createdAt': 2};

        await firestoreService.addFood(userId, food1);
        await firestoreService.addFood(userId, food2);

        final Stream<QuerySnapshot<Object?>> stream = firestoreService.foodsStream(userId);
        final QuerySnapshot<Object?> snapshot = await stream.first;

        expect(snapshot.docs.length, 2);
        expect(snapshot.docs.first.data(), food2);
        expect(snapshot.docs.last.data(), food1);
      },
    );

    test('deleteFood deletes a specific food document', () async {
      final DocumentReference<Object?> docRef = await firestoreService.addFood(userId, <String, dynamic>{'name': 'Apple'});

      await firestoreService.deleteFood(userId, docRef.id);

      final DocumentSnapshot<Object?> docSnapshot = await docRef.get();
      expect(docSnapshot.exists, false);
    });

    test('clearAllFoods deletes all foods for a user', () async {
      await firestoreService.addFood(userId, <String, dynamic>{'name': 'Apple'});
      await firestoreService.addFood(userId, <String, dynamic>{'name': 'Banana'});

      await firestoreService.clearAllFoods(userId);

      final QuerySnapshot<Map<String, dynamic>> snapshot = await fakeFirestore
          .collection('users')
          .doc(userId)
          .collection('foods')
          .get();
      expect(snapshot.docs.isEmpty, true);
    });

    test('addRecipe adds a recipe document', () async {
      final Map<String, Object> recipeData = <String, Object>{
        'title': 'Pasta',
        'ingredients': <String>['pasta', 'tomato'],
      };

      await firestoreService.addRecipe(recipeData);

      final QuerySnapshot<Map<String, dynamic>> snapshot = await fakeFirestore.collection('recipes').get();
      expect(snapshot.docs.length, 1);
      expect(snapshot.docs.first.data(), recipeData);
    });

    test(
      'recipesStream returns a stream of recipes ordered by title',
      () async {
        final Map<String, String> recipe1 = <String, String>{'title': 'Banana Bread'};
        final Map<String, String> recipe2 = <String, String>{'title': 'Apple Pie'};

        await firestoreService.addRecipe(recipe1);
        await firestoreService.addRecipe(recipe2);

        final Stream<QuerySnapshot<Object?>> stream = firestoreService.recipesStream();
        final QuerySnapshot<Object?> snapshot = await stream.first;

        expect(snapshot.docs.length, 2);
        expect(snapshot.docs.first.data(), recipe2);
        expect(snapshot.docs.last.data(), recipe1);
      },
    );

    test('getRecipeStream returns a stream for a specific recipe', () async {
      final Map<String, String> recipeData = <String, String>{'title': 'Stream Recipe'};
      final DocumentReference<Map<String, dynamic>> recipeRef = await fakeFirestore
          .collection('recipes')
          .add(recipeData);

      final Stream<DocumentSnapshot<Map<String, dynamic>>> stream = firestoreService.getRecipeStream(recipeRef.id);
      final DocumentSnapshot<Map<String, dynamic>> snapshot = await stream.first;

      expect(snapshot.exists, true);
      expect(snapshot.data()?['title'], 'Stream Recipe');
    });

    test(
      'addReview updates recipe with average rating and new review',
      () async {
        final DocumentReference<Map<String, dynamic>> recipeRef = await fakeFirestore.collection('recipes').add(<String, dynamic>{
          'title': 'Test Recipe',
          'reviews': <dynamic>[],
        });

        final Map<String, Object> review1 = <String, Object>{'rating': 4.0, 'comment': 'Good!'};
        await firestoreService.addReview(recipeRef.id, review1);

        DocumentSnapshot<Map<String, dynamic>> snapshot = await recipeRef.get();
        expect(snapshot.data()?['averageRating'], 4.0);
        expect(snapshot.data()?['reviews'].length, 1);

        final Map<String, Object> review2 = <String, Object>{'rating': 5.0, 'comment': 'Excellent!'};
        await firestoreService.addReview(recipeRef.id, review2);

        snapshot = await recipeRef.get();
        expect(snapshot.data()?['averageRating'], 4.5);
        expect(snapshot.data()?['reviews'].length, 2);
      },
    );

    test('getUserAllergiesStream returns allergies', () async {
      await fakeFirestore.collection('users').doc(userId).set({
        'allergies': ['Milk', 'Peanuts'],
      });

      final stream = firestoreService.getUserAllergiesStream(userId);
      final allergies = await stream.first;

      expect(allergies, contains('Milk'));
      expect(allergies, contains('Peanuts'));
    });

    test('updateUserAllergies updates user document', () async {
      await firestoreService.updateUserAllergies(userId, ['Egg']);

      final snapshot = await fakeFirestore
          .collection('users')
          .doc(userId)
          .get();
      expect(List<String>.from(snapshot.data()?['allergies']), ['Egg']);
    });

    test('hasRecipes returns true if recipes exist', () async {
      expect(await firestoreService.hasRecipes(), false);
      await firestoreService.addRecipe({'title': 'Recipe'});
      expect(await firestoreService.hasRecipes(), true);
    });

    test('addRecipes adds multiple recipes in batch', () async {
      await firestoreService.addRecipes([
        {'title': 'R1'},
        {'title': 'R2'},
      ]);

      final snapshot = await fakeFirestore.collection('recipes').get();
      expect(snapshot.docs.length, 2);
    });

    test('getSuggestedRecipes returns suggestions based on pantry', () async {
      // Mock pantry
      await firestoreService.addFood(userId, {
        'name': 'Pasta',
        'expirationDate': Timestamp.now(),
      });

      // Mock recipe
      await firestoreService.addRecipe({
        'title': 'Pasta Dish',
        'ingredients': ['Pasta'],
      });

      final suggestions = await firestoreService.getSuggestedRecipes(userId);
      expect(suggestions.isNotEmpty, true);
      expect(suggestions.first['title'], 'Pasta Dish');
    });

    test(
      'getExpiringIngredients returns ingredients close to expiration',
      () async {
        final now = DateTime.now();
        await firestoreService.addFood(userId, {
          'name': 'Old Milk',
          'expirationDate': Timestamp.fromDate(
            now.add(const Duration(days: 1)),
          ),
        });
        await firestoreService.addFood(userId, {
          'name': 'Fresh Bread',
          'expirationDate': Timestamp.fromDate(
            now.add(const Duration(days: 10)),
          ),
        });

        final expiring = await firestoreService.getExpiringIngredients(userId);
        expect(expiring, contains('Old Milk'));
        expect(expiring, isNot(contains('Fresh Bread')));
      },
    );

    test('clearAllReviews resets all recipe reviews', () async {
      await firestoreService.addRecipe({
        'title': 'R1',
        'reviews': [
          {'rating': 5},
        ],
        'averageRating': 5.0,
      });

      await firestoreService.clearAllReviews();

      final snapshot = await fakeFirestore.collection('recipes').get();
      expect(snapshot.docs.first.data()['reviews'], isEmpty);
      expect(snapshot.docs.first.data()['averageRating'], 0.0);
    });
  });
}
