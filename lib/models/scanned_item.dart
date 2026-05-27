/// Represents a food item detected from a barcode or OCR receipt scan.
class ScannedItem {
  ScannedItem({
    required this.name,
    this.quantity = '1',
    this.barcode,
    this.selected = true,
    this.category,
    this.source = 'barcode',
  });
  String name;
  String quantity;
  String? barcode;
  bool selected;

  /// Auto-detected food category (e.g. "Dairy", "Meat", "Produce").
  /// Populated by [ReceiptParserService] for OCR-scanned items.
  String? category;

  /// Origin of this item: 'barcode' or 'ocr'.
  String source;
}
