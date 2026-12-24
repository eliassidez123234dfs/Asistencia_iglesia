# Fix: Reception counter only accepts one raw total instead of per-category counts

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: none (requested directly by the owner; no design-rule article)
- **Needs new dependency**: none

## Why

Reception currently types a single total by hand, so the church cannot tell
children, teens, brothers, sisters, visitors, or online attendees apart, and
small tap errors are easy. The counter should use big, well-placed `-`/`+`
buttons, separate the categories per service (presential and optional virtual),
and show the live sum as the final total. This plan runs first; the counter
fixes in `never-show-null.md`, `format-numbers-for-humans.md`,
`dismiss-keyboard-on-scroll.md`, and `text-scale-factor.md` build on top of it.

Facebook and YouTube are always optional: both virtual counters are always
available in their own "Conteo virtual (opcional)" section, start at 0 when not
used, and no extra per-service toggle is stored. The total is always the sum of
the seven categories: children + teens + brothers + sisters + visitors +
facebook + youtube.

## Where

Current single-total model:

```dart
// lib/data/models/attendance_record.dart:4 — current
/// Conteo total de asistentes para una ocurrencia.
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.occurrenceId,
    required this.total,
    required this.recordedAt,
    required this.clientUpdatedAt,
    required this.revision,
    required this.syncStatus,
    this.recordedBy,
    this.serverUpdatedAt,
    this.lastError,
  });
```

```dart
// lib/data/local/app_database.dart:14 — current
  static const int schemaVersion = 1;
```

```dart
// lib/data/local/app_database.dart:92 — current
    await db.execute('''
      CREATE TABLE attendance_records (
        id TEXT PRIMARY KEY,
        occurrence_id TEXT NOT NULL UNIQUE REFERENCES occurrences(id),
        total INTEGER NOT NULL CHECK (total >= 0),
        recorded_by TEXT,
        recorded_at TEXT NOT NULL,
        client_updated_at TEXT NOT NULL,
        server_updated_at TEXT,
        revision INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        last_error TEXT
      )
    ''');
```

```dart
// lib/data/local/app_database.dart:154 — current
  static Future<void> _upgrade(Database db, int oldVersion, int newVersion) async {
    // Las migraciones futuras se agregan aquí preservando datos (RNF-02).
  }
```

Current save API and callers:

```dart
// lib/data/repositories/attendance_repository.dart:75 — current
  /// Registra o corrige el total. Devuelve el registro resultante.
  Future<AttendanceRecord> saveCount({
    required String occurrenceId,
    required int total,
    required String operatorId,
    required String actor,
    DateTime? now,
  }) async {
    if (total < 0) throw ArgumentError('El total no puede ser negativo');
```

```dart
// lib/ui/screens/register_attendance_screen.dart:23 — current
class _RegisterAttendanceScreenState extends State<RegisterAttendanceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _totalController = TextEditingController();
  late AttendanceRecord? _record;
```

```dart
// lib/ui/screens/register_attendance_screen.dart:272 — current
                      TextFormField(
                        controller: _totalController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                          labelText: 'Total de asistentes',
                          prefixIcon: Icon(Icons.groups_outlined),
                        ),
```

```dart
// lib/data/repositories/conflicts_repository.dart:145 — current
          if (record['total'] != null) values['total'] = record['total'];
          if (record.containsKey('recorded_by')) {
            values['recorded_by'] = record['recorded_by'];
          }
```

```sql
-- supabase/migrations/0001_init.sql:38 — current
create table if not exists public.attendance_records (
  id uuid primary key,
  occurrence_id uuid not null unique references public.occurrences(id),
  total integer not null check (total >= 0),
  recorded_by uuid references public.operators(id),
  recorded_at timestamptz not null,
  client_updated_at timestamptz not null,
  server_updated_at timestamptz not null default now(),
  revision integer not null default 1
);
```

```sql
-- supabase/migrations/0002_sync_rpc.sql:207 — current (attendance insert)
      insert into public.attendance_records (
        id, occurrence_id, total, recorded_by, recorded_at,
        client_updated_at, server_updated_at, revision
      ) values (
        (p_payload->'record'->>'id')::uuid,
        (p_payload->'record'->>'occurrence_id')::uuid,
        (p_payload->'record'->>'total')::int,
        nullif(p_payload->'record'->>'recorded_by', '')::uuid,
        coalesce((p_payload->'record'->>'recorded_at')::timestamptz, v_now),
        coalesce((p_payload->'record'->>'client_updated_at')::timestamptz, v_now),
        v_now,
        coalesce((p_payload->'record'->>'revision')::int, 1)
      )
      on conflict (occurrence_id) do update set
        total = excluded.total,
        recorded_by = excluded.recorded_by,
        recorded_at = excluded.recorded_at,
        client_updated_at = excluded.client_updated_at,
        server_updated_at = v_now,
        revision = excluded.revision;
```

Tests that call the old `total:` API:

```dart
// test/data/repositories_test.dart:104 — current (and :114, :124, :176, :200)
    final first = await attendance.saveCount(
      occurrenceId: occurrenceId,
      total: 120,
      operatorId: operator.id,
      actor: 'Recepción',
    );
```

```dart
// test/sync/sync_engine_test.dart:72 — current (and callers at :166, :202, :233, :263, and saveCount at :272)
  Future<String> saveAttendance({int total = 100}) async {
```

## The fix

### 1. Shared value object for the seven counters

