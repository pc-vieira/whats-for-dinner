import 'package:flutter/material.dart';
import '../services/app_localizations.dart';

class CookingStartedScreen extends StatelessWidget {
  const CookingStartedScreen({
    super.key,
    required this.recipeName,
    required this.deductionResults,
    required this.missingIngredients,
    this.instructions,
  });

  final String recipeName;
  final List<Map<String, dynamic>> deductionResults;
  final List<Map<String, dynamic>> missingIngredients;
  final List<String>? instructions;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final List<Map<String, dynamic>> autoRefillItems = deductionResults
        .where((Map<String, dynamic> r) => r['addedToShoppingList'] == true)
        .toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: <Widget>[
                    const SizedBox(height: 16),
                    // Green checkmark circle
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.green.shade600,
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Colors.green.withAlpha(80),
                            blurRadius: 20,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 44,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Title
                    Text(
                      context.tr('cookingStarted'),
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.tr('ingredientsDeducted'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade500,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Deducted From Pantry Section
                    if (deductionResults.isNotEmpty) ...<Widget>[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          context.tr('deductedFromPantry'),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: isDark
                              ? colorScheme.surfaceContainerHighest
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withAlpha(10)
                                : Colors.grey.shade200,
                          ),
                        ),
                        child: Column(
                          children: deductionResults.asMap().entries.map((
                            MapEntry<int, Map<String, dynamic>> entry,
                          ) {
                            final Map<String, dynamic> r = entry.value;
                            final bool isLast =
                                entry.key == deductionResults.length - 1;
                            return _buildDeductionRow(context, r, isLast);
                          }).toList(),
                        ),
                      ),
                    ],

                    // Missing Ingredients Section
                    if (missingIngredients.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 24),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          context.tr('missing'),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.error,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: colorScheme.error.withAlpha(10),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: colorScheme.error.withAlpha(30),
                          ),
                        ),
                        child: Column(
                          children: missingIngredients.asMap().entries.map((
                            MapEntry<int, Map<String, dynamic>> entry,
                          ) {
                            final Map<String, dynamic> ing = entry.value;
                            final bool isLast =
                                entry.key == missingIngredients.length - 1;
                            return _buildMissingRow(context, ing, isLast);
                          }).toList(),
                        ),
                      ),
                    ],

                    // Auto-refill shopping list banner
                    if (autoRefillItems.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.orange.withAlpha(20),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.orange.withAlpha(60),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.shopping_cart_outlined,
                              color: Colors.orange.shade700,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    context.tr('addedToShoppingList'),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.orange.shade800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  ...autoRefillItems.map((
                                    Map<String, dynamic> item,
                                  ) {
                                    final String name =
                                        item['name']?.toString() ?? '';
                                    final dynamic qty =
                                        item['deductedQty'] ?? '';
                                    final String unit =
                                        item['unit']?.toString() ?? '';
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 2),
                                      child: Text(
                                        '$name ($qty$unit) was added to your shopping list because it ran out.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.orange.shade700,
                                        ),
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Cooking Instructions Section
                    const SizedBox(height: 32),
                    if (instructions != null && instructions!.isNotEmpty)
                      Theme(
                        data: Theme.of(
                          context,
                        ).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          initiallyExpanded: false,
                          tilePadding: EdgeInsets.zero,
                          title: Text(
                            context.tr('cookingInstructions'),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          children: instructions!.asMap().entries.map((
                            MapEntry<int, String> entry,
                          ) {
                            return _buildInstructionStep(
                              context,
                              entry.key + 1,
                              entry.value,
                            );
                          }).toList(),
                        ),
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark
                              ? colorScheme.surfaceContainerHighest
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          context.tr('noInstructionsAvailable'),
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            // Done Button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.done_all, size: 22),
                  label: Text(
                    context.tr('doneBackToRecipe'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeductionRow(
    BuildContext context,
    Map<String, dynamic> result,
    bool isLast,
  ) {
    final String name = result['name']?.toString() ?? '';
    final dynamic qty = result['deductedQty'];
    final String unit = result['unit']?.toString() ?? '';
    final bool nowEmpty = result['nowEmpty'] == true;

    final String displayQty = qty is double && qty == qty.toInt()
        ? qty.toInt().toString()
        : qty.toString();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? Colors.white.withAlpha(10)
                      : Colors.grey.shade200,
                ),
              ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: nowEmpty
                  ? Colors.orange.withAlpha(25)
                  : Colors.blue.withAlpha(20),
            ),
            child: Icon(
              nowEmpty ? Icons.warning_amber_rounded : Icons.remove,
              size: 16,
              color: nowEmpty ? Colors.orange.shade700 : Colors.blue,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                '-$displayQty ${unit.isNotEmpty ? unit : ''}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade500,
                ),
              ),
              if (nowEmpty)
                Text(
                  context.tr('nowEmpty').toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade700,
                    letterSpacing: 0.5,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMissingRow(
    BuildContext context,
    Map<String, dynamic> ing,
    bool isLast,
  ) {
    final String name = ing['name']?.toString() ?? '';
    final dynamic qty = ing['quantity'];
    final String unit = ing['unit']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(
                  color: Theme.of(context).colorScheme.error.withAlpha(20),
                ),
              ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Theme.of(context).colorScheme.error.withAlpha(20),
            ),
            child: Icon(
              Icons.cancel_outlined,
              size: 16,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          Text(
            '$qty ${unit.isNotEmpty ? unit : ''}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionStep(
    BuildContext context,
    int stepNumber,
    String instruction,
  ) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? colorScheme.surfaceContainerHighest
            : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white.withAlpha(10) : Colors.grey.shade200,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colorScheme.primary.withAlpha(25),
            ),
            alignment: Alignment.center,
            child: Text(
              '$stepNumber',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              instruction,
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.onSurface,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
