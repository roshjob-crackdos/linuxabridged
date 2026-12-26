# LinuxAbridged

A hybrid (BIOS + UEFI) live ISO for Debian 13 "Trixie" with a KDE Plasma
Wayland desktop, the Calamares installer, Btrfs snapshots with rollback from
the GRUB menu, and a developer + creative software set. The look is a
Dragon Ball Super palette: midnight `#0B0E17`, slate cards `#131826`,
electric blue `#29B6F6` and Dragon Ball orange `#FF8F00`.

Everything here is build configuration. The ISO itself is produced by
`build.sh` on a Debian/Ubuntu host with root access.

## Verified state (build16)

Build16 fixes the UEFI GRUB boot menu editor. Build15 loaded the theme fonts
after `terminal_output gfxterm`, so pressing `e` (edit) or `c` (command
line) opened a black screen: keys worked, but no text showed. The hook now
sets `terminal_output console` before the four `loadfont` lines and
`terminal_output gfxterm` after them. Build16 was booted live in QEMU with
UEFI: the dark theme menu shows at 1920x1080, `e` opens the editor with all
text visible and typed keys show (`xyz`), and ESC returns to the menu. BIOS
boot uses isolinux and did not change.

Build16 was booted live in QEMU with UEFI. The scouter splash counts the
power level up to gold `IT'S OVER 9000!` with
`WHAT?! THERE'S NO WAY THAT CAN BE RIGHT!` and holds it, then the live
Plasma desktop starts with the Welcome Center and the Install Debian icon.
Build16 ships the backports kernel `7.3.4+deb13-amd64` and the same package
set and squashfs as build15; only the binary stage (the GRUB config) was
rebuilt.

The scouter LUKS password prompt was checked with a QEMU UEFI live boot of
build16 and a LUKS2 disk (`cryptopts=` added to the `linux` line in the `e`
editor): the prompt `Please unlock disk testluks` shows in the scouter theme
below the held gold text, each typed character adds a star (10 stars for 10
characters), and the right password unlocks the disk and shows
`cryptsetup: testluks: set up successfully`. The live Plasma desktop then
starts. Build15 showed the same prompt, stars and message. Build14 showed
`#NULL` instead of stars because Plymouth 24.004 has no `String.Repeat`;
the star loop in `scouter.script` fixes this.

The SDDM greeter `dragonball-super` was checked in the live session on
build14: the live autologin file was removed, SDDM was restarted, and the
greeter showed the clock, date, emblem, username/password fields and the
orange Sign in button. A wrong password for user `live` gave the real
failed-login state:
`Login failed. Check your password. Your power level is too low.` and the
password field cleared. Build16 keeps the same greeter theme and message.

BIOS boot was checked in QEMU with SeaBIOS on build14. It uses the standard
isolinux menu (not the dark GRUB theme), then the scouter splash counts to
gold `IT'S OVER 9000!` and the live Plasma desktop starts.

Build12 was installed fresh in QEMU with UEFI and checked after the install
(these checks still match the current tree):

* The GRUB menu shows the dark theme, the orange selected entry and the
  `Btrfs snapshots - rollback` submenu.
* `snapper --no-dbus -c root list` shows the `post-install baseline` snapshot.
* SDDM uses only `/etc/sddm.conf.d/99-dragonball-super.conf` with
  `Current=dragonball-super`; the live autologin and live SDDM state are gone.
* Fish 4.0.2 is the login shell, and `fastfetch` shows
  `Dragon Ball Super OS`.
* UFW is active, allows KDE Connect and mDNS, and denies port 22.
  `ssh.service` and `ssh.socket` are inactive.
* Services are enabled: `ufw`, `docker`, `podman.socket`,
  `snapper-timeline.timer`, `snapper-cleanup.timer` and `grub-btrfsd`.
* `/usr/local/bin/vegeta` and the Krillin sprite are present.

The build16 ISO is `live-image-amd64.hybrid.iso`, sha256
`11348b2157b0d842bbbc6c9469916192d691a0cc4945002f83bdc5721450cfde`.
`./build.sh --check` passes with 238 checks passed, 0 failed and 7 warnings.
The warnings are Calamares modules that use package default configs.
`.cache/last-build.sha256` matches the current tree.

## Build

```sh
# build dependencies (Debian/Ubuntu host)
sudo apt install live-build debootstrap xorriso squashfs-tools mtools dosfstools \
     rsync xz-utils isolinux syslinux-common genisoimage imagemagick \
     python3 python3-yaml shellcheck

# static checks (no root, no chroot)
./build.sh --check

# full build: needs root and about 20 GB free, takes about 35-45 minutes
sudo ./build.sh
```

