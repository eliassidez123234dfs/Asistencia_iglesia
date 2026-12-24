import 'package:sqflite/sqflite.dart';

import '../../core/dates.dart';
import '../../core/ids.dart';
import '../../domain/attendance_views.dart';
import '../../domain/sync_status.dart';
import '../local/app_database.dart';
import '../models/attendance_counts.dart';
import '../models/attendance_record.dart';
import '../models/attendance_revision.dart';
import '../models/church_service.dart';
import '../models/occurrence.dart';
import '../models/operator.dart';
import 'outbox_writer.dart';

class AttendanceRepository {
  AttendanceRepository(this._database, {required this.deviceId});

  final AppDatabase _database;
  final String deviceId;

  /// Cultos del día. Crea las ocurrencias que falten de forma idempotente.
  Future<List<DayOccurrence>> dayView(DateTime date, {DateTime? now}) async {
    final timestamp = now ?? DateTime.now();
    final day = dateOnly(date);
    final db = await _database.database;
    return db.transaction((txn) async {
      final serviceRows = await txn.query('services', where: 'active = 1');
      for (final row in serviceRows) {
        final service = ChurchService.fromMap(row);
        if (!service.occursOn(day)) continue;
        await txn.insert(
          'occurrences',
          Occurrence(
            id: newId(),
            serviceId: service.id,
            scheduledDate: day,
            scheduledTime: service.serviceTime,
            createdAt: timestamp,
          ).toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      final rows = await txn.rawQuery(
        '''
        SELECT o.id AS occurrence_id
        FROM occurrences o
        JOIN services s ON s.id = o.service_id
        LEFT JOIN attendance_records r ON r.occurrence_id = o.id
        WHERE o.scheduled_date = ? AND (s.active = 1 OR r.id IS NOT NULL)
        ORDER BY o.scheduled_time ASC, s.name COLLATE NOCASE ASC
        ''',
        [isoDate(day)],
      );
      final result = <DayOccurrence>[];
      for (final row in rows) {
        final occurrenceId = row['occurrence_id']! as String;
        final occurrence = await _occurrence(txn, occurrenceId);
        final service = await _service(txn, occurrence.serviceId);
        final record = await _recordForOccurrence(txn, occurrenceId);
        final recorder = record?.recordedBy == null
            ? null
            : await _operator(txn, record!.recordedBy!);
        final supporter = record?.supportBy == null
            ? null
            : await _operator(txn, record!.supportBy!);
        result.add(DayOccurrence(
          occurrence: occurrence,
          service: service,
          record: record,
          recorder: recorder,
          supporter: supporter,
        ));
      }
      return result;
    });
  }

  /// Registra o corrige el desglose. Devuelve el registro resultante.
  Future<AttendanceRecord> saveCount({
    required String occurrenceId,
    required AttendanceCounts counts,
    required String operatorId,
    required String actor,
    String? supportOperatorId,
    DateTime? now,
  }) async {
    if (counts.hasNegative) {
      throw ArgumentError('Los conteos no pueden ser negativos');
    }
    if (supportOperatorId != null && supportOperatorId == operatorId) {
      throw ArgumentError('El hermano de apoyo debe ser diferente');
    }
    final total = counts.total;
    final timestamp = now ?? DateTime.now();
    final db = await _database.database;
    return db.transaction((txn) async {
      final occurrence = await _occurrence(txn, occurrenceId);
      final service = await _service(txn, occurrence.serviceId);
      final operator = await _operator(txn, operatorId);
      if (!operator.active) {
        throw StateError('El hermano seleccionado está inactivo');
      }
      Operator? support;
      if (supportOperatorId != null) {
        support = await _operator(txn, supportOperatorId);
        if (!support.active) {
          throw StateError('El hermano de apoyo está inactivo');
        }
      }
      final existing = await _recordForOccurrence(txn, occurrenceId);
      late AttendanceRecord record;
      final revisions = <Map<String, Object?>>[];

      if (existing == null) {
        record = AttendanceRecord(
          id: newId(),
          occurrenceId: occurrenceId,
          total: total,
          counts: counts,
          recordedBy: operatorId,
          supportBy: support?.id,
          recordedAt: timestamp,
          clientUpdatedAt: timestamp,
          revision: 1,
          syncStatus: SyncStatus.pending,
        );
        await txn.insert('attendance_records', record.toMap());
      } else {
        if (existing.total == total &&
            existing.counts == counts &&
            existing.recordedBy == operatorId &&
            existing.supportBy == support?.id) {
          return existing;
        }
        if (existing.total != total || existing.counts != counts) {
          final revision = AttendanceRevision(
            id: newId(),
            recordId: existing.id,
            previousTotal: existing.total,
            newTotal: total,
            changedBy: operatorId,
            changedAt: timestamp,
          );
          await txn.insert('attendance_revisions', revision.toMap());
          revisions.add(revision.toMap());
        }
        record = existing.copyWith(
          total: total,
          counts: counts,
          recordedBy: operatorId,
          supportBy: support?.id,
          clearSupport: support == null,
          clientUpdatedAt: timestamp,
          revision: existing.revision + 1,
          syncStatus: SyncStatus.pending,
          lastError: null,
        );
        await txn.update(
          'attendance_records',
          record.toMap(),
          where: 'id = ?',
          whereArgs: [record.id],
        );
      }

      await OutboxWriter.enqueue(
        txn,
        deviceId: deviceId,
        entity: 'attendance_records',
        entityId: record.id,
        operation: 'upsert',
        payload: {
          'record': record.toMap(),
          'occurrence': occurrence.toMap(),
          'service': service.toMap(),
          'operator': operator.toMap(),
          if (support != null) 'support_operator': support.toMap(),
          'revisions': revisions,
          'actor': actor,
        },
        now: timestamp,
      );
      return record;
    });
  }

  Future<List<AttendanceRow>> listRange({
    required DateTime from,
    required DateTime to,
    String? serviceId,
  }) async {
    final db = await _database.database;
    final where = StringBuffer(
      'o.scheduled_date BETWEEN ? AND ? AND r.id IS NOT NULL',
    );
    final args = <Object?>[isoDate(from), isoDate(to)];
    if (serviceId != null) {
      where.write(' AND o.service_id = ?');
      args.add(serviceId);
    }
    final rows = await db.rawQuery(
      '''
      SELECT r.id AS record_id
      FROM attendance_records r
      JOIN occurrences o ON o.id = r.occurrence_id
      WHERE $where
      ORDER BY o.scheduled_date DESC, o.scheduled_time DESC
      ''',
      args,
    );
    final result = <AttendanceRow>[];
    for (final row in rows) {
      final record = await _record(db, row['record_id']! as String);
      final occurrence = await _occurrence(db, record.occurrenceId);
      final service = await _service(db, occurrence.serviceId);
      final recorder = record.recordedBy == null
          ? null
          : await _operator(db, record.recordedBy!);
      final supporter = record.supportBy == null
          ? null
          : await _operator(db, record.supportBy!);
      result.add(AttendanceRow(
        occurrence: occurrence,
        service: service,
        record: record,
        recorder: recorder,
        supporter: supporter,
      ));
    }
    return result;
  }

  Future<List<RevisionView>> revisionsFor(String recordId) async {
    final db = await _database.database;
    final rows = await db.query(
      'attendance_revisions',
      where: 'record_id = ?',
      whereArgs: [recordId],
      orderBy: 'changed_at DESC',
    );
    final result = <RevisionView>[];
    for (final row in rows) {
      final revision = AttendanceRevision.fromMap(row);
      final changedBy = revision.changedBy == null
          ? null
          : await _operator(db, revision.changedBy!);
      result.add(RevisionView(revision: revision, changedBy: changedBy));
    }
    return result;
  }

  Future<Map<SyncStatus, int>> countsBySyncStatus() async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      'SELECT sync_status, COUNT(*) AS c FROM attendance_records GROUP BY sync_status',
    );
    final counts = <SyncStatus, int>{
      for (final status in SyncStatus.values) status: 0,
    };
    for (final row in rows) {
      counts[SyncStatus.fromCode(row['sync_status'] as String?)] =
          (row['c'] as int?) ?? 0;
    }
    return counts;
  }

