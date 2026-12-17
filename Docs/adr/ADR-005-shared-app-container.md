# ADR-005: Módulo `app-shared` para el contenedor de dependencias

- **Estado:** aceptado
- **Fecha:** 2026-12-17

## Contexto

El plan propone `app-mobile/` y `app-tv/` separados. Ambas apps necesitan el mismo grafo de
repositorios (Jellyfin, sesiones, ajustes, playback). Duplicarlo invita a divergencias.

## Decisión

- `app-shared` es una biblioteca Android con `AppContainer` (inyección manual) y la clase
  base `ThisFrameApplication`.
- `app-mobile` y `app-tv` solo declaran su `Application`, actividad, navegación y UI.
- `AppContainer(context, isTv)` ajusta el nombre del dispositivo enviado a Jellyfin.

## Consecuencias

- Una sola fuente de cableado; los tests de integración pueden montar el contenedor.
- Pequeña desviación respecto a la estructura propuesta en el plan, documentada aquí.
- Si se adopta Hilt/Koin más adelante, este módulo es el punto de migración.
