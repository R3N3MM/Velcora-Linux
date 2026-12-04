# Scripts

- `build/build-iso.sh`: native ISO build. It checks host dependencies, renders
  branding, stages the source areas into live-build, then runs `lb config`
  and privileged `lb build`.
- `build/build-installer-iso.sh`: builds the Debian Installer image with
  Simple-CDD and the Velcora installer profile.
- `build/stage-live-config.sh`: composes the live-build configuration from
  `boot/`, `debian/`, `desktop/` and `branding/`.
- `build/generate-installer-profile.sh` and `build/run-simple-cdd.py`: prepare
  the installer profile and invoke Simple-CDD.
- `build/clean-build.sh`: removes temporary build workspaces and ISO outputs.
- `build/render-boot-branding.py`: samples the animated logo into the boot
  splash, Plymouth frames and static logo images.
- `build/sync-branding-assets.py`: stages wallpapers and builds the
  `Velcora` icon theme.
- `build/validate-config.sh`: static source and composition checks.
- `validation/check-branding.sh`: required artwork, wallpapers, icon pairs
  and font licences.
- `validation/check-iso.sh`: hybrid BIOS/UEFI structure of a built ISO;
  uses host `xorriso` when installed, with a Docker fallback.
- `validation/check-installer-iso.sh`: Debian Installer contents and BIOS/UEFI
  boot records, with a Docker fallback.
- `validation/checksum.sh`: verifies the ISO against its `.sha256`.
- `validation/check-packages.sh`: resolves every package-list entry in a
  `debian:trixie` container.
- `validation/lint.sh`: shellcheck and Python syntax checks.
- `release/publish-iso.sh`: publishes the ISO on GitHub releases, splitting it
  into parts only when it exceeds the per-asset limit.
- `release/validate-version.sh`: checks release version, tag and changelog
  consistency.
- `maintenance/safe-commit.sh`: guarded commit and push helper.

`make validate` runs the static checks; `make lint` adds the linters;
`make iso` runs the build; `make test` and `make test-boot` check a built
image.
