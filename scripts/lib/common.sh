#!/usr/bin/env bash
# Helpers compartidos por los scripts de desarrollo de ThisFrame Android.
# Compatible con bash 3.2 (el que trae macOS).

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# --- Salida con color (solo si es un terminal) ---
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
  C_RESET=$'\033[0m'
  C_BOLD=$'\033[1m'
  C_DIM=$'\033[2m'
  C_RED=$'\033[31m'
  C_GREEN=$'\033[32m'
  C_YELLOW=$'\033[33m'
  C_BLUE=$'\033[34m'
else
  C_RESET=""; C_BOLD=""; C_DIM=""; C_RED=""; C_GREEN=""; C_YELLOW=""; C_BLUE=""
fi

info() { printf '%s\n' "${C_BLUE}==>${C_RESET} $*"; }
ok()   { printf '%s\n' "${C_GREEN}ok:${C_RESET} $*"; }
warn() { printf '%s\n' "${C_YELLOW}aviso:${C_RESET} $*" >&2; }
die()  { printf '%s\n' "${C_RED}error:${C_RESET} $*" >&2; exit 1; }

# --- Localización del SDK de Android ---
detect_sdk() {
  if [ -n "${ANDROID_SDK_ROOT:-}" ] && [ -d "$ANDROID_SDK_ROOT" ]; then
    printf '%s' "$ANDROID_SDK_ROOT"; return 0
  fi
  if [ -n "${ANDROID_HOME:-}" ] && [ -d "$ANDROID_HOME" ]; then
    printf '%s' "$ANDROID_HOME"; return 0
  fi
  if [ -f "$ROOT_DIR/local.properties" ]; then
    local sdk
    sdk="$(sed -n 's/^sdk\.dir=//p' "$ROOT_DIR/local.properties" | head -n1)"
    if [ -n "$sdk" ] && [ -d "$sdk" ]; then
      printf '%s' "$sdk"; return 0
    fi
  fi
  return 1
}

SDK_DIR="$(detect_sdk || true)"
if [ -z "$SDK_DIR" ]; then
  die "No se encontró el SDK de Android. Define ANDROID_HOME o sdk.dir en local.properties."
fi
export ANDROID_HOME="$SDK_DIR"
export ANDROID_SDK_ROOT="$SDK_DIR"

ADB="$SDK_DIR/platform-tools/adb"
EMULATOR="$SDK_DIR/emulator/emulator"

require_adb() {
  [ -x "$ADB" ] || die "No se encontró adb en $ADB. Instala platform-tools (sdkmanager \"platform-tools\")."
}

# Lista seriales con estado (device, offline, unauthorized...).
adb_devices_raw() {
  require_adb
  "$ADB" devices 2>/dev/null \
    | awk 'NR>1 && NF>=2 && ($2=="device" || $2=="offline" || $2=="unauthorized")'
}

# Solo dispositivos listos para usar.
adb_serials() {
  adb_devices_raw | awk '$2=="device" { print $1 }'
}

device_prop() {
  local serial="$1" prop="$2"
  "$ADB" -s "$serial" shell getprop "$prop" 2>/dev/null | tr -d '\r' | head -n1
}

# ¿Es un dispositivo de TV (Android TV, Google TV o Fire TV)?
device_is_tv() {
  local serial="$1" chars features
  chars="$(device_prop "$serial" ro.build.characteristics)"
  case "$chars" in
    *tv*|*firetv*|*stick*|*box*) return 0 ;;
  esac
  features="$("$ADB" -s "$serial" shell pm list features 2>/dev/null | tr -d '\r')"
  case "$features" in
    *android.software.leanback*) return 0 ;;
  esac
  return 1
}

device_label() {
  local serial="$1" model api kind
  model="$(device_prop "$serial" ro.product.model)"
  api="$(device_prop "$serial" ro.build.version.sdk)"
  if device_is_tv "$serial"; then kind="TV"; else kind="móvil"; fi
  printf '%s (%s, API %s)' "${model:-$serial}" "$kind" "${api:-?}"
}

# --- Módulos y aplicación ---
module_for() {
  case "$1" in
    mobile) printf 'app-mobile' ;;
    tv)     printf 'app-tv' ;;
    *)      die "Tipo desconocido: '$1' (usa mobile o tv)" ;;
  esac
}

