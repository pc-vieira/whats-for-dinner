import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';

class DatabaseScreen extends StatelessWidget {
  const DatabaseScreen({super.key});

  static const Map<String, List<String>> _allergenKeywords = {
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

  @override
  Widget build(BuildContext context) {
    final userId = AuthService().currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recipes'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: StreamBuilder<List<String>>(
        stream: userId != null
            ? FirestoreService().getUserAllergiesStream(userId)
            : Stream.value([]),
        builder: (context, allergiesSnapshot) {
          if (allergiesSnapshot.hasError) {
            return Center(
              child: Text(
                'Error loading preferences: ${allergiesSnapshot.error}',
              ),
            );
            return Center(
              child: Text(
                'Error loading preferences: ${allergiesSnapshot.error}',
              ),
            );
          }

          if (allergiesSnapshot.connectionState == ConnectionState.waiting &&
              userId != null) {
          if (allergiesSnapshot.connectionState == ConnectionState.waiting &&
              userId != null) {
            return const Center(child: CircularProgressIndicator());
          }

          final userAllergies = allergiesSnapshot.data ?? [];

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('recipes')
                .orderBy('title')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }

              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final allRecipes = snapshot.data?.docs ?? [];

              // Filter out recipes based on user allergies
              final safeRecipes = allRecipes.where((doc) {
                final recipe = doc.data() as Map<String, dynamic>;
                final ingredientsList =
                    recipe['ingredients'] as List<dynamic>? ?? [];

                final ingredientsList =
                    recipe['ingredients'] as List<dynamic>? ?? [];

                // Extract ingredient strings and convert to lowercase for searching
                final ingredients = ingredientsList
                    .map((e) => e is Map ? e.values.join(' ') : e.toString())
                    .map((s) => s.toLowerCase())
                    .toList();

                for (final allergy in userAllergies) {
                  final keywords =
                      FirestoreService.allergenKeywords[allergy] ?? [];
                  for (final keyword in keywords) {
                    if (ingredients.any(
                      (ing) => ing.contains(keyword.toLowerCase()),
                    )) {
                    if (ingredients.any(
                      (ing) => ing.contains(keyword.toLowerCase()),
                    )) {
                      return false; // Found an allergen
                    }
                  }
                }
                return true; // Safe
              }).toList();

              if (safeRecipes.isEmpty) {
                return const Center(
                  child: Text('No safe recipes found for your allergies.'),
                );
              }

              return ListView.builder(
                itemCount: safeRecipes.length,
                itemBuilder: (context, index) {
                  final doc = safeRecipes[index];
                  final recipe = doc.data() as Map<String, dynamic>;
                  final category = recipe['category'] != null
                      ? recipe['category']['name'] ?? recipe['category']
                      : 'Uncategorized';
                  final author = recipe['author'] != null
                      ? recipe['author']['name'] ?? recipe['author']
                      : 'Unknown User';
                  final prepTime = recipe['prepTime'] != null
                      ? '${recipe['prepTime']} mins'
                      : 'N/A';

                  final reviews = recipe['reviews'] as List<dynamic>? ?? [];
                  final avg = recipe['averageRating'] as num? ?? 0.0;

                  String ratingText = reviews.isNotEmpty
                      ? '${avg.toDouble().toStringAsFixed(1)} ★ (${reviews.length})'
                      : 'No ratings';

                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.restaurant),
                      ),
                      leading: const CircleAvatar(
                        child: Icon(Icons.restaurant),
                      ),
                      title: Text(recipe['title'] ?? 'No Title'),
                      subtitle: Text(
                        'Category: $category • Prep: $prepTime\nRating: $ratingText\nBy: $author',
                      ),
                      isThreeLine: true,
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
