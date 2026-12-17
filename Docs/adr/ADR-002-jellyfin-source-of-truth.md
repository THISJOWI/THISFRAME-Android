# ADR-002: Jellyfin es la fuente de verdad

- **Estado:** aceptado
- **Fecha:** 2026-12-17

## Contexto

ThisFrame no tiene backend de cuentas propio. La biblioteca, el progreso, los favoritos y
las listas ya existen en Jellyfin del usuario.

## Decisión

- Autenticarse con el usuario Jellyfin; no hay "cuenta ThisFrame".
- Las mutaciones (favorito, visto, progreso) se envían y confirman contra Jellyfin.
- Las preferencias de interfaz y reproducción son locales al dispositivo hasta que exista
  un servicio de sincronización diseñado y aprobado.
- La continuidad entre Apple/Android/TV funciona solo con el mismo servidor y usuario.

## Consecuencias

- No se promete sincronización global de preferencias.
- Las acciones offline se limitan a lo idempotente o verificable; se consulta el estado
  antes de reintentar.
- Si en el futuro se añade backend propio (pairing, sync), será una decisión separada con
  su propio ADR, coste, seguridad y privacidad.
