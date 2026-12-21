# Instalación y uso

## Android (APK)

1. En este equipo, compilar:
   ```bash
   export PATH="$HOME/tools/flutter/bin:$PATH"
   export ANDROID_HOME="$HOME/tools/android-sdk"
   cd /home/elias/projects/app_iglesia
   flutter build apk --release
   ```
   El archivo queda en `build/app/outputs/flutter-apk/app-release.apk`.
   (También se puede generar por arquitectura con `--split-per-abi`.)
2. Copiar el APK al teléfono (cable, Bluetooth o almacenamiento) e instalarlo
   permitiendo "instalar apps de origen desconocido".
3. Al abrir por primera vez la app pide crear el **PIN de administración** y
   muestra el **código de recuperación** una sola vez. Guárdelo fuera del teléfono.
4. Abrir **Administración** (icono arriba a la derecha) → **Hermanos de recepción**
   y **Cultos** para configurar los datos iniciales. No viene nada precargado.
5. En recepción: elegir el día, tocar el culto, seleccionar quién registra,
   escribir el total y guardar.

### Firma

El APK de `--release` se firma con la clave de depuración salvo que se configure
un keystore propio. Para publicar en tiendas o actualizar sin desinstalar, crear
un keystore y un `android/key.properties` **fuera del repositorio** (nunca subir
claves). No hay claves en este repositorio.

## iPhone / iOS

No se puede entregar un APK para iPhone. Requiere:
- Un Mac con Xcode.
- Cuenta Apple Developer y firma (certificado + perfil).
- `flutter build ipa` y distribuir por TestFlight/App Store o Ad Hoc.

El proyecto iOS ya está generado en `ios/` con nombre visible "Asistencia Iglesia".
Esta tarea (T-011) queda pendiente de los accesos del dueño.

## Supabase (opcional hasta decidir autorización)

1. Aplicar `supabase/migrations/0001_init.sql` y `0002_sync_rpc.sql` con la CLI
   de Supabase (cuenta del dueño).
2. Decidir el mecanismo de autorización remota de `docs/supabase.md`.
3. En la app: Administración → Sincronización, pegar URL y clave pública (`anon`).
4. Mientras no haya conexión o configuración, todo funciona offline y los
   cambios aparecen como **Pendientes de sincronizar**.

## Recuperación de acceso

- ¿Olvidó el PIN? En la pantalla del PIN → "Olvidé mi PIN" → ingresar el código
  de recuperación → crear PIN nuevo (se genera un código nuevo).
- ¿Perdió PIN y código? La app no borra ni reinicia datos; muestra instrucciones
  para contactar al dueño. Los registros permanecen intactos en el dispositivo.
