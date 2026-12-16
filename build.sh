#!/bin/bash
# Dragon Ball Super OS - build the hybrid live ISO.
#
#   ./build.sh              configure and build the ISO
#   ./build.sh --check      run the static configuration checks only
#   ./build.sh --clean      remove build output, keep caches
#   ./build.sh --purge      remove build output and package caches
#
# The build needs root (debootstrap, chroot, mount) and about 20 GB free.
set -euo pipefail

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
cd "$ROOT"

ISO_GLOB="live-image-amd64.hybrid.iso"
REQUIRED_TOOLS="debootstrap xorriso mksquashfs mcopy mkfs.vfat rsync awk sed curl"
OPTIONAL_TOOLS="shellcheck python3"

say()  { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m!!  %s\033[0m\n' "$*"; }
die()  { printf '\033[1;31mxx  %s\033[0m\n' "$*" >&2; exit 1; }

usage() {
    sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'
}

run_as_root() {
    if [ "$(id -u)" -ne 0 ]; then
        die "This step needs root. Run: sudo ./build.sh"
    fi
}

check_tools() {
    local missing=""
    for t in $REQUIRED_TOOLS; do
        command -v "$t" >/dev/null 2>&1 || missing="$missing $t"
    done
    if [ -n "$missing" ]; then
        warn "Missing build tools:$missing"
        cat <<'EOF'
Install the build dependencies on a Debian/Ubuntu host:

  sudo apt install live-build debootstrap xorriso squashfs-tools mtools \
       dosfstools rsync xz-utils isolinux syslinux-common genisoimage \
       python3 python3-yaml shellcheck

EOF
        die "Install the packages above, then run this script again."
    fi
}

prepare_assets() {
    if ! command -v convert >/dev/null 2>&1 && ! command -v magick >/dev/null 2>&1; then
        die "ImageMagick is required (apt install imagemagick)."
    fi
    say "Generating theme images"
    sh scripts/make-assets.sh
}

case "${1:-}" in
    -h|--help|help)
        usage
        exit 0
        ;;
    --check)
        exec sh scripts/verify.sh
        ;;
    --clean)
        run_as_root
        say "Cleaning build output"
        sh scripts/get-live-build.sh
        scripts/lb clean
        exit 0
        ;;
    --purge)
        run_as_root
        say "Purging build output and caches"
        sh scripts/get-live-build.sh
        scripts/lb clean --purge
        exit 0
        ;;
    "")
        ;;
    *)
        die "Unknown option: $1 (try --help)"
        ;;
esac

run_as_root
check_tools

say "Checking disk space"
free_kb="$(df -Pk "$ROOT" | awk 'NR==2 {print $4}')"
if [ "$free_kb" -lt 20000000 ]; then
    warn "Only $((free_kb / 1024 / 1024)) GB free. The build needs about 20 GB."
    read -r -p "Continue anyway? [y/N] " answer
    case "$answer" in y|Y) ;; *) die "Stopped." ;; esac
fi

say "Vendoring live-build (Debian 13 build scripts)"
sh scripts/get-live-build.sh

prepare_assets

# Hash of every input that ends up in the image. live-build skips stages that
# are marked done, so a changed package list or hook would be ignored unless
# the old build state is cleared first.
config_hash() {
    {
        cat auto/config
        find config/package-lists config/archives config/hooks \
             config/includes.chroot config/includes.chroot_before_packages \
             -type f -print0 2>/dev/null | sort -z | xargs -0 -r sha256sum
    } | sha256sum | cut -d' ' -f1
}

say "Configuring live-build"
# auto/config holds every lb config option; scripts/lb runs the vendored copy.
scripts/lb config

NEW_HASH="$(config_hash)"
OLD_HASH="$(cat .cache/last-build.sha256 2>/dev/null || true)"
if [ "$NEW_HASH" != "$OLD_HASH" ]; then
    say "Configuration changed: clearing old build state"
    mkdir -p .cache
    scripts/lb clean || true
fi

say "Building the ISO (this takes 30-60 minutes)"
set +e
scripts/lb build 2>&1 | tee build.log
status=${PIPESTATUS[0]}
set -e

if [ "$status" -ne 0 ]; then
    die "Build failed with status $status. See build.log and config/ for details."
fi

ISO="$(ls -1 "$ISO_GLOB" 2>/dev/null | head -1 || true)"
if [ -z "$ISO" ]; then
    ISO="$(find . -maxdepth 1 -name '*.iso' -printf '%f\n' | head -1)"
fi
[ -n "$ISO" ] || die "Build finished but no ISO was found."

mkdir -p .cache
printf '%s\n' "$NEW_HASH" > .cache/last-build.sha256

say "Build finished"
ls -lh "$ISO"
sha256sum "$ISO" | tee "${ISO}.sha256"

cat <<EOF

Write the ISO to a USB stick with:

  sudo dd if=$ISO of=/dev/sdX bs=4M status=progress oflag=sync

The ISO boots on BIOS and UEFI systems (iso-hybrid). Calamares installs the
system with Btrfs subvolumes, LUKS encryption and GPU driver detection.
EOF
