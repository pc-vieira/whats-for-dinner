import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/services/naive_bayes_classifier.dart';

void main() {
  group('NaiveBayesClassifier', () {
    test('classifies seeded food words as food', () {
      final NaiveBayesClassifier c = NaiveBayesClassifier.seeded(
        foodKeywords: <String>{'milk', 'bread', 'chicken'},
        noiseVocabulary: <String>{'total', 'cash', 'card'},
        noiseLabels: <String>{'store', 'name'},
      );

      expect(c.foodProbability('Milk'), greaterThan(0.5));
      expect(c.foodProbability('Bread'), greaterThan(0.5));
      expect(c.foodProbability('Chicken'), greaterThan(0.5));
    });

    test('classifies seeded noise words as noise', () {
      final NaiveBayesClassifier c = NaiveBayesClassifier.seeded(
        foodKeywords: <String>{'milk', 'bread'},
        noiseVocabulary: <String>{'total', 'cash', 'card'},
        noiseLabels: <String>{'store', 'name'},
      );

      expect(c.foodProbability('Total'), lessThan(0.5));
      expect(c.foodProbability('Cash'), lessThan(0.5));
      expect(c.foodProbability('Card'), lessThan(0.5));
    });

    test('improves with more training data', () {
      final NaiveBayesClassifier c = NaiveBayesClassifier();

      // Initially uncertain
      expect(c.foodProbability('unknown'), closeTo(0.5, 0.01));

      c.train('milk', true);
      c.train('milk', true);
      c.train('bread', true);
      c.train('chicken', true);
      c.train('total', false);
      c.train('total', false);
      c.train('cash', false);
      c.train('card', false);

      expect(c.foodProbability('milk'), greaterThan(0.5));
      expect(c.foodProbability('total'), lessThan(0.5));
    });

    test('handles multi-word phrases', () {
      final NaiveBayesClassifier c = NaiveBayesClassifier.seeded(
        foodKeywords: <String>{'milk', 'bread', 'chicken'},
        noiseVocabulary: <String>{'total', 'cash', 'card', 'store'},
        noiseLabels: <String>{},
      );

      expect(c.foodProbability('Chicken Breast'), greaterThan(0.5));
      expect(c.foodProbability('Store #123'), lessThan(0.5));
    });

    test('classifies unseen words neutrally', () {
      final NaiveBayesClassifier c = NaiveBayesClassifier.seeded(
        foodKeywords: <String>{'milk'},
        noiseVocabulary: <String>{'total'},
        noiseLabels: <String>{},
      );

      // "milk" should be food, "total" should be noise,
      // "neither" should be close to 0.5
      expect(c.foodProbability('milk'), greaterThan(0.5));
      expect(c.foodProbability('total'), lessThan(0.5));
      expect(c.foodProbability('neither'), closeTo(0.5, 0.15));
    });

    test('toJson and fromJson round-trip correctly', () {
      final NaiveBayesClassifier c = NaiveBayesClassifier();
      c.train('milk', true);
      c.train('bread', true);
      c.train('total', false);
      c.train('cash', false);

      final Map<String, dynamic> json = c.toJson();
      final NaiveBayesClassifier restored = NaiveBayesClassifier.fromJson(json);

      expect(
        restored.foodProbability('milk'),
        closeTo(c.foodProbability('milk'), 0.001),
      );
      expect(
        restored.foodProbability('total'),
        closeTo(c.foodProbability('total'), 0.001),
      );
    });

    test('hasSufficientData returns false with very few examples', () {
      final NaiveBayesClassifier c = NaiveBayesClassifier();
      expect(c.hasSufficientData, false);

      c.train('milk', true);
      c.train('total', false);
      expect(c.hasSufficientData, false);

      c.train('bread', true);
      c.train('cash', false);
      c.train('eggs', true);
      c.train('card', false);
      c.train('chicken', true);
      c.train('store', false);
      c.train('cheese', true);
      c.train('phone', false);
      // 10 examples total
      expect(c.hasSufficientData, true);
    });

    test('classify uses threshold to decide food vs noise', () {
      final NaiveBayesClassifier c = NaiveBayesClassifier();
      c.train('milk', true);
      c.train('bread', true);
      c.train('total', false);
      c.train('cash', false);

      expect(c.classify('milk'), isTrue);
      expect(c.classify('total'), isFalse);
      expect(c.classify('milk', threshold: 0.0), isTrue);
      expect(c.classify('milk', threshold: 1.0), isFalse);
    });

    test('detects ALL_CAPS structural feature', () {
      final NaiveBayesClassifier c = NaiveBayesClassifier();
      // Train food on all-caps text
      c.train('MILK', true);
      c.train('BREAD', true);
      c.train('CHICKEN', true);
      c.train('total', false);
      c.train('cash', false);

      // ALL_CAPS text should be recognized (even if unseen word)
      final double probAllCaps = c.foodProbability('SALE');
      final double probNormal = c.foodProbability('sale');

      expect(probAllCaps, greaterThan(probNormal));
    });

    test('collectCorrections extracts delta from seeded classifier', () {
      final NaiveBayesClassifier seeded = NaiveBayesClassifier.seeded(
        foodKeywords: <String>{'milk', 'bread'},
        noiseVocabulary: <String>{'total'},
        noiseLabels: <String>{},
      );

      // Create a user-trained version by adding corrections on top
      final NaiveBayesClassifier trained = NaiveBayesClassifier.seeded(
        foodKeywords: <String>{'milk', 'bread'},
        noiseVocabulary: <String>{'total'},
        noiseLabels: <String>{},
      );
      trained.train('cheese', true);
      trained.train('eggs', true);
      trained.train('cash', false);

      final List<Map<String, dynamic>> corrections = trained.collectCorrections(
        seeded,
      );

      // Should include a meta entry and feature deltas
      expect(corrections, isNotEmpty);
      expect(
        corrections.any((Map<String, dynamic> c) => c['meta'] == true),
        isTrue,
      );
    });

    test('collectCorrections returns empty list when no deltas', () {
      final NaiveBayesClassifier seeded = NaiveBayesClassifier.seeded(
        foodKeywords: <String>{'milk'},
        noiseVocabulary: <String>{'total'},
        noiseLabels: <String>{},
      );
      final NaiveBayesClassifier trained = NaiveBayesClassifier.seeded(
        foodKeywords: <String>{'milk'},
        noiseVocabulary: <String>{'total'},
        noiseLabels: <String>{},
      );

      final List<Map<String, dynamic>> corrections = trained.collectCorrections(
        seeded,
      );

      expect(corrections, isEmpty);
    });

    test('applyCorrections replays deltas on seeded classifier', () {
      final NaiveBayesClassifier seeded = NaiveBayesClassifier.seeded(
        foodKeywords: <String>{'milk'},
        noiseVocabulary: <String>{'total'},
        noiseLabels: <String>{},
      );

      // Create corrections by training on a different instance
      final NaiveBayesClassifier donor = NaiveBayesClassifier.seeded(
        foodKeywords: <String>{'milk'},
        noiseVocabulary: <String>{'total'},
        noiseLabels: <String>{},
      );
      donor.train('cheese', true);
      donor.train('cash', false);
      final List<Map<String, dynamic>> corrections = donor.collectCorrections(
        seeded,
      );

      // Apply corrections onto a fresh seeded classifier
      final NaiveBayesClassifier restored = NaiveBayesClassifier.seeded(
        foodKeywords: <String>{'milk'},
        noiseVocabulary: <String>{'total'},
        noiseLabels: <String>{},
      );
      restored.applyCorrections(corrections);

      // Should behave like the donor
      expect(restored.foodProbability('cheese'), greaterThan(0.5));
      expect(restored.foodProbability('cash'), lessThan(0.5));
    });

    test('applyCorrections handles empty corrections list', () {
      final NaiveBayesClassifier c = NaiveBayesClassifier.seeded(
        foodKeywords: <String>{'milk'},
        noiseVocabulary: <String>{'total'},
        noiseLabels: <String>{},
      );

      // Should not crash
      c.applyCorrections(<Map<String, dynamic>>[]);

      expect(c.foodProbability('milk'), greaterThan(0.5));
    });

    test('collectCorrections caps noise deltas at 2 per feature', () {
      final NaiveBayesClassifier seeded = NaiveBayesClassifier();
      final NaiveBayesClassifier trained = NaiveBayesClassifier();

      // Train noise on a word (produces features like its tokens and n-grams)
      for (int i = 0; i < 10; i++) {
        trained.train('zzz', false);
      }

      final List<Map<String, dynamic>> corrections = trained.collectCorrections(
        seeded,
      );

      // Feature-level noise deltas should be ≤ 2 (clamped);
      // meta entry has its own cap at 20, skip it
      for (final Map<String, dynamic> c in corrections) {
        if (c['meta'] != true && c['nd'] != null && c['nd'] is int) {
          expect(c['nd'] as int, lessThanOrEqualTo(2));
        }
      }
    });
  });
}
