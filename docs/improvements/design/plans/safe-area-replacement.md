# Fix: Last items of scrollable lists are covered by the system navigation bar

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/safe-area-replacement
- **Needs new dependency**: none

## Why

On phones with a gesture or button navigation bar, the last item of a
scrollable list sits under the system bar and is hard to read or tap. Wrapping
the list in `SafeArea` only shrinks the scrolling viewport, so items get cut
off as they pass the bottom instead of sliding under the bar. Keep `SafeArea`
for the top/left/right sides (status bar and notches), turn off only its bottom
side (`bottom: false`), and add breathing room equal to the bottom system inset
at the end of every vertical scrollable.

## Where

Every vertical scrollable in the app runs to the bottom of the screen without
dynamic bottom padding; several are wrapped in `SafeArea`, which is the wrong
fix:

```dart
// lib/ui/screens/admin_audit_screen.dart:97 — current (attendance tab)
return ListView.builder(
  padding: const EdgeInsets.symmetric(vertical: 8),
  itemCount: _rows.length,
```

```dart
// lib/ui/screens/admin_audit_screen.dart:178 — current (audit tab)
return ListView.builder(
  padding: const EdgeInsets.symmetric(vertical: 8),
  itemCount: _events.length,
```

```dart
// lib/ui/screens/admin_home_screen.dart:85 — current
body: ListView(
  padding: const EdgeInsets.symmetric(vertical: 12),
```

```dart
// lib/ui/screens/admin_operators_screen.dart:152 — current
: ListView.builder(
    padding: const EdgeInsets.only(bottom: 88, top: 8),
    itemCount: _operators.length,
```

```dart
// lib/ui/screens/admin_reports_screen.dart:304 — current
: ListView(
    padding: const EdgeInsets.only(bottom: 24),
```

```dart
// lib/ui/screens/admin_security_screen.dart:110 — current
body: SafeArea(
  child: ListView(
    padding: const EdgeInsets.all(16),
```

```dart
// lib/ui/screens/admin_services_screen.dart:78 — current
: ListView.builder(
    padding: const EdgeInsets.only(bottom: 88, top: 8),
    itemCount: _services.length,
```

```dart
// lib/ui/screens/admin_sync_screen.dart:171 — current
: ListView(
    padding: const EdgeInsets.all(16),
```

```dart
// lib/ui/screens/admin_gate_screen.dart:108 — current
body: SafeArea(
  child: SingleChildScrollView(
    padding: const EdgeInsets.all(20),
```

```dart
// lib/ui/screens/recovery_code_screen.dart:51 — current
body: SafeArea(
  child: SingleChildScrollView(
    padding: const EdgeInsets.all(20),
```

```dart
// lib/ui/screens/reception_screen.dart:108 — current
body: SafeArea(
  child: Column(
```

```dart
// lib/ui/screens/reception_screen.dart:176 — current
child: ListView.builder(
  padding: const EdgeInsets.symmetric(vertical: 8),
  itemCount: items.length,
```

```dart
// lib/ui/screens/register_attendance_screen.dart — current (line number shifts after counter redesign)
body: SafeArea(
  child: _loading
      ? const Center(child: CircularProgressIndicator())
      : SingleChildScrollView(
          padding: const EdgeInsets.all(16),
```

```dart
// lib/ui/screens/service_form_screen.dart:188 — current
body: SafeArea(
  child: SingleChildScrollView(
    padding: const EdgeInsets.all(16),
```

```dart
// lib/ui/screens/setup_pin_screen.dart:68 — current
body: SafeArea(
  child: SingleChildScrollView(
    padding: const EdgeInsets.all(20),
```

## The fix

Create a shared `BottomPadding` widget that reads the bottom system inset from
`MediaQuery` and falls back to a minimum:

```dart
// lib/ui/widgets/bottom_padding.dart — new file
import 'package:material_ui/material_ui.dart';

class BottomPadding extends StatelessWidget {
  const BottomPadding({super.key});

  static double of(BuildContext context, {double minimum = 16}) {
    final double viewPadding = MediaQuery.viewPaddingOf(context).bottom;
    return viewPadding > minimum ? viewPadding : minimum;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: BottomPadding.of(context));
  }
}
```

Use `BottomPadding.of(context, minimum: <existing bottom value>)` as the bottom
padding of every scrollable. Where a scrollable is wrapped in `SafeArea`, keep
that `SafeArea` for the other sides but set only the bottom off:
`SafeArea(top: true, left: true, right: true, bottom: false, child: ...)`.
Article pattern:

```dart
// target
ListView(
  padding: EdgeInsets.only(
    bottom: BottomPadding.of(context),
  ),
)
```

