import 'dart:convert';

import '../core/dates.dart';
import '../core/ids.dart';
import '../data/local/app_database.dart';
import '../data/models/outbox_operation.dart';
import '../data/repositories/outbox_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../domain/sync_status.dart';
import 'remote_gateway.dart';
import 'supabase_gateway.dart';

class SyncSummary {
  const SyncSummary({
    required this.sent,
    required this.conflicts,
    required this.failed,
    this.skipped = false,
    this.message,
  });

  final int sent;
  final int conflicts;
  final int failed;
  final bool skipped;
  final String? message;

  bool get hasErrors => failed > 0 || conflicts > 0;
}

typedef GatewayFactory = RemoteGateway Function(String url, String anonKey);

/// Motor de sincronización: envía la cola durable y solo marca como
/// sincronizado lo que el servidor confirma (RF-09, RNF-02).
class SyncEngine {
  SyncEngine({
    required this.database,
    required this.settings,
    required this.outbox,
    GatewayFactory? gatewayFactory,
    DateTime Function()? clock,
  })  : _gatewayFactory = gatewayFactory ??
            ((url, key) => SupabaseRpcGateway(url: url, anonKey: key)),
        _clock = clock ?? DateTime.now;

  final AppDatabase database;
  final SettingsRepository settings;
  final OutboxRepository outbox;
  final GatewayFactory _gatewayFactory;
  final DateTime Function() _clock;

  bool _running = false;

  Future<SyncSummary> syncNow() async {
    if (_running) {
      return const SyncSummary(
        sent: 0,
        conflicts: 0,
        failed: 0,
        skipped: true,
        message: 'Ya hay una sincronización en curso.',
      );
    }
    _running = true;
    try {
      return await _run();
    } finally {
      _running = false;
    }
  }

  Future<SyncSummary> _run() async {
    final url = await settings.get(SettingsRepository.supabaseUrlKey);
    final key = await settings.get(SettingsRepository.supabaseAnonKeyKey);
    if (url == null || url.trim().isEmpty || key == null || key.trim().isEmpty) {
      return const SyncSummary(
        sent: 0,
        conflicts: 0,
        failed: 0,
        skipped: true,
        message: 'Configure la URL y la clave pública de Supabase.',
      );
    }
    final gateway = _gatewayFactory(url.trim(), key.trim());
    // Reintenta también las operaciones que fallaron antes.
    await outbox.resetFailedToPending();
    final operations = await outbox.pending(limit: 100);

    var sent = 0;
    var conflicts = 0;
    var failed = 0;
    var contacted = false;
    for (final operation in operations) {
      final result = await gateway.push(operation);
      contacted = true;
      switch (result.status) {
        case PushStatus.applied:
          await _markApplied(operation, result.serverTime ?? _clock());
          sent++;
        case PushStatus.conflict:
          await _markConflict(operation, result);
          conflicts++;
        case PushStatus.retryable:
          await _markRetryable(operation, result.message ?? 'Error de red');
          failed++;
      }
    }
    if (contacted) {
      await settings.set(
        SettingsRepository.lastSyncAtKey,
        isoDateTime(_clock()),
      );
      await outbox.purgeSent(now: _clock());
    }
    if (operations.isEmpty) {
      return const SyncSummary(sent: 0, conflicts: 0, failed: 0);
    }
    return SyncSummary(sent: sent, conflicts: conflicts, failed: failed);
  }

  Future<void> _markApplied(OutboxOperation operation, DateTime serverTime) async {
    final db = await database.database;
    await db.transaction((txn) async {
      await txn.update(
        'outbox',
        {'status': OutboxStatus.sent.code, 'last_error': null},
        where: 'id = ?',
        whereArgs: [operation.id],
      );
      if (operation.entity == 'attendance_records') {
        final record = operation.payload['record'] as Map<String, Object?>?;
        if (record == null) return;
        final id = record['id'] as String?;
        final revision = record['revision'] as int?;
        if (id == null || revision == null) return;
        // Solo confirmar si el registro no cambió mientras se enviaba.
        await txn.rawUpdate(
          '''
          UPDATE attendance_records
          SET sync_status = ?, server_updated_at = ?, last_error = NULL
          WHERE id = ? AND revision = ? AND sync_status != ?
          ''',
          [
            SyncStatus.synced.code,
            isoDateTime(serverTime),
            id,
            revision,
            SyncStatus.conflict.code,
          ],
        );
      }
    });
  }

  Future<void> _markConflict(OutboxOperation operation, PushResult result) async {
    final db = await database.database;
    final now = _clock();
    await db.transaction((txn) async {
      await txn.update(
        'outbox',
        {
          'status': OutboxStatus.conflict.code,
          'last_error': result.message,
        },
        where: 'id = ?',
        whereArgs: [operation.id],
      );
      await txn.insert('sync_conflicts', {
        'id': newId(),
        'entity': operation.entity,
        'entity_id': operation.entityId,
        'local_json': jsonEncode(operation.payload),
        'remote_json': jsonEncode(result.remote ?? <String, Object?>{}),
        'message': result.message,
        'created_at': isoDateTime(now),
        'resolved': 0,
      });
      if (operation.entity == 'attendance_records') {
        final record = operation.payload['record'] as Map<String, Object?>?;
        final id = record?['id'] as String?;
        final revision = record?['revision'] as int?;
        if (id != null && revision != null) {
          await txn.update(
            'attendance_records',
            {
              'sync_status': SyncStatus.conflict.code,
              'last_error': result.message,
            },
            where: 'id = ? AND revision = ?',
            whereArgs: [id, revision],
          );
        }
      }
    });
  }

  Future<void> _markRetryable(OutboxOperation operation, String message) async {
    final db = await database.database;
    await db.transaction((txn) async {
      await txn.rawUpdate(
        'UPDATE outbox SET status = ?, attempts = attempts + 1, last_error = ? '
        'WHERE id = ?',
        [OutboxStatus.failed.code, message, operation.id],
      );
      if (operation.entity == 'attendance_records') {
        final record = operation.payload['record'] as Map<String, Object?>?;
        final id = record?['id'] as String?;
        final revision = record?['revision'] as int?;
        if (id != null && revision != null) {
          await txn.update(
            'attendance_records',
            {
              'sync_status': SyncStatus.error.code,
              'last_error': message,
            },
            where: 'id = ? AND revision = ? AND sync_status != ?',
            whereArgs: [id, revision, SyncStatus.conflict.code],
          );
        }
      }
    });
  }
}
