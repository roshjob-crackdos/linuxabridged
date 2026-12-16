# LinuxAbridged

A hybrid (BIOS + UEFI) live ISO for Debian 13 "Trixie" with a KDE Plasma
Wayland desktop, the Calamares installer, Btrfs snapshots with rollback from
the GRUB menu, and a developer + creative software set. The look is a
Dragon Ball Super palette: midnight `#0B0E17`, slate cards `#131826`,
electric blue `#29B6F6` and Dragon Ball orange `#FF8F00`.

Everything here is build configuration. The ISO itself is produced by
`build.sh` on a Debian/Ubuntu host with root access.

## Build

```sh
# build dependencies (Debian/Ubuntu host)
sudo apt install live-build debootstrap xorriso squashfs-tools mtools dosfstools \
     rsync xz-utils isolinux syslinux-common genisoimage imagemagick \
     python3 python3-yaml shellcheck

# static checks (no root, no chroot)
./build.sh --check

# full build: needs root and about 20 GB free, takes 30-60 minutes
sudo ./build.sh
```

The ISO lands in the project root as `live-image-amd64.hybrid.iso` with a
`.sha256` file. Write it to a USB stick:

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
| Boot | GRUB for BIOS and UEFI (shim signed), isolinux/syslinux fallback |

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
* `shellprocess@dbs-postinstall` - removes the live user and live autologin,
  sets Fish as login shell, adds the docker group, enables services, applies
  the UFW profile, cleans caches.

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
* Custom GRUB theme with generated PF2 fonts and an SDDM QML theme.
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

* UFW enabled with `deny incoming`, `allow outgoing`, KDE Connect, mDNS and
  DLNA rules; `ufw` and `gufw` installed, application profile in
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
# snapshots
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
config/package-lists/        package selection (base, desktop, dev, creative, daily, containers, installer)
config/hooks/normal/         chroot hooks: kernel check, third-party, papirus orange, fonts, defaults, cleanup
config/hooks/live/           binary hook: theme the ISO boot menu
config/includes.chroot/      the live system overlay (themes, configs, Calamares, scripts)
assets/                      source art for wallpaper, SDDM and GRUB backgrounds
```

## Known limits

* The ISO is built on the host with root; this repository does not ship a
  prebuilt image.
* `grub-btrfs`, `papirus-folders` and VS Code are not Debian packages; the
  build fetches them from upstream. Offline builds skip them with a warning.
* The Plasma panel layout comes from the global theme's `layout.js`. If a
  profile already had a Plasma config, the layout is not reapplied.
* The SDDM theme and the GRUB theme are plain QML/theme files and were not
  opened on a running display during development.
