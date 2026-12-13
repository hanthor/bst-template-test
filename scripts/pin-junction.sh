#!/usr/bin/env bash
# Pin a junction whose source is a GitHub tarball to the newest commit on a
# branch, and fill in the tarball's sha256:
#
#   scripts/pin-junction.sh elements/xfce.bst            # the default branch
#   scripts/pin-junction.sh elements/xfce.bst testing    # another branch
#
# The element's url can name a commit (…/archive/<sha>.tar.gz) or a branch
# (…/archive/main.tar.gz); either way the script rewrites url and ref.
# Do not use it on elements/dakota.bst: `just update-dakota` picks a Dakota
# commit that has a cache, and this script does not.
#
# Needs: git, curl, sha256sum.
set -euo pipefail

file=${1:?usage: scripts/pin-junction.sh <element.bst> [branch]}
branch=${2:-}
case "$(basename "$file")" in
    dakota.bst) echo "pin-junction: use 'just update-dakota' for dakota.bst" >&2; exit 2 ;;
esac

url=$(sed -n 's/^ *url: *//p' "$file" | head -1)
repo=$(printf '%s' "$url" | sed -n 's#^https://github.com/\([^/]*/[^/]*\)/archive/.*#\1#p')
if [ -z "$repo" ]; then
    echo "pin-junction: $file: url is not a github.com/<owner>/<repo>/archive/ tarball" >&2
    exit 1
fi

sha=$(git ls-remote "https://github.com/${repo}.git" "${branch:+refs/heads/}${branch:-HEAD}" | cut -f1)
if ! [[ "$sha" =~ ^[0-9a-f]{40}$ ]]; then
    echo "pin-junction: no branch '${branch:-HEAD}' in ${repo}" >&2
    exit 1
fi

new_url="https://github.com/${repo}/archive/${sha}.tar.gz"
digest=$(curl -fsSL "$new_url" | sha256sum | cut -d' ' -f1)

if grep -q '^ *ref:' "$file"; then
    sed -i -E -e "s#^( *url: *).*#\1${new_url}#" -e "s#^( *ref:).*#\1 ${digest}#" "$file"
else
    sed -i -E "s#^( *)url: *.*#\1url: ${new_url}\n\1ref: ${digest}#" "$file"
fi
echo "pin-junction: ${file}: ${repo}@${sha:0:12} (${branch:-default branch})"
