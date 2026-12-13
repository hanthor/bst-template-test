# Live ISO recipes. The Justfile imports this file. See docs/iso.md.
#
# The ISO is Dakota's live ISO (elements/iso/ and files/live-iso/ in
# projectbluefin/dakota), built from your published image. Everything it
# needs comes through the dakota.bst junction: dakota.bst:iso/tools.bst holds
# the build script, the installer and the tools, and it comes from Bluefin's
# cache. You build nothing.
#
#   just iso                 # ISO of ghcr.io/<owner>/<image>:latest
#   just iso-local           # ISO of localhost/<image>:latest (after just build)
#   just iso-test            # boot it in QEMU, headless, until the desktop is up
#   just boot-iso            # boot it in a QEMU window, with an empty disk

# Where the ISO and its working files go
iso_dir := ".build-iso"

# How `just boot-iso` shows the VM: gtk (a window), vnc=:0 (VNC on port
# 5900) or none
iso_display := env("ISO_DISPLAY", "gtk")

# The date written into the ISO's filesystems, so the same image gives the
# same ISO (as Dakota's scripts/live_iso.py)
iso_source_date_epoch := "1321009871"

# The image the ISO installs and the reference the installed system follows
# for updates. IMAGE is anything skopeo reads (docker://..., oci:...,
# containers-storage:...). ORIGIN is registry/name:tag. Both default to
# IMAGE_REF in elements/custom/os-release.bst, with the :latest tag.
# Build a live ISO from your published image
[group('iso')]
iso image="" origin="":
    #!/usr/bin/env bash
    set -euo pipefail
    command -v skopeo >/dev/null || { echo "ERROR: install skopeo" >&2; exit 1; }
    # IMAGE_REF="ostree-unverified-registry:docker://ghcr.io/<owner>/<image>"
    published=$(sed -n 's|^ *IMAGE_REF: *"[^"]*docker://\([^"]*\)".*|\1|p' \
        elements/custom/os-release.bst | head -1)
    published="${published}:${image_tag}"
    image={{quote(image)}}
    origin={{quote(origin)}}
    [ -n "$image" ] || image="docker://${published}"
    if [ -z "$origin" ]; then
        case "$image" in
            docker://*:*) origin="${image#docker://}" ;;
            *) origin="$published" ;;
        esac
    fi
    if ! [[ "$origin" =~ ^[a-z0-9.-]+(/[a-z0-9._-]+)+:[A-Za-z0-9._-]+$ ]]; then
        echo "ERROR: ORIGIN must be registry/name:tag, not '${origin}'" >&2
        exit 1
    fi
    case "$origin" in
        ghcr.io/my-org/*) echo "WARNING: ${origin} is the template's placeholder; run scripts/setup.sh" >&2 ;;
    esac

    dir="{{iso_dir}}"
    if [ -e "$dir" ] && ! rm -rf "$dir" 2>/dev/null; then sudo rm -rf "$dir"; fi
    mkdir -p "$dir/work" "$dir/out"

    echo "==> Copying ${image} (installs as ${origin})"
    # --preserve-digests: the installed system records the manifest digest,
    # and it must be the one the registry serves.
    case "$image" in
        containers-storage:*)
            # `just build` loads into the rootful store.
            sudo skopeo copy --preserve-digests "$image" "oci:${dir}/image:${origin}"
            sudo chown -R "$(id -u):$(id -g)" "$dir/image" ;;
        *)
            skopeo copy --preserve-digests "$image" "oci:${dir}/image:${origin}" ;;
    esac

    echo "==> Fetching Dakota's ISO tools (dakota.bst:iso/tools.bst)"
    just bst build dakota.bst:iso/tools.bst

    echo "==> Building the ISO"
    # The sandbox root is read-only: every path that the build writes is a
    # mount of a directory under {{iso_dir}}.
    just bst shell \
        --mount "/src/${dir}/image" /image \
        --mount "/src/${dir}/work" /build \
        --mount "/src/${dir}/out" /out \
        dakota.bst:iso/tools.bst -- \
        env WORK=/build ROOT_WORK=/build TMPDIR=/build \
        SOURCE_DATE_EPOCH={{iso_source_date_epoch}} \
        python3 /usr/libexec/dakota-live-iso/build.py /image /out "$origin"

    for f in "$dir"/out/dakota-live*; do
        mv "$f" "$dir/${image_name}-live${f##*/dakota-live}"
    done
    rm -rf "$dir/work" "$dir/out" "$dir/image"
    (cd "$dir" && sha256sum "${image_name}-live.iso" > "${image_name}-live.iso-CHECKSUM")
    ls -lh "$dir"
    cat "$dir/${image_name}-live.json"

# The installed system still follows the published image (IMAGE_REF), so
# its first update downloads the image that CI pushed.
# Build a live ISO from the image that `just build` loaded
[group('iso')]
iso-local: (iso ("containers-storage:localhost/" + image_name + ":" + image_tag))

# Boot the ISO in QEMU without a display, as a USB stick, and wait until the
# desktop is up. Uses Dakota's scripts/iso_smoke_boot.py. Needs KVM.
# Smoke-test the ISO in QEMU (headless)
[group('iso')]
iso-test iso=(iso_dir + "/" + image_name + "-live.iso") timeout="600": _dakota-smoke-boot
    python3 .cache/iso_smoke_boot.py {{quote(iso)}} --media usb \
        --timeout {{timeout}} --log {{quote(iso_dir + "/serial.log")}}

