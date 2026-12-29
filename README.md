# ThisFrame para Android y Fire TV

Cliente nativo de Jellyfin para Android (móvil/tablet) y televisores (Fire TV / Android TV).

Este directorio implementa el plan [`Docs/PLAN_EXPANSION_ANDROID_FIRE_TV.md`](Docs/PLAN_EXPANSION_ANDROID_FIRE_TV.md).

## Requisitos

- JDK 17–21 (probado con 21).
- Android SDK con `platforms;android-36` y `build-tools;36.0.0`.
- El SDK se localiza con `local.properties` (`sdk.dir=...`) o `ANDROID_HOME`.

```bash
brew install --cask android-commandlinetools
sdkmanager "platform-tools" "platforms;android-36" "build-tools;36.0.0"
```

## Compilar y probar

```bash
./gradlew :app-mobile:assembleDebug     # APK móvil
./gradlew :app-tv:assembleDebug         # APK TV
./gradlew test                         # pruebas unitarias JVM
./gradlew lint                         # lint Android (cuando esté configurado en CI)
```

Instalar en un dispositivo conectado:

```bash
adb install -r app-mobile/build/outputs/apk/debug/app-mobile-debug.apk
adb install -r app-tv/build/outputs/apk/debug/app-tv-debug.apk
```

## Estructura

```
app-mobile/            App móvil/tablet (Compose + Material 3, navegación inferior)
app-tv/                App TV (UI de sala, foco DPAD, Leanback launcher)
app-shared/            Contenedor de dependencias y arranque común
core/model/            DTOs Jellyfin, ticks, imágenes, fechas
core/domain/           Contratos de repositorio, errores, reglas puras
core/network/          Cliente HTTP Ktor, mapeo de errores, logs redactados
core/design-system/    Tokens de marca Marea y componentes Compose
data/jellyfin/         API Jellyfin, mapeo a dominio, perfiles de playback
data/local/            DataStore, Keystore, sesiones cifradas, ajustes
playback/api/          Contratos de reproductor y repositorio de playback
playback/media3/       Implementación ExoPlayer/Media3
feature/auth/          Conexión al servidor e inicio de sesión
feature/home/          Inicio y continuar viendo
feature/library/       Bibliotecas, orden y favoritos
feature/detail/        Detalle, temporadas/episodios, reparto
feature/search/        Búsqueda
feature/player/        Reproductor y controles
feature/settings/      Ajustes y cierre de sesión
```

## Estado

Base funcional del MVP: autenticación Jellyfin, biblioteca, inicio, detalle, búsqueda, reproducción
Media3 con reporte de progreso, ajustes y dos canales de app (móvil y TV). Pendiente de la matriz
de hardware real y del spike KMP descritos en el plan; no se prometen codecs sin probarlos.

Decisiones en [`Docs/adr/`](Docs/adr/) y matriz de medios en [`Docs/qa/`](Docs/qa/).

## Releases

El workflow [`.forgejo/workflows/release.yml`](.forgejo/workflows/release.yml) está pensado para
**Forgejo Actions** (Forgejo Runner): compila los APKs de móvil y TV con JDK 21 y Android SDK 36 y
publica automáticamente un Release vía la API REST de Forgejo con:

- `thisframe-mobile-<versión>.apk` y `thisframe-tv-<versión>.apk` (builds debug, sin firma).
- `thisframe-android-<tag>-source.zip` y `.tar.gz` con el código fuente del tag.
- `SHA256SUMS.txt` con los hashes de todos los artefactos.
- Notas generadas a partir de `git log` entre el tag anterior y el actual.

Se activa de dos formas:

```bash
git tag v0.1.0 && git push origin v0.1.0   # release por tag
```

O manualmente desde **Actions → Release → Run workflow**, indicando el tag (si no existe, se crea
apuntando al commit disparador). El tag debe seguir el formato `vX.Y.Z`.

Requisitos en Forgejo:

- El workflow usa `runs-on: nodo-01` con imagen `ubuntu:24.04`; cambia `runs-on` por la etiqueta de tu
  Forgejo Runner si registraste otra.
- Forgejo ignora la clave `permissions` en los workflows: hay que dar permiso de escritura al token de
  Actions en **Ajustes del repositorio → Actions → Permisos** para poder crear releases y subir adjuntos.
