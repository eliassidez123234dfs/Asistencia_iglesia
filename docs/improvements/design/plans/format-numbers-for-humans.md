# Fix: Attendance totals and counts are shown as raw digits

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/format-numbers-for-humans
- **Needs new dependency**: none (`intl` is already in `pubspec.yaml`)

> **Order with counter redesign:** apply `reception-counter-redesign.md` first.
> It replaces the single total field in `register_attendance_screen.dart` with
> seven `CounterStepper` rows and a "Suma total" card; steps 7 and 8 below
> format those new counters and the total too.

## Why

Counts are rendered as raw strings (`$grandTotal`, `${record.total}`), so a
large attendance count shows as `1234567` instead of the Spanish grouping
`1.234.567`. Church admins read totals and pending/synced/conflict counters on
the reports and sync screens all the time; formatting every count through
`NumberFormat` from `intl` makes them readable and consistent in Spanish.

## Where

```dart
// lib/ui/screens/admin_audit_screen.dart:105 — current
'${row.service.name} · ${row.record.total}',
```

```dart
// lib/ui/screens/admin_audit_screen.dart:150 — current
'${view.revision.previousTotal} → ${view.revision.newTotal}',
```

```dart
// lib/ui/screens/admin_home_screen.dart:104 — current
_pending == 1
    ? '1 cambio guardado en el dispositivo, pendiente de sincronizar.'
    : '$_pending cambios guardados en el dispositivo, pendientes de sincronizar.',
```

```dart
// lib/ui/screens/admin_reports_screen.dart:148 — current
Text('Total: ${row.record.total}'),
```

```dart
// lib/ui/screens/admin_reports_screen.dart:185 — current
'${view.revision.previousTotal} → ${view.revision.newTotal}'
' · ${formatDateTimeEs(view.revision.changedAt)}'
'${view.changedBy == null ? '' : ' · ${view.changedBy!.name}'}',
```

```dart
// lib/ui/screens/admin_reports_screen.dart:314 — current
Text(
  '$grandTotal',
  style: const TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.bold,
  ),
),
```

```dart
// lib/ui/screens/admin_reports_screen.dart:331 — current
Text(
  '${entry.value}',
  style: const TextStyle(
    fontWeight: FontWeight.w700,
  ),
),
```

```dart
// lib/ui/screens/admin_reports_screen.dart:345 — current
_CountBadge(
  label: 'Pendientes: $pending',
  color: syncColor(SyncStatus.pending),
),
_CountBadge(
  label: 'Sincronizados: $synced',
  color: syncColor(SyncStatus.synced),
),
if (conflicts > 0)
  _CountBadge(
    label: 'Conflictos: $conflicts',
    color: syncColor(SyncStatus.conflict),
  ),
if (errors > 0)
  _CountBadge(
    label: 'Errores: $errors',
    color: syncColor(SyncStatus.error),
  ),
```

```dart
// lib/ui/screens/admin_reports_screen.dart:385 — current
'${row.service.name} · ${row.record.total}',
```

```dart
// lib/ui/screens/admin_sync_screen.dart:104 — current
: 'Enviadas: ${summary.sent} · Conflictos: ${summary.conflicts} · Fallidas: ${summary.failed}';
```

```dart
// lib/ui/screens/admin_sync_screen.dart:186 — current
_row('Registros confirmados por el servidor', '$syncedRecords'),
_row('Registros pendientes', '$pendingRecords'),
_row('Registros con error', '$errorRecords'),
_row('Registros en conflicto', '$conflictRecords'),
_row('Operaciones en cola', '$_pendingOps'),
```

```dart
// lib/ui/screens/admin_sync_screen.dart:263 — current
'Conflictos por resolver (${_conflicts.length})',
```

```dart
// lib/ui/screens/admin_sync_screen.dart:361 — current
'${formatDateTimeEs(op.createdAt)} · intentos: ${op.attempts}'
'${op.lastError == null ? '' : '\n${op.lastError}'}',
```