```dart
// lib/data/models/attendance_counts.dart — new file
/// Desglose de asistentes de una ocurrencia (RF-05, RF-06).
class AttendanceCounts {
  const AttendanceCounts({
    this.children = 0,
    this.teens = 0,
    this.brothers = 0,
    this.sisters = 0,
    this.visitors = 0,
    this.facebook = 0,
    this.youtube = 0,
  });

  static const AttendanceCounts zero = AttendanceCounts();

  static const List<String> columns = [
    'children',
    'teens',
    'brothers',
    'sisters',
    'visitors',
    'facebook',
    'youtube',
  ];

  final int children;
  final int teens;
  final int brothers;
  final int sisters;
  final int visitors;
  final int facebook;
  final int youtube;

  int get total =>
      children +
      teens +
      brothers +
      sisters +
      visitors +
      facebook +
      youtube;

  List<int> get values => [
        children,
        teens,
        brothers,
        sisters,
        visitors,
        facebook,
        youtube,
      ];

  bool get hasNegative => values.any((value) => value < 0);

  AttendanceCounts copyWith({
    int? children,
    int? teens,
    int? brothers,
    int? sisters,
    int? visitors,
    int? facebook,
    int? youtube,
  }) {
    return AttendanceCounts(
      children: children ?? this.children,
      teens: teens ?? this.teens,
      brothers: brothers ?? this.brothers,
      sisters: sisters ?? this.sisters,
      visitors: visitors ?? this.visitors,
      facebook: facebook ?? this.facebook,
      youtube: youtube ?? this.youtube,
    );
  }

  static AttendanceCounts? fromColumns(Map<String, Object?> map) {
    if (columns.every((column) => map[column] == null)) return null;
    return AttendanceCounts(
      children: (map['children'] as int?) ?? 0,
      teens: (map['teens'] as int?) ?? 0,
      brothers: (map['brothers'] as int?) ?? 0,
      sisters: (map['sisters'] as int?) ?? 0,
      visitors: (map['visitors'] as int?) ?? 0,
      facebook: (map['facebook'] as int?) ?? 0,
      youtube: (map['youtube'] as int?) ?? 0,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AttendanceCounts &&
        other.children == children &&
        other.teens == teens &&
        other.brothers == brothers &&
        other.sisters == sisters &&
        other.visitors == visitors &&
        other.facebook == facebook &&
        other.youtube == youtube;
  }

  @override
  int get hashCode => Object.hash(
        children,
        teens,
        brothers,
        sisters,
        visitors,
        facebook,
        youtube,
      );
}
```

### 2. AttendanceRecord carries the optional breakdown

```dart
// target — lib/data/models/attendance_record.dart
import '../../core/dates.dart';
import '../../domain/sync_status.dart';
import 'attendance_counts.dart';

/// Conteo total de asistentes para una ocurrencia.
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.occurrenceId,
    required this.total,
    required this.recordedAt,
    required this.clientUpdatedAt,
    required this.revision,
    required this.syncStatus,
    this.counts,
    this.recordedBy,
    this.serverUpdatedAt,
    this.lastError,
  });

  final String id;
  final String occurrenceId;
  final int total;
  final AttendanceCounts? counts;
  final String? recordedBy;
  final DateTime recordedAt;
  final DateTime clientUpdatedAt;
  final DateTime? serverUpdatedAt;
  final int revision;
  final SyncStatus syncStatus;
  final String? lastError;

  AttendanceRecord copyWith({
    int? total,
    AttendanceCounts? counts,
    bool clearCounts = false,
    String? recordedBy,
    DateTime? recordedAt,
    DateTime? clientUpdatedAt,
    DateTime? serverUpdatedAt,
    int? revision,
    SyncStatus? syncStatus,
    String? lastError,
  }) {
    return AttendanceRecord(
      id: id,
      occurrenceId: occurrenceId,
      total: total ?? this.total,
      counts: clearCounts ? null : counts ?? this.counts,
      recordedBy: recordedBy ?? this.recordedBy,
      recordedAt: recordedAt ?? this.recordedAt,
      clientUpdatedAt: clientUpdatedAt ?? this.clientUpdatedAt,
      serverUpdatedAt: serverUpdatedAt ?? this.serverUpdatedAt,
      revision: revision ?? this.revision,
      syncStatus: syncStatus ?? this.syncStatus,
      lastError: lastError ?? this.lastError,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'occurrence_id': occurrenceId,
        'total': total,
        'children': counts?.children,
        'teens': counts?.teens,
        'brothers': counts?.brothers,
        'sisters': counts?.sisters,
        'visitors': counts?.visitors,
        'facebook': counts?.facebook,
        'youtube': counts?.youtube,
        'recorded_by': recordedBy,
        'recorded_at': isoDateTime(recordedAt),
        'client_updated_at': isoDateTime(clientUpdatedAt),
        'server_updated_at':
            serverUpdatedAt == null ? null : isoDateTime(serverUpdatedAt!),
        'revision': revision,
        'sync_status': syncStatus.code,
        'last_error': lastError,
      };

  factory AttendanceRecord.fromMap(Map<String, Object?> map) =>
      AttendanceRecord(
        id: map['id']! as String,
        occurrenceId: map['occurrence_id']! as String,
        total: map['total']! as int,
        counts: AttendanceCounts.fromColumns(map),
        recordedBy: map['recorded_by'] as String?,
        recordedAt: parseIsoDateTime(map['recorded_at']! as String),
        clientUpdatedAt: parseIsoDateTime(map['client_updated_at']! as String),
        serverUpdatedAt: map['server_updated_at'] == null
            ? null
            : parseIsoDateTime(map['server_updated_at']! as String),
        revision: map['revision'] as int? ?? 1,
        syncStatus: SyncStatus.fromCode(map['sync_status'] as String?),
        lastError: map['last_error'] as String?,
      );
}
```

