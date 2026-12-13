# XFCE on Wayland (the xfwl4 compositor), from tuna-os's XFCE image
# (github.com/tuna-os/brussels), as a junction: this image uses its XFCE
# elements and nothing else from it.
#
# That repository has its own freedesktop-sdk and gnome-build-meta
# junctions. The overrides below replace them with this project's (Dakota's), so XFCE
# builds against the same libraries as the rest of the image and the
# image holds one copy of each. Its XFCE elements then get new cache
# keys: you build XFCE (about 40 elements) yourself, but every
# freedesktop-sdk and gnome-build-meta element still comes from the cache.
#
# To move it: change the commit in url, and put the new tarball's sha256 in
# ref (`just bst source track xfce.bst` does both from track).
kind: junction

sources:
- kind: tar
  url: https://github.com/tuna-os/brussels/archive/b5d0bc1fccbdcf3ac2c11021de1f1fe3beaf2aa0.tar.gz
  ref: 1cf73782dc90ab7a3a423c7fcd5edccc26fadc3315052853f67bfb3347b36b1a

config:
  options:
    arch: '%{arch}'
  overrides:
    freedesktop-sdk.bst: freedesktop-sdk.bst
    gnome-build-meta.bst: gnome-build-meta.bst
    plugins/buildstream-plugins.bst: dakota.bst:plugins/buildstream-plugins.bst
    plugins/buildstream-plugins-community.bst: dakota.bst:plugins/buildstream-plugins-community.bst