fallback_app_id() {
  case "$1" in
    mobile) printf 'com.thisframe.mobile' ;;
    tv)     printf 'com.thisframe.tv' ;;
  esac
}

# Lee applicationId (o namespace) del build.gradle.kts del módulo.
app_id_for() {
  local kind="$1" module file id
  module="$(module_for "$kind")"
  file="$ROOT_DIR/$module/build.gradle.kts"
  if [ -f "$file" ]; then
    id="$(sed -n 's/.*applicationId[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$file" | head -n1)"
    if [ -z "$id" ]; then
      id="$(sed -n 's/.*namespace[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$file" | head -n1)"
    fi
    if [ -n "$id" ]; then
      printf '%s' "$id"; return 0
    fi
  fi
  fallback_app_id "$kind"
}

app_installed() {
  local serial="$1" app_id="$2"
  "$ADB" -s "$serial" shell pm list packages 2>/dev/null \
    | tr -d '\r' | grep -qx "package:$app_id"
}

# --- Selección de dispositivo ---
# Uso: pick_device <mobile|tv> [serial]
# Imprime el serial elegido.
pick_device() {
  local kind="$1" explicit="${2:-}" serials matches serial count choice i
  require_adb

  if [ -n "$explicit" ]; then
    case "$explicit" in
      *:*)
        if ! adb_serials | grep -qx "$explicit"; then
          info "Conectando a $explicit ..."
          "$ADB" connect "$explicit" >/dev/null 2>&1 || true
        fi
        ;;
    esac
    if adb_serials | grep -qx "$explicit"; then
      printf '%s' "$explicit"; return 0
    fi
    die "El dispositivo '$explicit' no está conectado. Revisa 'scripts/run.sh list'."
  fi

  serials="$(adb_serials)"
  [ -n "$serials" ] || die "No hay dispositivos conectados. Enciende un emulador (scripts/run.sh emulator phone|tv) o conecta uno (scripts/run.sh connect <ip>)."

  matches=""
  for serial in $serials; do
    if [ "$kind" = "tv" ]; then
      device_is_tv "$serial" && matches="$matches $serial"
    else
      device_is_tv "$serial" || matches="$matches $serial"
    fi
  done

  # shellcheck disable=SC2086
  set -- $matches
  count=$#
  if [ "$count" -eq 0 ]; then
    die "No hay ningún dispositivo de tipo $kind conectado. Conectados: $(printf '%s ' $serials)"
  fi
  if [ "$count" -eq 1 ]; then
    printf '%s' "$1"; return 0
  fi

  if [ -t 0 ]; then
    printf '%s\n' "Varios dispositivos de tipo $kind:" >&2
    i=0
    for serial in $matches; do
      i=$((i + 1))
      printf '  %s) %s - %s\n' "$i" "$serial" "$(device_label "$serial")" >&2
    done
    printf 'Elige [1-%s]: ' "$i" >&2
    read choice
    case "$choice" in
      ''|*[!0-9]*) die "Opción no válida." ;;
    esac
    if [ "$choice" -lt 1 ] || [ "$choice" -gt "$i" ]; then
      die "Opción no válida."
    fi
    i=0
    for serial in $matches; do
      i=$((i + 1))
      if [ "$i" -eq "$choice" ]; then
        printf '%s' "$serial"; return 0
      fi
    done
  fi

  die "Hay varios dispositivos de tipo $kind. Usa --device SERIAL."
}

# --- Gradle / APK ---
gradle_run() {
  [ -x "$ROOT_DIR/gradlew" ] || die "No se encontró gradlew en $ROOT_DIR."
  ( cd "$ROOT_DIR" && ./gradlew "$@" )
}

variant_cap() {
  case "$1" in
    debug)   printf 'Debug' ;;
    release) printf 'Release' ;;
    *)       die "Variante desconocida: $1 (usa debug o release)" ;;
  esac
}

find_apk() {
  local module="$1" variant="$2" dir
  dir="$ROOT_DIR/$module/build/outputs/apk/$variant"
  [ -d "$dir" ] || return 1
  find "$dir" -maxdepth 1 -type f -name '*.apk' 2>/dev/null | head -n1
}
