#!/usr/bin/env bash
# Regenerates launcher icons and the TV banner from the single 1024x1024 source.
# Requires macOS `sips` (or replace with ImageMagick on other platforms).
set -euo pipefail
cd "$(dirname "$0")/.."

SRC=Docs/branding/icon_1024x1024.png
[ -f "$SRC" ] || { echo "Missing $SRC" >&2; exit 1; }

for app in app-mobile app-tv; do
  for spec in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
    density=${spec%%:*}; size=${spec##*:}
    mkdir -p "$app/src/main/res/mipmap-$density"
    sips -z "$size" "$size" "$SRC" --out "$app/src/main/res/mipmap-$density/ic_launcher.png" >/dev/null
    cp "$app/src/main/res/mipmap-$density/ic_launcher.png" "$app/src/main/res/mipmap-$density/ic_launcher_round.png"
  done
  for spec in mdpi:108 hdpi:162 xhdpi:216 xxhdpi:324 xxxhdpi:432; do
    density=${spec%%:*}; size=${spec##*:}
    sips -z "$size" "$size" "$SRC" --out "$app/src/main/res/mipmap-$density/ic_launcher_foreground.png" >/dev/null
  done
done

mkdir -p app-tv/src/main/res/drawable-nodpi
tmp_icon=$(mktemp -t tv_icon).png
tmp_cropped=$(mktemp -t tv_cropped).png
# The 1024 source has generous margins; crop to the logo so the TV tile is legible.
sips -c 600 600 "$SRC" --out "$tmp_cropped" >/dev/null
sips -z 720 720 "$tmp_cropped" --out "$tmp_icon" >/dev/null
sips --padToHeightWidth 720 1280 --padColor 000000 "$tmp_icon" --out app-tv/src/main/res/drawable-nodpi/tv_banner.png >/dev/null
rm -f "$tmp_icon" "$tmp_cropped"

echo "Icons regenerated from $SRC"
