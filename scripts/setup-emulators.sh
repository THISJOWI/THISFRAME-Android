#!/usr/bin/env bash
# Instala el emulador de Android y crea AVDs de móvil y TV para ThisFrame.
# Uso: scripts/setup-emulators.sh
#
# Variables opcionales:
#   PHONE_API=36  TV_API=36  PHONE_AVD=thisframe-phone  TV_AVD=thisframe-tv

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

PHONE_API="${PHONE_API:-36}"
TV_API="${TV_API:-36}"
PHONE_AVD="${PHONE_AVD:-thisframe-phone}"
TV_AVD="${TV_AVD:-thisframe-tv}"

case "$(uname -m)" in
  arm64|aarch64) ABI="arm64-v8a" ;;
  *)             ABI="x86_64" ;;
esac

PHONE_IMAGE="system-images;android-${PHONE_API};google_apis;${ABI}"
TV_IMAGE="system-images;android-${TV_API};android-tv;${ABI}"

SDKMANAGER="$(command -v sdkmanager || true)"
AVDMANAGER="$(command -v avdmanager || true)"
[ -n "$SDKMANAGER" ] || die "No se encontró sdkmanager en el PATH (instala cmdline-tools)."
[ -n "$AVDMANAGER" ] || die "No se encontró avdmanager en el PATH (instala cmdline-tools)."

is_installed() {
  "$SDKMANAGER" --list_installed 2>/dev/null | grep -qF "$1"
}

install_pkg() {
  local pkg="$1"
  if is_installed "$pkg"; then
    ok "Ya instalado: $pkg"
    return 0
  fi
  info "Instalando $pkg ..."
  "$SDKMANAGER" "$pkg" || die "No se pudo instalar $pkg. Acepta licencias con: sdkmanager --licenses"
}

create_avd() {
  local name="$1" image="$2" device="$3"
  if "$AVDMANAGER" list avd 2>/dev/null | grep -q "Name: $name"; then
    ok "AVD '$name' ya existe"
    return 0
  fi
  info "Creando AVD '$name' ($image, perfil $device) ..."
  # avdmanager puede avisar de devices.xml ausentes en la imagen; verificamos después.
  printf 'no\n' | "$AVDMANAGER" create avd -n "$name" -k "$image" -d "$device" --force || true
  if "$AVDMANAGER" list avd 2>/dev/null | grep -q "Name: $name"; then
    ok "AVD '$name' creado"
  else
    die "No se pudo crear el AVD '$name' (¿aceptaste las licencias con sdkmanager --licenses?)."
  fi
}

info "ABI detectada: $ABI"
install_pkg "platform-tools"
install_pkg "emulator"
install_pkg "$PHONE_IMAGE"
install_pkg "$TV_IMAGE"

create_avd "$PHONE_AVD" "$PHONE_IMAGE" "medium_phone"
create_avd "$TV_AVD" "$TV_IMAGE" "tv_1080p"

printf '\n'
ok "Emuladores listos."
printf '%s\n' "  Móvil: scripts/run.sh emulator phone && scripts/run.sh mobile"
printf '%s\n' "  TV:    scripts/run.sh emulator tv && scripts/run.sh tv"
