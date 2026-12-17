#!/usr/bin/env bash
# Lanzador de ThisFrame Android para móvil, TV, Fire TV y emuladores.
# Uso: scripts/run.sh help

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

usage() {
  cat <<'EOF'
Uso: scripts/run.sh <comando> [opciones] [argumentos]

Comandos:
  list                         Lista dispositivos conectados y emuladores (AVD)
  mobile                       Compila, instala y abre la app móvil
  tv                           Compila, instala y abre la app de TV
  build   mobile|tv            Solo compila el APK (assemble)
  install mobile|tv            Instala el APK en el dispositivo (compila si falta)
  launch  mobile|tv            Abre la app ya instalada
  logs    mobile|tv            Sigue el logcat del proceso de la app
  shell   mobile|tv            Abre una shell en el dispositivo
  uninstall mobile|tv          Desinstala la app del dispositivo
  emulator [phone|tv|AVD]       Arranca un emulador (crea los AVD con setup-emulators.sh)
  stop                         Apaga los emuladores en ejecución
  connect <ip[:puerto]>        Conecta un dispositivo por red (Fire TV, etc.)
  pair <ip:puerto> <codigo>     Empareja por red (Fire TV / Android 11+)
  disconnect [serial]          Desconecta dispositivos de red
  doctor                       Comprueba SDK, adb, emulador, JDK y módulos
  menu                         Menú interactivo para elegir dispositivo
  help                         Muestra esta ayuda

Opciones:
  -d, --device SERIAL          Usa un dispositivo concreto (ver 'list')
  -r, --release                Usa la variante release en vez de debug

Ejemplos:
  scripts/setup-emulators.sh
  scripts/run.sh emulator phone && scripts/run.sh mobile
  scripts/run.sh emulator tv && scripts/run.sh tv
  scripts/run.sh connect 192.168.1.50:5555
  scripts/run.sh mobile --device emulator-5554
EOF
}

cmd_list() {
  require_adb
  "$ADB" start-server >/dev/null 2>&1 || true

  printf '%s\n' "${C_BOLD}Dispositivos conectados${C_RESET}"
  local raw serial state
  raw="$(adb_devices_raw)"
  if [ -z "$raw" ]; then
    printf '  (ninguno)\n'
  else
    printf '%s\n' "$raw" | while read -r serial state; do
      if [ "$state" = "device" ]; then
        printf '  %-22s %s  %s\n' "$serial" "$(device_label "$serial")" "${C_GREEN}listo${C_RESET}"
      else
        printf '  %-22s %s  %s\n' "$serial" "-" "${C_YELLOW}$state${C_RESET}"
      fi
    done
  fi

  printf '\n%s\n' "${C_BOLD}Emuladores (AVD)${C_RESET}"
  if [ -x "$EMULATOR" ]; then
    local avds
    avds="$("$EMULATOR" -list-avds 2>/dev/null || true)"
    if [ -z "$avds" ]; then
      printf '  (ninguno; ejecuta scripts/setup-emulators.sh)\n'
    else
      printf '%s\n' "$avds" | sed 's/^/  /'
    fi
  else
    printf '  (el paquete emulator no está instalado; ejecuta scripts/setup-emulators.sh)\n'
  fi
}

resolve_launcher() {
  local serial="$1" app_id="$2" category="$3" comp
  comp="$("$ADB" -s "$serial" shell cmd package resolve-activity --brief \
    -a android.intent.action.MAIN -c "$category" "$app_id" 2>/dev/null | tr -d '\r' | tail -n1)"
  case "$comp" in
    */*) printf '%s' "$comp"; return 0 ;;
  esac
  comp="$("$ADB" -s "$serial" shell pm resolve-activity --brief \
    -a android.intent.action.MAIN -c "$category" "$app_id" 2>/dev/null | tr -d '\r' | tail -n1)"
  case "$comp" in
    */*) printf '%s' "$comp"; return 0 ;;
  esac
  return 1
}

launch_app() {
  local kind="$1" serial="$2" app_id comp category
  app_id="$(app_id_for "$kind")"
  if ! app_installed "$serial" "$app_id"; then
    warn "La app $app_id no está instalada en $serial."
    return 1
  fi
  comp=""
  for category in android.intent.category.LEANBACK_LAUNCHER android.intent.category.LAUNCHER; do
    if comp="$(resolve_launcher "$serial" "$app_id" "$category")"; then
      break
    fi
    comp=""
  done
  if [ -n "$comp" ]; then
    info "Abriendo $comp"
    "$ADB" -s "$serial" shell am start -n "$comp" >/dev/null
  else
    info "Abriendo $app_id"
    "$ADB" -s "$serial" shell monkey -p "$app_id" -c android.intent.category.LAUNCHER 1 >/dev/null
  fi
}

