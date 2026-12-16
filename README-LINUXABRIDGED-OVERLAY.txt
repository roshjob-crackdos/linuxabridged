LinuxAbridged overlay — vegeta + scouter splash, drop-in
=========================================================
Unzip this INTO your project root (the folder that contains config/).
Everything lands at its correct path; nothing existing is overwritten
except files with these exact new names:

  config/includes.chroot/usr/local/bin/vegeta
  config/includes.chroot/usr/share/plymouth/themes/scouter/
  config/hooks/normal/0905-scouter-plymouth.hook.chroot
  config/package-lists/08-linuxabridged.list.chroot   (plymouth + plymouth-themes)

Why the package list matters: plymouth is NOT in your current package
lists (checked config.zip + build.log), so copying the theme + hook
alone would boot with no splash at all. This adds it as its own list
file so your existing lists stay untouched.

Then rebuild. Boot should count the power level up to OVER 9000
(quiet splash is already in your bootappend). Untested on hardware —
first boot is the proof. If text sizing looks off, we tune the script.
