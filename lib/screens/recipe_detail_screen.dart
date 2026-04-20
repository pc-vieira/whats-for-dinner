import 'package:flutter/material.dart';

class RecipeDetailScreen extends StatelessWidget {
  final Map<String, dynamic> recipe;

  const RecipeDetailScreen({super.key, required this.recipe});

  @override
  Widget build(BuildContext context) {
    final title = recipe['title'] ?? 'Recipe Detail';
    final matchingCount = recipe['matchingCount'] as int? ?? 0;
    
    final matchingIngredients = List<Map<String, String>>.from(
      (recipe['matchingIngredients'] as List? ?? []).map(
        (e) => Map<String, String>.from(e),
      ),
    );
    final missingIngredients = List<Map<String, String>>.from(
      (recipe['missingIngredients'] as List? ?? []).map(
        (e) => Map<String, String>.from(e),
      ),
    );

    final totalCount = matchingIngredients.length + missingIngredients.length;
    final missingCount = missingIngredients.length;

    return Scaffold(
      backgroundColor: const Color(0xFF1A1A1A), // Dark mockup background
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recipe Tools',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade400,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Text(
              'Ingredient Check',
              style: TextStyle(
                fontSize: 22,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.assignment, color: Colors.grey),
            onPressed: () {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Recipe Image Placeholder
            Container(
              height: 200,
              decoration: BoxDecoration(
                color: Colors.grey.shade800,
                borderRadius: BorderRadius.circular(16),
                image: const DecorationImage(
                  image: NetworkImage(
                    'https://images.unsplash.com/photo-1621303864082-959c99ec76f1?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80',
                  ), // Placeholder image similar to mockup
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // Time & Difficulty
            Row(
              children: [
                const Icon(Icons.access_time, color: Colors.grey, size: 16),
                const SizedBox(width: 4),
                Text(
                  '${recipe['prepTime'] ?? 30} min',
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(width: 16),
                const Icon(Icons.local_fire_department, color: Colors.grey, size: 16),
                const SizedBox(width: 4),
                const Text(
                  'Easy',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
            const SizedBox(height: 8),
            
            // Recipe Title
            Text(
              title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Inventory comparison completed.',
              style: TextStyle(color: Colors.grey.shade400, fontSize: 14),
            ),
            const SizedBox(height: 24),

            // Inventory Analysis Box
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF22262B),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.blue, size: 18),
                      const SizedBox(width: 8),
                      const Text(
                        'INVENTORY ANALYSIS',
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.4),
                      children: [
                        const TextSpan(text: 'You already have '),
                        TextSpan(
                          text: '$matchingCount of $totalCount ingredients',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const TextSpan(text: '. We found '),
                        TextSpan(
                          text: '$missingCount items',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const TextSpan(text: ' you need to buy.'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1E1E1E),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: () {},
                      icon: const Icon(Icons.shopping_basket_outlined, size: 18),
                      label: const Text('Add Missing to List'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Ingredient Breakdown Text
            const Text(
              'Ingredient Breakdown',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),

            // Matching Ingredients
            ...matchingIngredients.map((ing) => _buildIngredientTile(
                  name: ing['name'] ?? '',
                  status: 'In Pantry',
                  isMissing: false,
                )),

            // Missing Ingredients
            ...missingIngredients.map((ing) => _buildIngredientTile(
                  name: ing['name'] ?? '',
                  status: 'Low Quantity',
                  isMissing: true,
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildIngredientTile({required String name, required String status, required bool isMissing}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF222222),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isMissing ? Icons.warning_amber_rounded : Icons.check_circle_outline,
            color: isMissing ? Colors.orange : Colors.greenAccent,
            size: 24,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
            ),
          ),
          Text(
            status,
            style: TextStyle(
              color: isMissing ? Colors.orange : Colors.greenAccent,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
