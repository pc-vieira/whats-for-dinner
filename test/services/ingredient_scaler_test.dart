import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/services/ingredient_scaler.dart';

void main() {
  group('IngredientScaler', () {
    test('scales empty quantity to empty string', () {
      expect(IngredientScaler.scaleQuantity('', 2), equals(''));
    });

    test('scales simple integer quantity', () {
      expect(IngredientScaler.scaleQuantity('2', 3), equals('6'));
    });

    test('scales decimal quantity', () {
      expect(IngredientScaler.scaleQuantity('1.5', 2), equals('3'));
      expect(IngredientScaler.scaleQuantity('0.5', 3), equals('1.5'));
    });

    test('handles commas as decimal separators', () {
      expect(IngredientScaler.scaleQuantity('1,5', 2), equals('3'));
    });

    test('returns original string if not numeric', () {
      expect(IngredientScaler.scaleQuantity('a pinch', 2), equals('a pinch'));
      expect(IngredientScaler.scaleQuantity('to taste', 5), equals('to taste'));
    });

    test('scales larger numbers correctly', () {
      expect(IngredientScaler.scaleQuantity('100', 4), equals('400'));
    });

    test('removes unnecessary trailing zeros', () {
      // 0.33 * 3 = 0.99
      expect(IngredientScaler.scaleQuantity('0.33', 3), equals('0.99'));
      // 0.25 * 4 = 1.0
      expect(IngredientScaler.scaleQuantity('0.25', 4), equals('1'));
    });

    test('handles large multipliers', () {
      expect(IngredientScaler.scaleQuantity('10', 10), equals('100'));
    });
  });
}