### 3. SQLite schema version 2 and migration preserving old rows

New databases create the seven nullable columns; old databases get them through
`ALTER TABLE` with `NULL` values, so legacy rows keep their `total` and are
recognized as "without breakdown" (`counts == null`).

```dart
// target — lib/data/local/app_database.dart (schemaVersion and table)
  static const int schemaVersion = 2;
```

```sql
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
        recorded_at TEXT NOT NULL,
        client_updated_at TEXT NOT NULL,
        server_updated_at TEXT,
        revision INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'pending',
        last_error TEXT
      )
```

```dart
// target — lib/data/local/app_database.dart (_upgrade)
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
  }
```

### 4. Repository saves the breakdown and derives `total` as its sum

```dart
// target — lib/data/repositories/attendance_repository.dart (imports + material)
import '../models/attendance_counts.dart';
```

```dart
  /// Registra o corrige el desglose. Devuelve el registro resultante.
  Future<AttendanceRecord> saveCount({
    required String occurrenceId,
    required AttendanceCounts counts,
    required String operatorId,
    required String actor,
    DateTime? now,
  }) async {
    if (counts.hasNegative) {
      throw ArgumentError('Los conteos no pueden ser negativos');
    }
    final total = counts.total;
    final timestamp = now ?? DateTime.now();
    final db = await _database.database;
    return db.transaction((txn) async {
      final occurrence = await _occurrence(txn, occurrenceId);
      final service = await _service(txn, occurrence.serviceId);
      final operator = await _operator(txn, operatorId);
      if (!operator.active) {
        throw StateError('El hermano seleccionado está inactivo');
      }
      final existing = await _recordForOccurrence(txn, occurrenceId);
      late AttendanceRecord record;
      final revisions = <Map<String, Object?>>[];

      if (existing == null) {
        record = AttendanceRecord(
          id: newId(),
          occurrenceId: occurrenceId,
          total: total,
          counts: counts,
          recordedBy: operatorId,
          recordedAt: timestamp,
          clientUpdatedAt: timestamp,
          revision: 1,
          syncStatus: SyncStatus.pending,
        );
        await txn.insert('attendance_records', record.toMap());
      } else {
        if (existing.total == total && existing.counts == counts) {
          return existing;
        }
        final revision = AttendanceRevision(
          id: newId(),
          recordId: existing.id,
          previousTotal: existing.total,
          newTotal: total,
          changedBy: operatorId,
          changedAt: timestamp,
        );
        await txn.insert('attendance_revisions', revision.toMap());
        revisions.add(revision.toMap());
        record = existing.copyWith(
          total: total,
          counts: counts,
          recordedBy: operatorId,
          clientUpdatedAt: timestamp,
          revision: existing.revision + 1,
          syncStatus: SyncStatus.pending,
          lastError: null,
        );
        await txn.update(
          'attendance_records',
          record.toMap(),
          where: 'id = ?',
          whereArgs: [record.id],
        );
      }

      await OutboxWriter.enqueue(
        txn,
        deviceId: deviceId,
        entity: 'attendance_records',
        entityId: record.id,
        operation: 'upsert',
        payload: {
          'record': record.toMap(),
          'occurrence': occurrence.toMap(),
          'service': service.toMap(),
          'operator': operator.toMap(),
          'revisions': revisions,
          'actor': actor,
        },
        now: timestamp,
      );
      return record;
    });
  }
```

### 5. Conflict resolution copies the breakdown from the server and can clear it

`copyWith` alone cannot set the breakdown back to `null`; the explicit
`clearCounts` flag handles that. When the remote version has no breakdown
(legacy server row), conflict resolution explicitly clears all seven local
columns by writing `null` instead of keeping stale local counts.

```dart
// target — lib/data/repositories/conflicts_repository.dart (inside resolveKeepRemote, attendance case)
          if (record['total'] != null) values['total'] = record['total'];
          final remoteCounts = AttendanceCounts.fromColumns(record);
          if (remoteCounts == null) {
            for (final column in AttendanceCounts.columns) {
              values[column] = null;
            }
          } else {
            values['children'] = remoteCounts.children;
            values['teens'] = remoteCounts.teens;
            values['brothers'] = remoteCounts.brothers;
            values['sisters'] = remoteCounts.sisters;
            values['visitors'] = remoteCounts.visitors;
            values['facebook'] = remoteCounts.facebook;
            values['youtube'] = remoteCounts.youtube;
          }
          if (record.containsKey('recorded_by')) {
            values['recorded_by'] = record['recorded_by'];
          }
```

Add `import '../models/attendance_counts.dart';` to
`lib/data/repositories/conflicts_repository.dart`.

### 6. Supabase migration with the new columns and RPC

