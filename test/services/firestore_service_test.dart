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

  group('FirestoreService', () {
    const userId = 'test_user_123';

    test('addFood adds a document to user foods collection', () async {
      final foodData = {'name': 'Apple', 'calories': 95};

      final docRef = await firestoreService.addFood(userId, foodData);
      final docSnapshot = await docRef.get();

      expect(docSnapshot.exists, true);
      expect(docSnapshot.data(), foodData);
    });

    test(
      'foodsStream returns a stream of foods ordered by createdAt descending',
      () async {
        final food1 = {'name': 'Apple', 'createdAt': 1};
        final food2 = {'name': 'Banana', 'createdAt': 2};

        await firestoreService.addFood(userId, food1);
        await firestoreService.addFood(userId, food2);

        final stream = firestoreService.foodsStream(userId);
        final snapshot = await stream.first;

        expect(snapshot.docs.length, 2);
        expect(snapshot.docs.first.data(), food2);
        expect(snapshot.docs.last.data(), food1);
      },
    );

    test('deleteFood deletes a specific food document', () async {
      final docRef = await firestoreService.addFood(userId, {'name': 'Apple'});

      await firestoreService.deleteFood(userId, docRef.id);

      final docSnapshot = await docRef.get();
      expect(docSnapshot.exists, false);
    });

    test('clearAllFoods deletes all foods for a user', () async {
      await firestoreService.addFood(userId, {'name': 'Apple'});
      await firestoreService.addFood(userId, {'name': 'Banana'});

      await firestoreService.clearAllFoods(userId);

      final snapshot = await fakeFirestore
          .collection('users')
          .doc(userId)
          .collection('foods')
          .get();
      expect(snapshot.docs.isEmpty, true);
    });

    test('addRecipe adds a recipe document', () async {
      final recipeData = {
        'title': 'Pasta',
        'ingredients': ['pasta', 'tomato'],
      };

      await firestoreService.addRecipe(recipeData);

      final snapshot = await fakeFirestore.collection('recipes').get();
      expect(snapshot.docs.length, 1);
      expect(snapshot.docs.first.data(), recipeData);
    });

    test(
      'recipesStream returns a stream of recipes ordered by title',
      () async {
        final recipe1 = {'title': 'Banana Bread'};
        final recipe2 = {'title': 'Apple Pie'};

        await firestoreService.addRecipe(recipe1);
        await firestoreService.addRecipe(recipe2);

        final stream = firestoreService.recipesStream();
        final snapshot = await stream.first;

        expect(snapshot.docs.length, 2);
        expect(snapshot.docs.first.data(), recipe2);
        expect(snapshot.docs.last.data(), recipe1);
      },
    );

    test(
      'getRecipeStream returns a stream for a specific recipe',
      () async {
        final recipeData = {'title': 'Stream Recipe'};
        final recipeRef = await fakeFirestore.collection('recipes').add(recipeData);

        final stream = firestoreService.getRecipeStream(recipeRef.id);
        final snapshot = await stream.first;

        expect(snapshot.exists, true);
        expect(snapshot.data()?['title'], 'Stream Recipe');
      },
    );

    test(
      'addReview updates recipe with average rating and new review',
      () async {
        final recipeRef = await fakeFirestore.collection('recipes').add({
          'title': 'Test Recipe',
          'reviews': [],
        });

        final review1 = {'rating': 4.0, 'comment': 'Good!'};
        await firestoreService.addReview(recipeRef.id, review1);

        var snapshot = await recipeRef.get();
        expect(snapshot.data()?['averageRating'], 4.0);
        expect(snapshot.data()?['reviews'].length, 1);

        final review2 = {'rating': 5.0, 'comment': 'Excellent!'};
        await firestoreService.addReview(recipeRef.id, review2);

        snapshot = await recipeRef.get();
        expect(snapshot.data()?['averageRating'], 4.5);
        expect(snapshot.data()?['reviews'].length, 2);
      },
    );
  });
}
