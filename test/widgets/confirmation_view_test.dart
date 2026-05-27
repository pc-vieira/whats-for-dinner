import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/models/scanned_item.dart';
import 'package:whats_for_dinner/widgets/confirmation_view.dart';

void main() {
  group('ConfirmationView', () {
    testWidgets('displays scanned items count', (WidgetTester tester) async {
      final List<ScannedItem> items = <ScannedItem>[
        ScannedItem(name: 'Milk', quantity: '1'),
        ScannedItem(name: 'Eggs', quantity: '12'),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: ConfirmationView(
            scannedItems: items,
            onBack: () {},
            onAddItemManually: () {},
            onEditItem: (int _) {},
            onRemoveItem: (int _) {},
            onToggleSelect: (int _, bool? value) {},
            onAddToPantry: () {},
          ),
        ),
      );

      expect(find.text('2 items scanned'), findsOneWidget);
      expect(find.text('Milk'), findsOneWidget);
      expect(find.text('Eggs'), findsOneWidget);
    });

    testWidgets('calls callbacks correctly', (WidgetTester tester) async {
      bool addManuallyCalled = false;
      bool addToPantryCalled = false;

      final List<ScannedItem> items = <ScannedItem>[
        ScannedItem(name: 'Milk', quantity: '1', selected: true),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: ConfirmationView(
            scannedItems: items,
            onBack: () {},
            onAddItemManually: () => addManuallyCalled = true,
            onEditItem: (int _) {},
            onRemoveItem: (int _) {},
            onToggleSelect: (int _, bool? value) {},
            onAddToPantry: () => addToPantryCalled = true,
          ),
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('add_item_manually_button')),
      );
      expect(addManuallyCalled, isTrue);

      await tester.tap(
        find.byKey(const ValueKey<String>('add_to_pantry_button')),
      );
      expect(addToPantryCalled, isTrue);
    });

    testWidgets('displays empty state when no items', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: ConfirmationView(
            scannedItems: const <ScannedItem>[],
            onBack: () {},
            onAddItemManually: () {},
            onEditItem: (int _) {},
            onRemoveItem: (int _) {},
            onToggleSelect: (int _, bool? value) {},
            onAddToPantry: () {},
          ),
        ),
      );

      expect(find.text('No items yet'), findsOneWidget);
    });
  });
}
