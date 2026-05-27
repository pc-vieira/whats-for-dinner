class RecipeEngine {
  static const Map<String, List<String>> allergenKeywords =
      <String, List<String>>{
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
        'Fish': <String>[
          'fish',
          'salmon',
          'tuna',
          'cod',
          'tilapia',
          'halibut',
          'trout',
        ],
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

  /// Converts a quantity to a base unit (g or ml) for comparison/calculation.
  /// If the unit is unrecognized, it returns the original quantity.
  static double convertToBaseUnit(double quantity, String unit) {
    final String u = unit.toLowerCase().trim();
    if (u == 'kg' || u == 'kilogram' || u == 'kilograms') {
      return quantity * 1000.0;
    }
    if (u == 'l' ||
        u == 'liter' ||
        u == 'liters' ||
        u == 'litre' ||
        u == 'litres') {
      return quantity * 1000.0;
    }
    return quantity;
  }

  /// Converts a quantity from a base unit back to a specific target unit.
  static double convertFromBaseUnit(double quantity, String targetUnit) {
    final String u = targetUnit.toLowerCase().trim();
    if (u == 'kg' || u == 'kilogram' || u == 'kilograms') {
      return quantity / 1000.0;
    }
    if (u == 'l' ||
        u == 'liter' ||
        u == 'liters' ||
        u == 'litre' ||
        u == 'litres') {
      return quantity / 1000.0;
    }
    return quantity;
  }

  /// Parses an ingredient from various formats (String, Map, JSON-like String)
  static Map<String, String> parseIngredient(dynamic value) {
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
        final RegExpMatch? match = RegExp(
          key + r':\s*([^,}]+)',
        ).firstMatch(str);
        if (match != null) {
          final String val = match.group(1)?.trim() ?? '';
          if (val != 'null' && val.isNotEmpty) return val;
        }
        final RegExpMatch? matchJson = RegExp(
          '"$key"\\s*:\\s*("([^"]+)"|([0-9.]+))',
        ).firstMatch(str);
        if (matchJson != null) {
          final String val =
              (matchJson.group(2) ?? matchJson.group(3))?.trim() ?? '';
          if (val != 'null' && val.isNotEmpty) return val;
        }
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
          final String cat = extractMapVal(strVal, <String>[
            'category',
            'type',
          ]);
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

  /// Analyzes a single recipe against pantry items and user allergies.
  static Map<String, dynamic> analyzeRecipe({
    required Map<String, dynamic> recipe,
    required Map<String, double> pantryQuantities,
    required Set<String> expiringPantryNames,
    required List<String> userAllergies,
  }) {
    final Map<String, dynamic> data = Map<String, dynamic>.from(recipe);
    final dynamic rawIngredients = data['ingredients'];
    final List<Map<String, String>> ingredients = <Map<String, String>>[];

    if (rawIngredients is List) {
      for (final dynamic item in rawIngredients) {
        final Map<String, String> parsed = parseIngredient(item);
        if ((parsed['name'] ?? '').isNotEmpty) {
          ingredients.add(parsed);
        }
      }
    }

    if (ingredients.isEmpty) {
      data['matchingCount'] = 0;
      data['lowQuantityCount'] = 0;
      data['expiringMatchCount'] = 0;
      data['matchingIngredients'] = <Map<String, String>>[];
      data['lowQuantityIngredients'] = <Map<String, String>>[];
      data['missingIngredients'] = <Map<String, String>>[];
      data['ingredients'] = <Map<String, String>>[];
      data['isUnsafe'] = false;
      return data;
    }

    // --- Allergy Filtering ---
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

    data['isUnsafe'] = isUnsafe;

    // --- Ingredient Matching ---
    final List<Map<String, String>> matchingIngredients =
        <Map<String, String>>[];
    final List<Map<String, String>> lowQuantityIngredients =
        <Map<String, String>>[];
    final List<Map<String, String>> missingIngredients =
        <Map<String, String>>[];
    int expiringMatchCount = 0;

    for (final Map<String, String> ingredient in ingredients) {
      final String name = ingredient['name'] ?? '';
      final String nameLower = name.toLowerCase().trim();
      final double requiredQty =
          double.tryParse(ingredient['quantity'] ?? '') ?? 0.0;
      final String unit = ingredient['unit'] ?? '';

      final double requiredQtyBase = convertToBaseUnit(requiredQty, unit);

      bool found = false;
      double availableQtyBase = 0.0;

      for (final MapEntry<String, double> entry in pantryQuantities.entries) {
        final String pantryName = entry.key;
        if (nameLower.contains(pantryName) || pantryName.contains(nameLower)) {
          found = true;
          availableQtyBase += entry.value;
          if (expiringPantryNames.contains(pantryName)) {
            expiringMatchCount++;
          }
        }
      }

      if (found) {
        final double displayAvailableQty = convertFromBaseUnit(
          availableQtyBase,
          unit,
        );
        final String displayAvailable =
            displayAvailableQty == displayAvailableQty.toInt()
            ? displayAvailableQty.toInt().toString()
            : displayAvailableQty.toString();
        ingredient['availableQty'] = displayAvailable;

        if (requiredQtyBase > 0 && availableQtyBase < requiredQtyBase) {
          lowQuantityIngredients.add(ingredient);
        } else {
          matchingIngredients.add(ingredient);
        }
      } else {
        ingredient['availableQty'] = '0';
        missingIngredients.add(ingredient);
      }
    }

    data['matchingCount'] = matchingIngredients.length;
    data['lowQuantityCount'] = lowQuantityIngredients.length;
    data['expiringMatchCount'] = expiringMatchCount;
    data['matchingIngredients'] = matchingIngredients;
    data['lowQuantityIngredients'] = lowQuantityIngredients;
    data['missingIngredients'] = missingIngredients;
    data['ingredients'] = ingredients;

    return data;
  }

  /// Filters and ranks recipes based on available ingredients, allergies, and expirations.
  static List<Map<String, dynamic>> suggestRecipes({
    required List<Map<String, dynamic>> recipes,
    required List<Map<String, dynamic>> pantryItems,
    required List<String> userAllergies,
  }) {
    final Map<String, double> pantryQuantities = <String, double>{};
    final Set<String> expiringPantryNames = <String>{};
    final DateTime now = DateTime.now();

    // 1. Process Pantry
    for (final Map<String, dynamic> data in pantryItems) {
      final Map<String, String> parsed = parseIngredient(data);
      final String name = (parsed['name'] ?? '').toLowerCase().trim();

      if (name.isNotEmpty) {
        // Check expiration
        final dynamic expRaw = data['expirationDate'];
        DateTime? expirationDate;
        if (expRaw is DateTime) {
          expirationDate = expRaw;
        } else if (expRaw is String) {
          expirationDate = DateTime.tryParse(expRaw);
        }

        if (expirationDate != null) {
          final DateTime expDateOnly = DateTime(
            expirationDate.year,
            expirationDate.month,
            expirationDate.day,
          );
          final DateTime todayDateOnly = DateTime(now.year, now.month, now.day);
          if (expDateOnly.isBefore(todayDateOnly)) {
            continue; // Skip expired pantry item
          }
          final int days = expDateOnly.difference(todayDateOnly).inDays;
          if (days >= 0 && days <= 3) {
            expiringPantryNames.add(name);
          }
        }

        final double qty = double.tryParse(parsed['quantity'] ?? '0') ?? 1.0;
        final String unit = parsed['unit'] ?? '';
        final double qtyBase = convertToBaseUnit(qty, unit);
        pantryQuantities[name] = (pantryQuantities[name] ?? 0) + qtyBase;
      }
    }

    final List<Map<String, dynamic>> results = <Map<String, dynamic>>[];

    // 2. Filter and Match Recipes
    for (final Map<String, dynamic> recipe in recipes) {
      final Map<String, dynamic> analyzed = analyzeRecipe(
        recipe: recipe,
        pantryQuantities: pantryQuantities,
        expiringPantryNames: expiringPantryNames,
        userAllergies: userAllergies,
      );

      if (analyzed['isUnsafe'] == true) continue;

      results.add(analyzed);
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
}
