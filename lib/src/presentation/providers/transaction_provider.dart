import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/transaction.dart';
import '../../domain/models/transaction_item.dart';
import '../../domain/models/cart_item.dart';
import '../../domain/services/cart_service.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../providers/payment_provider.dart';

/// Repository des transactions.
final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  throw UnimplementedError('À injecter au niveau de l\'app');
});

/// Liste des transactions d'un jour.
final transactionsProvider = FutureProvider.family<List<Transaction>, int>((ref, dayId) async {
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.getTransactionsByDayId(dayId);
});

/// Articles d'une transaction.
final transactionItemsProvider = FutureProvider.family<List<TransactionItem>, int>((ref, transactionId) async {
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.getItemsByTransactionId(transactionId);
});

/// Valide une transaction avec le panier et les paiements.
class ValidateTransactionNotifier extends StateNotifier<AsyncValue<void>> {
  ValidateTransactionNotifier(this._ref) : super(AsyncValue.data(null));

  final Ref _ref;

  Future<void> validate({
    required int dayId,
    required String reference,
    required List<CartItem> cartItems,
    required Map<String, int> payments,
  }) async {
    state = const AsyncLoading();
    try {
      final txRepo = _ref.read(transactionRepositoryProvider);
      final payRepo = _ref.read(paymentRepositoryProvider);

      // Créer la transaction
      final transaction = await txRepo.createTransaction(dayId, reference);

      // Ajouter les items
      for (final item in cartItems) {
        await txRepo.createTransactionItem(
          transactionId: transaction.id!,
          productReference: item.productReference,
          productName: item.productName,
          barcode: item.barcode,
          quantity: item.quantity,
          unitPriceCents: item.unitPriceCents,
          lineTotalCents: item.lineTotalCents,
        );
      }

      // Enregistrer les paiements
      for (final entry in payments.entries) {
        await payRepo.addPayment(
          transactionId: transaction.id!,
          paymentMethod: entry.key,
          amountCents: entry.value,
        );
      }

      // Marquer comme payée
      await txRepo.markTransactionPaid(transaction.id!);

      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final validateTransactionProvider =
    StateNotifierProvider<ValidateTransactionNotifier, AsyncValue<void>>((ref) {
  return ValidateTransactionNotifier(ref);
});
