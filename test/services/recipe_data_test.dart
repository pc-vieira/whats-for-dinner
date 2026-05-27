import 'package:flutter_test/flutter_test.dart';
import 'package:whats_for_dinner/services/recipe_data.dart';

void main() {
  group('RecipeData', () {
    test('sampleRecipes has expected structure', () {
      expect(RecipeData.sampleRecipes.length, 5);

      for (final Map<String, dynamic> recipe in RecipeData.sampleRecipes) {
        expect(recipe.containsKey('title'), isTrue);
        expect(recipe.containsKey('category'), isTrue);
        expect(recipe.containsKey('author'), isTrue);
        expect(recipe.containsKey('prepTime'), isTrue);
        expect(recipe.containsKey('ingredients'), isTrue);
        expect(recipe.containsKey('description'), isTrue);
      }
    });

    test('getRecipes returns correct number of recipes', () {
      final List<Map<String, dynamic>> recipes = RecipeData.getRecipes();
      expect(recipes.length, 5);
    });

    test('getRecipes returns copies, not references to sampleRecipes', () {
      final List<Map<String, dynamic>> recipes = RecipeData.getRecipes();
      for (int i = 0; i < recipes.length; i++) {
        expect(recipes[i], isNot(same(RecipeData.sampleRecipes[i])));
      }
    });

    test('getRecipes randomizes prepTime', () {
      final List<Map<String, dynamic>> recipes1 = RecipeData.getRecipes();
      final List<Map<String, dynamic>> recipes2 = RecipeData.getRecipes();

      final bool allSame = recipes1.every(
        (Map<String, dynamic> r) =>
            r['prepTime'] == recipes2[recipes1.indexOf(r)]['prepTime'],
      );
      // It is statistically unlikely that all 5 recipes get the same random prepTime twice
      expect(allSame, isFalse);
    });

    test('all recipes have required fields from getRecipes', () {
      final List<Map<String, dynamic>> recipes = RecipeData.getRecipes();

      for (final Map<String, dynamic> recipe in recipes) {
        expect(recipe['title'], isA<String>());
        expect(recipe['category'], isA<String>());
        expect(recipe['prepTime'], isA<int>());
        expect(recipe['ingredients'], isA<List<dynamic>>());
        expect(recipe['description'], isA<String>());
      }
    });

    test('recipes contain variety of categories', () {
      final List<Map<String, dynamic>> recipes = RecipeData.getRecipes();
      expect(
        recipes.any((Map<String, dynamic> r) => r['category'] == 'Beef'),
        isTrue,
      );
    });
  });
}
