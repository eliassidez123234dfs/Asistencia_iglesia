import '../../core/dates.dart';
import '../../domain/sync_status.dart';
import 'attendance_counts.dart';

/// Conteo total de asistentes para una ocurrencia.
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.occurrenceId,
    required this.total,
    required this.recordedAt,
    required this.clientUpdatedAt,
    required this.revision,
    required this.syncStatus,
    this.counts,
    this.recordedBy,
    this.supportBy,
    this.serverUpdatedAt,
    this.lastError,
  });

  final String id;
  final String occurrenceId;
  final int total;
  final AttendanceCounts? counts;
  final String? recordedBy;
  final String? supportBy;
  final DateTime recordedAt;
  final DateTime clientUpdatedAt;
  final DateTime? serverUpdatedAt;
  final int revision;
  final SyncStatus syncStatus;
  final String? lastError;

  AttendanceRecord copyWith({
    int? total,
    AttendanceCounts? counts,
    bool clearCounts = false,
    String? recordedBy,
    String? supportBy,
    bool clearSupport = false,
    DateTime? recordedAt,
    DateTime? clientUpdatedAt,
    DateTime? serverUpdatedAt,
    int? revision,
    SyncStatus? syncStatus,
    String? lastError,
  }) {
    return AttendanceRecord(
      id: id,
      occurrenceId: occurrenceId,
      total: total ?? this.total,
      counts: clearCounts ? null : counts ?? this.counts,
      recordedBy: recordedBy ?? this.recordedBy,
      supportBy: clearSupport ? null : supportBy ?? this.supportBy,
      recordedAt: recordedAt ?? this.recordedAt,
      clientUpdatedAt: clientUpdatedAt ?? this.clientUpdatedAt,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      revision: revision ?? this.revision,
      syncStatus: syncStatus ?? this.syncStatus,
      lastError: lastError ?? this.lastError,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'occurrence_id': occurrenceId,
        'total': total,
        'children': counts?.children,
        'teens': counts?.teens,
        'brothers': counts?.brothers,
        'sisters': counts?.sisters,
        'visitors': counts?.visitors,
        'facebook': counts?.facebook,
        'youtube': counts?.youtube,
        'recorded_by': recordedBy,
        'support_by': supportBy,
        'recorded_at': isoDateTime(recordedAt),
        'client_updated_at': isoDateTime(clientUpdatedAt),
        'server_updated_at':
            serverUpdatedAt == null ? null : isoDateTime(serverUpdatedAt!),
        'revision': revision,
        'sync_status': syncStatus.code,
        'last_error': lastError,
      };

  factory AttendanceRecord.fromMap(Map<String, Object?> map) =>
      AttendanceRecord(
        id: map['id']! as String,
        occurrenceId: map['occurrence_id']! as String,
        total: map['total']! as int,
        counts: AttendanceCounts.fromColumns(map),
        recordedBy: map['recorded_by'] as String?,
        supportBy: map['support_by'] as String?,
        recordedAt: parseIsoDateTime(map['recorded_at']! as String),
        clientUpdatedAt: parseIsoDateTime(map['client_updated_at']! as String),
        serverUpdatedAt: map['server_updated_at'] == null
            ? null
            : parseIsoDateTime(map['server_updated_at']! as String),
        revision: map['revision'] as int? ?? 1,
        syncStatus: SyncStatus.fromCode(map['sync_status'] as String?),
        lastError: map['last_error'] as String?,
      );
}
