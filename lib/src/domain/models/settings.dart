/// Paramètres globaux de l'application.
class Settings {
  /// Méthodes de paiement configurées (sérialisées en JSON).
  final String paymentMethodsJson;

  Settings({
    required this.paymentMethodsJson,
  });

  factory Settings.empty() {
    return Settings(paymentMethodsJson: '[]');
  }

  Map<String, dynamic> toMap() {
    return {
      'id': 1,
      'payment_methods_json': paymentMethodsJson,
    };
  }

  factory Settings.fromMap(Map<String, dynamic> map) {
    return Settings(
      paymentMethodsJson: map['payment_methods_json'] as String,
    );
  }

  @override
  bool operator ==(Object other) => identical(this, other);

  @override
  int get hashCode => 0;
}
