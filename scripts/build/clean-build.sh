#!/usr/bin/env bash
## Remove generated ISO build work and output, including files owned by root.

set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARGETS=("$REPO_ROOT/build/work" "$REPO_ROOT/build/output")

for target in "${TARGETS[@]}"; do
	case "$target" in
		"$REPO_ROOT"/build/work|"$REPO_ROOT"/build/output) ;;
		*) printf 'clean-build: refusing unsafe path: %s\n' "$target" >&2; exit 1 ;;
	esac
done

if (( EUID == 0 )); then
	rm -rf -- "${TARGETS[@]}"
else
	command -v sudo >/dev/null 2>&1 || {
		printf 'clean-build: sudo is needed to remove root-owned build files\n' >&2
		exit 1
	}
	sudo rm -rf -- "${TARGETS[@]}"
fi

printf 'Removed generated ISO work and output.\n'
