import '../models/day.dart';

/// Interface pour la gestion des journées de vente.
abstract class DayRepository {
  /// Jour actuellement ouvert.
  Future<Day?> getOpenDay();

  /// Ouvre un jour avec un identifiant de session unique.
  Future<Day> openDay({String? name});

  /// Clôture un jour.
  Future<void> closeDay(int dayId);

  /// Liste de tous les jours.
  Future<List<Day>> getAllDays();

  /// Jour par son id.
  Future<Day?> getDayById(int id);
}
