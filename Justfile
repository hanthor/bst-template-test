# Build your image on your own machine. CI runs the same recipes
# (.github/workflows/build.yml). `just` lists them.

# List the recipes
[group('info')]
default:
    @just --list

# ── Configuration ─────────────────────────────────────────────────────
export image_name := env("BUILD_IMAGE_NAME", "bst-template-test")
export image_tag := env("BUILD_IMAGE_TAG", "latest")

# The BuildStream container. Keep it equal to BST2_IMAGE in
# .github/workflows/build.yml.
export bst2_image := env("BST2_IMAGE", "registry.gitlab.com/freedesktop-sdk/infrastructure/freedesktop-sdk-docker-images/bst2@sha256:ca6001c4fb10ddab1a6d48d50f781e09bcf9525321338ab2935962dd4f5196cc")

# tuna-os/bst-ci, for chunkify.sh. Keep it equal to the multirunner-build.yml
# pin in .github/workflows/build.yml.
bst_ci_commit := "8c5259b5ab6c5aae9a3222d71d9002e75c1621a6"

# OCI labels that CI sets
export OCI_IMAGE_CREATED := env("OCI_IMAGE_CREATED", "")
export OCI_IMAGE_REVISION := env("OCI_IMAGE_REVISION", "")
export OCI_IMAGE_VERSION := env("OCI_IMAGE_VERSION", "")

# ── BuildStream ───────────────────────────────────────────────────────
# Examples:
#   just bst show oci/image.bst
#   just bst build custom/fastfetch.bst
#   BST_FLAGS="--config /src/buildstream-ci.conf" just bst build oci/image.bst
# Run any bst command in the bst2 container
[group('dev')]
bst *ARGS:
    #!/usr/bin/env bash
    set -euo pipefail
    mkdir -p "${HOME}/.cache/buildstream"
    FLAGS="${BST_FLAGS:---no-interactive}"
    # shellcheck disable=SC2086
    podman run --rm --privileged --device /dev/fuse --network=host \
        -v "{{justfile_directory()}}:/src:rw" \
        -v "${HOME}/.cache/buildstream:/root/.cache/buildstream:rw" \
        -w /src "${bst2_image}" \
        bash -c 'ulimit -n 1048576 || true; exec bst "$@"' bst $FLAGS {{ARGS}}

# The elements that no public cache has are the ones that you build;
# everything else is a download.
# Show which elements of the image you would build
[group('dev')]
check-cache target="oci/image.bst":
    #!/usr/bin/env bash
    set -euo pipefail
    just bst artifact show --deps all "{{target}}" 2>/dev/null \
        | grep -v '^\[' > .bst-artifact-show.txt || true
    echo "Elements by state:"
    awk 'NF {print $1, ($1 == "not" ? $2 : "")}' .bst-artifact-show.txt | sort | uniq -c
    echo
    echo "To build:"
    grep 'not cached' .bst-artifact-show.txt | awk '{print "  " $3}'
    rm -f .bst-artifact-show.txt

# ── Build ─────────────────────────────────────────────────────────────
# Build the image and load it into podman as localhost/<image_name>:<image_tag>
[group('build')]
build: (bst "build" "oci/image.bst") export

