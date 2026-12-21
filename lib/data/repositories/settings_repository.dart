import 'package:sqflite/sqflite.dart';

import '../../core/ids.dart';
import '../local/app_database.dart';

/// Preferencias y datos de instalación (device id, URL/clave de Supabase).
class SettingsRepository {
  SettingsRepository(this._database);

  final AppDatabase _database;

  static const String deviceIdKey = 'device_id';
  static const String supabaseUrlKey = 'supabase_url';
  static const String supabaseAnonKeyKey = 'supabase_anon_key';
  static const String recoveryAcknowledgedKey = 'recovery_acknowledged';
  static const String lastSyncAtKey = 'last_sync_at';

  Future<String?> get(String key) async {
    final db = await _database.database;
    final rows = await db.query(
      'settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> set(String key, String value) async {
    final db = await _database.database;
    await db.insert(
      'settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> remove(String key) async {
    final db = await _database.database;
    await db.delete('settings', where: 'key = ?', whereArgs: [key]);
  }

  Future<String> deviceId() async {
    final existing = await get(deviceIdKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final created = newId();
    await set(deviceIdKey, created);
    return created;
  }

  Future<bool> getBool(String key) async => await get(key) == 'true';

  Future<void> setBool(String key, bool value) async =>
      set(key, value ? 'true' : 'false');
}
