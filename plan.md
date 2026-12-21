# Plan del proyecto: aplicación de conteo de asistencia de la iglesia

## 1. Propósito

Crear una aplicación móvil sencilla para que recepción registre el total de asistentes de cada culto y administración configure los cultos, consulte resultados y revise quién registró o modificó información. Debe funcionar sin internet y sincronizar datos con Supabase cuando vuelva la conectividad.

Este documento es una especificación de producto y hoja de ruta para que otro agente implemente el proyecto. No se modificará todavía el código de la carpeta de trabajo.

## 2. Decisiones confirmadas

- **Tecnología propuesta:** Flutter/Dart, con una aplicación para Android y otra compilación para iOS.
- **Android:** entregar un APK instalable.
- **iPhone:** no admite APK; requiere compilación iOS (IPA para distribución compatible, por ejemplo TestFlight/App Store). La firma y distribución requieren las herramientas/cuenta de Apple.
- **Asistencia:** guardar un total numérico por servicio; no registrar nombres de asistentes.
- **Recepción:** no inicia sesión. En la pantalla inicial ve el responsable del culto, la lista de hermanos activos y selecciona quién hará el registro.
- **Administración:** sección protegida por PIN local. En la primera configuración se genera también un código de recuperación.
- **PIN olvidado:** si se pierden tanto el PIN como el código, conservar los datos y pedir ayuda al dueño; no borrar ni restablecer datos automáticamente.
- **Cultos:** no precargar días ni horarios. Administración crea los cultos, horarios y servicios especiales.
- **Historial:** incluir historial de asistencia y operador que registró, además de auditoría de acciones administrativas.
- **Conectividad:** guardar primero en el dispositivo y sincronizar con Supabase cuando haya internet. La sincronización con la app cerrada será oportunista, según lo permita Android/iOS; también se reintentará al abrir la app. No se prometerá sincronización instantánea con la app cerrada.

## 3. Alcance de la primera versión

### Incluido

1. Configuración inicial de administración y protección por PIN.
2. Alta, edición y desactivación de hermanos que pueden registrar asistencia.
3. Configuración de cultos recurrentes y especiales, con nombre, fecha/día, hora y responsable.
4. Selección del registrador y captura del conteo total por culto.
5. Consulta de conteos, historial y auditoría.
6. Persistencia local sin internet y sincronización resiliente con Supabase.
7. Compilaciones Android e iOS y pruebas de aceptación en ambos sistemas.

### Fuera de alcance, salvo aprobación posterior

- Registro de nombres individuales de asistentes.
- Pagos, donaciones, mensajería, notificaciones remotas o analítica.
- Garantizar sincronización inmediata cuando la aplicación está cerrada o el sistema operativo la suspende.
- Sincronización simultánea entre dispositivos sin red.

## 4. Roles y recorridos

### 4.1 Administración

1. Accede a la sección administrativa con el PIN.
2. En la primera ejecución establece el PIN y guarda el código de recuperación.
3. Registra los nombres de los hermanos de recepción.
4. Crea y mantiene los cultos, indicando nombre, fecha o recurrencia, hora y responsable.
5. Consulta asistencia por servicio y periodo, quién registró y qué cambios administrativos se hicieron.
6. Ve el estado de sincronización y cualquier conflicto que requiera revisión.

### 4.2 Recepción

1. Abre la pantalla inicial sin cuenta ni contraseña.
2. Ve los cultos disponibles del día y el hermano encargado de cada uno.
3. Selecciona de la lista activa el nombre de quien está registrando.
4. Ingresa o ajusta el total de asistentes y guarda el registro.
5. Puede ver si el dato está guardado en el dispositivo, pendiente de sincronizar o confirmado por Supabase.

La persona seleccionada como **responsable del culto** y la persona que **captura la asistencia** son conceptos separados: pueden coincidir, pero el registro conserva ambos datos.

## 5. Requisitos funcionales (RF)

