# projectbluefin/dakota (Bluefin), the base of this image. Everything in the
# image that is not in elements/custom/ comes from here.
#
# Keep this on a commit of Dakota whose CI build succeeded: then Dakota's
# elements have the cache keys that Dakota's CI built, and they come from
# cache.projectbluefin.io. `just update-dakota` (and the weekly
# update-dakota.yml workflow) moves it to the newest such commit.
#
# Keep config: as it is. Another option value or override gives Dakota's
# elements other cache keys, and you build them yourself (see docs/reference.md).
kind: junction

sources:
- kind: tar
  url: https://github.com/projectbluefin/dakota/archive/1a73075b28f7e76f8142006ecb53a0cafeee70e9.tar.gz
  ref: 495e55bbef554a9acfa481f25a6bc92f0184b776e520582a6975cf9021f80b2d

config:
  options:
    arch: '%{arch}'
  overrides:
    # Your os-release and image-info.json in place of Bluefin's. Only the
    # elements that stage it rebuild: the stacks and the image assembly.
    oci/os-release.bst: custom/os-release.bst
