# Fix: Keyboard returns after closing a picker or dialog

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/unfocus-before-modal
- **Needs new dependency**: none

## Why

If a text field has focus and the user opens a date/time picker or a
confirmation dialog, the keyboard comes back when the modal closes even though
the user was done typing. Unfocusing the actually focused field before opening
the modal keeps the keyboard away. `FocusScope.of(context)` is not the right
tool here; use `FocusManager.instance.primaryFocus?.unfocus()`.

## Where

```dart
// lib/ui/screens/service_form_screen.dart:61 — current
  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : (_endDate ?? _startDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('es'),
    );
```

```dart
// lib/ui/screens/service_form_screen.dart:83 — current
  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
```

```dart
// lib/ui/screens/service_form_screen.dart:145 — current
  Future<void> _toggleActive() async {
    final service = widget.service!;
    final activating = !service.active;
    if (!activating) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
```

```dart
// lib/ui/screens/admin_security_screen.dart:70 — current
  Future<void> _regenerate() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
```

These are the only screens that have text fields **and** open a modal
(`service_form_screen.dart` has `TextFormField` at lines 196 and 318;
`admin_security_screen.dart` has `TextField` at lines 119, 128, and 139).

## The fix

Insert `FocusManager.instance.primaryFocus?.unfocus();` immediately before each
modal call from the article:

```dart
// target
  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : (_endDate ?? _startDate);
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showDatePicker(
```

## Steps

1. In `lib/ui/screens/service_form_screen.dart`, inside `_pickDate`: add
   `FocusManager.instance.primaryFocus?.unfocus();` as a new line immediately
   before `final picked = await showDatePicker(` (line 63).
2. In the same file, inside `_pickTime`: add the same line immediately before
   `final picked = await showTimePicker(` (line 84).
3. In the same file, inside `_toggleActive`: add the same line immediately
   before `final confirmed = await showDialog<bool>(` (line 149, inside the
   `if (!activating) {` block).
4. In `lib/ui/screens/admin_security_screen.dart`, inside `_regenerate`: add
   the same line immediately before `final confirmed = await showDialog<bool>(`
   (line 71).

No import is needed; `FocusManager` is exported by
`package:material_ui/material_ui.dart`.

## Check it

`flutter analyze` exits clean (from the repo root, with
`export PATH="$HOME/tools/flutter/bin:$PATH"`).

```bash
grep -c "FocusManager.instance.primaryFocus?.unfocus();" lib/ui/screens/service_form_screen.dart   # → 3
grep -c "FocusManager.instance.primaryFocus?.unfocus();" lib/ui/screens/admin_security_screen.dart # → 1
grep -c "FocusScope.of" lib/ui/screens/service_form_screen.dart                                    # → 0
grep -c "FocusScope.of" lib/ui/screens/admin_security_screen.dart                                  # → 0
```

## Don't touch

- `admin_operators_screen.dart`, `admin_reports_screen.dart`, or
  `reception_screen.dart`: they either have no page text field or no modal
  opening while a field is focused.
- The `autofocus` behavior of the PIN gate or dialogs.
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
