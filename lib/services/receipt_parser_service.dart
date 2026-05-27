import 'package:flutter/foundation.dart';
import '../models/scanned_item.dart';
import 'naive_bayes_classifier.dart';
import 'tflite_classifier_service.dart';

/// Parses raw OCR text lines from a grocery receipt into structured
/// [ScannedItem] objects, filtering out noise (prices, totals, headers)
/// and auto-assigning a food category to each item.
///
/// Satisfies Acceptance Test 3: automatic categorization.
class ReceiptParserService {
  ReceiptParserService({
    NaiveBayesClassifier? classifier,
    TfliteClassifierService? tflite,
  }) : _classifier = classifier,
       _tflite = tflite;

  /// Creates a [ReceiptParserService] with a pre‑seeded Naive Bayes
  /// classifier that can improve over time via user corrections.
  factory ReceiptParserService.withClassifier() {
    final Set<String> foodKeywords = <String>{};
    for (final List<String> kws in _categoryKeywords.values) {
      foodKeywords.addAll(kws);
    }
    return ReceiptParserService(
      classifier: NaiveBayesClassifier.seeded(
        foodKeywords: foodKeywords,
        noiseVocabulary: _noiseVocabulary,
        noiseLabels: _noiseLabels,
      ),
    );
  }

  final NaiveBayesClassifier? _classifier;
  final TfliteClassifierService? _tflite;

  /// Exposes the internal classifier for external training/persistence.
  NaiveBayesClassifier? get classifier => _classifier;
  // Lazily-built set of all food keywords for noise-guard checks.
  static Set<String>? _allFoodKeywordsSet;

  static Set<String> _allFoodKeywords() {
    if (_allFoodKeywordsSet == null) {
      _allFoodKeywordsSet = <String>{};
      for (final List<String> kws in _categoryKeywords.values) {
        _allFoodKeywordsSet!.addAll(kws);
      }
    }
    return _allFoodKeywordsSet!;
  }

