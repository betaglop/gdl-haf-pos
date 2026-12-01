/// Informations sur une journée de vente.
class Day {
  final int? id;
  final DateTime openDate;
  final DateTime? closeDate;
  final String sessionId;
  final String? name;

  bool get isOpen => closeDate == null;

  Day({
    this.id,
    required this.openDate,
    this.closeDate,
    required this.sessionId,
    this.name,
  });

  Day copyWith({
    int? id,
    DateTime? openDate,
    DateTime? closeDate,
    String? sessionId,
    String? name,
  }) {
    return Day(
      id: id ?? this.id,
      openDate: openDate ?? this.openDate,
      closeDate: closeDate ?? this.closeDate,
      sessionId: sessionId ?? this.sessionId,
      name: name ?? this.name,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'open_date': openDate.millisecondsSinceEpoch,
      'close_date': closeDate?.millisecondsSinceEpoch,
      'session_id': sessionId,
      'name': name,
    };
  }

  factory Day.fromMap(Map<String, dynamic> map) {
    return Day(
      id: map['id'] as int?,
      openDate: DateTime.fromMillisecondsSinceEpoch(map['open_date'] as int),
      closeDate: map['close_date'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['close_date'] as int)
          : null,
      sessionId: map['session_id'] as String,
      name: map['name'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Day && id != null && other.id == id;

  @override
  int get hashCode => id?.hashCode ?? 0;
}
