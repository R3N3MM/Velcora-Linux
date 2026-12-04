#!/usr/bin/env bash
## Validate the distro version and optional release tag.
## Usage: bash scripts/release/validate-version.sh [tag]

set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$REPO_ROOT/VERSION")"
EXPECTED_TAG="v$VERSION"

die() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[A-Za-z0-9.]+)?$ ]]; then
	die "VERSION '$VERSION' is not a valid version string"
fi

if [[ ! -f "$REPO_ROOT/CHANGELOG.md" ]] \
	|| ! grep -Fq "## [$VERSION] - " "$REPO_ROOT/CHANGELOG.md"; then
	die "CHANGELOG.md must contain a dated section for [$VERSION] before release"
fi

if (( $# > 1 )); then
	die "usage: $0 [tag]"
fi

if (( $# == 1 )) && [[ "$1" != "$EXPECTED_TAG" ]]; then
	die "release tag '$1' does not match VERSION '$VERSION'; expected '$EXPECTED_TAG'"
fi

if (( $# == 1 )); then
	printf 'Release version %s is valid for tag %s\n' "$VERSION" "$1"
else
	printf 'Release version %s is valid\n' "$VERSION"
fi
