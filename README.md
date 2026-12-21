# Asistencia de cultos (app_iglesia)

Aplicación móvil Flutter para que recepción registre el **total de asistentes** de cada culto
y administración configure cultos, hermanos, PIN y consulte historial. Funciona **sin internet**
y sincroniza con Supabase cuando hay conexión.

La especificación completa está en [`plan.md`](plan.md). El avance y el punto de reanudación
están en [`PROGRESS.md`](PROGRESS.md); el desglose de tareas en [`specs/01-tasks.md`](specs/01-tasks.md).

## Requisitos de desarrollo

- Flutter 3.50+ (Dart 3.14+) — este equipo lo tiene en `~/tools/flutter`.
- Android SDK con `platforms;android-36` y `build-tools;36.0.0` — en `~/tools/android-sdk`.
- JDK 17 o 21.

```bash
export PATH="$HOME/tools/flutter/bin:$PATH"
export ANDROID_HOME="$HOME/tools/android-sdk"
flutter pub get
flutter analyze
flutter test
flutter run            # con un dispositivo/emulador Android conectado
flutter build apk --release
```

## Estructura

```
lib/
  core/          utilidades (fechas, IDs, resultados)
  data/          modelos, base SQLite y repositorios
  domain/        reglas de negocio (ocurrencias, asistencia, conflictos)
  sync/          cola de salida y motor de sincronización
  ui/            pantallas y widgets (español)
supabase/        migraciones SQL (RLS sin políticas abiertas)
docs/            guías (Supabase, instalación, iOS)
test/            pruebas unitarias y de widgets
```

## Seguridad

- El PIN se guarda como hash PBKDF2 con sal en el almacén seguro del sistema.
- No se guardan nombres de asistentes, solo totales.
- No hay claves de Supabase en el código: se configuran desde la app.
- Nunca se incluye una clave `service_role` en el APK/IPA.
