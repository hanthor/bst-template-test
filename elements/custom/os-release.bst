# Your image's /usr/lib/os-release and /usr/share/ublue-os/image-info.json,
# adapted from Dakota's include/os-release.yml. elements/dakota.bst puts this
# element in place of Dakota's oci/os-release.bst, so only the elements that
# stage it rebuild: the stacks and the image assembly. scripts/setup.sh sets
# the names; change the URLs to yours.
#
# IMAGE_REF matters: Bluefin's update tools read it to find the image that
# the system follows. It is unverified because no policy.json on the system
# names your signing key; ship one (files/custom/etc/containers/) and change
# it to ostree-image-signed if you sign with a key. VERSION_ID and IMAGE_VERSION stay "0" here; `just
# export` writes the build date into them.
kind: manual

build-depends:
  - dakota.bst:core/sandbox-tools.bst

depends:
  - freedesktop-sdk.bst:public-stacks/runtime-minimal.bst

variables:
  strip-binaries: ""

environment:
  IMAGE_NAME: "bst-template-test"
  IMAGE_VENDOR: "hanthor"
  IMAGE_REF: "ostree-unverified-registry:docker://ghcr.io/hanthor/bst-template-test"
  IMAGE_FLAVOR: "main"
  # image-info.json only: the real tag is known at runtime, not build time
  # (one digest is published as :testing and promoted to :stable), so
  # ublue-booted-image-sync replaces it at boot. os-release carries no tag.
  IMAGE_TAG: "latest"
  VERSION_ID: "0"
  IMAGE_VERSION: "0"

  IMAGE_PRETTY_NAME: "Bst Template Test"
  VENDOR_NAME: "hanthor"
  VENDOR_URL: "https://github.com/hanthor/bst-template-test"
  HOME_URL: "https://github.com/hanthor/bst-template-test"
  DOCUMENTATION_URL: "https://github.com/hanthor/bst-template-test"
  SUPPORT_URL: "https://github.com/hanthor/bst-template-test/issues"
  BUG_SUPPORT_URL: "https://github.com/hanthor/bst-template-test/issues"
  CODE_NAME: "custom"
  ID: "bst-template-test"

config:
  build-commands:
    - mkdir -p %{install-root}%{indep-libdir}/
    - |
      cat >"%{install-root}%{indep-libdir}/os-release" <<EOF
      NAME="${IMAGE_PRETTY_NAME}"
      ID="${ID}"
      ID_LIKE="org.gnome.os"
      VERSION_CODENAME="${CODE_NAME}"
      PRETTY_NAME="${IMAGE_PRETTY_NAME}"
      VENDOR_NAME="${VENDOR_NAME}"
      VENDOR_URL="${VENDOR_URL}"
      BUG_REPORT_URL="${BUG_SUPPORT_URL}"
      HOME_URL="${HOME_URL}"
      DOCUMENTATION_URL="${DOCUMENTATION_URL}"
      SUPPORT_URL="${SUPPORT_URL}"
      LOGO=img-logo-icon
      DEFAULT_HOSTNAME="${ID}"
      IMAGE_ID="${IMAGE_NAME}"
      IMAGE_NAME="${IMAGE_NAME}"
      IMAGE_VENDOR="${IMAGE_VENDOR}"
      IMAGE_REF="${IMAGE_REF}"
      IMAGE_FLAVOR="${IMAGE_FLAVOR}"
      VERSION_ID="${VERSION_ID}"
      IMAGE_VERSION="${IMAGE_VERSION}"
      EOF
      mkdir -p %{install-root}%{sysconfdir}/
      ln -sf ../usr/lib/os-release %{install-root}%{sysconfdir}/os-release

    - |
      # umotd and uwelcome take the first NAME="..." match as the OS name, so
      # NAME= must precede PRETTY_NAME=, VENDOR_NAME= and IMAGE_NAME=. The
      # sandbox has only bash and coreutils, so no sed or grep here.
      first=""
      while IFS= read -r line; do
        case "${line}" in *NAME=\"*) first="${line}"; break ;; esac
      done <"%{install-root}%{indep-libdir}/os-release"
      if [ "${first}" != "NAME=\"${IMAGE_PRETTY_NAME}\"" ]; then
        echo "ERROR: os-release must list NAME= before any other *NAME= field" >&2
        exit 1
      fi

    - mkdir -p "%{install-root}%{datadir}/ublue-os"
    - |
      cat >"%{install-root}%{datadir}/ublue-os/image-info.json" <<EOF
      {
        "image-name": "${IMAGE_NAME}",
        "image-ref": "${IMAGE_REF}",
        "image-flavor": "${IMAGE_FLAVOR}",
        "image-vendor": "${IMAGE_VENDOR}",
        "image-tag": "${IMAGE_TAG}"
      }
      EOF
