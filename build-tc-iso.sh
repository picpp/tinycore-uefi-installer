#!/bin/bash
# Builds a UEFI live and installer ISO of Tiny Core Linux (64-bit).
#
# Run on a Linux host with Docker, in the folder that holds this file:
#
#   docker run --rm -v "$PWD":/work -w /work debian:trixie bash build-tc-iso.sh
#
# Options, passed with "-e NAME=value" before "debian:trixie":
#   KMAP=qwertz/de-latin1   keyboard layout selected when the menu opens
#                           (default: US; the boot menu can change it)
#   LAYOUTS="qwerty/uk=UK English;qwertz/hu=Hungarian"
#                           replaces the list in the boot menu's layout submenu
#   SSHKEY="ssh-ed25519 AAAA... me"
#                           public key that may log in over SSH as user tc
#   SSHPW=secret            fixed SSH password for user tc (stored readable in
#                           the ISO). With SSHKEY or SSHPW, SSH starts in every
#                           menu entry; without them only "Live system with
#                           SSH" starts it, with a random password on screen
#   EXTRA="nano"            more extensions to load at boot (space separated)
#   TCVER=17.x              Tiny Core release folder
#
# Result: CorePure64-UEFI-<version>.iso in the same folder, for example
# CorePure64-UEFI-17.1.iso, named after the release it was built from.
# The keyboard layout is chosen in the boot menu and is carried over to the
# installed system. Layout names are the paths below /usr/share/kmap in the
# kmaps extension, without ".kmap".
# Everything the ISO needs is packed into its boot image, so the live system
# and the installer work without network and without access to the ISO file.
#
# The desktop of "Live system with Desktop" is Tiny Core's default,
# flwm_topside. The installer also offers jwm and qvwm.
#
# The installer asks for keyboard, SSH, desktop, time zone and hostname before it erases
# anything. Put qvwm-setup.sh next to this file, or qvwm is not offered.
# Put qvwm-flat.tcz and qvwm-flat.tcz.dep (from the project qvwm-flat) next to
# this file as well, and the installer's qvwm choice installs that patched
# qvwm with its flat light and dark look in place of the Windows 95 look.
#
# If the chosen drive already holds an installation made by this installer,
# it offers to update it instead: kernel, system image, boot loader and the
# extensions the ISO carries are replaced; /home, /opt, saved settings and
# all other extensions are kept.
#
# Tested in the QEMU emulator with UEFI firmware and on a Dell Wyse 3040
# (live system, backup tool, installation with SSH, qvwm, time zone and
# hostname). See README.md for what was and was not verified.

set -euo pipefail

TCVER=${TCVER:-17.x}
KMAP=${KMAP:-}
EXTRA=${EXTRA:-}
SSHKEY=${SSHKEY:-}
SSHPW=${SSHPW:-}
BASE=http://tinycorelinux.net/$TCVER/x86_64
EXT="parted dosfstools grub2-multi kmaps"
ONDEMAND="openssh Xorg-7.7 flwm_topside aterm wbar Xprogs graphics-KERNEL jwm qvwm xfe"
LAYOUTS=${LAYOUTS:-"qwerty/uk=UK English;qwertz/de-latin1=German;\
qwertz/de-latin1-nodeadkeys=German (no dead keys);qwertz/sg-latin1=Swiss German;\
qwertz/fr_CH-latin1=Swiss French;azerty/fr-latin1=French;azerty/be-latin1=Belgian;\
qwerty/es=Spanish;qwerty/it=Italian;qwerty/pt-latin1=Portuguese;\
qwerty/br-abnt2=Brazilian;qwerty/nl=Dutch;qwerty/dk-latin1=Danish;\
qwerty/no-latin1=Norwegian;qwerty/fi-latin1=Swedish and Finnish;qwerty/pl=Polish;\
qwertz/cz=Czech;qwertz/hu=Hungarian;qwerty/tr_q-latin5=Turkish;qwerty/ru=Russian"}

# ---------------------------------------------------------------- tools
need() { command -v "$1" > /dev/null 2>&1; }
if ! need grub-mkrescue || ! need xorriso || ! need mformat || ! need cpio \
   || ! need wget || [ ! -d /usr/lib/grub/x86_64-efi ]; then
  if need apt-get && [ "$(id -u)" = 0 ]; then
    echo "== Installing build tools"
    apt-get update -q
    apt-get install -y -q --no-install-recommends wget cpio gzip xorriso squashfs-tools \
      mtools grub-common grub-pc-bin grub-efi-amd64-bin
  else
    echo "Missing tools. Needed: grub-mkrescue with the x86_64-efi modules,"
    echo "xorriso, mtools, cpio, wget. Run this in the Debian container."
    exit 1
  fi
fi

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
ISO=$W/iso
ST=$W/stage
OPT=$ST/tmp/builtin/optional
mkdir -p "$ISO/boot/grub" "$OPT" "$ST/opt/tcinstall" "$ST/usr/bin" "$ST/etc/profile.d"

# ---------------------------------------------------------------- kernel and system image
echo "== Downloading kernel and system image ($TCVER)"
for f in vmlinuz64 corepure64.gz; do
  wget -nv -O "$ST/opt/tcinstall/$f" "$BASE/release/distribution_files/$f"
  wget -nv -O "$W/$f.md5.txt" "$BASE/release/distribution_files/$f.md5.txt"
  (cd "$ST/opt/tcinstall" && md5sum -c "$W/$f.md5.txt")
done

KVER=${KVER:-$(grep -a -o '[0-9]\+\.[0-9]\+\.[0-9]\+-tinycore64' "$ST/opt/tcinstall/vmlinuz64" |
  head -n 1 || true)}
if [ -z "$KVER" ]; then
  echo "Could not read the kernel version from vmlinuz64."
  echo "Pass it by hand, for example: -e KVER=6.18.35-tinycore64"
  exit 1
fi
echo "   kernel version: $KVER"

# Release number, read from the system image itself (for example 17.1).
REL=$( (gzip -dc "$ST/opt/tcinstall/corepure64.gz" 2> /dev/null |
  cpio -i --quiet --to-stdout usr/share/doc/tc/release.txt 2> /dev/null || true) |
  tr -cd '0-9A-Za-z.' | head -c 20)
if [ -z "$REL" ]; then
  REL=$(wget -q -O - "$BASE/release/" |
    grep -o 'CorePure64-[0-9][0-9.]*\.iso' | head -n 1 |
    sed 's/^CorePure64-//; s/\.iso$//' || true)
fi
[ -n "$REL" ] || REL=$TCVER
echo "   release: $REL"
OUT=$PWD/CorePure64-UEFI-$REL.iso

