import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'logic/recipe_engine.dart';
import 'screens/recipe_detail_screen.dart';
import 'services/app_localizations.dart';
import 'utils/localized_content.dart';

class DatabaseScreen extends StatelessWidget {
  const DatabaseScreen({super.key, this.firestoreService, this.authService});

  final FirestoreService? firestoreService;
  final AuthServiceInterface? authService;

  @override
  Widget build(BuildContext context) {
    final AuthServiceInterface auth = authService ?? AuthService();
    final FirestoreService firestore = firestoreService ?? FirestoreService();
    final String? userId = auth.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('recipes'))),
      body: StreamBuilder<List<String>>(
        stream: userId != null
            ? firestore.getUserAllergiesStream(userId)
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
            stream: firestore.recipesStream(),
            builder:
                (
                  BuildContext context,
                  AsyncSnapshot<QuerySnapshot<Object?>> snapshot,
                ) {
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final List<QueryDocumentSnapshot<Object?>> allRecipes =
                      snapshot.data?.docs ?? <QueryDocumentSnapshot<Object?>>[];

                  // Filter out recipes based on user allergies
                  final List<QueryDocumentSnapshot<Object?>>
                  safeRecipes = allRecipes.where((
                    QueryDocumentSnapshot<Object?> doc,
                  ) {
                    final Map<String, dynamic> recipe =
                        doc.data() as Map<String, dynamic>;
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
                          RecipeEngine.allergenKeywords[allergy] ?? <String>[];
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
                    return Center(child: Text(context.tr('noSafeRecipes')));
                  }

                  return ListView.builder(
                    itemCount: safeRecipes.length,
                    itemBuilder: (BuildContext context, int index) {
                      final QueryDocumentSnapshot<Object?> doc =
                          safeRecipes[index];
                      final Map<String, dynamic> recipe =
                          Map<String, dynamic>.from(
                            doc.data() as Map<String, dynamic>,
                          );
                      recipe['id'] = doc.id;
                      final dynamic category = recipe['category'] != null
                          ? LocalizedContent.rawName(
                              context,
                              (recipe['category'] is Map
                                      ? (recipe['category']['name'] ??
                                            recipe['category'])
                                      : recipe['category'])
                                  .toString(),
                            )
                          : context.tr('uncategorized');
                      final dynamic author = recipe['author'] != null
                          ? recipe['author'] is Map
                                ? recipe['author']['name'] ?? recipe['author']
                                : recipe['author']
                          : context.tr('unknownUser');
                      final String prepTime = recipe['prepTime'] != null
                          ? '${recipe['prepTime']} mins'
                          : context.tr('na');

                      final List<dynamic> reviews =
                          recipe['reviews'] as List<dynamic>? ?? <dynamic>[];
                      final num avg = recipe['averageRating'] as num? ?? 0.0;

                      final String ratingText = reviews.isNotEmpty
                          ? '${avg.toDouble().toStringAsFixed(1)} ★ (${reviews.length})'
                          : context.tr('noRatings');

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: InkWell(
                          onTap: () {
                            Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (BuildContext context) =>
                                    RecipeDetailScreen(recipe: recipe),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.restaurant),
                            ),
                            title: Text(
                              LocalizedContent.text(
                                context,
                                recipe,
                                'title',
                                fallback: context.tr('unknownRecipe'),
                              ),
                            ),
                            subtitle: Text(
                              '${context.tr('category')} $category • Prep: $prepTime\nRating: $ratingText\nBy: $author',
                            ),
                            isThreeLine: true,
                          ),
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
