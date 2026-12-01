/// Encaissement associé à une transaction.
class Payment {
  final int? id;
  final int transactionId;
  final String paymentMethod;
  final int amountCents; // montant en centimes

  Payment({
    this.id,
    required this.transactionId,
    required this.paymentMethod,
    required this.amountCents,
  });

  /// Montant en euros
  double get amount => amountCents / 100;

  Payment copyWith({
    int? id,
    int? transactionId,
    String? paymentMethod,
    int? amountCents,
  }) {
    return Payment(
      id: id ?? this.id,
      transactionId: transactionId ?? this.transactionId,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      amountCents: amountCents ?? this.amountCents,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'transaction_id': transactionId,
      'payment_method': paymentMethod,
      'amount_cents': amountCents,
    };
  }

  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      id: map['id'] as int?,
      transactionId: map['transaction_id'] as int,
      paymentMethod: map['payment_method'] as String,
      amountCents: map['amount_cents'] as int,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Payment && id != null && other.id == id;

  @override
  int get hashCode => id?.hashCode ?? 0;
}
