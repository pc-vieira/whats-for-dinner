import 'dart:math';

class RecipeData {
  static final List<Map<String, dynamic>>
  sampleRecipes = <Map<String, dynamic>>[
    <String, dynamic>{
      'title': 'Beef Pho',
      'category': 'Beef',
      'author': 'Global Chef',
      'prepTime': 45,
      'reviews': <dynamic>[],
      'averageRating': 0.0,
      'ingredients': <String>[
        'Beef Stock',
        'Onion',
        'Ginger',
        'Sirloin steak',
        'Rice Noodles',
        'Spring Onions',
      ],
      'imageUrl':
          'https://images.unsplash.com/photo-1582878826629-29b7ad1cb438?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80',
      'description':
          'Tip the beef stock along with 500ml of water into a large saucepan. Sit the onion and ginger in a frying pan over a high heat and char on all sides...',
      'calories': 420,
      'protein': 30,
      'carbs': 45,
      'fat': 12,
    },
    <String, dynamic>{
      'title': 'Beef Mandi',
      'category': 'Beef',
      'author': 'Global Chef',
      'prepTime': 120,
      'reviews': <dynamic>[],
      'averageRating': 0.0,
      'ingredients': <String>[
        'Basmati Rice',
        'Beef Stock',
        'Onion',
        'Garlic',
        'Green Chilli',
        'Tomato',
      ],
      'imageUrl':
          'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80',
      'description':
          'Wash the beef and cut into large pieces. Season lightly with salt and turmeric. Heat ghee/oil in a large pot. Add sliced onions and sauté until light golden...',
      'calories': 580,
      'protein': 35,
      'carbs': 65,
      'fat': 18,
    },
    <String, dynamic>{
      'title': 'Beef Asado',
      'category': 'Beef',
      'author': 'Chef Juan',
      'prepTime': 60,
      'reviews': <dynamic>[],
      'averageRating': 0.0,
      'ingredients': <String>[
        'Beef',
        'Tomato Puree',
        'Water',
        'Soy Sauce',
        'Onion',
        'Garlic',
      ],
      'imageUrl':
          'https://images.unsplash.com/photo-1600891964092-4316c288032e?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80',
      'description':
          'Combine beef, crushed peppercorn, soy sauce, vinegar, dried bay leaves, lemon, and tomato sauce. Mix well. Marinate beef for at least 30 minutes...',
      'calories': 490,
      'protein': 38,
      'carbs': 25,
      'fat': 28,
    },
    <String, dynamic>{
      'title': 'Beef Lo Mein',
      'category': 'Beef',
      'author': 'Asian Kitchen',
      'prepTime': 30,
      'reviews': <dynamic>[],
      'averageRating': 0.0,
      'ingredients': <String>[
        'Beef',
        'Sesame Seed Oil',
        'Egg',
        'Noodles',
        'Onion',
        'Garlic',
      ],
      'imageUrl':
          'https://images.unsplash.com/photo-1585032226651-759b368d7246?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80',
      'description':
          'In a bowl, add the beef, salt, 1 pinch white pepper, 1 Teaspoon sesame seed oil, 1/2 egg, corn starch, 1 Tablespoon of oil and mix together...',
      'calories': 510,
      'protein': 28,
      'carbs': 55,
      'fat': 20,
    },
    <String, dynamic>{
      'title': 'Beef Rendang',
      'category': 'Beef',
      'author': 'Indo Chef',
      'prepTime': 90,
      'reviews': <dynamic>[],
      'averageRating': 0.0,
      'ingredients': <String>[
        'Beef',
        'Coconut Cream',
        'Water',
        'Tamarind Paste',
        'Lime',
        'Sugar',
      ],
      'imageUrl':
          'https://images.unsplash.com/photo-1540189549336-e6e99c3679fe?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80',
      'description':
          'Chop the spice paste ingredients and then blend it in a food processor until fine. Heat the oil in a stew pot, add the spice paste, cinnamon, cloves, star anise, and cardamom...',
      'calories': 550,
      'protein': 32,
      'carbs': 15,
      'fat': 40,
    },
    <String, dynamic>{
      'title': 'Grilled Salmon Bowl',
      'category': 'Fish',
      'author': 'Healthy Kitchen',
      'prepTime': 35,
      'reviews': <dynamic>[],
      'averageRating': 0.0,
      'ingredients': <String>[
        'Salmon Fillet',
        'Quinoa',
        'Spinach',
        'Avocado',
        'Cherry Tomatoes',
        'Lemon',
      ],
      'imageUrl':
          'https://images.unsplash.com/photo-1467003909585-2f8a72700288?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80',
      'description':
          'A nutrient-dense bowl featuring wild-caught salmon, quinoa, and fresh greens. Grill the salmon fillet until golden, serve over fluffy quinoa with spinach, avocado, and cherry tomatoes...',
      'calories': 540,
      'protein': 42,
      'carbs': 38,
      'fat': 22,
    },
  ];

  static List<Map<String, dynamic>> getRecipes() {
    final Random random = Random();
    return sampleRecipes.map((Map<String, dynamic> r) {
      final Map<String, dynamic> recipe = Map<String, dynamic>.from(r);
      recipe['prepTime'] = 20 + random.nextInt(100);
      return recipe;
    }).toList();
  }
}
