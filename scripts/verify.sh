#!/bin/sh
# Dragon Ball Super OS - static configuration checks.
# These checks run without root and without a chroot. They catch the usual
# build breakers: shell syntax, YAML/JSON/INI typos, package names that are
# not in the Debian 13 archive, and missing theme files.
set -u

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$ROOT"

FAIL=0
PASS=0
WARN=0

ok()   { PASS=$((PASS + 1)); printf '  ok    %s\n' "$*"; }
bad()  { FAIL=$((FAIL + 1)); printf '  FAIL  %s\n' "$*"; }
note() { WARN=$((WARN + 1)); printf '  warn  %s\n' "$*"; }
section() { printf '\n[%s]\n' "$*"; }

# --- shell syntax ---------------------------------------------------------
section "shell syntax"
for f in auto/config build.sh scripts/*.sh $(find config/hooks -type f \( -name '*.hook.chroot' -o -name '*.hook.binary' \)); do
    [ -f "$f" ] || continue
    if bail=$(sh -n "$f" 2>&1); then
        ok "$f"
    else
        bad "$f: $bail"
    fi
done
for f in config/includes.chroot/usr/local/bin/*; do
    [ -f "$f" ] || continue
    # Python helpers (for example vegeta) get a Python syntax check.
    case "$(head -n 1 "$f")" in
    *python*)
        if bail=$(python3 -c 'import ast, sys; ast.parse(open(sys.argv[1], encoding="utf-8").read())' "$f" 2>&1); then
            ok "$f"
        else
            bad "$f: $bail"
        fi
        continue
        ;;
    esac
    if bail=$(bash -n "$f" 2>&1); then
        ok "$f"
    else
        bad "$f: $bail"
    fi
done

# shellcheck, when present
if command -v shellcheck >/dev/null 2>&1; then
    section "shellcheck"
    for f in build.sh scripts/*.sh config/includes.chroot/usr/local/bin/* config/hooks/normal/*.hook.chroot; do
        [ -f "$f" ] || continue
        case "$(head -n 1 "$f")" in *python*) continue ;; esac
        if shellcheck -S error -s sh "$f" >/dev/null 2>&1; then
            ok "shellcheck: $f"
        else
            note "shellcheck -S error reports issues in $f"
        fi
    done
fi

# --- YAML / JSON / INI ----------------------------------------------------
section "calamares YAML"
if python3 -c 'import yaml' 2>/dev/null; then
    for f in $(find config/includes.chroot/etc/calamares -name '*.conf' -o -name '*.desc'); do
        if python3 -c 'import sys, yaml; yaml.safe_load(open(sys.argv[1]))' "$f" 2>/dev/null; then
            ok "$f"
        else
            # branding.desc and settings.conf are YAML documents; a parse error is fatal
            bad "$f: invalid YAML"
        fi
    done
else
    note "python3-yaml is missing; YAML files were not parsed"
fi

section "json"
if command -v python3 >/dev/null 2>&1; then
    if python3 - "$ROOT" <<'PY'
import json, re, sys, pathlib
root = pathlib.Path(sys.argv[1])
files = list(root.glob('config/includes.chroot/usr/share/plasma/look-and-feel/**/metadata.json'))
files += list(root.glob('config/includes.chroot/etc/skel/.config/fastfetch/config.jsonc'))
for f in files:
    text = f.read_text()
    text = re.sub(r'^\s*//.*$', '', text, flags=re.M)
    try:
        json.loads(text)
    except Exception as e:
        print(f"BAD {f}: {e}")
        sys.exit(1)
print("OK")
PY
    then ok "json files parse"
    else bad "json files do not parse"
    fi
fi

section "ini / config files"
for f in config/includes.chroot/usr/share/color-schemes/DragonBall-Super-Dark.colors \
         config/includes.chroot/etc/skel/.config/kdeglobals \
         config/includes.chroot/etc/skel/.config/kwinrc \
         config/includes.chroot/etc/sddm.conf.d/99-dragonball-super.conf \
         config/includes.chroot/usr/share/sddm/themes/dragonball-super/theme.conf \
         assets/../config/includes.chroot/etc/skel/.local/share/konsole/DragonBall-Super.colorscheme; do
    [ -f "$f" ] || { bad "$f is missing"; continue; }
    if awk 'BEGIN{sec=0} /^\[[^]]+\]$/{sec=1; next} END{exit sec?0:1}' "$f"; then
        ok "$f"
    else
        bad "$f has no [section] header"
    fi
done

