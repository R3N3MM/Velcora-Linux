#!/usr/bin/env bash
## Build the Velcora Debian Installer ISO with host Simple-CDD tools.
## Requirements: Debian 13 amd64 and host packages listed in the development guide.

set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
VELCORA_VERSION="$(tr -d '[:space:]' < "$REPO_ROOT/VERSION")"
WORK_DIR="$REPO_ROOT/build/work/installer-cdd"
OUT_DIR="$REPO_ROOT/build/output"
ISO_NAME="velcora-${VELCORA_VERSION}-installer-amd64.iso"
MIN_FREE_GIB="${VELCORA_MIN_FREE_GIB:-25}"
HOST_UID="$(id -u)"
HOST_GID="$(id -g)"
SUDO=()
(( HOST_UID == 0 )) || SUDO=(sudo)

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }
trap 'die "Installer ISO build failed; inspect ${OUT_DIR}/installer-build.log and ${WORK_DIR}"' ERR

[[ -f /etc/os-release ]] || die "cannot identify the host operating system"
# shellcheck disable=SC1091
. /etc/os-release
if [[ "${ID:-}" != debian && "${ID_LIKE:-}" != *debian* && ! -f /etc/debian_version ]]; then
	die "build on a Debian-based host; Debian 13 (trixie) is recommended"
fi
[[ "$(dpkg --print-architecture)" == amd64 ]] || die "the current build supports amd64 hosts only"
for tool in build-simple-cdd dpkg-deb python3 rsvg-convert; do
	command -v "$tool" >/dev/null 2>&1 || die "$tool is missing; install the build dependencies from the development guide"
done
if (( HOST_UID != 0 )); then
	command -v sudo >/dev/null 2>&1 || die "sudo is required to run Simple-CDD"
	sudo -v || die "could not obtain sudo credentials"
fi
free_kib="$(df -Pk "$REPO_ROOT" | awk 'NR==2 {print $4}')"
(( free_kib >= MIN_FREE_GIB * 1024 * 1024 )) \
	|| die "at least ${MIN_FREE_GIB} GiB free disk is required (found $((free_kib / 1024 / 1024)) GiB)"

[[ "$WORK_DIR" == "$REPO_ROOT/build/work/installer-cdd" ]] || die "unsafe work directory"
"${SUDO[@]}" rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR/profiles" "$WORK_DIR/packages" "$OUT_DIR"
"${SUDO[@]}" rm -f "$OUT_DIR/$ISO_NAME" "$OUT_DIR/$ISO_NAME.sha256" "$OUT_DIR/installer-build.log"
"${SUDO[@]}" chown "$HOST_UID:$HOST_GID" "$OUT_DIR"
cp "$REPO_ROOT/installer/profiles/default.preseed" "$WORK_DIR/profiles/"
cp "$REPO_ROOT/installer/profiles/velcora.preseed" "$WORK_DIR/profiles/"
cp "$REPO_ROOT/installer/profiles/velcora.conf" "$WORK_DIR/profiles/"
"$REPO_ROOT/scripts/build/generate-installer-profile.sh" \
	--source "$REPO_ROOT" --output "$WORK_DIR/profiles/velcora.packages"
cat > "$WORK_DIR/simple-cdd.conf" <<'EOF'
export ARCH=amd64
export ARCHES=amd64
export DISABLE_UEFI_32=1
export NONFREE_COMPONENTS="non-free-firmware"
export VOLID_BASE=VELCORA
CODENAME=trixie
debian_mirror="http://deb.debian.org/debian/"
security_mirror="http://security.debian.org/debian-security/"
profiles="velcora"
auto_profiles="velcora"
export CDNAME=velcora
EOF

log "Building the Velcora Debian Installer image"
log "The DVD contains the selected package set for offline installation"
python3 "$REPO_ROOT/scripts/build/render-boot-branding.py" \
	--repo "$REPO_ROOT" --output "$WORK_DIR/generated"
python3 "$REPO_ROOT/scripts/build/sync-branding-assets.py" \
	--repo "$REPO_ROOT" --output "$WORK_DIR/generated/includes.chroot"
installer_background="$(python3 "$REPO_ROOT/scripts/build/branding_palette.py" midnight)"
rsvg-convert -w 640 -h 480 --background-color="$installer_background" \
	-o "$WORK_DIR/installer-splash.png" "$REPO_ROOT/branding/logo/velcora-logo.svg"
export SPLASHPNG="$WORK_DIR/installer-splash.png"

pkg="$WORK_DIR/branding-package"
mkdir -p "$pkg/DEBIAN" "$pkg/etc" "$pkg/usr/share/velcora" \
	"$pkg/usr/local/bin" "$pkg/usr/share/applications" \
	"$pkg/usr/share/backgrounds" "$pkg/usr/share/icons" \
	"$pkg/usr/share/plymouth/themes/velcora" \
	"$pkg/usr/share/fonts/truetype/velcora" \
	"$pkg/usr/share/doc/fonts-inter-velcora" \
	"$pkg/usr/share/doc/fonts-jetbrains-mono-velcora"
