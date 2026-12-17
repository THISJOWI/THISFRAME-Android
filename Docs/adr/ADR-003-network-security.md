# ADR-003: Política de red y tráfico en claro

- **Estado:** aceptado, revisar antes de publicar
- **Fecha:** 2026-12-17

## Contexto

Muchos servidores Jellyfin domésticos solo sirven HTTP en la LAN. Android bloquea tráfico
en claro por defecto desde API 28. Un servidor remoto sin TLS expone credenciales y tokens.

## Decisión

- `network_security_config.xml` permite cleartext porque el servidor lo elige el usuario.
- La pantalla de conexión avisa cuando la URL es `http://`:
  - en red privada/local, aviso informativo;
  - fuera de la red local, advertencia de que la contraseña viajaría sin protección.
- Se recomienda HTTPS y se soportan certificados del sistema.
- No se aceptan URLs con credenciales embebidas (`user:pass@host`).

## Consecuencias

- Cómodo para LAN; el usuario remoto debe usar HTTPS.
- Pendiente evaluar certificados autofirmados de Jellyfin (pinned trust) antes de release.
- Revisar la política de Google Play/Amazon en la fecha de envío.