# ---------------------------------------------------------------- extensions
fetch_ext() {
  local n d
  n=${1%.tcz}
  n=${n/%-KERNEL/-$KVER}
  [ -f "$OPT/$n.tcz" ] && return 0
  echo "   $n.tcz"
  wget -q -O "$OPT/$n.tcz" "$BASE/tcz/$n.tcz" || { echo "Download failed: $n.tcz"; exit 1; }
  wget -q -O "$OPT/$n.tcz.md5.txt" "$BASE/tcz/$n.tcz.md5.txt" ||
    { echo "Download failed: $n.tcz.md5.txt"; exit 1; }
  (cd "$OPT" && md5sum -c --quiet "$n.tcz.md5.txt")
  if wget -q -O "$OPT/$n.tcz.dep" "$BASE/tcz/$n.tcz.dep"; then
    for d in $(tr -d '\r' < "$OPT/$n.tcz.dep" | awk '{print $1}'); do
      fetch_ext "$d"
    done
  else
    rm -f "$OPT/$n.tcz.dep"
  fi
}

EXT="$EXT $EXTRA"
echo "== Downloading extensions and their dependencies"
: > "$ST/tmp/builtin/onboot.lst"
for e in $EXT; do
  fetch_ext "$e"
  e=${e%.tcz}
  echo "${e/%-KERNEL/-$KVER}.tcz" >> "$ST/tmp/builtin/onboot.lst"
done
# Bundled but loaded only when chosen in the boot menu: SSH server and desktop.
for e in $ONDEMAND; do
  fetch_ext "$e"
done
# Optional: the patched qvwm with the flat look, if it lies next to this file.
# Its dependencies are those of qvwm, which were fetched just above.
if [ -f "$PWD/qvwm-flat.tcz" ]; then
  if [ ! -f "$PWD/qvwm-flat.tcz.dep" ]; then
    echo "qvwm-flat.tcz is here but qvwm-flat.tcz.dep is missing."; exit 1
  fi
  echo "   qvwm-flat.tcz (from this folder)"
  if [ -f "$PWD/qvwm-flat.tcz.md5.txt" ]; then (cd "$PWD" && md5sum -c --quiet qvwm-flat.tcz.md5.txt); fi
  cp "$PWD/qvwm-flat.tcz" "$PWD/qvwm-flat.tcz.dep" "$OPT/"
  for d in $(tr -d '\r' < "$PWD/qvwm-flat.tcz.dep" | awk '{print $1}'); do
    fetch_ext "$d"
  done
fi

# Keyboard layouts the installer offers: the same list as the boot menu.
{ echo "us=US English"; echo "$LAYOUTS" | tr ';' '\n' | sed '/^$/d'; } > "$ST/opt/tcinstall/layouts"
if [ -n "$KMAP" ] && ! grep -q "^$KMAP=" "$ST/opt/tcinstall/layouts"; then
  echo "$KMAP=$KMAP" >> "$ST/opt/tcinstall/layouts"
fi

# ---------------------------------------------------------------- installer
cat > "$ST/usr/bin/tc-uefi-install" << 'INSTALLER_END'
#!/bin/sh
# Installs Tiny Core Linux to one drive for UEFI boot.
#   tc-uefi-install            asks for the drive
#   tc-uefi-install mmcblk0    installs to the named drive
# EVERYTHING ON THE DRIVE IS ERASED, unless the drive holds an installation
# made by this installer and you choose to update it. Run as user tc.

set -e
SRC=/opt/tcinstall

# ---- optional settings, asked before anything is erased
SSH=no; DESK=none; TZR=""; HN=""
ask_options() {
  # Keyboard first, so that the password below is typed with the right layout.
  KEYMAP=""
  if [ -f /etc/sysconfig/keymap ]; then . /etc/sysconfig/keymap; fi
  KEYMAP=${KEYMAP:-us}
  if [ -f $SRC/layouts ]; then
    echo "Keyboard layout:"
    awk -F= '{n[NR] = $2} END {h = int((NR + 1) / 2)
      for (i = 1; i <= h; i++) printf "  %2d) %-28s %s\n", i, n[i],
        (i + h <= NR ? sprintf("%2d) %s", i + h, n[i + h]) : "")}' $SRC/layouts
    while :; do
      printf "Choice [keep %s]: " "$KEYMAP"; read A
      case "$A" in
        "") break ;;
        *[!0-9]*) continue ;;
      esac
      K=$(sed -n "${A}p" $SRC/layouts | cut -d= -f1)
      if [ -z "$K" ]; then continue; fi
      F=/usr/share/kmap/$K.kmap
      if [ "$K" = us ]; then F=/usr/share/kmap/qwerty/us.kmap; fi
      if [ ! -f $F ]; then echo "This layout is not in the ISO."; continue; fi
      sudo loadkmap < $F
      echo "KEYMAP=$K" | sudo tee /etc/sysconfig/keymap > /dev/null
      KEYMAP=$K
      echo "Keyboard layout is now $K."
      break
    done
    echo
  fi

  printf "Enable SSH on the installed system? [y/N]: "
  read A
  case "$A" in
    y|Y)
      SSH=yes
      echo "Set the password for user tc (used for SSH)."
      until sudo passwd tc; do
        printf "Password not set. Try again? [Y/n]: "; read A
        case "$A" in n|N) SSH=no; break ;; esac
      done ;;
  esac

  echo
  echo "Desktop:"
  echo "  1) none, text console only"
  echo "  2) flwm_topside (Tiny Core default)"
  echo "  3) jwm (taskbar and start menu)"
  if [ -f $SRC/qvwm-setup.sh ]; then
    if [ -f /tmp/builtin/optional/qvwm-flat.tcz ]; then echo "  4) qvwm (flat look, light and dark)"
    else echo "  4) qvwm (Windows 95 look)"; fi
  fi
  while :; do
    printf "Choice [1]: "; read A
    case "$A" in
      ""|1) DESK=none ;;
      2) DESK=flwm_topside ;;
      3) DESK=jwm ;;
      4) [ -f $SRC/qvwm-setup.sh ] || continue; DESK=qvwm ;;
      *) continue ;;
    esac
    break
  done

  echo
  echo "Time zone:"
  echo "   0) UTC, no setting           8) Asia/Kolkata"
  echo "   1) Europe/London             9) Asia/Shanghai"
  echo "   2) Europe/Berlin            10) Asia/Tokyo"
  echo "   3) Europe/Athens            11) Australia/Sydney"
  echo "   4) Europe/Moscow            12) America/Sao_Paulo"
  echo "   5) America/New_York         13) America/Chicago"
  echo "   6) America/Los_Angeles      14) America/Denver"
  echo "   7) Asia/Dubai"
  echo "  or a fixed offset from UTC without summer time, such as +1 or -5"
  while :; do
    printf "Choice [0]: "; read A
    case "$A" in
      ""|0) TZR="" ;;
      1) TZR="GMT0BST,M3.5.0/1,M10.5.0" ;;
      2) TZR="CET-1CEST,M3.5.0,M10.5.0/3" ;;
      3) TZR="EET-2EEST,M3.5.0/3,M10.5.0/4" ;;
      4) TZR="MSK-3" ;;
      5) TZR="EST5EDT,M3.2.0,M11.1.0" ;;
      6) TZR="PST8PDT,M3.2.0,M11.1.0" ;;
      7) TZR="GST-4" ;;
      8) TZR="IST-5:30" ;;
      9) TZR="CST-8" ;;
      10) TZR="JST-9" ;;
      11) TZR="AEST-10AEDT,M10.1.0,M4.1.0/3" ;;
      12) TZR="BRT3" ;;
      13) TZR="CST6CDT,M3.2.0,M11.1.0" ;;
      14) TZR="MST7MDT,M3.2.0,M11.1.0" ;;
      # POSIX counts the other way round: UTC+1 is written UTC-1
      +[1-9]|+1[0-4]) TZR="UTC-${A#+}" ;;
      -[1-9]|-1[0-2]) TZR="UTC+${A#-}" ;;
      *) continue ;;
    esac
    break
  done

  echo
  while :; do
    printf "Hostname, from letters, digits and hyphens [box]: "; read A
    case "$A" in
      "") HN="" ;;
      -*|*-|*[!A-Za-z0-9-]*) echo "Not a valid hostname."; continue ;;
      *) if [ ${#A} -gt 63 ]; then echo "Too long, 63 characters at most."; continue; fi
         HN=$A ;;
    esac
    break
  done
}

# Copies one bundled extension ($1, without .tcz) and everything it depends on
# to the data partition. Extensions that were not chosen stay off the drive.
copy_ext() {
  local d
  if [ -f $T/optional/$1.tcz ]; then return 0; fi
  if [ ! -f /tmp/builtin/optional/$1.tcz ]; then echo "Missing in the ISO: $1.tcz"; exit 1; fi
  sudo cp /tmp/builtin/optional/$1.tcz* $T/optional/
  if [ -f /tmp/builtin/optional/$1.tcz.dep ]; then
    for d in $(tr -d '\r' < /tmp/builtin/optional/$1.tcz.dep); do
      d=${d%.tcz}
      case "$d" in *-KERNEL) d=${d%-KERNEL}-$(uname -r) ;; esac
      copy_ext $d
    done
  fi
}

