/// Represents a food item detected from a barcode scan.
class ScannedItem {
  String name;
  String quantity;
  String? barcode;
  bool selected;

  ScannedItem({
    required this.name,
    this.quantity = '1',
    this.barcode,
    this.selected = true,
  });
}
