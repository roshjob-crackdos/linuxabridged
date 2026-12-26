# Customizing LinuxAbridged (Dragon Ball Super OS)

## Change the palette

The four colours live in two places:

| File | Purpose |
| --- | --- |
| `config/includes.chroot/usr/share/color-schemes/DragonBall-Super-Dark.colors` | KDE applications, Plasma widgets |
| `config/includes.chroot/usr/share/plasma/look-and-feel/org.dragonball.super.desktop/contents/defaults` | global theme defaults |

KDE colour files use `R,G,B` in decimal:

```
#0B0E17 -> 11,14,23      midnight background
#131826 -> 19,24,38      slate cards
#29B6F6 -> 41,182,246    electric blue (selection, focus)
#FF8F00 -> 255,143,0     Dragon Ball orange (active accents)
```

Terminal colours are separate: `~/.local/share/konsole/DragonBall-Super.colorscheme`
and `~/.config/kitty/kitty.conf`. The Starship prompt colours are in
`.config/starship.toml`, and its hex values use the `#RRGGBB` form.

## Change the folder colour

`papirus-folders -C orange --theme Papirus-Dark` runs in
`config/hooks/normal/0200-papirus-orange.hook.chroot`. Other supported colours
(`blue`, `red`, `violet`, `green`, ...) come from
`papirus-folders -l --theme Papirus-Dark`.

## Add or remove packages

Edit the matching file in `config/package-lists/`:

| File | Content |
| --- | --- |
| `01-base.list.chroot` | live system, kernel, firmware, firewall, ZRAM |
| `02-desktop.list.chroot` | Plasma, SDDM, Breeze, Papirus, KDE apps |
| `03-dev.list.chroot` | compilers, Git, Node, Rust, Neovim |
| `04-creative.list.chroot` | Blender, Krita, GIMP, Inkscape, Kdenlive, OBS, Audacity |
| `05-daily.list.chroot` | LibreOffice, Firefox, Thunderbird, VLC, GParted |
| `06-containers.list.chroot` | Flatpak, Podman, Docker, Distrobox |
| `07-installer.list.chroot` | Calamares, partition tools, GPU stack |
| `08-linuxabridged.list.chroot` | Plymouth splash (`plymouth`, `plymouth-themes`) |
| `live.list.chroot` | live-boot and live-config packages |

`./build.sh --check` verifies every name against the Debian 13 archive before
you spend an hour on a build. `build.sh` also hashes the build inputs. Any
config edit causes a clean rebuild, which takes about 35-45 minutes.

## Change the installer

Calamares config lives in `config/includes.chroot/etc/calamares/`:

* `settings.conf` - the install sequence. The three custom jobs run at fixed
  points: `shellprocess@dbs-snapper` after `services-systemd`,
  `shellprocess@dbs-drivers` after `packages`, `shellprocess@dbs-postinstall`
  right before `umount`. Calamares 3.3 needs each `shellprocess@name` entry in
  the `instances:` block. Without it, Calamares skips the job without an error.
* `modules/partition.conf` - default filesystem, LUKS, swap choices.
* `modules/mount.conf` - Btrfs subvolumes and mount options.
* `modules/shellprocess@*.conf` - which script each job runs.
* Scripts: `config/includes.chroot/usr/local/bin/dbs-*`.

Branding (title, images, slideshow, colours) is in
`etc/calamares/branding/dragonball-super/`.

## Change the boot menu

* GRUB theme: `config/includes.chroot/usr/share/grub/themes/dragonball-super/`
  (`theme.txt` and `background.png`). The selected entry uses `#FF8F00`.
* Fonts are generated from DejaVu with `grub-mkfont` by
  `config/hooks/normal/0300-theme-fonts.hook.chroot`. The same hook copies the
  real theme files to `/boot/grub/themes/dragonball-super` for the installed
  system. Use real files, not a symlink: GRUB cannot follow a symlink on a
  Btrfs subvolume.
* If you rename a font file, update `theme.txt` and both GRUB script files
  (`etc/grub.d/05_dragonball_super` and
  `config/hooks/live/0100-grub-theme.hook.binary`).
