import '../../domain/models/day.dart';
import '../../domain/models/payment.dart';
import '../../domain/repositories/day_repository.dart';
import '../database/app_database.dart';

/// Implémentation Sembast des journées.
class DayRepositoryImpl implements DayRepository {
  final AppDatabase db = AppDatabase.instance;

  @override
  Future<Day?> getOpenDay() async {
    final records = await db.queryAll(db.daysStore);
    for (final r in records.reversed) {
      if (r['close_date'] == null) {
        return Day.fromMap(r);
      }
    }
    return null;
  }

  @override
  Future<Day> openDay({String? name}) async {
    final now = DateTime.now();
    final sessionId = now.millisecondsSinceEpoch.toString();
    final record = {
      'open_date': now.millisecondsSinceEpoch,
      'close_date': null,
      'session_id': sessionId,
      'name': name ?? '',
    };
    final id = await db.add(db.daysStore, record);
    return Day(
      id: id,
      openDate: now,
      sessionId: sessionId,
      name: name,
    );
  }

  @override
  Future<void> closeDay(int dayId) async {
    await db.update(db.daysStore, dayId, {
      'close_date': DateTime.now().millisecondsSinceEpoch,
    });
  }

  @override
  Future<List<Day>> getAllDays() async {
    final records = await db.queryAll(db.daysStore);
    records.sort((a, b) => (b['open_date'] as int).compareTo(a['open_date'] as int));
    return records.map((r) => Day.fromMap(r)).toList();
  }

  @override
  Future<Day?> getDayById(int id) async {
    final record = await db.getById(db.daysStore, id);
    if (record == null) return null;
    return Day.fromMap(record);
  }
}