  // ── Category keyword map ──────────────────────────────────────────
  // Each category maps to a list of lowercase keywords. The first
  // matching category wins.
  static const Map<String, List<String>> _categoryKeywords =
      <String, List<String>>{
        'Dairy': <String>[
          'milk',
          'cheese',
          'cheddar',
          'mozzarella',
          'parmesan',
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
          'egg',
          'eggs',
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
          'lime',
          'grapefruit',
          'strawberry',
          'blueberry',
          'raspberry',
          'blackberry',
          'kiwi',
          'watermelon',
          'melon',
          'pear',
          'plum',
          'cherry',
          'peach',
          'mango',
          'pineapple',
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
          'chip',
          'crisp',
          'biscuit',
          'cookie',
          'chocolate',
          'candy',
          'sweets',
          'nuts',
          'popcorn',
          'cracker',
          'crackers',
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
      r'(total|subtotal|tax|vat|\biva\b|change|\bcash\b|\bcard\b|visa|mastercard|'
      r'receipt|invoice|thank|obrigado|telef|nif|contribuinte|'
      r'desconto|discount|coupon|loyalty|pontos|points|fatura|'
      r'purchase|'
      r'troco|pagamento|payment|ref\.|n[°º])',
      caseSensitive: false,
    ),
    // Very short lines (1–2 chars) — usually noise
    RegExp(r'^.{1,2}$'),
    // Lines that are purely symbols or punctuation
    RegExp(r'^[^\w]+$'),
    // Pure digit lines (4+ digits) — PLU codes, transaction numbers
    RegExp(r'^\d{4,}$'),
    // Lines starting with * or # (common separator markers on receipts)
    RegExp(r'^[*#=\-_]{2,}'),
    // ── Address / location lines ──────────────────────────────────
    // Lines starting with a known address prefix (e.g. "Rua das Flores 123")
    RegExp(
      r'^(rua|av\.?|avenida|travessa|largo|praça|alameda|estrada|'
      r'street|st\.|road|rd\.|drive|dr\.|lane|ln\.|'
      r'court|ct\.|place|pl\.|highway|hwy|boulevard|blvd|'
      r'avenue|ave\.|way|circle|cir\.|square|sq\.|'
      r'terrace|ter\.)\b',
      caseSensitive: false,
    ),
    // Lines starting with a house number (3+ digits) followed by a
    // street name and address suffix (lazy quantifier prevents matching
    // products like "1000 Island Dressing")
    RegExp(
      r'^\d{3,}\s+\w+(?:\s+\w+)*?\s+'
      r'(street|st\.?|road|rd\.?|'
      r'avenue|ave\.?|drive|dr\.?|lane|ln\.?|'
      r'court|ct\.?|place|pl\.?|highway|hwy|boulevard|blvd|'
      r'way|circle|cir\.?|square|sq\.?|terrace|ter\.?)\s*$',
      caseSensitive: false,
    ),
    // Address lines starting with a house number (e.g. "1500 First Aveae, Oshawa")
    RegExp(
      r'^\d{1,5}\s+.*\b(street|st|road|rd|avenue|ave|aveae|drive|dr|lane|ln|way|boulevard|blvd|highway|hwy|court|ct|square|sq|circle|cir|terrace|ter)\b',
      caseSensitive: false,
    ),
    // City, state / postcode lines e.g. "San Diego, CA 92101"
    RegExp(
      r'^\w+(?:\s+\w+)*,\s*[A-Z]{2}(?:\s+\d{4,5})?$',
      caseSensitive: false,
    ),
    // Standalone state / province abbreviation lines
    RegExp(r'^[A-Z]{2}\s+\d{4,5}$'),
    // Phone / telephone lines (with label prefix)
    RegExp(
      r'^(telefone|telemóvel|tel\.?|tm\.?|phone|ph\.?)\s*:?\s*\d',
      caseSensitive: false,
    ),
    // Generic phone number line (no prefix needed)
    // Matches lines that are entirely digits, spaces, hyphens, parens, dots
    // e.g. "(217) 555-1234", "555-123-4567", "+351 912 345 678"
    RegExp(r'^[\+]?\s*\(?\d[\d\s\-\(\)\.]{6,15}$'),
    // Email addresses
    RegExp(r'\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b'),
    // URLs
    RegExp(r'\b(https?://|www\.)\S+\b'),
    // Lines that are just a hash sign followed by digits (e.g. "#123")
    RegExp(r'^#\d+$'),
    // ── Document identifiers ──────────────────────────────────────
    // Standalone "FATURA", "RECIBO", "INVOICE", "TALÃO", etc.
    RegExp(
      r'^(fatura|recibo|factura|receipt|invoice|talão|talao|talhao|'
      r'nota\s+de\s+compra)\s*[:#]?\s*\d*$',
      caseSensitive: false,
    ),
    // Reference numbers: "Nº 12345", "Ref: 123", "Referência 456"
    RegExp(
      r'^(n[°º]|ref\.?|referência|referencia)\s*[:#]?\s*\d+',
      caseSensitive: false,
    ),
    // Payment / sequence references: "pmref/seq #140", "Ref. Seq #123"
    RegExp(r'\w*ref\s*[/]\s*\w+\s*#?\d+', caseSensitive: false),
    // Document / series identifiers
    RegExp(
      r'^(documento|doc\.?|série|serie|origina(l|is?))\b',
      caseSensitive: false,
    ),
    // ── Promotional text ──────────────────────────────────────────
    RegExp(
      r'^(leve|pague|promoção|promocao|oferta|compre|ganhe|'
      r'save\b|you\s+saved|you\s+save|poupe)',
      caseSensitive: false,
    ),
    // ── Column / table header lines ─────────────────────────────
    // Itemised-receipt column labels
    RegExp(
      r'^(item|description|qty|quantity|price|unit\s*price|'
      r'amount|total|code|sku|product|name)\s*$',
      caseSensitive: false,
    ),
    // ── Department / section / aisle headers ──────────────────────
    // Single-word category labels that appear as section dividers
    RegExp(
      r'^(dairy|produce|meat|poultry|seafood|bakery|deli|frozen|'
      r'beverages|snacks|pantry|household|organic|bulk|'
      r'wine|beer|liquor|'
      r'grocery|canned|condiments|sauces|international|ethnic|'
      r'vegan|gluten[- ]?free|health|'
      r'lacticínios|lacticinios|laticinios|talho|peixaria|padaria|pastelaria|'
      r'mercearia|bebidas|congelados|higiene|'
      r'frutas|legumes|verduras|horta)$',
      caseSensitive: false,
    ),
    // ── Common store names & generic business words (standalone) ──
    RegExp(
      r'^(continente|pingo\s+doce|lidl|aldi|auchan|intermarch[eé]|'
      r'makro|mercadao|mercado|spar|minipre[çc]o|'
      r'el\s*corte\s*ingl[eé]s|e\.?leclerc|carrefour|'
      r'walmart|target|costco|tesco|sainsbury|kroger|woolworths|'
      r'costo?op|asda|morrisons|waitrose|publix|safeway|'
      r'whole\s+foods|trader\s+joe|7[-\s]?eleven|'
      r'store|market|supermarket|shop|pharmacy|drugstore|'
      r'restaurant|cafe|diner|grill|bistro|super)$',
      caseSensitive: false,
    ),
    // Store / business name followed by a reference number
    // e.g. "Store #123", "Market 456", "Walmart 7890"
    RegExp(
      r'^(store|market|supermarket|shop|pharmacy|drugstore|'
      r'restaurant|cafe|diner|grill|bistro|'
      r'continente|pingo\s+doce|lidl|aldi|auchan|'
      r'walmart|target|costco|tesco|sainsbury|kroger|'
      r'7[-\s]?eleven)'
      r'\s*#?\s*\d+$',
      caseSensitive: false,
    ),
    // ── Payment / transaction terms ───────────────────────────────
    RegExp(
      r'^(d[eé]bito|cr[eé]dito|multibanco|mb\s*way|numerário|'
      r'cartão|cartao|cheque|vales|ticket)$',
      caseSensitive: false,
    ),
    // Store membership / loyalty card references
    RegExp(
      r'(cartão\s+(de\s+)?cliente|cartao\s+(de\s+)?cliente|'
      r'member|cartão\s+sócio|cartao\s+socio)',
      caseSensitive: false,
    ),
    // ── Time patterns ──────────────────────────────────────────────
    RegExp(r'^\d{1,2}[:h]\d{2}\s*(h|horas)?$'),
    // ── VAT / tax rate lines ───────────────────────────────────────
    RegExp(r'^[\w\s]+\s+\d+[.,]\d{2}\s*%$'),
    // ── Order / receipt metadata ────────────────────────────────
    RegExp(
      r'^(order|check|table|server|cashier|clerk|register|term|terminal|'
      r'opened|closed|opening|closing|'
      r'lote|cliente|funcion[aá]rio|balc[aã]o'
      r')\b',
      caseSensitive: false,
    ),
    // Page markers e.g. "Page 1 of 1", "P. 1/1"
    RegExp(r'^(page|p\.|pg\.)\s*\d+\s*(of|de|\/)\s*\d+$', caseSensitive: false),
    // ── Weight / measurement lines ──────────────────────────────────
    // e.g. "0.450 kg", "450g", "1.5 lb" (common on European receipts)
    RegExp(
      r'^\d+[.,]?\d{0,3}\s*'
      r'(kg|g|lbs?|lb|oz|ml|l|litros?|liters?)\s*$',
      caseSensitive: false,
    ),
    // ── Date-labeled lines ──────────────────────────────────────────
    // e.g. "Data: 19/05/2026", "Date: 2026-05-19"
    RegExp(
      r'^(data|date|data\s+de|emiss[aã]o|emitted|issued)\s*:?\s*\d',
      caseSensitive: false,
    ),
    // ── Item / article count lines ─────────────────────────────────
    // e.g. "Items: 12", "Items sold: 8", "Artigos: 5"
    RegExp(r'^(items?|articles?|artigos?)\b.*\d+', caseSensitive: false),
    // ── Time label lines ────────────────────────────────────────────
    // e.g. "Hora: 12:30", "Time: 14:30"
    RegExp(r'^(hora|hour|time|hora\s+de)\s*:?\s*\d', caseSensitive: false),
    // ── Weight label lines ──────────────────────────────────────────
    // e.g. "Peso: 0.450 kg", "Net weight 1.5 kg"
    RegExp(
      r'^(peso|weight|peso\s+l[ií]quido|net\s+weight)\s*:?\s*\d',
      caseSensitive: false,
    ),
    // ── Tax / business code lines ──────────────────────────────────
    // e.g. "CAE 12345" (business activity code), "NIF: 123456789"
    RegExp(r'^cae\s*:?\s*\d+', caseSensitive: false),
    // ── Hash-prefixed address / reference lines ───────────────────────
    // e.g. "#465 S Arroyo", "#123 Main St"
    RegExp(r'^#\d{3,}\s+\w+\s+\w+(?:\s+\w+)*$'),
    // ── Cashier / customer names (initial + dot/comma + surname) ─
    // e.g. "H, Stephie", "H.stephie", "H. Stephie", "H , Stephie", "J, Smith"
    RegExp(r'^[A-Za-z]\s*[.,]\s*[A-Za-z]+(?:\s+[A-Za-z]+)*$'),
    // ── Terminal info lines ──────────────────────────────────────────
    // e.g. "Term=001 lc-cc"
    RegExp(r'^term\b.*(?:lc|cc|id)\b', caseSensitive: false),
    // ── Legal / boilerplate footer text ────────────────────────────
    RegExp(
      r'(obrigado\s+pela\s+prefer[eê]ncia|obrigado\s+pela\s+preferencia|'
      r'volte\s+sempre|conserve\s+a\s+fatura|'
      r'n[aã]o\s+aceitamos\s+troca|'
      r'iva\s+inclu[ií]do|iva\s+incluido)',
      caseSensitive: false,
    ),
    // ── Alphanumeric reference codes / serials ────────────────────
    // e.g. "Reo1003", "TX99081", "1003Reo"
    RegExp(r'^[A-Za-z]+\d{3,}\w*$', caseSensitive: false),
    RegExp(r'^\d{3,}[A-Za-z]+\w*$', caseSensitive: false),
  ];

