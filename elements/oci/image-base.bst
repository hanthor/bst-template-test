# The image without its boot layer: Dakota's oci/bluefin-base.bst, with
# oci/layers/image.bst (Dakota's packages plus custom/deps.bst) as its root.
# It runs Dakota's post-install steps (see Dakota's docs/oci-assembly.md):
# keep them in the same order. Set your image's name and labels in the
# variables below.
kind: script

build-depends:
  - freedesktop-sdk.bst:components/fakecap.bst
  - freedesktop-sdk.bst:components/oci-builder.bst
  - freedesktop-sdk.bst:components/glib.bst
  - gnome-build-meta.bst:core-deps/dconf.bst
  - freedesktop-sdk.bst:vm/prepare-image.bst
  - oci/layers/init-scripts.bst
  - filename: oci/layers/image.bst
    config:
      location: /layer
  - filename: oci/chunkah/image.bst
    config:
      location: /ownership
  - filename: dakota.bst:oci/chunkah-metadata-tool.bst
    config:
      location: /ownership-tool

environment:
  LD_PRELOAD: /usr/libexec/fakecap/fakecap.so
  FAKECAP_DB: /fakecap

variables:
  sysroot-seed: b57666f6-0fe5-4310-adff-f256936d164d
  # Your image. image-repo is the GHCR repository that `bootc upgrade`
  # follows: ghcr.io/<image-owner>/<image-repo>. scripts/setup.sh sets
  # these from your repository name.
  image-owner: hanthor
  image-repo: bst-template-test
  image-title: Bst Template Test
  image-description: A custom bootc image built on Bluefin (Dakota)
  image-vendor: hanthor
  image-url: https://github.com/hanthor/bst-template-test
  ownership-variant: default

config:
  commands:
    - mkdir /fakecap
    - |
      python3 /ownership-tool/ownership-tool/ownership_metadata.py verify-basis \
        --root /layer --basis /ownership/ownership/basis.json

    - |
      prepare-image.sh \
         --sysroot /layer \
         --initscripts /initial_scripts \
         --seed "%{sysroot-seed}" \
         --noroot --noboot --nodepmod >/dev/null

    - |
      systemd-sysusers --root /layer

    - |
      glib-compile-schemas /layer/usr/share/glib-2.0/schemas

    # bootc images must not have both /etc and /usr/etc.
    # /usr/etc is an ostree implementation detail generated client-side;
    # the image should only ship /etc.
    - |
      if [ -d /layer/usr/etc ]; then
        mkdir -p /layer/etc
        cp -a /layer/usr/etc/. /layer/etc/
        rm -rf /layer/usr/etc
      fi

    - |
      dconf update /layer/etc/dconf/db

    - |
      # Rebuild the shared library linker cache for the sysroot.
      # Without this, any SO version bump (e.g. Mesa libgallium, Pipewire)
      # leaves /etc/ld.so.cache stale after a `bootc switch`. The stale
      # cache causes dlopen() failures for the new SO name — silently
      # breaking the component on first boot with no obvious error.
      #
      # Reproducer: PR #497 junction bump Mesa 26.0.5 → 26.0.6 caused
      # GNOME Shell "No GPUs found" boot loop (GDM never started).
      # Root cause: dri_gbm.so has no RPATH and relied on the linker
      # cache to find libgallium-26.0.6.so, which was not yet in
      # /etc/ld.so.cache on the deployed system.
      ldconfig -r /layer -f /layer/etc/ld.so.conf

    # The boot layer owns every kernel module and runs depmod over them
    # without this root, so the base may hold neither modules (they would
    # skip signing and depmod, which breaks lockdown and Easy Anti-Cheat)
    # nor depmod configuration (the boot layer's depmod would ignore it).
    - |
      if [ -n "$(find /layer/usr/lib/modules -mindepth 1 -print -quit 2>/dev/null)" ]; then
        echo "FATAL: the base image has files under /usr/lib/modules; kernel modules belong in the boot layer" >&2
        find /layer/usr/lib/modules -mindepth 1 | head -n 20 >&2
        exit 1
      fi
      for dir in /layer/usr/lib/depmod.d /layer/etc/depmod.d; do
        if [ -n "$(find "$dir" -mindepth 1 -print -quit 2>/dev/null)" ]; then
          echo "FATAL: $dir is not empty; the boot layer's depmod cannot see base configuration" >&2
          exit 1
        fi
      done

    - |
      cd "%{install-root}"
      build-oci <<EOF
      mode: oci
      gzip: disabled
      images:
      - os: linux
        architecture: "%{go-arch}"
        layer: /layer
        comment: "Import %{image-title} layer"
        config:
          Labels:
            'com.github.containers.toolbox': 'true'
            'org.opencontainers.image.title': '%{image-title}'
            'org.opencontainers.image.description': '%{image-description}'
            'org.opencontainers.image.vendor': '%{image-vendor}'
            'org.opencontainers.image.url': '%{image-url}'
            'org.opencontainers.image.source': '%{image-url}'
            'containers.bootc': '1'
        index-annotations:
          'org.opencontainers.image.ref.name': 'ghcr.io/%{image-owner}/%{image-repo}:latest'
      EOF

    # build-oci normalizes generated metadata. Bind ownership to the completed
    # archive, not its pre-packaging source tree.
    - |
      python3 /ownership-tool/ownership-tool/ownership_metadata.py finalize-oci \
        --layout "%{install-root}" --root /layer \
        --basis /ownership/ownership/basis.json \
        --arch "%{go-arch}" --variant "%{ownership-variant}" \
        --output /ownership/final.json
      mkdir -p "%{install-root}/.dakota"
      cp /ownership/final.json "%{install-root}/.dakota/ownership-final.json"
