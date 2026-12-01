import 'package:flutter_test/flutter_test.dart';
import 'package:gdl_haf/src/domain/models/day.dart';

void main() {
  group('Day', () {
    test('jour ouvert par défaut', () {
      final day = Day(
        openDate: DateTime(2026, 1, 15),
        sessionId: 'session-1',
      );
      expect(day.isOpen, true);
      expect(day.closeDate, isNull);
    });

    test('jour clôturé', () {
      final day = Day(
        id: 1,
        openDate: DateTime(2026, 1, 15),
        closeDate: DateTime(2026, 1, 15, 18, 30),
        sessionId: 'session-1',
      );
      expect(day.isOpen, false);
      expect(day.closeDate, isNotNull);
    });

    test('toMap / fromMap', () {
      final original = Day(
        id: 42,
        openDate: DateTime(2026, 11, 27, 9, 0),
        closeDate: DateTime(2026, 11, 27, 18, 0),
        sessionId: 'abc-123',
        name: 'Marché de Noël',
      );
      final map = original.toMap();
      final restored = Day.fromMap(map);

      expect(restored.id, original.id);
      expect(restored.openDate, original.openDate);
      expect(restored.closeDate, original.closeDate);
      expect(restored.sessionId, original.sessionId);
      expect(restored.name, original.name);
      expect(restored.isOpen, false);
    });

    test('fromMap sans closeDate', () {
      final map = {
        'id': 1,
        'open_date': DateTime(2026, 1, 1).millisecondsSinceEpoch,
        'close_date': null,
        'session_id': 's1',
        'name': null,
      };
      final day = Day.fromMap(map);
      expect(day.closeDate, isNull);
      expect(day.isOpen, true);
    });

    test('copyWith', () {
      final day = Day(
        id: 1,
        openDate: DateTime(2026, 1, 1),
        sessionId: 's1',
      );
      final updated = day.copyWith(name: 'Nouveau nom');
      expect(updated.name, 'Nouveau nom');
      expect(updated.id, day.id);
      expect(updated.openDate, day.openDate);
    });

    test('égalité par id', () {
      final d1 = Day(id: 1, openDate: DateTime(2026, 1, 1), sessionId: 's1');
      final d2 = Day(id: 1, openDate: DateTime(2026, 2, 2), sessionId: 's2');
      final d3 = Day(id: 2, openDate: DateTime(2026, 1, 1), sessionId: 's1');

      expect(d1, d2);
      expect(d1, isNot(d3));
    });
  });
}