```dart
// target for an all-sides padding
SingleChildScrollView(
  padding: EdgeInsets.all(20).copyWith(
    bottom: BottomPadding.of(context, minimum: 20),
  ),
)
```

Match the codebase style: imports use `package:material_ui/material_ui.dart`,
screens import shared widgets with relative paths like
`import '../widgets/sync_status_chip.dart';`.

## Steps

1. Create `lib/ui/widgets/bottom_padding.dart` with the exact file above.
2. In `lib/ui/screens/admin_audit_screen.dart`: add
   `import '../widgets/bottom_padding.dart';`. In `_buildAttendance` (padding
   at line 98) replace `padding: const EdgeInsets.symmetric(vertical: 8),`
   with
   `padding: EdgeInsets.only(top: 8, bottom: BottomPadding.of(context, minimum: 8)),`
   and in `_buildAudit` (padding at line 179) do the exact same replacement.
3. In `lib/ui/screens/admin_home_screen.dart`: add
   `import '../widgets/bottom_padding.dart';`. Replace line 86 with
   `padding: EdgeInsets.only(top: 12, bottom: BottomPadding.of(context, minimum: 12)),`.
4. In `lib/ui/screens/admin_operators_screen.dart`: add
   `import '../widgets/bottom_padding.dart';`. Replace line 153 with
   `padding: EdgeInsets.only(bottom: BottomPadding.of(context, minimum: 88), top: 8),`.
5. In `lib/ui/screens/admin_reports_screen.dart`: add
   `import '../widgets/bottom_padding.dart';`. Replace line 305 with
   `padding: EdgeInsets.only(bottom: BottomPadding.of(context, minimum: 24)),`.
   Keep the `SafeArea` at line 128: it belongs to the bottom sheet, not the list.
6. In `lib/ui/screens/admin_security_screen.dart`: add
   `import '../widgets/bottom_padding.dart';`. Change the `SafeArea(` at line
   110 to
   `SafeArea(top: true, left: true, right: true, bottom: false,` (keep its
   child and closing parenthesis). Replace `padding: const EdgeInsets.all(16),`
   (line 112) with:
   ```dart
   padding: EdgeInsets.all(16).copyWith(
     bottom: BottomPadding.of(context, minimum: 16),
   ),
   ```
7. In `lib/ui/screens/admin_services_screen.dart`: add
   `import '../widgets/bottom_padding.dart';`. Replace line 79 with
   `padding: EdgeInsets.only(bottom: BottomPadding.of(context, minimum: 88), top: 8),`.
8. In `lib/ui/screens/admin_sync_screen.dart`: add
   `import '../widgets/bottom_padding.dart';`. Replace line 172 with:
   ```dart
   padding: EdgeInsets.all(16).copyWith(
     bottom: BottomPadding.of(context, minimum: 16),
   ),
   ```
9. In `lib/ui/screens/admin_gate_screen.dart`: add
   `import '../widgets/bottom_padding.dart';`. Change the `SafeArea(` at line
   108 to
   `SafeArea(top: true, left: true, right: true, bottom: false,` (keep its
   child and closing parenthesis). Replace `padding: const EdgeInsets.all(20),`
   (line 110) with:
   ```dart
   padding: EdgeInsets.all(20).copyWith(
     bottom: BottomPadding.of(context, minimum: 20),
   ),
   ```
10. In `lib/ui/screens/recovery_code_screen.dart`: add
    `import '../widgets/bottom_padding.dart';`. Change the `SafeArea(` at line
    51 to
    `SafeArea(top: true, left: true, right: true, bottom: false,` (keep its
    child and closing parenthesis). Replace `padding: const EdgeInsets.all(20),`
    (line 53) with:
    ```dart
    padding: EdgeInsets.all(20).copyWith(
      bottom: BottomPadding.of(context, minimum: 20),
    ),
    ```
11. In `lib/ui/screens/reception_screen.dart`: add
    `import '../widgets/bottom_padding.dart';`. Change the `SafeArea(` at line
    108 to
    `SafeArea(top: true, left: true, right: true, bottom: false,` (keep its
    child `Column` and closing parenthesis). Replace line 177 with:
    ```dart
    padding: EdgeInsets.only(
      top: 8,
      bottom: BottomPadding.of(context, minimum: 8),
    ),
    ```
12. In `lib/ui/screens/register_attendance_screen.dart`: add
    `import '../widgets/bottom_padding.dart';`. Change the `SafeArea(` around
    the `_loading ? ... : SingleChildScrollView(...)` body (the old line 129
    shifts after the counter redesign) to
    `SafeArea(top: true, left: true, right: true, bottom: false,` (keep its
    child and closing parenthesis). Inside that single scroll view, replace
    `padding: const EdgeInsets.all(16),` (the old line 133) with:
    ```dart
    padding: EdgeInsets.all(16).copyWith(
      bottom: BottomPadding.of(context, minimum: 16),
    ),
    ```
