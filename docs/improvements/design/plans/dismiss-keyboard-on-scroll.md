# Fix: Keyboard stays open covering the screen while scrolling forms

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/dismiss-keyboard-on-scroll
- **Needs new dependency**: none

> **Order with counter redesign:** apply `reception-counter-redesign.md` first.
> The redesigned register screen keeps the same `SafeArea` /
> `SingleChildScrollView` / `Form` outer structure, so step 1 only needs the
> scroll view's line by its text (its line number shifts).

## Why

When a user finishes typing in a form and scrolls down to see the rest, the
keyboard stays on screen covering half of it. Scrolling means they are done
with the field, so every scrollable that contains text fields should dismiss
the keyboard on drag.

## Where

Six scrollables contain text fields and do not set `keyboardDismissBehavior`:

```dart
// lib/ui/screens/register_attendance_screen.dart — current (line number shifts after counter redesign)
: SingleChildScrollView(
    padding: const EdgeInsets.all(16),
    child: Form(
```

```dart
// lib/ui/screens/service_form_screen.dart:189 — current
child: SingleChildScrollView(
  padding: const EdgeInsets.all(16),
  child: Form(
```

```dart
// lib/ui/screens/admin_gate_screen.dart:109 — current
child: SingleChildScrollView(
  padding: const EdgeInsets.all(20),
  child: Column(
```

```dart
// lib/ui/screens/setup_pin_screen.dart:69 — current
child: SingleChildScrollView(
  padding: const EdgeInsets.all(20),
  child: Column(
```

```dart
// lib/ui/screens/admin_security_screen.dart:111 — current
child: ListView(
  padding: const EdgeInsets.all(16),
  children: [
```

```dart
// lib/ui/screens/admin_sync_screen.dart:171 — current
: ListView(
    padding: const EdgeInsets.all(16),
    children: [
```

## The fix

Add `keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,` to
each of those six scrollables, as the article instructs:

```dart
// target
ListView(
  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
  padding: const EdgeInsets.all(16),
  children: [
    // your fields
  ],
)
```

Same for `SingleChildScrollView`:

```dart
// target
SingleChildScrollView(
  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
  padding: const EdgeInsets.all(16),
  child: Form(
```

No import is needed; `ScrollViewKeyboardDismissBehavior` is exported by
`package:material_ui/material_ui.dart`. There are no chat screens in this app,
so `onDrag` is right for all six.

## Steps

1. In `lib/ui/screens/register_attendance_screen.dart`: add
   `keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,` right
   after the `: SingleChildScrollView(` line (the old line 132 shifts after the
   counter redesign), before `padding:`.
2. In `lib/ui/screens/service_form_screen.dart`: add the same line right after
   `child: SingleChildScrollView(` (line 189).
3. In `lib/ui/screens/admin_gate_screen.dart`: add the same line right after
   `child: SingleChildScrollView(` (line 109).
4. In `lib/ui/screens/setup_pin_screen.dart`: add the same line right after
   `child: SingleChildScrollView(` (line 69).
5. In `lib/ui/screens/admin_security_screen.dart`: add the same line right
   after `child: ListView(` (line 111).
6. In `lib/ui/screens/admin_sync_screen.dart`: add the same line right after
   `: ListView(` (line 171).

## Check it

`flutter analyze` exits clean (from the repo root, with
`export PATH="$HOME/tools/flutter/bin:$PATH"`).

```bash
grep -c "ScrollViewKeyboardDismissBehavior.onDrag" lib/ui/screens/register_attendance_screen.dart # → 1
grep -c "ScrollViewKeyboardDismissBehavior.onDrag" lib/ui/screens/service_form_screen.dart      # → 1
grep -c "ScrollViewKeyboardDismissBehavior.onDrag" lib/ui/screens/admin_gate_screen.dart       # → 1
grep -c "ScrollViewKeyboardDismissBehavior.onDrag" lib/ui/screens/setup_pin_screen.dart        # → 1
grep -c "ScrollViewKeyboardDismissBehavior.onDrag" lib/ui/screens/admin_security_screen.dart   # → 1
grep -c "ScrollViewKeyboardDismissBehavior.onDrag" lib/ui/screens/admin_sync_screen.dart       # → 1
```

## Don't touch

- Scrollables that contain no text fields.
- SafeArea, padding, or any other scrollable properties.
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
