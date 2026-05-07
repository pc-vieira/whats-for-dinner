import 'package:flutter/material.dart';

class RecipeDetailScreen extends StatelessWidget {
  final Map<String, dynamic> recipe;

  const RecipeDetailScreen({super.key, required this.recipe});

  @override
  Widget build(BuildContext context) {
    final title = recipe['title'] ?? 'Recipe Detail';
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
    final lowQuantityIngredients = List<Map<String, String>>.from(
      (recipe['lowQuantityIngredients'] as List? ?? []).map(
        (e) => Map<String, String>.from(e),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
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
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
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
                const Icon(
                  Icons.local_fire_department,
                  color: Colors.grey,
                  size: 16,
                ),
                const SizedBox(width: 4),
                const Text('Easy', style: TextStyle(color: Colors.grey)),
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
            ...matchingIngredients.map(
              (ing) => _buildIngredientTile(
                context: context,
                name: ing['name'] ?? '',
                quantity: ing['quantity'] ?? '',
                unit: ing['unit'] ?? '',
                status: 'Available',
                isMissing: false,
                availableQuantity: ing['availableQty'],
              ),
            ),

            // Low Quantity Ingredients
            ...lowQuantityIngredients.map(
              (ing) => _buildIngredientTile(
                context: context,
                name: ing['name'] ?? '',
                quantity: ing['quantity'] ?? '',
                unit: ing['unit'] ?? '',
                status: 'Low Quantity',
                isMissing: false,
                availableQuantity: ing['availableQty'],
              ),
            ),

            // Missing Ingredients
            ...missingIngredients.map(
              (ing) => _buildIngredientTile(
                context: context,
                name: ing['name'] ?? '',
                quantity: ing['quantity'] ?? '',
                unit: ing['unit'] ?? '',
                status: 'Missing',
                isMissing: true,
                availableQuantity: ing['availableQty'],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIngredientTile({
    required BuildContext context,
    required String name,
    required String quantity,
    required String unit,
    required String status,
    required bool isMissing,
    String? availableQuantity,
  }) {
    Color color;
    if (isMissing) {
      color = Theme.of(context).colorScheme.error;
    } else if (status == 'Low Quantity') {
      color = Theme.of(context).colorScheme.tertiary;
    } else {
      color = Theme.of(context).colorScheme.secondary;
    }

    String displayQuantity = quantity;
    final qtyNum = double.tryParse(quantity);
    if (qtyNum != null) {
      displayQuantity = qtyNum == qtyNum.toInt()
          ? qtyNum.toInt().toString()
          : qtyNum.toString();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isMissing
                ? Icons.cancel_outlined
                : (status == 'Low Quantity'
                      ? Icons.warning_amber_rounded
                      : Icons.check_circle_outline),
            color: color,
            size: 24,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
                if (quantity.isNotEmpty ||
                    unit.isNotEmpty ||
                    availableQuantity != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      availableQuantity != null && quantity.isNotEmpty
                          ? '$availableQuantity / $displayQuantity${unit.isNotEmpty ? ' ' : ''}$unit'
                          : (availableQuantity != null
                                ? '$availableQuantity${unit.isNotEmpty ? ' ' : ''}$unit'
                                : '$displayQuantity${unit.isNotEmpty ? ' ' : ''}$unit'),
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 14,
                        fontWeight: availableQuantity != null
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Text(
            status,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