# Puts extensions and a first-login setup onto the data partition ($1).
write_options() {
  if [ $SSH = no ] && [ $DESK = none ]; then return 0; fi
  T=$1/tce
  L=""
  if [ $SSH = yes ]; then L="openssh"; fi
  if [ $DESK != none ]; then
    L="$L Xorg-7.7 flwm_topside aterm Xprogs graphics-$(uname -r)"
    case $DESK in
      flwm_topside) L="$L wbar" ;;
      jwm) L="$L wbar jwm" ;;
      qvwm)
        if [ -f /tmp/builtin/optional/qvwm-flat.tcz ]; then L="$L qvwm-flat xfe"
        else L="$L qvwm xfe"; fi ;;
    esac
  fi
  for e in $L; do
    copy_ext $e
    echo $e.tcz | sudo tee -a $T/onboot.lst > /dev/null
  done

  W=$(mktemp -d)
  mkdir -p $W/etc/profile.d $W/usr/local/share/tcsetup $W/etc/X11/xorg.conf.d
  F="etc/profile.d/tcsetup.sh"
  # The desktop gets the keyboard layout of the console.
  XKB=""
  if [ $DESK != none ] && [ -n "$(tc-xkbconf)" ]; then
    XKB=etc/X11/xorg.conf.d/10-keyboard.conf
    tc-xkbconf > $W/$XKB
  fi
  {
    echo 'if [ "$(id -un)" = tc ] && [ -z "$SSH_CONNECTION" ] && [ ! -e "$HOME/.tcsetup_done" ]; then'
    echo '  echo "First start: finishing the setup ..."'
    echo "  sed -i '/^opt\$/d; /^home\$/d' /opt/.filetool.lst"
    echo '  add() { grep -qx "$1" /opt/.filetool.lst || echo "$1" >> /opt/.filetool.lst; }'
    echo '  add etc/shadow'
    if [ $SSH = yes ]; then
      echo '  [ -f /usr/local/etc/ssh/sshd_config ] || sudo cp /usr/local/etc/ssh/sshd_config.orig /usr/local/etc/ssh/sshd_config'
      echo '  add usr/local/etc/ssh'
      echo "  grep -q 'init.d/openssh' /opt/bootlocal.sh || echo '/usr/local/etc/init.d/openssh start' | sudo tee -a /opt/bootlocal.sh > /dev/null"
      echo '  sudo /usr/local/etc/init.d/openssh start'
    fi
    if [ -n "$XKB" ]; then echo "  add $XKB"; fi
    if [ $DESK != none ]; then
      echo '  for f in .xsession .Xdefaults .setbackground; do [ -e "$HOME/$f" ] || cp -p "/etc/skel/$f" "$HOME/"; done'
      echo '  mkdir -p "$HOME/.X.d"'
    fi
    if [ $DESK = qvwm ]; then echo '  sh /usr/local/share/tcsetup/qvwm-setup.sh'; fi
    echo '  touch "$HOME/.tcsetup_done"'
    echo '  filetool.sh -b'
    echo 'fi'
  } > $W/$F
  if [ -n "$XKB" ]; then F="$F $XKB"; fi
  if [ $DESK = qvwm ]; then
    cp $SRC/qvwm-setup.sh $W/usr/local/share/tcsetup/
    F="$F usr/local/share/tcsetup/qvwm-setup.sh"
  fi
  if [ $SSH = yes ]; then sudo cp -p /etc/shadow $W/etc/shadow; F="$F etc/shadow"; fi
  # Only files are packed, so system folders keep their owners and modes.
  sudo tar -C $W -czf $T/mydata.tgz $F
  sudo rm -rf $W
}

# ---- update of an existing installation
# Label of a partition ($1), empty if it has none.
label_of() {
  sudo blkid $1 2> /dev/null | sed -n 's/.* LABEL="\([^"]*\)".*/\1/p'
}

