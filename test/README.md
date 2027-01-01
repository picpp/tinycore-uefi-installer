# Testing the ISO in an emulator

These two scripts start the ISO in the QEMU emulator with UEFI firmware and operate it from the command line. They are the way the ISO, the installer and the update mode were tested. Nothing real is touched: the "drive" is a file in `test/work`.

- `run-qemu.sh` starts the emulator with a test disk, with or without the ISO.
- `mon.py` types keys into the emulated machine and saves screenshots.

The tests below are steps to carry out and look at. Nothing checks the results for you: each step says what should be on the screenshot.

## What you need

A Linux PC with QEMU, the OVMF firmware and Python 3. On Debian or Ubuntu:

```sh
sudo apt-get install qemu-system-x86 qemu-utils ovmf python3
```

And an ISO, built as the main README describes.

With hardware acceleration (`/dev/kvm`) a start takes seconds. Without it, for example in WSL 1, the emulator is several times slower: allow one to two minutes for the live system and five to seven for an installed system with a desktop. The waiting times below are for the slow case.

## How a test runs

Use two terminals, both in the project folder. In the first, start the emulator; it runs until the emulated machine powers off:

```sh
bash test/run-qemu.sh new CorePure64-UEFI-17.1.iso
```

In the second, type into it and look at the screen:

```sh
python3 test/mon.py wait:90 shot:screen.png
```

`SHOW=1 bash test/run-qemu.sh ...` opens a window, and you can type there yourself. The three ways to start:

| Command | Test disk | Starts from |
| --- | --- | --- |
| `run-qemu.sh new <iso>` | new and empty | the ISO |
| `run-qemu.sh iso <iso>` | kept | the ISO |
| `run-qemu.sh disk` | kept | the test disk |

Always end a run with `sudo poweroff` inside the emulated machine, so the test disk is closed properly. `mon.py quit` ends the emulator at once and is only for a machine that hangs.

## Test 1: install to an empty disk

First terminal:

```sh
bash test/run-qemu.sh new CorePure64-UEFI-17.1.iso
```

Second terminal. The answers are: drive `sda`, keep the keyboard, no SSH, desktop `4`, UTC, a hostname, and the drive name again.

```sh
python3 test/mon.py wait:120 line:tc-uefi-install wait:6 line:sda wait:4 key:ret wait:2 line:n wait:2 line:4 wait:2 key:ret wait:2 line:testbox wait:4 shot:1-questions.png
python3 test/mon.py line:sda wait:170 shot:2-installed.png
python3 test/mon.py line:"sudo poweroff"
```

- `1-questions.png`: no update is offered. The last lines show the chosen answers and ask for the drive name again.
- `2-installed.png`: "Installation finished. No error reported." and four files that are not 0 bytes.

Then start the installed system:

```sh
bash test/run-qemu.sh disk
```

```sh
python3 test/mon.py wait:400 shot:3-desktop.png
```

- `3-desktop.png`: the desktop, with three shortcuts and a taskbar. With `qvwm-flat.tcz` in the ISO it is the flat light look.

To type commands, open a terminal with the Windows key and the arrow keys, then end the run:

```sh
python3 test/mon.py key:meta_l wait:3 key:down wait:1 key:right wait:2 key:down wait:1 key:down wait:1 key:ret wait:15
python3 test/mon.py line:"uname -r; hostname" wait:3 shot:4-terminal.png
python3 test/mon.py line:"sudo poweroff"
```

## Test 2: update an installed system

This needs a second, older ISO to install from. Build one from an older Tiny Core release, in a folder without `qvwm-flat.tcz` so it gets the classic `qvwm`:

```sh
docker run --rm -v "$PWD":/work -w /work -e TCVER=16.x debian:trixie bash build-tc-iso.sh
```

1. Install from the old ISO as in test 1 (`run-qemu.sh new CorePure64-UEFI-16.2.iso`), but answer `y` to SSH and give a password twice, and choose a time zone.
2. Start the installed system (`run-qemu.sh disk`), open a terminal, and leave something to find again:

   ```sh
   python3 test/mon.py line:"echo keepme > marker.txt; cd /etc/sysconfig/tcedir/optional; cp aterm.tcz myown.tcz; cd"
   python3 test/mon.py line:"sudo poweroff"
   ```

3. Start the new ISO with the same disk and run the installer:

   ```sh
   bash test/run-qemu.sh iso CorePure64-UEFI-17.1.iso
   ```

   ```sh
   python3 test/mon.py wait:150 line:tc-uefi-install wait:6 line:sda wait:10 shot:5-offer.png
   python3 test/mon.py key:ret wait:50 key:ret wait:5 key:ret wait:35 shot:6-list.png
   python3 test/mon.py line:sda wait:150 shot:7-updated.png
   python3 test/mon.py line:"sudo poweroff"
   ```

   - `5-offer.png`: "An installation made by this installer is on /dev/sda", with the choices update and erase.
   - `6-list.png`: the old and the new kernel version, the extensions to replace, `myown` among the kept ones.
   - `7-updated.png`: "Update finished. No error reported."

4. Start the updated system (`run-qemu.sh disk`), wait for the desktop, open a terminal and check:

   ```sh
   python3 test/mon.py line:"uname -r; hostname; date +%Z; cat marker.txt; ls /etc/sysconfig/tcedir/optional | grep myown" wait:3 shot:8-kept.png
   ```

   - `8-kept.png`: the new kernel version, the old hostname and time zone, `keepme`, and `myown.tcz`.

## Notes

- Keys are typed for a US keyboard, which is what the live system starts with.
- Typing during the start of the live system is lost or lands in the wrong place. Wait for the prompt first; when unsure, take a screenshot.
- `mon.py rclick` clicks the right mouse button where the pointer is, for the desktop's menu.
- Do not copy or change `test/work/disk.img` while the emulator runs, and do not write into it with other tools after an emulator was ended with `quit`: the file system inside may not be closed.

## Status

Test 1 was carried out with these scripts as written, on 1 January 2027, and so was the first step of test 2's update (the installer's offer on an installed disk). The other steps of test 2 were carried out the same day with earlier versions of the two scripts; the results are in the main README. The scripts ran in WSL 1 without hardware acceleration, with QEMU 8.2 and OVMF unpacked into a folder and named through `QEMU`, `QEMU_IMG` and `OVMF_DIR`. Not tested: QEMU installed as a package, hardware acceleration, and `SHOW=1`.
