import 'package:cloud_firestore/cloud_firestore.dart';
import '../logic/recipe_engine.dart';
import 'firestore_service.dart';

class InventoryService {
  InventoryService({FirestoreService? firestoreService})
    : _firestoreService = firestoreService ?? FirestoreService();
  final FirestoreService _firestoreService;

  /// Gets the stream of foods for a user
  Stream<QuerySnapshot<Map<String, dynamic>>> getFoodsStream(String userId) {
    return _firestoreService.foodsStream(userId);
  }

  /// Adds a new food item to the inventory
  Future<void> addFood(String userId, Map<String, dynamic> data) async {
    // Add default createdAt if not present
    if (!data.containsKey('createdAt')) {
      data['createdAt'] = FieldValue.serverTimestamp();
    }
    await _firestoreService.addFood(userId, data);
  }

  /// Deletes a food item from the inventory
  Future<void> deleteFood(String userId, String foodId) async {
    await _firestoreService.deleteFood(userId, foodId);
  }

  /// Checks for low quantity items and returns them
  /// This can be expanded to trigger shopping list additions
  Future<List<Map<String, dynamic>>> getLowStockItems(String userId) async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await _firestoreService
        .foodsStream(userId)
        .first;
    final List<Map<String, dynamic>> lowStockItems = <Map<String, dynamic>>[];

    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in snapshot.docs) {
      final Map<String, dynamic> data = doc.data();
      final Map<String, String> parsed = RecipeEngine.parseIngredient(
        data['name'],
      );
      final dynamic quantityField = data['quantity'];
      double qty = 0;
      if (quantityField != null) {
        qty = double.tryParse(quantityField.toString()) ?? 0;
      } else {
        qty = double.tryParse(parsed['quantity'] ?? '0') ?? 0;
      }

      final double threshold =
          double.tryParse(data['threshold']?.toString() ?? '1.0') ?? 1.0;
      if (qty < threshold) {
        data['id'] = doc.id;
        lowStockItems.add(data);
      }
    }
    return lowStockItems;
  }

  /// Returns a list of ingredients that are expiring soon (within 3 days)
  Future<List<String>> getExpiringIngredients(String userId) async {
    return _firestoreService.getExpiringIngredients(userId);
  }
}
