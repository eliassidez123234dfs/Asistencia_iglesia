import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../core/dates.dart';
import '../../core/ids.dart';
import 'outbox_writer.dart';

/// Registra auditoría administrativa y la encola para sincronizar.
class AuditWriter {
  AuditWriter._();

  static Future<String> record(
    Transaction txn, {
    required String deviceId,
    required String actor,
    required String entity,
    required String action,
    required DateTime now,
    String? entityId,
    Map<String, Object?>? before,
    Map<String, Object?>? after,
  }) async {
    final id = newId();
    final row = <String, Object?>{
      'id': id,
      'actor': actor,
      'entity': entity,
      'entity_id': entityId,
      'action': action,
      'before_json': before == null ? null : jsonEncode(before),
      'after_json': after == null ? null : jsonEncode(after),
      'created_at': isoDateTime(now),
    };
    await txn.insert('audit_events', row);
    await OutboxWriter.enqueue(
      txn,
      deviceId: deviceId,
      entity: 'audit_events',
      entityId: id,
      operation: 'upsert',
      payload: row,
      now: now,
    );
    return id;
  }
}
