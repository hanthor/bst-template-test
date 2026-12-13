# Chunkah ownership for oci/layers/image.bst: which element owns each file.
# `just chunkify` uses it to split the image into one layer per component,
# so an update downloads only the components that changed.
kind: chunkah-ownership

build-depends:
  - oci/layers/image.bst
  - oci/layers/stack.bst
  - dakota.bst:oci/layers/brew-toolchain.bst
  - dakota.bst:oci/chunkah/brew-toolchain.bst

config:
  layer-dependency: oci/layers/image.bst
  provenance-dependencies:
    - oci/layers/stack.bst
    - oci/layers/brew-toolchain.bst
  metadata-dependencies:
    - oci/chunkah/brew-toolchain.bst
  inherit-from-components:
    - oci/layers/brew-toolchain.bst
