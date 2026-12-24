# Fix: The app never shows which version is installed

> Follow the steps in order. Run every check. If anything in "STOP if"
> happens, stop and report instead of improvising.

- **Link**: https://flutterpro.design/details/md/show-app-version
- **Needs new dependency**: `package_info_plus` — free, open-source Flutter
  package used by the article's fix to read the app name, version, and build
  number from the platform.

## Why

When a user reports a problem, the first question is which version they have,
and there is nowhere in the app to answer it. Showing the app name, version,
and build number at the bottom of the Seguridad screen makes support possible
without guessing.

## Where

No version information is displayed anywhere in `lib/`. The settings-like
screen ends here:

```dart
// lib/ui/screens/admin_security_screen.dart:184 — current (end of ListView children)
            const SizedBox(height: 20),
            const Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Si se pierden el PIN y el código, la aplicación no borra ni '
                  'restablece los datos automáticamente. Contacte al dueño o '
                  'responsable del sistema para recuperar el acceso.',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

```yaml
# pubspec.yaml:30 — current (package_info_plus is not present)
dependencies:
  flutter:
    sdk: flutter
  material_ui: ^1.1.0
```

Shorebird is not in `pubspec.yaml`, so the patch-number part does not apply.

## The fix

Add the `package_info_plus` dependency, create the `VersionIndicator` widget
from the article (without Shorebird, since this project does not use it), and
place it at the bottom of the Seguridad screen's list:

```dart
// lib/ui/widgets/version_indicator.dart — new file
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

class VersionIndicator extends StatefulWidget {
  const VersionIndicator({super.key});

  @override
  State<VersionIndicator> createState() => _VersionIndicatorState();
}

class _VersionIndicatorState extends State<VersionIndicator> {
  String? _label;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final PackageInfo info = await PackageInfo.fromPlatform();
    if (!mounted) return;

    setState(() {
      _label = '${info.appName} ${info.version} (${info.buildNumber})';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_label == null) {
      return const SizedBox.shrink();
    }

    return Text(
      _label!,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: Colors.grey.shade500,
      ),
    );
  }
}
```

```dart
// target — lib/ui/screens/admin_security_screen.dart (new last children)
            const SizedBox(height: 20),
            const Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'Si se pierden el PIN y el código, la aplicación no borra ni '
                  'restablece los datos automáticamente. Contacte al dueño o '
                  'responsable del sistema para recuperar el acceso.',
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Center(child: VersionIndicator()),
          ],
        ),
      ),
    );
  }
}
```

## Steps

1. Register the package in `docs/assets_licencias.md` (project rule: register
   external resources before using them): add a table row
   `| package_info_plus | BSD-3-Clause |`.
2. From the repo root run `export PATH="$HOME/tools/flutter/bin:$PATH"` and
   `flutter pub add package_info_plus`. This adds the dependency to
   `pubspec.yaml` and updates `pubspec.lock`.
3. Create `lib/ui/widgets/version_indicator.dart` with the exact file above.
4. In `lib/ui/screens/admin_security_screen.dart`: add
   `import '../widgets/version_indicator.dart';` (after the existing
   `import 'recovery_code_screen.dart';`), and append the two lines from the
   target snippet (`const SizedBox(height: 16),` and
   `const Center(child: VersionIndicator()),`) as the last children of the
   `ListView` at line 195, right after the closing `),` of the existing `Card`
   and before `],`.

## Check it

`flutter analyze` exits clean (from the repo root, with
`export PATH="$HOME/tools/flutter/bin:$PATH"`).

```bash
grep -c "PackageInfo.fromPlatform()" lib/ui/widgets/version_indicator.dart # → 1
grep -c "VersionIndicator" lib/ui/screens/admin_security_screen.dart       # → 2
grep -c "package_info_plus" pubspec.yaml                                   # → 1
grep -c "package_info_plus" docs/assets_licencias.md                        # → 1
```

## Don't touch

- The PIN change and recovery-code sections of `admin_security_screen.dart`.
- Do not add Shorebird or any other dependency.
- Do not add a version display to other screens.
- No refactors, renames, or cleanups beyond the fix.

## STOP if

- The code at any location in "Where" doesn't match the quoted excerpt
  (the codebase moved on since this plan was written).
- `flutter pub add package_info_plus` fails (offline or incompatible version).
- The fix seems to require touching something in "Don't touch".
- A check fails twice.

## When you're done

Tell the developer, in two or three sentences, what's different in the app
now and one place to open to see it. Not a list of files, the steps already
have those.