# --- palette values -------------------------------------------------------
section "palette"
grep -q '11,14,23' config/includes.chroot/usr/share/color-schemes/DragonBall-Super-Dark.colors \
    && ok "midnight background 11,14,23 (#0B0E17)" || bad "midnight background missing"
grep -q '19,24,38' config/includes.chroot/usr/share/color-schemes/DragonBall-Super-Dark.colors \
    && ok "card background 19,24,38 (#131826)" || bad "card background missing"
grep -q '41,182,246' config/includes.chroot/usr/share/color-schemes/DragonBall-Super-Dark.colors \
    && ok "electric blue 41,182,246 (#29B6F6)" || bad "electric blue missing"
grep -q '255,143,0' config/includes.chroot/usr/share/color-schemes/DragonBall-Super-Dark.colors \
    && ok "dragon orange 255,143,0 (#FF8F00)" || bad "dragon orange missing"

# --- package names --------------------------------------------------------
section "package names (Debian 13)"
CACHE=".cache/package-names.txt"
if [ ! -s "$CACHE" ]; then
    mkdir -p .cache
    for area in main contrib non-free non-free-firmware; do
        curl -fsSL --max-time 90 --retry 1 "https://deb.debian.org/debian/dists/trixie/$area/binary-amd64/Packages.xz" \
            2>/dev/null | xz -d 2>/dev/null | awk -F': ' '/^Package: /{print $2}'
    done > "$CACHE.tmp" 2>/dev/null || true
    curl -fsSL --max-time 90 --retry 1 "https://deb.debian.org/debian/dists/trixie-backports/main/binary-amd64/Packages.xz" \
        2>/dev/null | xz -d 2>/dev/null | awk -F': ' '/^Package: /{print $2}' >> "$CACHE.tmp" 2>/dev/null || true
    sort -u "$CACHE.tmp" > "$CACHE" 2>/dev/null || true
    rm -f "$CACHE.tmp"
fi

if [ -s "$CACHE" ]; then
    for list in config/package-lists/*.list.chroot; do
        [ -f "$list" ] || continue
        missing="$(sed -e 's/#.*//' -e 's/[[:space:]]//g' "$list" | grep -v '^$' | while read -r p; do
            grep -qx -- "$p" "$CACHE" || printf '%s ' "$p"
        done)"
        if [ -z "$missing" ]; then
            ok "$list"
        else
            bad "$list missing from trixie: $missing"
        fi
    done
else
    note "no package index cache; package names were not checked"
fi

section "required packages present"
REQUIRED="fish starship fastfetch kitty konsole dolphin sddm kde-plasma-desktop \
papirus-icon-theme btrfs-progs snapper zram-tools ufw gufw flatpak podman docker.io \
distrobox blender krita gimp inkscape kdenlive obs-studio audacity libreoffice \
firefox-esr thunderbird vlc flameshot gparted btop kdeconnect git build-essential \
python3 nodejs rustup neovim tmux ripgrep lazygit calamares \
kolourpaint drawing mypaint digikam gthumb darktable scribus dia fontforge birdfont \
pencil2d lmms musescore3 mixxx hydrogen shotcut handbrake gaupol vokoscreen-ng"
ALL_LISTS="$(cat config/package-lists/*.list.chroot | sed -e 's/#.*//' -e 's/[[:space:]]//g')"
for p in $REQUIRED; do
    if printf '%s\n' "$ALL_LISTS" | grep -qx -- "$p"; then
        ok "$p"
    else
        bad "$p is required by the design but missing from every package list"
    fi
done

section "ssh off by default"
for p in openssh-server dropbear-run dropbear; do
    if printf '%s\n' "$ALL_LISTS" | grep -qx -- "$p"; then
        bad "$p is in a package list; the SSH server must stay off"
    else
        ok "no $p in the package lists"
    fi
done
if [ -f config/hooks/normal/0210-no-ssh.hook.chroot ]; then
    ok "config/hooks/normal/0210-no-ssh.hook.chroot"
    grep -q 'apt-get -y purge' config/hooks/normal/0210-no-ssh.hook.chroot \
        && ok "hook purges an SSH server package" || bad "hook does not purge an SSH server package"
    grep -q 'systemctl mask' config/hooks/normal/0210-no-ssh.hook.chroot \
        && ok "hook masks ssh units" || bad "hook does not mask ssh units"
else
    bad "config/hooks/normal/0210-no-ssh.hook.chroot is missing"
fi
grep -q 'systemctl disable "$unit"' config/includes.chroot/usr/local/bin/dbs-postinstall \
    && ok "post-install disables ssh units" || bad "post-install does not disable ssh units"
