# Scripts de desarrollo

Scripts para compilar, instalar y abrir ThisFrame en dispositivos Android reales,
emuladores y Amazon Fire TV. Funcionan en macOS y Linux con bash (en Windows, usa
WSL o Git Bash).

## Requisitos

- SDK de Android con `platform-tools`, `cmdline-tools`, una plataforma instalada
  y el JDK 17 para Gradle.
- `local.properties` con `sdk.dir=...` o la variable `ANDROID_HOME`/`ANDROID_SDK_ROOT`.

Comprueba el entorno con:

```sh
scripts/run.sh doctor
```

Si ejecutas el script sin argumentos en una terminal aparece un menú interactivo
para elegir qué dispositivo usar:

```sh
scripts/run.sh
```

## Emuladores (móvil y TV)

Instala el paquete `emulator` y las imágenes necesarias, y crea dos AVD:

```sh
scripts/setup-emulators.sh
```

Luego:

```sh
scripts/run.sh emulator phone   # arranca el emulador de móvil
scripts/run.sh mobile          # compila, instala y abre la app móvil

scripts/run.sh emulator tv      # arranca el emulador de Android TV
scripts/run.sh tv              # compila, instala y abre la app de TV
```

Puedes cambiar la API con `PHONE_API=34 TV_API=34 scripts/setup-emulators.sh`.

## Dispositivos físicos

Móvil/tablet por USB (con depuración USB activada):

```sh
scripts/run.sh list            # ver dispositivos conectados
scripts/run.sh mobile          # o --device <serial> si hay varios
```

Fire TV / Android TV por red:

```sh
# En el Fire TV: Ajustes > Mi Fire TV > Opciones de desarrollador > Depuración ADB
# y "Depurar por red".
scripts/run.sh connect 192.168.1.50:5555

# En Fire TV / Android 11+ hace falta emparejar antes (el puerto y el código
# aparecen en la pantalla de emparejamiento del dispositivo):
scripts/run.sh pair 192.168.1.50:37019 123456
scripts/run.sh connect 192.168.1.50:5555
```

## Comandos

| Comando | Qué hace |
|---|---|
| `list` | Dispositivos conectados y AVD disponibles |
| `mobile` / `tv` | Compila, instala y abre la app |
| `build mobile\|tv` | Solo compila el APK |
| `install mobile\|tv` | Instala (compila si falta) |
| `launch mobile\|tv` | Abre la app ya instalada |
| `logs mobile\|tv` | Logcat del proceso de la app |
| `shell mobile\|tv` | Shell del dispositivo |
| `uninstall mobile\|tv` | Desinstala la app |
| `emulator [phone\|tv\|AVD]` | Arranca un emulador |
| `stop` | Apaga los emuladores |
| `connect <ip[:puerto]>` | Conecta por red |
| `pair <ip:puerto> <codigo>` | Empareja por red |
| `disconnect [serial]` | Desconecta dispositivos de red |
| `doctor` | Diagnóstico del entorno |

Opciones comunes: `--device SERIAL` y `--release` (por defecto se usa `debug`).

## Notas

- Los scripts seleccionan el tipo de dispositivo automáticamente (TV por
  `ro.build.characteristics`/Leanback) y preguntan si hay varios conectados.
- Los módulos `app-mobile` y `app-tv` están declarados en `settings.gradle.kts`,
  pero todavía pueden no existir en el repositorio. Mientras falten, los scripts
  lo avisan y, si la app ya está instalada en el dispositivo, la abren igual.
- El `applicationId` se lee del `build.gradle.kts` del módulo; si el módulo no
  existe se asume `com.thisframe.mobile` / `com.thisframe.tv`.
