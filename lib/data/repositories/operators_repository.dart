import 'package:sqflite/sqflite.dart';

import '../../core/ids.dart';
import '../local/app_database.dart';
import '../models/operator.dart';
import 'audit_writer.dart';
import 'outbox_writer.dart';

class OperatorsRepository {
  OperatorsRepository(this._database, {required this.deviceId});

  final AppDatabase _database;
  final String deviceId;

  Future<List<Operator>> listAll() async {
    final db = await _database.database;
    final rows = await db.query('operators', orderBy: 'name COLLATE NOCASE');
    return rows.map(Operator.fromMap).toList();
  }

  Future<List<Operator>> listActive() async {
    final db = await _database.database;
    final rows = await db.query(
      'operators',
      where: 'active = 1',
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(Operator.fromMap).toList();
  }

  Future<Operator?> findById(String id) async {
    final db = await _database.database;
    final rows = await db.query(
      'operators',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Operator.fromMap(rows.first);
  }

  Future<Operator> create({
    required String name,
    required String actor,
    bool isAdmin = false,
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    final operator = Operator(
      id: newId(),
      name: name.trim(),
      active: true,
      isAdmin: isAdmin,
      createdAt: timestamp,
      updatedAt: timestamp,
    );
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.insert('operators', operator.toMap());
      await AuditWriter.record(
        txn,
        deviceId: deviceId,
        actor: actor,
        entity: 'operators',
        entityId: operator.id,
        action: 'crear',
        after: operator.toMap(),
        now: timestamp,
      );
      await OutboxWriter.enqueue(
        txn,
        deviceId: deviceId,
        entity: 'operators',
        entityId: operator.id,
        operation: 'upsert',
        payload: operator.toMap(),
        now: timestamp,
      );
    });
    return operator;
  }

  Future<Operator> rename({
    required String id,
    required String name,
    required String actor,
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    final db = await _database.database;
    late Operator updated;
    await db.transaction((txn) async {
      final previous = await _require(txn, id);
      updated = previous.copyWith(
        name: name.trim(),
        updatedAt: timestamp,
        revision: previous.revision + 1,
      );
      await txn.update(
        'operators',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
      await AuditWriter.record(
        txn,
        deviceId: deviceId,
        actor: actor,
        entity: 'operators',
        entityId: id,
        action: 'editar',
        before: previous.toMap(),
        after: updated.toMap(),
        now: timestamp,
      );
      await OutboxWriter.enqueue(
        txn,
        deviceId: deviceId,
        entity: 'operators',
        entityId: id,
        operation: 'upsert',
        payload: updated.toMap(),
        now: timestamp,
      );
    });
    return updated;
  }

  Future<Operator> setActive({
    required String id,
    required bool active,
    required String actor,
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    final db = await _database.database;
    late Operator updated;
    await db.transaction((txn) async {
      final previous = await _require(txn, id);
      updated = previous.copyWith(
        active: active,
        updatedAt: timestamp,
        revision: previous.revision + 1,
      );
      await txn.update(
        'operators',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
      await AuditWriter.record(
        txn,
        deviceId: deviceId,
        actor: actor,
        entity: 'operators',
        entityId: id,
        action: active ? 'activar' : 'desactivar',
        before: previous.toMap(),
        after: updated.toMap(),
        now: timestamp,
      );
      await OutboxWriter.enqueue(
        txn,
        deviceId: deviceId,
        entity: 'operators',
        entityId: id,
        operation: 'upsert',
        payload: updated.toMap(),
        now: timestamp,
      );
    });
    return updated;
  }

  Future<Operator> setAdmin({
    required String id,
    required bool isAdmin,
    required String actor,
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    final db = await _database.database;
    late Operator updated;
    await db.transaction((txn) async {
      final previous = await _require(txn, id);
      updated = previous.copyWith(
        isAdmin: isAdmin,
        updatedAt: timestamp,
        revision: previous.revision + 1,
      );
      await txn.update(
        'operators',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
      await AuditWriter.record(
        txn,
        deviceId: deviceId,
        actor: actor,
        entity: 'operators',
        entityId: id,
        action: isAdmin ? 'hacer administrador' : 'quitar administrador',
        before: previous.toMap(),
        after: updated.toMap(),
        now: timestamp,
      );
      await OutboxWriter.enqueue(
        txn,
        deviceId: deviceId,
        entity: 'operators',
        entityId: id,
        operation: 'upsert',
        payload: updated.toMap(),
        now: timestamp,
      );
    });
    return updated;
  }

  Future<Operator> _require(Transaction txn, String id) async {
    final rows = await txn.query(
      'operators',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) throw StateError('El hermano no existe');
    return Operator.fromMap(rows.first);
  }
}
