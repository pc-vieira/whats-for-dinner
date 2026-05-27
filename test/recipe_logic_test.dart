import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/utils/recipe_utils.dart';

void main() {
  group('RecipeUtils.hasExpiringIngredients', () {
    test(
      'returns true if a recipe ingredient exactly matches an expiring ingredient',
      () {
        final List<String> recipeIngredients = <String>['Milk', 'Eggs'];
        final List<String> expiringIngredients = <String>['Milk'];
        expect(
          RecipeUtils.hasExpiringIngredients(
            recipeIngredients,
            expiringIngredients,
          ),
          isTrue,
        );
      },
    );

    test(
      'returns true if a recipe ingredient contains an expiring ingredient name',
      () {
        final List<String> recipeIngredients = <String>['Skimmed Milk', 'Eggs'];
        final List<String> expiringIngredients = <String>['Milk'];
        expect(
          RecipeUtils.hasExpiringIngredients(
            recipeIngredients,
            expiringIngredients,
          ),
          isTrue,
        );
      },
    );

    test(
      'returns true if an expiring ingredient contains a recipe ingredient name',
      () {
        final List<String> recipeIngredients = <String>['Milk'];
        final List<String> expiringIngredients = <String>['Fresh Milk'];
        expect(
          RecipeUtils.hasExpiringIngredients(
            recipeIngredients,
            expiringIngredients,
          ),
          isTrue,
        );
      },
    );

    test('is case insensitive', () {
      final List<String> recipeIngredients = <String>['MILK'];
      final List<String> expiringIngredients = <String>['milk'];
      expect(
        RecipeUtils.hasExpiringIngredients(
          recipeIngredients,
          expiringIngredients,
        ),
        isTrue,
      );
    });

    test('returns false if no ingredients match', () {
      final List<String> recipeIngredients = <String>['Tomato', 'Onion'];
      final List<String> expiringIngredients = <String>['Milk'];
      expect(
        RecipeUtils.hasExpiringIngredients(
          recipeIngredients,
          expiringIngredients,
        ),
        isFalse,
      );
    });

    test('returns false for empty lists', () {
      expect(
        RecipeUtils.hasExpiringIngredients(<String>[], <String>['Milk']),
        isFalse,
      );
      expect(
        RecipeUtils.hasExpiringIngredients(<String>['Milk'], <String>[]),
        isFalse,
      );
    });
  });
}
