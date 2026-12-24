# Fix: Keyboard action key does not move between fields or submit forms

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/text-input-action
- **Needs new dependency**: none

## Why

Every text field's keyboard action key currently defaults to "done" and only
closes the keyboard. On forms with several fields (PIN creation, PIN change,
recovery, new service, Supabase config) the user has to tap each field by
hand. Setting `textInputAction: TextInputAction.next` on every field except
the last, and `.done` plus `onFieldSubmitted` on the last, lets the action key
walk through the form and submit it.

## Where

```dart
// lib/ui/screens/setup_pin_screen.dart:97 — current (2 single-line fields)
TextField(
  controller: _pin,
  keyboardType: TextInputType.number,
  obscureText: true,
  maxLength: 6,
  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
  decoration: const InputDecoration(
    labelText: 'PIN (4 a 6 dígitos)',
    prefixIcon: Icon(Icons.pin_outlined),
  ),
),
const SizedBox(height: 8),
TextField(
  controller: _confirm,
  keyboardType: TextInputType.number,
  obscureText: true,
  maxLength: 6,
  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
  decoration: const InputDecoration(
    labelText: 'Confirmar PIN',
    prefixIcon: Icon(Icons.pin_outlined),
  ),
  onSubmitted: (_) => _submit(),
),
```

```dart
// lib/ui/screens/admin_gate_screen.dart:171 — current (recovery form, 3 fields)
TextField(
  controller: _code,
  textCapitalization: TextCapitalization.characters,
  decoration: const InputDecoration(
    labelText: 'Código de recuperación',
    hintText: 'XXXX-XXXX-XXXX',
    prefixIcon: Icon(Icons.key_outlined),
  ),
),
const SizedBox(height: 12),
TextField(
  controller: _newPin,
  keyboardType: TextInputType.number,
  obscureText: true,
  maxLength: 6,
  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
  decoration: const InputDecoration(
    labelText: 'PIN nuevo (4 a 6 dígitos)',
    prefixIcon: Icon(Icons.pin_outlined),
  ),
),
TextField(
  controller: _confirmNewPin,
  keyboardType: TextInputType.number,
  obscureText: true,
  maxLength: 6,
  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
  decoration: const InputDecoration(
    labelText: 'Confirmar PIN nuevo',
    prefixIcon: Icon(Icons.pin_outlined),
  ),
  onSubmitted: (_) => _recover(),
),
```

```dart
// lib/ui/screens/admin_security_screen.dart:119 — current (3 fields)
TextField(
  controller: _current,
  keyboardType: TextInputType.number,
  obscureText: true,
  maxLength: 6,
  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
  decoration: const InputDecoration(labelText: 'PIN actual'),
),
const SizedBox(height: 8),
TextField(
  controller: _newPin,
  keyboardType: TextInputType.number,
  obscureText: true,
  maxLength: 6,
  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
  decoration: const InputDecoration(
    labelText: 'PIN nuevo (4 a 6 dígitos)',
  ),
),
const SizedBox(height: 8),
TextField(
  controller: _confirm,
  keyboardType: TextInputType.number,
  obscureText: true,
  maxLength: 6,
  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
  decoration: const InputDecoration(labelText: 'Confirmar PIN nuevo'),
  onSubmitted: (_) => _changePin(),
),
```

```dart
// lib/ui/screens/admin_sync_screen.dart:225 — current (2 fields)
TextField(
  controller: _url,
  onChanged: (_) => setState(() {}),
  keyboardType: TextInputType.url,
  decoration: const InputDecoration(
    labelText: 'URL del proyecto Supabase',
    hintText: 'https://xxxx.supabase.co',
  ),
),
const SizedBox(height: 12),
TextField(
  controller: _anonKey,
  obscureText: true,
  decoration: const InputDecoration(
    labelText: 'Clave pública (anon key)',
  ),
),
```

```dart
// lib/ui/screens/service_form_screen.dart:196 — current (2 fields)
TextFormField(
  controller: _name,
  textCapitalization: TextCapitalization.sentences,
  decoration: const InputDecoration(
    labelText: 'Nombre del culto',
    hintText: 'Ej.: Culto dominical',
  ),
  validator: (value) => (value == null || value.trim().isEmpty)
      ? 'El nombre es obligatorio'
      : null,
),
```

```dart
// lib/ui/screens/service_form_screen.dart:318 — current
TextFormField(
  controller: _leader,
  textCapitalization: TextCapitalization.words,
  decoration: const InputDecoration(
    labelText: 'Responsable del culto (opcional)',
    hintText: 'Nombre del hermano encargado',
    prefixIcon: Icon(Icons.person_outline),
  ),
),
```

## The fix

Follow the article: non-last fields get
`textInputAction: TextInputAction.next,` so Flutter moves focus to the next
field automatically (no custom `FocusNode` needed). The last field gets
`textInputAction: TextInputAction.done,` and `onFieldSubmitted` calling the
same submit method as the button. Replace existing `onSubmitted` on those last
fields with `onFieldSubmitted`.

```dart
// target pattern
TextField(
  // Keyboard key: "next"
  textInputAction: TextInputAction.next,
),
TextField(
  textInputAction: TextInputAction.next,
),
TextField(
  // Keyboard key: "done"
  textInputAction: TextInputAction.done,
  onFieldSubmitted: (_) => _submit(),
),
```

