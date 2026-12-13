# The image's packages: Dakota's (Bluefin's) stack plus custom/deps.bst.
kind: stack

depends:
  - dakota.bst:oci/layers/bluefin-stack.bst
  - custom/deps.bst