The ISO lands in the project root as `live-image-amd64.hybrid.iso` with a
`.sha256` file. The build16 ISO is 4,236,345,344 bytes (about 4.24 GB). That
is larger than the 4 GiB FAT32 file limit, so do not copy the ISO to a FAT32
drive. Write it to a USB stick with `dd`, or use a drive with ext4, exFAT or
NTFS:

```sh
sudo dd if=live-image-amd64.hybrid.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

`scripts/get-live-build.sh` vendors Debian 13's live-build into
`local/live-build`. That is required because Ubuntu (and older Debian) ship
live-build 3.0~a57, which has no `grub-efi` bootloader and cannot make a UEFI
image. The vendored scripts are used through `scripts/lb`; system packages
are not changed.

## What the image contains

### Base and filesystem

| Item | Setting |
| --- | --- |
| Base | Debian 13 Trixie (stable), amd64 |
| Kernel | `linux-image-amd64` pinned to `trixie-backports` (`config/archives`) |
| Firmware | `firmware-linux`, `firmware-misc-nonfree`, Wi-Fi/AMD firmware, Intel/AMD microcode |
| Filesystem | Btrfs with `@`, `@home`, `@log`, `@cache`, `@tmp` subvolumes and `compress=zstd:3` |
| Snapshots | snapper timelines on `/` and `/home`, `grub-btrfs` entries in the GRUB boot menu |
| Encryption | LUKS2 full-disk encryption offered in Calamares partitioning |
| Boot | GRUB for UEFI (shim signed); isolinux/syslinux for BIOS |

Subvolumes are created by Calamares' mount module (`modules/mount.conf`), so
they exist before the squashfs is unpacked. `dbs-snapper-setup` then creates
the snapshots subvolume, the snapper configs and a post-install baseline
snapshot. `grub-btrfsd` adds the rollback entries.

### Installer

Calamares with Debian's live-source helpers (`calamares-settings-debian`) and
our own branding, sequence and module configs:

* `partition.conf` - Btrfs is the default, LUKS2 available, erase-disk default.
* `mount.conf` / `fstab.conf` - subvolumes, zstd compression, `noatime`.
* `shellprocess@dbs-snapper` - snapper + grub-btrfs setup in the target.
* `shellprocess@dbs-drivers` - GPU detection with `lspci`, installs the
  NVIDIA, AMD or Intel stack; falls back to Mesa when offline.
* `shellprocess@dbs-postinstall` - removes the live user, live autologin and
  live SDDM state, keeps the dark SDDM theme, sets Fish as login shell, adds
  the docker group, enables services, turns SSH off, applies the UFW profile,
  cleans caches and regenerates the GRUB menu.

Calamares 3.3 requires each `shellprocess@name` job in the `instances:` block
of `settings.conf`. Without that block, Calamares skips the job and gives no
error.

### Desktop

* KDE Plasma 6 on Wayland, SDDM login screen.
* Breeze Dark as the base; Application Style Breeze.
* `DragonBall-Super-Dark` color scheme:
  `#0B0E17` windows, `#131826` cards/buttons, `#29B6F6` selection and focus,
  `#FF8F00` active accents.
* Global theme `org.dragonball.super.desktop` with a layout script: clean top
  panel (launcher, pager, clock, tray) and a floating bottom dock with pinned
  apps.
* `papirus-icon-theme` with `Papirus-Dark`; the build runs
  `papirus-folders -C orange --theme Papirus-Dark` so folders are orange while
  system highlights stay electric blue.
* KWin blur and transparency, Breeze decorations, four named virtual desktops
  (Development, Creative, Daily, Containers).
* Custom dark GRUB theme with generated PF2 fonts and orange selected entry.
  The build copies the real theme files to `/boot/grub/themes/dragonball-super`,
  because GRUB cannot follow a symlink on Btrfs subvolumes.
* Dark SDDM QML theme `dragonball-super` (Qt 6), selected by
  `/etc/sddm.conf.d/99-dragonball-super.conf`.
* Plymouth `scouter` boot splash. The power-level counter runs on Plymouth's
  refresh callback, so it reaches 9000 even when boot progress stalls.
* `vegeta` power-level counter with a 6-frame Krillin explosion sprite. The
  animation is skipped when stderr is not a TTY, when `NO_COLOR` is set, or
  when `VEGETA_NO_SPRITE=1`.
* Konsole profile and Kitty config, Fish shell, Starship prompt with cyan and
  orange segments, fastfetch with a seven-star Dragon Ball ASCII logo.

### Software

* Coding: VS Code (Microsoft apt repo, added at build time), LazyGit, Tmux,
  Ripgrep, Neovim, Node.js, Rust (rustup), Python 3, build-essential, Git.
* Creative: Blender, Krita, GIMP, Inkscape, Kdenlive, OBS Studio, Audacity,
  ffmpeg, ImageMagick, GStreamer and libavcodec codecs.
