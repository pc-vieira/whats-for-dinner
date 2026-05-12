import 'package:cloud_firestore/cloud_firestore.dart';
import '../logic/recipe_engine.dart';

class FirestoreService {
  final FirebaseFirestore _db;

  FirestoreService({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _userFoods(String userId) {
    return _db.collection('users').doc(userId).collection('foods');
  }

  Stream<List<String>> getUserAllergiesStream(String userId) {
    return _db.collection('users').doc(userId).snapshots().map((snapshot) {
      if (snapshot.exists && snapshot.data() != null) {
        final data = snapshot.data()!;
        return List<String>.from(data['allergies'] ?? []);
      }
      return [];
    });
  }

  Future<void> updateUserAllergies(String userId, List<String> allergies) {
    return _db.collection('users').doc(userId).set({
      'allergies': allergies,
    }, SetOptions(merge: true));
  }

  CollectionReference<Map<String, dynamic>> get recipes {
    return _db.collection('recipes');
  }

  Future<DocumentReference> addFood(String userId, Map<String, dynamic> data) {
    return _userFoods(userId).add(data);
  }

  Stream<QuerySnapshot> foodsStream(String userId) {
    return _userFoods(
      userId,
    ).orderBy('createdAt', descending: true).snapshots();
  }

  Future<void> deleteFood(String userId, String foodId) {
    return _userFoods(userId).doc(foodId).delete();
  }

  Future<void> clearAllFoods(String userId) async {
    final snapshot = await _userFoods(userId).get();
    final batch = _db.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Stream<QuerySnapshot> recipesStream() {
    return recipes.orderBy('title').snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getRecipeStream(
    String recipeId,
  ) {
    return recipes.doc(recipeId).snapshots();
  }

  Future<bool> hasRecipes() async {
    final snapshot = await recipes.limit(1).get();
    return snapshot.docs.isNotEmpty;
  }

  Future<void> addRecipe(Map<String, dynamic> data) {
    return recipes.add(data);
  }

  Future<void> addRecipes(List<Map<String, dynamic>> dataList) async {
    final batch = _db.batch();
    for (final data in dataList) {
      final docRef = recipes.doc();
      batch.set(docRef, data);
    }
    await batch.commit();
  }

  Future<List<Map<String, dynamic>>> getSuggestedRecipes(String userId) async {
    // 1. Fetch user's pantry items
    final QuerySnapshot<Map<String, dynamic>> userFoodsSnapshot =
        await _userFoods(userId).get();
    final List<Map<String, dynamic>> pantryItems = userFoodsSnapshot.docs.map((
      doc,
    ) {
      final data = doc.data();
      data['id'] = doc.id;
      // Convert Timestamp to DateTime for pure Dart logic
      final expRaw = data['expirationDate'];
      if (expRaw is Timestamp) {
        data['expirationDate'] = expRaw.toDate();
      }
      return data;
    }).toList();

    if (pantryItems.isEmpty) return [];

    // 2. Fetch user's allergies for filtering
    final userSnapshot = await _db.collection('users').doc(userId).get();
    final userAllergies = List<String>.from(
      userSnapshot.data()?['allergies'] ?? [],
    );

    // 3. Fetch all recipes
    final recipesSnapshot = await recipes.get();
    final allRecipes = recipesSnapshot.docs.map((doc) {
      final data = doc.data();
      data['id'] = doc.id;
      return data;
    }).toList();

    // 4. Delegate logic to RecipeEngine
    return RecipeEngine.suggestRecipes(
      recipes: allRecipes,
      pantryItems: pantryItems,
      userAllergies: userAllergies,
    );
  }

  Future<List<String>> getExpiringIngredients(String userId) async {
    final QuerySnapshot<Map<String, dynamic>> userFoodsSnapshot =
        await _userFoods(userId).get();
    final expiringNames = <String>{};
    final now = DateTime.now();

    for (final doc in userFoodsSnapshot.docs) {
      final data = doc.data();
      final parsed = RecipeEngine.parseIngredient(data['name']);
      final name = (parsed['name'] ?? '').trim();

      if (name.isNotEmpty) {
        final expRaw = data['expirationDate'];
        if (expRaw != null) {
          DateTime? expirationDate;
          if (expRaw is Timestamp) {
            expirationDate = expRaw.toDate();
          } else if (expRaw is String) {
            expirationDate = DateTime.tryParse(expRaw);
          }

          if (expirationDate != null) {
            final days = expirationDate.difference(now).inDays;
            if (days >= 0 && days <= 3) {
              expiringNames.add(name); // Retain original case if possible
            }
          }
        }
      }
    }

    return expiringNames.toList();
  }

  Future<void> addReview(String recipeId, Map<String, dynamic> review) async {
    final docRef = recipes.doc(recipeId);
    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(docRef);
      if (!doc.exists) return;

      final data = doc.data()!;
      final reviews = List<Map<String, dynamic>>.from(data['reviews'] ?? []);

      final userId = review['userId'];
      if (userId != null && userId.toString().isNotEmpty) {
        final existingIndex = reviews.indexWhere((r) => r['userId'] == userId);
        if (existingIndex != -1) {
          reviews[existingIndex] = review;
        } else {
          reviews.add(review);
        }
      } else {
        reviews.add(review);
      }

      final totalReviews = reviews.length;
      final ratingSum = reviews.fold<double>(
        0.0,
        (acc, rev) => acc + (rev['rating'] as num).toDouble(),
      );
      final averageRating = totalReviews > 0 ? ratingSum / totalReviews : 0.0;

      transaction.update(docRef, {
        'reviews': reviews,
        'averageRating': averageRating,
      });
    });
  }

  Future<void> clearAllReviews() async {
    final snapshot = await recipes.get();
    final batch = _db.batch();
    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {'reviews': [], 'averageRating': 0.0});
    }
    await batch.commit();
  }
}
