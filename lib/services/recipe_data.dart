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
