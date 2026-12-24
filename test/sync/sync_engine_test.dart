import 'package:app_iglesia/data/local/app_database.dart';
import 'package:app_iglesia/data/models/attendance_counts.dart';
import 'package:app_iglesia/data/models/church_service.dart';
import 'package:app_iglesia/data/models/outbox_operation.dart';
import 'package:app_iglesia/data/repositories/attendance_repository.dart';
import 'package:app_iglesia/data/repositories/conflicts_repository.dart';
import 'package:app_iglesia/data/repositories/operators_repository.dart';
import 'package:app_iglesia/data/repositories/outbox_repository.dart';
import 'package:app_iglesia/data/repositories/services_repository.dart';
import 'package:app_iglesia/data/repositories/settings_repository.dart';
import 'package:app_iglesia/domain/sync_status.dart';
import 'package:app_iglesia/sync/remote_gateway.dart';
import 'package:app_iglesia/sync/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class FakeGateway implements RemoteGateway {
  FakeGateway(this.handler);

  final Future<PushResult> Function(OutboxOperation op) handler;
  final List<OutboxOperation> pushed = [];

  @override
  Future<PushResult> push(OutboxOperation operation) {
    pushed.add(operation);
    return handler(operation);
  }
}

void main() {
  setUpAll(sqfliteFfiInit);

  late AppDatabase database;
  late OperatorsRepository operators;
  late ServicesRepository services;
  late AttendanceRepository attendance;
  late OutboxRepository outbox;
  late SettingsRepository settings;
  late ConflictsRepository conflicts;
  final fixedNow = DateTime(2026, 12, 21, 12);

  const deviceId = 'device-test';

  setUp(() async {
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    operators = OperatorsRepository(database, deviceId: deviceId);
    services = ServicesRepository(database, deviceId: deviceId);
    attendance = AttendanceRepository(database, deviceId: deviceId);
    outbox = OutboxRepository(database);
    settings = SettingsRepository(database);
    conflicts = ConflictsRepository(database, deviceId: deviceId);
    await settings.set(SettingsRepository.supabaseUrlKey, 'https://x.supabase.co');
    await settings.set(SettingsRepository.supabaseAnonKeyKey, 'anon-key');
  });

  tearDown(() async {
    await database.close();
  });

  Future<SyncEngine> engineWith(FakeGateway gateway) async {
    return SyncEngine(
      database: database,
      settings: settings,
      outbox: outbox,
      gatewayFactory: (url, key) => gateway,
      clock: () => fixedNow,
    );
  }

  Future<String> saveAttendance({
    AttendanceCounts counts = const AttendanceCounts(brothers: 100),
  }) async {
    final operator =
        await operators.create(name: 'Ana', actor: 'Administración');
    await services.create(
      name: 'Culto dominical',
      recurrence: Recurrence.weekly,
      weekdays: 64,
      startDate: DateTime(2026, 12, 1),
      serviceTime: '10:00',
      actor: 'Administración',
    );
    final day = await attendance.dayView(DateTime(2026, 12, 27));
    final record = await attendance.saveCount(
      occurrenceId: day.single.occurrence.id,
      counts: counts,
      operatorId: operator.id,
      actor: 'Recepción',
    );
    return record.id;
  }

  test('sin configuración no intenta sincronizar', () async {
    await settings.remove(SettingsRepository.supabaseUrlKey);
    final gateway = FakeGateway(
      (_) async => PushResult.applied(serverTime: fixedNow),
    );
    final engine = await engineWith(gateway);
    final summary = await engine.syncNow();
    expect(summary.skipped, isTrue);
    expect(gateway.pushed, isEmpty);
  });

  test('confirmación del servidor marca sincronizado y no reenvía', () async {
    final recordId = await saveAttendance();
    final gateway = FakeGateway(
      (_) async => PushResult.applied(serverTime: fixedNow),
    );
    final engine = await engineWith(gateway);

    final first = await engine.syncNow();
    expect(first.sent, greaterThan(0));
    expect(first.failed, 0);
    expect(first.conflicts, 0);
    expect(await outbox.pendingCount(), 0);

    final rows = await attendance.listRange(
      from: DateTime(2026, 12, 27),
      to: DateTime(2026, 12, 27),
    );
    final record = rows.single.record;
    expect(record.id, recordId);
    expect(record.syncStatus, SyncStatus.synced);
    expect(record.serverUpdatedAt, fixedNow);

    final pushedBefore = gateway.pushed.length;
    final second = await engine.syncNow();
    expect(second.sent, 0);
    expect(gateway.pushed.length, pushedBefore);
  });

  test('error de red conserva local, marca error y reintenta', () async {
    final recordId = await saveAttendance();
    var fail = true;
    final gateway = FakeGateway((op) async {
      if (fail) return const PushResult.retryable(message: 'Sin internet');
      return PushResult.applied(serverTime: fixedNow);
    });
    final engine = await engineWith(gateway);

    final first = await engine.syncNow();
    expect(first.failed, greaterThan(0));
    expect(first.sent, 0);
    final rows = await attendance.listRange(
      from: DateTime(2026, 12, 27),
      to: DateTime(2026, 12, 27),
    );
    expect(rows.single.record.id, recordId);
    expect(rows.single.record.total, 100);
    expect(rows.single.record.syncStatus, SyncStatus.error);
    expect(rows.single.record.lastError, 'Sin internet');
    expect(await outbox.pendingCount(), greaterThan(0));

    fail = false;
    final second = await engine.syncNow();
    expect(second.failed, 0);
    expect(second.sent, greaterThan(0));
    final after = await attendance.listRange(
      from: DateTime(2026, 12, 27),
      to: DateTime(2026, 12, 27),
    );
    expect(after.single.record.syncStatus, SyncStatus.synced);
  });

  test('conflicto conserva ambas versiones y permite resolver', () async {
    final id = await saveAttendance();
    final gateway = FakeGateway((op) async {
      if (op.entity == 'attendance_records') {
        return const PushResult.conflict(
          remote: {
            'id': 'x',
            'total': 90,
            'revision': 2,
            'recorded_by': 'op-remote',
          },
          message: 'Otra versión fue editada en otro dispositivo.',
        );
      }
      return PushResult.applied(serverTime: fixedNow);
    });
    final engine = await engineWith(gateway);

    final summary = await engine.syncNow();
    expect(summary.conflicts, 1);

    final rows = await attendance.listRange(
      from: DateTime(2026, 12, 27),
      to: DateTime(2026, 12, 27),
    );
    expect(rows.single.record.id, id);
    expect(rows.single.record.total, 100);
    expect(rows.single.record.syncStatus, SyncStatus.conflict);

    final open = await conflicts.listOpen();
    expect(open.length, 1);
    expect(open.single.remote['total'], 90);
    final localRecord = open.single.local['record'] as Map<String, Object?>;
    expect(localRecord['total'], 100);
  });

  test('resolver conservando el dispositivo reenvía con revisión mayor', () async {
    await saveAttendance();
    var conflictOnce = true;
    final gateway = FakeGateway((op) async {
      if (op.entity == 'attendance_records' && conflictOnce) {
        conflictOnce = false;
        return const PushResult.conflict(
          remote: {'id': 'x', 'total': 90, 'revision': 2},
          message: 'Conflicto',
        );
      }
      return PushResult.applied(serverTime: fixedNow);
    });
    final engine = await engineWith(gateway);
    await engine.syncNow();

    final open = await conflicts.listOpen();
    await conflicts.resolveKeepLocal(open.single, now: fixedNow);
    expect(await conflicts.listOpen(), isEmpty);

    final summary = await engine.syncNow();
    expect(summary.sent, greaterThan(0));
    final rows = await attendance.listRange(
      from: DateTime(2026, 12, 27),
      to: DateTime(2026, 12, 27),
    );
    expect(rows.single.record.total, 100);
    expect(rows.single.record.revision, greaterThan(2));
    expect(rows.single.record.syncStatus, SyncStatus.synced);
  });

  test('resolver conservando el servidor adopta la versión remota', () async {
    await saveAttendance();
    final gateway = FakeGateway((op) async {
      if (op.entity == 'attendance_records') {
        return const PushResult.conflict(
          remote: {
            'id': 'x',
            'total': 90,
            'revision': 2,
            'server_updated_at': '2026-12-21T12:30:00.000',
          },
          message: 'Conflicto',
        );
      }
      return PushResult.applied(serverTime: fixedNow);
    });
    final engine = await engineWith(gateway);
    await engine.syncNow();

    final open = await conflicts.listOpen();
    await conflicts.resolveKeepRemote(open.single, now: fixedNow);
    final rows = await attendance.listRange(
      from: DateTime(2026, 12, 27),
      to: DateTime(2026, 12, 27),
    );
    expect(rows.single.record.total, 90);
    expect(rows.single.record.revision, 2);
    expect(rows.single.record.syncStatus, SyncStatus.synced);
  });

  test('una edición local durante el envío no se marca como sincronizada', () async {
    final recordId = await saveAttendance();
    final operator = (await operators.listActive()).single;
    final gateway = FakeGateway((op) async {
      if (op.entity == 'attendance_records') {
        // Mientras se envía la revisión 1, recepción corrige a 105 (revisión 2).
        final rows = await attendance.listRange(
          from: DateTime(2026, 12, 27),
          to: DateTime(2026, 12, 27),
        );
        await attendance.saveCount(
          occurrenceId: rows.single.occurrence.id,
          counts: const AttendanceCounts(brothers: 105),
          operatorId: operator.id,
          actor: 'Recepción',
        );
      }
      return PushResult.applied(serverTime: fixedNow);
    });
    final engine = await engineWith(gateway);
    await engine.syncNow();

    final rows = await attendance.listRange(
      from: DateTime(2026, 12, 27),
      to: DateTime(2026, 12, 27),
    );
    expect(rows.single.record.id, recordId);
    expect(rows.single.record.total, 105);
    expect(rows.single.record.revision, 2);
    // La revisión 2 aún no se ha enviado.
    expect(rows.single.record.syncStatus, SyncStatus.pending);
    expect(await outbox.pendingCount(), greaterThan(0));
  });
}
