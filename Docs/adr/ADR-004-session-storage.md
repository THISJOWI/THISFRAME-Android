# ADR-004: Almacenamiento seguro de sesiones

- **Estado:** aceptado
- **Fecha:** 2026-12-17

## Contexto

Los tokens de Jellyfin dan acceso completo a la cuenta del usuario. Deben sobrevivir reinicios
sin persistirse en claro. El cliente Apple usa Keychain con un grupo compartido.

## Decisión

- Clave AES-256/GCM generada en el Android Keystore (no exportable).
- El blob JSON con todos los servidores/usuarios/tokens se cifra y se guarda en DataStore.
- Solo el id del servidor activo se guarda en claro.
- Cada servidor tiene su propio token; no se replican tokens entre dispositivos.
- Logs Ktor pasan por `RedactingLogger`, que enmascara `api_key`, `token`, `Authorization`, etc.

## Consecuencias

- Si la clave del Keystore se invalida, el blob no se puede descifrar: la app trata el
  resultado como "sin sesiones" y pide volver a iniciar sesión.
- `allowBackup=false` evita restaurar tokens en otro dispositivo.
- Las pruebas del cifrado requieren instrumentación Android; las reglas puras sí se prueban en JVM.
