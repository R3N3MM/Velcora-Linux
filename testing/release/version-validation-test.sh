#!/usr/bin/env bash

set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$REPO_ROOT/VERSION")"
VALIDATOR="$REPO_ROOT/scripts/release/validate-version.sh"

bash "$VALIDATOR" "v$VERSION"

if bash "$VALIDATOR" "v$VERSION-invalid" >/dev/null 2>&1; then
	printf 'error: release validator accepted a mismatched tag\n' >&2
	exit 1
fi

printf 'Release version validation tests passed\n'