### RF-01 — Configuración inicial

- La primera ejecución debe permitir configurar el PIN de administración y generar un código de recuperación.
- La aplicación debe explicar que el código debe conservarse fuera del teléfono.
- No debe haber cultos ni usuarios precargados; la administración completará la configuración.

### RF-02 — Protección de administración

- La sección administrativa solicita el PIN.
- La administración puede cambiar el PIN si ya está autenticada.
- El código de recuperación permite recuperar el acceso de acuerdo con el flujo de seguridad definido.
- Si no se cuenta ni con PIN ni con código, la aplicación no borra información: muestra instrucciones para contactar al dueño.

### RF-03 — Lista de hermanos de recepción

- Administración puede agregar, editar y desactivar personas.
- La pantalla de recepción muestra únicamente personas activas.
- Los registros históricos conservan el nombre/identificador asociado aunque la persona se desactive.
- Desactivar no elimina registros ni auditoría.

### RF-04 — Catálogo y calendario de cultos

- Administración puede crear un culto con nombre, fecha u opción de recurrencia, hora y responsable.
- Puede configurar varios cultos para el mismo día y crear servicios especiales de una sola ocasión.
- Puede editar o desactivar cultos futuros.
- No se debe cambiar ni borrar silenciosamente un registro histórico si se edita un culto; las modificaciones relevantes se auditan.

### RF-05 — Selección de responsable y registrador

- Para el día seleccionado, recepción ve los cultos configurados y el responsable asignado a cada uno.
- Antes de guardar la asistencia, recepción selecciona quién está registrando de la lista activa.
- El sistema guarda por separado el identificador de culto/ocurrencia, el responsable y el registrador.

### RF-06 — Conteo de asistencia

- Permite ingresar un total entero no negativo para una ocurrencia concreta de un culto.
- Permite corregir el total antes de confirmar el guardado.
- Cada ocurrencia tiene un registro identificable y no debe duplicarse por reintentar un guardado o una sincronización.
- El dato queda persistido localmente antes de mostrar confirmación de guardado.
- Una corrección posterior conserva el valor anterior, el nuevo valor, la hora y quién hizo el cambio.

### RF-07 — Consulta e informes

- Administración puede consultar conteos por fecha, periodo y culto.
- Muestra totales por culto y un total agregado para el periodo seleccionado.
- Presenta quién registró cada conteo y el estado de sincronización.
- Los informes deben distinguir datos pendientes, sincronizados y con conflicto; no presentar como sincronizados los que no han sido confirmados por el servidor.

### RF-08 — Historial y auditoría

- El historial de asistencia conserva fecha, culto, total, registrador y estado de sincronización.
- La auditoría administrativa registra al menos: acción, entidad afectada, valores anteriores/nuevos cuando aplique, hora y usuario administrativo local.
- Las ediciones y desactivaciones no deben eliminar el rastro histórico.
- Si el reloj del dispositivo puede haber cambiado, conservar también la marca de tiempo recibida por el servidor al sincronizar.

### RF-09 — Sincronización Supabase

- Toda modificación se guarda primero en la base local.
- Una cola local durable conserva las operaciones pendientes aun después de cerrar y volver a abrir la app o reiniciar el dispositivo.
- La app intenta sincronizar cuando detecta conectividad, al abrir y mediante tareas de fondo oportunistas del sistema.
- Cada operación usa un identificador estable para que los reintentos no creen duplicados.
- Solo marca un dato como sincronizado tras recibir confirmación válida de Supabase.
- Si falla la red o el servidor, mantiene intacto el dato local, lo muestra como pendiente/error y reintenta más tarde.
- Si dos dispositivos editaron sin conexión el mismo culto/ocurrencia, no sumar ni sobrescribir silenciosamente: marcar conflicto, conservar ambas versiones y pedir resolución administrativa.
- Las tareas de fondo de iOS/Android no garantizan ejecución inmediata ni una hora exacta; al abrir la app se reintentan pendientes.

