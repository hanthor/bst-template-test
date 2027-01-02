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
  url: https://github.com/projectbluefin/dakota/archive/cfaf29618d3bb7e656b07366e267f9f9dbccc42e.tar.gz
  ref: ab33dd1bf3b038c359e0351d87e9f5f5844c4dd59a047f84c53c13fc59de2140

config:
  options:
    arch: '%{arch}'
  overrides:
    # Your os-release and image-info.json in place of Bluefin's. Only the
    # elements that stage it rebuild: the stacks and the image assembly.
    oci/os-release.bst: custom/os-release.bst
