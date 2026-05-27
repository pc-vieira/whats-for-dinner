import 'package:flutter/material.dart';
import '../models/scanned_item.dart';
import '../services/app_localizations.dart';

class ScannedItemCard extends StatelessWidget {
  const ScannedItemCard({
    super.key,
    required this.index,
    required this.item,
    required this.onTap,
    required this.onCheckboxChanged,
    required this.onEdit,
    required this.onDelete,
  });
  final int index;
  final ScannedItem item;
  final VoidCallback onTap;
  final ValueChanged<bool?> onCheckboxChanged;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Color primaryColor = colorScheme.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.selected
              ? primaryColor.withAlpha(120)
              : colorScheme.onSurface.withAlpha(20),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              Container(
                decoration: BoxDecoration(
                  color: item.selected
                      ? primaryColor.withAlpha(30)
                      : Colors.grey.withAlpha(20),
                  shape: BoxShape.circle,
                ),
                child: Checkbox(
                  key: ValueKey<String>('item_checkbox_$index'),
                  value: item.selected,
                  activeColor: primaryColor,
                  checkColor: Colors.white,
                  side: BorderSide.none,
                  shape: const CircleBorder(),
                  onChanged: onCheckboxChanged,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item.name.isEmpty ? context.tr('unnamedItem') : item.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                        decoration: item.selected
                            ? null
                            : TextDecoration.lineThrough,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        Text(
                          '${context.tr('qty')}: ${item.quantity}',
                          style: TextStyle(
                            fontSize: 13,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (item.category != null) ...<Widget>[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: item.source == 'ocr'
                                  ? primaryColor.withAlpha(30)
                                  : Theme.of(
                                      context,
                                    ).colorScheme.primary.withAlpha(30),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: item.source == 'ocr'
                                    ? primaryColor.withAlpha(80)
                                    : Theme.of(
                                        context,
                                      ).colorScheme.primary.withAlpha(80),
                              ),
                            ),
                            child: Text(
                              context.tr(item.category!),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: item.source == 'ocr'
                                    ? primaryColor
                                    : Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: <Widget>[
                  IconButton(
                    key: ValueKey<String>('edit_item_$index'),
                    onPressed: onEdit,
                    icon: Icon(
                      Icons.edit_outlined,
                      size: 20,
                      color: primaryColor,
                    ),
                    tooltip: context.tr('editItem'),
                  ),
                  IconButton(
                    key: ValueKey<String>('delete_item_$index'),
                    icon: Icon(Icons.close, size: 20, color: colorScheme.error),
                    onPressed: onDelete,
                    tooltip: context.tr('remove'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