### RF-10 — Configuración de backend

- El proyecto se conectará a Supabase usando su URL y clave pública apropiada para cliente móvil, configuradas fuera del código fuente.
- Nunca incluir una clave `service_role` ni otra credencial privilegiada en el APK/IPA o en el repositorio.
- Antes de producción, verificar políticas RLS y autorización para cada tabla/operación.
- El PIN local por sí solo no autentica solicitudes a Supabase. El agente debe validar un mecanismo de autorización remota seguro sin convertir el flujo de recepción en un inicio de sesión individual. Si esto requiere una decisión/cuenta del dueño, detener la publicación y solicitarla.

## 6. Requisitos no funcionales (RNF)

### RNF-01 — Operación sin conexión

- Se debe poder configurar, consultar y registrar asistencia sin internet una vez instalada y configurada la app.
- Cerrar y volver a abrir la aplicación no debe perder los datos locales guardados.
- La interfaz debe mostrar claramente cuándo hay registros pendientes de sincronización.

### RNF-02 — Integridad y tolerancia a fallos

- Fallos de red, cierres inesperados y reintentos no deben perder ni duplicar registros.
- Las escrituras locales y la actualización de su cola de sincronización deben ser transaccionales.
- Las migraciones de base de datos deben preservar datos de versiones anteriores.
- No se debe mostrar un mensaje de éxito de sincronización sin acuse del servidor.

### RNF-03 — Seguridad y privacidad

- Guardar únicamente los datos necesarios para contar asistencia; no almacenar nombres de asistentes.
- Proteger la base local y los mecanismos de recuperación con prácticas adecuadas a la plataforma.
- Aplicar mínimo privilegio y RLS en Supabase.
- No registrar PIN, código de recuperación ni credenciales en logs.
- Nunca incluir secretos privilegiados en el cliente móvil.

### RNF-04 — Usabilidad

- Toda la interfaz debe estar en español y usar textos comprensibles para personal no técnico.
- La ruta normal de recepción debe requerir pocos pasos: elegir culto, elegir registrador, ingresar total y guardar.
- Los estados de guardado local, sincronización y error deben distinguirse visualmente.
- Los formularios deben validar campos requeridos, fechas, horas y conteos no negativos.

### RNF-05 — Compatibilidad

- Mantener una sola base de código multiplataforma en Flutter, con adaptaciones nativas donde el sistema las requiera.
- Verificar instalación y operación en Android y iOS soportados por la versión de Flutter elegida.
- La distribución iOS requiere firma y herramientas de Apple; no se puede entregar como APK.

### RNF-06 — Mantenibilidad

- Separar interfaz, dominio, almacenamiento local y sincronización.
- Probar reglas de conteo, conflictos y reintentos sin depender de una conexión real.
- Documentar configuración local, migraciones, variables y pasos de compilación.

## 7. Restricciones e integraciones (RI)

- **RI-01:** aplicación móvil Flutter; Android se entrega como APK y iOS como compilación iOS firmada.
- **RI-02:** SQLite local es la fuente inmediata de persistencia; Supabase es el destino de sincronización cuando está disponible.
- **RI-03:** no depender de internet para registrar o consultar conteos guardados localmente.
- **RI-04:** no habrá credenciales ni datos de conexión privilegiados incrustados en el código distribuido.
- **RI-05:** el dueño proporciona la configuración/cuenta del proyecto Supabase y los accesos necesarios por un canal seguro; el agente implementa la integración, el esquema y las políticas acordadas.
- **RI-06:** el dueño proporciona cuenta/herramientas de Apple y firma si desea distribuir en iPhone. Un APK Android no se instala en iPhone.
- **RI-07:** los sistemas operativos pueden posponer tareas en segundo plano. La sincronización al abrir es el respaldo obligatorio; la app no puede asegurar ejecución con la aplicación cerrada en un momento específico.
- **RI-08:** no subir una versión a producción hasta revisar el modelo de autorización remota y las políticas RLS.

