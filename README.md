# VELCORA Linux

VELCORA is a Debian-based Linux distribution built specifically for Cloud
Administration and infrastructure operations.

- **Base:** Debian 13 (trixie), amd64, built with live-build.
- **Image:** hybrid BIOS/UEFI ISO with branded isolinux and GRUB menus and a
  Plymouth boot theme.
- **Boot logo:** `branding/logo/velcora-logo.svg` supplies the logo shown in
  the boot menu and animated Plymouth startup screen.
- **Admin workstation:** Xfce with LightDM. Inter is the UI typeface;
  JetBrains Mono is used only by `xfce4-terminal`.
- **Images:** a Live desktop ISO for trying Velcora, plus a separate Debian
  Installer ISO for installing it directly.
- **Live installer:** Calamares remains available from the Live desktop.
- **Installer profile:** Debian Installer installs Velcora's Xfce-based
  cloud-administration workstation; other desktop environments are outside
  the distribution's supported scope.
- **Updates:** installed systems use Debian's APT mirrors; Velcora does not
  have its own signed APT repository yet.
- **Cloud tooling:** `ansible`, `awscli`, `azure-cli`, `kubernetes-client`,
  `python3`, `git`, `openssh-client` and `yq` from Debian trixie, plus
  inspection, hardening, monitoring, capture, storage/backup and shell
  utilities from `packages/`.

## Project status

Development: **0.1.0-dev**.  This is a development image, not a stable
release.  The live image boots on BIOS and UEFI, reaches the Xfce desktop and
starts the installer; a complete installation to disk has not been verified
end to end.  See [CHANGELOG.md](CHANGELOG.md) for what is in the image and
what is still missing.

## Download and try it

Build both images from source with `make iso` (see below), or build one with
`make iso-live` or `make iso-installer`. The Live image starts a desktop you
can try without changing the disk. The Installer image starts Debian
Installer directly and supports interactive installation.

```sh
sha256sum -c velcora-0.1.0-dev-live-amd64.iso.sha256
sha256sum -c velcora-0.1.0-dev-installer-amd64.iso.sha256
```

Then boot it in a virtual machine or write it to a USB stick.  Step-by-step
instructions, live-session credentials and known limitations are in
[documentation/installation/README.md](documentation/installation/README.md).
VirtualBox notes are in
[build/README.md](build/README.md#running-in-oracle-virtualbox).

## Build from source

Requirements: a Debian-based amd64 host (Debian 13 trixie recommended), make,
bash, sudo and 25 GiB free disk. Install the native build tools first:

```sh
sudo apt update
sudo apt install live-build simple-cdd dpkg-dev python3 librsvg2-bin \
  ca-certificates fonts-dejavu-core dosfstools mtools squashfs-tools \
  xorriso isolinux syslinux-common syslinux-efi grub-pc-bin grub-efi-amd64-bin
```

The ISO scripts follow Kali's host-tool build pattern: they check for the
required commands, render and stage the source, then run `lb` or Simple-CDD
with sudo where root access is needed. Debian 13 is the supported build host;
other Debian-based hosts may have incompatible versions of these tools.

```sh
make validate   # static configuration checks, seconds
make iso        # 20–40 minutes on a first build, ~2 GB download
make test       # branding, ISO structure, checksum, package lists
make test-boot  # headless BIOS and UEFI QEMU smoke test
```

The ISO and its checksum are written to `build/output/`.  Details are in
[build/README.md](build/README.md),
[testing/README.md](testing/README.md) and
[documentation/development/README.md](documentation/development/README.md).

## Repository structure

- `branding/` — logo, wallpapers, icons, fonts and palette; rendered into
  the image at build time.
- `boot/` — bootloader menus, Plymouth theme and boot hooks.
- `build/` — live-build configuration, build output locations and the ISO
  build documentation.
- `debian/` — os-release, Calamares, apt pins, package lists, hooks,
  live-session sudoers and Velcora Tweaks.
- `desktop/` — Xfce, LightDM, GTK and font configuration.
- `documentation/` — installation and development guides; the remaining
  guides are placeholders.
- `packages/` — cloud-administration package lists per category, staged into
  the build next to `debian/package-lists/`.
- `cloud/` — placeholder cloud-administration domains and notes on tools
  Debian does not package.
- `infrastructure/` — placeholder system, hardening and networking material.
- `repository/` — placeholder repository and governance material; releases
  are GitHub release assets, not an APT repository.
- `scripts/` — build, validation, release and maintenance scripts.
- `testing/` — headless boot smoke test; other test categories are empty.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for the workflow, commit format and
review expectations.  Security reports go through
[SECURITY.md](SECURITY.md); behaviour expectations are in
[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).

## Licence

VELCORA's own scripts, configuration and documentation are released under
the MIT licence in [LICENSE](LICENSE).  Third-party packages, the bundled
fonts and the Velcora branding keep their own terms, which `LICENSE` also
notes.