# True if the drive holds an installation made by this installer: the two
# partitions with their labels, the boot files and the tce folder.
find_existing() {
  local ok
  if [ ! -b /dev/${P}1 ] || [ ! -b /dev/${P}2 ]; then return 1; fi
  if [ "$(label_of /dev/${P}1)" != EFI ] || [ "$(label_of /dev/${P}2)" != TCDATA ]; then return 1; fi
  sudo mkdir -p /mnt/${P}1 /mnt/${P}2
  if ! sudo mount -o ro /dev/${P}1 /mnt/${P}1 2> /dev/null; then return 1; fi
  if ! sudo mount -o ro /dev/${P}2 /mnt/${P}2 2> /dev/null; then sudo umount /mnt/${P}1; return 1; fi
  ok=yes
  for f in /mnt/${P}1/boot/vmlinuz64 /mnt/${P}1/boot/corepure64.gz \
           /mnt/${P}1/EFI/BOOT/BOOTX64.EFI /mnt/${P}1/EFI/BOOT/grub/grub.cfg; do
    if [ ! -f $f ]; then ok=no; fi
  done
  if [ ! -d /mnt/${P}2/tce/optional ]; then ok=no; fi
  if [ $ok = yes ] && ! grep -q 'tce=LABEL=TCDATA/tce' /mnt/${P}1/EFI/BOOT/grub/grub.cfg; then ok=no; fi
  sudo umount /mnt/${P}1 /mnt/${P}2
  [ $ok = yes ]
}

# Kernel version an extension name ($1, without .tcz) is bound to, or empty.
kver_of() {
  echo "$1" | sed -n 's/.*-\([0-9][0-9.]*-tinycore64\)$/\1/p'
}