# As Dakota's `just export`: squash, set the build date in os-release, and
# bind the ownership manifest to the image ID for `just chunkify`.
# Load the built image into the rootful podman store
[group('build')]
export: dakota-tools
    #!/usr/bin/env bash
    set -euo pipefail
    SUDO_CMD=""
    if [ "$(id -u)" -ne 0 ]; then SUDO_CMD="sudo"; fi
    FINAL_NAME="${image_name}"
    FINAL_TAG="${image_tag}"

    echo "==> Exporting oci/image.bst to ${FINAL_NAME}:${FINAL_TAG}..."
    rm -rf .build-out .build-ownership-source
    just bst artifact checkout oci/image.bst --directory /src/.build-out
    SIDECAR=.build-out/.dakota/ownership-final.json
    if [ ! -f "$SIDECAR" ] || [ -L "$SIDECAR" ]; then
        echo "ERROR: oci/image.bst did not produce an ownership sidecar" >&2
        exit 1
    fi
    mkdir -p .build-ownership-source
    cp --no-dereference "$SIDECAR" .build-ownership-source/ownership-final.json
    if [ "${EXPORT_DROP_BST_CACHE:-}" = "1" ]; then
        # CI: the squash below does not fit on the runner beside the cache.
        sudo rm -rf "${HOME}/.cache/buildstream"
    fi

    IMAGE_ID=$($SUDO_CMD podman pull -q oci:.build-out)
    IMAGE_ID=${IMAGE_ID#sha256:}
    [[ "$IMAGE_ID" =~ ^[0-9a-f]{64}$ ]] || { echo "ERROR: bad image ID: $IMAGE_ID" >&2; exit 1; }
    mv .build-ownership-source/ownership-final.json ".build-ownership-source/${IMAGE_ID}.json"
    rm -rf .build-out

    DATE_TAG="$(date -u +%Y%m%d)"
    LABEL_ARGS=""
    if [ -n "${OCI_IMAGE_CREATED}" ]; then
        LABEL_ARGS="${LABEL_ARGS} --label org.opencontainers.image.created=${OCI_IMAGE_CREATED}"
    fi
    if [ -n "${OCI_IMAGE_REVISION}" ]; then
        LABEL_ARGS="${LABEL_ARGS} --label org.opencontainers.image.revision=${OCI_IMAGE_REVISION}"
    fi
    LABEL_ARGS="${LABEL_ARGS} --label org.opencontainers.image.version=${OCI_IMAGE_VERSION:-$DATE_TAG}"

    # Squash and write the build date into os-release. Keep the mtimes of
    # os-release and /usr/lib, so that chunkah's layers stay the same.
    # shellcheck disable=SC2016,SC2086
    printf 'FROM %s\nRUN OS_RELEASE_MTIME="$(stat -c %%y /usr/lib/os-release)" \\\n    && USR_LIB_MTIME="$(stat -c %%y /usr/lib)" \\\n    && sed -i "s/^VERSION_ID=.*/VERSION_ID=\\"%s\\"/" /usr/lib/os-release \\\n    && sed -i "s/^IMAGE_VERSION=.*/IMAGE_VERSION=\\"%s\\"/" /usr/lib/os-release \\\n    && touch -d "$OS_RELEASE_MTIME" /usr/lib/os-release \\\n    && touch -d "$USR_LIB_MTIME" /usr/lib\n' "$IMAGE_ID" "$DATE_TAG" "$DATE_TAG" \
        | $SUDO_CMD podman build --pull=never --security-opt label=type:unconfined_t --squash-all ${LABEL_ARGS} \
            --iidfile .build-ownership-source/final-image-id -t "${FINAL_NAME}:${FINAL_TAG}" -f - .
    $SUDO_CMD podman rmi "$IMAGE_ID" || true

    FINAL_IMAGE_ID=$(cat .build-ownership-source/final-image-id)
    FINAL_IMAGE_ID=${FINAL_IMAGE_ID#sha256:}
    [[ "$FINAL_IMAGE_ID" =~ ^[0-9a-f]{64}$ ]] || { echo "ERROR: bad final image ID" >&2; exit 1; }
    OWNERSHIP_DIR=".build-ownership/${FINAL_IMAGE_ID}"
    rm -rf "$OWNERSHIP_DIR"
    mkdir -p "$OWNERSHIP_DIR"
    cp ".build-ownership-source/${IMAGE_ID}.json" "$OWNERSHIP_DIR/ownership-source.json"
    MOUNT=$($SUDO_CMD podman image mount "$FINAL_IMAGE_ID")
    cleanup() { $SUDO_CMD podman image umount "$FINAL_IMAGE_ID" >/dev/null 2>&1 || true; }
    trap cleanup EXIT
    ARCH=$($SUDO_CMD podman image inspect --format '{{"{{"}}.Architecture{{"}}"}}' "$FINAL_IMAGE_ID")
    $SUDO_CMD python3 scripts/ownership_metadata.py rebind-exported \
        --root "$MOUNT" --sidecar "$OWNERSHIP_DIR/ownership-source.json" \
        --image-id "$FINAL_IMAGE_ID" --arch "$ARCH" --variant default \
        --output "$OWNERSHIP_DIR/ownership-final.json" \
        --manifest "$OWNERSHIP_DIR/fakecap-manifest.tsv"
    if [ -n "$SUDO_CMD" ]; then
        $SUDO_CMD chown --reference="$OWNERSHIP_DIR" \
            "$OWNERSHIP_DIR/ownership-final.json" "$OWNERSHIP_DIR/fakecap-manifest.tsv"
    fi
    printf '%s\n' "$FINAL_IMAGE_ID" > "$OWNERSHIP_DIR/image-id"
    cleanup
    trap - EXIT
    rm -rf .build-ownership-source
    echo "==> Loaded ${FINAL_NAME}:${FINAL_TAG}"

# An update then downloads only the components that changed. Uses
# tuna-os/bst-ci's chunkify.sh.
# Split the exported image into one layer per component (chunkah)
[group('build')]
chunkify image_ref=("localhost/" + image_name + ":" + image_tag): dakota-tools
    #!/usr/bin/env bash
    set -euo pipefail
    dir="${HOME}/.cache/bst-ci/{{bst_ci_commit}}"
    if [ ! -x "$dir/scripts/chunkify.sh" ]; then
        rm -rf "$dir"; git init -q "$dir"
        git -C "$dir" fetch -q --depth 1 https://github.com/tuna-os/bst-ci "{{bst_ci_commit}}"
        git -C "$dir" checkout -q FETCH_HEAD
    fi
    "$dir/scripts/chunkify.sh" --project-dir "{{justfile_directory()}}" "{{image_ref}}"

# scripts/ownership_metadata.py and files/fakecap/fakecap-restore.c are not
# committed here, so they always match the Dakota you build on.
# Fetch Dakota's export tools at the junction's commit
[group('dev')]
dakota-tools:
    #!/usr/bin/env bash
    set -euo pipefail
    url=$(sed -n 's/^ *url: *//p' elements/dakota.bst | head -1)
    sha=$(sed -n 's/^ *ref: *//p' elements/dakota.bst | head -1)
    stamp=".cache/dakota-tools.${sha}"
    if [ -f "$stamp" ] && [ -f scripts/ownership_metadata.py ] && [ -f files/fakecap/fakecap-restore.c ]; then
        exit 0
    fi
    mkdir -p .cache
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    curl -fsSL "$url" -o "$tmp/dakota.tar.gz"
    echo "${sha}  $tmp/dakota.tar.gz" | sha256sum -c --quiet
    tar -xzf "$tmp/dakota.tar.gz" -C "$tmp" --strip-components=1 \
        --wildcards '*/scripts/ownership_metadata.py' '*/files/fakecap/fakecap-restore.c'
    mkdir -p scripts files/fakecap
    cp "$tmp/scripts/ownership_metadata.py" scripts/
    cp "$tmp/files/fakecap/fakecap-restore.c" files/fakecap/
    rm -f .cache/dakota-tools.* files/fakecap/fakecap-restore
    touch "$stamp"

# Its elements then match what Dakota's cache holds. Needs the gh CLI.
# Move the Dakota junction to Dakota's newest green commit
[group('dev')]
update-dakota:
    scripts/update-dakota.sh

# Needs the gh CLI. Dependabot updates the other GitHub Actions.
# Move the tuna-os/bst-ci pins to bst-ci's newest main commit
[group('dev')]
update-bst-ci:
    scripts/update-bst-ci.sh

# ── Test ──────────────────────────────────────────────────────────────
# Test the scripts in scripts/ against throwaway repositories (no network)
[group('test')]
test-scripts:
    tests/scripts.sh

# Lint the exported image with bootc's own checks
[group('test')]
lint image_ref=("localhost/" + image_name + ":" + image_tag):
    #!/usr/bin/env bash
    set -euo pipefail
    SUDO_CMD=""
    if [ "$(id -u)" -ne 0 ]; then SUDO_CMD="sudo"; fi
    $SUDO_CMD podman run --rm --pull=never "{{image_ref}}" bootc container lint

# Delete the build outputs (not the BuildStream cache)
[group('dev')]
clean:
    rm -rf .build-out .build-ownership .build-ownership-source .build-layer .bst logs

# ── Layered image (docs/layered.md) ───────────────────────────────────
# Each element listed in elements/layered/layer.bst goes into .build-layer/
# without its dependencies.
# Build the elements of the layered image's layer
[group('layered')]
layer:
    #!/usr/bin/env bash
    set -euo pipefail
    elements=$(sed -n 's/^ *- *\([^ #]*\.bst\) *$/\1/p' elements/layered/layer.bst)
    [ -n "$elements" ] || { echo "ERROR: elements/layered/layer.bst lists nothing" >&2; exit 1; }
    # shellcheck disable=SC2086
    just bst build $elements
    rm -rf .build-layer .build-layer-parts
    mkdir -p .build-layer .build-layer-parts
    for e in $elements; do
        part=".build-layer-parts/$(echo "$e" | tr '/:' '__')"
        just bst artifact checkout --deps none "$e" --directory "/src/${part}"
        cp -a "${part}/." .build-layer/
    done
    rm -rf .build-layer-parts
    echo "==> Layer in .build-layer/:"
    find .build-layer -type f | sed 's#^\.build-layer#  #' | head -50

# Build the layered image: the base in layered/Containerfile plus your layer
[group('layered')]
build-layered: layer
    podman build -f layered/Containerfile --build-arg IMAGE_VERSION="$(date -u +%Y%m%d)" \
        -t "localhost/${image_name}:layered" .build-layer
    @echo "==> Built localhost/${image_name}:layered"

# Live ISO recipes (docs/iso.md)
import "iso.justfile"
