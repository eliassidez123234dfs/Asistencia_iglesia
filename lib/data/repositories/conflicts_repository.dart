import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../core/dates.dart';
import '../../domain/sync_status.dart';
import '../local/app_database.dart';
import '../models/attendance_counts.dart';
import '../models/sync_conflict.dart';
import 'outbox_writer.dart';

/// Resolución administrativa de conflictos conservando ambas versiones (RF-09).
class ConflictsRepository {
  ConflictsRepository(this._database, {required this.deviceId});

  final AppDatabase _database;
  final String deviceId;

  Future<List<SyncConflict>> listOpen() async {
    final db = await _database.database;
    final rows = await db.query(
      'sync_conflicts',
      where: 'resolved = 0',
      orderBy: 'created_at DESC',
    );
    return rows.map(SyncConflict.fromMap).toList();
  }

  Future<int> countOpen() async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM sync_conflicts WHERE resolved = 0',
    );
    return (rows.first['c'] as int?) ?? 0;
  }

  /// Conserva el valor local y lo reenvía con una revisión superior.
  Future<void> resolveKeepLocal(SyncConflict conflict, {DateTime? now}) async {
    final timestamp = now ?? DateTime.now();
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.update(
        'sync_conflicts',
        {'resolved': 1},
        where: 'id = ?',
        whereArgs: [conflict.id],
      );
      final entity = conflict.entity;
      final remoteRevision = (conflict.remote['revision'] as int?) ?? 0;
      if (entity == 'attendance_records') {
        final payload = Map<String, Object?>.from(conflict.local);
        final record = Map<String, Object?>.from(
          payload['record']! as Map<String, Object?>,
        );
        final id = record['id']! as String;
        final localRevision = (record['revision'] as int?) ?? 1;
        final newRevision =
            (localRevision > remoteRevision ? localRevision : remoteRevision) + 1;
        record['revision'] = newRevision;
        record['sync_status'] = SyncStatus.pending.code;
        record['last_error'] = null;
        record['client_updated_at'] = isoDateTime(timestamp);
        payload['record'] = record;
        await txn.update(
          'attendance_records',
          {
            'revision': newRevision,
            'sync_status': SyncStatus.pending.code,
            'last_error': null,
            'client_updated_at': isoDateTime(timestamp),
          },
          where: 'id = ?',
          whereArgs: [id],
        );
        await OutboxWriter.enqueue(
          txn,
          deviceId: deviceId,
          entity: entity,
          entityId: conflict.entityId,
          operation: 'upsert',
          payload: payload,
          now: timestamp,
        );
      } else if (entity == 'services' || entity == 'operators') {
        final table = entity;
        final payload = Map<String, Object?>.from(conflict.local);
        final localRevision = (payload['revision'] as int?) ?? 1;
        final newRevision =
            (localRevision > remoteRevision ? localRevision : remoteRevision) + 1;
        payload['revision'] = newRevision;
        payload['updated_at'] = isoDateTime(timestamp);
        await txn.update(
          table,
          {'revision': newRevision, 'updated_at': isoDateTime(timestamp)},
          where: 'id = ?',
          whereArgs: [conflict.entityId],
        );
        await OutboxWriter.enqueue(
          txn,
          deviceId: deviceId,
          entity: entity,
          entityId: conflict.entityId,
          operation: 'upsert',
          payload: payload,
          now: timestamp,
        );
      } else {
        await OutboxWriter.enqueue(
          txn,
          deviceId: deviceId,
          entity: entity,
          entityId: conflict.entityId,
          operation: 'upsert',
          payload: conflict.local,
          now: timestamp,
        );
      }
    });
  }

  /// Descarta la versión local y adopta la del servidor.
  Future<void> resolveKeepRemote(
    SyncConflict conflict, {
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.update(
        'sync_conflicts',
        {'resolved': 1},
        where: 'id = ?',
        whereArgs: [conflict.id],
      );
      final remote = conflict.remote;
      switch (conflict.entity) {
        case 'attendance_records':
          final record = remote['record'] is Map
              ? Map<String, Object?>.from(remote['record'] as Map)
              : remote;
          final values = <String, Object?>{
            'client_updated_at':
                record['client_updated_at'] ?? isoDateTime(timestamp),
            'revision': record['revision'] ?? 1,
            'sync_status': SyncStatus.synced.code,
            'server_updated_at':
                record['server_updated_at'] ?? isoDateTime(timestamp),
            'last_error': null,
          };
          if (record['total'] != null) values['total'] = record['total'];
          final remoteCounts = AttendanceCounts.fromColumns(record);
          if (remoteCounts == null) {
            for (final column in AttendanceCounts.columns) {
              values[column] = null;
            }
          } else {
            values['children'] = remoteCounts.children;
            values['teens'] = remoteCounts.teens;
            values['brothers'] = remoteCounts.brothers;
            values['sisters'] = remoteCounts.sisters;
            values['visitors'] = remoteCounts.visitors;
            values['facebook'] = remoteCounts.facebook;
            values['youtube'] = remoteCounts.youtube;
          }
          if (record.containsKey('recorded_by')) {
            values['recorded_by'] = record['recorded_by'];
          }
          if (record.containsKey('support_by')) {
            values['support_by'] = record['support_by'];
          }
          if (record['recorded_at'] != null) {
            values['recorded_at'] = record['recorded_at'];
          }
          await txn.update(
            'attendance_records',
            values,
            where: 'id = ?',
            whereArgs: [conflict.entityId],
          );
        case 'services':
          await _updateFromRemote(
            txn,
            'services',
            conflict.entityId,
            remote,
            const [
              'name',
              'recurrence',
              'weekdays',
              'start_date',
              'end_date',
              'service_time',
              'leader',
              'active',
              'created_at',
              'updated_at',
              'revision',
            ],
          );
        case 'operators':
          await _updateFromRemote(
            txn,
            'operators',
            conflict.entityId,
            remote,
            const [
              'name',
              'active',
              'is_admin',
              'created_at',
              'updated_at',
              'revision',
            ],
          );
      }
    });
  }

  Future<void> _updateFromRemote(
    Transaction txn,
    String table,
    String id,
    Map<String, Object?> remote,
    List<String> columns,
  ) async {
    final values = <String, Object?>{};
    for (final column in columns) {
      if (!remote.containsKey(column)) continue;
      final value = remote[column];
      if (column == 'active' || column == 'is_admin') {
        values[column] = value == true || value == 1 ? 1 : 0;
      } else if (column == 'weekdays' && value == null) {
        values[column] = 0;
      } else if (column == 'recurrence' || column == 'name' || column == 'service_time') {
        if (value != null) values[column] = value;
      } else if (value != null) {
        values[column] = value;
      }
    }
    if (values.isEmpty) return;
    await txn.update(table, values, where: 'id = ?', whereArgs: [id]);
  }
}

/// Decodifica un JSON de conflicto para mostrarlo en la interfaz.
Map<String, Object?> decodeConflictJson(String value) =>
    jsonDecode(value) as Map<String, Object?>;
