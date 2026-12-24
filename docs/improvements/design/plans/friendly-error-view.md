# Fix: A broken widget shows a blank grey box in release builds

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/friendly-error-view
- **Needs new dependency**: none

## Why

When a widget fails to build, Flutter shows a red screen in debug and an empty
grey box in release, which tells the user nothing. Installing a minimal custom
`ErrorWidget.builder` shows a centered container with "Algo salió mal" instead
of the empty box.

## Where

```dart
// lib/main.dart:11 — current
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState(
    database: AppDatabase(),
    secureStore: FlutterSecureStore(),
  );
```

Nothing in `lib/` sets `ErrorWidget.builder`.

## The fix

Minimal version only: `ErrorWidget.builder` returns a centered `Container` with
the text "Algo salió mal". No `AnimatedSwitcher`, no `StarBorder`, no long-press
copy behavior, no extra widget file.

```dart
// target — lib/main.dart (after ensureInitialized)
  ErrorWidget.builder = (details) => const Directionality(
        textDirection: TextDirection.ltr,
        child: Container(
          alignment: Alignment.center,
          padding: EdgeInsets.all(24),
          child: Text(
            'Algo salió mal',
            textAlign: TextAlign.center,
          ),
        ),
      );
```

## Steps

1. In `lib/main.dart`, add the exact `ErrorWidget.builder = ...` statement
   shown above immediately after
   `WidgetsFlutterBinding.ensureInitialized();` (line 12), before
   `final state = AppState(`.

## Check it

`flutter analyze` exits clean and `flutter test` passes (from the repo root,
with `export PATH="$HOME/tools/flutter/bin:$PATH"`).

```bash
grep -c "ErrorWidget.builder = (details)" lib/main.dart                  # → 1
grep -c "'Algo salió mal'" lib/main.dart                                 # → 1
grep -c "AnimatedSwitcher\|StarBorder\|onLongPress" lib/main.dart        # → 0
```

## Don't touch

- The startup flow, `AppState` initialization, or provider setup in
  `lib/main.dart`.
- No changes to any screen or to error handling in the sync engine/repositories.
- Do not create `lib/ui/widgets/friendly_error_view.dart`.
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
