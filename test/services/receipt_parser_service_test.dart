import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/services/receipt_parser_service.dart';

void main() {
  late ReceiptParserService parser;

  setUp(() {
    parser = ReceiptParserService();
  });

  group('ReceiptParserService - Basic Parsing', () {
    test('should parse a simple item line correctly', () {
      final rawLines = ['Milk'];
      final results = parser.parse(rawLines);
      expect(results.length, 1);
      expect(results[0].name, 'Milk');
      expect(results[0].category, 'Dairy');
    });

    test('should extract quantity from "2x Item" format', () {
      final rawLines = ['2x Bread'];
      final results = parser.parse(rawLines);
      expect(results[0].name, 'Bread');
      expect(results[0].quantity, '2');
    });

    test('should handle items with special characters', () {
      final rawLines = ['Coke & Fries', 'Low-fat Yogurt'];
      final results = parser.parse(rawLines);
      expect(results[0].name, 'Coke & Fries');
      expect(results[1].name, 'Low-fat Yogurt');
    });

    test('should handle alphanumeric item names', () {
      final rawLines = ['7-Up', 'Coke 330ml'];
      final results = parser.parse(rawLines);
      expect(results[0].name, '7-up');
      expect(results[1].name, 'Coke 330ml');
    });
  });

  group('ReceiptParserService - Noise Filtering', () {
    test('should ignore total and price-only lines', () {
      final rawLines = ['STORE NAME', 'Milk', '1.99', 'TOTAL', '10.50'];
      final results = parser.parse(rawLines);
      expect(results.length, 2);
      expect(results[0].name, 'Store Name');
      expect(results[1].name, 'Milk');
    });

    test('should ignore common receipt headers and tax info', () {
      final rawLines = ['NIF: 123456789', 'IVA 23%', 'Cheese', 'Thank you'];
      final results = parser.parse(rawLines);
      expect(results.length, 1);
      expect(results[0].name, 'Cheese');
    });

    test('should ignore lines that are purely symbols or separators', () {
      final rawLines = ['==========', '**********', 'Milk', '----------'];
      final results = parser.parse(rawLines);
      expect(results.length, 1);
      expect(results[0].name, 'Milk');
    });

    test('should ignore timestamps and date-like strings', () {
      final rawLines = ['2024/05/10', '14:30:05', 'Apples'];
      final results = parser.parse(rawLines);
      expect(results.length, 1);
      expect(results[0].name, 'Apples');
    });
  });

  group('ReceiptParserService - Localization', () {
    test('should categorize Portuguese items correctly', () {
      final rawLines = ['Arroz', 'Frango', 'Vinho', 'Peixe'];
      final results = parser.parse(rawLines);
      expect(results.length, 4);
      expect(results[0].category, 'Pantry');
      expect(results[1].category, 'Meat');
      expect(results[2].category, 'Beverages');
      expect(results[3].category, 'General');
    });
    
    test('should handle accented Portuguese characters', () {
      final rawLines = ['Sumo', 'Café'];
      final results = parser.parse(rawLines);
      expect(results[0].category, 'Beverages');
      expect(results[1].category, 'Beverages');
    });

    test('should categorize specific Portuguese dairy and snacks', () {
      final rawLines = ['Queijo Limiano', 'Manteiga', 'Bolachas Maria'];
      final results = parser.parse(rawLines);
      expect(results[0].category, 'Dairy');
      expect(results[1].category, 'Dairy');
      expect(results[2].category, 'Snacks');
    });
  });

  group('ReceiptParserService - Advanced Formatting', () {
    test('should convert items to Title Case', () {
      final rawLines = ['FROZEN PIZZA', 'apple juice'];
      final results = parser.parse(rawLines);
      expect(results[0].name, 'Frozen Pizza');
      expect(results[1].name, 'Apple Juice');
    });

    test('should strip trailing prices that are attached to names', () {
      final rawLines = ['Coke 1.5L 1.99', 'Chips 0.85'];
      final results = parser.parse(rawLines);
      expect(results[0].name, 'Coke 1.5l');
      expect(results[1].name, 'Chips');
    });
    
    test('should handle multi-word item names correctly', () {
      final rawLines = ['Organic Whole Grain Bread'];
      final results = parser.parse(rawLines);
      expect(results[0].name, 'Organic Whole Grain Bread');
      expect(results[0].category, 'Bakery');
    });

    test('should handle names with leading/trailing spaces', () {
      final rawLines = ['  Spaced Item  ', '    Tabbed	Item'];
      final results = parser.parse(rawLines);
      // Collapses multiple spaces (original logic)
      expect(results[0].name, 'Spaced Item');
    });
  });

  group('ReceiptParserService - Edge Cases', () {
    test('should return an empty list for empty input', () {
      final results = parser.parse([]);
      expect(results, isEmpty);
    });

    test('should remove duplicate items', () {
      final rawLines = ['Milk', 'Milk', 'MILK'];
      final results = parser.parse(rawLines);
      expect(results.length, 1);
      expect(results[0].name, 'Milk');
    });

    test('should be case-insensitive when categorizing', () {
      final rawLines = ['mILk', 'CHICKEN'];
      final results = parser.parse(rawLines);
      expect(results[0].category, 'Dairy');
      expect(results[1].category, 'Meat');
    });

    test('should ignore very short single-character noise', () {
      final rawLines = ['A', 'B', 'C', 'Pizza'];
      final results = parser.parse(rawLines);
      expect(results.length, 1);
      expect(results[0].name, 'Pizza');
    });

    test('should handle extremely long item names', () {
      final longName = 'A' * 100;
      final results = parser.parse([longName]);
      expect(results[0].name.length, 100);
    });
  });
}
