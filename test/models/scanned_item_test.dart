import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/models/scanned_item.dart';

void main() {
  group('ScannedItem', () {
    // ── Construction ──────────────────────────────────────────────────────

    test('assigns all fields correctly when every argument is provided', () {
      final ScannedItem item = ScannedItem(
        name: 'Test Product',
        quantity: '5',
        barcode: '1234567890123',
        selected: false,
      );

      expect(item.name, 'Test Product');
      expect(item.quantity, '5');
      expect(item.barcode, '1234567890123');
      expect(item.selected, isFalse);
    });

    test('applies default values when optional fields are omitted', () {
      final ScannedItem item = ScannedItem(name: 'Default Product');

      expect(item.quantity, '1');
      expect(item.barcode, isNull);
      expect(item.selected, isTrue);
    });

    // ── Nullability ───────────────────────────────────────────────────────

    test('barcode can be explicitly set to null', () {
      final ScannedItem item = ScannedItem(name: 'No Barcode', barcode: null);

      expect(item.barcode, isNull);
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

      expect(item.name, 'Updated');
      expect(item.quantity, '3');
      expect(item.selected, isFalse);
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
  });
}