  // ── Non‑food keywords that should still be discarded ─────────────
  // Even if a line passes the noise-pattern checks, if its name
  // contains one of these keywords (case‑insensitive) it is treated
  // as a non‑food item and filtered out.
  static final List<RegExp> _nonFoodPatterns = <RegExp>[
    RegExp(
      r'\b(soap|detergent|shampoo|conditioner|toothpaste|'
      r'deodorant|bleach|cleaner|sponge|towel|tissue|napkin|'
      r'diaper|nappy|shaving|razor|'
      r'cat\s+food|dog\s+food|pet\s+food|pet\s+supplies|'
      r'litter|battery|light[-\s]?bulb|trash\s+bag|'
      r'paper\s+towels?|toilet\s+paper|toilet\s+tissue|'
      r'sanitary\s+pad|panty\s+liner|tampon|'
      r'mouthwash|floss|hand\s+sanitizer|'
      r'dish\s+soap|dishwasher|laundry|fabric\s+softener|'
      r'air\s+freshener|insect\s+repellent|repelente|'
      r'alumin[iu]m\s+foil|plastic\s+wrap|cling\s+film|'
      r'candle|candles|matches|charcoal|'
      r'baby\s+wipes|glass\s+cleaner|drain\s+cleaner|'
      r'sabonete|detergente|champô|xampu|amaciador|'
      r'pasta\s+de\s+dentes|desodorizante|'
      r'lixívia|limpador|esponja|toalha|lenço|'
      r'fralda|pilha|lâmpada|lampada|'
      r'papel\s+hig[iêé]nico|papel\s+higienico|'
      r'toalhitas|gel\s+desinfetante|'
      r'\balcool\b.*gel|sacos?\s+(do\s+)?lixo)\b',
      caseSensitive: false,
    ),
  ];

