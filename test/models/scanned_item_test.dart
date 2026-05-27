import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/models/scanned_item.dart';

void main() {
  group('ScannedItem', () {
    // ── Construction & Defaults ───────────────────────────────────────────

    test('assigns all fields correctly when every argument is provided', () {
      final ScannedItem item = ScannedItem(
        name: 'Test Product',
        quantity: '5',
        barcode: '1234567890123',
        selected: false,
        category: 'Dairy',
        source: 'ocr',
      );

      expect(item.name, 'Test Product');
      expect(item.quantity, '5');
      expect(item.barcode, '1234567890123');
      expect(item.selected, isFalse);
      expect(item.category, 'Dairy');
      expect(item.source, 'ocr');
    });

    test('applies default values when optional fields are omitted', () {
      final ScannedItem item = ScannedItem(name: 'Default Product');

      expect(item.quantity, '1');
      expect(item.barcode, isNull);
      expect(item.selected, isTrue);
      expect(item.category, isNull);
      expect(item.source, 'barcode'); // Default source
    });

    test('correctly handles OCR source and category', () {
      final ScannedItem item = ScannedItem(
        name: 'Milk',
        source: 'ocr',
        category: 'Dairy',
      );

      expect(item.source, 'ocr');
      expect(item.category, 'Dairy');
    });

    // ── Nullability & Optional Fields ──────────────────────────────────────

    test('barcode and category can be explicitly set to null', () {
      final ScannedItem item = ScannedItem(
        name: 'No Extra Info',
        barcode: null,
        category: null,
      );

      expect(item.barcode, isNull);
      expect(item.category, isNull);
    });

    // ── Mutability ────────────────────────────────────────────────────────

    test('mutable fields can be updated after construction', () {
      final ScannedItem item = ScannedItem(
        name: 'Original',
        quantity: '1',
        selected: true,
      );

      item.name = 'Updated';
      item.quantity = '3';
      item.selected = false;
      item.category = 'Meat';

      expect(item.name, 'Updated');
      expect(item.quantity, '3');
      expect(item.selected, isFalse);
      expect(item.category, 'Meat');
    });

    test('updating one field does not affect others', () {
      final ScannedItem item = ScannedItem(
        name: 'Stable Product',
        quantity: '2',
        barcode: 'ABC',
        selected: true,
      );

      item.name = 'Changed';

      expect(item.quantity, '2');
      expect(item.barcode, 'ABC');
      expect(item.selected, isTrue);
    });

    // ── Edge Cases & Boundary Values ──────────────────────────────────────

    test('handles empty string for name', () {
      final ScannedItem item = ScannedItem(name: '');
      expect(item.name, '');
    });

    test('handles special characters in product name', () {
      final ScannedItem item = ScannedItem(name: 'Coke & Fries @ \$2.00');
      expect(item.name, 'Coke & Fries @ \$2.00');
    });

    test('handles numeric strings as names', () {
      final ScannedItem item = ScannedItem(name: '12345');
      expect(item.name, '12345');
    });

    test('handles emoji characters in name', () {
      final ScannedItem item = ScannedItem(name: '🍎 Apple 🍏');
      expect(item.name, '🍎 Apple 🍏');
    });

    test('handles extremely long product names', () {
      final String longName = 'A' * 1000;
      final ScannedItem item = ScannedItem(name: longName);
      expect(item.name.length, 1000);
    });

    test('handles non-integer quantity strings', () {
      // Since quantity is a string, it should accept units or fractions
      final ScannedItem item = ScannedItem(name: 'Flour', quantity: '0.5kg');
      expect(item.quantity, '0.5kg');
    });

    test('handles negative-lookalike quantity strings', () {
      // Logic-wise we don't block this at model level
      final ScannedItem item = ScannedItem(name: 'Debt', quantity: '-5');
      expect(item.quantity, '-5');
    });

    test('handles very large quantity strings', () {
      final ScannedItem item = ScannedItem(
        name: 'Grains',
        quantity: '999999999',
      );
      expect(item.quantity, '999999999');
    });

    test('handles category names with spaces', () {
      final ScannedItem item = ScannedItem(
        name: 'Tuna',
        category: 'Fish & Seafood',
      );
      expect(item.category, 'Fish & Seafood');
    });
  });
}
