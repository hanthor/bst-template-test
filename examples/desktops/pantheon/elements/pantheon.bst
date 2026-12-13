# Pantheon (elementary's desktop), from tuna-os's Pantheon image
# (github.com/tuna-os/athens), as a junction: this image uses its Pantheon
# stack and nothing else from it.
#
# That repository has its own freedesktop-sdk, freedesktop-sdk-extra and
# gnome-build-meta junctions. The overrides below point them at this
# project's (Dakota's), so Pantheon builds against the same libraries as
# the rest of the image. Pantheon's window manager, Gala, needs that
# repository's own Mutter build, so expect to build Mutter and most of
# Pantheon yourself.
#
# To move it to a newer commit: scripts/pin-junction.sh elements/pantheon.bst
kind: junction

sources:
- kind: tar
  url: https://github.com/tuna-os/athens/archive/d3977a4e1d53c9128f110b3a21e70bc6a0d81e6d.tar.gz
  ref: 6ef4825d9b246411b91aa0684adafaa32693985a046954972ce26f0670fa896e

config:
  options:
    arch: '%{arch}'
  overrides:
    freedesktop-sdk.bst: freedesktop-sdk.bst
    gnome-build-meta.bst: gnome-build-meta.bst
    freedesktop-sdk-extra.bst: gnome-build-meta.bst:freedesktop-sdk-extra.bst
    plugins/buildstream-plugins.bst: dakota.bst:plugins/buildstream-plugins.bst
    plugins/buildstream-plugins-community.bst: dakota.bst:plugins/buildstream-plugins-community.bst
