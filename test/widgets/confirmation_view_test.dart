import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/models/scanned_item.dart';
import 'package:whats_for_dinner/widgets/confirmation_view.dart';

void main() {
  group('ConfirmationView', () {
    testWidgets('renders empty state with no items message', (
      WidgetTester tester,
    ) async {
      bool backCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: ConfirmationView(
            scannedItems: <ScannedItem>[],
            onBack: () => backCalled = true,
            onAddItemManually: () {},
            onEditItem: (_) {},
            onRemoveItem: (_) {},
            onToggleSelect: (_, __) {},
            onAddToPantry: () {},
          ),
        ),
      );

      expect(find.text('Confirm Items'), findsOneWidget);
      expect(find.text('No items yet'), findsOneWidget);
      expect(find.text('Add item manually'), findsOneWidget);
    });

    testWidgets('renders items in list when scannedItems not empty', (
      WidgetTester tester,
    ) async {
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
            onEditItem: (_) {},
            onRemoveItem: (_) {},
            onToggleSelect: (_, __) {},
            onAddToPantry: () {},
          ),
        ),
      );

      expect(find.text('2 items scanned'), findsOneWidget);
      expect(find.text('Milk'), findsOneWidget);
      expect(find.text('Eggs'), findsOneWidget);
    });

    testWidgets('shows selected count in bottom bar', (
      WidgetTester tester,
    ) async {
      final List<ScannedItem> items = <ScannedItem>[
        ScannedItem(name: 'Milk', quantity: '1', selected: true),
        ScannedItem(name: 'Eggs', quantity: '12', selected: false),
        ScannedItem(name: 'Butter', quantity: '2', selected: true),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: ConfirmationView(
            scannedItems: items,
            onBack: () {},
            onAddItemManually: () {},
            onEditItem: (_) {},
            onRemoveItem: (_) {},
            onToggleSelect: (_, __) {},
            onAddToPantry: () {},
          ),
        ),
      );

      expect(find.text('2 items selected'), findsOneWidget);
    });

    testWidgets('back button calls onBack callback', (
      WidgetTester tester,
    ) async {
      bool backCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: ConfirmationView(
            scannedItems: <ScannedItem>[],
            onBack: () => backCalled = true,
            onAddItemManually: () {},
            onEditItem: (_) {},
            onRemoveItem: (_) {},
            onToggleSelect: (_, __) {},
            onAddToPantry: () {},
          ),
        ),
      );

      await tester.tap(find.byIcon(Icons.arrow_back));
      expect(backCalled, isTrue);
    });

    testWidgets('add item manually button calls callback', (
      WidgetTester tester,
    ) async {
      bool addCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: ConfirmationView(
            scannedItems: <ScannedItem>[],
            onBack: () {},
            onAddItemManually: () => addCalled = true,
            onEditItem: (_) {},
            onRemoveItem: (_) {},
            onToggleSelect: (_, __) {},
            onAddToPantry: () {},
          ),
        ),
      );

      await tester.tap(find.text('Add item manually'));
      expect(addCalled, isTrue);
    });

    testWidgets('add item manually button in list calls callback', (
      WidgetTester tester,
    ) async {
      bool addCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: ConfirmationView(
            scannedItems: <ScannedItem>[
              ScannedItem(name: 'Milk', quantity: '1'),
            ],
            onBack: () {},
            onAddItemManually: () => addCalled = true,
            onEditItem: (_) {},
            onRemoveItem: (_) {},
            onToggleSelect: (_, __) {},
            onAddToPantry: () {},
          ),
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('add_item_manually_button')),
      );
      expect(addCalled, isTrue);
    });

    testWidgets('delete button calls onRemoveItem with correct index', (
      WidgetTester tester,
    ) async {
      int? removedIndex;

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
            onEditItem: (_) {},
            onRemoveItem: (int idx) => removedIndex = idx,
            onToggleSelect: (_, __) {},
            onAddToPantry: () {},
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey<String>('delete_item_1')));
      expect(removedIndex, 1);
    });

    testWidgets('edit button calls onEditItem with correct index', (
      WidgetTester tester,
    ) async {
      int? editedIndex;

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
            onEditItem: (int idx) => editedIndex = idx,
            onRemoveItem: (_) {},
            onToggleSelect: (_, __) {},
            onAddToPantry: () {},
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey<String>('edit_item_0')));
      expect(editedIndex, 0);
    });

    testWidgets('toggle select calls onToggleSelect with correct params', (
      WidgetTester tester,
    ) async {
      int? toggleIndex;
      bool? toggleValue;

      final List<ScannedItem> items = <ScannedItem>[
        ScannedItem(name: 'Milk', quantity: '1', selected: true),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: ConfirmationView(
            scannedItems: items,
            onBack: () {},
            onAddItemManually: () {},
            onEditItem: (_) {},
            onRemoveItem: (_) {},
            onToggleSelect: (int idx, bool val) {
              toggleIndex = idx;
              toggleValue = val;
            },
            onAddToPantry: () {},
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey<String>('item_checkbox_0')));
      expect(toggleIndex, 0);
      expect(toggleValue, isFalse);
    });

    testWidgets('tapping item card calls onToggleSelect', (
      WidgetTester tester,
    ) async {
      int? toggleIndex;
      bool? toggleValue;

      final List<ScannedItem> items = <ScannedItem>[
        ScannedItem(name: 'Milk', quantity: '1', selected: false),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: ConfirmationView(
            scannedItems: items,
            onBack: () {},
            onAddItemManually: () {},
            onEditItem: (_) {},
            onRemoveItem: (_) {},
            onToggleSelect: (int idx, bool val) {
              toggleIndex = idx;
              toggleValue = val;
            },
            onAddToPantry: () {},
          ),
        ),
      );

      await tester.tap(find.text('Milk'));
      expect(toggleIndex, 0);
      expect(toggleValue, isTrue);
    });

    testWidgets('add to pantry button calls callback when items selected', (
      WidgetTester tester,
    ) async {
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
            onAddItemManually: () {},
            onEditItem: (_) {},
            onRemoveItem: (_) {},
            onToggleSelect: (_, __) {},
            onAddToPantry: () => addToPantryCalled = true,
          ),
        ),
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('add_to_pantry_button')),
      );
      expect(addToPantryCalled, isTrue);
    });

    testWidgets('add to pantry button disabled when no items selected', (
      WidgetTester tester,
    ) async {
      final List<ScannedItem> items = <ScannedItem>[
        ScannedItem(name: 'Milk', quantity: '1', selected: false),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(useMaterial3: false),
          home: ConfirmationView(
            scannedItems: items,
            onBack: () {},
            onAddItemManually: () {},
            onEditItem: (_) {},
            onRemoveItem: (_) {},
            onToggleSelect: (_, __) {},
            onAddToPantry: () {},
          ),
        ),
      );

      final FilledButton button = tester.widget<FilledButton>(
        find.byKey(const ValueKey<String>('add_to_pantry_button')),
      );
      expect(button.onPressed, isNull);
    });
  });
}