sed "s/^Version:.*/Version: ${VELCORA_VERSION}/" \
	"$REPO_ROOT/installer/branding-package/control" > "$pkg/DEBIAN/control"
install -m755 "$REPO_ROOT/installer/branding-package/postinst" "$pkg/DEBIAN/postinst"
install -m755 "$REPO_ROOT/debian/installer/usr/local/bin/velcora-tweaks" \
	"$pkg/usr/local/bin/velcora-tweaks"
install -m644 "$REPO_ROOT/debian/installer/usr/share/applications/velcora-tweaks.desktop" \
	"$pkg/usr/share/applications/velcora-tweaks.desktop"
printf '%s\n' "$VELCORA_VERSION" > "$pkg/usr/share/velcora/version"
install -m644 "$REPO_ROOT/debian/base/etc/issue" "$pkg/etc/issue"
install -m644 "$REPO_ROOT/debian/base/etc/issue.net" "$pkg/etc/issue.net"
install -D -m644 "$REPO_ROOT/debian/base/etc/default/prometheus-node-exporter" \
	"$pkg/etc/default/prometheus-node-exporter"
cp -a "$REPO_ROOT/desktop/gtk-3.0/etc/." "$pkg/etc/"
cp -a "$REPO_ROOT/desktop/lightdm/etc/." "$pkg/etc/"
cp -a "$REPO_ROOT/desktop/fonts/etc/." "$pkg/etc/"
cp -a "$REPO_ROOT/desktop/xfce/etc/." "$pkg/etc/"
cp -a "$REPO_ROOT"/branding/fonts/inter/InterVariable*.ttf "$pkg/usr/share/fonts/truetype/velcora/"
install -m644 "$REPO_ROOT/branding/fonts/inter/LICENSE.txt" \
	"$pkg/usr/share/doc/fonts-inter-velcora/LICENSE.txt"
cp -a "$REPO_ROOT"/branding/fonts/jetbrains-mono/ttf/JetBrainsMono-*.ttf \
	"$pkg/usr/share/fonts/truetype/velcora/"
for doc in OFL.txt AUTHORS.txt README.md; do
	install -m644 "$REPO_ROOT/branding/fonts/jetbrains-mono/$doc" \
		"$pkg/usr/share/doc/fonts-jetbrains-mono-velcora/$doc"
done
cp -a "$WORK_DIR/generated/includes.chroot/usr/share/backgrounds/velcora" \
	"$pkg/usr/share/backgrounds/"
cp -a "$WORK_DIR/generated/includes.chroot/usr/share/icons/Velcora" \
	"$pkg/usr/share/icons/"
cp -a "$WORK_DIR/generated/includes.chroot/usr/share/velcora" "$pkg/usr/share/"
cp -a "$WORK_DIR/generated/includes.chroot/usr/share/plymouth/themes/velcora/." \
	"$pkg/usr/share/plymouth/themes/velcora/"
install -m644 "$REPO_ROOT/boot/plymouth/velcora/velcora.plymouth" \
	"$pkg/usr/share/plymouth/themes/velcora/velcora.plymouth"
install -m644 "$REPO_ROOT/boot/plymouth/velcora/velcora.script" \
	"$pkg/usr/share/plymouth/themes/velcora/velcora.script"
dpkg-deb --build --root-owner-group "$pkg" \
	"$WORK_DIR/packages/velcora-branding_${VELCORA_VERSION}_all.deb"

(
	cd "$WORK_DIR"
	"${SUDO[@]}" python3 "$REPO_ROOT/scripts/build/run-simple-cdd.py" \
		--conf "$WORK_DIR/simple-cdd.conf" \
		--dist trixie --profiles velcora --auto-profiles velcora \
		--local-packages "$WORK_DIR/packages" --dvd --force-root
) 2>&1 | tee "$OUT_DIR/installer-build.log"

shopt -s nullglob
isos=("$WORK_DIR"/images/*.iso)
(( ${#isos[@]} == 1 )) || die "expected one installer DVD ISO, found ${#isos[@]}"
"${SUDO[@]}" install -m644 "${isos[0]}" "$OUT_DIR/$ISO_NAME"
chown "$HOST_UID:$HOST_GID" "$OUT_DIR/$ISO_NAME"
( cd "$OUT_DIR" && sha256sum "$ISO_NAME" > "$ISO_NAME.sha256" )

log "Installer ISO ready: $OUT_DIR/$ISO_NAME"
ls -lh "$OUT_DIR/$ISO_NAME" "$OUT_DIR/$ISO_NAME.sha256"
