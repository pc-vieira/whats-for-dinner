import '../models/scanned_item.dart';

/// Parses raw OCR text lines from a grocery receipt into structured
/// [ScannedItem] objects, filtering out noise (prices, totals, headers)
/// and auto-assigning a food category to each item.
///
/// Satisfies Acceptance Test 3: automatic categorization.
class ReceiptParserService {
  // ── Category keyword map ──────────────────────────────────────────
  // Each category maps to a list of lowercase keywords. The first
  // matching category wins.
  static const Map<String, List<String>> _categoryKeywords =
      <String, List<String>>{
        'Dairy': <String>[
          'milk',
          'cheese',
          'butter',
          'cream',
          'yogurt',
          'yoghurt',
          'iogurte',
          'whey',
          'quark',
          'kefir',
          'leite',
          'queijo',
          'manteiga',
          'nata',
        ],
        'Meat': <String>[
          'chicken',
          'beef',
          'pork',
          'lamb',
          'turkey',
          'bacon',
          'sausage',
          'ham',
          'steak',
          'mince',
          'veal',
          'frango',
          'carne',
          'presunto',
          'linguiça',
          'salsicha',
        ],
        'Fish & Seafood': <String>[
          'salmon',
          'tuna',
          'cod',
          'shrimp',
          'prawn',
          'fish',
          'tilapia',
          'sardine',
          'anchovy',
          'atum',
          'bacalhau',
          'salmão',
          'camarão',
        ],
        'Produce': <String>[
          'apple',
          'banana',
          'orange',
          'grape',
          'tomato',
          'lettuce',
          'spinach',
          'broccoli',
          'carrot',
          'onion',
          'garlic',
          'potato',
          'pepper',
          'cucumber',
          'avocado',
          'lemon',
          'maçã',
          'tomate',
          'alface',
          'cebola',
          'batata',
          'cenoura',
          'limão',
          'fruta',
          'legume',
          'verdura',
        ],
        'Bakery': <String>[
          'bread',
          'roll',
          'bun',
          'croissant',
          'baguette',
          'cake',
          'muffin',
          'pastry',
          'pão',
          'bolo',
          'torrada',
        ],
        'Beverages': <String>[
          'juice',
          'water',
          'soda',
          'cola',
          'beer',
          'wine',
          'coffee',
          'tea',
          'agua',
          'água',
          'sumo',
          'cerveja',
          'vinho',
          'café',
          'chá',
          'refrigerante',
        ],
        'Frozen': <String>[
          'frozen',
          'ice cream',
          'pizza',
          'gelado',
          'congelado',
        ],
        'Snacks': <String>[
          'chips',
          'crisp',
          'biscuit',
          'cookie',
          'chocolate',
          'candy',
          'sweets',
          'nuts',
          'popcorn',
          'bolachas',
        ],
        'Pantry': <String>[
          'rice',
          'pasta',
          'flour',
          'sugar',
          'salt',
          'oil',
          'vinegar',
          'sauce',
          'ketchup',
          'mustard',
          'arroz',
          'massa',
          'farinha',
          'açúcar',
          'sal',
          'azeite',
          'molho',
          'feijão',
          'lentilhas',
          'grão',
        ],
      };

  // ── Noise patterns to discard ─────────────────────────────────────
  // Lines matching any of these patterns are skipped — they are
  // store metadata, totals, VAT lines, etc.
  static final List<RegExp> _noisePatterns = <RegExp>[
    // Pure price lines: "3.49", "€1.99", "$ 2.00"
    RegExp(r'^[\$€£]?\s*\d+[.,]\d{2}\s*[\$€£]?$'),
    // Lines that are mostly digits/symbols (e.g. barcodes, dates)
    RegExp(r'^\d[\d\s\-/:]{4,}$'),
    // Common receipt header/footer keywords (case-insensitive)
    RegExp(
      r'(total|subtotal|tax|vat|iva|change|cash|card|visa|mastercard|'
      r'receipt|invoice|thank|obrigado|telef|nif|contribuinte|'
      r'desconto|discount|coupon|loyalty|pontos|points|fatura|'
      r'troco|pagamento|payment|ref\.|n[°º])',
      caseSensitive: false,
    ),
    // Very short lines (1–2 chars) — usually noise
    RegExp(r'^.{1,2}$'),
    // Lines that are purely symbols or punctuation
    RegExp(r'^[^\w]+$'),
    // Lines starting with * or # (common separator markers on receipts)
    RegExp(r'^[*#=\-_]{2,}'),
  ];

  /// Parses [rawLines] (output of [OcrService.extractLines]) into a
  /// list of [ScannedItem] objects with name, quantity, category, and
  /// source set to `'ocr'`.
  List<ScannedItem> parse(List<String> rawLines) {
    final List<ScannedItem> items = <ScannedItem>[];
    final Set<String> seen = <String>{};

    for (final String line in rawLines) {
      final String cleaned = _cleanLine(line);
      if (cleaned.isEmpty) continue;
      if (_isNoise(cleaned)) continue;

      // Extract quantity prefix like "2x " or "3 x "
      final RegExpMatch? qtyMatch = RegExp(
        r'^(\d+)\s*[xX]\s+',
      ).firstMatch(cleaned);
      String qty = '1';
      String name = cleaned;

      if (qtyMatch != null) {
        qty = qtyMatch.group(1) ?? '1';
        name = cleaned.substring(qtyMatch.end).trim();
      }

      // Strip trailing price that OCR bundled with the name
      // e.g. "Whole Milk 1.5L 1.49" → "Whole Milk 1.5L"
      name = _stripTrailingPrice(name);

      if (name.isEmpty) continue;

      // Normalise capitalisation
      name = _toTitleCase(name);

      // De-duplicate
      final String key = name.toLowerCase();
      if (seen.contains(key)) continue;
      seen.add(key);

      final String category = _categorise(name);

      items.add(
        ScannedItem(
          name: name,
          quantity: qty,
          category: category,
          source: 'ocr',
        ),
      );
    }

    return items;
  }

  // ── Private helpers ───────────────────────────────────────────────

  String _cleanLine(String line) {
    // Remove leading/trailing whitespace and collapse multiple spaces
    return line.trim().replaceAll(RegExp(r'\s{2,}'), ' ');
  }

  bool _isNoise(String line) {
    for (final RegExp pattern in _noisePatterns) {
      if (pattern.hasMatch(line)) return true;
    }
    return false;
  }

  /// Removes a trailing price token from a product name.
  /// e.g. "Semi-skimmed Milk 0.89" → "Semi-skimmed Milk"
  String _stripTrailingPrice(String text) {
    return text
        .replaceAll(RegExp(r'\s+[\$€£]?\d+[.,]\d{2}\s*[\$€£]?$'), '')
        .trim();
  }

  /// Simple title-case: capitalises the first letter of each word.
  String _toTitleCase(String text) {
    return text
        .split(' ')
        .map((String word) {
          if (word.isEmpty) return word;
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }

  /// Returns the first matching category for [name], or `'General'`.
  String _categorise(String name) {
    final String lower = name.toLowerCase();
    for (final MapEntry<String, List<String>> entry
        in _categoryKeywords.entries) {
      for (final String keyword in entry.value) {
        if (lower.contains(keyword)) {
          return entry.key;
        }
      }
    }
    return 'General';
  }
}
