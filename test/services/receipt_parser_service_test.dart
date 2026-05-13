import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/services/receipt_parser_service.dart';
import 'package:whats_for_dinner/models/scanned_item.dart';

void main() {
  late ReceiptParserService parser;

  setUp(() {
    parser = ReceiptParserService();
  });

  group('ReceiptParserService', () {
    test('should parse simple items', () {
      final List<String> lines = <String>['Milk', 'Bread', 'Eggs'];
      final List<ScannedItem> items = parser.parse(lines);

      expect(items.length, 3);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
    });

    test('should extract quantity', () {
      final List<String> lines = <String>['2x Milk', '3 x Bread'];
      final List<ScannedItem> items = parser.parse(lines);

      expect(items[0].name, 'Milk');
      expect(items[0].quantity, '2');
      expect(items[1].name, 'Bread');
      expect(items[1].quantity, '3');
    });

    test('should strip trailing prices', () {
      final List<String> lines = <String>[
        'Milk 1.99',
        'Bread €0.89',
        'Eggs \$2.50',
      ];
      final List<ScannedItem> items = parser.parse(lines);

      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
    });

    test('should categorise items correctly', () {
      final List<String> lines = <String>[
        'Whole Milk',
        'Chicken Breast',
        'Apples',
        'Bread Roll',
      ];
      final List<ScannedItem> items = parser.parse(lines);

      expect(items[0].category, 'Dairy');
      expect(items[1].category, 'Meat');
      expect(items[2].category, 'Produce');
      expect(items[3].category, 'Bakery');
    });

    test('should ignore noise lines', () {
      final List<String> lines = <String>[
        'TOTAL 10.50',
        'IVA 23%',
        'Milk',
        'THANK YOU',
        '2024/05/12',
        '---',
        '1.99',
      ];
      final List<ScannedItem> items = parser.parse(lines);

      expect(items.length, 1);
      expect(items[0].name, 'Milk');
    });

    test('should handle duplicate items', () {
      final List<String> lines = <String>['Milk', 'Milk', 'milk'];
      final List<ScannedItem> items = parser.parse(lines);

      expect(items.length, 1);
      expect(items[0].name, 'Milk');
    });

    test('should convert to title case', () {
      final List<String> lines = <String>[
        'WHOLE MILK',
        'chicken breast',
        'pArTy mIx',
      ];
      final List<ScannedItem> items = parser.parse(lines);

      expect(items[0].name, 'Whole Milk');
      expect(items[1].name, 'Chicken Breast');
      expect(items[2].name, 'Party Mix');
    });

    test('should handle Portuguese keywords', () {
      final List<String> lines = <String>['Leite', 'Frango', 'Maçã', 'Arroz'];
      final List<ScannedItem> items = parser.parse(lines);

      expect(items[0].category, 'Dairy');
      expect(items[1].category, 'Meat');
      expect(items[2].category, 'Produce');
      expect(items[3].category, 'Pantry');
    });

    test('should default to General category for unknown items', () {
      final List<String> lines = <String>['Wrench', 'Lightbulb'];
      final List<ScannedItem> items = parser.parse(lines);

      expect(items[0].category, 'General');
      expect(items[1].category, 'General');
    });
  });
}
