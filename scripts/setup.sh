#!/usr/bin/env bash
# Make this template your image. The first build in a new copy runs it for
# you (.github/workflows/build.yml). To run it yourself, in your clone:
#
#   scripts/setup.sh                       # names from your git remote
#   scripts/setup.sh <owner> <image> ["Image Title"]
#
# It sets the project name, the image name, the GHCR repository that
# `bootc upgrade` follows, and the OCI labels. Then commit the result.
set -euo pipefail
cd "$(dirname "$0")/.."

owner=${1:-}
image=${2:-}
if [ -z "$owner" ] || [ -z "$image" ]; then
    remote=$(git remote get-url origin 2>/dev/null || true)
    path=$(printf '%s' "$remote" | sed -E 's#(\.git)?$##; s#^.*github\.com[:/]##')
    owner=${owner:-${path%%/*}}
    image=${image:-${path#*/}}
fi
owner=$(printf '%s' "$owner" | tr '[:upper:]' '[:lower:]')
image=$(printf '%s' "$image" | tr '[:upper:]' '[:lower:]')
if ! [[ "$owner" =~ ^[a-z0-9][a-z0-9._-]*$ && "$image" =~ ^[a-z0-9][a-z0-9._-]*$ ]] || [ "$image" = "bst-image-template" ]; then
    echo "usage: scripts/setup.sh <owner> <image> [\"Image Title\"]" >&2
    echo "(could not take the names from the git remote: '${owner}/${image}')" >&2
    exit 2
fi
title=${3:-$(printf '%s' "$image" | sed -E 's/[-_.]+/ /g; s/\b(.)/\u\1/g')}
# The title goes into sed replacement text below, where \ and & are special
# and | ends the expression. Escape them, or "Tom & Jerry" is spliced into the
# files as the matched template text, not as the title.
title_sed=$(printf '%s' "$title" | sed -e 's/[\\&|]/\\&/g')

sed -i -E "s/^name: .*/name: ${image}/" project.conf
sed -i -E \
    -e "s|^(  image-owner: ).*|\1${owner}|" \
    -e "s|^(  image-repo: ).*|\1${image}|" \
    -e "s|^(  image-title: ).*|\1${title_sed}|" \
    -e "s|^(  image-vendor: ).*|\1${owner}|" \
    -e "s|^(  image-url: ).*|\1https://github.com/${owner}/${image}|" \
    elements/oci/image-base.bst
url="https://github.com/${owner}/${image}"
sed -i -E \
    -e "s|^(  IMAGE_NAME: ).*|\1\"${image}\"|" \
    -e "s|^(  IMAGE_VENDOR: ).*|\1\"${owner}\"|" \
    -e "s|^(  IMAGE_REF: ).*|\1\"ostree-unverified-registry:docker://ghcr.io/${owner}/${image}\"|" \
    -e "s|^(  IMAGE_PRETTY_NAME: ).*|\1\"${title_sed}\"|" \
    -e "s|^(  VENDOR_NAME: ).*|\1\"${owner}\"|" \
    -e "s|^(  (VENDOR_URL\|HOME_URL\|DOCUMENTATION_URL): ).*|\1\"${url}\"|" \
    -e "s|^(  (SUPPORT_URL\|BUG_SUPPORT_URL): ).*|\1\"${url}/issues\"|" \
    -e "s|^(  ID: ).*|\1\"${image}\"|" \
    elements/custom/os-release.bst
sed -i -E \
    -e "s|^(  signed-repo: ).*|\1ghcr.io/${owner}/${image}|" \
    -e "s|^(  key-name: ).*|\1${image}|" \
    elements/custom/signing.bst
sed -i -E "s|^(export image_name := env\(\"BUILD_IMAGE_NAME\", \")[^\"]*|\1${image}|" Justfile
if [ -d files/custom/usr/share/my-image ] && [ "$image" != my-image ]; then
    git mv files/custom/usr/share/my-image "files/custom/usr/share/${image}" 2>/dev/null \
        || mv files/custom/usr/share/my-image "files/custom/usr/share/${image}"
fi

echo "Set up ${title}: ghcr.io/${owner}/${image}"
echo "Next: add packages to elements/custom/deps.bst, commit, and push."