  // ── Heuristic food-likeness scorer ───────────────────────────────
  // Words that, when they start a line, indicate receipt metadata.
  // These are words that are NEVER part of a food product name.
  static const Set<String> _noiseLabels = <String>{
    'address', 'name',
    'item', 'items', 'article', 'artigos',
    'description', 'qty', 'quantity', 'price', 'unit', 'code', 'sku',
    'product',
    'total', 'subtotal', 'tax', 'vat', 'iva', 'change', 'cash', 'card',
    'receipt', 'invoice', 'fatura', 'recibo', 'talao', 'talão',
    'thank', 'thanks', 'obrigado',
    'date', 'data', 'time', 'hora',
    'phone', 'telefone', 'tel', 'email',
    'page', 'register', 'terminal', 'cashier', 'clerk', 'server',
    'table', 'order', 'check',
    'opened', 'closed',
    'weight', 'peso', 'lote', 'batch',
    'save', 'saved', 'special', 'sale', 'promo',
    'free', 'offer', 'coupon', 'discount', 'desconto', 'promoção',
    'promocao', 'oferta',
    'signature', 'manager', 'employee', 'funcionario',
    'cliente', 'loyalty', 'points', 'pontos',
    'store', 'market', 'shop', 'pharmacy', 'restaurant',
    'diner', 'grill', 'bistro', 'super',
    'the', 'exp', 'result', 'results',
    // Receipt metadata words that OCR often preserves as standalone tokens
    'status', 'savings', 'today', 'you', 'your',
  };

