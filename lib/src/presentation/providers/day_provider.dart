import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/day.dart';
import '../../domain/models/transaction.dart';
import '../../domain/repositories/day_repository.dart';
import '../../domain/repositories/transaction_repository.dart';
import '../../domain/repositories/payment_repository.dart';

import '../providers/transaction_provider.dart';

import 'payment_provider.dart';

/// Repository du jour.
final dayRepositoryProvider = Provider<DayRepository>((ref) {
  throw UnimplementedError('À injecter au niveau de l\'app');
});

/// Provider pour le jour actuellement ouvert.
final openDayProvider = FutureProvider.family<Day?, int?>((ref, dayId) async {
  final repo = ref.read(dayRepositoryProvider);
  if (dayId != null) {
    return repo.getDayById(dayId);
  }
  return repo.getOpenDay();
});

/// Provider pour la liste de tous les jours.
final daysProvider = FutureProvider<List<Day>>((ref) async {
  final repo = ref.read(dayRepositoryProvider);
  return repo.getAllDays();
});

/// Provider pour le statut de chargement de la journée.
final dayLoadingProvider = StateProvider<bool>((ref) => false);

/// Map des montants payés par méthode de paiement pour un jour donné.
final paymentsMapProvider = FutureProvider.family<Map<String, int>, int>((ref, dayId) async {
  final txRepo = ref.read(transactionRepositoryProvider);
  final payRepo = ref.read(paymentRepositoryProvider);
  final transactions = await txRepo.getTransactionsByDayId(dayId);
  final map = <String, int>{};
  for (final t in transactions) {
    if (t.isPaid) {
      final total = await payRepo.getTotalPaymentsByTransactionId(t.id!);
      map[t.reference] = total;
    }
  }
  return map;
});

/// Ouvre une nouvelle journée.
final openDayAsync = AsyncNotifierProvider<OpenDayNotifier, Day?>(() {
  return OpenDayNotifier();
});

class OpenDayNotifier extends AsyncNotifier<Day?> {
  @override
  Future<Day?> build() async {
    final repo = ref.read(dayRepositoryProvider);
    return repo.getOpenDay();
  }

  Future<void> open({String? name}) async {
    state = const AsyncLoading();
    try {
      final repo = ref.read(dayRepositoryProvider);
      final day = await repo.openDay(name: name);
      state = AsyncData(day);
    } catch (e) {
      state = AsyncError(e, StackTrace.current);
    }
  }

  Future<void> close(int dayId) async {
    state = const AsyncLoading();
    try {
      final repo = ref.read(dayRepositoryProvider);
      await repo.closeDay(dayId);
      state = const AsyncData(null);
    } catch (e) {
      state = AsyncError(e, StackTrace.current);
    }
  }
}
