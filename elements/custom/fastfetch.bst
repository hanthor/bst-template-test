# An example of a program built from source: fastfetch, with CMake. Add it to
# custom/deps.bst to put it in the image. To package another program, copy
# this file, change url and track, and run
#   just bst source track custom/<name>.bst
# to fill in ref.
kind: cmake

build-depends:
- freedesktop-sdk.bst:public-stacks/buildsystem-cmake.bst

depends:
- freedesktop-sdk.bst:public-stacks/runtime-minimal.bst

variables:
  cmake-local: >-
    -DBUILD_TESTS=OFF
    -DENABLE_SYSTEM_YYJSON=OFF

sources:
- kind: git_repo
  url: github:fastfetch-cli/fastfetch.git
  track: '*.*.*'
  ref: 2.72.0-0-g27b8f8bb21f19241b7b68f79af49f35ad61f4edc
