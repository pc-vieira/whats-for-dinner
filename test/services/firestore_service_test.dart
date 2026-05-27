import 'package:cloud_firestore/cloud_firestore.dart';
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
    const String userId = 'test_user_123';

    test('addFood adds a document to user foods collection', () async {
      final Map<String, Object> foodData = <String, Object>{
        'name': 'Apple',
        'calories': 95,
      };

      await firestoreService.addFood(userId, foodData);

      final QuerySnapshot<Map<String, dynamic>> snapshot = await fakeFirestore
          .collection('users')
          .doc(userId)
          .collection('foods')
          .get();

      expect(snapshot.docs.length, 1);
      expect(snapshot.docs.first.data()['name'], 'Apple');
      expect(snapshot.docs.first.data()['calories'], 95);
    });

    test(
      'foodsStream returns a stream of foods ordered by createdAt descending',
      () async {
        final Map<String, Object> food1 = <String, Object>{
          'name': 'Apple',
          'createdAt': 1,
        };
        final Map<String, Object> food2 = <String, Object>{
          'name': 'Banana',
          'createdAt': 2,
        };

        await firestoreService.addFood(userId, food1);
        await firestoreService.addFood(userId, food2);

        final Stream<QuerySnapshot<Object?>> stream = firestoreService
            .foodsStream(userId);
        final QuerySnapshot<Object?> snapshot = await stream.first;

        expect(snapshot.docs.length, 2);
        expect(snapshot.docs.first.data(), food2);
        expect(snapshot.docs.last.data(), food1);
      },
    );

    test('deleteFood deletes a specific food document', () async {
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Apple',
      });

      final QuerySnapshot<Map<String, dynamic>> snapshotBefore =
          await fakeFirestore
              .collection('users')
              .doc(userId)
              .collection('foods')
              .get();
      final String docId = snapshotBefore.docs.first.id;

      await firestoreService.deleteFood(userId, docId);

      final DocumentSnapshot<Map<String, dynamic>> docSnapshot =
          await fakeFirestore
              .collection('users')
              .doc(userId)
              .collection('foods')
              .doc(docId)
              .get();
      expect(docSnapshot.exists, false);
    });

    test('clearAllFoods deletes all foods for a user', () async {
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Apple',
      });
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Banana',
      });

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

      final QuerySnapshot<Map<String, dynamic>> snapshot = await fakeFirestore
          .collection('recipes')
          .get();
      expect(snapshot.docs.length, 1);
      expect(snapshot.docs.first.data(), recipeData);
    });

    test(
      'recipesStream returns a stream of recipes ordered by title',
      () async {
        final Map<String, String> recipe1 = <String, String>{
          'title': 'Banana Bread',
        };
        final Map<String, String> recipe2 = <String, String>{
          'title': 'Apple Pie',
        };

        await firestoreService.addRecipe(recipe1);
        await firestoreService.addRecipe(recipe2);

        final Stream<QuerySnapshot<Object?>> stream = firestoreService
            .recipesStream();
        final QuerySnapshot<Object?> snapshot = await stream.first;

        expect(snapshot.docs.length, 2);
        expect(snapshot.docs.first.data(), recipe2);
        expect(snapshot.docs.last.data(), recipe1);
      },
    );

    test('getRecipeStream returns a stream for a specific recipe', () async {
      final Map<String, String> recipeData = <String, String>{
        'title': 'Stream Recipe',
      };
      final DocumentReference<Map<String, dynamic>> recipeRef =
          await fakeFirestore.collection('recipes').add(recipeData);

      final Stream<DocumentSnapshot<Map<String, dynamic>>> stream =
          firestoreService.getRecipeStream(recipeRef.id);
      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await stream.first;

      expect(snapshot.exists, true);
      expect(snapshot.data()?['title'], 'Stream Recipe');
    });

    test(
      'addReview updates recipe with average rating and new review',
      () async {
        final DocumentReference<Map<String, dynamic>> recipeRef =
            await fakeFirestore.collection('recipes').add(<String, dynamic>{
              'title': 'Test Recipe',
              'reviews': <dynamic>[],
            });

        final Map<String, Object> review1 = <String, Object>{
          'rating': 4.0,
          'comment': 'Good!',
        };
        await firestoreService.addReview(recipeRef.id, review1);

        DocumentSnapshot<Map<String, dynamic>> snapshot = await recipeRef.get();
        expect(snapshot.data()?['averageRating'], 4.0);
        expect(snapshot.data()?['reviews'].length, 1);

        final Map<String, Object> review2 = <String, Object>{
          'rating': 5.0,
          'comment': 'Excellent!',
        };
        await firestoreService.addReview(recipeRef.id, review2);

        snapshot = await recipeRef.get();
        expect(snapshot.data()?['averageRating'], 4.5);
        expect(snapshot.data()?['reviews'].length, 2);
      },
    );

    test('getUserAllergiesStream returns allergies', () async {
      await fakeFirestore.collection('users').doc(userId).set(<String, dynamic>{
        'allergies': <String>['Milk', 'Peanuts'],
      });

      final Stream<List<String>> stream = firestoreService
          .getUserAllergiesStream(userId);
      final List<String> allergies = await stream.first;

      expect(allergies, contains('Milk'));
      expect(allergies, contains('Peanuts'));
    });

    test('updateUserAllergies updates user document', () async {
      await firestoreService.updateUserAllergies(userId, <String>['Egg']);

      final DocumentSnapshot<Map<String, dynamic>> snapshot =
          await fakeFirestore.collection('users').doc(userId).get();
      expect(
        List<String>.from(snapshot.data()?['allergies'] ?? <dynamic>[]),
        <String>['Egg'],
      );
    });

    test('hasRecipes returns true if recipes exist', () async {
      expect(await firestoreService.hasRecipes(), false);
      await firestoreService.addRecipe(<String, dynamic>{'title': 'Recipe'});
      expect(await firestoreService.hasRecipes(), true);
    });

    test('addRecipes adds multiple recipes in batch', () async {
      await firestoreService.addRecipes(<Map<String, dynamic>>[
        <String, dynamic>{'title': 'R1'},
        <String, dynamic>{'title': 'R2'},
      ]);

      final QuerySnapshot<Map<String, dynamic>> snapshot = await fakeFirestore
          .collection('recipes')
          .get();
      expect(snapshot.docs.length, 2);
    });

    test('getSuggestedRecipes returns suggestions based on pantry', () async {
      // Mock pantry
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Pasta',
        'expirationDate': Timestamp.now(),
      });

      // Mock recipe
      await firestoreService.addRecipe(<String, dynamic>{
        'title': 'Pasta Dish',
        'ingredients': <String>['Pasta'],
      });

      final List<Map<String, dynamic>> suggestions = await firestoreService
          .getSuggestedRecipes(userId);
      expect(suggestions.isNotEmpty, true);
      expect(suggestions.first['title'], 'Pasta Dish');
    });

    test(
      'getExpiringIngredients returns ingredients close to expiration',
      () async {
        final DateTime now = DateTime.now();
        await firestoreService.addFood(userId, <String, dynamic>{
          'name': 'Old Milk',
          'expirationDate': Timestamp.fromDate(
            now.add(const Duration(days: 1)),
          ),
        });
        await firestoreService.addFood(userId, <String, dynamic>{
          'name': 'Fresh Bread',
          'expirationDate': Timestamp.fromDate(
            now.add(const Duration(days: 10)),
          ),
        });

        final List<String> expiring = await firestoreService
            .getExpiringIngredients(userId);
        expect(expiring, contains('Old Milk'));
        expect(expiring, isNot(contains('Fresh Bread')));
      },
    );

    test('clearAllReviews resets all recipe reviews', () async {
      await firestoreService.addRecipe(<String, dynamic>{
        'title': 'R1',
        'reviews': <Map<String, dynamic>>[
          <String, dynamic>{'rating': 5},
        ],
        'averageRating': 5.0,
      });

      await firestoreService.clearAllReviews();

      final QuerySnapshot<Map<String, dynamic>> snapshot = await fakeFirestore
          .collection('recipes')
          .get();
      expect(snapshot.docs.first.data()['reviews'], isEmpty);
      expect(snapshot.docs.first.data()['averageRating'], 0.0);
    });

    test('startCooking deducts ingredients with unit conversion', () async {
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Beef',
        'quantity': 1.0,
        'unit': 'kg',
      });

      final List<Map<String, dynamic>> deductions = <Map<String, dynamic>>[
        <String, dynamic>{'name': 'Beef', 'quantity': 200.0, 'unit': 'g'},
      ];

      final List<Map<String, dynamic>> results = await firestoreService
          .startCooking(userId, deductions);

      expect(results.length, 1);
      expect(results.first['name'], 'Beef');
      expect(results.first['nowEmpty'], false);

      final QuerySnapshot<Map<String, dynamic>> pantry = await fakeFirestore
          .collection('users')
          .doc(userId)
          .collection('foods')
          .get();
      expect(pantry.docs.length, 1);
      expect(pantry.docs.first.data()['quantity'], 0.8);
      expect(pantry.docs.first.data()['unit'], 'kg');
    });

    test('startCooking deletes pantry item when completely deducted', () async {
      // 1. Add pantry item of 500 ml Milk
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Milk',
        'quantity': 500.0,
        'unit': 'ml',
      });

      // 2. Perform startCooking deduction of 0.5 L Milk
      final List<Map<String, dynamic>> deductions = <Map<String, dynamic>>[
        <String, dynamic>{'name': 'Milk', 'quantity': 0.5, 'unit': 'L'},
      ];

      final List<Map<String, dynamic>> results = await firestoreService
          .startCooking(userId, deductions);

      expect(results.length, 1);
      expect(results.first['name'], 'Milk');
      expect(results.first['nowEmpty'], true);

      // Verify pantry item has been deleted
      final QuerySnapshot<Map<String, dynamic>> pantry = await fakeFirestore
          .collection('users')
          .doc(userId)
          .collection('foods')
          .get();
      expect(pantry.docs.length, 0);
    });

    test('addFood handles empty name', () async {
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': '  ',
        'calories': 100,
      });

      final QuerySnapshot<Map<String, dynamic>> snapshot = await fakeFirestore
          .collection('users')
          .doc(userId)
          .collection('foods')
          .get();
      expect(snapshot.docs.length, 1);
    });

    test('addFood merges quantity when food with same name exists', () async {
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Milk',
        'quantity': 2,
      });
      await firestoreService.addFood(userId, <String, dynamic>{
        'name': 'Milk',
        'quantity': 3,
      });

      final QuerySnapshot<Map<String, dynamic>> snapshot = await fakeFirestore
          .collection('users')
          .doc(userId)
          .collection('foods')
          .get();

      expect(snapshot.docs.length, 1);
      final num mergedQty =
          (snapshot.docs.first.data()['quantity'] as num?) ?? 0;
      expect(mergedQty, 5);
    });

    test(
      'updateUserProfile and getUserProfile modify and retrieve user profile',
      () async {
        await firestoreService.updateUserProfile(
          userId,
          displayName: 'John Doe',
          photoURL: 'https://example.com/photo.jpg',
        );

        final Map<String, dynamic>? profile = await firestoreService
            .getUserProfile(userId);
        expect(profile, isNotNull);
        expect(profile?['displayName'], 'John Doe');
        expect(profile?['photoURL'], 'https://example.com/photo.jpg');
      },
    );

    test(
      'setAutoRefill and autoRefillStream manage autoRefill status',
      () async {
        await firestoreService.setAutoRefill(userId, true);
        final Stream<bool> stream = firestoreService.autoRefillStream(userId);
        final bool isEnabled = await stream.first;
        expect(isEnabled, isTrue);
      },
    );

    test('clearAllRecipes deletes all recipes', () async {
      await firestoreService.addRecipe(<String, dynamic>{'title': 'R1'});
      await firestoreService.addRecipe(<String, dynamic>{'title': 'R2'});

      expect(await firestoreService.hasRecipes(), true);

      await firestoreService.clearAllRecipes();

      expect(await firestoreService.hasRecipes(), false);
    });

    test(
      'updateFood updates food details and triggers auto-refill if quantity <= threshold',
      () async {
        // 1. Enable autoRefill for user
        await firestoreService.setAutoRefill(userId, true);

        // 2. Add a food item
        final DocumentReference<Map<String, dynamic>> foodRef =
            await firestoreService.addFood(userId, <String, dynamic>{
              'name': 'Milk',
              'quantity': 5.0,
              'minThreshold': 2.0,
              'unit': 'L',
              'category': 'Dairy',
            });

        // 3. Update food item to lower quantity below threshold
        await firestoreService.updateFood(userId, foodRef.id, <String, dynamic>{
          'name': 'Milk',
          'quantity': 1.0,
          'minThreshold': 2.0,
          'unit': 'L',
          'category': 'Dairy',
        });

        // 4. Verify it was automatically added to shopping list
        final QuerySnapshot<Map<String, dynamic>> shoppingList =
            await fakeFirestore
                .collection('users')
                .doc(userId)
                .collection('shopping_list')
                .get();

        expect(shoppingList.docs.length, 1);
        expect(shoppingList.docs.first.data()['name'], 'Milk');
        expect(shoppingList.docs.first.data()['status'], 'Low Stock');
      },
    );
  });
}