* The live ISO boot menu is themed by `config/hooks/live/0100-grub-theme.hook.binary`,
  which copies the theme into the ISO tree and patches `grub.cfg`.
  In that block, `terminal_output console` must come before the four
  `loadfont` lines and `terminal_output gfxterm` after them. If `loadfont`
  runs after `terminal_output gfxterm`, the menu editor (`e`) and command
  line (`c`) open on a black screen. Build15 had this bug; build16 fixes it.
* Timeout and kernel parameters: `etc/default/grub`.
* Snapshot rollback menu: `etc/default/grub-btrfs/config` sets
  `GRUB_BTRFS_SUBMENUNAME="Btrfs snapshots - rollback"`.
  `config/hooks/normal/0150-thirdparty.hook.chroot` saves and restores this
  file around upstream `grub-btrfs` install, because upstream overwrites it.

## Change the login screen, splash and counter

* SDDM theme: `config/includes.chroot/usr/share/sddm/themes/dragonball-super/`
  (`Main.qml`, `theme.conf`, `metadata.desktop`).
  `metadata.desktop` must keep `QtVersion=6` for Debian 13's Qt 6 greeter.
  The wrong-password message is in `Main.qml`, inside `onLoginFailed`
  ("Login failed. Check your password. Your power level is too low.").
  Build14 showed this message in the live greeter after the autologin file
  was removed and a wrong password was typed. Build16 keeps the same theme
  and message.
* SDDM selection: `config/includes.chroot/etc/sddm.conf.d/99-dragonball-super.conf`
  sets `Current=dragonball-super` and an empty `InputMethod=`. The empty value
  turns off the on-screen keyboard that can cover the password field.
* Plymouth theme: `config/includes.chroot/usr/share/plymouth/themes/scouter/`.
  `config/hooks/normal/0905-scouter-plymouth.hook.chroot` sets it as the default
  theme and rebuilds the initramfs.
  `scouter.script` uses `Plymouth.SetRefreshFunction` for the power-level
  counter (about +40 every frame, 50 frames per second). It reaches 9000 on
  its own in about 7 seconds and then holds the gold text. The LUKS password
  prompt and boot messages use a separate `prompt_sprite`. Build16 showed the
  full counter and the gold `IT'S OVER 9000!` hold in a QEMU UEFI live boot;
  build14 showed the same in QEMU UEFI and BIOS live boots.
  The password prompt builds its stars with a small loop. Plymouth 24.004
  has no `String.Repeat`, and `bullets` can be NULL on the first call.
  Build16 ships this fix: a QEMU UEFI live boot with a LUKS2 disk
  (`cryptopts=` added in the GRUB `e` editor) showed
  `Please unlock disk testluks` with 10 stars for 10 typed characters and
  `cryptsetup: testluks: set up successfully`, then the live desktop.
  Build15 showed the prompt, stars (4, then 2 after two Backspaces, then 8)
  and the same unlock message. Build14 showed `#NULL` there and no stars.
* `vegeta` counter: `config/includes.chroot/usr/local/bin/vegeta`. The Krillin
  sprite sheet is `config/includes.chroot/usr/local/share/vegeta/krillin-sprite.png`.
  Set `NO_COLOR=1` or `VEGETA_NO_SPRITE=1` to turn off the sprite.

## Change the desktop layout

The top panel and floating dock come from
`usr/share/plasma/look-and-feel/org.dragonball.super.desktop/contents/layout.js`.
It runs when Plasma creates a layout for a new user. Existing Plasma configs
keep their panels; adjust them by hand or delete
`~/.config/plasma-org.kde.plasma.desktop-appletsrc` and log in again.

## Rebuild only the images

```sh
sh scripts/make-assets.sh      # wallpaper, SDDM/GRUB backgrounds, logo, banner
```

The source art is in `assets/`. The script needs ImageMagick.

After changes, run `./build.sh --check` for the static checks. A full rebuild
with `sudo ./build.sh` is needed before the ISO changes.
