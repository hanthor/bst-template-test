# The image's root filesystem, as Dakota's oci/layers/bluefin.bst builds it.
kind: compose

build-depends:
  - oci/layers/stack.bst
  - dakota.bst:oci/layers/brew-toolchain.bst

config:
  exclude:
    - devel
    - debug
    - static-blocklist
