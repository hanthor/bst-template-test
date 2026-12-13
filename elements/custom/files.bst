# Installs files/custom/ into the image as-is: configuration, scripts,
# dconf defaults, systemd units. The tree under files/custom/ is the tree
# under / in the image, so files/custom/usr/share/foo ends up at
# /usr/share/foo.
kind: import

sources:
  - kind: local
    path: files/custom
