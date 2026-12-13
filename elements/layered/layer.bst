# What goes on top of the base image in the layered path (docs/layered.md).
#
# List your elements here, one per line. `just layer` checks out each of
# them on its own, without its dependencies: those must already be in the
# base image. A package from freedesktop-sdk or gnome-build-meta that the
# base lacks works too, as long as its own dependencies are in the base.
kind: stack

depends:
  # Your image's name and update reference, in place of the base's. Keep
  # it: Bluefin's update tools read the image reference from os-release.
  - custom/os-release.bst
  - custom/files.bst
  # - custom/fastfetch.bst
