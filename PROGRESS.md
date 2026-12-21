# PROGRESS.md — Bitácora y punto de reanudación

> Se actualiza al terminar cada tarea. Es lo primero que se lee al retomar.
> La especificación de producto es `plan.md` (manda sobre el código).

## Punto de reanudación

- **Fecha:** 2026-12-21
- **Última tarea cerrada:** T-008 (motor de sincronización + RPC Supabase; probado con gateway simulado)
- **Tarea en curso:** T-009 (tarea nativa en segundo plano) · T-010 (probar APK en dispositivo)
- **Siguiente paso exacto:** el dueño instala y prueba el APK en Android; luego agregar tarea de fondo oportunista (workmanager) y completar la guía iOS. Supabase sigue bloqueado por credenciales/decisión del dueño.
- **Estado del build:** `flutter analyze` limpio · 22 pruebas OK · **APK de release generado** en `build/app/outputs/flutter-apk/app-release.apk` (57,7 MB, SHA-256 `6c75707973c8d3751ed1…`). Sin dispositivo Android conectado aún, falta probarlo físicamente.
- **Bloqueos externos:**
  - 🙋 DUEÑO: crear el proyecto Supabase y entregar URL + clave pública (`anon`) por canal seguro. **Nunca** compartir `service_role`.
  - 🙋 DUEÑO: decidir el mecanismo de autorización remota (ver `docs/supabase.md`). Hasta decidirlo NO se publica en producción ni se agregan políticas RLS abiertas.
  - 🙋 DUEÑO: para iPhone se requiere macOS + cuenta Apple (no disponible en este equipo).

## Entorno

| Elemento | Estado |
|---|---|
| Flutter SDK 3.50.3 / Dart 3.14.3 | ✅ en `~/tools/flutter` |
| Android SDK (platform 36, build-tools 36) | ✅ en `~/tools/android-sdk` |
| JDK 17 | ✅ |
| Supabase (proyecto del dueño) | ❌ pendiente |
| macOS / cuenta Apple | ❌ no disponible |

## Decisiones técnicas (ADR corto)

| Fecha | Decisión | Motivo |
|---|---|---|
| 2026-12-21 | Flutter + SQLite (`sqflite`) + repositorios | `plan.md` §9; offline primero |
| 2026-12-21 | Estado con `provider` (ChangeNotifier) | Simple, pocas dependencias |
| 2026-12-21 | PIN con PBKDF2-HMAC-SHA256 + sal en `flutter_secure_storage` | RNF-03: no guardar PIN en claro ni en logs |
| 2026-12-21 | Código de recuperación de un solo uso (se regenera al usarlo) | RF-02: si se filtra el papel viejo, deja de servir |
| 2026-12-21 | IDs UUID v4 generados en el dispositivo | Idempotencia en sync (RF-06, RF-09) |
| 2026-12-21 | Ocurrencias con clave única (culto, fecha, hora) | Evita duplicados al reintentar (RF-06) |
| 2026-12-21 | Cola `outbox` transaccional con la escritura local | RNF-02 |
| 2026-12-21 | Solo se marca `synced` tras acuse del gateway y si la revisión no cambió durante el envío | Evita perder correcciones concurrentes |
| 2026-12-21 | Conflictos en tabla `sync_conflicts` con versión local y remota; resolución admin | RF-09: no sobrescribir en silencio |
| 2026-12-21 | RPC `apply_sync_operation` idempotente y con detección de revisión; `revoke` por defecto | RF-10, RI-08 |
| 2026-12-21 | URL/`anon key` de Supabase se configuran desde la app | RI-04: sin secretos en el repo |
| 2026-12-21 | `material_ui` (Flutter 3.50) en lugar de `flutter/material.dart` | Es el import vigente; sin deprecaciones |
| 2026-12-21 | Repo git propio dentro de `app_iglesia/` | Aísla los commits del repo padre que mezcla proyectos |

## Bitácora de cambios (más reciente arriba)

- **T-008** Sincronización: `SyncEngine` (single-flight, solo acuse marca `synced`, revisión concurrente no se pisa, fallos quedan `error` y se reintentan), `sync_conflicts` + `ConflictsRepository` (conservar dispositivo o servidor), `SupabaseRpcGateway`, migración `0002_sync_rpc.sql` (idempotente por `op_id`, rechaza sobrescritura con conflicto, RLS sin políticas abiertas), pantalla de sincronización con conflictos. 7 pruebas nuevas con gateway simulado.
- **T-007** Informes (presets hoy/semana/mes/mes anterior, rango, filtro por culto, totales por culto y general, badges pendientes/sincronizados/conflictos/errores, detalle con correcciones) e Historial/Auditoría (registros con correcciones + acciones admin con antes/después).
- **T-006** Recepción: cultos del día por ocurrencia, responsable visible, selección de registrador activo, total validado, guardado local, corrección con historial, chip de estado de sync, aviso de borrador/pendientes. Pantalla sin cultos guía a administración.
- **T-005** Cultos: CRUD con recurrencia única/semanal, días, desde/hasta, hora, responsable, activar/desactivar con confirmación y auditoría.
- **T-004** Hermanos: alta, edición de nombre, activar/desactivar; solo activos aparecen en recepción; histórico intacto; auditoría y cola.
- **T-003** PIN inicial + código de recuperación visible una sola vez con confirmación; desbloqueo; recuperación con código (genera código nuevo); mensaje de "perdí PIN y código" sin borrar datos; cambio de PIN y regeneración de código.
- **T-002** SQLite con tablas settings/operators/services/occurrences/attendance_records/attendance_revisions/audit_events/outbox/sync_conflicts, modelos, repositorios con transacciones, auditoría encolada. Pruebas de repositorios.
- **T-001** Proyecto Flutter Android/iOS, tema Material 3 en español, `provider`, dependencias gratuitas, análisis limpio, 2 pruebas de widgets.
- **Infra** Flutter 3.50.3 y Android SDK 36 instalados en `~/tools`; `supabase/migrations/0001_init.sql`, `docs/supabase.md`, `README.md`.

## Bitácora de errores y aprendizajes

| Error | Causa | Solución | Tarea |
|---|---|---|---|
| `flutter create` no creaba archivos y mostraba `fatal: no es un repositorio git` | Se ejecutó mientras Flutter se extraía (bloqueo de arranque) | Esperar a que termine la instalación y reintentar | T-001 |
| `pumpAndSettle` colgado en test de widgets | SQLite ffi usa async real dentro del reloj falso de testWidgets | Envolver setup/espera en `tester.runAsync` y usar `pump()` | T-001 |
| `package:flutter/material.dart` marcado deprecado | Flutter 3.50 migró a `material_ui` | Cambiar imports a `package:material_ui/material_ui.dart` | T-001 |
| `ChoiceChip.selected` ahora obligatorio | API nueva de Flutter | Manejar estado del preset seleccionado | T-007 |
| `sed` masivo rompió import `app_database.dart` | Reemplazo de `_database` afectó el nombre del archivo | Corregir ruta de import | T-008 |

## Comandos útiles

```
export PATH="$HOME/tools/flutter/bin:$PATH"
export ANDROID_HOME="$HOME/tools/android-sdk"
flutter analyze
flutter test
flutter build apk --release   # → build/app/outputs/flutter-apk/app-release.apk
```
