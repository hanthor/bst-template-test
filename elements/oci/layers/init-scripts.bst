# The integration commands of every element in the image; image-base.bst
# runs them once on the composed root.
kind: collect_initial_scripts

build-depends:
  - oci/layers/stack.bst

config:
  path: /initial_scripts
