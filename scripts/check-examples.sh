#!/usr/bin/env bash
# Check that the examples in examples/desktops/ still load against the
# Dakota commit in elements/dakota.bst. For each example, copy the
# repository to a temporary directory, copy the example's files on top (as
# docs/desktops.md tells you to), and run `bst show` on the example's
# elements. This catches renamed or removed elements in Dakota or in the
# projects the examples junction.
#
#   scripts/check-examples.sh              # every example
#   scripts/check-examples.sh xfce kde     # some of them
#
# Runs bst through `just bst`, so it needs podman and just.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD

# Examples that only make sense on top of another one.
declare -A base=([explicit-base]=xfce)

# What an example needs added to project.conf (docs/desktops.md says the
# same). Tuna Desktop's repository is a fork of Dakota, and its project is
# also called "bluefin": marking the junction internal keeps the two apart.
declare -A conf=([tuna-desktop]=$'\njunctions:\n  internal:\n  - tuna-desktop.bst\n')

if [ $# -eq 0 ]; then
    set -- $(cd examples/desktops && ls -d */ | tr -d /)
fi

failed=()
for name in "$@"; do
    dir="examples/desktops/${name}"
    [ -d "$dir" ] || { echo "check-examples: no example '${name}'" >&2; exit 2; }
    echo "::group::${name}"
    tmp=$(mktemp -d)
    git ls-files -z | xargs -0 cp --parents -t "$tmp"
    for layer in ${base[$name]:-} "$name"; do
        cp -r "examples/desktops/${layer}/." "$tmp/"
        printf '%s' "${conf[$layer]:-}" >> "$tmp/project.conf"
    done
    # The elements this example adds, as bst names them.
    targets=$(cd "$dir/elements" && find . -name '*.bst' | sed 's#^\./##' | sort)
    junctions=$(cd "$dir/elements" && grep -l '^kind: junction' $targets || true)
    for j in $junctions; do
        if ! grep -Eq '/archive/[0-9a-f]{40}\.tar\.gz' "$tmp/elements/$j"; then
            echo "check-examples: ${name}: elements/${j} is not pinned; run scripts/pin-junction.sh on it" >&2
        fi
    done
    shown=$(for t in $targets; do grep -q '^kind: junction' "$dir/elements/$t" || echo "$t"; done)
    if (cd "$tmp" && just bst show --deps all --format '%{name}' $shown >/dev/null); then
        echo "check-examples: ${name}: OK"
    else
        echo "check-examples: ${name}: FAILED" >&2
        failed+=("$name")
    fi
    rm -rf "$tmp"
    echo "::endgroup::"
done

if [ ${#failed[@]} -gt 0 ]; then
    echo "check-examples: failed: ${failed[*]}" >&2
    exit 1
fi