grep -q 'ufw deny 22/tcp' config/includes.chroot/usr/local/bin/dbs-postinstall \
    && ok "firewall denies port 22" || bad "firewall rule for port 22 is missing"
# snapper runs inside the Calamares chroot, where no system bus or snapperd
# exists. Without --no-dbus, create-config fails with FileNotFound.
if grep -q 'snapper --no-dbus -c root create-config /' config/includes.chroot/usr/local/bin/dbs-snapper-setup \
    && grep -q 'snapper --no-dbus -c home create-config /home' config/includes.chroot/usr/local/bin/dbs-snapper-setup \
    && grep -q 'snapper --no-dbus -c root create -c number -d "post-install baseline"' config/includes.chroot/usr/local/bin/dbs-snapper-setup; then
    ok "snapper setup uses --no-dbus in the chroot"
else
    bad "dbs-snapper-setup calls snapper without --no-dbus; create-config fails in the installer chroot"
fi
if grep -q -- '-u "user"' config/includes.chroot/usr/local/bin/dbs-snapper-setup; then
    bad "dbs-snapper-setup uses invalid userdata -u \"user\"; the baseline snapshot is not created"
else
    ok "baseline snapshot uses valid snapper arguments"
fi
# grub-btrfs make install overwrites the config; the hook must keep ours.
GRUBBTRFS_CONF=config/includes.chroot/etc/default/grub-btrfs/config
if grep -q '^GRUB_BTRFS_SUBMENUNAME="Btrfs snapshots - rollback"' "$GRUBBTRFS_CONF" \
    && grep -q '^GRUB_BTRFS_TITLE_FORMAT=(' "$GRUBBTRFS_CONF" \
    && grep -q 'grub-btrfs-config.keep' config/hooks/normal/0150-thirdparty.hook.chroot; then
    ok "grub-btrfs config uses the upstream schema and survives make install"
else
    bad "grub-btrfs config is missing the submenu name/upstream schema or the build hook does not restore it after make install"
fi

# --- referenced files -----------------------------------------------------
section "theme assets"
check_file() {
    if [ -f "$1" ]; then ok "$1"; else bad "$1 is missing"; fi
}
check_file config/includes.chroot/usr/share/sddm/themes/dragonball-super/background.png
check_file config/includes.chroot/usr/share/sddm/themes/dragonball-super/logo.png
check_file config/includes.chroot/usr/share/backgrounds/dragonball-super/wallpaper.png
check_file config/includes.chroot/usr/share/grub/themes/dragonball-super/background.png
check_file config/includes.chroot/etc/calamares/branding/dragonball-super/dragonball-logo.png
check_file config/includes.chroot/etc/calamares/branding/dragonball-super/banner.png
check_file config/includes.chroot/usr/local/share/vegeta/krillin-sprite.png

grep -q '^def krillin_explodes' config/includes.chroot/usr/local/bin/vegeta \
    && grep -q '^    krillin_explodes()' config/includes.chroot/usr/local/bin/vegeta \
    && ok "vegeta plays the Krillin explosion sprite" \
    || bad "vegeta does not play the Krillin explosion sprite when Krillin dies"

section "cross references"
grep -q 'branding: dragonball-super' config/includes.chroot/etc/calamares/settings.conf \
    && ok "calamares branding name" || bad "calamares branding name mismatch"
grep -q 'Current=dragonball-super' config/includes.chroot/etc/sddm.conf.d/99-dragonball-super.conf \
    && ok "sddm theme name" || bad "sddm theme name mismatch"

# SDDM 0.21 on Debian 13 is Qt 6 only and runs sddm-greeter-qt6. SDDM picks it
# only when the theme has a metadata.desktop with QtVersion=6; without it SDDM
# looks for the old /usr/bin/sddm-greeter and silently shows the fallback greeter.
SDDM_THEME="config/includes.chroot/usr/share/sddm/themes/dragonball-super"
if [ -f "$SDDM_THEME/metadata.desktop" ]; then
    ok "sddm theme metadata.desktop"
    grep -q '^QtVersion=6[[:space:]]*$' "$SDDM_THEME/metadata.desktop" \
        && ok "sddm theme declares QtVersion=6" \
        || bad "$SDDM_THEME/metadata.desktop has no QtVersion=6; SDDM will use the fallback greeter"
else
    bad "$SDDM_THEME/metadata.desktop is missing; SDDM will use the fallback greeter"
