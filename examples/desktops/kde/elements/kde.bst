# KDE Plasma, from tuna-os's KDE image (github.com/tuna-os/tromso), as a
# junction. Its freedesktop-sdk junction
# and plugin junctions are replaced with this project's (Dakota's).
#
# That repository keeps its own copies of some gnome-build-meta elements (GLib,
# NetworkManager, ...). The overrides below point them at the ones Dakota
# ships, so the image has one copy of each and they come from the cache.
kind: junction

sources:
- kind: tar
  url: https://github.com/tuna-os/tromso/archive/b5f00e90a22d820214e7e1be2eb5ea553f44f8d1.tar.gz
  ref: a7a98a3edbb15a1e19b3d61b62ff1faa73999ad1abb6ef6b303cee04c757e83d

config:
  options:
    arch: '%{arch}'
  overrides:
    freedesktop-sdk.bst: freedesktop-sdk.bst
    plugins/buildstream-plugins.bst: dakota.bst:plugins/buildstream-plugins.bst
    plugins/buildstream-plugins-community.bst: dakota.bst:plugins/buildstream-plugins-community.bst

    sdk/glib.bst: gnome-build-meta.bst:sdk/glib.bst
    sdk/gobject-introspection.bst: gnome-build-meta.bst:sdk/gobject-introspection.bst
    sdk/pygobject.bst: gnome-build-meta.bst:sdk/pygobject.bst
    sdk/libsecret.bst: gnome-build-meta.bst:sdk/libsecret.bst
    sdk/vala.bst: gnome-build-meta.bst:sdk/vala.bst
    sdk/gi-docgen.bst: gnome-build-meta.bst:sdk/gi-docgen.bst
    sdk/gtk-doc.bst: gnome-build-meta.bst:sdk/gtk-doc.bst
    sdk/sysprof-minimal.bst: gnome-build-meta.bst:sdk/sysprof-minimal.bst
    core-deps/NetworkManager.bst: gnome-build-meta.bst:core-deps/NetworkManager.bst
    core-deps/mobile-broadband-provider-info.bst: gnome-build-meta.bst:core-deps/mobile-broadband-provider-info.bst
    core-deps/hwdata.bst: gnome-build-meta.bst:core-deps/hwdata.bst
    core-deps/libdisplay-info.bst: gnome-build-meta.bst:core-deps/libdisplay-info.bst
    core-deps/xorg-lib-xmu.bst: gnome-build-meta.bst:core-deps/xorg-lib-xmu.bst
    core-deps/xauth.bst: gnome-build-meta.bst:core-deps/xauth.bst
    core-deps/xvfb.bst: gnome-build-meta.bst:core-deps/xvfb.bst
    core-deps/libmbim.bst: freedesktop-sdk.bst:components/libmbim.bst
    core-deps/libqmi.bst: freedesktop-sdk.bst:components/libqmi.bst
    core-deps/libqrtr-glib.bst: freedesktop-sdk.bst:components/libqrtr-glib.bst
    core-deps/ModemManager.bst: freedesktop-sdk.bst:components/modemmanager.bst
    core-deps/libpcap.bst: gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/libpcap.bst
    core-deps/ppp.bst: gnome-build-meta.bst:freedesktop-sdk-extra.bst:components/ppp.bst
