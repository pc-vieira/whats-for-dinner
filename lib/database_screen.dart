import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class DatabaseScreen extends StatelessWidget {
  const DatabaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recipes'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: StreamBuilder<QuerySnapshot>(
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

          final recipes = snapshot.data?.docs ?? [];

          if (recipes.isEmpty) {
            return const Center(
              child: Text('No recipes found in the database.'),
            );
          }

          return ListView.builder(
            itemCount: recipes.length,
            itemBuilder: (context, index) {
              final recipe = recipes[index].data() as Map<String, dynamic>;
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
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.restaurant)),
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
      ),
    );
  }
}
