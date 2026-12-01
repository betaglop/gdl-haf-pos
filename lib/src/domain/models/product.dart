/// Un produit du catalogue.
class Product {
  final int? id;
  final String reference;
  final String name;
  final int priceCents; // prix unitaire en centimes d'euros

  Product({
    this.id,
    required this.reference,
    required this.name,
    required this.priceCents,
  });

  Product copyWith({
    int? id,
    String? reference,
    String? name,
    int? priceCents,
  }) {
    return Product(
      id: id ?? this.id,
      reference: reference ?? this.reference,
      name: name ?? this.name,
      priceCents: priceCents ?? this.priceCents,
    );
  }

  /// Prix unitaire en euros (ex: 1250 → 12.50 €)
  double get price => priceCents / 100;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'reference': reference,
      'name': name,
      'price_cents': priceCents,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as int?,
      reference: map['reference'] as String,
      name: map['name'] as String,
      priceCents: map['price_cents'] as int,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Product && id != null && other.id == id;

  @override
  int get hashCode => id?.hashCode ?? 0;
}
