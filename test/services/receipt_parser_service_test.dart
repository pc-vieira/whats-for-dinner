import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/services/receipt_parser_service.dart';
import 'package:whats_for_dinner/services/naive_bayes_classifier.dart';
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
      final List<String> lines = <String>['Kimchi', 'Tofu'];
      final List<ScannedItem> items = parser.parse(lines);

      expect(items.length, 2);
      expect(items[0].category, 'General');
      expect(items[1].category, 'General');
    });

    test('should filter out non-food items like cleaning products', () {
      final List<String> lines = <String>[
        'Milk',
        'Shampoo',
        'Detergent',
        'Bread',
        'Lightbulb',
        'Soap',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      // Only Milk and Bread should survive
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out address and phone lines', () {
      final List<String> lines = <String>[
        'Rua das Flores 123',
        'Av. Paulista 1000',
        'Telefone: 912345678',
        'Milk',
        'tel: 987654321',
        'Eggs',
        '123 Main Street',
        '742 Evergreen Terrace',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Eggs');
    });

    test('should filter out store names and department headers', () {
      final List<String> lines = <String>[
        'PINGO DOCE',
        'DAIRY',
        'Milk',
        'PRODUCE',
        'Apples',
        'Continente',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Apples');
    });

    test(
      'should filter out generic store-type words like Store and Market',
      () {
        final List<String> lines = <String>[
          'Store',
          'Milk',
          'Market',
          'Bread',
          'Shop',
        ];
        final List<ScannedItem> items = parser.parse(lines);
        expect(items.length, 2);
        expect(items[0].name, 'Milk');
        expect(items[1].name, 'Bread');
      },
    );

    test('should filter out city, state, and address lines', () {
      final List<String> lines = <String>[
        'San Diego, CA 92101',
        'Milk',
        'CA 92101',
        'Bread',
        '123 Main Street',
        'Eggs',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 3);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
    });

    test('should filter out column and table headers', () {
      final List<String> lines = <String>[
        'Item',
        'Milk',
        'Qty',
        'Bread',
        'Price',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out order and page metadata', () {
      final List<String> lines = <String>[
        'Order 1234',
        'Milk',
        'Page 1 of 1',
        'Bread',
        'Cashier: John',
        'Eggs',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 3);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
    });

    test('should filter out hash-number lines like #123', () {
      final List<String> lines = <String>['#123', 'Milk', '#4567', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out city/state without zip code (San Diego, CA)', () {
      final List<String> lines = <String>[
        'San Diego, CA',
        'Milk',
        'Lisbon, PT',
        'Bread',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out payment and transaction lines', () {
      final List<String> lines = <String>[
        'Milk',
        'VISA CREDIT',
        'Bread',
        'DEBITO',
        'MULTIBANCO',
        'Cartao Cliente 12345',
        'Butter',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 3);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Butter');
    });

    test('should filter out promotional and legal text', () {
      final List<String> lines = <String>[
        'Obrigado pela preferência',
        'Leve 3 Pague 2',
        'Milk',
        'Conserve a fatura',
        'IVA incluído',
        'Easter Eggs',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Easter Eggs');
    });

    test('should filter out email and URL lines', () {
      final List<String> lines = <String>[
        'Milk',
        'support@store.com',
        'www.continente.pt',
        'Bread',
        'https://www.store.pt/faq',
        'Eggs',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 3);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
    });

    test('should filter out time and reference number lines', () {
      final List<String> lines = <String>[
        'Milk',
        '14:30',
        'Ref: 123456',
        'Bread',
        'Nº 98765',
        'Eggs',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 3);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
    });

    test(
      'should preserve non-food false negatives (items with non-food-looking substrings but are actually food)',
      () {
        // "Butter" contains "tter" which looks like nothing dangerous, but
        // ensure words that merely contain non-food substrings are NOT filtered
        final List<String> lines = <String>[
          'Coconut Oil',
          'Canned Tuna',
          'Sparkling Water',
          'Almond Milk',
        ];
        final List<ScannedItem> items = parser.parse(lines);
        // "Coconut Oil" has "oil" in it - is "oil" a non-food keyword? No.
        // "Canned Tuna" - no match
        // "Sparkling Water" - "water" is in beverages category but let me check if "napkin" is in "Sparkling" - no
        // "Almond Milk" - "milk" is in dairy
        expect(items.length, 4);
      },
    );

    test('should handle a realistic receipt with mix of food and noise', () {
      final List<String> lines = <String>[
        'PINGO DOCE',
        'Rua das Flores 123, Lisboa',
        'NIF: 123456789',
        '---',
        'DAIRY',
        'Whole Milk 0.89',
        'Greek Yogurt 1.29',
        'Butter 0.99',
        'PRODUCE',
        'Bananas 1.49',
        'Apples 2.29',
        'MEAT',
        'Chicken Breast 4.99',
        '---',
        'TOTAL 12.94',
        'VISA CREDIT',
        'IVA 23%',
        'Obrigado pela preferência',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 6);
      expect(items[0].name, 'Whole Milk');
      expect(items[0].category, 'Dairy');
      expect(items[1].name, 'Greek Yogurt');
      expect(items[1].category, 'Dairy');
      expect(items[2].name, 'Butter');
      expect(items[3].name, 'Bananas');
      expect(items[3].category, 'Produce');
      expect(items[4].name, 'Apples');
      expect(items[4].category, 'Produce');
      expect(items[5].name, 'Chicken Breast');
      expect(items[5].category, 'Meat');
    });

    test(
      'should not filter food items whose name contains noise substrings',
      () {
        // "cashews" contains "cash", "cardamom" contains "card",
        // "oliva" contains "iva" — but these are food, not noise
        final List<String> lines = <String>['Cashews', 'Cardamom', 'Oliva Oil'];
        final List<ScannedItem> items = parser.parse(lines);
        expect(items.length, 3);
        expect(items[0].name, 'Cashews');
        expect(items[1].name, 'Cardamom');
        expect(items[2].name, 'Oliva Oil');
      },
    );

    test('should filter out weight measurement lines', () {
      final List<String> lines = <String>[
        '0.450 kg',
        'Milk',
        '450g',
        'Bread',
        '1.5 lb',
        'Eggs',
        '500 ml',
        'Butter',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 4);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
      expect(items[3].name, 'Butter');
    });

    test('should filter out date-labeled lines', () {
      final List<String> lines = <String>[
        'Data: 19/05/2026',
        'Milk',
        'Date: 2026-05-19',
        'Bread',
        'Emissão: 19/05/2026',
        'Eggs',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 3);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
    });

    test('should filter out item and article count lines', () {
      final List<String> lines = <String>[
        'Items: 12',
        'Milk',
        'Artigos: 5',
        'Bread',
        'Item count 8',
        'Eggs',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 3);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
    });

    test('should filter out time label and weight label lines', () {
      final List<String> lines = <String>[
        'Hora: 12:30',
        'Milk',
        'Peso: 0.450 kg',
        'Bread',
        'Time: 14:30',
        'Eggs',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 3);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
    });

    test('should filter out CAE business code lines', () {
      final List<String> lines = <String>[
        'CAE 12345',
        'Milk',
        'CAE: 67890',
        'Bread',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out international store names', () {
      final List<String> lines = <String>[
        'WALMART',
        'Milk',
        'Target',
        'Bread',
        'Costco',
        'Eggs',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 3);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
    });

    test(
      'should filter out Portuguese receipt metadata (Lote, Cliente, etc.)',
      () {
        final List<String> lines = <String>[
          'Lote AB123',
          'Milk',
          'Cliente 98765',
          'Bread',
          'Funcionario Joao',
          'Eggs',
          'Balcao 3',
          'Butter',
        ];
        final List<ScannedItem> items = parser.parse(lines);
        expect(items.length, 4);
        expect(items[0].name, 'Milk');
        expect(items[1].name, 'Bread');
        expect(items[2].name, 'Eggs');
        expect(items[3].name, 'Butter');
      },
    );

    test('should filter out pure digit lines like PLU codes', () {
      final List<String> lines = <String>['4011', 'Milk', '94011', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out barcodes with embedded quotes', () {
      final List<String> lines = <String>[
        '"12345"78',
        'Milk',
        "12345'6789",
        'Bread',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out phone numbers without prefix', () {
      final List<String> lines = <String>[
        '(217) 555-1234',
        'Milk',
        '555-123-4567',
        'Bread',
        '+351 912 345 678',
        'Eggs',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 3);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
    });

    test('should filter out additional department headers', () {
      final List<String> lines = <String>[
        'GROCERY',
        'Milk',
        'CANNED',
        'Bread',
        'CONDIMENTS',
        'Eggs',
        'SAUCES',
        'Butter',
        'INTERNATIONAL',
        'Cheese',
        'ETHNIC',
        'Yogurt',
        'VEGAN',
        'GLUTEN FREE',
        'HEALTH',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      // All department headers should be filtered, leaving only food items
      expect(items.length, 6);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
      expect(items[3].name, 'Butter');
      expect(items[4].name, 'Cheese');
      expect(items[5].name, 'Yogurt');
    });

    test('should filter out promotional savings lines', () {
      final List<String> lines = <String>[
        r'Save $5.00',
        'Milk',
        'You saved 3.00',
        'Bread',
        'You save 2.50',
        'Eggs',
        'Poupe 1.00',
        'Butter',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 4);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
      expect(items[3].name, 'Butter');
    });

    test('should filter out extended non-food items', () {
      final List<String> lines = <String>[
        'Milk',
        'Paper Towel',
        'Bread',
        'Toilet Paper',
        'Eggs',
        'Aluminum Foil',
        'Butter',
        'Hand Sanitizer',
        'Cheese',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 5);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
      expect(items[3].name, 'Butter');
      expect(items[4].name, 'Cheese');
    });

    test(
      'should filter out store/business name with reference number (e.g. Store #123)',
      () {
        final List<String> lines = <String>[
          'Store #123',
          'Milk',
          'Market 456',
          'Bread',
          'Cafe #789',
        ];
        final List<ScannedItem> items = parser.parse(lines);
        expect(items.length, 2);
        expect(items[0].name, 'Milk');
        expect(items[1].name, 'Bread');
      },
    );

    test(
      'should not filter Cafe Latte as noise (food product with cafe in name)',
      () {
        final List<String> lines = <String>['Cafe Latte 4.99', 'Milk'];
        final List<ScannedItem> items = parser.parse(lines);
        expect(items.length, 2);
        expect(items[0].name, 'Cafe Latte');
        expect(items[1].name, 'Milk');
      },
    );

    test('should reject address-label lines that slip through patterns', () {
      final List<String> lines = <String>[
        'Address: Lorem Lpsum',
        'Milk',
        'Shop name',
        'Bread',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out standalone color words like Green', () {
      final List<String> lines = <String>['Green', 'Milk', 'Red', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should keep food items that contain color words (Green Beans)', () {
      final List<String> lines = <String>['Green Beans', 'Milk'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Green Beans');
      expect(items[1].name, 'Milk');
    });

    test('should filter out Super Market as noise', () {
      final List<String> lines = <String>['Super Market', 'Milk', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should extract quantity from N Name format (like 1 Apple)', () {
      final List<String> lines = <String>['1 Apple', '2 Bananas', '3 Oranges'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 3);
      expect(items[0].name, 'Apple');
      expect(items[0].quantity, '1');
      expect(items[1].name, 'Bananas');
      expect(items[1].quantity, '2');
      expect(items[2].name, 'Oranges');
      expect(items[2].quantity, '3');
    });

    test(
      'should filter out OCR typos of noise words via fuzzy matching (Supemarket)',
      () {
        final List<String> lines = <String>['Supemarket', 'Milk', 'Bread'];
        final List<ScannedItem> items = parser.parse(lines);
        expect(items.length, 2);
        expect(items[0].name, 'Milk');
        expect(items[1].name, 'Bread');
      },
    );

    test('should filter out store names with article (The Shop)', () {
      final List<String> lines = <String>['The Shop', 'Milk', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out expiry date data lines (Exp Data **/**)', () {
      final List<String> lines = <String>['Exp Data **/**', 'Milk', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out payment reference lines (pmref/seq #140)', () {
      final List<String> lines = <String>['pmref/seq #140', 'Milk', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out terminal info lines (Term=001 lc-cc)', () {
      final List<String> lines = <String>['Term=001 lc-cc', 'Milk', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out cashier name lines (H, Stephie)', () {
      final List<String> lines = <String>['H, Stephie', 'Milk', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out terminal info with OCR typo (Tern=001)', () {
      final List<String> lines = <String>['Tern=001', 'Milk', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out authorization reference lines (Auth #140)', () {
      final List<String> lines = <String>['Auth #140', 'Milk', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out hash-prefixed address lines (#465 S Arroyo)', () {
      final List<String> lines = <String>['#465 S Arroyo', 'Milk', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out EPS sequence lines (Eps Sequence)', () {
      final List<String> lines = <String>['Eps Sequence', 'Milk', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out cashier name with dot (H.stephie)', () {
      final List<String> lines = <String>['H.stephie', 'Milk', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out terminal variant with equals (Ic=cc)', () {
      final List<String> lines = <String>['Ic=cc', 'Milk', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test('should filter out standalone Purchase line', () {
      final List<String> lines = <String>['Purchase', 'Milk', 'Bread'];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 2);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
    });

    test(
      'should handle a comprehensive realistic receipt with all noise types',
      () {
        final List<String> lines = <String>[
          'WALMART',
          '742 Evergreen Terrace',
          'San Diego, CA 92101',
          'CA 92101',
          'Phone: 555-1234',
          'www.walmart.com',
          '---',
          '#12345',
          'Data: 19/05/2026',
          'Hora: 14:30',
          'Lote A123',
          'DAIRY',
          'Whole Milk 3.49',
          'Greek Yogurt 4.29',
          'Cardamom 2.99',
          'PRODUCE',
          'Cashews 5.49',
          'Organic Bananas 1.49',
          'MEAT',
          'Chicken Breast 7.99',
          '---',
          'Items: 8',
          'TOTAL 29.73',
          'VISA CREDIT',
          'IVA 23%',
          'Obrigado pela preferência',
        ];
        final List<ScannedItem> items = parser.parse(lines);
        // Expected food items: Whole Milk, Greek Yogurt, Cardamom,
        //                     Cashews, Organic Bananas, Chicken Breast
        expect(items.length, 6);
        expect(items[0].name, 'Whole Milk');
        expect(items[0].category, 'Dairy');
        expect(items[1].name, 'Greek Yogurt');
        expect(items[1].category, 'Dairy');
        expect(items[2].name, 'Cardamom');
        expect(items[2].category, 'General');
        expect(items[3].name, 'Cashews');
        expect(items[3].category, 'General');
        expect(items[4].name, 'Organic Bananas');
        expect(items[4].category, 'Produce');
        expect(items[5].name, 'Chicken Breast');
        expect(items[5].category, 'Meat');
      },
    );

    test('withClassifier factory creates a parser with seeded classifier', () {
      final ReceiptParserService p = ReceiptParserService.withClassifier();
      expect(p.classifier, isNotNull);
      expect(p.classifier!.hasSufficientData, true);

      // The classifier should help classify known food vs noise
      final double foodProb = p.classifier!.foodProbability('Milk');
      expect(foodProb, greaterThan(0.5));
      final double noiseProb = p.classifier!.foodProbability('Total');
      expect(noiseProb, lessThan(0.5));
    });

    test('classifier is used when confident (food)', () {
      final NaiveBayesClassifier c = NaiveBayesClassifier();
      // Train heavily on food words
      for (int i = 0; i < 10; i++) {
        c.train('milk', true);
        c.train('bread', true);
        c.train('chicken', true);
      }
      // Train lightly on noise
      c.train('total', false);
      c.train('cash', false);

      final ReceiptParserService p = ReceiptParserService(classifier: c);
      final List<ScannedItem> items = p.parse(<String>['Milk', 'Total']);
      expect(items.length, 1);
      expect(items[0].name, 'Milk');
    });

    test('classifier is used when confident (noise)', () {
      final NaiveBayesClassifier c = NaiveBayesClassifier();
      // Train heavily on noise words
      for (int i = 0; i < 10; i++) {
        c.train('total', false);
        c.train('cash', false);
        c.train('card', false);
      }
      c.train('milk', true);

      final ReceiptParserService p = ReceiptParserService(classifier: c);
      final List<ScannedItem> items = p.parse(<String>['Total', 'Milk']);
      expect(items.length, 1);
      expect(items[0].name, 'Milk');
    });

    test('classifier defers to heuristic when uncertain', () {
      final NaiveBayesClassifier c = NaiveBayesClassifier();
      // Only a few examples — classifier won't be confident
      c.train('milk', true);
      c.train('total', false);

      final ReceiptParserService p = ReceiptParserService(classifier: c);
      // "Milk" has probability > 0.5 but may be < 0.7 threshold,
      // so heuristic should still catch it via category match
      final List<ScannedItem> items = p.parse(<String>['Milk']);
      expect(items.length, 1);
    });

    test('should filter out specific address typos and alphanumeric codes', () {
      final List<String> lines = <String>[
        '1500 First Aveae, Oshawa',
        'Milk',
        'Result',
        'Bread',
        'Reo1003',
        'Eggs',
      ];
      final List<ScannedItem> items = parser.parse(lines);
      expect(items.length, 3);
      expect(items[0].name, 'Milk');
      expect(items[1].name, 'Bread');
      expect(items[2].name, 'Eggs');
    });
  });
}
