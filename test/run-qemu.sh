#!/bin/bash
# Starts the ISO or an installed test disk in the QEMU emulator with UEFI
# firmware. Runs until the emulated machine powers off.
#
#   bash test/run-qemu.sh new CorePure64-UEFI-17.1.iso   empty test disk, start the ISO
#   bash test/run-qemu.sh iso CorePure64-UEFI-17.1.iso   keep the test disk, start the ISO
#   bash test/run-qemu.sh disk                           start from the test disk
#
# Needs qemu-system-x86_64, qemu-img and the OVMF firmware. On Debian or Ubuntu:
#   sudo apt-get install qemu-system-x86 qemu-utils ovmf
#
# The test disk, the firmware settings and the control socket are kept in
# test/work. Nothing outside that folder is written; no real drive is touched.
#
# Settings, as environment variables:
#   WORK=folder       where the test disk is kept (default: test/work)
#   DISK_MB=3072      size of a new test disk
#   MEM_MB=1536       memory of the emulated machine
#   SHOW=1            open a window; without it the screen is only reachable
#                     through test/mon.py (screenshots and keys)
#   OVMF_DIR=folder   where OVMF_CODE*.fd and OVMF_VARS*.fd are
#   QEMU=program      the emulator, if it is not in the PATH; QEMU_IMG likewise
#   QEMU_ARGS="..."   more options for the emulator
#
# The emulated machine has no network card, so the ISO is tested the way it is
# meant to work: without a network.

set -euo pipefail

MODE=${1:-}
ISO=${2:-}
HERE=$(cd "$(dirname "$0")" && pwd)
WORK=${WORK:-$HERE/work}
DISK_MB=${DISK_MB:-3072}
MEM_MB=${MEM_MB:-1536}
QEMU=${QEMU:-qemu-system-x86_64}
QEMU_IMG=${QEMU_IMG:-qemu-img}

case "$MODE" in
  new|iso)
    if [ -z "$ISO" ] || [ ! -f "$ISO" ]; then echo "ISO file not found: ${ISO:-none given}"; exit 1; fi ;;
  disk) ;;
  *) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 1 ;;
esac
if ! command -v "$QEMU" > /dev/null 2>&1; then
  echo "Missing: $QEMU. On Debian or Ubuntu: sudo apt-get install qemu-system-x86 qemu-utils ovmf"
  exit 1
fi

# UEFI firmware: the program part is used read-only, the settings part is a
# copy of its own for the test disk.
CODE=""; VARS=""
for d in ${OVMF_DIR:-} /usr/share/OVMF /usr/share/edk2/ovmf /usr/share/edk2/x64 /usr/share/qemu; do
  for n in OVMF_CODE_4M.fd OVMF_CODE.fd; do
    if [ -z "$CODE" ] && [ -f "$d/$n" ] && [ -f "$d/${n/CODE/VARS}" ]; then
      CODE=$d/$n; VARS=$d/${n/CODE/VARS}
    fi
  done
done
if [ -z "$CODE" ]; then
  echo "OVMF firmware not found. Install the package ovmf, or set OVMF_DIR."
  exit 1
fi

mkdir -p "$WORK"
if [ "$MODE" = new ]; then
  rm -f "$WORK/disk.img" "$WORK/vars.fd"
  "$QEMU_IMG" create -f raw "$WORK/disk.img" "${DISK_MB}M" > /dev/null
  cp "$VARS" "$WORK/vars.fd"
fi
if [ ! -f "$WORK/disk.img" ] || [ ! -f "$WORK/vars.fd" ]; then
  echo "No test disk in $WORK yet. Start with: bash $0 new <iso>"
  exit 1
fi

ARGS=(-machine q35 -m "$MEM_MB" -smp 2
  -drive "if=pflash,format=raw,readonly=on,file=$CODE"
  -drive "if=pflash,format=raw,file=$WORK/vars.fd"
  -drive "file=$WORK/disk.img,format=raw,if=none,id=hd0"
  -device ahci,id=ahci -device ide-hd,drive=hd0,bus=ahci.0,bootindex=1
  -nic none -vga std
  -monitor "unix:$WORK/monitor,server,nowait")
# Hardware acceleration if the PC offers it; without it the emulator is
# correct but several times slower.
if [ -w /dev/kvm ]; then ARGS+=(-accel kvm -cpu host); else ARGS+=(-accel tcg,thread=multi); fi
if [ "$MODE" != disk ]; then
  ARGS+=(-drive "file=$ISO,media=cdrom,if=none,id=cd0,readonly=on" -device ide-cd,drive=cd0,bootindex=0)
fi
if [ -z "${SHOW:-}" ]; then ARGS+=(-display none); fi

rm -f "$WORK/monitor"
# shellcheck disable=SC2086
exec "$QEMU" "${ARGS[@]}" ${QEMU_ARGS:-}