# Replaces what this ISO carries and keeps everything else.
do_update() {
  local E M B NEWK OLDK SYS REPL OLDMOD NOMOD OWN SAMEN n v b f A NEED FREE FLATSW SETUP HASQ DEF
  E=/mnt/${P}1; M=/mnt/${P}2; T=$M/tce; B=/tmp/builtin/optional
  NEWK=$(uname -r)
  sudo mount /dev/${P}1 $E
  sudo mount /dev/${P}2 $M
  trap 'sudo umount /mnt/'${P}'1 /mnt/'${P}'2 2> /dev/null || true' EXIT

  # ---- what would change; nothing is written yet
  OLDK=$(strings $E/boot/vmlinuz64 | grep -oE '[0-9]+\.[0-9]+\.[0-9]+-tinycore64' | head -n 1 || true)
  SYS=same
  for f in vmlinuz64 corepure64.gz; do
    if ! cmp -s $SRC/$f $E/boot/$f; then SYS=differs; fi
  done
  REPL=""; OLDMOD=""; NOMOD=""; OWN=""; SAMEN=0
  for f in $T/optional/*.tcz; do
    if [ ! -f "$f" ]; then continue; fi
    n=$(basename $f .tcz)
    v=$(kver_of $n)
    if [ -n "$v" ] && [ "$v" != "$NEWK" ]; then
      b=${n%-$v}
      if [ -f $B/$b-$NEWK.tcz ]; then OLDMOD="$OLDMOD $n"; else NOMOD="$NOMOD $n"; fi
    elif [ -f $B/$n.tcz ]; then
      if cmp -s $f $B/$n.tcz; then SAMEN=$((SAMEN + 1)); else REPL="$REPL $n"; fi
    else
      OWN="$OWN $n"
    fi
  done

  HASQ=no
  if [ -f $T/onboot.lst ]; then
    if grep -qx 'qvwm.tcz' $T/onboot.lst; then HASQ=classic; fi
    if grep -qx 'qvwm-flat.tcz' $T/onboot.lst; then HASQ=flat; fi
  fi
  FLATSW=no; SETUP=no
  if [ $HASQ = classic ] && [ -f $B/qvwm-flat.tcz ]; then
    echo
    echo "The installed desktop is qvwm with the Windows 95 look. This ISO carries"
    echo "qvwm with the flat look (light, dark and classic)."
    printf "Switch to it? [Y/n]: "; read A
    case "$A" in n|N) ;; *) FLATSW=yes ;; esac
  fi
  if [ $HASQ != no ] && [ -f $SRC/qvwm-setup.sh ] && [ -f $M/opt/bootsync.sh ]; then
    echo
    echo "The qvwm desktop can be set up again at the next start, with the menus,"
    echo "shortcuts and themes of this ISO. That rewrites ~/.qvwmrc and the files in"
    echo "~/.qvwm; your own changes to them are lost. A copy of ~/.qvwmrc is kept"
    echo "as ~/.qvwmrc.before-update."
    if [ $FLATSW = yes ]; then
      echo "Without it the flat themes are not set up and the look stays as it is."
      DEF=y; printf "Set up the desktop again? [Y/n]: "
    else
      DEF=n; printf "Set up the desktop again? [y/N]: "
    fi
    read A
    case "${A:-$DEF}" in y|Y) SETUP=yes ;; esac
  fi

  # ---- room for the new extensions
  NEED=4096
  for n in $REPL; do NEED=$((NEED + $(wc -c < $B/$n.tcz) / 1024)); done
  for n in $OLDMOD; do v=$(kver_of $n); NEED=$((NEED + $(wc -c < $B/${n%-$v}-$NEWK.tcz) / 1024)); done
  if [ $FLATSW = yes ]; then NEED=$((NEED + 1024)); fi
  FREE=$(df -k $M | tail -n 1 | awk '{print $(NF - 2)}')
  if [ "$FREE" -lt "$NEED" ]; then
    echo "Not enough room on the data partition: $NEED KB needed, $FREE KB free."
    echo "Stopped. Nothing was changed."
    exit 1
  fi

  echo
  echo "Update of /dev/$D ($MODEL):"
  if [ $SYS = differs ]; then
    echo "  Kernel and system image: replaced (${OLDK:-unknown} -> $NEWK)"
  else
    echo "  Kernel and system image: already the same as in this ISO"
  fi
  echo "  Boot loader: installed again; the boot menu and its options are kept"
  echo "  Extensions replaced by this ISO's version:${REPL:- none}"
  if [ -n "$OLDMOD" ]; then echo "  Replaced by the version for the new kernel:$OLDMOD"; fi
  if [ $FLATSW = yes ]; then echo "  qvwm: replaced by qvwm-flat"; fi
  if [ $SETUP = yes ]; then echo "  qvwm desktop: set up again at the next start"; fi
  echo "  Already current: $SAMEN extensions"
  echo "  Kept as they are: /home, /opt, saved settings and passwords,"
  echo "    and the extensions that are not on this ISO:${OWN:- none}"
  if [ -n "$NOMOD" ]; then
    echo "  WARNING: made for the old kernel, and this ISO has no newer version:"
    echo "   $NOMOD"
    echo "    They stay on the drive but will not load until you replace them."
  fi
  echo "Have you made a backup? If not, stop here and run: tc-backup"
  printf "Type the drive name again to update: "
  read A
  if [ "$A" != "$D" ]; then
    echo "Stopped. Nothing was changed."
    exit 1
  fi

  echo "== Updating extensions"
  for n in $REPL; do
    sudo rm -f $T/optional/$n.tcz.dep $T/optional/$n.tcz.md5.txt
    sudo cp $B/$n.tcz* $T/optional/
    cmp $B/$n.tcz $T/optional/$n.tcz
  done
  # A newer version may depend on extensions the old one did not need.
  for n in $REPL; do
    if [ -f $B/$n.tcz.dep ]; then
      for b in $(tr -d '\r' < $B/$n.tcz.dep); do
        b=${b%.tcz}
        case "$b" in *-KERNEL) b=${b%-KERNEL}-$NEWK ;; esac
        copy_ext $b
      done
    fi
  done
  for n in $OLDMOD; do v=$(kver_of $n); copy_ext ${n%-$v}-$NEWK; done
  if [ $FLATSW = yes ]; then copy_ext qvwm-flat; fi
  if [ -f $T/onboot.lst ]; then
    cp $T/onboot.lst /tmp/onboot.new
    for n in $OLDMOD; do
      v=$(kver_of $n)
      sed -i "s/^$n\.tcz\$/${n%-$v}-$NEWK.tcz/" /tmp/onboot.new
    done
    if [ $FLATSW = yes ]; then sed -i 's/^qvwm\.tcz$/qvwm-flat.tcz/' /tmp/onboot.new; fi
  fi
  sync

  if [ $SYS = differs ]; then
    echo "== Replacing kernel and system image"
    sudo cp $SRC/vmlinuz64 $SRC/corepure64.gz $E/boot/
  fi
  if [ -f /tmp/onboot.new ]; then
    sudo cp /tmp/onboot.new $T/onboot.lst
    rm -f /tmp/onboot.new
  fi
  for n in $OLDMOD; do
    sudo rm -f $T/optional/$n.tcz $T/optional/$n.tcz.dep $T/optional/$n.tcz.md5.txt
  done

  if [ $SETUP = yes ]; then
    # One-time setup at the next login of user tc, before the desktop starts.
    sudo mkdir -p $M/opt/tcsetup
    sudo cp $SRC/qvwm-setup.sh $M/opt/tcsetup/qvwm-setup.sh
    sudo tee $M/opt/tcsetup/pending.sh > /dev/null << 'PENDING_END'
if [ "$(id -un)" = tc ] && [ -z "$SSH_CONNECTION" ] && [ -f /opt/tcsetup/pending.sh ]; then
  echo "After the update: setting up the qvwm desktop again ..."
  if [ -f "$HOME/.qvwmrc" ]; then cp -p "$HOME/.qvwmrc" "$HOME/.qvwmrc.before-update"; fi
  if sh /opt/tcsetup/qvwm-setup.sh; then
    sudo rm -f /opt/tcsetup/pending.sh /etc/profile.d/tcupdate.sh
    sudo sed -i '/tcsetup\/pending.sh/d' /opt/bootsync.sh
  fi
fi
PENDING_END
    if ! grep -q 'tcsetup/pending.sh' $M/opt/bootsync.sh; then
      echo '[ -f /opt/tcsetup/pending.sh ] && cp /opt/tcsetup/pending.sh /etc/profile.d/tcupdate.sh' |
        sudo tee -a $M/opt/bootsync.sh > /dev/null
    fi
  fi
  sudo chown -R tc:staff $T

  echo "== Installing the boot loader again"
  sudo cp $E/EFI/BOOT/grub/grub.cfg /tmp/grub.cfg.keep
  sudo grub-install --target=x86_64-efi --removable --no-nvram \
    --efi-directory=$E --boot-directory=$E/EFI/BOOT
  if ! cmp -s /tmp/grub.cfg.keep $E/EFI/BOOT/grub/grub.cfg; then
    sudo cp /tmp/grub.cfg.keep $E/EFI/BOOT/grub/grub.cfg
  fi
  sudo rm -f /tmp/grub.cfg.keep

  echo "== Result"
  ls -l $E/EFI/BOOT/BOOTX64.EFI $E/EFI/BOOT/grub/grub.cfg $E/boot
  cmp $SRC/vmlinuz64 $E/boot/vmlinuz64
  cmp $SRC/corepure64.gz $E/boot/corepure64.gz
  sync
  sudo umount $E $M
  trap - EXIT
  echo
  echo "Update finished. No error reported."
  echo "Now run: sudo poweroff"
  echo "Remove the installation medium once the power is off."
}

if [ "$(id -u)" = "0" ]; then
  echo "Run this as user tc, without sudo."
  exit 1
fi
for t in parted mkfs.vfat grub-install; do
  if ! which $t > /dev/null 2>&1; then
    echo "The tool $t is not loaded. The bundled extensions did not start."
    echo "Try: tce-load -i -t /tmp/builtin parted dosfstools grub2-multi"
    exit 1
  fi
done

D="$1"
if [ -z "$D" ]; then
  echo
  echo "Drives in this computer:"
  awk '$4 ~ /^(sd[a-z]+|mmcblk[0-9]+|nvme[0-9]+n[0-9]+)$/ {
    printf "  %-10s %7d MB\n", $4, $3/1024}' /proc/partitions
  echo
  echo "Internal eMMC storage is mmcblk0, NVMe is nvme0n1, SATA and USB drives are sda, sdb, ..."
  printf "Drive to install to (empty = stop): "
  read D
fi
if [ -z "$D" ]; then
  echo "Stopped. Nothing was changed."
  exit 1
fi
if [ ! -b "/dev/$D" ]; then
  echo "/dev/$D is not a drive."
  exit 1
fi
if grep -q "^/dev/$D" /proc/mounts; then
  echo "/dev/$D is in use (mounted). Unmount it first, or pick the right drive."
  exit 1
fi

case "$D" in
  mmcblk*|nvme*) P="${D}p" ;;
  *)             P="$D" ;;
esac

BLOCKS=$(awk -v d="$D" '$4 == d {print $3}' /proc/partitions)
MODEL=$(cat /sys/block/$D/device/model /sys/block/$D/device/name 2> /dev/null | head -n 1)

if find_existing; then
  echo
  echo "An installation made by this installer is on /dev/$D."
  echo "  1) Update it. Replaced: kernel, system image, boot loader and the"
  echo "     extensions this ISO carries. Kept: /home, /opt, saved settings,"
  echo "     passwords and all other extensions"
  echo "  2) Erase the drive and install anew"
  while :; do
    printf "Choice [1]: "; read A
    case "$A" in
      ""|1) do_update; exit 0 ;;
      2) break ;;
    esac
  done
  echo
fi

ask_options
echo
echo "Selected: keyboard $KEYMAP, SSH $SSH, desktop $DESK, time zone ${TZR:-UTC}, hostname ${HN:-box}"
echo "Drive /dev/$D ($MODEL), about $((BLOCKS / 1024)) MB, will be ERASED completely."
echo "Have you made a backup? If not, stop here and run: tc-backup"
printf "Type the drive name again to erase it and install: "
read ANSWER
if [ "$ANSWER" != "$D" ]; then
  echo "Stopped. Nothing was changed."
  exit 1
fi

echo "== Partitioning and formatting /dev/$D"
sudo parted -s /dev/$D mklabel gpt
sudo parted -s /dev/$D mkpart ESP fat32 1MiB 257MiB
sudo parted -s /dev/$D set 1 esp on
sudo parted -s /dev/$D mkpart tc ext4 257MiB 100%
sudo partprobe /dev/$D 2> /dev/null || true
N=0
while [ ! -b /dev/${P}2 ] && [ $N -lt 10 ]; do sleep 1; N=$((N + 1)); done
sudo mkfs.vfat -F 32 -n EFI /dev/${P}1
sudo mkfs.ext4 -F -E nodiscard -L TCDATA /dev/${P}2

echo "== Copying Tiny Core"
sudo mkdir -p /mnt/${P}1 /mnt/${P}2
sudo mount /dev/${P}1 /mnt/${P}1
sudo mount /dev/${P}2 /mnt/${P}2
sudo mkdir -p /mnt/${P}1/boot /mnt/${P}2/tce/optional
sudo cp $SRC/vmlinuz64 $SRC/corepure64.gz /mnt/${P}1/boot/
cmp $SRC/vmlinuz64 /mnt/${P}1/boot/vmlinuz64
cmp $SRC/corepure64.gz /mnt/${P}1/boot/corepure64.gz

# Keep the keyboard layout of the live system.
KOPT=""
KEYMAP=""
if [ -f /etc/sysconfig/keymap ]; then . /etc/sysconfig/keymap; fi
if [ -n "$KEYMAP" ] && [ "$KEYMAP" != "us" ] && [ -f /tmp/builtin/optional/kmaps.tcz ]; then
  sudo cp /tmp/builtin/optional/kmaps.tcz* /mnt/${P}2/tce/optional/
  echo kmaps.tcz | sudo tee -a /mnt/${P}2/tce/onboot.lst > /dev/null
  KOPT=" kmap=$KEYMAP"
fi
write_options /mnt/${P}2
if [ $DESK != none ] && [ $DESK != flwm_topside ]; then KOPT="$KOPT desktop=$DESK"; fi
if [ -n "$TZR" ]; then KOPT="$KOPT tz=$TZR"; fi
# /opt on the data partition. At the first start Tiny Core copies its own
# files into it only where none exists, so the files written here are kept.
sudo mkdir -p /mnt/${P}2/opt
# Backup list: /home and /opt are on this partition already, so the default
# entries "opt" and "home" would only pack them a second time. The list must
# not be empty; etc/shadow keeps the passwords.
echo etc/shadow | sudo tee /mnt/${P}2/opt/.filetool.lst > /dev/null
sudo chown root:staff /mnt/${P}2/opt/.filetool.lst
sudo chmod 664 /mnt/${P}2/opt/.filetool.lst
# Hostname: Tiny Core sets it in /opt/bootsync.sh.
if [ -n "$HN" ]; then
  sudo cp -p /opt/bootsync.sh /mnt/${P}2/opt/bootsync.sh
  sudo sed -i "s/sethostname .*/sethostname $HN/" /mnt/${P}2/opt/bootsync.sh
  grep -q "sethostname $HN\$" /mnt/${P}2/opt/bootsync.sh
fi
sudo chown -R tc:staff /mnt/${P}2/tce

echo "== Installing the boot loader"
sudo grub-install --target=x86_64-efi --removable --no-nvram \
  --efi-directory=/mnt/${P}1 \
  --boot-directory=/mnt/${P}1/EFI/BOOT

sudo tee /mnt/${P}1/EFI/BOOT/grub/grub.cfg > /dev/null << GRUBCFG_END
insmod all_video
set gfxpayload=keep
set default=0
set timeout=3

menuentry "Tiny Core Linux" {
  linux /boot/vmlinuz64 tce=LABEL=TCDATA/tce home=LABEL=TCDATA \
opt=LABEL=TCDATA waitusb=10:LABEL=TCDATA$KOPT
  initrd /boot/corepure64.gz
}
GRUBCFG_END

echo "== Result"
ls -l /mnt/${P}1/EFI/BOOT/BOOTX64.EFI /mnt/${P}1/EFI/BOOT/grub/grub.cfg /mnt/${P}1/boot
sudo umount /mnt/${P}1 /mnt/${P}2

echo
echo "Finished. The four files above must be listed and not 0 bytes."
echo "Now run: sudo poweroff"
echo "Remove the installation medium once the power is off."
INSTALLER_END

if [ -f "$PWD/qvwm-setup.sh" ]; then cp "$PWD/qvwm-setup.sh" "$ST/opt/tcinstall/"
else echo "   note: qvwm-setup.sh not found here, the installer will not offer qvwm"; fi

# ---------------------------------------------------------------- keyboard layout for the desktop
cat > "$ST/usr/bin/tc-xkbconf" << 'XKB_END'
#!/bin/sh
# Prints a settings file for the graphics server that gives the desktop the
# same keyboard layout as the console. Prints nothing for US English.
# The console layout comes from the boot setting kmap=, the desktop has its own.
KEYMAP=""
if [ -f /etc/sysconfig/keymap ]; then . /etc/sysconfig/keymap; fi
K=${1:-$KEYMAP}
K=${K##*/}
V=""; O=""
case "$K" in
  ""|us) exit 0 ;;
  uk) L=gb ;;
  de-latin1) L=de ;;
  de-latin1-nodeadkeys) L=de; V=nodeadkeys ;;
  sg-latin1) L=ch ;;
  fr_CH-latin1) L=ch; V=fr ;;
  fr-latin1) L=fr ;;
  be-latin1) L=be ;;
  pt-latin1) L=pt ;;
  br-abnt2) L=br ;;
  dk-latin1) L=dk ;;
  no-latin1) L=no ;;
  fi-latin1) L=fi ;;
  tr_q-latin5) L=tr ;;
  ru) L=us,ru; O=grp:alt_shift_toggle ;;
  *) L=${K%%[-_]*} ;;