```sql
-- supabase/migrations/0003_attendance_breakdown.sql — new file
-- Desglose de asistencia por categorías (RF-05, RF-06, RF-09).
-- Columnas opcionales para no romper registros antiguos que solo tienen total.

alter table public.attendance_records
  add column if not exists children integer check (children is null or children >= 0),
  add column if not exists teens integer check (teens is null or teens >= 0),
  add column if not exists brothers integer check (brothers is null or brothers >= 0),
  add column if not exists sisters integer check (sisters is null or sisters >= 0),
  add column if not exists visitors integer check (visitors is null or visitors >= 0),
  add column if not exists facebook integer check (facebook is null or facebook >= 0),
  add column if not exists youtube integer check (youtube is null or youtube >= 0);

create or replace function public.apply_sync_operation(
  p_op_id uuid,
  p_device_id uuid,
  p_entity text,
  p_entity_id uuid,
  p_operation text,
  p_payload jsonb
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_existing public.sync_operations%rowtype;
  v_remote jsonb;
  v_status text := 'applied';
  v_base_revision int;
  v_server_revision int;
  v_now timestamptz := now();
begin
  select * into v_existing from public.sync_operations where id = p_op_id;
  if found then
    return jsonb_build_object('status', 'duplicate', 'server_time', v_now);
  end if;

  if p_operation <> 'upsert' then
    return jsonb_build_object(
      'status', 'error',
      'message', 'Operación no soportada',
      'server_time', v_now
    );
  end if;

  begin
    if p_entity in ('operators', 'services') then
      select to_jsonb(t) into v_remote from public.services t where t.id = p_entity_id;
      if p_entity = 'operators' then
        select to_jsonb(t) into v_remote from public.operators t where t.id = p_entity_id;
      end if;
      if v_remote is not null then
        v_server_revision := (v_remote->>'revision')::int;
        v_base_revision := coalesce((p_payload->>'revision')::int, 1) - 1;
        if v_server_revision > v_base_revision
           and v_remote - 'updated_at' - 'revision' <> p_payload - 'updated_at' - 'revision' then
          return jsonb_build_object(
            'status', 'conflict',
            'remote', v_remote,
            'message', 'El registro fue modificado en otro dispositivo.',
            'server_time', v_now
          );
        end if;
      end if;
      if p_entity = 'services' then
        insert into public.services (
          id, name, recurrence, weekdays, start_date, end_date, service_time,
          leader, active, created_at, updated_at, revision
        ) values (
          p_entity_id,
          p_payload->>'name',
          p_payload->>'recurrence',
          coalesce((p_payload->>'weekdays')::int, 0),
          (p_payload->>'start_date')::date,
          nullif(p_payload->>'end_date', '')::date,
          p_payload->>'service_time',
          nullif(p_payload->>'leader', ''),
          coalesce((p_payload->>'active')::int, 1) = 1,
          coalesce((p_payload->>'created_at')::timestamptz, v_now),
          coalesce((p_payload->>'updated_at')::timestamptz, v_now),
          coalesce((p_payload->>'revision')::int, 1)
        )
        on conflict (id) do update set
          name = excluded.name,
          recurrence = excluded.recurrence,
          weekdays = excluded.weekdays,
          start_date = excluded.start_date,
          end_date = excluded.end_date,
          service_time = excluded.service_time,
          leader = excluded.leader,
          active = excluded.active,
          updated_at = excluded.updated_at,
          revision = excluded.revision;
      else
        insert into public.operators (
          id, name, active, created_at, updated_at, revision
        ) values (
          p_entity_id,
          p_payload->>'name',
          coalesce((p_payload->>'active')::int, 1) = 1,
          coalesce((p_payload->>'created_at')::timestamptz, v_now),
          coalesce((p_payload->>'updated_at')::timestamptz, v_now),
          coalesce((p_payload->>'revision')::int, 1)
        )
        on conflict (id) do update set
          name = excluded.name,
          active = excluded.active,
          updated_at = excluded.updated_at,
          revision = excluded.revision;
      end if;

    elsif p_entity = 'attendance_records' then
      if p_payload ? 'service' then
        insert into public.services (
          id, name, recurrence, weekdays, start_date, end_date, service_time,
          leader, active, created_at, updated_at, revision
        ) values (
          (p_payload->'service'->>'id')::uuid,
          p_payload->'service'->>'name',
          p_payload->'service'->>'recurrence',
          coalesce((p_payload->'service'->>'weekdays')::int, 0),
          (p_payload->'service'->>'start_date')::date,
          nullif(p_payload->'service'->>'end_date', '')::date,
          p_payload->'service'->>'service_time',
          nullif(p_payload->'service'->>'leader', ''),
          coalesce((p_payload->'service'->>'active')::int, 1) = 1,
          coalesce((p_payload->'service'->>'created_at')::timestamptz, v_now),
          coalesce((p_payload->'service'->>'updated_at')::timestamptz, v_now),
          coalesce((p_payload->'service'->>'revision')::int, 1)
        )
        on conflict (id) do nothing;
      end if;
      if p_payload ? 'operator' then
        insert into public.operators (
          id, name, active, created_at, updated_at, revision
        ) values (
          (p_payload->'operator'->>'id')::uuid,
          p_payload->'operator'->>'name',
          coalesce((p_payload->'operator'->>'active')::int, 1) = 1,
          coalesce((p_payload->'operator'->>'created_at')::timestamptz, v_now),
          coalesce((p_payload->'operator'->>'updated_at')::timestamptz, v_now),
          coalesce((p_payload->'operator'->>'revision')::int, 1)
        )
        on conflict (id) do nothing;
      end if;
      if p_payload ? 'occurrence' then
        insert into public.occurrences (
          id, service_id, scheduled_date, scheduled_time, created_at
        ) values (
          (p_payload->'occurrence'->>'id')::uuid,
          (p_payload->'occurrence'->>'service_id')::uuid,
          (p_payload->'occurrence'->>'scheduled_date')::date,
          p_payload->'occurrence'->>'scheduled_time',
          coalesce((p_payload->'occurrence'->>'created_at')::timestamptz, v_now)
        )
        on conflict (id) do nothing;
      end if;

      select to_jsonb(t) into v_remote
      from public.attendance_records t
      where t.id = (p_payload->'record'->>'id')::uuid;
      if v_remote is not null then
        v_server_revision := (v_remote->>'revision')::int;
        v_base_revision := coalesce((p_payload->'record'->>'revision')::int, 1) - 1;
        if v_server_revision > v_base_revision then
          return jsonb_build_object(
            'status', 'conflict',
            'remote', v_remote,
            'message', 'La asistencia fue modificada en otro dispositivo.',
            'server_time', v_now
          );
        end if;
      end if;

      insert into public.attendance_records (
        id, occurrence_id, total, children, teens, brothers, sisters,
        visitors, facebook, youtube, recorded_by, recorded_at,
        client_updated_at, server_updated_at, revision
      ) values (
        (p_payload->'record'->>'id')::uuid,
        (p_payload->'record'->>'occurrence_id')::uuid,
        (p_payload->'record'->>'total')::int,
        nullif(p_payload->'record'->>'children', '')::int,
        nullif(p_payload->'record'->>'teens', '')::int,
        nullif(p_payload->'record'->>'brothers', '')::int,
        nullif(p_payload->'record'->>'sisters', '')::int,
        nullif(p_payload->'record'->>'visitors', '')::int,
        nullif(p_payload->'record'->>'facebook', '')::int,
        nullif(p_payload->'record'->>'youtube', '')::int,
        nullif(p_payload->'record'->>'recorded_by', '')::uuid,
        coalesce((p_payload->'record'->>'recorded_at')::timestamptz, v_now),
        coalesce((p_payload->'record'->>'client_updated_at')::timestamptz, v_now),
        v_now,
        coalesce((p_payload->'record'->>'revision')::int, 1)
      )
      on conflict (occurrence_id) do update set
        total = excluded.total,
        children = excluded.children,
        teens = excluded.teens,
        brothers = excluded.brothers,
        sisters = excluded.sisters,
        visitors = excluded.visitors,
        facebook = excluded.facebook,
        youtube = excluded.youtube,
        recorded_by = excluded.recorded_by,
        recorded_at = excluded.recorded_at,
        client_updated_at = excluded.client_updated_at,
        server_updated_at = v_now,
        revision = excluded.revision;

      if p_payload ? 'revisions' then
        insert into public.attendance_revisions (
          id, record_id, previous_total, new_total, changed_by, changed_at
        )
        select
          (r->>'id')::uuid,
          (r->>'record_id')::uuid,
          (r->>'previous_total')::int,
          (r->>'new_total')::int,
          nullif(r->>'changed_by', '')::uuid,
          coalesce((r->>'changed_at')::timestamptz, v_now)
        from jsonb_array_elements(p_payload->'revisions') as r
        on conflict (id) do nothing;
      end if;

    elsif p_entity = 'audit_events' then
      insert into public.audit_events (
        id, actor, entity, entity_id, action, before_data, after_data, created_at
      ) values (
        p_entity_id,
        p_payload->>'actor',
        p_payload->>'entity',
        nullif(p_payload->>'entity_id', '')::uuid,
        p_payload->>'action',
        nullif(p_payload->>'before_json', '')::jsonb,
        nullif(p_payload->>'after_json', '')::jsonb,
        coalesce((p_payload->>'created_at')::timestamptz, v_now)
      )
      on conflict (id) do nothing;
    else
      return jsonb_build_object(
        'status', 'error',
        'message', 'Entidad desconocida',
        'server_time', v_now
      );
    end if;

    insert into public.sync_operations (id, device_id, entity, entity_id)
    values (p_op_id, p_device_id, p_entity, p_entity_id);
  exception when others then
    return jsonb_build_object(
      'status', 'error',
      'message', sqlerrm,
      'server_time', v_now
    );
  end;

  return jsonb_build_object('status', v_status, 'server_time', v_now);
end;
$$;

revoke all on function public.apply_sync_operation(uuid, uuid, text, uuid, text, jsonb) from public;
```

