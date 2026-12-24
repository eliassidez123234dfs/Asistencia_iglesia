# Fix: Server values can show the word "null" or a blank spot on screen

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/never-show-null
- **Needs new dependency**: none

> **Order with counter redesign:** apply `reception-counter-redesign.md` first.
> It replaces the total field in `register_attendance_screen.dart` with the
> categorized counter UI but keeps the `if (record.lastError != null) ...[`
> block in its record summary card, so step 4 below still applies.

## Why

Values that come back from the server (sync conflicts and error messages) can
be `null`, an empty string, or the literal text `"null"`. The app currently
displays them with scattered `?? '—'` checks that only cover `null`, so a
conflict row or an error label can show the word "null" or an empty gap to a
church admin user. One shared guard should cover all three cases and fall back
to a placeholder or hide the widget.

## Where

```dart
// lib/ui/screens/admin_sync_screen.dart:108 — current
  String _conflictLocalValue(SyncConflict conflict) {
    switch (conflict.entity) {
      case 'attendance_records':
        final record = conflict.local['record'];
        if (record is Map) return '${record['total']}';
        return '—';
      case 'services':
      case 'operators':
        return '${conflict.local['name'] ?? '—'}';
      default:
        return '—';
    }
  }

  String _conflictRemoteValue(SyncConflict conflict) {
    switch (conflict.entity) {
      case 'attendance_records':
        final nested = conflict.remote['record'];
        final map = nested is Map ? nested : conflict.remote;
        return '${map['total'] ?? '—'}';
      case 'services':
      case 'operators':
        return '${conflict.remote['name'] ?? '—'}';
      default:
        return '—';
    }
  }
```

```dart
// lib/ui/screens/admin_sync_screen.dart:294 — current
if (conflict.message != null)
  Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Text(
      conflict.message!,
      style: const TextStyle(fontSize: 12),
    ),
  ),
```

```dart
// lib/ui/screens/admin_sync_screen.dart:361 — current
subtitle: Text(
  '${formatDateTimeEs(op.createdAt)} · intentos: ${op.attempts}'
  '${op.lastError == null ? '' : '\n${op.lastError}'}',
  style: const TextStyle(fontSize: 12),
),
```

```dart
// lib/ui/screens/admin_reports_screen.dart:163 — current
if (row.record.lastError != null) ...[
  const SizedBox(height: 6),
  Text(
    row.record.lastError!,
    style: const TextStyle(color: Colors.redAccent, fontSize: 13),
  ),
],
```

```dart
// lib/ui/screens/register_attendance_screen.dart — current (inside the record summary card; line number shifts after counter redesign)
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
```

## The fix

Create the shared extension from the article:

```dart
// lib/core/strings.dart — new file
extension StringX on String? {
  bool get isUsable {
    final value = this?.trim();
    return value != null &&
        value.isNotEmpty &&
        value.toLowerCase() != 'null';
  }

  String orPlaceholder([String placeholder = '-']) {
    if (!isUsable) return placeholder;

    return this!;
  }
}
```

Whitespace-only strings, empty strings, `null`, and the literal `"null"` (with
any surrounding whitespace and any capitalization) all count as unusable.

Use `orPlaceholder('—')` for the conflict values (the screen already uses `—`
as its placeholder) and `isUsable` to hide error/message widgets whose value is
unusable. Keep the parentheses around nullable chains that use `?.`, as the
article requires, so `orPlaceholder` always runs even when the value is null:

```dart
// target
return (record['total']?.toString()).orPlaceholder('—');
```

```dart
// target
if (conflict.message.isUsable)
  Padding(
    padding: const EdgeInsets.only(top: 2),
    child: Text(
      conflict.message!,
      style: const TextStyle(fontSize: 12),
    ),
  ),
```

## Steps

1. Create `lib/core/strings.dart` with the exact file above.
2. In `lib/ui/screens/admin_sync_screen.dart`:
   - Add `import '../../core/strings.dart';`.
   - Replace the whole `_conflictLocalValue` and `_conflictRemoteValue` methods
     (lines 108-134) with:
     ```dart
       String _conflictLocalValue(SyncConflict conflict) {
         switch (conflict.entity) {
           case 'attendance_records':
             final record = conflict.local['record'];
             if (record is Map) {
               return (record['total']?.toString()).orPlaceholder('—');
             }
             return '—';
           case 'services':
           case 'operators':
             return (conflict.local['name']?.toString()).orPlaceholder('—');
           default:
             return '—';
         }
       }

       String _conflictRemoteValue(SyncConflict conflict) {
         switch (conflict.entity) {
           case 'attendance_records':
             final nested = conflict.remote['record'];
             final map = nested is Map ? nested : conflict.remote;
             return (map['total']?.toString()).orPlaceholder('—');
           case 'services':
           case 'operators':
             return (conflict.remote['name']?.toString()).orPlaceholder('—');
           default:
             return '—';
         }
       }
     ```
   - Replace `if (conflict.message != null)` at line 294 with
     `if (conflict.message.isUsable)`.
   - Replace the `op.lastError` interpolation at line 362 with
     `'${op.lastError.isUsable ? '\n${op.lastError}' : ''}',`.
3. In `lib/ui/screens/admin_reports_screen.dart`: add
   `import '../../core/strings.dart';` and replace
   `if (row.record.lastError != null) ...[` at line 163 with
   `if (row.record.lastError.isUsable) ...[`.
4. In `lib/ui/screens/register_attendance_screen.dart`: add
   `import '../../core/strings.dart';` and replace the single
   `if (record.lastError != null) ...[` (in the record summary card; the old
   line 192 shifts after the counter redesign) with
   `if (record.lastError.isUsable) ...[`.

## Check it

`flutter analyze` exits clean (from the repo root, with
`export PATH="$HOME/tools/flutter/bin:$PATH"`).

```bash
grep -c "bool get isUsable" lib/core/strings.dart                             # → 1
grep -c "value.toLowerCase() != 'null'" lib/core/strings.dart                 # → 1
grep -c "final value = this?.trim();" lib/core/strings.dart                   # → 1
grep -c "orPlaceholder('—')" lib/ui/screens/admin_sync_screen.dart            # → 4
grep -c "if (conflict.message.isUsable)" lib/ui/screens/admin_sync_screen.dart # → 1
grep -c "op.lastError.isUsable" lib/ui/screens/admin_sync_screen.dart         # → 1
grep -c "row.record.lastError.isUsable" lib/ui/screens/admin_reports_screen.dart # → 1
grep -c "record.lastError.isUsable" lib/ui/screens/register_attendance_screen.dart # → 1
grep -c "conflict.message != null" lib/ui/screens/admin_sync_screen.dart      # → 0
```

## Don't touch

- Local database display fields such as `row.recorder?.name ?? 'No disponible'`
  or `row.service.leader ?? 'Sin asignar'` — they are local data, not
  API-backed values in scope of this rule.
- The sync conflict resolution logic or Supabase gateway.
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
