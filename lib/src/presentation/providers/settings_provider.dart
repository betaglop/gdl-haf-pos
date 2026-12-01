import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/payment_method.dart';
import '../../domain/repositories/settings_repository.dart';

/// Repository des paramètres.
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  throw UnimplementedError('À injecter au niveau de l\'app');
});

/// Méthodes de paiement configurées.
final paymentMethodsProvider = FutureProvider<List<PaymentMethod>>((ref) async {
  final repo = ref.watch(settingsRepositoryProvider);
  return repo.getPaymentMethods();
});

/// Sauvegarde les méthodes de paiement.
class SavePaymentMethodsNotifier extends StateNotifier<AsyncValue<void>> {
  SavePaymentMethodsNotifier(this._ref) : super(AsyncValue.data(null));

  final Ref _ref;

  Future<void> save(List<PaymentMethod> methods) async {
    state = const AsyncLoading();
    try {
      final repo = _ref.read(settingsRepositoryProvider);
      await repo.savePaymentMethods(methods);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final savePaymentMethodsProvider =
    StateNotifierProvider<SavePaymentMethodsNotifier, AsyncValue<void>>((ref) {
  return SavePaymentMethodsNotifier(ref);
});
