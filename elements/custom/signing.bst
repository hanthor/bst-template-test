# Makes installed systems check your image's cosign signature before they
# update. Not in the image until you add it to custom/deps.bst; see
# docs/signing.md first (you need files/signing/cosign.pub and the
# COSIGN_PRIVATE_KEY secret).
#
# It installs:
#   /usr/lib/pki/containers/<image>.pub          your public key
#   /etc/containers/registries.d/<image>.yaml    read signatures from GHCR
#   /etc/containers/policy.json                  Bluefin's policy, plus a
#                                                scope that requires your key
#                                                for ghcr.io/<owner>/<image>
# Bluefin's policy.json comes from bluefin/common.bst. This element depends
# on it, so it stages after it in the image and its policy.json wins.
kind: manual

sources:
  - kind: local
    path: files/signing

build-depends:
  - dakota.bst:core/sandbox-tools.bst
  - freedesktop-sdk.bst:components/python3.bst
  - filename: dakota.bst:bluefin/common.bst
    config:
      location: /common

depends:
  - dakota.bst:bluefin/common.bst

variables:
  # scripts/setup.sh sets these.
  signed-repo: ghcr.io/hanthor/bst-template-test
  key-name: bst-template-test
  strip-binaries: ""

public:
  bst:
    overlap-whitelist:
      - /etc/containers/policy.json

config:
  install-commands:
    - |
      # The sandbox has bash and coreutils only: no grep.
      if [ ! -f cosign.pub ] || [[ "$(head -n 1 cosign.pub)" != *"BEGIN PUBLIC KEY"* ]]; then
        echo "ERROR: files/signing/cosign.pub is missing; see docs/signing.md" >&2
        exit 1
      fi
      install -Dm644 cosign.pub "%{install-root}/usr/lib/pki/containers/%{key-name}.pub"
      mkdir -p "%{install-root}%{sysconfdir}/containers/registries.d"
      cat > "%{install-root}%{sysconfdir}/containers/registries.d/%{key-name}.yaml" <<EOF
      docker:
        %{signed-repo}:
          use-sigstore-attachments: true
      EOF
    - |
      python3 - "/common%{sysconfdir}/containers/policy.json" \
          "%{install-root}%{sysconfdir}/containers/policy.json" <<'EOF'
      import json, sys
      src, dst = sys.argv[1], sys.argv[2]
      policy = json.load(open(src))
      scopes = policy.setdefault("transports", {}).setdefault("docker", {})
      scopes["%{signed-repo}"] = [{
          "type": "sigstoreSigned",
          "keyPath": "/usr/lib/pki/containers/%{key-name}.pub",
          "signedIdentity": {"type": "matchRepository"},
      }]
      with open(dst, "w") as f:
          json.dump(policy, f, indent=4)
          f.write("\n")
      EOF
