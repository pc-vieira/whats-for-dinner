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