cmd_run() {
  local kind="$1" module serial apk task
  module="$(module_for "$kind")"
  serial="$(pick_device "$kind" "$DEVICE")"
  info "Destino: ${C_BOLD}$kind${C_RESET} → $serial ($(device_label "$serial"))"

  if [ -d "$ROOT_DIR/$module" ]; then
    task="assemble$(variant_cap "$VARIANT")"
    info "Compilando :$module:$task"
    gradle_run ":$module:$task"
    apk="$(find_apk "$module" "$VARIANT" || true)"
    [ -n "$apk" ] || die "No se generó ningún APK en $module/build/outputs/apk/$VARIANT."
    info "Instalando $(basename "$apk") en $serial"
    "$ADB" -s "$serial" install -r -t "$apk" >/dev/null || die "Falló la instalación del APK."
  else
    warn "El módulo :$module todavía no existe en el repositorio."
    if ! app_installed "$serial" "$(app_id_for "$kind")"; then
      warn "Además, $(app_id_for "$kind") no está instalado en $serial."
      warn "Cuando se cree $module/, este script compilará, instalará y abrirá la app automáticamente."
      return 1
    fi
    warn "Se abrirá la versión ya instalada de $(app_id_for "$kind")."
  fi

  launch_app "$kind" "$serial"
}

cmd_build() {
  local kind="$1" module task
  module="$(module_for "$kind")"
  [ -d "$ROOT_DIR/$module" ] || die "El módulo :$module todavía no existe en el repositorio."
  task="assemble$(variant_cap "$VARIANT")"
  info "Compilando :$module:$task"
  gradle_run ":$module:$task"
  ok "APK generado en $module/build/outputs/apk/$VARIANT/"
}

cmd_install() {
  local kind="$1" module serial apk
  module="$(module_for "$kind")"
  serial="$(pick_device "$kind" "$DEVICE")"
  apk="$(find_apk "$module" "$VARIANT" || true)"
  if [ -z "$apk" ]; then
    [ -d "$ROOT_DIR/$module" ] || die "El módulo :$module todavía no existe en el repositorio."
    info "No hay APK compilado; compilando ..."
    gradle_run ":$module:assemble$(variant_cap "$VARIANT")"
    apk="$(find_apk "$module" "$VARIANT" || true)"
    [ -n "$apk" ] || die "No se generó ningún APK."
  fi
  info "Instalando $(basename "$apk") en $serial"
  "$ADB" -s "$serial" install -r -t "$apk" >/dev/null
  ok "Instalado en $serial."
}

cmd_launch() {
  local kind="$1" serial
  module_for "$kind" >/dev/null
  serial="$(pick_device "$kind" "$DEVICE")"
  launch_app "$kind" "$serial"
}

cmd_logs() {
  local kind="$1" serial app_id pid
  module_for "$kind" >/dev/null
  serial="$(pick_device "$kind" "$DEVICE")"
  app_id="$(app_id_for "$kind")"
  pid="$("$ADB" -s "$serial" shell pidof -s "$app_id" 2>/dev/null | tr -d '\r' || true)"
  if [ -z "$pid" ]; then
    pid="$("$ADB" -s "$serial" shell ps -A 2>/dev/null | tr -d '\r' \
      | awk -v app="$app_id" '$NF==app { print $2; exit }' || true)"
  fi
  if [ -n "$pid" ]; then
    info "logcat de $app_id (pid $pid) en $serial. Ctrl+C para salir."
    exec "$ADB" -s "$serial" logcat --pid="$pid"
  fi
  warn "La app no está en ejecución; mostrando logcat general. Ctrl+C para salir."
  exec "$ADB" -s "$serial" logcat
}

cmd_shell() {
  local kind="$1" serial
  module_for "$kind" >/dev/null
  serial="$(pick_device "$kind" "$DEVICE")"
  info "Shell en $serial (escribe 'exit' para salir)"
  exec "$ADB" -s "$serial" shell
}

cmd_uninstall() {
  local kind="$1" serial app_id
  module_for "$kind" >/dev/null
  serial="$(pick_device "$kind" "$DEVICE")"
  app_id="$(app_id_for "$kind")"
  if "$ADB" -s "$serial" uninstall "$app_id" >/dev/null 2>&1; then
    ok "Desinstalado $app_id de $serial"
  else
    warn "$app_id no estaba instalado en $serial"
  fi
}