## 8. Modelo de datos propuesto

Los nombres son orientativos; el agente puede ajustarlos manteniendo las reglas e identificadores estables.

- **Operador/usuario de recepción:** ID local estable, nombre, activo/inactivo, marcas de creación y actualización.
- **Culto:** ID, nombre, regla de fecha/recurrencia, hora, responsable, activo/inactivo y marcas de auditoría.
- **Ocurrencia de culto:** ID estable para una fecha/hora concreta derivada del calendario; clave para evitar duplicados.
- **Registro de asistencia:** ID, ocurrencia, total entero, registrador, timestamps local/servidor, revisión y estado de sincronización.
- **Evento de auditoría:** ID, actor local, entidad, acción, valores relevantes y fecha.
- **Operación pendiente:** ID idempotente, tipo de operación, referencia a entidad, payload mínimo, intentos y error/acuse más reciente.

El esquema remoto debe permitir identificar de forma única una ocurrencia y aplicar operaciones idempotentes. Si hay una edición concurrente, registrar conflicto en vez de resolver con “última escritura gana” sin aviso.

## 9. Arquitectura sugerida

1. **Flutter/Dart:** interfaz y lógica de aplicación multiplataforma.
2. **SQLite local:** persistencia offline y cola de sincronización en transacciones.
3. **Repositorios:** interfaces para servicios, operadores, asistencia e historial; la interfaz no accede directamente a SQLite ni a Supabase.
4. **Sincronizador:** trabajador que lee operaciones pendientes, envía con IDs idempotentes, actualiza acuses y conserva fallos para reintento.
5. **Tareas de fondo nativas:** usar mecanismos compatibles de Android/iOS para intentar sincronización; siempre tratar la ejecución como oportunista.
6. **Supabase:** base de datos y políticas RLS; validar primero autorización remota, restricciones únicas y estrategia de conflicto.

No añadir dependencias de pago ni enviar telemetría.

## 10. Criterios de aceptación

1. En instalación limpia, no aparecen días, cultos ni nombres inventados; administración puede configurarlos.
2. Recepción puede seleccionar un culto del día, ver su responsable, seleccionar quién registra y guardar un total.
3. Tras guardar en modo avión, cerrar la app, reiniciar el dispositivo y abrirla, el total sigue visible y pendiente.
4. Al recuperar internet, el dato se sincroniza cuando el sistema permita el trabajo; al abrir la app se fuerza un nuevo intento.
5. Varios reintentos no producen registros duplicados.
6. Si el servidor no confirma la operación, la app conserva el dato local y no lo etiqueta como sincronizado.
7. Dos cambios offline incompatibles se muestran como conflicto sin perder ninguna versión.
8. Administración consulta historial y totales, identifica al registrador y ve auditoría de correcciones.
9. Olvidar el PIN puede recuperarse con el código; perder ambos no borra los datos.
10. No hay clave privilegiada dentro de APK/IPA ni políticas remotas que expongan/modifiquen datos sin autorización verificada.
11. Se genera e instala el APK en Android y se verifica la compilación/firma iOS en un entorno macOS con los accesos de Apple necesarios.

## 11. Plan de trabajo con Scrum

Trabajar en incrementos revisables, con backlog priorizado y criterios de aceptación por historia. Al inicio de cada sprint, acordar objetivo y seleccionar historias; al cierre, demostrar el incremento y registrar decisiones, bloqueos y retrospectiva. No se fijan estimaciones ni fechas en este documento.

### Épica A — Requisitos y cimientos

- **HU-A1:** Como dueño, quiero requisitos y reglas verificables para que el agente implemente exactamente el alcance acordado.
- **HU-A2:** Como equipo, queremos base Flutter Android/iOS y estructura modular para desarrollar y probar incrementos.
- **Salida:** configuración del proyecto, guía de ejecución y pruebas iniciales.

### Épica B — Operación offline y administración