fi
# SDDM's default InputMethod=qtvirtualkeyboard puts an on-screen keyboard over
# the password field. The empty value turns it off.
grep -qx 'InputMethod=' config/includes.chroot/etc/sddm.conf.d/99-dragonball-super.conf \
    && ok "sddm virtual keyboard off" \
    || bad "99-dragonball-super.conf has no empty InputMethod=; the on-screen keyboard can hide the password field"
# The live session writes /var/lib/sddm/state.conf with LastUser=live. The
# greeter reads it and shows "live" on the first boot of the new system.
grep -q 'rm -f /var/lib/sddm/state.conf' config/includes.chroot/usr/local/bin/dbs-postinstall \
    && ok "post-install removes the live SDDM state" \
    || bad "post-install keeps /var/lib/sddm/state.conf; the greeter will show the live user"
grep -q '"live"' "$SDDM_THEME/Main.qml" \
    && bad "$SDDM_THEME/Main.qml still falls back to the name \"live\"" \
    || ok "sddm theme has no hardcoded live user"
grep -q 'ColorScheme=DragonBall-Super-Dark' config/includes.chroot/etc/skel/.config/kdeglobals \
    && ok "kde color scheme name" || bad "kde color scheme name mismatch"
grep -q 'Theme=Papirus-Dark' config/includes.chroot/etc/skel/.config/kdeglobals \
    && ok "papirus dark icon theme" || bad "papirus dark icon theme missing"
grep -q 'X-GNOME-Shell\|org.dragonball.super.desktop' \
    config/includes.chroot/usr/share/plasma/look-and-feel/org.dragonball.super.desktop/metadata.json >/dev/null 2>&1 \
    && ok "look-and-feel package id" || note "look-and-feel metadata id not found"

# A new user gets Breeze Light until a theme is applied once for that user.
# The skel autostart entry runs this script at the first login, then deletes it.
FIRST_LOGIN=config/includes.chroot/usr/local/bin/dbs-first-login
FIRST_LOGIN_DESKTOP=config/includes.chroot/etc/skel/.config/autostart/dbs-first-login.desktop
if [ -x "$FIRST_LOGIN" ]; then
    ok "first-login theme script is executable"
    grep -q 'LNF=org.dragonball.super.desktop' "$FIRST_LOGIN" \
        && grep -q 'plasma-apply-lookandfeel --apply "$LNF"' "$FIRST_LOGIN" \
        && ok "first login applies the look-and-feel" \
        || bad "$FIRST_LOGIN does not apply org.dragonball.super.desktop"
    grep -q 'SCHEME=DragonBall-Super-Dark' "$FIRST_LOGIN" \
        && grep -q 'plasma-apply-colorscheme "$SCHEME"' "$FIRST_LOGIN" \
        && ok "first login applies the color scheme" \
        || bad "$FIRST_LOGIN does not apply DragonBall-Super-Dark"
    # plasma-apply-colorscheme does nothing when kdeglobals already names the
    # scheme, so the script must delete the key before it applies.
    grep -q 'key ColorScheme --delete' "$FIRST_LOGIN" \
        && ok "first login clears the stale color scheme key" \
        || bad "$FIRST_LOGIN does not clear ColorScheme first; plasma-apply-colorscheme will say 'already set' and do nothing"
    grep -q 'Autostart entry removed' "$FIRST_LOGIN" \
        && ok "first login removes its autostart entry" \
        || bad "$FIRST_LOGIN does not remove its autostart entry"
else
    bad "$FIRST_LOGIN is missing or not executable"
fi
if [ -f "$FIRST_LOGIN_DESKTOP" ]; then
    ok "skel autostart entry for the first login"
    grep -qx 'Exec=/usr/local/bin/dbs-first-login' "$FIRST_LOGIN_DESKTOP" \
        && ok "skel autostart runs the first-login script" \
        || bad "$FIRST_LOGIN_DESKTOP does not run /usr/local/bin/dbs-first-login"
else
    bad "$FIRST_LOGIN_DESKTOP is missing; a new user keeps Breeze Light"
fi

# Reboot after install must not wait for a user. live-tools ejects the live
# medium at shutdown, then with LIVE_MEDIUM_EJECT_VERBOSE=true it blocks on
# "press ENTER". Turn the prompt off and keep the eject.
section "clean reboot after install"
if [ -f config/includes.chroot/etc/live/tools.conf ]; then
    ok "live-tools config present"
    grep -qx 'LIVE_MEDIUM_EJECT_VERBOSE="false"' config/includes.chroot/etc/live/tools.conf \
        && ok "live medium eject runs without the press-ENTER prompt" \
        || bad "etc/live/tools.conf must set LIVE_MEDIUM_EJECT_VERBOSE=\"false\" or reboot waits for ENTER"
