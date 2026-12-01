/// Association d'un code-barres à un produit.
/// Un produit peut avoir plusieurs codes-barres, un code-barres ne peut être
/// associé qu'à un seul produit.
class Barcode {
  final int? id;
  final int productId;
  final String barcode;

  Barcode({
    this.id,
    required this.productId,
    required this.barcode,
  });

  Barcode copyWith({int? id, int? productId, String? barcode}) {
    return Barcode(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      barcode: barcode ?? this.barcode,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'product_id': productId,
      'barcode': barcode,
    };
  }

  factory Barcode.fromMap(Map<String, dynamic> map) {
    return Barcode(
      id: map['id'] as int?,
      productId: map['product_id'] as int,
      barcode: map['barcode'] as String,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Barcode && id != null && other.id == id;

  @override
  int get hashCode => id?.hashCode ?? 0;
}
