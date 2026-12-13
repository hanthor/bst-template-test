#!/usr/bin/env bash
# Prints "true" if this repository is ready to build: scripts/setup.sh has
# run in it, or it is the template itself. Prints "false" in a fresh copy of
# the template, which still has the template's names. CI uses this to set a
# new copy up before its first build.
set -euo pipefail
cd "$(dirname "$0")/.."
repo=$(printf '%s' "${GITHUB_REPOSITORY:-}" | tr '[:upper:]' '[:lower:]')
case "$repo" in
    tuna-os/bst-image-template|my-org/my-image) echo true; exit 0 ;;
esac
if grep -q 'ghcr.io/my-org/my-image' elements/custom/os-release.bst; then
    echo false
else
    echo true
fi