cmd_emulator() {
  local kind="$1" avd before serial candidate i target_cmd
  case "$kind" in
    phone|mobile) avd="thisframe-phone" ;;
    tv)           avd="thisframe-tv" ;;
    *)            avd="$kind" ;;
  esac
  [ -x "$EMULATOR" ] || die "El paquete 'emulator' no está instalado. Ejecuta scripts/setup-emulators.sh"
  "$EMULATOR" -list-avds 2>/dev/null | grep -qx "$avd" \
    || die "No existe el AVD '$avd'. Ejecuta scripts/setup-emulators.sh para crearlo."

  require_adb
  before="$(adb_serials)"
  info "Arrancando emulador '$avd' ..."
  nohup "$EMULATOR" -avd "$avd" -netdelay none -netspeed full >/dev/null 2>&1 &
  disown 2>/dev/null || true

  info "Esperando a que aparezca el dispositivo (puede tardar en el primer arranque) ..."
  serial=""
  i=0
  while [ "$i" -lt "${WAIT_DEVICE_SECS:-300}" ]; do
    for candidate in $(adb_serials); do
      if ! printf '%s\n' "$before" | grep -qx "$candidate"; then
        serial="$candidate"
        break 2
      fi
    done
    sleep 2
    i=$((i + 2))
  done
  [ -n "$serial" ] || die "El emulador no apareció a tiempo. Revisa su salida ejecutándolo a mano: $EMULATOR -avd $avd"

  info "Esperando el arranque completo de $serial ..."
  i=0
  while [ "$i" -lt "${WAIT_BOOT_SECS:-300}" ]; do
    [ "$(device_prop "$serial" sys.boot_completed)" = "1" ] && break
    sleep 2
    i=$((i + 2))
  done
  [ "$(device_prop "$serial" sys.boot_completed)" = "1" ] \
    || die "El emulador $serial no terminó de arrancar a tiempo."
  ok "Emulador listo: $serial ($(device_label "$serial"))"

  case "$kind" in
    tv) target_cmd="tv" ;;
    *)  target_cmd="mobile" ;;
  esac
  printf 'Ahora puedes ejecutar: scripts/run.sh %s\n' "$target_cmd"
}

cmd_stop() {
  require_adb
  local serial found=""
  for serial in $(adb_serials); do
    case "$serial" in
      emulator-*)
        info "Deteniendo $serial"
        "$ADB" -s "$serial" emu kill >/dev/null 2>&1 || true
        found="1"
        ;;
    esac
  done
  [ -n "$found" ] || warn "No hay emuladores en ejecución."
}

cmd_connect() {
  local target="$1"
  case "$target" in
    *:*) ;;
    *) target="$target:5555" ;;
  esac
  require_adb
  info "Conectando a $target ..."
  "$ADB" connect "$target" || die "No se pudo conectar a $target."
  printf '\n'
  cmd_list
}

cmd_pair() {
  local target code
  target="$(printf '%s' "$1" | awk '{print $1}')"
  code="$(printf '%s' "$1" | awk '{print $2}')"
  [ -n "$target" ] && [ -n "$code" ] || die "Uso: scripts/run.sh pair <ip:puerto> <codigo>"
  require_adb
  info "Emparejando con $target ..."
  "$ADB" pair "$target" "$code"
  printf '\n%s\n' "Si fue correcto, conecta con: scripts/run.sh connect <ip:puerto-de-conexion>"
}

cmd_disconnect() {
  require_adb
  if [ -n "${1:-}" ]; then
    "$ADB" disconnect "$1"
  else
    "$ADB" disconnect
  fi
}

