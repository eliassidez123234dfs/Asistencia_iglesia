import 'package:app_iglesia/core/dates.dart';
import 'package:app_iglesia/data/local/app_database.dart';
import 'package:app_iglesia/data/models/attendance_counts.dart';
import 'package:app_iglesia/data/models/church_service.dart';
import 'package:app_iglesia/data/repositories/attendance_repository.dart';
import 'package:app_iglesia/data/repositories/audit_repository.dart';
import 'package:app_iglesia/data/repositories/operators_repository.dart';
import 'package:app_iglesia/data/repositories/outbox_repository.dart';
import 'package:app_iglesia/data/repositories/services_repository.dart';
import 'package:app_iglesia/domain/sync_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late AppDatabase database;
  late OperatorsRepository operators;
  late ServicesRepository services;
  late AttendanceRepository attendance;
  late AuditRepository audit;
  late OutboxRepository outbox;

  const deviceId = 'device-test';

  setUp(() {
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    operators = OperatorsRepository(database, deviceId: deviceId);
    services = ServicesRepository(database, deviceId: deviceId);
    attendance = AttendanceRepository(database, deviceId: deviceId);
    audit = AuditRepository(database);
    outbox = OutboxRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('hermanos: crear, renombrar y desactivar deja auditoría y cola', () async {
    final created = await operators.create(name: 'Ana', actor: 'Administración');
    expect((await operators.listActive()).single.name, 'Ana');

    await operators.rename(id: created.id, name: 'Ana María', actor: 'Administración');
    final renamed = await operators.findById(created.id);
    expect(renamed!.name, 'Ana María');
    expect(renamed.revision, 2);

    await operators.setActive(
      id: created.id,
      active: false,
      actor: 'Administración',
    );
    expect(await operators.listActive(), isEmpty);
    expect((await operators.listAll()).single.active, isFalse);

    expect((await audit.list()).length, 3);
    // 3 operaciones de hermano + 3 eventos de auditoría encolados.
    expect(await outbox.pendingCount(), 6);
  });

  test('culto semanal crea una sola ocurrencia por fecha', () async {
    final service = await services.create(
      name: 'Culto dominical',
      recurrence: Recurrence.weekly,
      weekdays: weekdayBit(DateTime(2026, 12, 27)),
      startDate: DateTime(2026, 12, 1),
      serviceTime: '10:00',
      leader: 'Hermano Pedro',
      actor: 'Administración',
    );

    final sunday = DateTime(2026, 12, 27);
    final first = await attendance.dayView(sunday);
    final second = await attendance.dayView(sunday);

    expect(first.length, 1);
    expect(second.length, 1);
    expect(first.single.occurrence.id, second.single.occurrence.id);
    expect(first.single.service.id, service.id);
    expect(first.single.recorder, isNull);

    // Un día que no corresponde no genera ocurrencia.
    expect(await attendance.dayView(DateTime(2026, 12, 28)), isEmpty);
  });

  test('guardar y corregir conserva revisión y no duplica', () async {
    final operator = await operators.create(
      name: 'Ana',
      actor: 'Administración',
    );
    final support = await operators.create(
      name: 'Luis',
      actor: 'Administración',
    );
    await services.create(
      name: 'Culto dominical',
      recurrence: Recurrence.weekly,
      weekdays: 64,
      startDate: DateTime(2026, 12, 1),
      serviceTime: '10:00',
      actor: 'Administración',
    );
    final day = await attendance.dayView(DateTime(2026, 12, 27));
    final occurrenceId = day.single.occurrence.id;

    final first = await attendance.saveCount(
      occurrenceId: occurrenceId,
      counts: const AttendanceCounts(
        children: 20,
        teens: 15,
        brothers: 40,
        sisters: 35,
        visitors: 10,
      ),
      operatorId: operator.id,
      supportOperatorId: support.id,
      actor: 'Recepción',
    );
    expect(first.total, 120);
    expect(first.supportBy, support.id);
    expect(
      first.counts,
      const AttendanceCounts(
        children: 20,
        teens: 15,
        brothers: 40,
        sisters: 35,
        visitors: 10,
      ),
    );
    expect(first.revision, 1);
    expect(first.syncStatus, SyncStatus.pending);

    final corrected = await attendance.saveCount(
      occurrenceId: occurrenceId,
      counts: const AttendanceCounts(
        children: 20,
        teens: 15,
        brothers: 40,
        sisters: 35,
        visitors: 15,
        facebook: 5,
      ),
      operatorId: operator.id,
      supportOperatorId: support.id,
      actor: 'Recepción',
    );
    expect(corrected.id, first.id);
    expect(corrected.revision, 2);
    expect(
      corrected.counts,
      const AttendanceCounts(
        children: 20,
        teens: 15,
        brothers: 40,
        sisters: 35,
        visitors: 15,
        facebook: 5,
      ),
    );

    // Guardar el mismo total no crea revisión nueva.
    await attendance.saveCount(
      occurrenceId: occurrenceId,
      counts: const AttendanceCounts(
        children: 20,
        teens: 15,
        brothers: 40,
        sisters: 35,
        visitors: 15,
        facebook: 5,
      ),
      operatorId: operator.id,
      supportOperatorId: support.id,
      actor: 'Recepción',
    );

    final revisions = await attendance.revisionsFor(first.id);
    expect(revisions.length, 1);
    expect(revisions.single.revision.previousTotal, 120);
    expect(revisions.single.revision.newTotal, 130);

    final rows = await attendance.listRange(
      from: DateTime(2026, 12, 1),
      to: DateTime(2026, 12, 31),
    );
    expect(rows.length, 1);
    expect(rows.single.record.total, 130);
    expect(rows.single.recorder!.name, 'Ana');
    expect(rows.single.supporter!.name, 'Luis');
    expect(rows.single.service.name, 'Culto dominical');

    final counts = await attendance.countsBySyncStatus();
    expect(counts[SyncStatus.pending], 1);
  });

  test('rechaza totales negativos y cultos semanales sin días', () async {
    final operator = await operators.create(
      name: 'Ana',
      actor: 'Administración',
    );
    expect(
      () => services.create(
        name: 'Sin días',
        recurrence: Recurrence.weekly,
        weekdays: 0,
        startDate: DateTime(2026, 12, 1),
        serviceTime: '10:00',
        actor: 'Administración',
      ),
      throwsArgumentError,
    );

    await services.create(
      name: 'Culto',
      recurrence: Recurrence.none,
      weekdays: 0,
      startDate: DateTime(2026, 12, 27),
      serviceTime: '10:00',
      actor: 'Administración',
    );
    final day = await attendance.dayView(DateTime(2026, 12, 27));
    expect(
      () => attendance.saveCount(
        occurrenceId: day.single.occurrence.id,
        counts: const AttendanceCounts(children: -1),
        operatorId: operator.id,
        actor: 'Recepción',
      ),
      throwsArgumentError,
    );
  });

  test('desactivar un culto no borra su registro histórico', () async {
    final operator = await operators.create(
      name: 'Ana',
      actor: 'Administración',
    );
    final service = await services.create(
      name: 'Culto especial',
      recurrence: Recurrence.none,
      weekdays: 0,
      startDate: DateTime(2026, 12, 25),
      serviceTime: '19:00',
      actor: 'Administración',
    );
    final day = await attendance.dayView(DateTime(2026, 12, 25));
    await attendance.saveCount(
      occurrenceId: day.single.occurrence.id,
      counts: const AttendanceCounts(brothers: 80),
      operatorId: operator.id,
      actor: 'Recepción',
    );
    await services.setActive(
      id: service.id,
      active: false,
      actor: 'Administración',
    );

    final rows = await attendance.listRange(
      from: DateTime(2026, 12, 25),
      to: DateTime(2026, 12, 25),
    );
    expect(rows.single.record.total, 80);
    expect(rows.single.service.active, isFalse);
  });
}
