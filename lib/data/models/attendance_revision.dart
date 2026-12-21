import '../../core/dates.dart';

/// Historial de una corrección de conteo (RF-06).
class AttendanceRevision {
  const AttendanceRevision({
    required this.id,
    required this.recordId,
    required this.previousTotal,
    required this.newTotal,
    required this.changedAt,
    this.changedBy,
  });

  final String id;
  final String recordId;
  final int previousTotal;
  final int newTotal;
  final String? changedBy;
  final DateTime changedAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'record_id': recordId,
        'previous_total': previousTotal,
        'new_total': newTotal,
        'changed_by': changedBy,
        'changed_at': isoDateTime(changedAt),
      };

  factory AttendanceRevision.fromMap(Map<String, Object?> map) =>
      AttendanceRevision(
        id: map['id']! as String,
        recordId: map['record_id']! as String,
        previousTotal: map['previous_total']! as int,
        newTotal: map['new_total']! as int,
        changedBy: map['changed_by'] as String?,
        changedAt: parseIsoDateTime(map['changed_at']! as String),
      );
}
