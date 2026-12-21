import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../core/ids.dart';
import '../models/outbox_operation.dart';

/// Escritura de operaciones en la cola durable, dentro de una transacción.
class OutboxWriter {
  OutboxWriter._();

  static Future<void> enqueue(
    Transaction txn, {
    required String deviceId,
    required String entity,
    required String entityId,
    required String operation,
    required Map<String, Object?> payload,
    required DateTime now,
  }) async {
    await txn.insert('outbox', {
      'id': newId(),
      'device_id': deviceId,
      'entity': entity,
      'entity_id': entityId,
      'operation': operation,
      'payload_json': jsonEncode(payload),
      'status': OutboxStatus.pending.code,
      'attempts': 0,
      'created_at': now.toIso8601String(),
    });
  }
}
