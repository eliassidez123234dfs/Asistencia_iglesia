import '../../core/dates.dart';

/// Ocurrencia concreta de un culto en una fecha y hora.
class Occurrence {
  const Occurrence({
    required this.id,
    required this.serviceId,
    required this.scheduledDate,
    required this.scheduledTime,
    required this.createdAt,
  });

  final String id;
  final String serviceId;
  final DateTime scheduledDate;
  final String scheduledTime;
  final DateTime createdAt;

  String get naturalKey =>
      '$serviceId|${isoDate(scheduledDate)}|$scheduledTime';

  Map<String, Object?> toMap() => {
        'id': id,
        'service_id': serviceId,
        'scheduled_date': isoDate(scheduledDate),
        'scheduled_time': scheduledTime,
        'created_at': isoDateTime(createdAt),
      };

  factory Occurrence.fromMap(Map<String, Object?> map) => Occurrence(
        id: map['id']! as String,
        serviceId: map['service_id']! as String,
        scheduledDate: parseIsoDate(map['scheduled_date']! as String),
        scheduledTime: map['scheduled_time']! as String,
        createdAt: parseIsoDateTime(map['created_at']! as String),
      );
}
