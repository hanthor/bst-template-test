# Tuna Desktop, from tuna-os's GNOME image (github.com/tuna-os/ohio), as a
# junction: this image uses its shell stack and nothing else from it.
#
# That repository is a fork of Dakota, with the same freedesktop-sdk and
# gnome-build-meta junctions. The overrides below point them at this
# project's, so the image holds one copy of each library and every
# freedesktop-sdk and gnome-build-meta element still comes from the cache.
#
# To move it to a newer commit: scripts/pin-junction.sh elements/tuna-desktop.bst
kind: junction

sources:
- kind: tar
  url: https://github.com/tuna-os/ohio/archive/bc714744dc57a301ac2450df3d5edbf2100258a7.tar.gz
  ref: d0e9503dddef41b452817258dc5eb572a6ccdf1802c78a36127f980a710865e3

config:
  options:
    arch: '%{arch}'
  overrides:
    freedesktop-sdk.bst: freedesktop-sdk.bst
    gnome-build-meta.bst: gnome-build-meta.bst
    plugins/buildstream-plugins.bst: dakota.bst:plugins/buildstream-plugins.bst
    plugins/buildstream-plugins-community.bst: dakota.bst:plugins/buildstream-plugins-community.bst
