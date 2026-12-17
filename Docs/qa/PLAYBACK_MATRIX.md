# Matriz de playback pendiente de hardware

El perfil de dispositivo de `PlaybackProfileFactory` es conservador. Ningún formato se
considera soportado hasta probarlo en hardware real con Media3.

## Dispositivos

| Grupo | Ejemplos | Estado |
|---|---|---|
| Móvil bajo | API 26–28, 2 GB | Pendiente |
| Móvil medio/alto | Pixel, Samsung | Pendiente |
| Tablet/plegable | varios anchos | Pendiente |
| Fire TV Stick | generación limitada | Pendiente |
| Fire TV 4K / Max | reciente | Pendiente |
| Android TV | caja antigua y reciente | Pendiente |

## Medios

| Dimensión | Casos | Resultado |
|---|---|---|
| Vídeo | H.264, H.265 8/10-bit, AV1, VP9 | Pendiente |
| Contenedor | MP4, MKV, TS, HLS, DASH | Pendiente |
| HDR | SDR, HDR10, HLG, Dolby Vision | Pendiente |
| Audio | AAC, AC3, EAC3, DTS, FLAC, Opus | Pendiente |
| Subtítulos | SRT, VTT, ASS, PGS, DVD | Pendiente |
| Red | LAN, remoto TLS, caída, transcode ocupado | Pendiente |

## Criterio de cierre

- Direct play, direct stream y transcode probados por familia de dispositivo.
- Posición y reanudación verificadas contra Jellyfin tras pausa, kill y reconexión.
- Sin ANR/crashes en el smoke.
- Actualizar `PlaybackProfileFactory` solo con evidencia de hardware.