### 7. Big `-` / `+` counter row widget

```dart
// lib/ui/widgets/counter_stepper.dart — new file
import 'package:material_ui/material_ui.dart';

/// Fila de conteo con etiqueta, valor y botones grandes de restar/sumar.
class CounterStepper extends StatelessWidget {
  const CounterStepper({
    super.key,
    required this.label,
    required this.value,
    required this.onIncrement,
    this.onDecrement,
  });

  final String label;
  final int value;
  final VoidCallback onIncrement;
  final VoidCallback? onDecrement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            onPressed: onDecrement,
            tooltip: 'Restar $label',
            icon: const Icon(Icons.remove, size: 28),
            style: IconButton.styleFrom(
              minimumSize: const Size(56, 56),
            ),
          ),
          SizedBox(
            width: 52,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton.filledTonal(
            onPressed: onIncrement,
            tooltip: 'Sumar $label',
            icon: const Icon(Icons.add, size: 28),
            style: IconButton.styleFrom(
              minimumSize: const Size(56, 56),
            ),
          ),
        ],
      ),
    );
  }
}
```

### 8. New register screen layout

The outer `SafeArea` / `SingleChildScrollView` / `Form` structure stays the
same as today so the other plans still apply cleanly. The total text field and
`_totalController` are removed. Seven `CounterStepper` rows are grouped in
"Conteo presencial" and "Conteo virtual (opcional)", and the live sum appears
last in "Suma total". Legacy records (`counts == null`) start at 0 and show a
notice so the operator can enter the new breakdown.

