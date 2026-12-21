import '../local/app_database.dart';
import '../models/audit_event.dart';

class AuditRepository {
  AuditRepository(this._database);

  final AppDatabase _database;

  Future<List<AuditEvent>> list({int limit = 200, String? entity}) async {
    final db = await _database.database;
    final rows = await db.query(
      'audit_events',
      where: entity == null ? null : 'entity = ?',
      whereArgs: entity == null ? null : [entity],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(AuditEvent.fromMap).toList();
  }
}