- **HU-B1:** Como administrador, quiero configurar PIN y código de recuperación para proteger la sección administrativa.
- **HU-B2:** Como administrador, quiero mantener nombres de recepción para que solo aparezcan personas activas al registrar.
- **HU-B3:** Como administrador, quiero crear cultos regulares y especiales con su horario y responsable.
- **HU-B4:** Como recepción, quiero contar y guardar asistentes sin conexión sin perder el dato al cerrar la app.
- **Salida:** flujos locales completos, almacenamiento y auditoría básica.

### Épica C — Historial e informes

- **HU-C1:** Como administrador, quiero consultar asistencia por culto/periodo para visualizar resultados.
- **HU-C2:** Como administrador, quiero saber quién registró y qué se corrigió para mantener trazabilidad.
- **Salida:** filtros, agregados e historial auditado.

### Épica D — Sincronización

- **HU-D1:** Como usuario, quiero que registros offline se envíen cuando haya conectividad para mantener una copia remota.
- **HU-D2:** Como administrador, quiero ver pendientes, errores y conflictos para no confundirlos con datos confirmados.
- **HU-D3:** Como dueño, quiero autorización remota y RLS verificadas para no publicar una base accesible sin control.
- **Salida:** Supabase configurado, cola durable, reintentos y pruebas de conectividad/conflicto.

### Épica E — Entrega móvil

- **HU-E1:** Como dueño, quiero un APK verificable para instalar en Android.
- **HU-E2:** Como dueño, quiero una compilación iOS firmada con mi cuenta Apple para distribuirla en iPhone.
- **Salida:** builds, lista de pasos del dueño, guía de instalación y resultados de pruebas.

### Definición de terminado (DoD)

- Criterios de aceptación de la historia cubiertos.
- Pruebas unitarias y de integración pertinentes aprobadas.
- Flujos offline, errores y estados visibles comprobados.
- Sin secretos ni claves privilegiadas en código, logs o artefactos.
- Build pertinente generado y probado en dispositivo/emulador compatible.
- Documentación de instalación/configuración actualizada y el dueño informado de bloqueos externos.

## 12. Trabajo que requiere al dueño

- Crear/proveer el proyecto Supabase y compartir URL/clave de cliente por un método seguro aprobado. **No compartir ni incluir una clave `service_role` en la app.**
- Tomar decisiones o proporcionar cuenta/accesos si la estrategia segura de autorización remota no puede cerrarse solo con la configuración del proyecto.
- Proveer cuenta y entorno Apple/macOS para firma y distribución en iPhone.
- Probar la experiencia real de recepción/administración y aprobar textos/diseño cuando haya un incremento instalable.

El agente debe encargarse de la aplicación, almacenamiento, esquema/migraciones, integración, pruebas, compilaciones posibles en el entorno disponible y documentación técnica. Debe detener la publicación —no inventar secretos o permisos— si faltan accesos externos imprescindibles.

## 13. Riesgos y mitigaciones

| Riesgo | Mitigación |
|---|---|
| Android/iOS difieren en ejecución en segundo plano | Persistir operaciones localmente; usar tareas oportunistas y reintentar al abrir; mostrar el estado real. |
| Pérdida de red durante una escritura | Guardar localmente primero, usar cola durable y confirmar solo después del acuse remoto. |
| Reintentos crean duplicados | IDs estables, restricciones únicas e idempotencia en el servidor. |
| Edición del mismo culto desde dos dispositivos offline | Conservar versiones y pedir resolución; nunca sobrescribir o sumar silenciosamente. |
| PIN local no autoriza solicitudes Supabase | Resolver y probar autenticación/RLS antes de producción; prohibir claves privilegiadas en el cliente. |
| Usuario pierde PIN y código | No borrar ni restablecer datos automáticamente; pedir intervención del dueño. |
| Falta firma/herramientas iOS | Documentar requisito Apple/macOS y separar APK Android de la entrega iOS. |
