import 'package:flutter/material.dart';
import '../services/ingredient_scaler.dart';

class RecipeDetailScreen extends StatefulWidget {
  final Map<String, dynamic> recipe;
  final int numGuests;

  const RecipeDetailScreen({
    super.key,
    required this.recipe,
    this.numGuests = 1,
  });

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  late int _numGuests;

  @override
  void initState() {
    super.initState();
    _numGuests = widget.numGuests;
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final title = recipe['title'] ?? 'Recipe Detail';
    final matchingIngredients = List<Map<String, dynamic>>.from(
      (recipe['matchingIngredients'] as List? ?? []).map(
        (e) => Map<String, dynamic>.from(e),
      ),
    );
    final missingIngredients = List<Map<String, dynamic>>.from(
      (recipe['missingIngredients'] as List? ?? []).map(
        (e) => Map<String, dynamic>.from(e),
      ),
    );
    final allIngredients = [...matchingIngredients, ...missingIngredients];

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

            // Guest Selector
            _buildGuestSelector(),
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

            // All Ingredients with dynamic status
            ...allIngredients.map((ing) {
              final name = ing['name'] ?? '';
              final originalQuantity = ing['quantity'] ?? '';
              final unit = ing['unit'] ?? '';
              final availableQuantityStr = ing['availableQuantity'];

              // Calculate needed quantity for current guests
              final scaledQuantityStr = IngredientScaler.scaleQuantity(
                originalQuantity,
                _numGuests,
              );

              final needed = double.tryParse(scaledQuantityStr) ?? 0.0;
              final available =
                  double.tryParse(availableQuantityStr ?? '0') ?? 0.0;

              // It's missing if it wasn't found in pantry OR if we need more than we have
              // (Note: if needed is 0 because it's non-numeric, we rely on whether it was found)
              bool isLow = false;
              if (availableQuantityStr == null) {
                isLow = true;
              } else if (needed > 0 && needed > available) {
                isLow = true;
              }

              return _buildIngredientTile(
                context: context,
                name: name,
                quantity: originalQuantity,
                unit: unit,
                status: isLow ? 'Low Quantity' : 'In Pantry',
                isMissing: isLow,
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildGuestSelector() {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withAlpha(100),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withAlpha(10)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.people_outline, color: colorScheme.primary),
              const SizedBox(width: 12),
              const Text(
                'Guests',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
            ],
          ),
          Row(
            children: [
              _buildRoundButton(
                icon: Icons.remove,
                onPressed: _numGuests > 1
                    ? () => setState(() => _numGuests--)
                    : null,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  '$_numGuests',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              _buildRoundButton(
                icon: Icons.add,
                onPressed: () => setState(() => _numGuests++),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoundButton({required IconData icon, VoidCallback? onPressed}) {
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: onPressed != null
                  ? colorScheme.primary.withAlpha(100)
                  : Colors.grey.withAlpha(50),
            ),
          ),
          child: Icon(
            icon,
            size: 20,
            color: onPressed != null ? colorScheme.primary : Colors.grey,
          ),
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
  }) {
    final color = isMissing
        ? Theme.of(context).colorScheme.tertiary
        : Theme.of(context).colorScheme.secondary;

    final displayQuantity = IngredientScaler.scaleQuantity(
      quantity,
      _numGuests,
    );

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
                ? Icons.warning_amber_rounded
                : Icons.check_circle_outline,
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
                if (quantity.isNotEmpty || unit.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      '$displayQuantity${displayQuantity.isNotEmpty && unit.isNotEmpty ? ' ' : ''}$unit',
                      style: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 14,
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
