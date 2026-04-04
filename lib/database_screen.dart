import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class DatabaseScreen extends StatefulWidget {
  const DatabaseScreen({super.key});

  @override
  State<DatabaseScreen> createState() => _DatabaseScreenState();
}

class _DatabaseScreenState extends State<DatabaseScreen> {
  List<dynamic> _recipes = [];
  bool _isLoading = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchRecipes();
  }

  Future<void> _fetchRecipes() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // Choose the right localhost depending on platform
      String baseUrl;
      if (kIsWeb) {
        baseUrl = 'http://localhost:3000';
      } else if (Platform.isAndroid) {
        baseUrl = 'http://10.0.2.2:3000';
      } else {
        baseUrl = 'http://localhost:3000';
      }

      final response = await http.get(Uri.parse('$baseUrl/api/recipes'));

      if (response.statusCode == 200) {
        setState(() {
          _recipes = jsonDecode(response.body);
        });
      } else {
        setState(() {
          _errorMessage = 'Failed to load recipes: ${response.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error fetching recipes: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Database Integration Demo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchRecipes,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text(
                      _errorMessage,
                      style: const TextStyle(color: Colors.red),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : _recipes.isEmpty
                  ? const Center(child: Text('No recipes found in the database.'))
                  : ListView.builder(
                      itemCount: _recipes.length,
                      itemBuilder: (context, index) {
                        final recipe = _recipes[index];
                        final category = recipe['category'] != null
                            ? recipe['category']['name']
                            : 'Uncategorized';
                        final author = recipe['author'] != null
                            ? recipe['author']['name']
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
                            leading: const CircleAvatar(
                              child: Icon(Icons.restaurant),
                            ),
                            title: Text(recipe['title'] ?? 'No Title'),
                            subtitle: Text('Category: $category • Prep: $prepTime\nRating: $ratingText\nBy: $author'),
                            isThreeLine: true,
                          ),
                        );
                      },
                    ),
    );
  }
}
