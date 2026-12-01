/// Article dans le panier en cours de composition.
class CartItem {
  final String productReference;
  final String productName;
  final String barcode;
  int quantity;
  int unitPriceCents; // modifiable ponctuellement

  CartItem({
    required this.productReference,
    required this.productName,
    required this.barcode,
    required this.quantity,
    required this.unitPriceCents,
  });

  int get lineTotalCents => quantity * unitPriceCents;

  double get lineTotal => lineTotalCents / 100;

  CartItem copyWith({
    String? productReference,
    String? productName,
    String? barcode,
    int? quantity,
    int? unitPriceCents,
  }) {
    return CartItem(
      productReference: productReference ?? this.productReference,
      productName: productName ?? this.productName,
      barcode: barcode ?? this.barcode,
      quantity: quantity ?? this.quantity,
      unitPriceCents: unitPriceCents ?? this.unitPriceCents,
    );
  }
}
