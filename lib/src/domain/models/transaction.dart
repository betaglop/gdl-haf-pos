/// Une transaction (vente) au sein d'une journée.
class Transaction {
  final int? id;
  final String reference; // ex: V001, V002...
  final int dayId;
  final DateTime date;
  final int totalCents; // montant total en centimes
  final TransactionStatus status;

  Transaction({
    this.id,
    required this.reference,
    required this.dayId,
    required this.date,
    required this.totalCents,
    required this.status,
  });

  /// Montant en euros (ex: 1250 → 12.50 €)
  double get total => totalCents / 100;

  bool get isPaid => status == TransactionStatus.paid;

  Transaction copyWith({
    int? id,
    String? reference,
    int? dayId,
    DateTime? date,
    int? totalCents,
    TransactionStatus? status,
  }) {
    return Transaction(
      id: id ?? this.id,
      reference: reference ?? this.reference,
      dayId: dayId ?? this.dayId,
      date: date ?? this.date,
      totalCents: totalCents ?? this.totalCents,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'reference': reference,
      'day_id': dayId,
      'date': date.millisecondsSinceEpoch,
      'total_cents': totalCents,
      'status': status.name,
    };
  }

  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'] as int?,
      reference: map['reference'] as String,
      dayId: map['day_id'] as int,
      date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
      totalCents: map['total_cents'] as int,
      status: TransactionStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => TransactionStatus.pending,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Transaction && id != null && other.id == id;

  @override
  int get hashCode => id?.hashCode ?? 0;
}

/// Statut d'une transaction.
enum TransactionStatus { pending, paid, cancelled }
