# Fix: Large system text sizes can break layouts

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/text-scale-factor
- **Needs new dependency**: none

> **Order with counter redesign:** apply `reception-counter-redesign.md` first.
> Its counter rows use 56×56 buttons, an `Expanded` label with `maxLines: 2`,
> and a fixed-width value column so they stay usable at the 1.1 cap; include
> the "Registrar asistencia" counter screen in step 2's manual check.

## Why

Some users raise their device text size for accessibility, and at high scales
the app's rows, cards, and forms overflow and break. Limiting the app-wide text
scale to 1.1 keeps the app readable while preventing broken layouts; the user's
preference is still respected up to that cap.

## Where

```dart
// lib/app.dart:10 — current (MaterialApp has no builder)
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Asistencia de cultos',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const StartupScreen(),
    );
  }
```

## The fix

Wrap the app's child in a clamped `MediaQuery` from `MaterialApp.builder`:

```dart
// target — lib/app.dart
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Asistencia de cultos',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) {
        final MediaQueryData mediaQueryData = MediaQuery.of(context);

        return MediaQuery(
          data: mediaQueryData.copyWith(
            textScaler: mediaQueryData.textScaler.clamp(
              maxScaleFactor: 1.1,
            ),
          ),
          child: child!,
        );
      },
      home: const StartupScreen(),
    );
  }
```

The app's current `MaterialApp` sits at `lib/app.dart:11-19`; insert the
`builder` property between `localizationsDelegates` and `home`.

## Steps

1. In `lib/app.dart`: insert the `builder` property exactly as shown in the
   target snippet between `localizationsDelegates: GlobalMaterialLocalizations.delegates,`
   and `home: const StartupScreen(),`.
2. Manually verify on a device or emulator: set the system text size to the
   largest setting, run the app, and open reception, the "Registrar asistencia"
   counter screen, and administration screens; confirm no layout overflows.

## Check it

`flutter analyze` exits clean and `flutter test` passes (from the repo root,
with `export PATH="$HOME/tools/flutter/bin:$PATH"`).

```bash
grep -c "textScaler: mediaQueryData.textScaler.clamp" lib/app.dart   # → 1
grep -c "maxScaleFactor: 1.1" lib/app.dart                          # → 1
grep -c "builder: (context, child)" lib/app.dart                    # → 1
```

## Don't touch

- `lib/ui/theme.dart` or any screen's layout.
- `textScaler` inside the time picker builder in `service_form_screen.dart`
  (it only sets `alwaysUse24HourFormat`).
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
