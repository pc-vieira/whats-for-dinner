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
  });
}