# Opens a QEMU window. The VM has an empty 64 GB disk, which boots first
# once something is installed on it, a software TPM when swtpm is installed
# (the installer encrypts only with a TPM), and a network.
# Boot the ISO in a QEMU window, to try the installer
[group('iso')]
boot-iso iso=(iso_dir + "/" + image_name + "-live.iso") disk=(iso_dir + "/disk.qcow2") ram="8G":
    #!/usr/bin/env bash
    set -euo pipefail
    iso={{quote(iso)}}
    disk={{quote(disk)}}
    [ -f "$iso" ] || { echo "ERROR: ${iso} not found. Run 'just iso' first." >&2; exit 1; }
    command -v qemu-system-x86_64 >/dev/null || { echo "ERROR: install qemu-system-x86_64" >&2; exit 1; }
    code="" vars=""
    for pair in /usr/share/edk2/ovmf/OVMF_CODE.fd:/usr/share/edk2/ovmf/OVMF_VARS.fd \
                /usr/share/OVMF/OVMF_CODE_4M.fd:/usr/share/OVMF/OVMF_VARS_4M.fd \
                /usr/share/OVMF/OVMF_CODE.fd:/usr/share/OVMF/OVMF_VARS.fd \
                /usr/share/qemu/edk2-x86_64-code.fd:/usr/share/qemu/edk2-i386-vars.fd; do
        if [ -f "${pair%%:*}" ] && [ -f "${pair##*:}" ]; then code=${pair%%:*} vars=${pair##*:}; break; fi
    done
    [ -n "$code" ] || { echo "ERROR: no UEFI firmware found; install edk2-ovmf (Fedora) or ovmf (Debian, Ubuntu)" >&2; exit 1; }
    state="$(dirname "$disk")"
    mkdir -p "$state"
    [ -f "$disk" ] || qemu-img create -q -f qcow2 "$disk" 64G
    [ -f "$state/OVMF_VARS.fd" ] || cp "$vars" "$state/OVMF_VARS.fd"
    tpm=()
    if command -v swtpm >/dev/null; then
        mkdir -p "$state/tpm"
        swtpm socket --tpm2 --tpmstate dir="$state/tpm" \
            --ctrl type=unixio,path="$state/tpm/sock" --daemon --terminate
        tpm=(-chardev socket,id=chrtpm,path="$state/tpm/sock"
             -tpmdev emulator,id=tpm0,chardev=chrtpm -device tpm-tis,tpmdev=tpm0)
    else
        echo "NOTE: swtpm is not installed, so the VM has no TPM and the installer cannot encrypt."
    fi
    accel=(-machine q35)
    [ -w /dev/kvm ] && accel=(-machine q35,accel=kvm -cpu host)
    echo "==> Booting ${iso}. Delete ${disk} and ${state}/OVMF_VARS.fd to start over."
    qemu-system-x86_64 "${accel[@]}" -smp 4 -m {{ram}} \
        -drive if=pflash,format=raw,unit=0,readonly=on,file="$code" \
        -drive if=pflash,format=raw,unit=1,file="$state/OVMF_VARS.fd" \
        -drive if=none,id=disk,format=qcow2,file="$disk" \
        -device virtio-blk-pci,drive=disk,bootindex=1 \
        -drive if=none,id=iso,format=raw,readonly=on,file="$iso" \
        -device virtio-blk-pci,drive=iso,bootindex=2 \
        "${tpm[@]}" \
        -device virtio-vga -display {{iso_display}} \
        -nic user,model=virtio-net-pci \
        -serial file:"$state/serial.log"

# Dakota's QEMU boot check, at the junction's commit, as `just dakota-tools`
# fetches Dakota's export tools.
[private]
_dakota-smoke-boot:
    #!/usr/bin/env bash
    set -euo pipefail
    url=$(sed -n 's/^ *url: *//p' elements/dakota.bst | head -1)
    sha=$(sed -n 's/^ *ref: *//p' elements/dakota.bst | head -1)
    stamp=".cache/iso_smoke_boot.${sha}"
    if [ -f "$stamp" ] && [ -f .cache/iso_smoke_boot.py ]; then exit 0; fi
    mkdir -p .cache
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    curl -fsSL "$url" -o "$tmp/dakota.tar.gz"
    echo "${sha}  $tmp/dakota.tar.gz" | sha256sum -c --quiet
    tar -xzf "$tmp/dakota.tar.gz" -C "$tmp" --strip-components=1 --wildcards '*/scripts/iso_smoke_boot.py'
    cp "$tmp/scripts/iso_smoke_boot.py" .cache/iso_smoke_boot.py
    rm -f .cache/iso_smoke_boot.*[0-9a-f]
    touch "$stamp"

# Delete the ISO, its VM disk and their working files
[group('iso')]
clean-iso:
    if [ -e {{iso_dir}} ] && ! rm -rf {{iso_dir}} 2>/dev/null; then sudo rm -rf {{iso_dir}}; fi
