# Tiny Core Linux UEFI installer ISO

A script that builds a live and installer ISO of 64-bit Tiny Core Linux for UEFI PCs. The ISO boots by UEFI through GRUB and brings its own installer for a GPT disk with an EFI partition.

**The installer erases the whole target drive.** It says so and waits for a confirmation, and the ISO contains a backup tool to use first.

## What the ISO offers

The boot menu has these entries:

- **Live system**: Tiny Core running from RAM, nothing is changed on the PC
- **Live system with SSH**: the same, with an SSH server and a random password shown on screen
- **Live system with Desktop**: the same, with Tiny Core's default desktop
- **Install Tiny Core Linux to this computer**
- A submenu for the keyboard layout

The installer asks for keyboard layout, SSH (with a password for user `tc`), desktop (none, `flwm_topside`, `jwm` or `qvwm`), time zone and hostname. It copies only the extensions the answers need. Everything is packed into the ISO, so the live system and the installer work without a network.

### Updating an existing installation

If the chosen drive already holds an installation made by this installer, it offers to update it instead of erasing the drive. It recognises its own layout: a partition labelled `EFI` with the boot files and a partition labelled `TCDATA` with the `tce` folder.

- **Replaced:** kernel and system image, the boot loader, and every extension on the drive that the ISO also carries in another version. Extensions made for the old kernel are exchanged for the ISO's version for the new kernel.
- **Kept:** `/home`, `/opt`, the saved settings and passwords, the boot menu with its options (keyboard, time zone, desktop), and every extension that is not on the ISO.
- **Warned about:** extensions made for the old kernel for which the ISO has no newer version, such as modules you built yourself. They stay on the drive but do not load until you replace them.
- **Asked first:** with `qvwm` installed and `qvwm-flat.tcz` in the ISO, whether to switch to the flat look; and whether to set up the `qvwm` desktop again at the next start. That setup rewrites `~/.qvwmrc` and the files in `~/.qvwm`; a copy of the old `~/.qvwmrc` is kept as `~/.qvwmrc.before-update`. Answer no to keep your own changes.

Before anything is written, the installer lists what it will replace, keep and warn about, and asks for the drive name again. The files are replaced in place, so make a backup first and do not switch off during the update.

## Contents

| File | What it is |
| --- | --- |
| [build-tc-iso.sh](build-tc-iso.sh) | Builds the ISO |
| [test/](test/) | Two scripts and the steps to try the ISO, the installer and the update in the QEMU emulator, without touching a real drive |
| [qvwm-setup.sh](qvwm-setup.sh) | Sets up the `qvwm` window manager for user `tc`: the Windows 95 look, or the flat look if the patched `qvwm` is installed (see below). The build packs it into the ISO if it lies next to the build script; without it the installer does not offer `qvwm`. It can also be run by hand on an installed Tiny Core |

## Build

On a Linux PC with Docker, in a folder with both files:

```sh
docker run --rm -v "$PWD":/work -w /work debian:trixie bash build-tc-iso.sh
```

This writes `CorePure64-UEFI-<version>.iso`, for example `CorePure64-UEFI-17.1.iso`. Copy it to a [Ventoy](https://www.ventoy.net/) stick and boot from it with Secure Boot turned off.

Options are passed with `-e NAME=value` before `debian:trixie`. They are described at the top of the script: preselected keyboard layout, the list of layouts, an SSH key or fixed SSH password, extra extensions and the Tiny Core release.

### Flat look for qvwm (optional)

The project [qvwm-flat](https://github.com/picpp/qvwm-flat) builds a patched `qvwm` as the extension `qvwm-flat.tcz`. It draws flat windows with rounded corners instead of the Windows 95 look, has a light and a dark theme, and draws its text smoothly in the font Selawik, which comes with the extension.

Put `qvwm-flat.tcz`, `qvwm-flat.tcz.dep` and `qvwm-flat.tcz.md5.txt` into the same folder before running the build. The installer then shows its fourth desktop choice as "qvwm (flat look, light and dark)" and installs that extension in place of Tiny Core's own `qvwm`. `qvwm-setup.sh` sets up both themes and the command `tc-theme light|dark|classic|toggle`, also reachable under Start → Settings → Appearance. `classic` brings back qvwm's own look.

Without those files the build and the installer work as before.

## Status

The emulator tests below can be repeated with the scripts and steps in [test/](test/).

- **On a real PC, one Dell Wyse 3040:** live system, backup tool, and an installation with SSH, `qvwm`, time zone and hostname.
- **In the QEMU emulator with UEFI firmware only:** the installer's keyboard question, the other desktop choices, installations without SSH or without a desktop, wrong answers in the installer, and an ISO built without `qvwm-setup.sh`.
- **In the emulator, with the optional flat look:** an ISO built with `qvwm-flat.tcz`, the installer's choice "qvwm (flat look, light and dark)", the first start with smooth text, switching dark, light and dark again in one session, and a restart. With a later ISO: the menu entry Classic, `tc-theme light`, `classic` and `toggle`, and a restart in the classic look. Not tested on real hardware.
- **In the emulator, the update:** a system installed from a Tiny Core 16.2 ISO (kernel 6.12.11, `qvwm`, SSH, time zone, hostname) was updated with a 17.1 ISO. Kernel, system image and 46 extensions were replaced, the graphics extension exchanged for the new kernel's, `qvwm` switched to the flat look. Hostname, time zone, password, SSH, a file in `/home` and an extension not on the ISO were kept. A second update with the same ISO replaced nothing, and with the desktop setup declined an own change in `~/.qvwmrc` stayed in effect. Not tested on real hardware. The old system in this test was installed by the current installer; earlier versions of it wrote the same layout, but an update of a drive they installed was not run.
- **Not tested:** the Docker command above as written. The builds ran with the same tools unpacked by hand. Booting the ISO written directly to a stick, without Ventoy, is also untested.

The step-by-step record of these tests is in Appendix E of the guide in the companion project [tinycore-wyse3040](https://github.com/picpp/tinycore-wyse3040), which also has the hardware-specific parts for that device.

## Origin

The scripts were written with Claude (Anthropic) in December 2026. This project is not affiliated with the Tiny Core Linux project.

## Licence

MIT, see [LICENSE](LICENSE).

Not covered by it: the small sphere icon on the Start button in `qvwm-setup.sh` is derived from the Tiny Core Linux logo and remains the Tiny Core project's artwork.
