class RecipeEngine {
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

  /// Parses an ingredient from various formats (String, Map, JSON-like String)
  static Map<String, String> parseIngredient(dynamic value) {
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
        final matchJson = RegExp(
          '"$key"\\s*:\\s*("([^"]+)"|([0-9.]+))',
        ).firstMatch(str);
        if (matchJson != null) {
          final val = (matchJson.group(2) ?? matchJson.group(3))?.trim() ?? '';
          if (val != 'null' && val.isNotEmpty) return val;
        }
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

  /// Filters and ranks recipes based on available ingredients, allergies, and expirations.
  static List<Map<String, dynamic>> suggestRecipes({
    required List<Map<String, dynamic>> recipes,
    required List<Map<String, dynamic>> pantryItems,
    required List<String> userAllergies,
  }) {
    final pantryQuantities = <String, double>{};
    final expiringPantryNames = <String>{};
    final now = DateTime.now();

    // 1. Process Pantry
    for (final data in pantryItems) {
      final parsed = parseIngredient(data['name']);
      final name = (parsed['name'] ?? '').toLowerCase().trim();

      if (name.isNotEmpty) {
        final qty = double.tryParse(parsed['quantity'] ?? '0') ?? 1.0;
        pantryQuantities[name] = (pantryQuantities[name] ?? 0) + qty;

        // Check expiration
        final expRaw = data['expirationDate'];
        DateTime? expirationDate;
        if (expRaw is DateTime) {
          expirationDate = expRaw;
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

    if (pantryQuantities.isEmpty) return [];

    final results = <Map<String, dynamic>>[];

    // 2. Filter and Match Recipes
    for (final recipe in recipes) {
      final data = Map<String, dynamic>.from(recipe);
      final rawIngredients = data['ingredients'];
      final List<Map<String, String>> ingredients = [];

      if (rawIngredients is List) {
        for (final item in rawIngredients) {
          final parsed = parseIngredient(item);
          if ((parsed['name'] ?? '').isNotEmpty) {
            ingredients.add(parsed);
          }
        }
      }

      if (ingredients.isEmpty) continue;

      // --- Allergy Filtering ---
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

      if (isUnsafe) continue;

      // --- Ingredient Matching ---
      final matchingIngredients = <Map<String, String>>[];
      final lowQuantityIngredients = <Map<String, String>>[];
      final missingIngredients = <Map<String, String>>[];
      int expiringMatchCount = 0;

      for (final ingredient in ingredients) {
        final name = ingredient['name'] ?? '';
        final nameLower = name.toLowerCase().trim();
        final requiredQty = double.tryParse(ingredient['quantity'] ?? '') ?? 0.0;
        
        bool found = false;
        double availableQty = 0.0;

        for (final entry in pantryQuantities.entries) {
          final pantryName = entry.key;
          if (nameLower.contains(pantryName) ||
              pantryName.contains(nameLower)) {
            found = true;
            availableQty += entry.value;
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
}
