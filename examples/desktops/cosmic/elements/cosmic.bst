# RazorfinOS-org/cosmic-build-meta (COSMIC), as a junction. Its freedesktop-sdk
# junction and plugin junctions are replaced with this project's (Dakota's).
kind: junction

sources:
- kind: tar
  url: https://github.com/RazorfinOS-org/cosmic-build-meta/archive/32e39cd4d9f86322cf42d586d03ede0d0e75b90f.tar.gz
  ref: f1e29e8557a775afd3d17d728bf1bda1aa87ecb5b70711c1ff03fb3394cdb9ef

config:
  options:
    arch: '%{arch}'
  overrides:
    freedesktop-sdk.bst: freedesktop-sdk.bst
    plugins/buildstream-plugins.bst: dakota.bst:plugins/buildstream-plugins.bst
    plugins/buildstream-plugins-community.bst: dakota.bst:plugins/buildstream-plugins-community.bst
