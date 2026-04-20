import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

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

  Future<void> addRecipe(Map<String, dynamic> data) {
    return recipes.add(data);
  }

  Future<void> addReview(String recipeId, Map<String, dynamic> review) async {
    final docRef = recipes.doc(recipeId);
    await _db.runTransaction((transaction) async {
      final doc = await transaction.get(docRef);
      if (!doc.exists) return;

      final data = doc.data()!;
      final reviews = List<Map<String, dynamic>>.from(data['reviews'] ?? []);
      reviews.add(review);

      final totalReviews = reviews.length;
      final ratingSum = reviews.fold<double>(
        0.0,
        (acc, rev) => acc + (rev['rating'] as num).toDouble(),
      );
      final averageRating = ratingSum / totalReviews;

      transaction.update(docRef, {
        'reviews': reviews,
        'averageRating': averageRating,
      });
    });
  }
}