13. In `lib/ui/screens/service_form_screen.dart`: add
    `import '../widgets/bottom_padding.dart';`. Change the `SafeArea(` at line
    188 to
    `SafeArea(top: true, left: true, right: true, bottom: false,` (keep its
    child and closing parenthesis). Replace `padding: const EdgeInsets.all(16),`
    (line 190) with:
    ```dart
    padding: EdgeInsets.all(16).copyWith(
      bottom: BottomPadding.of(context, minimum: 16),
    ),
    ```
14. In `lib/ui/screens/setup_pin_screen.dart`: add
    `import '../widgets/bottom_padding.dart';`. Change the `SafeArea(` at line
    68 to
    `SafeArea(top: true, left: true, right: true, bottom: false,` (keep its
    child and closing parenthesis). Replace `padding: const EdgeInsets.all(20),`
    (line 70) with:
    ```dart
    padding: EdgeInsets.all(20).copyWith(
      bottom: BottomPadding.of(context, minimum: 20),
    ),
    ```

## Check it

`flutter analyze` exits clean (from the repo root, with
`export PATH="$HOME/tools/flutter/bin:$PATH"`).

Run each check separately; every one must pass:

```bash
grep -c "viewPaddingOf(context).bottom" lib/ui/widgets/bottom_padding.dart   # → 1
grep -c "BottomPadding.of(context" lib/ui/screens/admin_audit_screen.dart    # → 2
grep -c "BottomPadding.of(context" lib/ui/screens/admin_home_screen.dart     # → 1
grep -c "BottomPadding.of(context" lib/ui/screens/admin_operators_screen.dart # → 1
grep -c "BottomPadding.of(context" lib/ui/screens/admin_reports_screen.dart  # → 1
grep -c "BottomPadding.of(context" lib/ui/screens/admin_security_screen.dart # → 1
grep -c "BottomPadding.of(context" lib/ui/screens/admin_services_screen.dart # → 1
grep -c "BottomPadding.of(context" lib/ui/screens/admin_sync_screen.dart     # → 1
grep -c "BottomPadding.of(context" lib/ui/screens/admin_gate_screen.dart     # → 1
grep -c "BottomPadding.of(context" lib/ui/screens/recovery_code_screen.dart  # → 1
grep -c "BottomPadding.of(context" lib/ui/screens/reception_screen.dart      # → 1
grep -c "BottomPadding.of(context" lib/ui/screens/register_attendance_screen.dart # → 1
grep -c "BottomPadding.of(context" lib/ui/screens/service_form_screen.dart   # → 1
grep -c "BottomPadding.of(context" lib/ui/screens/setup_pin_screen.dart      # → 1
grep -c "SafeArea(top: true, left: true, right: true, bottom: false" lib/ui/screens/admin_security_screen.dart  # → 1
grep -c "SafeArea(top: true, left: true, right: true, bottom: false" lib/ui/screens/admin_gate_screen.dart      # → 1
grep -c "SafeArea(top: true, left: true, right: true, bottom: false" lib/ui/screens/recovery_code_screen.dart   # → 1
grep -c "SafeArea(top: true, left: true, right: true, bottom: false" lib/ui/screens/reception_screen.dart       # → 1
grep -c "SafeArea(top: true, left: true, right: true, bottom: false" lib/ui/screens/register_attendance_screen.dart # → 1
grep -c "SafeArea(top: true, left: true, right: true, bottom: false" lib/ui/screens/service_form_screen.dart    # → 1
grep -c "SafeArea(top: true, left: true, right: true, bottom: false" lib/ui/screens/setup_pin_screen.dart       # → 1
grep -c "SafeArea" lib/ui/screens/admin_reports_screen.dart                  # → 1
```

## Don't touch

- The `SafeArea` inside the bottom sheet in `admin_reports_screen.dart:128`
  (it protects sheet content, not a scrollable list).
- Date formatting, number formatting, or text-field behavior in these files;
  they are separate fixes.
- No new dependencies.
- No refactors, renames, or cleanups beyond the fix.

## STOP if

- The code at any location in "Where" doesn't match the quoted excerpt
  (the codebase moved on since this plan was written).
- Changing `SafeArea` leaves unbalanced parentheses or the file fails to
  analyze.
- The fix seems to require touching something in "Don't touch".
- A check fails twice.

## When you're done

Tell the developer, in two or three sentences, what's different in the app
now and one place to open to see it. Not a list of files, the steps already
have those.
