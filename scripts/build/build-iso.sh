#!/usr/bin/env bash
## Build the VELCORA live ISO with the host's Debian live-build tools.
## Requirements: Debian 13 amd64 and host packages listed in the development guide.

set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
LIVE_DIR="$REPO_ROOT/build/live-build"
WORK_DIR="$REPO_ROOT/build/work/live"
OUT_DIR="$REPO_ROOT/build/output"
VELCORA_VERSION="$(tr -d '[:space:]' < "$REPO_ROOT/VERSION")"
ISO_NAME="velcora-${VELCORA_VERSION}-live-amd64.iso"
MIN_FREE_GIB="${VELCORA_MIN_FREE_GIB:-15}"
HOST_UID="$(id -u)"
HOST_GID="$(id -g)"
SUDO=()
(( HOST_UID == 0 )) || SUDO=(sudo)

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }
trap 'die "ISO build failed; inspect the output above and ${WORK_DIR}/live-build"' ERR

[[ "$VELCORA_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z0-9.]+)?$ ]] \
	|| die "VERSION '$VELCORA_VERSION' is not a valid version string"
[[ -x "$LIVE_DIR/auto/config" ]] || die "build/live-build/auto/config is missing or not executable"
[[ -f /etc/os-release ]] || die "cannot identify the host operating system"
# shellcheck disable=SC1091
. /etc/os-release
if [[ "${ID:-}" != debian && "${ID_LIKE:-}" != *debian* && ! -f /etc/debian_version ]]; then
	die "build on a Debian-based host; Debian 13 (trixie) is recommended"
fi
[[ "$(dpkg --print-architecture)" == amd64 ]] || die "the current build supports amd64 hosts only"
command -v lb >/dev/null 2>&1 || die "live-build is missing; install the build dependencies from the development guide"
for tool in python3 rsvg-convert xorriso; do
	command -v "$tool" >/dev/null 2>&1 || die "$tool is missing; install the build dependencies from the development guide"
done
if (( HOST_UID != 0 )); then
	command -v sudo >/dev/null 2>&1 || die "sudo is required for live-build's privileged build phase"
	sudo -v || die "could not obtain sudo credentials"
fi

free_kib="$(df -Pk "$REPO_ROOT" | awk 'NR==2 {print $4}')"
(( free_kib >= MIN_FREE_GIB * 1024 * 1024 )) \
	|| die "at least ${MIN_FREE_GIB} GiB free disk is required (found $((free_kib / 1024 / 1024)) GiB)"

log "VELCORA ${VELCORA_VERSION} — building amd64 live ISO with host live-build"
[[ "$WORK_DIR" == "$REPO_ROOT/build/work/live" ]] || die "unsafe work directory"
"${SUDO[@]}" rm -rf "$WORK_DIR"
mkdir -p "$WORK_DIR" "$OUT_DIR"
"${SUDO[@]}" rm -f "$OUT_DIR/$ISO_NAME" "$OUT_DIR/$ISO_NAME.sha256" "$OUT_DIR/build.log"
"${SUDO[@]}" chown "$HOST_UID:$HOST_GID" "$OUT_DIR"
cp -a "$LIVE_DIR" "$WORK_DIR/live-build"
cp "$REPO_ROOT/VERSION" "$WORK_DIR/VERSION"

log "Rendering branding, staging sources, then running lb config and lb build"
log "(this takes 20–40 minutes on a first build)"
python3 "$REPO_ROOT/scripts/build/render-boot-branding.py" \
	--repo "$REPO_ROOT" --output "$REPO_ROOT/build/generated"
python3 "$REPO_ROOT/scripts/build/sync-branding-assets.py" \
	--repo "$REPO_ROOT" --output "$REPO_ROOT/build/generated/includes.chroot"
bash "$REPO_ROOT/scripts/build/stage-live-config.sh" \
	--source "$REPO_ROOT" --target "$WORK_DIR/live-build" \
	--generated "$REPO_ROOT/build/generated"

(
	cd "$WORK_DIR/live-build"
	export VELCORA_VERSION
	"${SUDO[@]}" lb clean --purge
	lb config
	"${SUDO[@]}" lb build
) 2>&1 | tee "$OUT_DIR/build.log"

shopt -s nullglob
isos=("$WORK_DIR"/live-build/*.hybrid.iso)
(( ${#isos[@]} == 1 )) || die "expected one hybrid ISO, found ${#isos[@]}"
"${SUDO[@]}" install -m644 "${isos[0]}" "$OUT_DIR/$ISO_NAME"
chown "$HOST_UID:$HOST_GID" "$OUT_DIR/$ISO_NAME"
( cd "$OUT_DIR" && sha256sum "$ISO_NAME" > "$ISO_NAME.sha256" )

log "ISO ready: $OUT_DIR/$ISO_NAME"
ls -lh "$OUT_DIR/$ISO_NAME" "$OUT_DIR/$ISO_NAME.sha256"
