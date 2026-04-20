import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';

class IntelligentRecipeFinderScreen extends StatefulWidget {
  const IntelligentRecipeFinderScreen({super.key});

  @override
  State<IntelligentRecipeFinderScreen> createState() => _IntelligentRecipeFinderScreenState();
}

class _IntelligentRecipeFinderScreenState extends State<IntelligentRecipeFinderScreen> {
  final _firestoreService = FirestoreService();
  final _authService = AuthService();
  List<Map<String, dynamic>> _suggestions = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    final userId = _authService.currentUser?.uid;
    if (userId == null) {
      setState(() {
        _isLoading = false;
        _error = 'Please sign in to get suggestions';
      });
      return;
    }

    try {
      final suggestions = await _firestoreService.getSuggestedRecipes(userId);
      setState(() {
        _suggestions = suggestions;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = 'Error loading suggestions: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Intelligent Recipe Finder'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(child: Text(_error!));
    }

    if (_suggestions.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'No recipes found matching your pantry.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
              SizedBox(height: 8),
              Text(
                'Try adding more ingredients to "My Foods" or populate the database.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      itemCount: _suggestions.length,
      padding: const EdgeInsets.all(12),
      itemBuilder: (context, index) {
        final recipe = _suggestions[index];
        final matchCount = recipe['matchingCount'] as int;
        final totalCount = (recipe['ingredients'] as List).length;
        final matchingIngredients = List<Map<String, String>>.from(
          (recipe['matchingIngredients'] as List).map(
            (e) => Map<String, String>.from(e),
          ),
        );
        final missingIngredients = List<Map<String, String>>.from(
          (recipe['missingIngredients'] as List).map(
            (e) => Map<String, String>.from(e),
          ),
        );

        return Card(
          elevation: 4,
          margin: const EdgeInsets.symmetric(vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        recipe['title'] ?? 'No Title',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$matchCount/$totalCount ingredients',
                        style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Category: ${recipe['category'] ?? 'General'} • Prep: ${recipe['prepTime'] ?? 'N/A'} mins',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
                const Divider(height: 24),
                const Text(
                  'Matching Ingredients:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                ...matchingIngredients.map((ing) {
                  final name = ing['name'] ?? '';
                  final category = ing['category'] ?? 'General';
                  final qty = ing['quantity'] ?? '';
                  final unit = ing['unit'] ?? '';
                  final args = ing['args'] ?? '';

                  return Theme(
                    data: Theme.of(context).copyWith(
                      dividerColor: Colors.transparent,
                    ),
                    child: ExpansionTile(
                      leading: const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 20,
                      ),
                      title: Text(name, style: const TextStyle(fontSize: 14)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (qty.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.green.shade200),
                              ),
                              child: Text(
                                qty,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              ),
                            ),
                          const SizedBox(width: 4),
                          const Icon(Icons.expand_more, size: 20),
                        ],
                      ),
                      dense: true,
                      childrenPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Category: $category',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              if (unit.isNotEmpty)
                                Text(
                                  'Unit: $unit',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                              const SizedBox(height: 2),
                              Text(
                                'Quantity: $qty',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              if (args.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  'Notes: $args',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade700,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                if (missingIngredients.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Missing Ingredients:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 4),
                  ...missingIngredients.map((ing) {
                    final name = ing['name'] ?? '';
                    final category = ing['category'] ?? 'General';
                    final qty = ing['quantity'] ?? '';
                    final unit = ing['unit'] ?? '';
                    final args = ing['args'] ?? '';

                    return Theme(
                      data: Theme.of(context).copyWith(
                        dividerColor: Colors.transparent,
                      ),
                      child: ExpansionTile(
                        leading: const Icon(
                          Icons.cancel,
                          color: Colors.red,
                          size: 20,
                        ),
                        title: Text(
                          name,
                          style: const TextStyle(fontSize: 14, color: Colors.red),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (qty.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.red.shade200),
                                ),
                                child: Text(
                                  qty,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.red,
                                  ),
                                ),
                              ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.expand_more,
                              size: 20,
                              color: Colors.red,
                            ),
                          ],
                        ),
                        dense: true,
                        childrenPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Category: $category',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.red.shade700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                if (unit.isNotEmpty)
                                  Text(
                                    'Unit: $unit',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.red.shade700,
                                    ),
                                  ),
                                const SizedBox(height: 2),
                                Text(
                                  'Quantity: $qty',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.red.shade700,
                                  ),
                                ),
                                if (args.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Notes: $args',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.red.shade700,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
