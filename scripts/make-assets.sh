#!/bin/sh
# Dragon Ball Super OS - build theme images from the source art in assets/.
# Requires ImageMagick 6 (convert) or ImageMagick 7 (magick).
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
SRC_WALL="$ROOT/assets/wallpaper.jpg"
SRC_SDDM="$ROOT/assets/sddm-background.jpg"
OUT_BG="$ROOT/config/includes.chroot/usr/share/backgrounds/dragonball-super"
OUT_SDDM="$ROOT/config/includes.chroot/usr/share/sddm/themes/dragonball-super"
OUT_GRUB="$ROOT/config/includes.chroot/usr/share/grub/themes/dragonball-super"
OUT_ICON="$ROOT/config/includes.chroot/usr/share/pixmaps/dragonball-super"
OUT_CAL="$ROOT/config/includes.chroot/etc/calamares/branding/dragonball-super"

if command -v magick >/dev/null 2>&1; then
    IM=magick
else
    IM=convert
fi

for d in "$OUT_BG" "$OUT_SDDM" "$OUT_GRUB" "$OUT_ICON" "$OUT_CAL"; do
    mkdir -p "$d"
done

# Desktop wallpaper: 1920x1080 crop, slightly darkened for icon contrast.
$IM "$SRC_WALL" -resize 1920x1080^ -gravity center -extent 1920x1080 \
    -modulate 92,105,100 -quality 95 "$OUT_BG/wallpaper.png"

# SDDM login background: a little darker than the desktop.
$IM "$SRC_SDDM" -resize 1920x1080^ -gravity center -extent 1920x1080 \
    -modulate 80,100,100 "$OUT_SDDM/background.png"

# GRUB menu background: dark, with the art pushed to the right so the
# menu entries stay readable on the left.
$IM "$SRC_WALL" -resize 1920x1080^ -gravity center -extent 1920x1080 \
    -fill '#0B0E17' -colorize 45 \
    -fill '#0B0E17' -draw 'rectangle 0,0 1180,1080' \
    -blur 0x18 -quality 92 "$OUT_GRUB/background.png"

# Seven-star ball logo, drawn from the palette.
$IM -size 512x512 xc:none \
    -fill '#FF8F00' -draw 'circle 256,256 256,36' \
    -fill '#FFB340' -draw 'circle 218,200 218,150' \
    -fill '#C75B00' -draw 'circle 256,256 256,470' \
    -fill '#B23A00' \
    -draw 'polygon 256,140 268,176 306,176 275,198 287,234 256,212 225,234 237,198 206,176 244,176' \
    -draw 'polygon 168,206 180,242 218,242 187,264 199,300 168,278 137,300 149,264 118,242 156,242' \
    -draw 'polygon 344,206 356,242 394,242 363,264 375,300 344,278 313,300 325,264 294,242 332,242' \
    -draw 'polygon 196,330 208,366 246,366 215,388 227,424 196,402 165,424 177,388 146,366 184,366' \
    -draw 'polygon 316,330 328,366 366,366 335,388 347,424 316,402 285,424 297,388 266,366 304,366' \
    -alpha set -channel A -blur 0x1 +channel \
    "$OUT_ICON/dragonball.png"

$IM "$OUT_ICON/dragonball.png" -resize 256x256 "$OUT_ICON/dragonball-256.png"
cp "$OUT_ICON/dragonball-256.png" "$OUT_CAL/dragonball-logo.png"
cp "$OUT_ICON/dragonball-256.png" "$OUT_SDDM/logo.png"

# Calamares welcome banner (wide, palette colours only).
$IM -size 1000x300 gradient:'#131826-#0B0E17' \
    -fill '#29B6F6' -draw 'rectangle 0,0 1000,6' \
    -fill '#FF8F00' -draw 'rectangle 0,294 1000,300' \
    "$OUT_ICON/banner.png"
cp "$OUT_ICON/banner.png" "$OUT_CAL/banner.png"

printf 'Theme images written to config/includes.chroot\n'