  /// Words that are NEVER part of a food product (used to detect
  /// lines where every word is noise).
  static const Set<String> _noiseVocabulary = <String>{
    'address', 'name', 'item', 'items', 'article', 'artigos',
    'description', 'qty', 'quantity', 'price', 'unit', 'code', 'sku',
    'product', 'total', 'subtotal', 'tax', 'vat', 'iva', 'change',
    'cash', 'card', 'receipt', 'invoice', 'fatura', 'recibo', 'talao',
    'talão', 'thank', 'thanks', 'obrigado', 'date', 'data', 'time',
    'hora', 'phone', 'telefone', 'tel', 'email', 'page', 'register',
    'terminal', 'cashier', 'clerk', 'server', 'table', 'order', 'check',
    'opened', 'closed', 'weight', 'peso', 'lote', 'batch', 'save',
    'saved', 'special', 'sale', 'promo', 'free', 'offer', 'coupon',
    'discount', 'desconto', 'promoção', 'promocao', 'oferta',
    'signature', 'manager', 'employee', 'funcionario', 'cliente',
    'loyalty', 'points', 'pontos', 'store', 'market', 'shop',
    'pharmacy', 'restaurant', 'diner', 'grill', 'bistro', 'super',
    'supermarket',
    'loja', 'nome', 'morada',
    // Common stop/connector words that appear on receipts but are never
    // part of a food product name
    'the', 'exp', 'ref', 'seq', 'term', 'auth', 'eps', 'sequence',
    'status', 'purchase', 'result', 'results',
    // Color words — standalone colors on receipts are section markers.
    // "orange" is deliberately excluded because it's a fruit food word.
    'green', 'red', 'blue', 'white', 'black', 'yellow',
    'purple', 'pink', 'brown', 'grey', 'gray',
    'gold', 'silver',
  };