* Daily: LibreOffice, Firefox ESR, Thunderbird, VLC, Flameshot, KDE Connect,
  GParted, Btop, Dolphin, Ark, Gwenview, Okular, printing.
* Containers: Flatpak with Flathub, Podman (+ socket), Docker, Docker Compose,
  Distrobox, uidmap for rootless containers.

### Security and performance

* SSH server off by default: no SSH server package is in the image,
  `ssh.service` and `ssh.socket` are disabled and masked, host keys are absent,
  and UFW denies `22/tcp`. The SSH client stays for Git, sshfs and KDE Connect.
* UFW enabled with `deny incoming`, `allow outgoing`, KDE Connect (1714:1764
  tcp/udp) and mDNS (5353/udp) rules, and `deny 22/tcp`;
  `ufw` and `gufw` installed, application profile in
  `etc/ufw/applications.d/dragonball-super`.
* ZRAM swap (`zram-tools`, zstd, 50% of RAM, priority 100).
* `sysctl` tuning: `fs.inotify.max_user_watches=524288`,
  `max_user_instances=1024`, `vm.max_map_count=1048576`, BBR, larger file
  limits, `nofile` 1048576 for builds and render jobs.

## Live session

* Autologin as `live` (password `live`) into Plasma Wayland.
* Live-only SDDM drop-in `20-live-autologin.conf`; the installer deletes it.
* The terminal profiles start Fish, and `fastfetch` runs on interactive start.
* The Calamares icon appears in the menu and on the desktop.

## After install

```sh
# snapshots: the install creates a "post-install baseline" snapshot
sudo snapper -c root list
sudo snapper -c root create -d "before big change"
# roll back: reboot, pick "Btrfs snapshots - rollback" in GRUB

# containers
distrobox create --name dev-arch --image archlinux:latest
distrobox enter dev-arch

# firewall
sudo ufw status verbose
```

Driver notes: the installer installs `nvidia-driver` (with
`nvidia_drm.modeset=1` for Wayland), the AMD firmware + Mesa stack, or the
Intel media stack. If the target had no network during install, the script
prints the exact `apt install` line in `/var/log/dragonball-drivers.log`.

## Project layout

```
auto/config                  every lb config option (distribution, kernel, boot)
build.sh                     build entry point, --check/--clean/--purge
scripts/get-live-build.sh    vendors Debian 13 live-build into local/
scripts/lb                   launcher for the vendored live-build
scripts/make-assets.sh       generates theme PNGs from assets/
scripts/verify.sh            static checks (shell, YAML, JSON, INI, packages, assets)
config/archives/             trixie-backports repo and kernel pin
config/package-lists/        package selection (base, desktop, dev, creative, daily, containers, installer, Plymouth)
config/hooks/normal/         chroot hooks: kernel pin, third-party, papirus orange, SSH off, fonts, Plymouth, defaults, cleanup
config/hooks/live/           binary hook: theme the ISO boot menu
config/includes.chroot/      the live system overlay (themes, configs, Calamares, scripts)
assets/                      source art for wallpaper, SDDM and GRUB backgrounds, Krillin sprite
```

## Known limits

* The ISO is built on the host with root; this repository does not ship a
  prebuilt image. A full rebuild takes about 35-45 minutes because `build.sh`
  hashes the inputs and does a clean rebuild after any config change.
* The build16 ISO is about 4.24 GB, which is larger than the 4 GiB FAT32
  file limit. Write it with `dd`; do not store it on FAT32.
* `grub-btrfs`, `papirus-folders` and VS Code are not Debian packages; the
  build fetches them from upstream without pinned versions. Offline builds
  skip them with a warning.
* If the target has no network during install, `dbs-driver-detect` only logs
  the `apt install` command in `/var/log/dragonball-drivers.log`. It does not
  retry the install later.
* Fresh-install testing was done only in QEMU with UEFI. A full LUKS2
  install, Secure Boot and real NVIDIA/AMD hardware were not tested yet.
  BIOS boot was checked in QEMU with SeaBIOS for the live ISO only; it uses
  the standard isolinux menu, not the dark GRUB theme.
* The GRUB theme was checked on the installed system in QEMU UEFI. The SDDM
  theme and the wrong-password message were checked in the live greeter
  (autologin removed, real failed PAM login), not on an installed system.
* The Plymouth `scouter` splash was checked in QEMU UEFI and BIOS live boots
  and with a LUKS2 disk unlock. Build16 shows the prompt, the star counter
  and the unlock message. The UEFI GRUB menu editor (`e` and typed keys) was
  checked on build16; the BIOS and SDDM checks were done on build14.
* The Plasma panel layout comes from the global theme's `layout.js`. If a
  profile already had a Plasma config, the layout is not reapplied.
* The live boot command line hardcodes `locales=en_US.UTF-8` and
  `keyboard-layouts=us`.
