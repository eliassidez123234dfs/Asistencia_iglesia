# Supabase — estado y decisión pendiente

## Qué está listo

- `supabase/migrations/0001_init.sql`: tablas, restricciones únicas para evitar duplicados y RLS **activado sin políticas**.
- La app guarda siempre primero en SQLite y usa IDs UUID generados en el teléfono (idempotencia).
- La URL y la clave pública (`anon`) se configuran **desde la app** (sección Administración → Sincronización), nunca en el código ni en el repositorio.

## Decisión pendiente del dueño (bloquea publicar)

`plan.md` RF-10 exige un mecanismo de autorización remota seguro. El PIN local no autentica
contra Supabase. Opciones (a decidir, no inventar):

1. **Supabase Anonymous Auth** + políticas RLS basadas en `auth.uid()` y en una tabla de
   dispositivos autorizados que la administración aprueba. Requiere activar Anonymous
   Sign-Ins en el proyecto.
2. **Token de dispositivo** emitido por el dueño/administrador y guardado en
   `flutter_secure_storage`, validado por una Edge Function con `service_role` solo en el
   servidor. La app nunca lleva `service_role`.
3. **Cuenta compartida de recepción** (email/contraseña única por iglesia) para obtener JWT,
   manteniendo la selección de hermano dentro de la app.

Mientras no se elija, la app funciona 100 % offline y muestra los datos como pendientes.
No se deben crear políticas `using (true)` ni incluir claves privilegiadas en el cliente.

## Cómo aplicar

```bash
# con la CLI de Supabase (gratuita) y sesión del dueño
supabase link --project-ref <ref>
supabase db push
```

Luego, en Administración → Sincronización, pegar URL y `anon key`.
