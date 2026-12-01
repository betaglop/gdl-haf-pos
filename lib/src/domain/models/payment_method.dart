/// Méthode de paiement configurée.
class PaymentMethod {
  final String id; // identifiant unique ex: "cash", "card", "check"
  final String label; // affiché à l'utilisateur ex: "Espèces", "CB"
  final bool enabled;

  PaymentMethod({
    required this.id,
    required this.label,
    this.enabled = true,
  });

  PaymentMethod copyWith({String? label, bool? enabled}) {
    return PaymentMethod(
      id: id,
      label: label ?? this.label,
      enabled: enabled ?? this.enabled,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'label': label,
      'enabled': enabled ? 1 : 0,
    };
  }

  factory PaymentMethod.fromMap(Map<String, dynamic> map) {
    return PaymentMethod(
      id: map['id'] as String,
      label: map['label'] as String,
      enabled: (map['enabled'] as int?) == 1,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is PaymentMethod && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
