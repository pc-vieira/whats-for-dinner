import 'dart:math';

/// Lightweight Naive Bayes classifier for binary food‑vs‑noise classification.
///
/// Uses character n‑grams (2‑ to 4‑grams) + word unigrams + structural
/// synthetic features with Laplace smoothing.  Pure Dart — zero native
/// dependencies, microsecond inference, ~100‑200 KB serialized.
///
/// The character n‑gram stream naturally handles OCR typos because
/// "Chcken" and "Chicken" share most trigrams even though they share
/// zero whole‑word tokens.
class NaiveBayesClassifier {
  NaiveBayesClassifier();

  factory NaiveBayesClassifier.fromJson(Map<String, dynamic> json) {
    final NaiveBayesClassifier c = NaiveBayesClassifier();
    final Map<String, dynamic> rawCounts =
        json['counts'] as Map<String, dynamic>;
    c._counts = rawCounts.map<String, Map<String, int>>((String k, dynamic v) {
      final Map<String, dynamic> vals = v as Map<String, dynamic>;
      return MapEntry<String, Map<String, int>>(k, <String, int>{
        'food': vals['food'] as int,
        'noise': vals['noise'] as int,
      });
    });
    c._foodTotal = json['foodTotal'] as int;
    c._noiseTotal = json['noiseTotal'] as int;
    return c;
  }

  /// Creates a classifier pre‑seeded with known food/noise words from the
  /// existing rule‑based lists so it is usable immediately without
  /// requiring user‑provided labels.
  factory NaiveBayesClassifier.seeded({
    required Set<String> foodKeywords,
    required Set<String> noiseVocabulary,
    required Set<String> noiseLabels,
  }) {
    final NaiveBayesClassifier c = NaiveBayesClassifier();

    for (final String kw in foodKeywords) {
      for (int i = 0; i < 5; i++) {
        c.train(kw, true);
      }
    }

    final Set<String> allNoise = <String>{...noiseVocabulary, ...noiseLabels};
    for (final String w in allNoise) {
      if (w.length >= 2) {
        for (int i = 0; i < 5; i++) {
          c.train(w, false);
        }
      }
    }

    return c;
  }

  Map<String, Map<String, int>> _counts = <String, Map<String, int>>{};
  int _foodTotal = 0;
  int _noiseTotal = 0;

  static const double _alpha = 1.0;

  int get totalExamples => _foodTotal + _noiseTotal;

  /// Returns `true` once we have enough seed + user data to make reliable
  /// predictions (currently 10+ examples).
  bool get hasSufficientData => _foodTotal + _noiseTotal >= 10;

  // ── Training ──────────────────────────────────────────────────────

  /// Train (or update) the classifier with one labeled example.
  void train(String text, bool isFood) {
    final List<String> features = _extractFeatures(text);
    if (isFood) {
      _foodTotal++;
    } else {
      _noiseTotal++;
    }
    for (final String f in features) {
      _counts.putIfAbsent(f, () => <String, int>{'food': 0, 'noise': 0});
      if (isFood) {
        _counts[f]!['food'] = (_counts[f]!['food']!) + 1;
      } else {
        _counts[f]!['noise'] = (_counts[f]!['noise']!) + 1;
      }
    }
  }

  // ── Inference ─────────────────────────────────────────────────────

  /// Returns the probability (0.0 – 1.0) that [text] describes a food item.
  double foodProbability(String text) {
    if (totalExamples == 0) return 0.5;

    final List<String> features = _extractFeatures(text);
    final int vocabSize = _counts.length;

    double logProbFood = log(_foodTotal / totalExamples);
    double logProbNoise = log(_noiseTotal / totalExamples);

    for (final String f in features) {
      final int foodCount = _counts[f]?['food'] ?? 0;
      final int noiseCount = _counts[f]?['noise'] ?? 0;

      logProbFood += log(
        (foodCount + _alpha) / (_foodTotal + _alpha * vocabSize),
      );
      logProbNoise += log(
        (noiseCount + _alpha) / (_noiseTotal + _alpha * vocabSize),
      );
    }

    final double maxLog = max(logProbFood, logProbNoise);
    logProbFood -= maxLog;
    logProbNoise -= maxLog;

    final double probFood = exp(logProbFood);
    final double probNoise = exp(logProbNoise);
    return probFood / (probFood + probNoise);
  }

  /// Returns `true` if [text] is classified as food (above [threshold]).
  bool classify(String text, {double threshold = 0.5}) {
    return foodProbability(text) > threshold;
  }

  // ── Feature extraction ────────────────────────────────────────────

