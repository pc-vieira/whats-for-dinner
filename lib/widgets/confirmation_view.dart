import 'package:flutter/material.dart';
import '../models/scanned_item.dart';
import 'scanned_item_card.dart';

class ConfirmationView extends StatelessWidget {
  const ConfirmationView({
    super.key,
    required this.scannedItems,
    required this.onBack,
    required this.onAddItemManually,
    required this.onEditItem,
    required this.onRemoveItem,
    required this.onToggleSelect,
    required this.onAddToPantry,
  });
  final List<ScannedItem> scannedItems;
  final VoidCallback onBack;
  final VoidCallback onAddItemManually;
  final Function(int) onEditItem;
  final Function(int) onRemoveItem;
  final Function(int, bool) onToggleSelect;
  final VoidCallback onAddToPantry;

  @override
  Widget build(BuildContext context) {
    final int selectedCount = scannedItems
        .where((ScannedItem i) => i.selected)
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Confirm Items'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: onBack,
        ),
      ),
      body: Column(
        children: <Widget>[
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withAlpha(25),
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).colorScheme.primary.withAlpha(50),
                ),
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withAlpha(40),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_circle_outline,
                    color: Theme.of(context).colorScheme.primary,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${scannedItems.length} '
                        'item${scannedItems.length != 1 ? 's' : ''} scanned',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Review and edit before adding to pantry',
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Item list
          Expanded(
            child: scannedItems.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(Icons.inbox, size: 48, color: Colors.grey[400]),
                        const SizedBox(height: 12),
                        Text(
                          'No items yet',
                          style: TextStyle(
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: onAddItemManually,
                          icon: const Icon(Icons.add),
                          label: const Text('Add item manually'),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    itemCount: scannedItems.length + 1,
                    itemBuilder: (BuildContext context, int index) {
                      if (index == scannedItems.length) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: TextButton.icon(
                            key: const ValueKey<String>(
                              'add_item_manually_button',
                            ),
                            onPressed: onAddItemManually,
                            icon: const Icon(Icons.add_circle_outline),
                            label: const Text('Add item manually'),
                          ),
                        );
                      }
                      final ScannedItem item = scannedItems[index];
                      return ScannedItemCard(
                        index: index,
                        item: item,
                        onTap: () => onToggleSelect(index, !item.selected),
                        onCheckboxChanged: (bool? v) =>
                            onToggleSelect(index, v ?? true),
                        onEdit: () => onEditItem(index),
                        onDelete: () => onRemoveItem(index),
                      );
                    },
                  ),
          ),

          // Bottom action bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withAlpha(20),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      '$selectedCount '
                      'item${selectedCount != 1 ? 's' : ''} selected',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    key: const ValueKey<String>('add_to_pantry_button'),
                    onPressed: selectedCount > 0 ? onAddToPantry : null,
                    icon: const Icon(Icons.add_shopping_cart),
                    label: Text('Add to Pantry ($selectedCount)'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
