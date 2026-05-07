import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _db;

  FirestoreService({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _userFoods(String userId) {
    return _db.collection('users').doc(userId).collection('foods');
  }

  static const Map<String, List<String>> allergenKeywords = {
    'Peanuts': ['peanut', 'peanuts'],
    'Dairy': [
      'milk',
      'cheese',
      'butter',
      'cream',
      'yogurt',
      'yoghurt',
      'iogurte',
      'whey',
      'dairy',
    ],
    'Eggs': ['egg', 'eggs', 'mayo', 'mayonnaise'],
    'Gluten': ['gluten', 'wheat', 'barley', 'rye', 'oats'],
    'Fish': ['fish', 'salmon', 'tuna', 'cod', 'tilapia', 'halibut', 'trout'],
    'Shellfish': [
      'shrimp',
      'crab',
      'lobster',
      'clam',
      'oyster',
      'mussel',
      'scallop',
    ],
    'Soy': ['soy', 'tofu', 'soybean', 'edamame', 'miso', 'tempeh'],
    'Tree Nuts': [
      'almond',
      'walnut',
      'pecan',
      'cashew',
      'pistachio',
      'macadamia',
      'hazelnut',
      'nut',
    ],
    'Sesame': ['sesame', 'tahini'],
    'Wheat': ['wheat', 'flour', 'bread', 'pasta', 'couscous'],
  };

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

  Map<String, String> _parseIngredient(dynamic value) {
    final result = {
      'name': '',
      'category': 'General',
      'quantity': '',
      'unit': '',
      'args': '',
    };

    if (value == null) return result;

    String extractMapVal(String str, List<String> keys) {
      for (final key in keys) {
        final match = RegExp(key + r':\s*([^,}]+)').firstMatch(str);
        if (match != null) {
          final val = match.group(1)?.trim() ?? '';
          if (val != 'null' && val.isNotEmpty) return val;
        }
        final matchJson = RegExp('"$key"\\s*:\\s*"([^"]+)"').firstMatch(str);
        if (matchJson != null) return matchJson.group(1)?.trim() ?? '';
        final matchJsonNum = RegExp('"$key"\\s*:\\s*([0-9.]+)').firstMatch(str);
        if (matchJsonNum != null) return matchJsonNum.group(1)?.trim() ?? '';
      }
      return '';
    }

    if (value is String) {
      final strVal = value.trim();
      if (strVal.startsWith('{') && strVal.endsWith('}')) {
        final name = extractMapVal(strVal, [
          'name',
          'food',
          'text',
          'item',
          'ingredient',
          'product_name',
          'product',
        ]);
        if (name.isNotEmpty) {
          result['name'] = name;
          final cat = extractMapVal(strVal, ['category', 'type']);
          result['category'] = cat.isEmpty ? 'General' : cat;
          result['quantity'] = extractMapVal(strVal, [
            'quantity',
            'amount',
            'qty',
            'count',
          ]);
          result['unit'] = extractMapVal(strVal, ['unit', 'measure']);
          result['args'] = extractMapVal(strVal, [
            'args',
            'notes',
            'arguments',
            'additional',
          ]);
          return result;
        }
      }
      result['name'] = value;
      return result;
    }

    if (value is Map) {
      final nameStr =
          (value['name'] ??
                  value['food'] ??
                  value['text'] ??
                  value['item'] ??
                  value['ingredient'] ??
                  value['product_name'] ??
                  value['product'] ??
                  '')
              .toString();
      if (nameStr.isNotEmpty && nameStr != 'null') {
        result['name'] = nameStr;
      } else {
        result['name'] = value.toString();
      }
      result['category'] = (value['category'] ?? value['type'] ?? 'General')
          .toString();
      result['quantity'] =
          (value['quantity'] ??
                  value['amount'] ??
                  value['qty'] ??
                  value['count'] ??
                  '')
              .toString();
      result['unit'] = (value['unit'] ?? value['measure'] ?? '').toString();
      result['args'] =
          (value['args'] ??
                  value['notes'] ??
                  value['arguments'] ??
                  value['additional'] ??
                  '')
              .toString();

      for (final key in result.keys) {
        if (result[key] == 'null') result[key] = '';
      }
    } else {
      result['name'] = value.toString();
    }

    return result;
  }

  Future<List<Map<String, dynamic>>> getSuggestedRecipes(String userId) async {
    // 1. Fetch user's pantry items and aggregate quantities
    final userFoodsSnapshot = await _userFoods(userId).get();

    final pantryQuantities = <String, double>{};
    final expiringPantryNames = <String>{};
    final now = DateTime.now();

    for (final doc in userFoodsSnapshot.docs) {
      final data = doc.data();
      final rawName = data['name'] as String? ?? '';
      final parsed = _parseIngredient(rawName);
      final name = (parsed['name'] ?? '').toLowerCase().trim();

      // Prioritize explicit quantity field, fall back to parsed quantity, then default to 1.0
      double qty = 1.0;
      final explicitQty = data['quantity'];
      if (explicitQty != null) {
        if (explicitQty is num) {
          qty = explicitQty.toDouble();
        } else if (explicitQty is String) {
          qty = double.tryParse(explicitQty) ?? 1.0;
        }
      } else {
        qty = double.tryParse(parsed['quantity'] ?? '') ?? 1.0;
      }

      if (name.isNotEmpty) {
        pantryQuantities[name] = (pantryQuantities[name] ?? 0) + qty;

        // Check expiration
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
              expiringPantryNames.add(name);
            }
          }
        }
      }
    }

    if (pantryQuantities.isEmpty) return [];

    // 2. Fetch user's allergies for filtering
    final userSnapshot = await _db.collection('users').doc(userId).get();
    final userAllergies = List<String>.from(
      userSnapshot.data()?['allergies'] ?? [],
    );

    // 3. Fetch all recipes
    final recipesSnapshot = await recipes.get();
    final results = <Map<String, dynamic>>[];

    for (final doc in recipesSnapshot.docs) {
      final data = doc.data();
      data['id'] = doc.id;

      final rawIngredients = data['ingredients'];
      final List<Map<String, String>> ingredients = [];

      if (rawIngredients is List) {
        for (final item in rawIngredients) {
          final parsed = _parseIngredient(item);
          if ((parsed['name'] ?? '').isNotEmpty) {
            ingredients.add(parsed);
          }
        }
      }

      if (ingredients.isEmpty) continue;

      // --- FILTER BY ALLERGIES ---
      final ingredientsLower = ingredients
          .map((ing) => (ing['name'] ?? '').toLowerCase())
          .toList();

      bool isUnsafe = false;
      for (final allergy in userAllergies) {
        final keywords = allergenKeywords[allergy] ?? [];
        for (final keyword in keywords) {
          if (ingredientsLower.any(
            (ing) => ing.contains(keyword.toLowerCase()),
          )) {
            isUnsafe = true;
            break;
          }
        }
        if (isUnsafe) break;
      }

      if (isUnsafe) continue; // Skip recipes with allergens
      // ----------------------------

      final matchingIngredients = <Map<String, String>>[];
      final lowQuantityIngredients = <Map<String, String>>[];
      final missingIngredients = <Map<String, String>>[];
      int expiringMatchCount = 0;

      for (final ingredient in ingredients) {
        final name = ingredient['name'] ?? '';
        final nameLower = name.toLowerCase().trim();
        final requiredQty =
            double.tryParse(ingredient['quantity'] ?? '') ?? 0.0;

        bool found = false;
        double availableQty = 0.0;

        for (final pantryName in pantryQuantities.keys) {
          if (nameLower.contains(pantryName) ||
              pantryName.contains(nameLower)) {
            found = true;
            availableQty += pantryQuantities[pantryName]!;
            // Does this recipe use an expiring item?
            if (expiringPantryNames.contains(pantryName)) {
              expiringMatchCount++;
            }
          }
        }

        if (found) {
          final displayAvailable = availableQty == availableQty.toInt()
              ? availableQty.toInt().toString()
              : availableQty.toString();
          ingredient['availableQty'] = displayAvailable;

          // If required quantity is specified and we have less than that, it's low quantity
          if (requiredQty > 0 && availableQty < requiredQty) {
            lowQuantityIngredients.add(ingredient);
          } else {
            matchingIngredients.add(ingredient);
          }
        } else {
          ingredient['availableQty'] = "0";
          missingIngredients.add(ingredient);
        }
      }

      if (matchingIngredients.isNotEmpty || lowQuantityIngredients.isNotEmpty) {
        data['matchingCount'] = matchingIngredients.length;
        data['lowQuantityCount'] = lowQuantityIngredients.length;
        data['expiringMatchCount'] = expiringMatchCount;
        data['matchingIngredients'] = matchingIngredients;
        data['lowQuantityIngredients'] = lowQuantityIngredients;
        data['missingIngredients'] = missingIngredients;
        data['ingredients'] = ingredients;
        results.add(data);
      }
    }

    // 3. Sort by priority: expiring items first, then total matching count
    results.sort((a, b) {
      final expA = a['expiringMatchCount'] as int;
      final expB = b['expiringMatchCount'] as int;
      if (expA != expB) {
        return expB.compareTo(expA);
      }
      return (b['matchingCount'] as int).compareTo(a['matchingCount'] as int);
    });

    return results;
  }

  Future<List<String>> getExpiringIngredients(String userId) async {
    final userFoodsSnapshot = await _userFoods(userId).get();
    final expiringNames = <String>{};
    final now = DateTime.now();

    for (final doc in userFoodsSnapshot.docs) {
      final data = doc.data();
      final parsed = _parseIngredient(data['name']);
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
