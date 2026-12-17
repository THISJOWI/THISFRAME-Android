# ADR-001: UI nativa por plataforma

- **Estado:** aceptado
- **Fecha:** 2026-12-17

## Contexto

El cliente Apple usa SwiftUI con patrones Apple (incluido Liquid Glass). Android y Fire TV
tienen convenciones distintas: Material 3 y navegación táctil/adaptativa en móvil; foco
DPAD, tipografía a distancia y navegación de sala en TV.

## Decisión

- Móvil/tablet: Jetpack Compose + Material 3 con el tema de marca ThisFrame.
- TV: Compose con una UI propia de televisión, foco visible y flujo por mando.
- Se comparten marca, tokens semánticos, modelos y reglas; no navegación ni widgets.

## Consecuencias

- No se reutiliza código SwiftUI.
- Más trabajo de UI por plataforma, pero cada una se siente nativa y accesible.
- La identidad visual vive en `core:design-system` y debe mantenerse sincronizada con
  los tokens de Apple (`MareaTheme`).
