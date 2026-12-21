# Tareas (derivadas de `plan.md`)

Una tarea a la vez. Cada una termina con verificación, `PROGRESS.md` actualizado y commit.

## Épica A — Cimientos

- [x] **T-001** Proyecto Flutter Android/iOS, tema español, navegación base, análisis y prueba de humo.
- [x] **T-002** Base SQLite con migraciones, modelos y repositorios (servicios, operadores, ocurrencias, asistencia, auditoría, cola de salida). Pruebas unitarias.

## Épica B — Offline y administración

- [x] **T-003** Primer arranque: PIN de administración + código de recuperación (una sola vez), desbloqueo y recuperación (RF-01, RF-02).
- [x] **T-004** CRUD de hermanos de recepción con activar/desactivar y auditoría (RF-03).
- [x] **T-005** CRUD de cultos recurrentes/especiales con responsable (RF-04).
- [x] **T-006** Flujo de recepción: cultos del día, responsable, registrador, total, guardado local y correcciones con historial (RF-05, RF-06).

## Épica C — Historial e informes

- [x] **T-007** Consulta por fecha/periodo/culto, totales, registrador, estado de sync y auditoría (RF-07, RF-08).

## Épica D — Sincronización

- [x] **T-008** Esquema Supabase + RLS + motor de sincronización con cola durable, idempotencia y conflictos (RF-09, RF-10). *Implementado y probado con gateway simulado; falta proyecto Supabase real y decisión de autorización remota del dueño.*
- [~] **T-009** Sincronización oportunista en segundo plano y reintento al abrir. *Hecho: reintento al abrir, al volver a la app y al recuperar conectividad. Falta tarea nativa de fondo (workmanager/BGTaskScheduler).*

## Épica E — Entrega

- [~] **T-010** APK de release + guía de instalación y pruebas en Android. *APK generado y guía escrita; falta instalación/pruebas en dispositivo físico.*
- [ ] **T-011** Guía de compilación/firma iOS (requiere macOS + cuenta Apple del dueño).

## Criterios de aceptación

Los 11 de `plan.md` §10. Cada tarea debe declarar cuáles cubre.
