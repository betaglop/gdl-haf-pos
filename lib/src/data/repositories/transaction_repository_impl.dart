import 'package:sembast/sembast.dart' as sembast_db;

import '../../domain/models/transaction.dart';
import '../../domain/models/transaction_item.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/utils/deep_copy.dart';
import '../database/app_database.dart';

/// Implémentation Sembast des transactions.
class TransactionRepositoryImpl implements TransactionRepository {
  final AppDatabase db = AppDatabase.instance;

  @override
  Future<List<Transaction>> getTransactionsByDayId(int dayId) async {
    final records = await db.query(db.transactionsStore, finder: sembast_db.Finder(
      filter: sembast_db.Filter.equals('day_id', dayId),
    ));
    records.sort((a, b) => a['reference'].compareTo(b['reference']));
    return records.map((r) => Transaction.fromMap(r)).toList();
  }

  @override
  Future<Transaction?> getTransactionById(int id) async {
    final record = await db.getById(db.transactionsStore, id);
    if (record == null) return null;
    return Transaction.fromMap(record);
  }

  @override
  Future<Transaction?> getTransactionByReference(String reference) async {
    final records = await db.query(db.transactionsStore, finder: sembast_db.Finder(
      filter: sembast_db.Filter.equals('reference', reference),
    ));
    if (records.isEmpty) return null;
    return Transaction.fromMap(records.first);
  }

  @override
  Future<int> countTransactionsByDayId(int dayId) async {
    return db.count(db.transactionsStore, finder: sembast_db.Finder(
      filter: sembast_db.Filter.equals('day_id', dayId),
    ));
  }

  @override
  Future<List<TransactionItem>> getItemsByTransactionId(int transactionId) async {
    final records = await db.query(db.transactionItemsStore, finder: sembast_db.Finder(
      filter: sembast_db.Filter.equals('transaction_id', transactionId),
    ));
    return records.map((r) => TransactionItem.fromMap(r)).toList();
  }

  @override
  Future<Transaction> createTransaction(int dayId, String reference) async {
    final now = DateTime.now();
    final record = {
      'reference': reference,
      'day_id': dayId,
      'date': now.millisecondsSinceEpoch,
      'total_cents': 0,
      'status': 'pending',
    };
    final id = await db.add(db.transactionsStore, record);
    return Transaction(
      id: id,
      reference: reference,
      dayId: dayId,
      date: now,
      totalCents: 0,
      status: TransactionStatus.pending,
    );
  }

  @override
  Future<void> createTransactionItem({
    required int transactionId,
    required String productReference,
    required String productName,
    required String barcode,
    required int quantity,
    required int unitPriceCents,
    required int lineTotalCents,
    int? productId,
  }) async {
    final record = {
      'transaction_id': transactionId,
      'product_id': productId,
      'product_reference': productReference,
      'product_name': productName,
      'barcode': barcode,
      'quantity': quantity,
      'unit_price_cents': unitPriceCents,
      'line_total_cents': lineTotalCents,
    };
    await db.add(db.transactionItemsStore, record);
  }

  @override
  Future<void> createTransactionItems({
    required int transactionId,
    required List<Map<String, dynamic>> items,
  }) async {
    for (final item in items) {
      await createTransactionItem(
        transactionId: transactionId,
        productReference: item['productReference'] as String,
        productName: item['productName'] as String,
        barcode: item['barcode'] as String,
        quantity: item['quantity'] as int,
        unitPriceCents: item['unitPriceCents'] as int,
        lineTotalCents: item['lineTotalCents'] as int,
        productId: item['productId'] as int?,
      );
    }
  }

  @override
  Future<void> markTransactionPaid(int transactionId) async {
    try {
      await db.update(db.transactionsStore, transactionId, {"status": "paid"});
    } catch (e, st) {
      throw StateError("Impossible de marquer la transaction: $e");
    }
  }

  @override
  Future<void> deleteTransaction(int transactionId) async {
    await db.delete(db.transactionsStore, transactionId);
  }

  @override
  Future<void> updateTransactionTotal(int transactionId, int totalCents) async {
    try {
      await db.update(db.transactionsStore, transactionId, {"total_cents": totalCents});
    } catch (e, st) {
      throw StateError('Impossible de mettre à jour le total: $e');
    }
  }

  @override
  Future<void> cancelTransaction(int transactionId) async {
    try {
      await db.update(db.transactionsStore, transactionId, {"status": "cancelled"});
    } catch (e, st) {
      throw StateError("Erreur annulation transaction: $e");
    }
  }
}