esac
echo 'Section "InputClass"'
echo '	Identifier "keyboard layout"'
echo '	MatchIsKeyboard "on"'
echo "	Option \"XkbLayout\" \"$L\""
if [ -n "$V" ]; then echo "	Option \"XkbVariant\" \"$V\""; fi
if [ -n "$O" ]; then echo "	Option \"XkbOptions\" \"$O\""; fi
echo 'EndSection'
XKB_END

# ---------------------------------------------------------------- backup helper
cat > "$ST/usr/bin/tc-backup" << 'BACKUP_END'
#!/bin/sh
# Copies a whole drive into a compressed image file on another drive
# and checks the copy. Run as user tc.

set -e
if [ "$(id -u)" = "0" ]; then
  echo "Run this as user tc, without sudo."
  exit 1
fi

echo "Drives and partitions:"
awk '$4 ~ /^(sd[a-z]+[0-9]*|mmcblk[0-9]+(p[0-9]+)?|nvme[0-9]+n[0-9]+(p[0-9]+)?)$/ {
    printf "  %-12s %7d MB\n", $4, $3/1024}' /proc/partitions
echo
# Shows how far a running program has read its input: name, total bytes.
show_progress() {
  SEEN=""
  sleep 1
  while PID=$(pidof -s "$1") && [ -n "$PID" ]; do
    POS=$(sudo awk '/^pos:/ {print $2}' /proc/$PID/fdinfo/0 2> /dev/null || true)
    if [ -n "$POS" ] && [ "$2" -gt 0 ]; then
      printf "\r   %3d %%   %d of %d MB   " $((POS * 100 / $2)) $((POS / 1048576)) $(($2 / 1048576))
      SEEN=1
    fi
    sleep 5
  done
  if [ -n "$SEEN" ]; then echo; fi
}