  Future<void> markSynced(String recordId, DateTime serverUpdatedAt) async {
    final db = await _database.database;
    await db.update(
      'attendance_records',
      {
        'sync_status': SyncStatus.synced.code,
        'server_updated_at': isoDateTime(serverUpdatedAt),
        'last_error': null,
      },
      where: 'id = ?',
      whereArgs: [recordId],
    );
  }

  Future<void> markSyncError(String recordId, String error) async {
    final db = await _database.database;
    await db.update(
      'attendance_records',
      {'sync_status': SyncStatus.error.code, 'last_error': error},
      where: 'id = ?',
      whereArgs: [recordId],
    );
  }

  Future<void> markConflict(String recordId, String error) async {
    final db = await _database.database;
    await db.update(
      'attendance_records',
      {'sync_status': SyncStatus.conflict.code, 'last_error': error},
      where: 'id = ?',
      whereArgs: [recordId],
    );
  }

  Future<AttendanceRecord> _record(DatabaseExecutor db, String id) async {
    final rows = await db.query(
      'attendance_records',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) throw StateError('El registro no existe');
    return AttendanceRecord.fromMap(rows.first);
  }

  Future<AttendanceRecord?> _recordForOccurrence(
    DatabaseExecutor db,
    String occurrenceId,
  ) async {
    final rows = await db.query(
      'attendance_records',
      where: 'occurrence_id = ?',
      whereArgs: [occurrenceId],
      limit: 1,
    );
    return rows.isEmpty ? null : AttendanceRecord.fromMap(rows.first);
  }

  Future<Occurrence> _occurrence(
    DatabaseExecutor db,
    String id,
  ) async {
    final rows = await db.query(
      'occurrences',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) throw StateError('La ocurrencia no existe');
    return Occurrence.fromMap(rows.first);
  }

  Future<ChurchService> _service(DatabaseExecutor db, String id) async {
    final rows = await db.query(
      'services',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) throw StateError('El culto no existe');
    return ChurchService.fromMap(rows.first);
  }

  Future<Operator> _operator(DatabaseExecutor db, String id) async {
    final rows = await db.query(
      'operators',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) throw StateError('El hermano no existe');
    return Operator.fromMap(rows.first);
  }
}
