# Takes the place of gnome-build-meta's core/meta-gnome-core-shell.bst (see
# the overrides in elements/dakota.bst): Bluefin without GNOME Shell, Mutter,
# GDM, gnome-session, Settings, Initial Setup and Tour.
#
# It keeps the parts of that stack that any desktop can use, and adds back
# what Bluefin got only through GNOME Shell and Settings. All of these are
# in Dakota's cache.
kind: stack
depends:
# From core/meta-gnome-core-shell.bst
- gnome-build-meta.bst:core/gvfs-daemon.bst
- gnome-build-meta.bst:core/orca.bst
- gnome-build-meta.bst:sdk/adwaita-icon-theme.bst
- gnome-build-meta.bst:sdk/glib-networking.bst
- gnome-build-meta.bst:sdk/gsettings-desktop-schemas.bst

# Pulled in by GNOME Shell and Settings, useful for any desktop
- gnome-build-meta.bst:core-deps/power-profiles-daemon.bst
- freedesktop-sdk.bst:components/xwayland.bst
- freedesktop-sdk.bst:components/cups-daemon.bst
- freedesktop-sdk.bst:components/cups-filters.bst
- gnome-build-meta.bst:core-deps/system-config-printer.bst