# The internal eMMC is not always mmcblk0; take the first one that is there.
DEF=$(awk '$4 ~ /^mmcblk[0-9]+$/ {print $4; exit}' /proc/partitions)
printf "Drive to back up [%s]: " "$DEF"
read S
if [ -z "$S" ]; then S=$DEF; fi
if [ -z "$S" ]; then
  echo "No drive named. Stopped."
  exit 1
fi
printf "Partition to store the backup on (for example sdb1): "
read T

if [ ! -b "/dev/$S" ] || [ ! -b "/dev/$T" ]; then
  echo "/dev/$S or /dev/$T does not exist."
  exit 1
fi
case "$T" in
  "$S"*) echo "The backup cannot be stored on the drive it copies."; exit 1 ;;
esac
if grep -q "^/dev/$T " /proc/mounts; then
  echo "/dev/$T is already mounted. Unmount it first."
  exit 1
fi

sudo mkdir -p /mnt/$T
# mount does not load file system drivers by itself.
sudo modprobe exfat 2> /dev/null || true
sudo modprobe ntfs3 2> /dev/null || true
if ! sudo mount /dev/$T /mnt/$T; then
  echo "Could not mount /dev/$T. Use a drive formatted ext4, exFAT or FAT32."
  exit 1
fi
if grep -q "^/dev/$T .* vfat " /proc/mounts; then
  echo "Note: this drive is FAT32, which cannot hold a file over 4 GB."
  echo "If the backup stops with an error, use an ext4 drive."
fi

F=/mnt/$T/backup-$S.img.gz
if sudo test -e "$F"; then
  echo "$F already exists and is not overwritten."
  echo "Move or rename it first, or use another drive."
  sudo umount /mnt/$T
  exit 1
fi
WANT=$(awk -v d="$S" '$4 == d {print $3 * 1024}' /proc/partitions)
echo "== Copying /dev/$S to $F. This takes several minutes."
# The file did not exist before this run, so a failed copy can be removed safely.
sudo sh -c "dd if=/dev/$S bs=4M 2> /tmp/tc-backup.dd | gzip -c > $F" &
JOB=$!
show_progress dd "$WANT"
if ! wait $JOB; then
  cat /tmp/tc-backup.dd 2> /dev/null || true
  echo "BACKUP FAILED while writing. Is the drive full, or FAT32 with a file over 4 GB?"
  sudo rm -f "$F"
  sudo umount /mnt/$T
  echo "The incomplete file was removed. Do not install."
  exit 1
fi
sync
echo "== Checking the copy"
FSIZE=$(sudo ls -l "$F" | awk '{print $5}')
sudo sh -c "gunzip -c < $F 2> /dev/null | wc -c > /tmp/tc-backup.count" &
JOB=$!
show_progress gunzip "$FSIZE"
wait $JOB || true
GOT=$(cat /tmp/tc-backup.count)
if [ "$GOT" != "$WANT" ]; then sudo rm -f "$F"; fi
sudo umount /mnt/$T

if [ "$GOT" = "$WANT" ]; then
  echo "Backup complete and readable."
  echo "  Copied:      $((GOT / 1048576)) MB from /dev/$S"
  echo "  Backup file: $((FSIZE / 1048576)) MB, backup-$S.img.gz"
  echo "To restore later: mount the drive and run"
  echo "  sudo sh -c 'gunzip -c /mnt/$T/backup-$S.img.gz | dd of=/dev/$S bs=4M'"
else
  echo "BACKUP FAILED: expected $WANT bytes, the file held $GOT."
  echo "The incomplete file was removed. Do not install."
  exit 1
fi
BACKUP_END

# ---------------------------------------------------------------- SSH in the live system
cat > "$ST/usr/bin/tc-live-ssh" << 'LIVESSH_END'
#!/bin/sh
# Starts an SSH server in the live system and shows how to connect.
# Uses the key or password given when the ISO was built; otherwise it makes
# up a random password. Run as user tc.

if [ "$(id -u)" = "0" ]; then
  echo "Run this as user tc, without sudo."
  exit 1
fi
tce-load -i -t /tmp/builtin openssh > /dev/null 2>&1
if [ ! -x /usr/local/etc/init.d/openssh ]; then
  echo "The openssh extension could not be loaded."
  exit 1
fi
if [ ! -f /usr/local/etc/ssh/sshd_config ]; then
  sudo cp /usr/local/etc/ssh/sshd_config.orig /usr/local/etc/ssh/sshd_config
fi

PW=""
SHOW=""
KEY=""
if [ -f /opt/tcinstall/authorized_keys ]; then
  mkdir -p ~/.ssh
  cp /opt/tcinstall/authorized_keys ~/.ssh/authorized_keys
  chmod 700 ~/.ssh
  chmod 600 ~/.ssh/authorized_keys
  KEY=1
fi
if [ -f /opt/tcinstall/sshpw ]; then
  PW=$(cat /opt/tcinstall/sshpw)
  SHOW="the one set when the ISO was built"
elif [ -z "$KEY" ]; then
  PW=$(tr -dc 'a-hjkm-z2-9' < /dev/urandom | head -c 8)
  SHOW=$PW
fi
if [ -n "$PW" ]; then
  echo "tc:$PW" | sudo chpasswd > /dev/null 2>&1 \
    || printf '%s\n%s\n' "$PW" "$PW" | sudo passwd tc > /dev/null 2>&1
fi
sudo /usr/local/etc/init.d/openssh start > /dev/null 2>&1