  /// Extracts features from [text]: word unigrams, character n‑grams
  /// (2‑ to 4‑grams), and structural synthetic tokens.
  List<String> _extractFeatures(String text) {
    final Set<String> features = <String>{};

    // ── Word unigrams ──────────────────────────────────────────────
    features.addAll(_tokenize(text));

    // ── Character n-grams (2, 3, 4) ────────────────────────────────
    features.addAll(_extractCharNgrams(text, minN: 2, maxN: 4));

    // ── Structural synthetic features ──────────────────────────────
    if (text.contains(RegExp(r'[A-Z]'))) features.add('__UPPERCASE__');
    if (text == text.toUpperCase() && text.length > 2) {
      features.add('__ALL_CAPS__');
    }
    if (RegExp(r'[=#%@&]').hasMatch(text)) features.add('__HAS_SYMBOL__');
    if (RegExp(r'\d{3,}').hasMatch(text)) features.add('__HAS_MANY_DIGITS__');
    if (RegExp(r'\d').hasMatch(text)) features.add('__HAS_DIGITS__');
    if (text.split(RegExp(r'\s+')).length >= 3) features.add('__MULTI_WORD__');

    final int totalChars = text.length;
    final int alphaChars = text
        .replaceAll(RegExp(r'[^a-zA-Záéíóúàèìòùâêîôû]'), '')
        .length;
    final double alphaRatio = totalChars > 0 ? alphaChars / totalChars : 0;
    if (alphaRatio > 0.8) features.add('__HIGH_ALPHA__');
    if (alphaRatio < 0.3) features.add('__LOW_ALPHA__');

    return features.toList();
  }

  /// Splits [text] into lowercase word tokens (2+ chars).
  List<String> _tokenize(String text) {
    return text
        .toLowerCase()
        .split(RegExp(r'[\s,;:/.&\-()]+'))
        .where((String w) => w.isNotEmpty && w.length >= 2)
        .toList();
  }

  /// Extracts character n‑grams from [text] (whitespace → `_`).
  List<String> _extractCharNgrams(String text, {int minN = 2, int maxN = 4}) {
    final String cleaned = text.toLowerCase().replaceAll(RegExp(r'\s'), '_');
    final List<String> ngrams = <String>[];
    for (int n = minN; n <= maxN; n++) {
      for (int i = 0; i <= cleaned.length - n; i++) {
        ngrams.add(cleaned.substring(i, i + n));
      }
    }
    return ngrams;
  }

  // ── Serialization ─────────────────────────────────────────────────

  /// Serialises only the user‑correction examples (not seed data) so the
  /// classifier can be reconstructed by seeding then replaying corrections.
  Map<String, dynamic> toJson() => <String, dynamic>{
    'counts': _counts.map(
      (String k, Map<String, int> v) => MapEntry<String, dynamic>(
        k,
        <String, int>{'food': v['food']!, 'noise': v['noise']!},
      ),
    ),
    'foodTotal': _foodTotal,
    'noiseTotal': _noiseTotal,
  };

  /// Captures the *difference* between this classifier and a freshly‑seeded
  /// one: a list of user‑provided corrections that should be replayed on top
  /// of a newly seeded base.
  ///
  /// Noise deltas are capped at 2 per feature to prevent accumulated
  /// corrections from overwhelming seed data.
  List<Map<String, dynamic>> collectCorrections(NaiveBayesClassifier seed) {
    final List<Map<String, dynamic>> corrections = <Map<String, dynamic>>[];
    // Compute per‑feature delta between current state and seed
    for (final MapEntry<String, Map<String, int>> entry in _counts.entries) {
      final Map<String, int>? seedCounts = seed._counts[entry.key];
      final int foodDelta = entry.value['food']! - (seedCounts?['food'] ?? 0);
      final int noiseDelta =
          (entry.value['noise']! - (seedCounts?['noise'] ?? 0)).clamp(0, 2);
      if (foodDelta > 0 || noiseDelta > 0) {
        corrections.add(<String, dynamic>{
          'f': entry.key,
          'fd': foodDelta,
          'nd': noiseDelta,
        });
      }
    }
    // Also store the example‑count delta (capped at 20)
    final int foodExDelta = (_foodTotal - seed._foodTotal).clamp(0, 20);
    final int noiseExDelta = (_noiseTotal - seed._noiseTotal).clamp(0, 20);
    if (foodExDelta > 0 || noiseExDelta > 0 || corrections.isNotEmpty) {
      corrections.add(<String, dynamic>{
        'meta': true,
        'fd': foodExDelta,
        'nd': noiseExDelta,
      });
    }
    return corrections;
  }

  /// Applies delta‑style corrections (from [collectCorrections]) on top of
  /// [this] (already‑seeded) classifier.
  ///
  /// Noise deltas are capped at 2 per feature to prevent accumulated
  /// corrections from overwhelming the seed data (a single accidental
  /// removal should not un‑train a food word permanently).
  void applyCorrections(List<Map<String, dynamic>> corrections) {
    int totalFd = 0, totalNd = 0;
    for (final Map<String, dynamic> c in corrections) {
      if (c['meta'] == true) {
        totalFd += (c['fd'] as int?) ?? 0;
        totalNd += (c['nd'] as int?) ?? 0;
      } else {
        final String feature = c['f'] as String;
        final int fd = (c['fd'] as int?) ?? 0;
        final int nd = (c['nd'] as int?) ?? 0;
        _counts.putIfAbsent(
          feature,
          () => <String, int>{'food': 0, 'noise': 0},
        );
        _counts[feature]!['food'] = _counts[feature]!['food']! + fd;
        // Cap noise per feature at 2 to prevent corruption
        _counts[feature]!['noise'] =
            _counts[feature]!['noise']! + nd.clamp(0, 2);
      }
    }
    // Cap total correction examples at 20
    _foodTotal += totalFd.clamp(0, 20);
    _noiseTotal += totalNd.clamp(0, 20);
  }
}
