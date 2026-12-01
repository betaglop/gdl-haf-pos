import 'package:sembast/sembast.dart';

import '../../domain/models/payment.dart';
import '../../domain/repositories/payment_repository.dart';
import '../database/app_database.dart';

/// Implémentation Sembast des paiements.
class PaymentRepositoryImpl implements PaymentRepository {
  final AppDatabase db = AppDatabase.instance;

  @override
  Future<List<Payment>> getPaymentsByTransactionId(int transactionId) async {
    final records = await db.query(db.paymentsStore, finder: Finder(
      filter: Filter.equals('transaction_id', transactionId),
    ));
    return records.map((r) => Payment.fromMap(r)).toList();
  }

  @override
  Future<int> getTotalPaymentsByTransactionId(int transactionId) async {
    final records = await db.query(db.paymentsStore, finder: Finder(
      filter: Filter.equals('transaction_id', transactionId),
    ));
    int total = 0;
    for (final r in records) {
      total += (r['amount_cents'] as int);
    }
    return total;
  }

  @override
  Future<Payment> addPayment({
    required int transactionId,
    required String paymentMethod,
    required int amountCents,
  }) async {
    final record = {
      'transaction_id': transactionId,
      'payment_method': paymentMethod,
      'amount_cents': amountCents,
    };
    final id = await db.add(db.paymentsStore, record);
    return Payment(
      id: id,
      transactionId: transactionId,
      paymentMethod: paymentMethod,
      amountCents: amountCents,
    );
  }

  @override
  Future<void> deletePaymentsByTransactionId(int transactionId) async {
    final database = await db.open();
    final snapshots = await db.querySnapshots(db.paymentsStore, finder: Finder(
      filter: Filter.equals('transaction_id', transactionId),
    ));
    for (final snap in snapshots) {
      await db.paymentsStore.record(snap.key).delete(database);
    }
  }
}
