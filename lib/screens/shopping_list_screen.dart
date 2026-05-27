import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../services/auth_service.dart';
import '../services/app_localizations.dart';
import '../utils/localized_content.dart';

class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({
    super.key,
    this.firestoreService,
    this.authService,
  });
  final FirestoreService? firestoreService;
  final AuthService? authService;

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  static const double _bottomNavigationClearance = 120;

  late final FirestoreService _firestoreService;
  late final AuthService _authService;

  @override
  void initState() {
    super.initState();
    _firestoreService = widget.firestoreService ?? FirestoreService();
    _authService = widget.authService ?? AuthService();
  }

  @override
  Widget build(BuildContext context) {
    final String? userId = _authService.currentUser?.uid;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    if (userId == null) {
      return Scaffold(body: Center(child: Text(context.tr('pleaseSignIn'))));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('shoppingList')),
        actions: <Widget>[
          StreamBuilder<bool>(
            stream: _firestoreService.autoRefillStream(userId),
            builder: (BuildContext context, AsyncSnapshot<bool> snapshot) {
              final bool autoRefill = snapshot.data ?? false;
              return Row(
                children: <Widget>[
                  Text(
                    '${context.tr('autoRefill')}: ${autoRefill ? context.tr('on') : context.tr('off')}',
                    style: TextStyle(
                      fontSize: 12,
                      color: autoRefill ? colorScheme.primary : Colors.grey,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Switch(
                    value: autoRefill,
                    onChanged: (bool value) {
                      _firestoreService.setAutoRefill(userId, value);
                    },
                  ),
                ],
              );
            },
          ),
          IconButton(
            key: const ValueKey<String>('add_shopping_item_button'),
            icon: const Icon(Icons.add),
            tooltip: context.tr('addItem'),
            onPressed: () => _showAddItemDialog(context, userId),
          ),
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () => _showClearConfirmation(context, userId),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _firestoreService.shoppingListStream(userId),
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

              final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs =
                  snapshot.data?.docs ??
                  <QueryDocumentSnapshot<Map<String, dynamic>>>[];
              if (docs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(
                        Icons.shopping_basket_outlined,
                        size: 80,
                        color: Colors.grey.withAlpha(100),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        context.tr('shoppingListEmpty'),
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                );
              }

              // Group by category
              final Map<
                String,
                List<QueryDocumentSnapshot<Map<String, dynamic>>>
              >
              grouped =
                  <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};
              for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
                  in docs) {
                final String category = doc.data()['category'] ?? 'Other';
                if (!grouped.containsKey(category)) {
                  grouped[category] =
                      <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                }
                grouped[category]!.add(doc);
              }

              final List<String> categories = grouped.keys.toList()..sort();

              return RepaintBoundary(
                child: ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    16,
                    16,
                    MediaQuery.paddingOf(context).bottom +
                        _bottomNavigationClearance,
                  ),
                  itemCount: categories.length,
                  itemBuilder: (BuildContext context, int index) {
                    final String category = categories[index];
                    final List<QueryDocumentSnapshot<Map<String, dynamic>>>
                    items = grouped[category]!;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                            context.tr(category),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                        ...items.map(
                          (QueryDocumentSnapshot<Map<String, dynamic>> item) =>
                              _buildShoppingItem(item, userId),
                        ),
                        const SizedBox(height: 16),
                      ],
                    );
                  },
                ),
              );
            },
      ),
    );
  }

  Widget _buildShoppingItem(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
    String userId,
  ) {
    final Map<String, dynamic> data = doc.data();
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final bool isLowStock = data['status'] == 'Low Stock';

    return Dismissible(
      key: Key(doc.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: Colors.red,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) {
        _firestoreService.removeFromShoppingList(userId, doc.id);
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 8),
        child: ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: colorScheme.primary.withAlpha(20),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _getCategoryIcon(data['category']),
              color: colorScheme.primary,
            ),
          ),
          title: Text(
            LocalizedContent.rawName(
              context,
              (data['name'] ?? 'Unknown').toString(),
            ),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            '${data['quantity'] ?? ''} ${context.tr(data['unit'] ?? '')}',
          ),
          trailing: isLowStock
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withAlpha(30),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.orange.withAlpha(100)),
                  ),
                  child: Text(
                    context.tr('lowStock'),
                    style: const TextStyle(
                      color: Colors.orange,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String? category) {
    switch (category) {
      case 'Dairy':
        return Icons.egg_outlined;
      case 'Grains':
        return Icons.bakery_dining_outlined;
      case 'Vegetables':
        return Icons.eco_outlined;
      case 'Meat':
        return Icons.kebab_dining_outlined;
      case 'Fruits':
        return Icons.apple_outlined;
      default:
        return Icons.shopping_bag_outlined;
    }
  }

  void _showClearConfirmation(BuildContext context, String userId) {
    showDialog(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(context.tr('clearList')),
        content: Text(context.tr('removeAllItems')),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () {
              _firestoreService.clearShoppingList(userId);
              Navigator.pop(ctx);
            },
            child: Text(
              context.tr('clearAll'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddItemDialog(BuildContext context, String userId) {
    final TextEditingController nameController = TextEditingController();
    final TextEditingController qtyController = TextEditingController(
      text: '1',
    );
    String category = 'Other';
    String unit = 'items';

    const List<String> units = <String>[
      'items',
      'g',
      'kg',
      'ml',
      'L',
      'cups',
      'tbsp',
      'tsp',
      'oz',
      'lb',
      'slices',
      'pieces',
      'cans',
      'packs',
    ];

    showDialog(
      context: context,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setDialogState) => AlertDialog(
          title: Text(context.tr('addItem')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: InputDecoration(labelText: context.tr('itemName')),
              ),
              const SizedBox(height: 12),
              // Quantity + Unit row
              Row(
                children: <Widget>[
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: qtyController,
                      decoration: InputDecoration(labelText: context.tr('qty')),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      key: ValueKey<String>(unit),
                      isExpanded: true,
                      initialValue: unit,
                      items: units
                          .map(
                            (String u) => DropdownMenuItem<String>(
                              value: u,
                              child: Text(context.tr(u)),
                            ),
                          )
                          .toList(),
                      onChanged: (String? val) =>
                          setDialogState(() => unit = val ?? 'items'),
                      decoration: InputDecoration(
                        labelText: context.tr('unit'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Category row
              DropdownButtonFormField<String>(
                key: ValueKey<String>(category),
                isExpanded: true,
                initialValue: category,
                items:
                    <String>[
                          'Dairy',
                          'Grains',
                          'Vegetables',
                          'Meat',
                          'Fruits',
                          'Other',
                        ]
                        .map(
                          (String c) => DropdownMenuItem<String>(
                            value: c,
                            child: Text(context.tr(c)),
                          ),
                        )
                        .toList(),
                onChanged: (String? val) =>
                    setDialogState(() => category = val ?? 'Other'),
                decoration: InputDecoration(labelText: context.tr('category')),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('cancel')),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  _firestoreService.addToShoppingList(userId, <String, dynamic>{
                    'name': nameController.text.trim(),
                    'quantity': double.tryParse(qtyController.text) ?? 1.0,
                    'unit': unit,
                    'category': category,
                    'addedAt': FieldValue.serverTimestamp(),
                  });
                  Navigator.pop(ctx);
                }
              },
              child: Text(context.tr('add')),
            ),
          ],
        ),
      ),
    );
  }
}