```dart
// lib/ui/screens/reception_screen.dart:141 — current
pending == 1
    ? '1 cambio pendiente de sincronizar'
    : '$pending cambios pendientes de sincronizar',
```

```dart
// lib/ui/screens/reception_screen.dart:359 — current
'Total: ${record.total}',
```

```dart
// lib/ui/screens/register_attendance_screen.dart:182 — current
'${record.total}',
```

```dart
// lib/ui/screens/register_attendance_screen.dart:209 — current
'Correcciones anteriores (${_revisions.length})',
```

```dart
// lib/ui/screens/register_attendance_screen.dart:217 — current
'${view.revision.previousTotal} → ${view.revision.newTotal}',
```

## The fix

Add the `humanizedCount()` extension from the article to the codebase, forcing
the `es` locale because the app is Spanish-only (`MaterialApp.locale` is
`es`):

```dart
// lib/core/numbers.dart — new file
import 'package:intl/intl.dart';

extension NumX on num {
  String humanizedCount({
    int? decimalDigits,
  }) {
    return NumberFormat.decimalPatternDigits(
      locale: 'es',
      decimalDigits: decimalDigits,
    ).format(this);
  }
}
```

Then wrap every displayed count with `.humanizedCount()`, for example:

```dart
// target
Text(
  grandTotal.humanizedCount(),
  style: const TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.bold,
  ),
),
```

```dart
// target
label: 'Pendientes: ${pending.humanizedCount()}',
```

After the counter redesign, `register_attendance_screen.dart` no longer has a
total text field or `int.tryParse`; format the summary total, the revision
labels, the "Suma total" card, and the `CounterStepper` value display instead:

```dart
// target — lib/ui/screens/register_attendance_screen.dart and
// lib/ui/widgets/counter_stepper.dart
'${record.total.humanizedCount()}'
'Correcciones anteriores (${_revisions.length.humanizedCount()})'
'${view.revision.previousTotal.humanizedCount()} → ${view.revision.newTotal.humanizedCount()}'
'${_counts.total.humanizedCount()}'
value.humanizedCount()
```

Counts are still stored and incremented as plain integers; only their visible
text is formatted.

## Steps

1. Create `lib/core/numbers.dart` with the exact file above.
2. In `lib/ui/screens/admin_audit_screen.dart`: add
   `import '../../core/numbers.dart';`. Replace lines 105 and 150 with:
   - `'${row.service.name} · ${row.record.total.humanizedCount()}',`
   - `'${view.revision.previousTotal.humanizedCount()} → ${view.revision.newTotal.humanizedCount()}',`
3. In `lib/ui/screens/admin_home_screen.dart`: add
   `import '../../core/numbers.dart';`. Replace line 106 with
   `: '${_pending.humanizedCount()} cambios guardados en el dispositivo, pendientes de sincronizar.',`
4. In `lib/ui/screens/admin_reports_screen.dart`: add
   `import '../../core/numbers.dart';`. Replace:
   - line 148 → `Text('Total: ${row.record.total.humanizedCount()}'),`
   - line 185 → `'${view.revision.previousTotal.humanizedCount()} → ${view.revision.newTotal.humanizedCount()}'`
   - line 315 → `'${grandTotal.humanizedCount()}',`
   - line 332 → `'${entry.value.humanizedCount()}',`
   - lines 346, 350, 355, 360 → `Pendientes: ${pending.humanizedCount()}`,
     `Sincronizados: ${synced.humanizedCount()}`,
     `Conflictos: ${conflicts.humanizedCount()}`,
     `Errores: ${errors.humanizedCount()}`
   - line 385 → `'${row.service.name} · ${row.record.total.humanizedCount()}',`
