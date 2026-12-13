#!/usr/bin/env bash
# Move every tuna-os/bst-ci pin in this repository (the reusable workflows
# in .github/workflows/ and bst_ci_commit in the Justfile) to the newest
# commit on bst-ci's main branch. Prints the change; exits 0 with no change
# if already there.
#
# Needs: gh (authenticated).
set -euo pipefail
cd "$(dirname "$0")/.."

UPSTREAM=${BST_CI_REPO:-tuna-os/bst-ci}
BRANCH=${BST_CI_BRANCH:-main}

sha=$(gh api "repos/${UPSTREAM}/commits/${BRANCH}" --jq .sha)
if ! [[ "$sha" =~ ^[0-9a-f]{40}$ ]]; then
    echo "update-bst-ci: could not resolve ${UPSTREAM}@${BRANCH}" >&2
    exit 1
fi

current=$(sed -n 's/^bst_ci_commit := "\([0-9a-f]\{40\}\)"/\1/p' Justfile)
if ! [[ "$current" =~ ^[0-9a-f]{40}$ ]]; then
    echo "update-bst-ci: no bst_ci_commit in the Justfile" >&2
    exit 1
fi
if [ "$current" = "$sha" ]; then
    echo "update-bst-ci: already at ${UPSTREAM}@${sha}"
    exit 0
fi

files=$(grep -rl "$current" Justfile .github/workflows/)
# shellcheck disable=SC2086
sed -i "s/${current}/${sha}/g" $files
echo "update-bst-ci: ${current:0:12} -> ${sha:0:12}"
