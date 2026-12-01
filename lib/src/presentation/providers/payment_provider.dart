import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/payment.dart';
import '../../domain/repositories/payment_repository.dart';

/// Repository des paiements.
final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  throw UnimplementedError('À injecter au niveau de l\'app');
});

/// Paiements d'une transaction.
final paymentsByTransactionProvider =
    FutureProvider.family<List<Payment>, int>((ref, transactionId) async {
  final repo = ref.watch(paymentRepositoryProvider);
  return repo.getPaymentsByTransactionId(transactionId);
});

/// Total encaissé d'une transaction.
final totalPaymentsProvider =
    FutureProvider.family<int, int>((ref, transactionId) async {
  final repo = ref.watch(paymentRepositoryProvider);
  return repo.getTotalPaymentsByTransactionId(transactionId);
});
