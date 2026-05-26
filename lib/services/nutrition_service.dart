import 'package:cloud_firestore/cloud_firestore.dart';

class NutritionService {
  NutritionService({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _userNutritionLogs(String userId) {
    return _db.collection('users').doc(userId).collection('nutrition_logs');
  }

  /// Logs a cooked meal for the given date.
  /// Appends the meal to the `meals` array in the daily document.
  Future<void> logMeal({
    required String userId,
    required String recipeTitle,
    required String category,
    required int calories,
    required int protein,
    required int carbs,
    required int fat,
    DateTime? date,
  }) async {
    final DateTime d = date ?? DateTime.now();
    final String dateStr =
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

    final Map<String, dynamic> meal = <String, dynamic>{
      'title': recipeTitle,
      'category': category,
      'calories': calories,
      'protein': protein,
      'carbs': carbs,
      'fat': fat,
      'loggedAt': Timestamp.now(),
    };

    await _userNutritionLogs(userId).doc(dateStr).set(<String, dynamic>{
      'meals': FieldValue.arrayUnion(<Map<String, dynamic>>[meal]),
    }, SetOptions(merge: true));
  }

  /// Returns a stream of the nutrition log document for a given date.
  Stream<DocumentSnapshot<Map<String, dynamic>>> nutritionLogStream({
    required String userId,
    required DateTime date,
  }) {
    final String dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return _userNutritionLogs(userId).doc(dateStr).snapshots();
  }

  /// Returns the nutrition log document for a given date as a Future.
  Future<DocumentSnapshot<Map<String, dynamic>>> getNutritionLog({
    required String userId,
    required DateTime date,
  }) {
    final String dateStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return _userNutritionLogs(userId).doc(dateStr).get();
  }

  /// Returns the user's daily calorie goal. Defaults to 2000.
  Future<int> getCalorieGoal(String userId) async {
    final DocumentSnapshot<Map<String, dynamic>> userDoc =
        await _db.collection('users').doc(userId).get();
    return (userDoc.data()?['calorieGoal'] as int?) ?? 2000;
  }

  /// Sets the user's daily calorie goal.
  Future<void> setCalorieGoal(String userId, int goal) {
    return _db.collection('users').doc(userId).set(<String, dynamic>{
      'calorieGoal': goal,
    }, SetOptions(merge: true));
  }
}
