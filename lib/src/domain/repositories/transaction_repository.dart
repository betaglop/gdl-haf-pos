import '../models/transaction.dart';
import '../models/transaction_item.dart';

/// Interface pour la gestion des transactions.
abstract class TransactionRepository {
  /// Transactions d'un jour.
  Future<List<Transaction>> getTransactionsByDayId(int dayId);

  /// Transaction par son id.
  Future<Transaction?> getTransactionById(int id);

  /// Transaction par référence (ex: V001).
  Future<Transaction?> getTransactionByReference(String reference);

  /// Nombre de transactions d'un jour.
  Future<int> countTransactionsByDayId(int dayId);

  /// Articles d'une transaction.
  Future<List<TransactionItem>> getItemsByTransactionId(int transactionId);

  /// Crée une transaction dans un jour.
  Future<Transaction> createTransaction(int dayId, String reference);

  /// Crée un article de transaction (ligne de vente).
  Future<void> createTransactionItem({
    required int transactionId,
    required String productReference,
    required String productName,
    required String barcode,
    required int quantity,
    required int unitPriceCents,
    required int lineTotalCents,
    int? productId,
  });

  /// Crée plusieurs articles de transaction en une fois.
  Future<void> createTransactionItems({
    required int transactionId,
    required List<Map<String, dynamic>> items,
  });

  /// Paiement d'une transaction (changement de statut).
  Future<void> markTransactionPaid(int transactionId);

  /// Supprime une transaction (par son id).
  Future<void> deleteTransaction(int transactionId);

  /// Met à jour le total d'une transaction.
  Future<void> updateTransactionTotal(int transactionId, int totalCents);

  /// Annule une transaction (changement de statut vers cancelled).
  Future<void> cancelTransaction(int transactionId);
}