## Steps

1. `lib/ui/screens/setup_pin_screen.dart` (2 fields):
   - `_pin` (line 97): add `textInputAction: TextInputAction.next,` right
     after `controller: _pin,`.
   - `_confirm` (line 109): add `textInputAction: TextInputAction.done,`
     right after `controller: _confirm,`, and replace
     `onSubmitted: (_) => _submit(),` with
     `onFieldSubmitted: (_) => _submit(),`.
2. `lib/ui/screens/admin_gate_screen.dart` (recovery form, 3 fields):
   - `_code` (line 171): add `textInputAction: TextInputAction.next,` right
     after `controller: _code,`.
   - `_newPin` (line 181): add `textInputAction: TextInputAction.next,` right
     after `controller: _newPin,`.
   - `_confirmNewPin` (line 192): add `textInputAction: TextInputAction.done,`
     right after `controller: _confirmNewPin,`, and replace
     `onSubmitted: (_) => _recover(),` with
     `onFieldSubmitted: (_) => _recover(),`.
3. `lib/ui/screens/admin_security_screen.dart` (3 fields):
   - `_current` (line 119): add `textInputAction: TextInputAction.next,` right
     after `controller: _current,`.
   - `_newPin` (line 128): add `textInputAction: TextInputAction.next,` right
     after `controller: _newPin,`.
   - `_confirm` (line 139): add `textInputAction: TextInputAction.done,` right
     after `controller: _confirm,`, and replace
     `onSubmitted: (_) => _changePin(),` with
     `onFieldSubmitted: (_) => _changePin(),`.
4. `lib/ui/screens/admin_sync_screen.dart` (2 fields):
   - `_url` (line 225): add `textInputAction: TextInputAction.next,` right
     after `controller: _url,`.
   - `_anonKey` (line 235): add `textInputAction: TextInputAction.done,` right
     after `controller: _anonKey,`, and add
     `onFieldSubmitted: (_) => _saveConfig(),` right after `obscureText: true,`.
5. `lib/ui/screens/service_form_screen.dart` (2 fields). The visually next text
   field after `_name` is `_leader`, but there are buttons/chips between them
   (recurrence, days, dates, time), so default focus traversal could land on a
   button instead of the next field. Use an explicit focus node:
   - In `_ServiceFormScreenState`, add
     `final FocusNode _leaderFocus = FocusNode();` next to the controllers, and
     in `dispose()` add `_leaderFocus.dispose();` before `_name.dispose();`.
   - `_name` (line 196): change its opening to:
     ```dart
     TextFormField(
       controller: _name,
       textInputAction: TextInputAction.next,
       onFieldSubmitted: (_) => _leaderFocus.requestFocus(),
       textCapitalization: TextCapitalization.sentences,
     ```
     leaving its `decoration` and `validator` unchanged.
   - `_leader` (line 318): change the opening of the field to exactly:
     ```dart
     TextFormField(
       controller: _leader,
       focusNode: _leaderFocus,
       textInputAction: TextInputAction.done,
       onFieldSubmitted: (_) => _save(),
       textCapitalization: TextCapitalization.words,
     ```
     leaving the `decoration` below unchanged.
   - The other forms (`setup_pin`, `admin_gate` recovery, `admin_security`,
     `admin_sync`) place their fields directly one after another visually, so
     Flutter's default `.next` traversal already lands on the next field.

No imports are needed; `TextInputAction` is available through
`package:material_ui/material_ui.dart` (the same way `TextInputType` is
already used in `admin_sync_screen.dart` without importing `services.dart`).

## Check it

`flutter analyze` exits clean (from the repo root, with
`export PATH="$HOME/tools/flutter/bin:$PATH"`).

```bash
grep -c "textInputAction:" lib/ui/screens/setup_pin_screen.dart          # → 2
grep -c "textInputAction:" lib/ui/screens/admin_gate_screen.dart         # → 3
grep -c "textInputAction:" lib/ui/screens/admin_security_screen.dart     # → 3
grep -c "textInputAction:" lib/ui/screens/admin_sync_screen.dart         # → 2
grep -c "textInputAction:" lib/ui/screens/service_form_screen.dart       # → 2
grep -c "onFieldSubmitted:" lib/ui/screens/setup_pin_screen.dart         # → 1
grep -c "onFieldSubmitted:" lib/ui/screens/admin_gate_screen.dart        # → 1
grep -c "onFieldSubmitted:" lib/ui/screens/admin_security_screen.dart    # → 1
grep -c "onFieldSubmitted:" lib/ui/screens/admin_sync_screen.dart        # → 1
grep -c "onFieldSubmitted:" lib/ui/screens/service_form_screen.dart      # → 2
grep -c "_leaderFocus" lib/ui/screens/service_form_screen.dart           # → 4
```

## Don't touch

- The single-field unlock PIN form in `admin_gate_screen.dart:123` (it already
  submits with `onSubmitted`).
- The text field inside the dialog in `admin_operators_screen.dart` (not a
  multi-field form); the redesigned `register_attendance_screen.dart` has no
  text fields.
- Validation logic, controllers, or `textInputAction: newline` behavior
  (there are no multiline fields).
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
