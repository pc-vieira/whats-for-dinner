class IngredientScaler {
  /// Scales a quantity string by the number of guests.
  /// If the quantity is numeric, it performs multiplication.
  /// Otherwise, it returns the original string.
  static String scaleQuantity(String quantity, int numGuests) {
    if (quantity.isEmpty) return '';

    // Try to parse the quantity as a number
    final double? qtyNum = double.tryParse(quantity.replaceAll(',', '.'));
    if (qtyNum == null) return quantity;

    final double adjustedQty = qtyNum * numGuests;

    // Format the result: remove trailing .0 if it's an integer
    if (adjustedQty == adjustedQty.toInt()) {
      return adjustedQty.toInt().toString();
    }

    // Limit to 2 decimal places and remove trailing zeros
    return adjustedQty.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
  }
}
