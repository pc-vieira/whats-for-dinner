import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/models/scanned_item.dart';
import 'package:whats_for_dinner/widgets/scanned_item_card.dart';

Widget wrapScannedItemCard(ScannedItemCard card) {
  return MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(child: card),
    ),
  );
}

void main() {
  group('ScannedItemCard', () {
    testWidgets('renders item name and quantity', (WidgetTester tester) async {
      await tester.pumpWidget(
        wrapScannedItemCard(
          ScannedItemCard(
            index: 0,
            item: ScannedItem(name: 'Milk', quantity: '1 L', selected: true),
            onTap: () {},
            onCheckboxChanged: (_) {},
            onEdit: () {},
            onDelete: () {},
          ),
        ),
      );

      expect(find.text('Milk'), findsOneWidget);
      expect(find.textContaining('1 L'), findsOneWidget);
    });

    testWidgets('renders category badge when category is set', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapScannedItemCard(
          ScannedItemCard(
            index: 0,
            item: ScannedItem(
              name: 'Milk',
              quantity: '1 L',
              category: 'Dairy',
              selected: true,
            ),
            onTap: () {},
            onCheckboxChanged: (_) {},
            onEdit: () {},
            onDelete: () {},
          ),
        ),
      );

      expect(find.textContaining('Dairy'), findsWidgets);
    });

    testWidgets('calls onTap when tapped', (WidgetTester tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        wrapScannedItemCard(
          ScannedItemCard(
            index: 0,
            item: ScannedItem(name: 'Milk', quantity: '1 L', selected: true),
            onTap: () => tapped = true,
            onCheckboxChanged: (_) {},
            onEdit: () {},
            onDelete: () {},
          ),
        ),
      );

      await tester.tap(find.text('Milk'));
      expect(tapped, isTrue);
    });

    testWidgets('calls onEdit when edit button tapped', (
      WidgetTester tester,
    ) async {
      bool edited = false;

      await tester.pumpWidget(
        wrapScannedItemCard(
          ScannedItemCard(
            index: 0,
            item: ScannedItem(name: 'Milk', quantity: '1 L', selected: true),
            onTap: () {},
            onCheckboxChanged: (_) {},
            onEdit: () => edited = true,
            onDelete: () {},
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey<String>('edit_item_0')));
      expect(edited, isTrue);
    });

    testWidgets('calls onDelete when delete button tapped', (
      WidgetTester tester,
    ) async {
      bool deleted = false;

      await tester.pumpWidget(
        wrapScannedItemCard(
          ScannedItemCard(
            index: 0,
            item: ScannedItem(name: 'Milk', quantity: '1 L', selected: true),
            onTap: () {},
            onCheckboxChanged: (_) {},
            onEdit: () {},
            onDelete: () => deleted = true,
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey<String>('delete_item_0')));
      expect(deleted, isTrue);
    });

    testWidgets('calls onCheckboxChanged when checkbox tapped', (
      WidgetTester tester,
    ) async {
      bool? receivedValue;

      await tester.pumpWidget(
        wrapScannedItemCard(
          ScannedItemCard(
            index: 0,
            item: ScannedItem(name: 'Milk', quantity: '1 L', selected: true),
            onTap: () {},
            onCheckboxChanged: (bool? v) => receivedValue = v,
            onEdit: () {},
            onDelete: () {},
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey<String>('item_checkbox_0')));
      expect(receivedValue, isFalse);
    });

    testWidgets('shows unnamedItem placeholder when name is empty', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapScannedItemCard(
          ScannedItemCard(
            index: 0,
            item: ScannedItem(name: '', quantity: '1', selected: true),
            onTap: () {},
            onCheckboxChanged: (_) {},
            onEdit: () {},
            onDelete: () {},
          ),
        ),
      );

      expect(find.textContaining('(unnamed item)'), findsOneWidget);
    });

    testWidgets('renders ocr source styling', (WidgetTester tester) async {
      await tester.pumpWidget(
        wrapScannedItemCard(
          ScannedItemCard(
            index: 0,
            item: ScannedItem(
              name: 'Eggs',
              quantity: '12',
              category: 'Dairy',
              source: 'ocr',
              selected: true,
            ),
            onTap: () {},
            onCheckboxChanged: (_) {},
            onEdit: () {},
            onDelete: () {},
          ),
        ),
      );

      expect(find.text('Eggs'), findsOneWidget);
      expect(find.textContaining('Dairy'), findsWidgets);
    });
  });
}
