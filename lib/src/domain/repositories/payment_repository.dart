import '../models/payment.dart';

/// Interface pour la gestion des paiements.
abstract class PaymentRepository {
  /// Paiements d'une transaction.
  Future<List<Payment>> getPaymentsByTransactionId(int transactionId);

  /// Total encaissé d'une transaction.
  Future<int> getTotalPaymentsByTransactionId(int transactionId);

  /// Enregistre un paiement.
  Future<Payment> addPayment({
    required int transactionId,
    required String paymentMethod,
    required int amountCents,
  });

  /// Supprime tous les paiements d'une transaction.
  Future<void> deletePaymentsByTransactionId(int transactionId);
}
