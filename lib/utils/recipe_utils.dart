class RecipeUtils {
  /// Checks if a recipe uses any ingredients from the expiring list.
  static bool hasExpiringIngredients(
    List<dynamic> recipeIngredients,
    List<String> expiringIngredients,
  ) {
    return recipeIngredients.any(
      (dynamic ing) => expiringIngredients.any(
        (String exp) =>
            ing.toString().toLowerCase().contains(exp.toLowerCase()) ||
            exp.toLowerCase().contains(ing.toString().toLowerCase()),
      ),
    );
  }
}
