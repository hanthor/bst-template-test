# The desktop: XFCE on Wayland (the xfwl4 compositor) from tuna-os's XFCE image,
# with GDM as the login screen.
#
# GDM draws its login screen with GNOME Shell, so the login screen keeps
# GNOME Shell, gnome-session and the settings daemon. They come from
# Dakota's cache and cost nothing to build. The integration commands below
# take the GNOME session out of the session menu and make XFCE the default.
# To drop GNOME Shell completely, use greetd instead of GDM (see
# docs/desktops.md).
kind: stack

depends:
  - xfce.bst:xfce-linux/xfce-linux-cluster.bst

  # The login screen
  - gnome-build-meta.bst:core/gdm.bst
  - gnome-build-meta.bst:core/gnome-shell.bst
  - gnome-build-meta.bst:core/gnome-session.bst
  - gnome-build-meta.bst:core/gnome-settings-daemon.bst

public:
  bst:
    integration-commands:
      # XFCE only: no GNOME session in GDM's menu
      - rm -f /usr/share/wayland-sessions/gnome*.desktop /usr/share/xsessions/gnome*.desktop
      - test -f /usr/share/wayland-sessions/xfwl4.desktop
      - mkdir -p /etc/gdm
      - printf '[daemon]\nDefaultSession=xfwl4.desktop\n' > /etc/gdm/custom.conf
