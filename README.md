# Asistencia de cultos (app_iglesia)

Aplicación móvil **Flutter** para iglesias que permite a recepción registrar la asistencia
de cada culto y a administración gestionar cultos, hermanos de recepción, informes,
seguridad y sincronización. Está diseñada **offline primero**: funciona sin internet y
sincroniza con Supabase cuando hay conexión.

## Funcionalidades

- **Recepción**: navegación por día, listado de cultos y registro de asistencia con
  contador por categorías (niños, adolescentes, hermanos, hermanas, visitantes,
  Facebook y YouTube), total calculado automáticamente y soporte para registros
  anteriores sin desglose.
- **Administración**: creación y edición de cultos (recurrentes o especiales), gestión
  de hermanos de recepción, informes agregados, historial de auditoría y resolución de
  conflictos de sincronización.
- **Seguridad**: acceso con PIN almacenado como hash PBKDF2 con sal en el almacén
  seguro del dispositivo, cambio de PIN y código de recuperación de un solo uso.
- **Sincronización offline**: cola de operaciones local, reintentos automáticos al
  abrir la app, recuperar conexión o volver a primer plano, y resolución manual de
  conflictos conservando la versión local o la remota.
- **Experiencia de usuario**: fechas y números localizados en español, teclado que se
  oculta al desplazarse, navegación entre campos con la tecla de acción, áreas seguras
  para barras del sistema, escala de texto limitada a 1.1 y pantalla de error amigable.
- **Privacidad**: no se guardan nombres de asistentes, solo totales y metadatos.

## Tecnología

- Flutter 3.50+ / Dart 3.14+ con tipado estático.
- `provider` para estado, `sqflite` para la base local y almacenamiento seguro nativo.
- Supabase como backend opcional (migraciones SQL incluidas en `supabase/migrations/`).
- `intl` para formatos en español, `connectivity_plus`, `package_info_plus` y
  `cryptography` / `flutter_secure_storage`.

## Arquitectura

```
lib/
  core/          utilidades (fechas, números, textos, IDs, seguridad)
  data/          modelos, base SQLite y repositorios
  domain/        reglas de negocio (ocurrencias, asistencia, conflictos)
  sync/          cola de salida, gateway remoto y motor de sincronización
  state/         estado de aplicación
  ui/            pantallas, tema y widgets reutilizables (español)
supabase/        migraciones SQL (RLS sin políticas abiertas)
docs/            guías de instalación, Supabase, licencias y planes de mejora
test/            pruebas unitarias, de repositorios, sincronización y widgets
```

## Requisitos de desarrollo

- Flutter 3.50+ (Dart 3.14+).
- Android SDK (`platforms;android-36`, `build-tools;36.0.0`, NDK) y JDK 17 o 21.
- Para iOS: macOS con Xcode y cuenta Apple Developer.

```bash
flutter pub get
flutter analyze
flutter test
flutter run            # con un dispositivo/emulador Android conectado
flutter build apk --release
```

El APK queda en `build/app/outputs/flutter-apk/app-release.apk`. Es un artefacto de
compilación y no se incluye en el repositorio.

### Probar en el equipo (sin teléfono)

```bash
./run_web.sh
```

Abre la app en Chrome en `http://localhost:8080` usando SQLite en el navegador
(`sqflite_common_ffi_web`). La primera vez descarga los recursos de SQLite web
si faltan.

## Calidad

- `flutter analyze` sin advertencias.
- 22 pruebas automatizadas que cubren utilidades, seguridad, repositorios, motor de
  sincronización y widgets.
- Revisión de código guiada por los planes en
  [`docs/improvements/design/plans/`](docs/improvements/design/plans/).

## Seguridad y privacidad

- El PIN nunca se guarda en claro: se almacena como hash PBKDF2 con sal en el almacén
  seguro del sistema.
- No hay claves de Supabase en el código: la URL y la clave pública (`anon`) se
  configuran desde la app. La clave `service_role` nunca debe usarse en el cliente.
- Las migraciones SQL no tienen políticas abiertas; el acceso remoto está acotado.
- No se incluyen secretos, keystores ni credenciales en el repositorio.

## Documentación

- [`plan.md`](plan.md): especificación funcional y técnica.
- [`PROGRESS.md`](PROGRESS.md): avance, decisiones y punto de reanudación.
- [`docs/instalacion.md`](docs/instalacion.md): instalación del APK, uso y firma.
- [`docs/supabase.md`](docs/supabase.md): configuración y modelo de autorización remota.
- [`docs/assets_licencias.md`](docs/assets_licencias.md): licencias de dependencias.
- [`docs/improvements/`](docs/improvements/): hallazgos y planes de mejora de UX.
- [`specs/`](specs/): tareas y criterios de aceptación.

## Estado

Aplicación funcional para Android, con soporte iOS generado y pendiente de firma.
La sincronización con Supabase es opcional hasta configurar el proyecto y aplicar las
migraciones de `supabase/migrations/`.
