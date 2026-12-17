LinuxAbridged overlay — vegeta + scouter splash, drop-in
=========================================================
Unzip this INTO your project root (the folder that contains config/).
Everything lands at its correct path; nothing existing is overwritten
except files with these exact new names:

  config/includes.chroot/usr/local/bin/vegeta
  config/includes.chroot/usr/share/plymouth/themes/scouter/
  config/hooks/normal/0905-scouter-plymouth.hook.chroot
  config/package-lists/08-linuxabridged.list.chroot   (plymouth + plymouth-themes)

Why the package list matters: plymouth must be in a package list,
or the image boots with no splash at all. This overlay adds it as its
own list file, 08-linuxabridged.list.chroot, so existing lists stay
untouched. The package list, theme and hook are in the build12 tree.

Then rebuild with sudo ./build.sh. build.sh hashes the config inputs,
so this edit forces a clean rebuild (about 35-45 minutes). Boot should
count the power level up to OVER 9000 (quiet splash is in the
bootappend). The build12 fresh install was checked in QEMU UEFI for the
installed system, but the splash animation itself was not checked on
the display. If text sizing looks off, tune scouter.script.
