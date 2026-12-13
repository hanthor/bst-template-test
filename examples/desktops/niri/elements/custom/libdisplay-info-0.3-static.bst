# libdisplay-info 0.3 as a static library, for niri only.
#
# niri 26.04 locks the libdisplay-info-sys 0.3.0 crate, which asks
# pkg-config for libdisplay-info >= 0.1.0, < 0.4.0. freedesktop-sdk and
# gnome-build-meta both ship 0.4.0. So niri links this copy statically. It
# installs to its own prefix and is a build dependency of niri only, so it
# never reaches the image. The same fix as tuna-os's XFCE image uses in its
# xfce-linux/libdisplay-info-0.3-static.bst (for xfwl4).
#
# Drop this element when niri moves to libdisplay-info 0.4.
kind: meson

build-depends:
- freedesktop-sdk.bst:public-stacks/buildsystem-meson.bst
- freedesktop-sdk.bst:components/hwdata.bst

variables:
  prefix: /usr/lib/niri/libdisplay-info-0.3
  lib: lib
  meson-local: -Ddefault_library=static

sources:
- kind: git_repo
  url: freedesktop:emersion/libdisplay-info.git
  track: 0.3.*
  ref: 0.3.0-0-g47a5590e9c4eb35d67651b8c05a55f1a48259329
