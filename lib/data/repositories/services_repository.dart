
import '../../core/ids.dart';
import '../local/app_database.dart';
import '../models/church_service.dart';
import 'audit_writer.dart';
import 'outbox_writer.dart';

class ServicesRepository {
  ServicesRepository(this._database, {required this.deviceId});

  final AppDatabase _database;
  final String deviceId;

  Future<List<ChurchService>> listAll() async {
    final db = await _database.database;
    final rows = await db.query('services', orderBy: 'name COLLATE NOCASE');
    return rows.map(ChurchService.fromMap).toList();
  }

  Future<List<ChurchService>> listActive() async {
    final db = await _database.database;
    final rows = await db.query(
      'services',
      where: 'active = 1',
      orderBy: 'service_time ASC, name COLLATE NOCASE',
    );
    return rows.map(ChurchService.fromMap).toList();
  }

  Future<ChurchService?> findById(String id) async {
    final db = await _database.database;
    final rows = await db.query(
      'services',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : ChurchService.fromMap(rows.first);
  }

  Future<ChurchService> create({
    required String name,
    required Recurrence recurrence,
    required int weekdays,
    required DateTime startDate,
    required String serviceTime,
    required String actor,
    DateTime? endDate,
    String? leader,
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    final service = ChurchService(
      id: newId(),
      name: name.trim(),
      recurrence: recurrence,
      weekdays: weekdays,
      startDate: startDate,
      endDate: endDate,
      serviceTime: serviceTime,
      leader: _clean(leader),
      active: true,
      createdAt: timestamp,
      updatedAt: timestamp,
    );
    _validate(service);
    final db = await _database.database;
    await db.transaction((txn) async {
      await txn.insert('services', service.toMap());
      await AuditWriter.record(
        txn,
        deviceId: deviceId,
        actor: actor,
        entity: 'services',
        entityId: service.id,
        action: 'crear',
        after: service.toMap(),
        now: timestamp,
      );
      await OutboxWriter.enqueue(
        txn,
        deviceId: deviceId,
        entity: 'services',
        entityId: service.id,
        operation: 'upsert',
        payload: service.toMap(),
        now: timestamp,
      );
    });
    return service;
  }

  Future<ChurchService> update({
    required ChurchService service,
    required String actor,
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    _validate(service);
    final db = await _database.database;
    late ChurchService updated;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'services',
        where: 'id = ?',
        whereArgs: [service.id],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('El culto no existe');
      final previous = ChurchService.fromMap(rows.first);
      updated = service.copyWith(
        updatedAt: timestamp,
        revision: previous.revision + 1,
      );
      await txn.update(
        'services',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [service.id],
      );
      await AuditWriter.record(
        txn,
        deviceId: deviceId,
        actor: actor,
        entity: 'services',
        entityId: service.id,
        action: 'editar',
        before: previous.toMap(),
        after: updated.toMap(),
        now: timestamp,
      );
      await OutboxWriter.enqueue(
        txn,
        deviceId: deviceId,
        entity: 'services',
        entityId: service.id,
        operation: 'upsert',
        payload: updated.toMap(),
        now: timestamp,
      );
    });
    return updated;
  }

  Future<ChurchService> setActive({
    required String id,
    required bool active,
    required String actor,
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();
    final db = await _database.database;
    late ChurchService updated;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'services',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('El culto no existe');
      final previous = ChurchService.fromMap(rows.first);
      updated = previous.copyWith(
        active: active,
        updatedAt: timestamp,
        revision: previous.revision + 1,
      );
      await txn.update(
        'services',
        updated.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
      await AuditWriter.record(
        txn,
        deviceId: deviceId,
        actor: actor,
        entity: 'services',
        entityId: id,
        action: active ? 'activar' : 'desactivar',
        before: previous.toMap(),
        after: updated.toMap(),
        now: timestamp,
      );
      await OutboxWriter.enqueue(
        txn,
        deviceId: deviceId,
        entity: 'services',
        entityId: id,
        operation: 'upsert',
        payload: updated.toMap(),
        now: timestamp,
      );
    });
    return updated;
  }

  String? _clean(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  void _validate(ChurchService service) {
    if (service.name.trim().isEmpty) {
      throw ArgumentError('El nombre del culto es obligatorio');
    }
    if (service.recurrence == Recurrence.weekly && service.weekdays == 0) {
      throw ArgumentError('Selecciona al menos un día de la semana');
    }
    final end = service.endDate;
    if (end != null && end.isBefore(service.startDate)) {
      throw ArgumentError('La fecha final no puede ser anterior a la inicial');
    }
  }
}