  /// Returns `true` if [name] is likely to be a real food item
  /// (as opposed to receipt metadata that slipped through patterns).
  /// [hadPrice] should be `true` when a trailing price was found on the same
  /// line — real food items almost always have one.
  bool _isLikelyFood(String name, {bool hadPrice = false}) {
    // First, try TFLite (fixed model, not corrupted by user corrections).
    // TFLite serves as the final arbiter because the Naive Bayes classifier
    // can be corrupted by accumulated user corrections.
    double? tfliteProb;
    if (_tflite != null && _tflite.isAvailable) {
      tfliteProb = _tflite.predict(name);
      debugPrint(
        '[ReceiptParser] _isLikelyFood "$name" - TFLite prob: $tfliteProb',
      );
      if (tfliteProb >= 0.7) return true;
      if (tfliteProb <= 0.3) {
        // TFLite confident noise — check NB before rejecting
        if (_classifier != null && _classifier.hasSufficientData) {
          final double nbProb = _classifier.foodProbability(name);
          debugPrint(
            '[ReceiptParser] _isLikelyFood "$name" - NB prob: $nbProb (TFLite says noise)',
          );
          if (nbProb >= 0.7) return true; // NB overrides TFLite for food
        }
        return false;
      }
    }

    // If TFLite is unavailable or uncertain, use Naive Bayes
    if (_classifier != null && _classifier.hasSufficientData) {
      final double prob = _classifier.foodProbability(name);
      debugPrint('[ReceiptParser] _isLikelyFood "$name" - NB prob: $prob');
      if (prob <= 0.3) return false;
      if (prob >= 0.7) return true;
      // Uncertain — fall through to heuristic
    } else {
      debugPrint(
        '[ReceiptParser] _isLikelyFood "$name" - No ML classifiers active/available',
      );
    }

    final String lower = name.toLowerCase();
    final List<String> words = lower
        .split(RegExp(r'[\s,;:/.\-&]+'))
        .where((String w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return false;

    int score = 0;

    // Strong positive: matches a known food category
    if (_categorise(name) != 'General') score += 20;

    // Positive: multiple words
    if (words.length >= 2) score += 3;

    // Positive: mixed case (not all-caps noise)
    if (lower != name) score += 2;

    // Fuzzy noise detection: each word may be an OCR typo of a known noise word
    // (e.g. "Supemarket" → edit distance 1 from "supermarket").
    // Known food keywords are never matched as fuzzy noise (e.g. "rice"
    // has edit distance 1 from "price" but is a legitimate food word).
    final Set<String> foodWords = _allFoodKeywords();
    final List<bool> wordIsNoise = words
        .map(
          (String w) =>
              _noiseVocabulary.contains(w) ||
              (!foodWords.contains(w) && _fuzzyMatchNoise(w)),
        )
        .toList();
    final int noiseCount = wordIsNoise.where((bool b) => b).length;

    // Moderate positive: words that look like real food
    // (3+ chars, contain vowels, aren't noise, and are purely alphabetic)
    int foodLikeWords = 0;
    for (int i = 0; i < words.length; i++) {
      if (words[i].length >= 3 &&
          RegExp(r'[aeiouáéíóúàèìòùâêîôû]').hasMatch(words[i]) &&
          !wordIsNoise[i] &&
          RegExp(r'^[a-zA-Záéíóúàèìòùâêîôû]+$').hasMatch(words[i])) {
        foodLikeWords++;
      }
    }
    if (foodLikeWords >= 2) score += 5;
    if (foodLikeWords == 1) score += 2;

    // Strong negative: all-caps with no food-like words (likely a header)
    if (name == name.toUpperCase() && name.length > 3 && foodLikeWords == 0) {
      score -= 12;
    }

    // Strong negative: first word is a known receipt label
    // (e.g. "Address: Lorem", "Store: Name")
    if (words.isNotEmpty && _noiseLabels.contains(words.first)) score -= 15;

    // Strong negative: every single word is noise
    if (words.isNotEmpty && wordIsNoise.every((bool b) => b)) score -= 25;

    // Negative: at least half the words are noise (when no food-like words)
    if (foodLikeWords == 0 && noiseCount >= words.length / 2) score -= 8;

    // Negative: no category match and no food-like words
    if (_categorise(name) == 'General' && foodLikeWords == 0) {
      score -= 15;
    }

    // Negative: no price on this line + no category match + no food-like words
    // → this is receipt metadata, not a food item
    if (!hadPrice && _categorise(name) == 'General' && foodLikeWords == 0) {
      score -= 12;
    }

    debugPrint(
      '[ReceiptParser] _isLikelyFood "$name" - Heuristic score: $score (foodLikeWords: $foodLikeWords)',
    );
    return score > 0;
  }

  /// Returns `true` if [word] is within edit distance 1 of a noise‑
  /// vocabulary entry, catching OCR typos like "Supemarket" → "supermarket".
  bool _fuzzyMatchNoise(String word) {
    // Skip very short words — edit distance on <4 chars is too ambiguous
    if (word.length < 4) return false;
    final List<String> candidates = _noiseVocabulary
        .where((String n) => (n.length - word.length).abs() <= 1)
        .toList();
    for (final String noise in candidates) {
      if (_levenshtein(word, noise) <= 1) return true;
    }
    return false;
  }

  /// Classic Levenshtein edit distance (two‑row DP, O(n·m)).
  int _levenshtein(String a, String b) {
    if (a.length < b.length) {
      final String tmp = a;
      a = b;
      b = tmp;
    }
    if (b.isEmpty) return a.length;

    List<int> prev = List<int>.generate(b.length + 1, (int i) => i);
    List<int> curr = List<int>.filled(b.length + 1, 0);

    for (int i = 0; i < a.length; i++) {
      curr[0] = i + 1;
      for (int j = 0; j < b.length; j++) {
        final int cost = a[i] == b[j] ? 0 : 1;
        curr[j + 1] = <int>[
          curr[j] + 1,
          prev[j + 1] + 1,
          prev[j] + cost,
        ].reduce((int x, int y) => x < y ? x : y);
      }
      final List<int> tmp = prev;
      prev = curr;
      curr = tmp;
    }

    return prev[b.length];
  }

  /// Parses [rawLines] (output of [OcrService.extractLines]) into a
  /// list of [ScannedItem] objects with name, quantity, category, and
  /// source set to `'ocr'`.
  List<ScannedItem> parse(List<String> rawLines) {
    debugPrint(
      '[ReceiptParser] parse called with ${rawLines.length} lines: $rawLines',
    );
    final List<ScannedItem> items = <ScannedItem>[];
    final Set<String> seen = <String>{};

    for (final String line in rawLines) {
      final String cleaned = _cleanLine(line);
      if (cleaned.isEmpty) {
        debugPrint('[ReceiptParser] Cleaned line is empty for: "$line"');
        continue;
      }
      if (_isNoise(cleaned)) {
        debugPrint('[ReceiptParser] Skipped as noise: "$cleaned"');
        continue;
      }

      // Extract quantity prefix like "2x Milk", "3 x Bread", or "1 Apple"
      final RegExpMatch? qtyMatch =
          RegExp(r'^(\d+)\s*[xX]\s+').firstMatch(cleaned) ??
          RegExp(r'^(\d{1,2})\s+(?=[A-Za-z])').firstMatch(cleaned);
      String qty = '1';
      String name = cleaned;

      if (qtyMatch != null) {
        qty = qtyMatch.group(1) ?? '1';
        name = cleaned.substring(qtyMatch.end).trim();
      }

      // Strip trailing price that OCR bundled with the name
      // e.g. "Whole Milk 1.5L 1.49" → "Whole Milk 1.5L"
      final String nameBeforeStrip = name;
      name = _stripTrailingPrice(name);
      final bool hadPrice = name != nameBeforeStrip;

      if (name.isEmpty) {
        debugPrint(
          '[ReceiptParser] Name is empty after price strip: "$nameBeforeStrip"',
        );
        continue;
      }

      // Strip parenthetical content (PLU codes, weights, qualifiers)
      // and trailing unit/measurement words that confuse the classifier
      name = _stripNameExtras(name);

      if (name.isEmpty) {
        debugPrint(
          '[ReceiptParser] Name is empty after extra strip: "$nameBeforeStrip"',
        );
        continue;
      }

      // Heuristic: reject lines that don't look like food
      if (!_isLikelyFood(name, hadPrice: hadPrice)) {
        debugPrint(
          '[ReceiptParser] Skipped as not likely food: "$name" (hadPrice: $hadPrice)',
        );
        continue;
      }

      // Reject non‑food items (cleaning, toiletries, pet supplies, …)
      if (_isNonFood(name)) {
        debugPrint('[ReceiptParser] Skipped as non-food: "$name"');
        continue;
      }

      // Normalise capitalisation
      name = _toTitleCase(name);

      // De-duplicate
      final String key = name.toLowerCase();
      if (seen.contains(key)) {
        debugPrint('[ReceiptParser] Skipped as duplicate: "$name"');
        continue;
      }
      seen.add(key);

      final String category = _categorise(name);
      debugPrint(
        '[ReceiptParser] Successfully parsed item: "$name" (qty: $qty, cat: $category)',
      );

      items.add(
        ScannedItem(
          name: name,
          quantity: qty,
          category: category,
          source: 'ocr',
        ),
      );
    }

    debugPrint('[ReceiptParser] parse completed. Found ${items.length} items.');
    return items;
  }

  // ── Private helpers ───────────────────────────────────────────────

  String _cleanLine(String line) {
    // Remove leading/trailing whitespace, collapse multiple spaces,
    // and strip quote characters that OCR sometimes injects into barcodes
    String result = line
        .trim()
        .replaceAll(RegExp('["\']'), '')
        .replaceAll(RegExp(r'\s{2,}'), ' ');
    // Strip trailing colon/semicolon — these are receipt formatting artifacts,
    // never part of a product name (e.g. "Status:" → "Status")
    if (result.endsWith(':') || result.endsWith(';')) {
      result = result.substring(0, result.length - 1).trim();
    }
    return result;
  }

  bool _isNoise(String line) {
    for (final RegExp pattern in _noisePatterns) {
      if (pattern.hasMatch(line)) return true;
    }
    return false;
  }

  /// Returns `true` if [name] matches a known non‑food product.
  bool _isNonFood(String name) {
    for (final RegExp pattern in _nonFoodPatterns) {
      if (pattern.hasMatch(name)) return true;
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

  /// Strips parenthetical content (PLU codes, weights, qualifiers) and
  /// trailing unit/measurement words that confuse the ML classifier.
  /// e.g. "Organic Bananas (PLU 4011)" → "Organic Bananas"
  ///      "2% Milk - Gallon" → "2% Milk"
  ///      "Fresh Ground Coffee 120z" → "Fresh Ground Coffee"
  String _stripNameExtras(String name) {
    // Remove parenthetical content: (PLU 4011), (Organic), etc.
    name = name.replaceAll(RegExp(r'\([^)]*\)'), '').trim();
    // Remove trailing unit/measurement words (case-insensitive)
    name = name.replaceAll(
      RegExp(
        r'\s+(gallon|gal\.?|oz\b|ounce|pound|lbs?|lb\b|kg\b|g\b|ml\b|'
        r'liters?|litros?|pack|pk|each|ea)\s*$',
        caseSensitive: false,
      ),
      '',
    );
    // Strip trailing dash-separated qualifiers: " - Gallon" → ""
    name = name.replaceAll(RegExp(r'\s*[-–]+\s*\w+\s*$'), '').trim();
    // Strip trailing digit-letter patterns like "12oz", "120z" (OCR typo)
    name = name
        .replaceAll(
          RegExp(
            r'\s+\d+(?:oz|lb|lbs|kg|g|ml|l|pk|ct|ea|z)\s*$',
            caseSensitive: false,
          ),
          '',
        )
        .trim();
    // Final cleanup of leftover trailing punctuation/dashes
    name = name.replaceAll(RegExp(r'[-–:,;]\s*$'), '').trim();
    return name;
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
