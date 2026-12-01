/// Ligne d'une transaction : un produit vendu.
/// Les informations produit sont copiées au moment de la vente
/// pour préserver l'historique (référence, nom, prix peuvent changer).
class TransactionItem {
  final int? id;
  final int transactionId;
  final int? productId; // null si produit jamais importé
  final String productReference;
  final String productName;
  final String barcode;
  final int quantity;
  final int unitPriceCents; // prix unitaire en centimes au moment de la vente
  final int lineTotalCents; // quantity * unitPriceCents

  TransactionItem({
    this.id,
    required this.transactionId,
    this.productId,
    required this.productReference,
    required this.productName,
    required this.barcode,
    required this.quantity,
    required this.unitPriceCents,
    required this.lineTotalCents,
  });

  /// Total de la ligne en euros
  double get lineTotal => lineTotalCents / 100;

  /// Prix unitaire en euros
  double get unitPrice => unitPriceCents / 100;

  TransactionItem copyWith({
    int? id,
    int? transactionId,
    int? productId,
    String? productReference,
    String? productName,
    String? barcode,
    int? quantity,
    int? unitPriceCents,
    int? lineTotalCents,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      productId: productId ?? this.productId,
      productReference: productReference ?? this.productReference,
      productName: productName ?? this.productName,
      barcode: barcode ?? this.barcode,
      quantity: quantity ?? this.quantity,
      unitPriceCents: unitPriceCents ?? this.unitPriceCents,
      lineTotalCents: lineTotalCents ?? this.lineTotalCents,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'transaction_id': transactionId,
      'product_id': productId,
      'product_reference': productReference,
      'product_name': productName,
      'barcode': barcode,
      'quantity': quantity,
      'unit_price_cents': unitPriceCents,
      'line_total_cents': lineTotalCents,
    };
  }

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    return TransactionItem(
      id: map['id'] as int?,
      transactionId: map['transaction_id'] as int,
      productId: map['product_id'] as int?,
      productReference: map['product_reference'] as String,
      productName: map['product_name'] as String,
      barcode: map['barcode'] as String,
      quantity: map['quantity'] as int,
      unitPriceCents: map['unit_price_cents'] as int,
      lineTotalCents: map['line_total_cents'] as int,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionItem && id != null && other.id == id;

  @override
  int get hashCode => id?.hashCode ?? 0;
}