```dart
// target — lib/ui/screens/register_attendance_screen.dart (full replacement)
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/dates.dart';
import '../../data/models/attendance_counts.dart';
import '../../data/models/attendance_record.dart';
import '../../data/models/operator.dart';
import '../../domain/attendance_views.dart';
import '../../state/app_state.dart';
import '../widgets/counter_stepper.dart';
import '../widgets/sync_status_chip.dart';

/// RF-05 y RF-06: seleccionar registrador y contar asistentes por categoría.
class RegisterAttendanceScreen extends StatefulWidget {
  const RegisterAttendanceScreen({super.key, required this.item});

  final DayOccurrence item;

  @override
  State<RegisterAttendanceScreen> createState() =>
      _RegisterAttendanceScreenState();
}

class _RegisterAttendanceScreenState extends State<RegisterAttendanceScreen> {
  final _formKey = GlobalKey<FormState>();
  late AttendanceRecord? _record;
  late AttendanceCounts _counts;
  List<Operator> _operators = const [];
  List<RevisionView> _revisions = const [];
  String? _selectedOperatorId;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _record = widget.item.record;
    _counts = _record?.counts ?? AttendanceCounts.zero;
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final operators = await state.operators.listActive();
    final revisions = _record == null
        ? <RevisionView>[]
        : await state.attendance.revisionsFor(_record!.id);
    if (!mounted) return;
    setState(() {
      _operators = operators;
      _revisions = revisions;
      _loading = false;
      final currentRecorder = _record?.recordedBy;
      if (currentRecorder != null &&
          operators.any((o) => o.id == currentRecorder)) {
        _selectedOperatorId = currentRecorder;
      } else if (operators.length == 1) {
        _selectedOperatorId = operators.single.id;
      }
    });
  }

  void _setCounts(AttendanceCounts counts) {
    setState(() => _counts = counts);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final operatorId = _selectedOperatorId;
    if (operatorId == null) {
      setState(() => _error = 'Seleccione quién está registrando.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final state = context.read<AppState>();
    try {
      final operator = _operators.firstWhere((o) => o.id == operatorId);
      final saved = await state.attendance.saveCount(
        occurrenceId: widget.item.occurrence.id,
        counts: _counts,
        operatorId: operatorId,
        actor: operator.name,
      );
      if (!mounted) return;
      final revisions = await state.attendance.revisionsFor(saved.id);
      if (!mounted) return;
      setState(() {
        _record = saved;
        _counts = saved.counts ?? _counts;
        _revisions = revisions;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Guardado en el dispositivo. Pendiente de sincronizar.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'No se pudo guardar. Intente de nuevo.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.item.service;
    final occurrence = widget.item.occurrence;
    final record = _record;
    final leader = service.leader;
    final theme = Theme.of(context);
    final legacyTotal =
        record != null && record.counts == null && record.total > 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Registrar asistencia')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                service.name,
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${formatLongDateEs(occurrence.scheduledDate)} · ${occurrence.scheduledTime}',
                              ),
                              const SizedBox(height: 4),
                              Text(
                                (leader == null || leader.isEmpty)
                                    ? 'Responsable del culto: sin asignar'
                                    : 'Responsable del culto: $leader',
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (record != null) ...[
                        const SizedBox(height: 12),
                        Card(
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Text(
                                      'Total registrado: ',
                                      style: TextStyle(fontSize: 16),
                                    ),
                                    Text(
                                      '${record.total}',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                SyncStatusChip(status: record.syncStatus),
                                if (record.lastError != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    record.lastError!,
                                    style: TextStyle(
                                      color: theme.colorScheme.error,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                                if (legacyTotal) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    'Registro anterior al desglose por categorías: '
                                    'solo guardó el total. Registre los conteos; '
                                    'el nuevo total será su suma.',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        if (_revisions.isNotEmpty)
                          ExpansionTile(
                            title: Text(
                              'Correcciones anteriores (${_revisions.length})',
                            ),
                            children: [
                              for (final view in _revisions)
                                ListTile(
                                  dense: true,
                                  leading: const Icon(Icons.history),
                                  title: Text(
                                    '${view.revision.previousTotal} → ${view.revision.newTotal}',
                                  ),
                                  subtitle: Text(
                                    '${formatDateTimeEs(view.revision.changedAt)}'
                                    '${view.changedBy == null ? '' : ' · ${view.changedBy!.name}'}',
                                  ),
                                ),
                            ],
                          ),
                      ],
                      const SizedBox(height: 16),
                      Text(
                        record == null
                            ? '¿Quién está registrando?'
                            : '¿Quién hace la corrección?',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      if (_operators.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.orange.withValues(alpha: 0.6),
                            ),
                          ),
                          child: const Text(
                            'No hay hermanos activos en recepción. '
                            'Administración debe agregarlos para poder registrar.',
                          ),
                        )
                      else
                        DropdownButtonFormField<String>(
                          initialValue: _selectedOperatorId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Hermano que registra',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          items: [
                            for (final person in _operators)
                              DropdownMenuItem(
                                value: person.id,
                                child: Text(person.name),
                              ),
                          ],
                          onChanged: (value) {
                            setState(() => _selectedOperatorId = value);
                          },
                          validator: (value) =>
                              value == null ? 'Seleccione un hermano' : null,
                        ),
                      const SizedBox(height: 16),
                      const Text(
                        'Conteo presencial',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          child: Column(
                            children: [
                              CounterStepper(
                                label: 'Niños',
                                value: _counts.children,
                                onIncrement: () => _setCounts(
                                  _counts.copyWith(
                                    children: _counts.children + 1,
                                  ),
                                ),
                                onDecrement: _counts.children == 0
                                    ? null
                                    : () => _setCounts(
                                          _counts.copyWith(
                                            children: _counts.children - 1,
                                          ),
                                        ),
                              ),
                              const Divider(height: 1),
                              CounterStepper(
                                label: 'Adolescentes',
                                value: _counts.teens,
                                onIncrement: () => _setCounts(
                                  _counts.copyWith(
                                    teens: _counts.teens + 1,
                                  ),
                                ),
                                onDecrement: _counts.teens == 0
                                    ? null
                                    : () => _setCounts(
                                          _counts.copyWith(
                                            teens: _counts.teens - 1,
                                          ),
                                        ),
                              ),
                              const Divider(height: 1),
                              CounterStepper(
                                label: 'Hermanos',
                                value: _counts.brothers,
                                onIncrement: () => _setCounts(
                                  _counts.copyWith(
                                    brothers: _counts.brothers + 1,
                                  ),
                                ),
                                onDecrement: _counts.brothers == 0
                                    ? null
                                    : () => _setCounts(
                                          _counts.copyWith(
                                            brothers: _counts.brothers - 1,
                                          ),
                                        ),
                              ),
                              const Divider(height: 1),
                              CounterStepper(
                                label: 'Hermanas',
                                value: _counts.sisters,
                                onIncrement: () => _setCounts(
                                  _counts.copyWith(
                                    sisters: _counts.sisters + 1,
                                  ),
                                ),
                                onDecrement: _counts.sisters == 0
                                    ? null
                                    : () => _setCounts(
                                          _counts.copyWith(
                                            sisters: _counts.sisters - 1,
                                          ),
                                        ),
                              ),
                              const Divider(height: 1),
                              CounterStepper(
                                label: 'Visitas',
                                value: _counts.visitors,
                                onIncrement: () => _setCounts(
                                  _counts.copyWith(
                                    visitors: _counts.visitors + 1,
                                  ),
                                ),
                                onDecrement: _counts.visitors == 0
                                    ? null
                                    : () => _setCounts(
                                          _counts.copyWith(
                                            visitors: _counts.visitors - 1,
                                          ),
                                        ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Conteo virtual (opcional)',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Deje en 0 las redes que no se usaron en este culto.',
                        style: TextStyle(fontSize: 13, color: Colors.black54),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 4,
                          ),
                          child: Column(
                            children: [
                              CounterStepper(
                                label: 'Facebook',
                                value: _counts.facebook,
                                onIncrement: () => _setCounts(
                                  _counts.copyWith(
                                    facebook: _counts.facebook + 1,
                                  ),
                                ),
                                onDecrement: _counts.facebook == 0
                                    ? null
                                    : () => _setCounts(
                                          _counts.copyWith(
                                            facebook: _counts.facebook - 1,
                                          ),
                                        ),
                              ),
                              const Divider(height: 1),
                              CounterStepper(
                                label: 'YouTube',
                                value: _counts.youtube,
                                onIncrement: () => _setCounts(
                                  _counts.copyWith(
                                    youtube: _counts.youtube + 1,
                                  ),
                                ),
                                onDecrement: _counts.youtube == 0
                                    ? null
                                    : () => _setCounts(
                                          _counts.copyWith(
                                            youtube: _counts.youtube - 1,
                                          ),
                                        ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        margin: EdgeInsets.zero,
                        color: theme.colorScheme.primaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Suma total',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                '${_counts.total}',
                                style: const TextStyle(
                                  fontSize: 30,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'No se registran nombres; solo conteos por categoría.',
                        style: TextStyle(fontSize: 13, color: Colors.black54),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _error!,
                          style: TextStyle(color: theme.colorScheme.error),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: (_saving || _operators.isEmpty) ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(
                          record == null
                              ? 'Guardar asistencia'
                              : 'Guardar corrección',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
```

