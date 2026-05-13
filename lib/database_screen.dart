import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';

class DatabaseScreen extends StatelessWidget {
  const DatabaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final String? userId = AuthService().currentUser?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Recipes')),
      body: StreamBuilder<List<String>>(
        stream: userId != null
            ? FirestoreService().getUserAllergiesStream(userId)
            : Stream<List<String>>.value(<String>[]),
        builder: (BuildContext context, AsyncSnapshot<List<String>> allergiesSnapshot) {
          if (allergiesSnapshot.hasError) {
            return Center(
              child: Text(
                'Error loading preferences: ${allergiesSnapshot.error}',
              ),
            );
          }

          if (allergiesSnapshot.connectionState == ConnectionState.waiting &&
              userId != null) {
            return const Center(child: CircularProgressIndicator());
          }

          final List<String> userAllergies =
              allergiesSnapshot.data ?? <String>[];

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('recipes')
                .orderBy('title')
                .snapshots(),
            builder:
                (
                  BuildContext context,
                  AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
                ) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final List<QueryDocumentSnapshot<Map<String, dynamic>>>
                  allRecipes =
                      snapshot.data?.docs ??
                      <QueryDocumentSnapshot<Map<String, dynamic>>>[];

                  // Filter out recipes based on user allergies
                  final List<QueryDocumentSnapshot<Map<String, dynamic>>>
                  safeRecipes = allRecipes.where((
                    QueryDocumentSnapshot<Map<String, dynamic>> doc,
                  ) {
                    final Map<String, dynamic> recipe = doc.data();
                    final List<dynamic> ingredientsList =
                        recipe['ingredients'] as List<dynamic>? ?? <dynamic>[];

                    // Extract ingredient strings and convert to lowercase for searching
                    final List<String> ingredients = ingredientsList
                        .map(
                          (dynamic e) =>
                              e is Map ? e.values.join(' ') : e.toString(),
                        )
                        .map((String s) => s.toLowerCase())
                        .toList();

                    for (final String allergy in userAllergies) {
                      final List<String> keywords =
                          FirestoreService.allergenKeywords[allergy] ??
                          <String>[];
                      for (final String keyword in keywords) {
                        if (ingredients.any(
                          (String ing) => ing.contains(keyword.toLowerCase()),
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
                    itemBuilder: (BuildContext context, int index) {
                      final QueryDocumentSnapshot<Map<String, dynamic>> doc =
                          safeRecipes[index];
                      final Map<String, dynamic> recipe = doc.data();
                      final dynamic category = recipe['category'] != null
                          ? recipe['category']['name'] ?? recipe['category']
                          : 'Uncategorized';
                      final dynamic author = recipe['author'] != null
                          ? recipe['author']['name'] ?? recipe['author']
                          : 'Unknown User';
                      final String prepTime = recipe['prepTime'] != null
                          ? '${recipe['prepTime']} mins'
                          : 'N/A';

                      final List<dynamic> reviews =
                          recipe['reviews'] as List<dynamic>? ?? <dynamic>[];
                      final num avg = recipe['averageRating'] as num? ?? 0.0;

                      final String ratingText = reviews.isNotEmpty
                          ? '${avg.toDouble().toStringAsFixed(1)} ★ (${reviews.length})'
                          : 'No ratings';

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: ListTile(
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
