import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {

  FirestoreService({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _userFoods(String userId) {
    return _db.collection('users').doc(userId).collection('foods');
  }

  static const Map<String, List<String>> allergenKeywords = <String, List<String>>{
    'Peanuts': <String>['peanut', 'peanuts'],
    'Dairy': <String>[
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
    'Eggs': <String>['egg', 'eggs', 'mayo', 'mayonnaise'],
    'Gluten': <String>['gluten', 'wheat', 'barley', 'rye', 'oats'],
    'Fish': <String>['fish', 'salmon', 'tuna', 'cod', 'tilapia', 'halibut', 'trout'],
    'Shellfish': <String>[
      'shrimp',
      'crab',
      'lobster',
      'clam',
      'oyster',
      'mussel',
      'scallop',
    ],
    'Soy': <String>['soy', 'tofu', 'soybean', 'edamame', 'miso', 'tempeh'],
    'Tree Nuts': <String>[
      'almond',
      'walnut',
      'pecan',
      'cashew',
      'pistachio',
      'macadamia',
      'hazelnut',
      'nut',
    ],
    'Sesame': <String>['sesame', 'tahini'],
    'Wheat': <String>['wheat', 'flour', 'bread', 'pasta', 'couscous'],
  };

  Stream<List<String>> getUserAllergiesStream(String userId) {
    return _db.collection('users').doc(userId).snapshots().map((DocumentSnapshot<Map<String, dynamic>> snapshot) {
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

  CollectionReference<Map<String, dynamic>> get recipes {
    return _db.collection('recipes');
  }

  Future<DocumentReference<Map<String, dynamic>>> addFood(String userId, Map<String, dynamic> data) {
    return _userFoods(userId).add(data);
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> foodsStream(String userId) {
    return _userFoods(
      userId,
    ).orderBy('createdAt', descending: true).snapshots();
  }

  Future<void> deleteFood(String userId, String foodId) {
    return _userFoods(userId).doc(foodId).delete();
  }

  Future<void> clearAllFoods(String userId) async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await _userFoods(userId).get();
    final WriteBatch batch = _db.batch();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snapshot.docs) {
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
    final QuerySnapshot<Map<String, dynamic>> snapshot = await recipes.limit(1).get();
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

  Map<String, String> _parseIngredient(dynamic value) {
    final Map<String, String> result = <String, String>{
      'name': '',
      'category': 'General',
      'quantity': '',
      'unit': '',
      'args': '',
    };

    if (value == null) return result;

    String extractMapVal(String str, List<String> keys) {
      for (final String key in keys) {
        final RegExpMatch? match = RegExp(key + r':\s*([^,}]+)').firstMatch(str);
        if (match != null) {
          final String val = match.group(1)?.trim() ?? '';
          if (val != 'null' && val.isNotEmpty) return val;
        }
        final RegExpMatch? matchJson = RegExp('"$key"\\s*:\\s*"([^"]+)"').firstMatch(str);
        if (matchJson != null) return matchJson.group(1)?.trim() ?? '';
        final RegExpMatch? matchJsonNum = RegExp('"$key"\\s*:\\s*([0-9.]+)').firstMatch(str);
        if (matchJsonNum != null) return matchJsonNum.group(1)?.trim() ?? '';
      }
      return '';
    }

    if (value is String) {
      final String strVal = value.trim();
      if (strVal.startsWith('{') && strVal.endsWith('}')) {
        final String name = extractMapVal(strVal, <String>[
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
          final String cat = extractMapVal(strVal, <String>['category', 'type']);
          result['category'] = cat.isEmpty ? 'General' : cat;
          result['quantity'] = extractMapVal(strVal, <String>[
            'quantity',
            'amount',
            'qty',
            'count',
          ]);
          result['unit'] = extractMapVal(strVal, <String>['unit', 'measure']);
          result['args'] = extractMapVal(strVal, <String>[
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
      final String nameStr =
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

      for (final String key in result.keys) {
        if (result[key] == 'null') result[key] = '';
      }
    } else {
      result['name'] = value.toString();
    }

    return result;
  }

  Future<List<Map<String, dynamic>>> getSuggestedRecipes(String userId) async {
    // 1. Fetch user's pantry items and aggregate quantities
    final QuerySnapshot<Map<String, dynamic>> userFoodsSnapshot = await _userFoods(userId).get();

    final Map<String, double> pantryQuantities = <String, double>{};
    final Set<String> expiringPantryNames = <String>{};
    final DateTime now = DateTime.now();

    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in userFoodsSnapshot.docs) {
      final Map<String, dynamic> data = doc.data();
      final String rawName = data['name'] as String? ?? '';
      final Map<String, String> parsed = _parseIngredient(rawName);
      final String name = (parsed['name'] ?? '').toLowerCase().trim();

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
        final dynamic expRaw = data['expirationDate'];
        if (expRaw != null) {
          DateTime? expirationDate;
          if (expRaw is Timestamp) {
            expirationDate = expRaw.toDate();
          } else if (expRaw is String) {
            expirationDate = DateTime.tryParse(expRaw);
          }

          if (expirationDate != null) {
            final int days = expirationDate.difference(now).inDays;
            if (days >= 0 && days <= 3) {
              expiringPantryNames.add(name);
            }
          }
        }
      }
    }

    if (pantryQuantities.isEmpty) return <Map<String, dynamic>>[];

    // 2. Fetch user's allergies for filtering
    final DocumentSnapshot<Map<String, dynamic>> userSnapshot = await _db.collection('users').doc(userId).get();
    final List<String> userAllergies = List<String>.from(
      userSnapshot.data()?['allergies'] ?? <dynamic>[],
    );

    // 3. Fetch all recipes
    final QuerySnapshot<Map<String, dynamic>> recipesSnapshot = await recipes.get();
    final List<Map<String, dynamic>> results = <Map<String, dynamic>>[];

    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in recipesSnapshot.docs) {
      final Map<String, dynamic> data = doc.data();
      data['id'] = doc.id;

      final dynamic rawIngredients = data['ingredients'];
      final List<Map<String, String>> ingredients = <Map<String, String>>[];

      if (rawIngredients is List) {
        for (final dynamic item in rawIngredients) {
          final Map<String, String> parsed = _parseIngredient(item);
          if ((parsed['name'] ?? '').isNotEmpty) {
            ingredients.add(parsed);
          }
        }
      }

      if (ingredients.isEmpty) continue;

      // --- FILTER BY ALLERGIES ---
      final List<String> ingredientsLower = ingredients
          .map((Map<String, String> ing) => (ing['name'] ?? '').toLowerCase())
          .toList();

      bool isUnsafe = false;
      for (final String allergy in userAllergies) {
        final List<String> keywords = allergenKeywords[allergy] ?? <String>[];
        for (final String keyword in keywords) {
          if (ingredientsLower.any(
            (String ing) => ing.contains(keyword.toLowerCase()),
          )) {
            isUnsafe = true;
            break;
          }
        }
        if (isUnsafe) break;
      }

      if (isUnsafe) continue; // Skip recipes with allergens
      // ----------------------------

      final List<Map<String, String>> matchingIngredients = <Map<String, String>>[];
      final List<Map<String, String>> lowQuantityIngredients = <Map<String, String>>[];
      final List<Map<String, String>> missingIngredients = <Map<String, String>>[];
      int expiringMatchCount = 0;

      for (final Map<String, String> ingredient in ingredients) {
        final String name = ingredient['name'] ?? '';
        final String nameLower = name.toLowerCase().trim();
        final double requiredQty = double.tryParse(ingredient['quantity'] ?? '') ?? 0.0;

        bool found = false;
        double availableQty = 0.0;

        for (final String pantryName in pantryQuantities.keys) {
          if (nameLower.contains(pantryName) || pantryName.contains(nameLower)) {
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
    results.sort((Map<String, dynamic> a, Map<String, dynamic> b) {
      final int expA = a['expiringMatchCount'] as int;
      final int expB = b['expiringMatchCount'] as int;
      if (expA != expB) {
        return expB.compareTo(expA);
      }
      return (b['matchingCount'] as int).compareTo(a['matchingCount'] as int);
    });

    return results;
  }

  Future<List<String>> getExpiringIngredients(String userId) async {
    final QuerySnapshot<Map<String, dynamic>> userFoodsSnapshot = await _userFoods(userId).get();
    final Set<String> expiringNames = <String>{};
    final DateTime now = DateTime.now();

    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in userFoodsSnapshot.docs) {
      final Map<String, dynamic> data = doc.data();
      final Map<String, String> parsed = _parseIngredient(data['name']);
      final String name = (parsed['name'] ?? '').trim();

      if (name.isNotEmpty) {
        final dynamic expRaw = data['expirationDate'];
        if (expRaw != null) {
          DateTime? expirationDate;
          if (expRaw is Timestamp) {
            expirationDate = expRaw.toDate();
          } else if (expRaw is String) {
            expirationDate = DateTime.tryParse(expRaw);
          }

          if (expirationDate != null) {
            final int days = expirationDate.difference(now).inDays;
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
    final DocumentReference<Map<String, dynamic>> docRef = recipes.doc(recipeId);
    await _db.runTransaction((Transaction transaction) async {
      final DocumentSnapshot<Map<String, dynamic>> doc = await transaction.get(docRef);
      if (!doc.exists) return;

      final Map<String, dynamic> data = doc.data()!;
      final List<Map<String, dynamic>> reviews = List<Map<String, dynamic>>.from(data['reviews'] ?? <dynamic>[]);

      final dynamic userId = review['userId'];
      if (userId != null && userId.toString().isNotEmpty) {
        final int existingIndex = reviews.indexWhere((Map<String, dynamic> r) => r['userId'] == userId);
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
        (double acc, Map<String, dynamic> rev) => acc + (rev['rating'] as num).toDouble(),
      );
      final double averageRating = totalReviews > 0 ? ratingSum / totalReviews : 0.0;

      transaction.update(docRef, <Object, Object?>{
        'reviews': reviews,
        'averageRating': averageRating,
      });
    });
  }

  Future<void> clearAllReviews() async {
    final QuerySnapshot<Map<String, dynamic>> snapshot = await recipes.get();
    final WriteBatch batch = _db.batch();
    for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snapshot.docs) {
      batch.update(doc.reference, <Object, Object?>{'reviews': <dynamic>[], 'averageRating': 0.0});
    }
    await batch.commit();
  }
}
