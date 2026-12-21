
import '../local/app_database.dart';
import '../models/outbox_operation.dart';

class OutboxRepository {
  OutboxRepository(this._database);

  final AppDatabase _database;

  Future<List<OutboxOperation>> pending({int limit = 50}) async {
    final db = await _database.database;
    final rows = await db.query(
      'outbox',
      where: 'status IN (?, ?)',
      whereArgs: [OutboxStatus.pending.code, OutboxStatus.failed.code],
      orderBy: 'created_at ASC',
      limit: limit,
    );
    return rows.map(OutboxOperation.fromMap).toList();
  }

  Future<int> pendingCount() async {
    final db = await _database.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM outbox WHERE status IN (?, ?)',
      [OutboxStatus.pending.code, OutboxStatus.failed.code],
    );
    return (result.first['c'] as int?) ?? 0;
  }

  Future<Map<OutboxStatus, int>> countsByStatus() async {
    final db = await _database.database;
    final rows = await db.rawQuery(
      'SELECT status, COUNT(*) AS c FROM outbox GROUP BY status',
    );
    final counts = <OutboxStatus, int>{
      for (final status in OutboxStatus.values) status: 0,
    };
    for (final row in rows) {
      counts[OutboxStatus.fromCode(row['status'] as String?)] =
          (row['c'] as int?) ?? 0;
    }
    return counts;
  }

  Future<void> markSent(String id) async {
    final db = await _database.database;
    await db.update(
      'outbox',
      {'status': OutboxStatus.sent.code, 'last_error': null},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> markFailed(String id, String error, {int attempts = 1}) async {
    final db = await _database.database;
    await db.rawUpdate(
      'UPDATE outbox SET status = ?, attempts = attempts + ?, '
      'last_error = ? WHERE id = ?',
      [OutboxStatus.failed.code, attempts, error, id],
    );
  }

  Future<void> resetFailedToPending() async {
    final db = await _database.database;
    await db.update(
      'outbox',
      {'status': OutboxStatus.pending.code},
      where: 'status = ?',
      whereArgs: [OutboxStatus.failed.code],
    );
  }

  /// Purga operaciones enviadas hace más de [olderThan] días.
  Future<void> purgeSent({int olderThan = 30, DateTime? now}) async {
    final db = await _database.database;
    final reference = (now ?? DateTime.now())
        .subtract(Duration(days: olderThan))
        .toIso8601String();
    await db.delete(
      'outbox',
      where: 'status = ? AND created_at < ?',
      whereArgs: [OutboxStatus.sent.code, reference],
    );
  }

  Future<List<OutboxOperation>> all({int limit = 200}) async {
    final db = await _database.database;
    final rows = await db.query('outbox', orderBy: 'created_at DESC', limit: limit);
    return rows.map(OutboxOperation.fromMap).toList();
  }
}