N=0
IP=""
while [ $N -lt 20 ]; do
  IP=$(ifconfig 2> /dev/null | awk '/inet addr:/ && !/127\.0\.0\.1/ {
    sub("addr:", "", $2); print $2; exit}')
  if [ -n "$IP" ]; then break; fi
  sleep 1
  N=$((N + 1))
done
echo
if [ -n "$IP" ]; then
  echo "SSH is on:   ssh tc@$IP"
else
  echo "SSH is on, but this computer has no network address yet. Check with: ifconfig"
fi
if [ -n "$SHOW" ]; then echo "Password:    $SHOW"; fi
if [ -n "$KEY" ]; then echo "Key login:   with the key given when the ISO was built"; fi
echo
LIVESSH_END

if [ -n "$SSHKEY" ]; then echo "$SSHKEY" > "$ST/opt/tcinstall/authorized_keys"; fi
if [ -n "$SSHPW" ]; then echo "$SSHPW" > "$ST/opt/tcinstall/sshpw"; fi

# Runs when user tc logs in on the console: the extras chosen in the boot menu.
cat > "$ST/etc/profile.d/tcinstall.sh" << 'PROFILE_END'
if [ "$(id -un)" = "tc" ] && [ -z "$SSH_CONNECTION" ] && [ ! -e /tmp/tclive.started ]; then
  touch /tmp/tclive.started
  if grep -qw tcssh /proc/cmdline ||
     [ -e /opt/tcinstall/authorized_keys ] || [ -e /opt/tcinstall/sshpw ]; then
    tc-live-ssh
  fi
  if grep -qw tcdesktop /proc/cmdline; then
    echo "Loading the desktop ..."
    tce-load -i -t /tmp/builtin Xorg-7.7 flwm_topside aterm wbar Xprogs graphics-KERNEL \
      > /tmp/tcdesktop.log 2>&1
    for f in .xsession .Xdefaults .setbackground; do
      if [ ! -e "$HOME/$f" ] && [ -e "/etc/skel/$f" ]; then cp -p "/etc/skel/$f" "$HOME/"; fi
    done
    mkdir -p "$HOME/.X.d"
    if [ -n "$(tc-xkbconf)" ]; then
      sudo mkdir -p /etc/X11/xorg.conf.d
      tc-xkbconf | sudo tee /etc/X11/xorg.conf.d/10-keyboard.conf > /dev/null
    fi
  fi
  if grep -qw tcinstall /proc/cmdline; then
    tc-uefi-install
  fi
fi
PROFILE_END

chmod 755 "$ST/usr/bin/tc-uefi-install" "$ST/usr/bin/tc-backup" "$ST/usr/bin/tc-live-ssh" \
  "$ST/usr/bin/tc-xkbconf"
chmod 644 "$ST/etc/profile.d/tcinstall.sh"
chmod -R a+rX "$ST"

# ---------------------------------------------------------------- boot image
# Only new paths are packed, so folders of the base system keep their modes.
echo "== Packing the boot image"
(cd "$ST" && find tmp/builtin opt/tcinstall usr/bin/tc-uefi-install usr/bin/tc-backup \
    usr/bin/tc-live-ssh usr/bin/tc-xkbconf etc/profile.d/tcinstall.sh | cpio -o -H newc --quiet |
      gzip -1) > "$W/extra.gz"
cp "$ST/opt/tcinstall/vmlinuz64" "$ISO/boot/vmlinuz64"
cat "$ST/opt/tcinstall/corepure64.gz" "$W/extra.gz" > "$ISO/boot/tcinst.gz"

# Boot menu. The layout submenu sets two variables and loads this file again;
# after a choice the menu waits instead of counting down.
DEFNAME="US English"
DEFOPT=""
SUBMENU=""
KLIST=""
IFS=';' read -r -a ITEMS <<< "$LAYOUTS"
for item in "${ITEMS[@]}"; do
  [ -n "$item" ] || continue
  kpath=${item%%=*}
  kname=${item#*=}
  [ "$kname" != "$item" ] || kname=$kpath
  KLIST="$KLIST $kpath"
  if [ "$kpath" = "$KMAP" ]; then DEFNAME=$kname; DEFOPT="kmap=$kpath"; fi
  SUBMENU="$SUBMENU
  menuentry \"$kname\" {
    set layout=\"$kname\"
    set kopt=\"kmap=$kpath\"
    set picked=1
    export layout
    export kopt
    export picked
    configfile /boot/grub/grub.cfg
  }"
done
if [ -n "$KMAP" ] && [ -z "$DEFOPT" ]; then
  DEFNAME=$KMAP; DEFOPT="kmap=$KMAP"; KLIST="$KLIST $KMAP"; fi

# Every layout offered must exist in the kmaps extension.
if need unsquashfs; then
  unsquashfs -l "$OPT/kmaps.tcz" > "$W/kmaps.lst"
  for kpath in $KLIST; do
    grep -q "/usr/share/kmap/$kpath.kmap\$" "$W/kmaps.lst" \
      || { echo "Keyboard layout not found in kmaps.tcz: $kpath"; exit 1; }
  done
else
  echo "   note: unsquashfs not available, keyboard layout names were not checked"
fi

cat > "$ISO/boot/grub/grub.cfg" << GRUBCFG_END
insmod all_video
set gfxpayload=keep
set default=0
if [ -z "\$picked" ]; then
  set layout="$DEFNAME"
  set kopt="$DEFOPT"
  set timeout=10
else
  set timeout=-1
fi

menuentry "Tiny Core Linux $REL - live system" {
  linux /boot/vmlinuz64 base norestore \$kopt
  initrd /boot/tcinst.gz
}

menuentry "Live system with SSH" {
  linux /boot/vmlinuz64 base norestore tcssh \$kopt
  initrd /boot/tcinst.gz
}

menuentry "Live system with Desktop" {
  linux /boot/vmlinuz64 base norestore tcdesktop \$kopt
  initrd /boot/tcinst.gz
}

menuentry "Install Tiny Core Linux to this computer" {
  linux /boot/vmlinuz64 base norestore tcinstall \$kopt
  initrd /boot/tcinst.gz
}

submenu "Keyboard layout: \$layout" {
  menuentry "US English" {
    set layout="US English"
    set kopt=""
    set picked=1
    export layout
    export kopt
    export picked
    configfile /boot/grub/grub.cfg
  }$SUBMENU
}
GRUBCFG_END

# ---------------------------------------------------------------- ISO
echo "== Building the ISO"
grub-mkrescue -o "$OUT" "$ISO" -- -volid TCUEFI > "$W/mkrescue.log" 2>&1 \
  || { cat "$W/mkrescue.log"; exit 1; }
chown "$(stat -c %u:%g "$PWD")" "$OUT" 2> /dev/null || true

echo
ls -lh "$OUT"
echo "Done. Boot this ISO on a UEFI machine."
