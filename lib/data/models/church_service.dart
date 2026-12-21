import '../../core/dates.dart';

enum Recurrence {
  none('none', 'Una sola vez'),
  weekly('weekly', 'Semanal');

  const Recurrence(this.code, this.label);

  final String code;
  final String label;

  static Recurrence fromCode(String? code) => Recurrence.values.firstWhere(
        (r) => r.code == code,
        orElse: () => Recurrence.none,
      );
}

/// Culto configurado por administración.
class ChurchService {
  const ChurchService({
    required this.id,
    required this.name,
    required this.recurrence,
    required this.weekdays,
    required this.startDate,
    required this.serviceTime,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
    this.endDate,
    this.leader,
    this.revision = 1,
  });

  final String id;
  final String name;
  final Recurrence recurrence;

  /// Máscara de días (lunes = bit 0). Solo aplica a [Recurrence.weekly].
  final int weekdays;
  final DateTime startDate;
  final DateTime? endDate;

  /// Hora en formato HH:mm.
  final String serviceTime;
  final String? leader;
  final bool active;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int revision;

  bool occursOn(DateTime date) {
    if (!active) return false;
    final day = dateOnly(date);
    if (day.isBefore(dateOnly(startDate))) return false;
    final end = endDate;
    if (end != null && day.isAfter(dateOnly(end))) return false;
    switch (recurrence) {
      case Recurrence.none:
        return day == dateOnly(startDate);
      case Recurrence.weekly:
        return (weekdays & weekdayBit(day)) != 0;
    }
  }

  List<String> get weekdayLabels => [
        for (var i = 0; i < 7; i++)
          if ((weekdays & (1 << i)) != 0) weekdayNamesEs[i],
      ];

  ChurchService copyWith({
    String? name,
    Recurrence? recurrence,
    int? weekdays,
    DateTime? startDate,
    DateTime? endDate,
    bool clearEndDate = false,
    String? serviceTime,
    String? leader,
    bool clearLeader = false,
    bool? active,
    DateTime? updatedAt,
    int? revision,
  }) {
    return ChurchService(
      id: id,
      name: name ?? this.name,
      recurrence: recurrence ?? this.recurrence,
      weekdays: weekdays ?? this.weekdays,
      startDate: startDate ?? this.startDate,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      serviceTime: serviceTime ?? this.serviceTime,
      leader: clearLeader ? null : (leader ?? this.leader),
      active: active ?? this.active,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      revision: revision ?? this.revision,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'recurrence': recurrence.code,
        'weekdays': weekdays,
        'start_date': isoDate(startDate),
        'end_date': endDate == null ? null : isoDate(endDate!),
        'service_time': serviceTime,
        'leader': leader,
        'active': active ? 1 : 0,
        'created_at': isoDateTime(createdAt),
        'updated_at': isoDateTime(updatedAt),
        'revision': revision,
      };

  factory ChurchService.fromMap(Map<String, Object?> map) => ChurchService(
        id: map['id']! as String,
        name: map['name']! as String,
        recurrence: Recurrence.fromCode(map['recurrence'] as String?),
        weekdays: map['weekdays'] as int? ?? 0,
        startDate: parseIsoDate(map['start_date']! as String),
        endDate: map['end_date'] == null
            ? null
            : parseIsoDate(map['end_date']! as String),
        serviceTime: map['service_time']! as String,
        leader: map['leader'] as String?,
        active: (map['active'] as int? ?? 1) == 1,
        createdAt: parseIsoDateTime(map['created_at']! as String),
        updatedAt: parseIsoDateTime(map['updated_at']! as String),
        revision: map['revision'] as int? ?? 1,
      );
}
