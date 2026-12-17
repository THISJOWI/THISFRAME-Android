# Arquitectura Android

## Principios

1. **Jellyfin es la fuente de verdad** de usuario, biblioteca, progreso, favoritos y listas. ThisFrame no tiene backend propio (ADR-002).
2. **UI nativa por plataforma**: Material 3 en móvil/tablet; UI de sala con foco DPAD en TV. No se imita Liquid Glass (ADR-001).
3. **Contratos compartidos, no widgets compartidos**: modelos, reglas y errores viven en módulos puros; cada plataforma compone su interfaz.
4. **Secretos cifrados**: los tokens nunca tocan DataStore en claro, logs ni estado guardado (ADR-004).

## Capas

```
app-mobile / app-tv        entrada, navegación, tema por plataforma
        │
feature/*                  pantallas + ViewModels (Compose)
        │
core/design-system         tokens de marca y componentes
        │
playback/api ── playback/media3      contratos de reproductor / Media3
        │
data/jellyfin ── data/local          Jellyfin API / sesiones y ajustes
        │
core/domain ── core/model           reglas puras, DTOs y modelos
        │
core/network                        Ktor, errores tipados, logs redactados
```

`app-shared` cablea el grafo de dependencias para ambas apps (ADR-005).

## Flujo de datos

- Entrada: `JellyfinApi` (Ktor) devuelve DTOs de `core:model`.
- `data/jellyfin` mapea DTOs a modelos de `core:domain` y aplica sesión activa.
- `feature/*` observa `Outcome<T>` desde ViewModels (`StateFlow`) y renderiza estados
  de carga, error y contenido.
- Acciones (favorito, visto, progreso) se envían a Jellyfin y se confirman por API;
  no se asume un cambio remoto hasta recibir respuesta.

## Reproducción

```
PlaybackInfo (perfil de dispositivo)
   → direct play / direct stream / transcode
   → Media3 (ExoPlayer)
   → reporte /Sessions/Playing{,/Progress,/Stopped}
```

El perfil de dispositivo es conservador y debe validarse en hardware real. La matriz
pendiente está en `Docs/qa/PLAYBACK_MATRIX.md`.

## Sesiones

- `SessionStorage` (dominio) oculta la implementación.
- `SecureSessionStore` cifra el blob JSON de servidores con AES/GCM y una clave del
  Android Keystore; solo guarda en claro el id del servidor activo.
- Cada servidor conserva su propio token; no se replican tokens entre dispositivos.

## Errores

`AppError` no contiene texto de usuario. La UI traduce con `userMessage()` en
`core:design-system`. `core:network` mapea excepciones de Ktor/IO a errores tipados.

## Reglas puras

`ServerUrlValidator`, `ResumePolicy`, `ContinueWatchingPolicy`,
`PlaybackProgressPolicy` y `EpisodeLabel` no dependen de Android: son las candidatas
naturales a KMP si el spike lo valida.
