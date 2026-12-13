# Everything you add to the image. Each line is an element: one of yours in
# elements/custom/, or any element from Dakota, GNOME or freedesktop-sdk.
#
# An element that one of the public caches already has costs nothing to add.
# Run `just check-cache` to see which elements you would build.
kind: stack

depends:
  # A file that this repository ships (files/custom/). Replace it with yours.
  - custom/files.bst

  # Examples. Uncomment a line to add the package.
  # - freedesktop-sdk.bst:components/nano.bst
  # - gnome-build-meta.bst:core/gnome-calculator.bst
  # - custom/fastfetch.bst