## Steps

1. Create `lib/data/models/attendance_counts.dart` with the exact file in
   "The fix > 1".
2. Replace `lib/data/models/attendance_record.dart` with the exact target file
   in "The fix > 2".
3. In `lib/data/local/app_database.dart`: change `schemaVersion` to `2`, add the
   seven columns to the `CREATE TABLE attendance_records` statement in
   `_createSchema`, and replace `_upgrade` with the exact target method above.
4. In `lib/data/repositories/attendance_repository.dart`: add
   `import '../models/attendance_counts.dart';` and replace `saveCount` with the
   exact target method in "The fix > 4".
5. In `lib/data/repositories/conflicts_repository.dart`: add
   `import '../models/attendance_counts.dart';` and inside the attendance case
   of `resolveKeepRemote` replace the block shown in "The fix > 5", right after
   the `record['total']` line, so the breakdown is copied when present and
   explicitly cleared to `null` when the remote has none.
6. Create `supabase/migrations/0003_attendance_breakdown.sql` with the exact SQL
   in "The fix > 6". (Apply it in the Supabase SQL editor when the owner's
   project is configured; do not touch `0001_init.sql` or `0002_sync_rpc.sql`.)
7. Create `lib/ui/widgets/counter_stepper.dart` with the exact file in
   "The fix > 7".