5. In `lib/ui/screens/admin_sync_screen.dart`: add
   `import '../../core/numbers.dart';`. Replace:
   - line 104 → `: 'Enviadas: ${summary.sent.humanizedCount()} · Conflictos: ${summary.conflicts.humanizedCount()} · Fallidas: ${summary.failed.humanizedCount()}';`
   - lines 186-190 → the same `_row(...)` calls with
     `'${syncedRecords.humanizedCount()}'`, `'${pendingRecords.humanizedCount()}'`,
     `'${errorRecords.humanizedCount()}'`, `'${conflictRecords.humanizedCount()}'`,
     `'${_pendingOps.humanizedCount()}'`
   - line 263 → `'Conflictos por resolver (${_conflicts.length.humanizedCount()})',`
   - line 361 → `'${formatDateTimeEs(op.createdAt)} · intentos: ${op.attempts.humanizedCount()}'`
     (leave line 362 unchanged).
6. In `lib/ui/screens/reception_screen.dart`: add
   `import '../../core/numbers.dart';`. Replace:
   - line 143 → `: '${pending.humanizedCount()} cambios pendientes de sincronizar',`
   - line 359 → `'Total: ${record.total.humanizedCount()}',`
7. In `lib/ui/screens/register_attendance_screen.dart`: add
   `import '../../core/numbers.dart';`. Replace the four displayed count lines
   (the record summary, the corrections title, the correction totals, and the
   "Suma total" card):
   - `'${record.total}',` → `'${record.total.humanizedCount()}',`
   - `'Correcciones anteriores (${_revisions.length})',` →
     `'Correcciones anteriores (${_revisions.length.humanizedCount()})',`
   - `'${view.revision.previousTotal} → ${view.revision.newTotal}',` →
     `'${view.revision.previousTotal.humanizedCount()} → ${view.revision.newTotal.humanizedCount()}',`
   - `'${_counts.total}',` → `'${_counts.total.humanizedCount()}',`
8. In `lib/ui/widgets/counter_stepper.dart`: add
   `import '../../core/numbers.dart';` and replace `'$value',` with
   `value.humanizedCount(),`.

## Check it

`flutter analyze` exits clean (from the repo root, with
`export PATH="$HOME/tools/flutter/bin:$PATH"`).

```bash
grep -c "NumberFormat.decimalPatternDigits" lib/core/numbers.dart              # → 1
grep -c "humanizedCount" lib/ui/screens/admin_audit_screen.dart                # → 2
grep -c "humanizedCount" lib/ui/screens/admin_home_screen.dart                 # → 1
grep -c "humanizedCount" lib/ui/screens/admin_reports_screen.dart              # → 9
grep -c "humanizedCount" lib/ui/screens/admin_sync_screen.dart                 # → 8
grep -c "humanizedCount" lib/ui/screens/reception_screen.dart                  # → 2
grep -c "humanizedCount" lib/ui/screens/register_attendance_screen.dart        # → 4
grep -c "humanizedCount" lib/ui/widgets/counter_stepper.dart                   # → 1
grep -c "\$grandTotal" lib/ui/screens/admin_reports_screen.dart                # → 0
grep -c "Total: \${record.total}" lib/ui/screens/reception_screen.dart        # → 0
grep -c "record.total}" lib/ui/screens/admin_audit_screen.dart                 # → 0
```

## Don't touch

- The counter logic, `AttendanceCounts`, the `_counts` increments, or stored
  integers in `register_attendance_screen.dart` / `counter_stepper.dart`: only
  the visible text is formatted.
- Dates, revision logic, storage, or sync payloads.
- `_CountBadge` itself.
- No new dependencies.
- No refactors, renames, or cleanups beyond the fix.

## STOP if

- The code at any location in "Where" doesn't match the quoted excerpt
  (the codebase moved on since this plan was written).
- The fix seems to require touching something in "Don't touch".
- A check fails twice.

## When you're done

Tell the developer, in two or three sentences, what's different in the app
now and one place to open to see it. Not a list of files, the steps already
have those.
