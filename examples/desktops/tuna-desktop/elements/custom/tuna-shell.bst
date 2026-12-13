# Takes the place of gnome-build-meta's core/meta-gnome-core-shell.bst (see
# the override in elements/dakota.bst, docs/desktops.md): Tuna Desktop's
# shell stack instead of GNOME's. GDM, gnome-session, Settings and the rest
# of Bluefin stay as they are.
kind: stack

depends:
  - tuna-desktop.bst:tuna/meta-gnome-core-shell.bst
