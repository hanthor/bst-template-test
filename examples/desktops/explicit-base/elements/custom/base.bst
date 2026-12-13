# Bluefin (Dakota) without the GNOME desktop: the parts of Dakota's
# oci/layers/bluefin-stack.bst that any desktop can use.
#
# It lists Dakota's elements one by one instead of depending on
# bluefin/deps.bst and gnome-build-meta's gnomeos-deps/deps.bst, because
# those two pull in GNOME Shell, Mutter and GDM (core/meta-gnome-core-shell.bst).
# Each element listed here keeps Dakota's cache key, so it downloads from
# cache.projectbluefin.io. Only this stack itself is new.
#
# Left out on purpose (the GNOME desktop):
#   gnome-build-meta.bst:core/meta-gnome-core-shell.bst   GNOME Shell, Mutter, GDM, Settings, ...
#   gnome-build-meta.bst:core/meta-gnome-core-apps.bst    Nautilus, Disks (Dakota's list)
#   gnome-build-meta.bst:gnomeos-deps/gnome-mimeapps.bst  GNOME default applications
#   gnome-build-meta.bst:core-deps/xdg-desktop-portal-gnome.bst
#   dakota.bst:bluefin/gnome-shell-extensions.bst, nautilus-python.bst,
#   gnome-ponytail-daemon.bst, gnome-epub-thumbnailer.bst
# Everything else that GNOME pulled in comes back only if your desktop
# depends on it (GNOME libraries such as GTK and libadwaita are in
# sdk-platform.bst below).
#
# Sources: Dakota's bluefin/deps.bst and oci/layers/bluefin-stack.bst, and
# gnome-build-meta's gnomeos-deps/deps.bst, at the commit in dakota.bst.
# Compare them again when you move dakota.bst.
kind: stack