else
    bad "config/includes.chroot/etc/live/tools.conf is missing; reboot waits for ENTER"
fi
PLYMOUTH_REBOOT=config/includes.chroot/etc/systemd/system/plymouth-reboot.service.d/10-dbs-ignore-failure.conf
if [ -f "$PLYMOUTH_REBOOT" ]; then
    ok "plymouth-reboot drop-in present"
    grep -q '^ExecStart=-/usr/sbin/plymouthd --mode=reboot --attach-to-session' "$PLYMOUTH_REBOOT" \
        && ok "plymouth-reboot ignores a failed reboot splash" \
        || bad "$PLYMOUTH_REBOOT does not ignore a failed plymouthd exit"
else
    bad "$PLYMOUTH_REBOOT is missing; a failed reboot splash stops the reboot"
fi

# Fonts named in the GRUB theme must be generated by the hook.
section "grub fonts"
for font in DejaVuSans-16 DejaVuSans-12 DejaVuSans-11 DejaVuSansBold-26; do
    grep -q "$font.pf2" config/hooks/normal/0300-theme-fonts.hook.chroot \
        && ok "$font.pf2 is generated" || bad "$font.pf2 is referenced but never generated"
done
# The installed system's GRUB can only read real files on the Btrfs root.
# A symlink from /boot/grub/themes fails at GRUB runtime and gives the blue menu.
GRUB_HOOK=config/hooks/normal/0300-theme-fonts.hook.chroot
if grep -q 'ln -s.*grub/themes' "$GRUB_HOOK"; then
    bad "$GRUB_HOOK links the GRUB theme; copy the files instead"
else
    ok "GRUB theme is not a symlink"
fi
grep -q 'mkdir -p /boot/grub/themes' "$GRUB_HOOK" \
    && grep -q 'cp -a "$THEME" /boot/grub/themes/dragonball-super' "$GRUB_HOOK" \
    && ok "GRUB theme is copied to /boot/grub/themes" \
    || bad "$GRUB_HOOK does not copy the theme to /boot/grub/themes; the installed GRUB menu is blue"
grep -qx 'GRUB_THEME="/boot/grub/themes/dragonball-super/theme.txt"' config/includes.chroot/etc/default/grub \
    && ok "installed GRUB points at the theme" \
    || bad "etc/default/grub has no GRUB_THEME for the installed system"
grep -q 'selected_item_color = "#FF8F00"' config/includes.chroot/usr/share/grub/themes/dragonball-super/theme.txt \
    && ok "GRUB selected entry is visible on the dark theme" \
    || bad "GRUB theme selected_item_color is not the bright orange accent; the selected entry can blend into the background"

# Calamares 3.3 skips shellprocess@name jobs that are not declared in the
# instances block. That silently removed snapper, the snapshot menu and the
# post-install cleanup from fresh installs.
section "calamares instances"
for inst in dbs-snapper dbs-drivers dbs-postinstall; do
    if grep -q "id:[[:space:]]*$inst" config/includes.chroot/etc/calamares/settings.conf \
        && grep -q "config:[[:space:]]*shellprocess@$inst.conf" config/includes.chroot/etc/calamares/settings.conf \
        && [ -f "config/includes.chroot/etc/calamares/modules/shellprocess@$inst.conf" ]; then
        ok "shellprocess@$inst is declared with its config"
    else
        bad "shellprocess@$inst is not declared in settings.conf instances; Calamares will skip it"
    fi
done

# Every module listed in settings.conf needs a config or a package default.
section "calamares modules"
for mod in $(sed -n '/^sequence:/,/^branding:/p' config/includes.chroot/etc/calamares/settings.conf \
             | grep -E '^\s+- [a-z]' | sed 's/^ *- //' | grep -v '@'); do
    case "$mod" in
        welcome|locale|keyboard|partition|users|summary|mount|unpackfs|fstab|displaymanager|networkcfg|hwclock|services-systemd|grubcfg|bootloader|packages|plymouthcfg|initramfscfg|initramfs|umount|finished|machineid|localecfg|luksbootkeyfile)
            ok "$mod" ;;
        *)
            note "$mod has no local config (package default or helper)" ;;
    esac
done

# --- summary --------------------------------------------------------------
printf '\n%s\n' "-----------------------------------------"
printf 'passed: %s   warnings: %s   failed: %s\n' "$PASS" "$WARN" "$FAIL"
[ "$FAIL" -eq 0 ] || exit 1
exit 0
