import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'web_database_factory_stub.dart'
    if (dart.library.js_interop) 'web_database_factory.dart';

/// Base de datos local SQLite: fuente inmediata de verdad (RNF-01, RNF-02).
class AppDatabase {
  AppDatabase({DatabaseFactory? factory, String? path})
      : _factory = factory ?? createPlatformDatabaseFactory(),
        _databasePath = path;

  final DatabaseFactory _factory;
  final String? _databasePath;
  Database? _db;

  static const int schemaVersion = 4;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null) return existing;
    final dbPath =
        _databasePath ?? p.join(await _factory.getDatabasesPath(), 'iglesia.db');
    final db = await _factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _createSchema,
        onUpgrade: _upgrade,
      ),
    );
    _db = db;
    return db;
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  static Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE operators (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        active INTEGER NOT NULL DEFAULT 1,
        is_admin INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        revision INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE services (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        recurrence TEXT NOT NULL,
        weekdays INTEGER NOT NULL DEFAULT 0,
        start_date TEXT NOT NULL,
        end_date TEXT,
        service_time TEXT NOT NULL,
        leader TEXT,
        active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        revision INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE occurrences (
        id TEXT PRIMARY KEY,
        service_id TEXT NOT NULL REFERENCES services(id),
        scheduled_date TEXT NOT NULL,
        scheduled_time TEXT NOT NULL,
        created_at TEXT NOT NULL,
        UNIQUE (service_id, scheduled_date, scheduled_time)
      )
    ''');

    await db.execute('''
      CREATE TABLE attendance_records (
        id TEXT PRIMARY KEY,
        occurrence_id TEXT NOT NULL UNIQUE REFERENCES occurrences(id),
        total INTEGER NOT NULL CHECK (total >= 0),
        children INTEGER CHECK (children IS NULL OR children >= 0),
        teens INTEGER CHECK (teens IS NULL OR teens >= 0),
        brothers INTEGER CHECK (brothers IS NULL OR brothers >= 0),
        sisters INTEGER CHECK (sisters IS NULL OR sisters >= 0),
        visitors INTEGER CHECK (visitors IS NULL OR visitors >= 0),
        facebook INTEGER CHECK (facebook IS NULL OR facebook >= 0),
        youtube INTEGER CHECK (youtube IS NULL OR youtube >= 0),
        recorded_by TEXT,
        support_by TEXT,
        recorded_at TEXT NOT NULL,
        client_updated_at TEXT NOT NULL,
        server_updated_at TEXT,
        revision INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        last_error TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE attendance_revisions (
        id TEXT PRIMARY KEY,
        record_id TEXT NOT NULL REFERENCES attendance_records(id),
        previous_total INTEGER NOT NULL,
        new_total INTEGER NOT NULL,
        changed_by TEXT,
        changed_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE audit_events (
        id TEXT PRIMARY KEY,
        actor TEXT NOT NULL,
        entity TEXT NOT NULL,
        entity_id TEXT,
        action TEXT NOT NULL,
        before_json TEXT,
        after_json TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE outbox (
        id TEXT PRIMARY KEY,
        device_id TEXT NOT NULL,
        entity TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        operation TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'pending',
        attempts INTEGER NOT NULL DEFAULT 0,
        last_error TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_conflicts (
        id TEXT PRIMARY KEY,
        entity TEXT NOT NULL,
        entity_id TEXT NOT NULL,
        local_json TEXT NOT NULL,
        remote_json TEXT NOT NULL,
        message TEXT,
        created_at TEXT NOT NULL,
        resolved INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_outbox_status ON outbox(status, created_at)',
    );
    await db.execute(
      'CREATE INDEX idx_conflicts_resolved ON sync_conflicts(resolved)',
    );
    await db.execute(
      'CREATE INDEX idx_attendance_recorded ON attendance_records(recorded_at)',
    );
    await db.execute(
      'CREATE INDEX idx_occurrences_date ON occurrences(scheduled_date)',
    );
    await db.execute(
      'CREATE INDEX idx_audit_created ON audit_events(created_at)',
    );
  }

  static Future<void> _upgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      for (final column in const [
        'children',
        'teens',
        'brothers',
        'sisters',
        'visitors',
        'facebook',
        'youtube',
      ]) {
        await db.execute(
          'ALTER TABLE attendance_records ADD COLUMN $column INTEGER '
          'CHECK ($column IS NULL OR $column >= 0)',
        );
      }
    }
    if (oldVersion < 3) {
      await db.execute(
        'ALTER TABLE attendance_records ADD COLUMN support_by TEXT',
      );
    }
    if (oldVersion < 4) {
      await db.execute(
        'ALTER TABLE operators ADD COLUMN is_admin INTEGER NOT NULL DEFAULT 0',
      );
    }
  }
}
