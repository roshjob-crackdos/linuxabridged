#!/bin/sh
# Dragon Ball Super OS - vendored live-build toolchain.
#
# Ubuntu and older Debian ship live-build 3.0~a57, which cannot build a UEFI
# bootable ISO (no grub-efi bootloader). live-build supports a local copy in
# local/live-build, which takes precedence over the system install.
# This script unpacks Debian 13's live-build into that layout.
#
# Usage: scripts/get-live-build.sh
set -eu

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
OUT="$ROOT/local/live-build"
DEB_URL="https://deb.debian.org/debian/pool/main/l/live-build/live-build_20250505+deb13u1_all.deb"

if [ -x "$OUT/scripts/build/config" ] && [ -e "$OUT/functions/arguments.sh" ]; then
    echo "local/live-build already present ($(cat "$OUT/VERSION" 2>/dev/null || echo unknown))"
    exit 0
fi

echo "Fetching live-build from Debian 13: $DEB_URL"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
curl -fsSL --retry 3 -o "$TMP/live-build.deb" "$DEB_URL"
dpkg-deb -x "$TMP/live-build.deb" "$TMP/root"

rm -rf "$OUT"
mkdir -p "$OUT/scripts/build" "$OUT/functions"
cp "$TMP/root/usr/lib/live/build.sh" "$OUT/scripts/build.sh"
cp "$TMP/root/usr/lib/live/build/"* "$OUT/scripts/build/"
cp "$TMP/root/usr/share/live/build/functions/"* "$OUT/functions/"
cp "$TMP/root/usr/share/live/build/VERSION" "$OUT/VERSION"
for dir in bin bootloaders data hooks; do
    [ -d "$TMP/root/usr/share/live/build/$dir" ] && \
        cp -a "$TMP/root/usr/share/live/build/$dir" "$OUT/$dir"
done

chmod 755 "$OUT/scripts/build.sh"
chmod 755 "$OUT/scripts/build/"*

# The Debian scripts look for ${LIVE_BUILD}/share/... in some code paths.
# A self-symlink keeps both layouts working.
ln -sfn . "$OUT/share"

# The scripts expect LIVE_BUILD to point at this tree. Replace the hardcoded
# system paths so no mixed version can be picked up.
find "$OUT" -type f -name '*.sh' -o -path "$OUT/scripts/build/*" | while read -r f; do
    sed -i \
        -e "s|/usr/share/live/build|$OUT|g" \
        -e "s|/usr/lib/live/build.sh|$OUT/scripts/build.sh|g" \
        -e "s|/usr/lib/live/build/|$OUT/scripts/build/|g" \
        "$f" 2>/dev/null || true
done

echo "local/live-build ready: $(cat "$OUT/VERSION")"