cmd_doctor() {
  info "SDK de Android: $SDK_DIR"
  if [ -x "$ADB" ]; then ok "adb: $ADB"; else warn "adb no encontrado en $ADB"; fi
  if [ -x "$EMULATOR" ]; then ok "emulador: $EMULATOR"; else warn "emulador no instalado (scripts/setup-emulators.sh)"; fi
  if command -v java >/dev/null 2>&1; then
    ok "java: $(java -version 2>&1 | head -n1)"
  else
    warn "java no encontrado (se necesita JDK 17 para Gradle)"
  fi
  if [ -x "$ROOT_DIR/gradlew" ]; then ok "gradlew presente"; else warn "gradlew no encontrado"; fi
  local module
  for module in app-mobile app-tv; do
    if [ -d "$ROOT_DIR/$module" ]; then
      ok "módulo $module (id: $(app_id_for "${module#app-}"))"
    else
      warn "módulo $module todavía no existe"
    fi
  done
}

# --- Menú interactivo ---
count_devices_of_kind() {
  local kind="$1" serial n=0
  for serial in $(adb_serials); do
    if [ "$kind" = "tv" ]; then
      device_is_tv "$serial" && n=$((n + 1))
    else
      device_is_tv "$serial" || n=$((n + 1))
    fi
  done
  printf '%s' "$n"
}

menu_run_target() {
  local kind="$1" answer
  require_adb
  if [ "$(count_devices_of_kind "$kind")" -eq 0 ]; then
    warn "No hay dispositivos de tipo $kind conectados."
    printf '¿Arrancar el emulador correspondiente? [S/n]: '
    read -r answer || true
    case "$answer" in
      n|N|no|NO) return 0 ;;
    esac
    if [ "$kind" = "tv" ]; then cmd_emulator tv; else cmd_emulator phone; fi
  fi
  DEVICE=""
  cmd_run "$kind"
}

cmd_menu() {
  local opt
  printf '\n%s\n' "${C_BOLD}ThisFrame Android${C_RESET}"
  printf '%s\n' "¿Qué quieres ejecutar?"
  printf '%s\n' "  1) App móvil/tablet"
  printf '%s\n' "  2) App TV / Fire TV"
  printf '%s\n' "  3) Arrancar emulador de móvil"
  printf '%s\n' "  4) Arrancar emulador de TV"
  printf '%s\n' "  5) Ver dispositivos conectados"
  printf '%s\n' "  6) Salir"
  printf 'Opción [1-6]: '
  read -r opt || true
  case "$opt" in
    1) menu_run_target mobile ;;
    2) menu_run_target tv ;;
    3) cmd_emulator phone ;;
    4) cmd_emulator tv ;;
    5) cmd_list ;;
    6|q|Q|"") return 0 ;;
    *) warn "Opción no válida: '$opt'"; return 1 ;;
  esac
}

# --- Parseo de argumentos ---
DEVICE=""
VARIANT="debug"
CMD=""
ARGS=""
NO_ARGS=0
if [ $# -eq 0 ]; then NO_ARGS=1; fi
while [ $# -gt 0 ]; do
  case "$1" in
    -d|--device)
      [ $# -ge 2 ] || die "Falta el serial después de --device"
      DEVICE="$2"; shift 2 ;;
    -r|--release)
      VARIANT="release"; shift ;;
    -h|--help)
      CMD="help"; shift ;;
    *)
      if [ -z "$CMD" ]; then CMD="$1"; else ARGS="$ARGS $1"; fi
      shift ;;
  esac
done
[ -n "$CMD" ] || CMD="help"
if [ "$CMD" = "help" ] && [ "$NO_ARGS" -eq 1 ] && [ -t 0 ] && [ -t 1 ]; then
  CMD="menu"
fi
ARGS="${ARGS# }"

case "$CMD" in
  help)         usage ;;
  menu|choose)  cmd_menu ;;
  list|devices) cmd_list ;;
  mobile|phone) cmd_run mobile ;;
  tv|firetv|androidtv) cmd_run tv ;;
  build)        [ -n "$ARGS" ] || die "Uso: scripts/run.sh build mobile|tv"; cmd_build "$ARGS" ;;
  install)      [ -n "$ARGS" ] || die "Uso: scripts/run.sh install mobile|tv"; cmd_install "$ARGS" ;;
  launch)       [ -n "$ARGS" ] || die "Uso: scripts/run.sh launch mobile|tv"; cmd_launch "$ARGS" ;;
  logs)         cmd_logs "${ARGS:-mobile}" ;;
  shell)        cmd_shell "${ARGS:-mobile}" ;;
  uninstall)    cmd_uninstall "${ARGS:-mobile}" ;;
  emulator)     cmd_emulator "${ARGS:-phone}" ;;
  stop)         cmd_stop ;;
  connect)      [ -n "$ARGS" ] || die "Uso: scripts/run.sh connect <ip[:puerto]>"; cmd_connect "$ARGS" ;;
  pair)         [ -n "$ARGS" ] || die "Uso: scripts/run.sh pair <ip:puerto> <codigo>"; cmd_pair "$ARGS" ;;
  disconnect)   cmd_disconnect "$ARGS" ;;
  doctor)       cmd_doctor ;;
  *)
    warn "Comando desconocido: $CMD"
    printf '\n'
    usage
    exit 1
    ;;
esac