depends:
  # ── From gnome-build-meta's gnomeos-deps/deps.bst ──────────────────────
  - gnome-build-meta.bst:core/meta-gnome-core-os-services.bst
  - gnome-build-meta.bst:sdk-platform.bst

  - gnome-build-meta.bst:core/systemd-presets.bst
  - gnome-build-meta.bst:gnomeos-deps/preset-all.bst
  - gnome-build-meta.bst:gnomeos-deps/ntsync.bst

  - freedesktop-sdk.bst:components/xdg-desktop-portal.bst
  - gnome-build-meta.bst:core-deps/xdg-desktop-portal-gtk.bst

  - gnome-build-meta.bst:core-deps/phodav.bst
  - gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/dnsmasq.bst
  - gnome-build-meta.bst:gnomeos-deps/disable-iscsi.bst
  - gnome-build-meta.bst:gnomeos-deps/flathub-config.bst
  - gnome-build-meta.bst:gnomeos-deps/journald-config.bst
  - gnome-build-meta.bst:gnomeos-deps/nm-connectivity-config.bst
  # Dakota puts Bluefin's Plymouth theme in place of this one.
  - gnome-build-meta.bst:gnomeos-deps/plymouth-gnome-theme.bst
  - gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/spice-vdagent.bst
  - gnome-build-meta.bst:gnomeos-deps/wpa-supplicant-config.bst
  - gnome-build-meta.bst:gnomeos-deps/sysupdate-config.bst
  - gnome-build-meta.bst:gnomeos-deps/pcrlock-config.bst
  - gnome-build-meta.bst:gnomeos-deps/udev-hide-usr.bst
  - gnome-build-meta.bst:gnomeos-deps/hidraw-udev.bst
  - gnome-build-meta.bst:gnomeos-deps/vte-config.bst
  - gnome-build-meta.bst:gnomeos-deps/ld-config.bst
  - gnome-build-meta.bst:gnomeos-deps/modprobe-config.bst
  - gnome-build-meta.bst:gnomeos-deps/debuginfod-config.bst

  - gnome-build-meta.bst:gnomeos-deps/alsa-ucm-conf.bst
  - gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/android-udev-rules.bst
  - gnome-build-meta.bst:gnomeos-deps/bindfs.bst
  - gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/fish.bst
  - gnome-build-meta.bst:gnomeos-deps/fprintd.bst
  - gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/nss-mdns.bst
  - gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/opensc.bst
  - gnome-build-meta.bst:gnomeos-deps/pam-pkcs11.bst
  - gnome-build-meta.bst:gnomeos-deps/switcheroo-control.bst
  - gnome-build-meta.bst:gnomeos-deps/uresourced.bst
  - gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/zram-generator.bst
  - gnome-build-meta.bst:gnomeos-deps/zswap-generator.bst
  - gnome-build-meta.bst:core-deps/boltd.bst

  - gnome-build-meta.bst:gnomeos-deps/ibus-anthy.bst
  - gnome-build-meta.bst:gnomeos-deps/ibus-hangul.bst
  - gnome-build-meta.bst:gnomeos-deps/ibus-libpinyin.bst
  - gnome-build-meta.bst:gnomeos-deps/ibus-typing-booster.bst

  - gnome-build-meta.bst:gnomeos-deps/NetworkManager-openconnect.bst
  - gnome-build-meta.bst:gnomeos-deps/NetworkManager-openvpn.bst
  - gnome-build-meta.bst:gnomeos-deps/NetworkManager-vpnc.bst

  - gnome-build-meta.bst:gnomeos-deps/noto-cjk.bst
  - gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/words.bst

  - gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/mokutil.bst
  - gnome-build-meta.bst:gnomeos-deps/sysext-utils.bst
  - gnome-build-meta.bst:gnomeos-deps/wsdd.bst

  - freedesktop-sdk.bst:components/pipewire-daemon.bst
  - freedesktop-sdk.bst:components/wireplumber.bst
  - gnome-build-meta.bst:gnomeos-deps/noise-suppression-for-voice.bst

  - freedesktop-sdk.bst:vm/config/sudo.bst
  - freedesktop-sdk.bst:vm/mesa-default.bst
  - freedesktop-sdk.bst:components/bash-completion.bst
  - freedesktop-sdk.bst:components/bash-config.bst
  - freedesktop-sdk.bst:components/btrfs-progs.bst
  - freedesktop-sdk.bst:components/ccid.bst
  - freedesktop-sdk.bst:components/linux-firmware.bst
  - freedesktop-sdk.bst:components/man-db.bst
  - freedesktop-sdk.bst:components/open-iscsi.bst
  - freedesktop-sdk.bst:components/openssh-systemd.bst
  - freedesktop-sdk.bst:components/rsync.bst
  - freedesktop-sdk.bst:components/sof-firmware.bst
  - freedesktop-sdk.bst:components/steam-devices.bst
  - freedesktop-sdk.bst:components/wireless-regdb-bin.bst
  - gnome-build-meta.bst:gnomeos-deps/iio-sensor-proxy.bst

  - freedesktop-sdk.bst:components/jq.bst
  - freedesktop-sdk.bst:components/less.bst
  - freedesktop-sdk.bst:components/nano.bst
  - freedesktop-sdk.bst:components/vim.bst
  - gnome-build-meta.bst:gnomeos-deps/nano-default-editor.bst

  - freedesktop-sdk.bst:components/iproute2.bst
  - freedesktop-sdk.bst:components/iputils.bst
  - freedesktop-sdk.bst:components/usbutils.bst

  - gnome-build-meta.bst:core-deps/systemd-hwdb.bst

  - freedesktop-sdk.bst:components/nftables.bst
  - gnome-build-meta.bst:gnomeos-deps/firewalld.bst

  - gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/toolbox.bst
  - gnome-build-meta.bst:gnomeos-deps/uinput.bst
  - gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/nvme-cli.bst
  - gnome-build-meta.bst:gnomeos-deps/kmscon.bst
  - gnome-build-meta.bst:gnomeos-deps/oo7-cli.bst

  # ── From Dakota's bluefin/deps.bst ──────────────────────────────────────
  - dakota.bst:bluefin/ibus-rime.bst
  - dakota.bst:bluefin/brew.bst
  - dakota.bst:bluefin/brew-tarball.bst
  - dakota.bst:bluefin/tailscale.bst
  - dakota.bst:bluefin/uupd.bst
  - dakota.bst:bluefin/chairlift.bst
  - dakota.bst:bluefin/ghostty.bst
  - dakota.bst:bluefin/fastfetch.bst
  - dakota.bst:bluefin/nerd-fonts-symbols.bst
  - dakota.bst:bluefin/gum.bst
  - dakota.bst:bluefin/tealdeer.bst
  - dakota.bst:bluefin/ydotool.bst
  - dakota.bst:bluefin/kanata.bst
  - dakota.bst:bluefin/umotd.bst
  - dakota.bst:bluefin/uwelcome.bst
  - dakota.bst:bluefin/common.bst
  - dakota.bst:bluefin/bluefin-docs.bst
  - dakota.bst:bluefin/user-avatars.bst
  - dakota.bst:bluefin/just-overrides.bst
  - dakota.bst:bluefin/boot-splash-kargs.bst
  - dakota.bst:bluefin/zswap-config.bst
  - dakota.bst:bluefin/kexec-disable.bst
  - dakota.bst:bluefin/swapfile.bst
  - dakota.bst:bluefin/firstboot-date.bst
  - dakota.bst:bluefin/firstboot-services.bst
  - dakota.bst:bluefin/bootc-install-config.bst
  - dakota.bst:bluefin/composefs-loop-udisks-ignore.bst
  - dakota.bst:bluefin/udev-groups.bst
  - dakota.bst:bluefin/wallpapers.bst
  - dakota.bst:bluefin/uutils-coreutils.bst
  - dakota.bst:bluefin/sudo-rs.bst
  - dakota.bst:bluefin/sudo-linuxbrew-path.bst
  - dakota.bst:bluefin/fprintd-system-auth.bst
  - dakota.bst:bluefin/password-auth.bst
  - dakota.bst:bluefin/fprintd-fingerprint-auth.bst
  - dakota.bst:bluefin/oo7-passwd-pam.bst
  - dakota.bst:bluefin/pam-u2f.bst
  - dakota.bst:bluefin/efibootmgr.bst
  - dakota.bst:bluefin/xdg-terminal-exec.bst
  - dakota.bst:bluefin/xdg-utils.bst
  - dakota.bst:bluefin/xdg-native-messaging-proxy.bst
  - dakota.bst:bluefin/vte.bst
  - dakota.bst:bluefin/network.bst
  - dakota.bst:bluefin/nfs-utils.bst
  - dakota.bst:bluefin/networkmanager-polkit.bst
  - dakota.bst:bluefin/usbmuxd.bst
  - dakota.bst:bluefin/ifuse.bst
  - dakota.bst:bluefin/wireplumber-pcsp.bst
  - dakota.bst:bluefin/alsa-utils.bst
  - dakota.bst:bluefin/brlaser.bst
  - dakota.bst:bluefin/powertop.bst
  - gnome-build-meta.bst:core-deps/fwupd.bst
  - gnome-build-meta.bst:core-deps/libgtop.bst
  - dakota.bst:bluefin/virtualization.bst

  - freedesktop-sdk.bst:components/buildstream2.bst
  - freedesktop-sdk.bst:components/containers-common.bst
  - freedesktop-sdk.bst:components/debuginfod.bst
  - freedesktop-sdk.bst:components/dmidecode.bst
  - freedesktop-sdk.bst:components/git-lfs.bst
  - freedesktop-sdk.bst:components/git.bst
  - freedesktop-sdk.bst:components/podman.bst
  - freedesktop-sdk.bst:components/skopeo.bst
  - freedesktop-sdk.bst:components/flatpak-builder.bst
  - freedesktop-sdk.bst:components/bpf-maybe.bst
  - gnome-build-meta.bst:gnomeos-deps/bpftop.bst
  - gnome-build-meta.bst:core/sysprof-app.bst

  - dakota.bst:bluefin/nicstat.bst
  - dakota.bst:bluefin/tiptop.bst
  - gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/numactl.bst
  - dakota.bst:bluefin/sysstat.bst
  - dakota.bst:bluefin/trace-cmd.bst

  # Dakota's own distrobox (it overrides gnome-build-meta's).
  - dakota.bst:bluefin/distrobox.bst
  - dakota.bst:bluefin/nspawn.bst
  - gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/just.bst
  - gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/wl-clipboard.bst

  - dakota.bst:bluefin/bindmounts.bst
  - dakota.bst:bluefin/migrate-var-home-passwd.bst
  - gnome-build-meta.bst:gnomeos-deps/snapd.bst
  - dakota.bst:bluefin/incus.bst
  - dakota.bst:bluefin/qemu-guest-agent.bst
  - dakota.bst:bluefin/hyperv-daemons.bst
  - dakota.bst:bluefin/nethogs.bst
  - dakota.bst:bluefin/lm-sensors.bst
  - freedesktop-sdk.bst:components/which.bst
  - dakota.bst:bluefin/ddcutil.bst

  # ── Pulled in by GNOME's desktop in Bluefin, useful for any desktop ────
  # GVfs: trash, network shares, phones (MTP, AFC) in file managers
  - gnome-build-meta.bst:core/gvfs-daemon.bst
  - gnome-build-meta.bst:core-deps/power-profiles-daemon.bst
  # Printing (bluefin/brlaser is a printer driver)
  - freedesktop-sdk.bst:components/cups-daemon.bst
  - freedesktop-sdk.bst:components/cups-filters.bst
  - gnome-build-meta.bst:core-deps/system-config-printer.bst
  # X11 programs on Wayland
  - freedesktop-sdk.bst:components/xwayland.bst
  # Screen reader
  - gnome-build-meta.bst:core/orca.bst

  # ── From Dakota's oci/layers/bluefin-stack.bst ─────────────────────────
  - dakota.bst:core/ntsync-modules-load.bst
  - gnome-build-meta.bst:gnomeos-deps/bootc.bst
  - gnome-build-meta.bst:oci/integration/bootc-config.bst
  - freedesktop-sdk.bst:vm/config/useradd-default.bst

(?):
- arch == "x86_64":
    depends:
      (>):
      - gnome-build-meta.bst:gnomeos-deps/thermald.bst
      - dakota.bst:bluefin/intel-media-driver.bst
      - dakota.bst:bluefin/open-vm-tools.bst
