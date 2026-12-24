# Fix: Dates are assembled by hand instead of using the intl formatter

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/format-date-times
- **Needs new dependency**: none (`intl` is already in `pubspec.yaml`)

## Why

Dates shown across reception, reports, history, and service forms are built
manually by indexing Spanish month names (`'$dayName, ${d.day} de ...'`).
Using `DateFormat` from `intl` with the `es` locale formats dates properly,
keeps one shared place for the patterns, and avoids hand-rolled date strings.
The visible Spanish formats stay the same so existing expectations do not
break.

## Where

```dart
// lib/core/dates.dart:7 — current
String isoDate(DateTime value) {
  final d = dateOnly(value);
  final y = d.year.toString().padLeft(4, '0');
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '$y-$m-$day';
}
```

```dart
// lib/core/dates.dart:44 — current
const List<String> monthNamesEs = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// Ejemplo: "Domingo, 21 de diciembre de 2026".
String formatLongDateEs(DateTime value) {
  final d = dateOnly(value);
  final dayName = weekdayNamesEs[d.weekday - 1];
  return '$dayName, ${d.day} de ${monthNamesEs[d.month - 1]} de ${d.year}';
}

/// Ejemplo: "21/12/2026".
String formatShortDateEs(DateTime value) {
  final d = dateOnly(value);
  final dd = d.day.toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  return '$dd/$mm/${d.year}';
}

/// Ejemplo: "21/12/2026 09:05".
String formatDateTimeEs(DateTime value) {
  final hh = value.hour.toString().padLeft(2, '0');
  final min = value.minute.toString().padLeft(2, '0');
  return '${formatShortDateEs(value)} $hh:$min';
}
```

```dart
// lib/main.dart:11 — current
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState(
```

```dart
// test/core/dates_test.dart:1 — current
import 'package:app_iglesia/core/dates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('isoDate y parseIsoDate son estables', () {
```

```dart
// test/widget_test.dart:11 — current
void main() {
  setUpAll(sqfliteFfiInit);
```

## The fix

Load the Spanish locale data once at startup with `initializeDateFormatting`,
and implement the three display helpers with `DateFormat`:

```dart
// target — lib/core/dates.dart (add import after `library;`)
import 'package:intl/intl.dart';

/// Ejemplo: "Domingo, 21 de diciembre de 2026".
String formatLongDateEs(DateTime value) {
  final d = dateOnly(value);
  final String formatted =
      DateFormat("EEEE, d 'de' MMMM 'de' yyyy", 'es').format(d);
  if (formatted.isEmpty) return formatted;
  return '${formatted[0].toUpperCase()}${formatted.substring(1)}';
}

/// Ejemplo: "21/12/2026".
String formatShortDateEs(DateTime value) {
  return DateFormat('dd/MM/yyyy', 'es').format(dateOnly(value));
}

/// Ejemplo: "21/12/2026 09:05".
String formatDateTimeEs(DateTime value) {
  return DateFormat('dd/MM/yyyy HH:mm', 'es').format(value);
}
```

```dart
// target — lib/main.dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  final state = AppState(
```

```dart
// target — test/core/dates_test.dart
import 'package:app_iglesia/core/dates.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
  });

  test('isoDate y parseIsoDate son estables', () {
```

```dart
// target — test/widget_test.dart
void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
    sqfliteFfiInit();
  });
```

Keep `isoDate`, `isoDateTime`, `parseIsoDate`, `parseIsoDateTime`,
`weekdayBit`, `weekdayNamesEs`, `monthNamesEs`, `isValidTime`, and
`normalizeTime` unchanged — ISO helpers are for storage/sync and
`weekdayNamesEs` is used for weekday chips and labels.

## Steps

1. In `lib/core/dates.dart`:
   - Add `import 'package:intl/intl.dart';` immediately after `library;`.
   - Replace `formatLongDateEs`, `formatShortDateEs`, and `formatDateTimeEs`
     (lines 59-79) with the exact target functions above.
   - Leave `monthNamesEs` and `weekdayNamesEs` in place; do not remove them.
2. In `lib/main.dart`: add
   `import 'package:intl/date_symbol_data_local.dart';` and add
   `await initializeDateFormatting('es');` right after
   `WidgetsFlutterBinding.ensureInitialized();` (line 12).
3. In `test/core/dates_test.dart`: add
   `import 'package:intl/date_symbol_data_local.dart';` and add the `setUpAll`
   block shown above as the first statement inside `main()`.
4. In `test/widget_test.dart`: add
   `import 'package:intl/date_symbol_data_local.dart';` and replace
   `setUpAll(sqfliteFfiInit);` at line 12 with the async `setUpAll` shown above.
5. Run `flutter test` and confirm all tests pass, including
   `formatLongDateEs está en español` which still expects
   `Lunes, 21 de diciembre de 2026`.

## Check it

`flutter analyze` exits clean and `flutter test` passes (from the repo root,
with `export PATH="$HOME/tools/flutter/bin:$PATH"`).

```bash
grep -c "DateFormat(" lib/core/dates.dart                                    # → 3
grep -c "monthNamesEs\[" lib/core/dates.dart                                # → 0
grep -c "await initializeDateFormatting('es')" lib/main.dart                # → 1
grep -c "initializeDateFormatting" test/core/dates_test.dart                # → 1
grep -c "initializeDateFormatting" test/widget_test.dart                    # → 1
```

## Don't touch

- The ISO storage helpers (`isoDate`, `parseIsoDate`, `isoDateTime`,
  `parseIsoDateTime`) and `weekdayBit`.
- `weekdayNamesEs` and `monthNamesEs` (used by service forms/labels).
- Any screen that calls `formatLongDateEs`, `formatShortDateEs`, or
  `formatDateTimeEs` — the helper names and their visible output stay the same.
- No new dependencies.
- No refactors, renames, or cleanups beyond the fix.

## STOP if

- The code at any location in "Where" doesn't match the quoted excerpt
  (the codebase moved on since this plan was written).
- Existing date tests fail after the change (the formatted output differs from
  the previous Spanish text) and you cannot reconcile it without touching
  screens.
- The fix seems to require touching something in "Don't touch".
- A check fails twice.

## When you're done

Tell the developer, in two or three sentences, what's different in the app
now and one place to open to see it. Not a list of files, the steps already
have those.
