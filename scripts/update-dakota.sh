#!/usr/bin/env bash
# Move elements/dakota.bst to projectbluefin/dakota's newest commit whose
# build.yml push run on `testing` succeeded. That run filled Dakota's cache,
# so its elements come from cache.projectbluefin.io and you build only
# your own. Prints the commit; exits 0 with no change if already there.
#
# Needs: gh (authenticated), curl, sha256sum.
set -euo pipefail
cd "$(dirname "$0")/.."

UPSTREAM=${DAKOTA_REPO:-projectbluefin/dakota}
BRANCH=${DAKOTA_BRANCH:-testing}

sha=$(gh api \
    "repos/${UPSTREAM}/actions/workflows/build.yml/runs?branch=${BRANCH}&event=push&status=success&per_page=1" \
    --jq '.workflow_runs[0].head_sha // empty')
if ! [[ "$sha" =~ ^[0-9a-f]{40}$ ]]; then
    echo "update-dakota: no successful build.yml push run on ${UPSTREAM}@${BRANCH}" >&2
    exit 1
fi

current=$(sed -n 's#^ *url: *https://github.com/[^/]*/[^/]*/archive/\([0-9a-f]\{40\}\)\.tar\.gz#\1#p' elements/dakota.bst)
if [ "$current" = "$sha" ]; then
    echo "update-dakota: already at ${UPSTREAM}@${sha}"
    exit 0
fi

url="https://github.com/${UPSTREAM}/archive/${sha}.tar.gz"
digest=$(curl -fsSL "$url" | sha256sum | cut -d' ' -f1)
sed -i -E \
    -e "s#^( *url: *).*#\1${url}#" \
    -e "s#^( *ref:).*#\1 ${digest}#" \
    elements/dakota.bst
echo "update-dakota: ${current:-none} -> ${sha}"
