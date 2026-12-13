# The image's packages: the Bluefin base without GNOME (custom/base.bst),
# a desktop (custom/desktop.bst) and custom/deps.bst. It takes the place of
# Dakota's oci/layers/bluefin-stack.bst, so it repeats that stack's
# os-release and its integration commands (the bootc file system layout).
# Compare them again when you move dakota.bst.
kind: stack

depends:
  - custom/base.bst
  - custom/os-release.bst
  - custom/desktop.bst
  - custom/deps.bst

public:
  bst:
    integration-commands:
      # From Dakota's oci/layers/bluefin-stack.bst (gaming == false).
      - rm -fv %{bindir}/gamemoderun %{libdir}/libgamemode.so* %{libdir}/libgamemodeauto.so*
      - rm -rfv %{datadir}/licenses/freedesktop-sdk/gamemode
      - printf '# zram disabled; Dakota swaps via zswap + /var/swap/swapfile\n' > /usr/lib/systemd/zram-generator.conf
      - rm -rf /usr/lib/systemd/system-generators/zswap-generator /usr/lib/zswap-generator /usr/lib/sysctl.d/50-zswap.conf

      - rm -rfv /boot /run
      - mkdir /boot
      - mkdir /run
      - mkdir /sysroot
      - mkdir /sysroot/ostree

      - rm -rfv /home /root /opt /mnt /srv /var /ostree /usr/local
      - mkdir /home /root /snap
      - mkdir -p /var/home /var/roothome /var/opt /var/mnt /var/srv /var/tmp
      - ln -sT sysroot/ostree /ostree
      - ln -sT var/opt /opt
      - ln -sT var/mnt /mnt
      - ln -sT var/srv /srv
      - ln -sT ../var/usrlocal /usr/local

      - touch /etc/machine-id
