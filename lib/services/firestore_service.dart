import 'package:cloud_firestore/cloud_firestore.dart';
import '../logic/recipe_engine.dart';

class FirestoreService {
  FirestoreService({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _userFoods(String userId) {
    return _db.collection('users').doc(userId).collection('foods');
  }

  CollectionReference<Map<String, dynamic>> _userShoppingList(String userId) {
    return _db.collection('users').doc(userId).collection('shopping_list');
  }

  Stream<List<String>> getUserAllergiesStream(String userId) {
    return _db.collection('users').doc(userId).snapshots().map((
      DocumentSnapshot<Map<String, dynamic>> snapshot,
    ) {
      if (snapshot.exists && snapshot.data() != null) {
        final Map<String, dynamic> data = snapshot.data()!;
        return List<String>.from(data['allergies'] ?? <dynamic>[]);
      }
      return <String>[];
    });
  }

  Future<void> updateUserAllergies(String userId, List<String> allergies) {
    return _db.collection('users').doc(userId).set(<String, dynamic>{
      'allergies': allergies,
    }, SetOptions(merge: true));
  }

  Future<void> updateUserProfile(
    String userId, {
    String? displayName,
    String? photoURL,
  }) {
    final Map<String, dynamic> data = <String, dynamic>{};
    if (displayName != null) {
      data['displayName'] = displayName;
    }
    if (photoURL != null) {
      data['photoURL'] = photoURL;
    }
    return _db
        .collection('users')
        .doc(userId)
        .set(data, SetOptions(merge: true));
  }

  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot = await _db
        .collection('users')
        .doc(userId)
        .get();
    return snapshot.data();
  }

  CollectionReference<Map<String, dynamic>> get recipes {
    return _db.collection('recipes');
  }

  Future<DocumentReference<Map<String, dynamic>>> addFood(
    String userId,
    Map<String, dynamic> data,
  ) async {
    final String name = (data['name'] as String? ?? '').trim();
    if (name.isEmpty) {
      return _userFoods(userId).add(data);
    }

    final QuerySnapshot<Map<String, dynamic>> existing = await _userFoods(
      userId,
    ).where('name', isEqualTo: name).limit(1).get();

    if (existing.docs.isNotEmpty) {
      final QueryDocumentSnapshot<Map<String, dynamic>> doc =
          existing.docs.first;
      final double existingQty =
          (doc.data()['quantity'] as num?)?.toDouble() ?? 0.0;
      final double existingTotalQty =
          (doc.data()['totalQuantity'] as num?)?.toDouble() ?? existingQty;
      final double newQty = (data['quantity'] as num?)?.toDouble() ?? 1.0;

      await doc.reference.update(<String, dynamic>{
        'quantity': existingQty + newQty,
        'totalQuantity': existingTotalQty + newQty,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return doc.reference;
    } else {
      return _userFoods(userId).add(data);
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> foodsStream(String userId) {
    return _userFoods(
      userId,
    ).orderBy('createdAt', descending: true).snapshots();
  }

  Future<void> deleteFood(String userId, String foodId) {
    return _userFoods(userId).doc(foodId).delete();
  }

  Future<void> updateFood(
    String userId,
    String foodId,
    Map<String, dynamic> data,
  ) async {
    await _userFoods(userId).doc(foodId).update(data);

    // Auto-refill logic
    final double? quantity = (data['quantity'] as num?)?.toDouble();
    final double? threshold = (data['minThreshold'] as num?)?.toDouble();

    if (quantity != null && threshold != null && quantity <= threshold) {
      final DocumentSnapshot<Map<String, dynamic>> userDoc = await _db
          .collection('users')
          .doc(userId)
          .get();
      final bool autoRefill = userDoc.data()?['autoRefill'] as bool? ?? false;
      if (autoRefill) {
        // Check if already in shopping list to avoid duplicates
        final QuerySnapshot<Map<String, dynamic>> existing =
            await _userShoppingList(
              userId,
            ).where('name', isEqualTo: data['name']).limit(1).get();

        if (existing.docs.isEmpty) {
          await addToShoppingList(userId, <String, dynamic>{
            'name': data['name'],
            'category': data['category'] ?? 'General',
            'quantity': threshold - quantity,
            'unit': data['unit'],
            'status': 'Low Stock',
            'addedAt': FieldValue.serverTimestamp(),
          });
        }
      }
    }
  }

  // --- Shopping List Methods ---

  Stream<QuerySnapshot<Map<String, dynamic>>> shoppingListStream(
    String userId,
  ) {
    return _userShoppingList(
      userId,
    ).orderBy('addedAt', descending: true).snapshots();
  }

  Future<void> addToShoppingList(String userId, Map<String, dynamic> data) {
    return _userShoppingList(userId).add(data);
  }

  Future<void> addMultipleToShoppingList(
    String userId,
    List<Map<String, dynamic>> items,
  ) async {
    final WriteBatch batch = _db.batch();
    for (final Map<String, dynamic> data in items) {
      final DocumentReference<Map<String, dynamic>> docRef = _userShoppingList(
        userId,
      ).doc();
      batch.set(docRef, <String, dynamic>{
        ...data,
        'addedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  Future<void> removeFromShoppingList(String userId, String itemId) {
    return _userShoppingList(userId).doc(itemId).delete();
  }

  Future<void> clearShoppingList(String userId) async {
    final QuerySnapshot<Map<String, dynamic>> snapshot =
        await _userShoppingList(userId).get();
    final WriteBatch batch = _db.batch();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Stream<bool> autoRefillStream(String userId) {
    return _db.collection('users').doc(userId).snapshots().map((
      DocumentSnapshot<Map<String, dynamic>> snapshot,
    ) {
      return snapshot.data()?['autoRefill'] as bool? ?? false;
    });
  }

  Future<void> setAutoRefill(String userId, bool enabled) {
    return _db.collection('users').doc(userId).set(<String, dynamic>{
      'autoRefill': enabled,
    }, SetOptions(merge: true));
  }

  Future<void> clearAllFoods(String userId) async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await _userFoods(
      userId,
    ).get();
    final WriteBatch batch = _db.batch();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> recipesStream() {
    return recipes.orderBy('title').snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getRecipeStream(
    String recipeId,
  ) {
    return recipes.doc(recipeId).snapshots();
  }

  Future<bool> hasRecipes() async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await recipes
        .limit(1)
        .get();
    return snapshot.docs.isNotEmpty;
  }

  Future<void> addRecipe(Map<String, dynamic> data) {
    return recipes.add(data);
  }

  Future<void> addRecipes(List<Map<String, dynamic>> dataList) async {
    final WriteBatch batch = _db.batch();
    for (final Map<String, dynamic> data in dataList) {
      final DocumentReference<Map<String, dynamic>> docRef = recipes.doc();
      batch.set(docRef, data);
    }
    await batch.commit();
  }

  Future<List<Map<String, dynamic>>> getSuggestedRecipes(String userId) async {
    // 1. Fetch user's pantry items
    final QuerySnapshot<Map<String, dynamic>> userFoodsSnapshot =
        await _userFoods(userId).get();
    final List<Map<String, dynamic>> pantryItems = userFoodsSnapshot.docs.map((
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
    ) {
      final Map<String, dynamic> data = doc.data();
      data['id'] = doc.id;
      // Convert Timestamp to DateTime for pure Dart logic
      final dynamic expRaw = data['expirationDate'];
      if (expRaw is Timestamp) {
        data['expirationDate'] = expRaw.toDate();
      }
      return data;
    }).toList();

    // 2. Fetch user's allergies for filtering
    final DocumentSnapshot<Map<String, dynamic>> userSnapshot = await _db
        .collection('users')
        .doc(userId)
        .get();
    final List<String> userAllergies = List<String>.from(
      userSnapshot.data()?['allergies'] ?? <dynamic>[],
    );

    // 3. Fetch all recipes
    final QuerySnapshot<Map<String, dynamic>> recipesSnapshot = await recipes
        .get();
    final List<Map<String, dynamic>> allRecipes = recipesSnapshot.docs.map((
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
    ) {
      final Map<String, dynamic> data = doc.data();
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
    final Set<String> expiringNames = <String>{};
    final DateTime now = DateTime.now();

    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in userFoodsSnapshot.docs) {
      final Map<String, dynamic> data = doc.data();
      final Map<String, String> parsed = RecipeEngine.parseIngredient(
        data['name'],
      );
      final String name = (parsed['name'] ?? '').trim();

      // Check expiration
      final dynamic expRaw = data['expirationDate'];
      DateTime? expirationDate;
      if (expRaw is Timestamp) {
        expirationDate = expRaw.toDate();
      } else if (expRaw is DateTime) {
        expirationDate = expRaw;
      } else if (expRaw is String) {
        expirationDate = DateTime.tryParse(expRaw);
      }

      if (expirationDate != null) {
        final int days = expirationDate.difference(now).inDays;
        if (days >= 0 && days <= 3) {
          expiringNames.add(name);
        }
      }
    }

    return expiringNames.toList();
  }

  Future<void> addReview(String recipeId, Map<String, dynamic> review) async {
    final DocumentReference<Map<String, dynamic>> docRef = recipes.doc(
      recipeId,
    );
    await _db.runTransaction((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> doc = await transaction.get(
        docRef,
      );
      if (!doc.exists) return;

      final Map<String, dynamic> data = doc.data()!;
      final List<Map<String, dynamic>> reviews =
          List<Map<String, dynamic>>.from(data['reviews'] ?? <dynamic>[]);

      final dynamic userId = review['userId'];
      if (userId != null && userId.toString().isNotEmpty) {
        final int existingIndex = reviews.indexWhere(
          (Map<String, dynamic> r) => r['userId'] == userId,
        );
        if (existingIndex != -1) {
          reviews[existingIndex] = review;
        } else {
          reviews.add(review);
        }
      } else {
        reviews.add(review);
      }

      final int totalReviews = reviews.length;
      final double ratingSum = reviews.fold<double>(
        0.0,
        (double acc, Map<String, dynamic> rev) =>
            acc + (rev['rating'] as num).toDouble(),
      );
      final double averageRating = totalReviews > 0
          ? ratingSum / totalReviews
          : 0.0;

      transaction.update(docRef, <Object, Object?>{
        'reviews': reviews,
        'averageRating': averageRating,
      });
    });
  }

  Future<void> clearAllReviews() async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await recipes.get();
    final WriteBatch batch = _db.batch();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in snapshot.docs) {
      batch.update(doc.reference, <Object, Object?>{
        'reviews': <dynamic>[],
        'averageRating': 0.0,
      });
    }
    await batch.commit();
  }

  Future<void> clearAllRecipes() async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await recipes.get();
    final WriteBatch batch = _db.batch();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> userPrefsStream(
    String userId,
  ) {
    return _db.collection('users').doc(userId).snapshots();
  }

  Future<void> updateNotificationSettings(
    String userId,
    Map<String, dynamic> settings,
  ) {
    return _db
        .collection('users')
        .doc(userId)
        .set(settings, SetOptions(merge: true));
  }

  Future<List<Map<String, dynamic>>> getExpiringFoods(
    String userId,
    int daysThreshold,
  ) async {
    final QuerySnapshot<Map<String, dynamic>> userFoodsSnapshot =
        await _userFoods(userId).get();
    final List<Map<String, dynamic>> expiringFoods = <Map<String, dynamic>>[];
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);

    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
        in userFoodsSnapshot.docs) {
      final Map<String, dynamic> data = doc.data();
      data['id'] = doc.id;

      // Check expiration
      final dynamic expRaw = data['expirationDate'];
      DateTime? expirationDate;
      if (expRaw is Timestamp) {
        expirationDate = expRaw.toDate();
      } else if (expRaw is DateTime) {
        expirationDate = expRaw;
      } else if (expRaw is String) {
        expirationDate = DateTime.tryParse(expRaw);
      }

      if (expirationDate != null) {
        final DateTime exp = DateTime(
          expirationDate.year,
          expirationDate.month,
          expirationDate.day,
        );
        final int days = exp.difference(today).inDays;
        if (days >= 0 && days <= daysThreshold) {
          expiringFoods.add(data);
        }
      }
    }

    expiringFoods.sort((Map<String, dynamic> a, Map<String, dynamic> b) {
      final dynamic expA = a['expirationDate'];
      final dynamic expB = b['expirationDate'];
      final DateTime? dateA = expA is Timestamp
          ? expA.toDate()
          : (expA is DateTime
                ? expA
                : (expA is String ? DateTime.tryParse(expA) : null));
      final DateTime? dateB = expB is Timestamp
          ? expB.toDate()
          : (expB is DateTime
                ? expB
                : (expB is String ? DateTime.tryParse(expB) : null));
      if (dateA == null && dateB == null) return 0;
      if (dateA == null) return 1;
      if (dateB == null) return -1;
      return dateA.compareTo(dateB);
    });

    return expiringFoods;
  }

  /// Deducts ingredient quantities from the pantry when a user starts cooking.
  /// Returns a list of result maps for each deduction with keys:
  ///   name, deductedQty, unit, nowEmpty, addedToShoppingList
  Future<List<Map<String, dynamic>>> startCooking(
    String userId,
    List<Map<String, dynamic>> deductions,
  ) async {
    final List<Map<String, dynamic>> results = <Map<String, dynamic>>[];

    // Check auto-refill preference
    final DocumentSnapshot<Map<String, dynamic>> userDoc = await _db
        .collection('users')
        .doc(userId)
        .get();
    final bool autoRefill = userDoc.data()?['autoRefill'] as bool? ?? false;

    for (final Map<String, dynamic> deduction in deductions) {
      final String name = (deduction['name'] as String? ?? '').trim();
      final double deductQty =
          (deduction['quantity'] as num?)?.toDouble() ?? 0.0;
      final String unit = deduction['unit'] as String? ?? '';

      if (name.isEmpty || deductQty <= 0) continue;

      // Find pantry document(s) matching this ingredient name
      final QuerySnapshot<Map<String, dynamic>> matches = await _userFoods(
        userId,
      ).where('name', isEqualTo: name).limit(1).get();

      if (matches.docs.isEmpty) {
        // Try case-insensitive fallback: fetch all and match
        final QuerySnapshot<Map<String, dynamic>> allFoods = await _userFoods(
          userId,
        ).get();
        QueryDocumentSnapshot<Map<String, dynamic>>? match;
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
            in allFoods.docs) {
          final String docName = (doc.data()['name'] as String? ?? '')
              .trim()
              .toLowerCase();
          final String nameLower = name.toLowerCase();
          if (docName.contains(nameLower) || nameLower.contains(docName)) {
            match = doc;
            break;
          }
        }

        if (match == null) {
          // Missing ingredient — skip
          continue;
        }

        final String pantryUnit = match.data()['unit'] as String? ?? '';
        final double currentQty =
            (match.data()['quantity'] as num?)?.toDouble() ?? 0.0;
        final double currentTotalQty =
            (match.data()['totalQuantity'] as num?)?.toDouble() ?? currentQty;
        final double currentQtyBase = RecipeEngine.convertToBaseUnit(
          currentQty,
          pantryUnit,
        );
        final double deductQtyBase = RecipeEngine.convertToBaseUnit(
          deductQty,
          unit,
        );
        final double remainingBase = currentQtyBase - deductQtyBase;
        final double remaining = RecipeEngine.convertFromBaseUnit(
          remainingBase,
          pantryUnit,
        );
        final bool nowEmpty = remainingBase <= 0;
        if (remainingBase <= 0) {
          await match.reference.delete();
        } else {
          await match.reference.update(<String, dynamic>{
            'quantity': remaining,
            'totalQuantity': currentTotalQty,
          });
        }

        bool addedToShoppingList = false;
        final double? minThreshold = (match.data()['minThreshold'] as num?)
            ?.toDouble();
        final bool belowThreshold =
            minThreshold != null && remaining <= minThreshold;
        if ((nowEmpty || belowThreshold) && autoRefill) {
          final double shopQty = nowEmpty
              ? (minThreshold ?? deductQty)
              : minThreshold! - remaining;
          await addToShoppingList(userId, <String, dynamic>{
            'name': name,
            'category': match.data()['category'] ?? 'General',
            'quantity': shopQty,
            'unit': unit,
            'status': 'Auto-Refill',
            'addedAt': FieldValue.serverTimestamp(),
          });
          addedToShoppingList = true;
        }

        results.add(<String, dynamic>{
          'name': name,
          'deductedQty': deductQty,
          'unit': unit,
          'nowEmpty': nowEmpty,
          'addedToShoppingList': addedToShoppingList,
        });
      } else {
        final QueryDocumentSnapshot<Map<String, dynamic>> doc =
            matches.docs.first;
        final String pantryUnit = doc.data()['unit'] as String? ?? '';
        final double currentQty =
            (doc.data()['quantity'] as num?)?.toDouble() ?? 0.0;
        final double currentTotalQty =
            (doc.data()['totalQuantity'] as num?)?.toDouble() ?? currentQty;
        final double currentQtyBase = RecipeEngine.convertToBaseUnit(
          currentQty,
          pantryUnit,
        );
        final double deductQtyBase = RecipeEngine.convertToBaseUnit(
          deductQty,
          unit,
        );
        final double remainingBase = currentQtyBase - deductQtyBase;
        final double remaining = RecipeEngine.convertFromBaseUnit(
          remainingBase,
          pantryUnit,
        );
        final bool nowEmpty = remainingBase <= 0;
        if (remainingBase <= 0) {
          await doc.reference.delete();
        } else {
          await doc.reference.update(<String, dynamic>{
            'quantity': remaining,
            'totalQuantity': currentTotalQty,
          });
        }

        bool addedToShoppingList = false;
        final double? minThreshold = (doc.data()['minThreshold'] as num?)
            ?.toDouble();
        final bool belowThreshold =
            minThreshold != null && remaining <= minThreshold;
        if ((nowEmpty || belowThreshold) && autoRefill) {
          final double shopQty = nowEmpty
              ? (minThreshold ?? deductQty)
              : minThreshold! - remaining;
          await addToShoppingList(userId, <String, dynamic>{
            'name': name,
            'category': doc.data()['category'] ?? 'General',
            'quantity': shopQty,
            'unit': unit,
            'status': 'Auto-Refill',
            'addedAt': FieldValue.serverTimestamp(),
          });
          addedToShoppingList = true;
        }

        results.add(<String, dynamic>{
          'name': name,
          'deductedQty': deductQty,
          'unit': unit,
          'nowEmpty': nowEmpty,
          'addedToShoppingList': addedToShoppingList,
        });
      }
    }

    return results;
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> foodStream(
    String userId,
    String foodId,
  ) {
    return _userFoods(userId).doc(foodId).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> consumptionLogsStream(
    String userId,
    String foodId,
  ) {
    return _userFoods(userId)
        .doc(foodId)
        .collection('consumption_logs')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  Future<void> logConsumption(
    String userId,
    String foodId,
    double amount,
    String description,
  ) async {
    final DocumentReference<Map<String, dynamic>> foodRef = _userFoods(
      userId,
    ).doc(foodId);

    // Values captured inside transaction for consistency
    double computedNewQty = 0;
    bool itemDeleted = false;
    String itemName = '';
    String itemCategory = 'General';
    String itemUnit = '';
    double? itemThreshold;

    await _db.runTransaction((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> foodSnapshot =
          await transaction.get(foodRef);

      if (!foodSnapshot.exists) {
        throw Exception('Food item not found');
      }

      final Map<String, dynamic> data = foodSnapshot.data()!;
      itemName = data['name'] as String? ?? '';
      itemCategory = data['category'] as String? ?? 'General';
      itemUnit = data['unit'] as String? ?? '';
      itemThreshold = (data['minThreshold'] as num?)?.toDouble();

      final double currentQty = (data['quantity'] as num?)?.toDouble() ?? 0.0;
      final double currentTotalQty =
          (data['totalQuantity'] as num?)?.toDouble() ?? currentQty;
      computedNewQty = currentQty - amount;

      if (computedNewQty < 0) {
        throw Exception('Not enough stock');
      }

      if (computedNewQty == 0) {
        transaction.delete(foodRef);
        itemDeleted = true;
      } else {
        // Update food item quantity
        transaction.update(foodRef, <String, dynamic>{
          'quantity': computedNewQty,
          'totalQuantity': currentTotalQty,
        });

        // Add consumption log
        final DocumentReference<Map<String, dynamic>> logRef = foodRef
            .collection('consumption_logs')
            .doc();

        transaction.set(logRef, <String, dynamic>{
          'amount': amount,
          'timestamp': FieldValue.serverTimestamp(),
          'description': description,
        });
      }
    });

    // Auto-refill check: add to shopping list if quantity dropped below threshold
    final double qtyForCheck = itemDeleted ? 0 : computedNewQty;
    if (itemThreshold != null && qtyForCheck <= itemThreshold!) {
      final DocumentSnapshot<Map<String, dynamic>> userDoc = await _db
          .collection('users')
          .doc(userId)
          .get();
      final bool autoRefill = userDoc.data()?['autoRefill'] as bool? ?? false;
      if (autoRefill) {
        final QuerySnapshot<Map<String, dynamic>> existing =
            await _userShoppingList(
              userId,
            ).where('name', isEqualTo: itemName).limit(1).get();

        if (existing.docs.isEmpty) {
          await addToShoppingList(userId, <String, dynamic>{
            'name': itemName,
            'category': itemCategory,
            'quantity': itemThreshold! - qtyForCheck,
            'unit': itemUnit,
            'status': 'Low Stock',
            'addedAt': FieldValue.serverTimestamp(),
          });
        }
      }
    }
  }

  Future<void> restock(
    String userId,
    String foodId,
    double amount,
    String description,
  ) async {
    final DocumentReference<Map<String, dynamic>> foodRef = _userFoods(
      userId,
    ).doc(foodId);

    await _db.runTransaction((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> foodSnapshot =
          await transaction.get(foodRef);

      if (!foodSnapshot.exists) {
        throw Exception('Food item not found');
      }

      final double currentQty =
          (foodSnapshot.data()?['quantity'] as num?)?.toDouble() ?? 0.0;
      final double currentTotalQty =
          (foodSnapshot.data()?['totalQuantity'] as num?)?.toDouble() ??
          currentQty;
      final double newQty = currentQty + amount;

      // Update food item quantity and total quantity
      transaction.update(foodRef, <String, dynamic>{
        'quantity': newQty,
        'totalQuantity': currentTotalQty + amount,
      });

      // Add consumption log (marked as restock)
      final DocumentReference<Map<String, dynamic>> logRef = foodRef
          .collection('consumption_logs')
          .doc();

      transaction.set(logRef, <String, dynamic>{
        'amount': -amount, // Negative log amount to reverse it when undone
        'timestamp': FieldValue.serverTimestamp(),
        'description': description,
        'isRestock': true,
      });
    });
  }

  Future<void> undoConsumption(
    String userId,
    String foodId,
    String logId,
  ) async {
    final DocumentReference<Map<String, dynamic>> foodRef = _userFoods(
      userId,
    ).doc(foodId);
    final DocumentReference<Map<String, dynamic>> logRef = foodRef
        .collection('consumption_logs')
        .doc(logId);

    await _db.runTransaction((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> foodSnapshot =
          await transaction.get(foodRef);
      final DocumentSnapshot<Map<String, dynamic>> logSnapshot =
          await transaction.get(logRef);

      if (!foodSnapshot.exists || !logSnapshot.exists) {
        throw Exception('Food item or log not found');
      }

      final double currentQty =
          (foodSnapshot.data()?['quantity'] as num?)?.toDouble() ?? 0.0;
      final double currentTotalQty =
          (foodSnapshot.data()?['totalQuantity'] as num?)?.toDouble() ??
          currentQty;
      final double logAmount =
          (logSnapshot.data()?['amount'] as num?)?.toDouble() ?? 0.0;
      final bool isRestock = logSnapshot.data()?['isRestock'] as bool? ?? false;

      final double newQty = currentQty + logAmount;
      final double newTotalQty = isRestock
          ? currentTotalQty + logAmount
          : currentTotalQty;

      // Update food item quantity
      transaction.update(foodRef, <String, dynamic>{
        'quantity': newQty.clamp(0.0, double.infinity),
        'totalQuantity': newTotalQty.clamp(0.0, double.infinity),
      });

      // Delete consumption log
      transaction.delete(logRef);
    });
  }

  Future<void> resetTotalQuantity(String userId, String foodId) async {
    final DocumentReference<Map<String, dynamic>> foodRef = _userFoods(
      userId,
    ).doc(foodId);

    await _db.runTransaction((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> foodSnapshot =
          await transaction.get(foodRef);

      if (!foodSnapshot.exists) {
        throw Exception('Food item not found');
      }

      final double currentQty =
          (foodSnapshot.data()?['quantity'] as num?)?.toDouble() ?? 0.0;

      transaction.update(foodRef, <String, dynamic>{
        'totalQuantity': currentQty,
      });
    });
  }
}