8. Replace `lib/ui/screens/register_attendance_screen.dart` with the exact
   target file in "The fix > 8".
9. In `test/data/repositories_test.dart`: add
   `import 'package:app_iglesia/data/models/attendance_counts.dart';`.
   Replace the five `saveCount` calls as follows:
   - First save (`:104`): `counts: const AttendanceCounts(children: 20, teens: 15, brothers: 40, sisters: 35, visitors: 10)`; add
     `expect(first.counts, const AttendanceCounts(children: 20, teens: 15, brothers: 40, sisters: 35, visitors: 10));`
     after `expect(first.total, 120);`.
   - Correction (`:114`): `counts: const AttendanceCounts(children: 20, teens: 15, brothers: 40, sisters: 35, visitors: 15, facebook: 5)`; add
     `expect(corrected.counts, const AttendanceCounts(children: 20, teens: 15, brothers: 40, sisters: 35, visitors: 15, facebook: 5));`
     after `expect(corrected.revision, 2);`.
   - Repeat-same call (`:124`): pass the same literal
     `counts: const AttendanceCounts(children: 20, teens: 15, brothers: 40, sisters: 35, visitors: 15, facebook: 5),`
     again (not a named variable) so no revision is created.
   - Negative test (`:176`): `counts: const AttendanceCounts(children: -1),`.
   - Historical-service test (`:200`): `counts: const AttendanceCounts(brothers: 80),`.
10. In `test/sync/sync_engine_test.dart`: add
    `import 'package:app_iglesia/data/models/attendance_counts.dart';`; change
    the helper at line 72 to
    `Future<String> saveAttendance({AttendanceCounts counts = const AttendanceCounts(brothers: 100)}) async {`
    and its `saveCount` call to `counts: counts,`. Replace every
    `saveAttendance(total: 100)` call (lines 166, 202, 233, 263) with
    `saveAttendance()`, and in the concurrent-edit test at line 272 replace
    `total: 105,` with `counts: const AttendanceCounts(brothers: 105),`.
11. Run `flutter analyze` and `flutter test` (with
    `export PATH="$HOME/tools/flutter/bin:$PATH"` from the repo root).

## Check it

`flutter analyze` exits clean and `flutter test` passes.

```bash
grep -c "class AttendanceCounts" lib/data/models/attendance_counts.dart                # → 1
grep -c "final AttendanceCounts? counts;" lib/data/models/attendance_record.dart      # → 1
grep -c "static const int schemaVersion = 2" lib/data/local/app_database.dart         # → 1
grep -c "ADD COLUMN \$column INTEGER" lib/data/local/app_database.dart                # → 1
grep -c "required AttendanceCounts counts" lib/data/repositories/attendance_repository.dart # → 1
grep -c "counts.hasNegative" lib/data/repositories/attendance_repository.dart         # → 1
grep -c "AttendanceCounts.columns" lib/data/repositories/conflicts_repository.dart    # → 1
grep -c "clearCounts ? null : counts ?? this.counts" lib/data/models/attendance_record.dart # → 1
grep -c "final remoteCounts = AttendanceCounts.fromColumns(record);" lib/data/repositories/conflicts_repository.dart # → 1
grep -c "add column if not exists children" supabase/migrations/0003_attendance_breakdown.sql # → 1
grep -c "nullif(p_payload->'record'->>'children'" supabase/migrations/0003_attendance_breakdown.sql # → 1
grep -c "class CounterStepper" lib/ui/widgets/counter_stepper.dart                    # → 1
grep -c "CounterStepper(" lib/ui/screens/register_attendance_screen.dart              # → 7
grep -c "Conteo virtual (opcional)" lib/ui/screens/register_attendance_screen.dart    # → 1
grep -c "Suma total" lib/ui/screens/register_attendance_screen.dart                   # → 1
grep -c "_totalController" lib/ui/screens/register_attendance_screen.dart             # → 0
grep -c "counts: const AttendanceCounts" test/data/repositories_test.dart             # → 5
```

## Don't touch

- `lib/ui/screens/reception_screen.dart` (it already lists services per day and
  opens this counter; its total formatting is handled by
  `format-numbers-for-humans.md`).
- `lib/ui/screens/admin_reports_screen.dart`, `admin_audit_screen.dart`, and
  `admin_sync_screen.dart`: they keep using `record.total`, which now equals the
  sum of the seven counters.
- `lib/data/models/attendance_revision.dart` and `attendance_revisions` schema:
  revisions keep storing `previous_total` and `new_total`.
- `supabase/migrations/0001_init.sql` and `0002_sync_rpc.sql`.
- The `OutboxWriter`, `SyncEngine`, or provider wiring; `record.toMap()` already
  carries the new columns into the outbox payload.
- No new dependencies.
- No refactors, renames, or cleanups beyond the fix.

## STOP if

- The code at any location in "Where" doesn't match the quoted excerpt
  (the codebase moved on since this plan was written).
- `flutter test` fails after updating the tests and the failure is not a simple
  missing `AttendanceCounts` import/argument.
- The fix seems to require touching something in "Don't touch".
- A check fails twice.

## When you're done

Tell the developer, in two or three sentences, what's different in the app
now and one place to open to see it. Not a list of files, the steps already
have those.
