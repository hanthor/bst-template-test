#!/usr/bin/env bash
# Tests for the shell scripts in scripts/ (setup.sh, is-set-up.sh,
# update-bst-ci.sh, update-dakota.sh, pin-junction.sh, check-examples.sh).
# Each test builds a small throwaway repository, so the result does not
# depend on whether this copy of the template has been set up. gh, curl and
# git's network calls are replaced by stubs; nothing leaves the machine.
#
#   just test-scripts
#   tests/scripts.sh
set -uo pipefail

here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

pass=0
fail=0

ok() { pass=$((pass + 1)); echo "ok - $1"; }
bad() { fail=$((fail + 1)); echo "not ok - $1"; [ -z "${2:-}" ] || echo "    $2"; }

check() { # check <name> <expected> <actual>
    if [ "$2" = "$3" ]; then ok "$1"; else bad "$1" "expected [$2] got [$3]"; fi
}
contains() { # contains <name> <needle> <haystack>
    case "$3" in *"$2"*) ok "$1" ;; *) bad "$1" "[$2] not in [$3]" ;; esac
}
lacks() { # lacks <name> <needle> <haystack>
    case "$3" in *"$2"*) bad "$1" "[$2] found in [$3]" ;; *) ok "$1" ;; esac
}

# A fresh copy of the template's files that the scripts edit, with the
# template's own names (my-org/my-image).
make_repo() {
    local d
    d=$(mktemp -d "$work/repo.XXXXXX")
    mkdir -p "$d/scripts" "$d/elements/oci" "$d/elements/custom" \
        "$d/files/custom/usr/share/my-image" "$d/.github/workflows"
    cp "$here"/scripts/*.sh "$d/scripts/"
    printf 'name: my-image\n\nmin-version: 2.8\n' > "$d/project.conf"
    cat > "$d/elements/oci/image-base.bst" <<'EOF'
variables:
  image-owner: my-org
  image-repo: my-image
  image-title: My Image
  image-description: A custom bootc image
  image-vendor: my-org
  image-url: https://github.com/my-org/my-image
EOF
    cat > "$d/elements/custom/os-release.bst" <<'EOF'
environment:
  IMAGE_NAME: "my-image"
  IMAGE_VENDOR: "my-org"
  IMAGE_REF: "ostree-unverified-registry:docker://ghcr.io/my-org/my-image"
  IMAGE_PRETTY_NAME: "My Image"
  VENDOR_NAME: "my-org"
  VENDOR_URL: "https://github.com/my-org/my-image"
  HOME_URL: "https://github.com/my-org/my-image"
  DOCUMENTATION_URL: "https://github.com/my-org/my-image"
  SUPPORT_URL: "https://github.com/my-org/my-image/issues"
  BUG_SUPPORT_URL: "https://github.com/my-org/my-image/issues"
  ID: "my-image"
EOF
    cat > "$d/elements/custom/signing.bst" <<'EOF'
variables:
  signed-repo: ghcr.io/my-org/my-image
  key-name: my-image
EOF
    printf 'export image_name := env("BUILD_IMAGE_NAME", "my-image")\n' > "$d/Justfile"
    echo readme > "$d/files/custom/usr/share/my-image/README"
    echo "$d"
}

# Run a command in a repo and capture stdout+stderr in $out and the status
# in $rc.
run() { # run <dir> <cmd...>
    local dir=$1
    shift
    out=$(cd "$dir" && "$@" 2>&1)
    rc=$?
}

# ── setup.sh ─────────────────────────────────────────────────────────
echo "# setup.sh"
r=$(make_repo)
run "$r" scripts/setup.sh Acme cool-image
check "setup: explicit names exit 0" 0 "$rc"
contains "setup: reports the image" "Set up Cool Image: ghcr.io/acme/cool-image" "$out"
contains "setup: project name" "name: cool-image" "$(cat "$r/project.conf")"
base=$(cat "$r/elements/oci/image-base.bst")
contains "setup: image-owner" "image-owner: acme" "$base"
contains "setup: image-repo" "image-repo: cool-image" "$base"
contains "setup: title from the image name" "image-title: Cool Image" "$base"
contains "setup: image-vendor" "image-vendor: acme" "$base"
contains "setup: image-url" "image-url: https://github.com/acme/cool-image" "$base"
lacks "setup: no template owner left in image-base" "my-org" "$base"
osr=$(cat "$r/elements/custom/os-release.bst")
contains "setup: IMAGE_NAME" 'IMAGE_NAME: "cool-image"' "$osr"
contains "setup: IMAGE_REF" 'docker://ghcr.io/acme/cool-image"' "$osr"
contains "setup: SUPPORT_URL" 'SUPPORT_URL: "https://github.com/acme/cool-image/issues"' "$osr"
contains "setup: BUG_SUPPORT_URL" 'BUG_SUPPORT_URL: "https://github.com/acme/cool-image/issues"' "$osr"
contains "setup: HOME_URL" 'HOME_URL: "https://github.com/acme/cool-image"' "$osr"
contains "setup: ID" 'ID: "cool-image"' "$osr"
contains "setup: IMAGE_PRETTY_NAME" 'IMAGE_PRETTY_NAME: "Cool Image"' "$osr"
lacks "setup: no template names left in os-release" "my-" "$osr"
sign=$(cat "$r/elements/custom/signing.bst")
contains "setup: signed-repo" "signed-repo: ghcr.io/acme/cool-image" "$sign"
contains "setup: key-name" "key-name: cool-image" "$sign"
contains "setup: Justfile image_name" '"BUILD_IMAGE_NAME", "cool-image")' "$(cat "$r/Justfile")"
[ -f "$r/files/custom/usr/share/cool-image/README" ] \
    && ok "setup: share dir renamed" || bad "setup: share dir renamed"
[ ! -d "$r/files/custom/usr/share/my-image" ] \
    && ok "setup: old share dir gone" || bad "setup: old share dir gone"

r=$(make_repo)
run "$r" scripts/setup.sh MixedCase Mixed-Image "Custom Title"
check "setup: title argument exit 0" 0 "$rc"
contains "setup: names lowercased" "ghcr.io/mixedcase/mixed-image" "${out//MixedCase/mixedcase}"
contains "setup: owner lowercased" "image-owner: mixedcase" "$(cat "$r/elements/oci/image-base.bst")"
contains "setup: third argument is the title" "image-title: Custom Title" "$(cat "$r/elements/oci/image-base.bst")"

r=$(make_repo)
run "$r" scripts/setup.sh acme my.cool_image
contains "setup: separators in the name become spaces in the title" "image-title: My Cool Image" "$(cat "$r/elements/oci/image-base.bst")"

# A title with sed's special characters (& and |) is written literally.
r=$(make_repo)
run "$r" scripts/setup.sh acme amp-image "Tom & Jerry | Co"
check "setup: title with & and | exit 0" 0 "$rc"
base=$(cat "$r/elements/oci/image-base.bst")
contains "setup: & in the title is literal (image-base)" "image-title: Tom & Jerry | Co" "$base"
osr=$(cat "$r/elements/custom/os-release.bst")
contains "setup: & in the title is literal (IMAGE_PRETTY_NAME)" 'IMAGE_PRETTY_NAME: "Tom & Jerry | Co"' "$osr"
lacks "setup: no sed match text left in image-base" "image-title: Tom   image-title" "$base"

# Names from the git remote, https and ssh forms, with and without .git.
for remote in "https://github.com/Remote-Owner/remote-image.git" \
    "git@github.com:Remote-Owner/remote-image" \
    "https://github.com/Remote-Owner/remote-image"; do
    r=$(make_repo)
    git -C "$r" init -q
    git -C "$r" remote add origin "$remote"
    run "$r" scripts/setup.sh
    check "setup: names from remote $remote" 0 "$rc"
    contains "setup: remote owner and image ($remote)" "ghcr.io/remote-owner/remote-image" "$out"
done

# Failure modes: no remote, template's own image name, bad characters.
r=$(make_repo)
git -C "$r" init -q
run "$r" scripts/setup.sh
check "setup: no remote and no arguments exits 2" 2 "$rc"
contains "setup: no remote prints usage" "usage: scripts/setup.sh" "$out"
check "setup: failed run leaves project.conf alone" "name: my-image" "$(sed -n 1p "$r/project.conf")"

r=$(make_repo)
run "$r" scripts/setup.sh acme bst-image-template
check "setup: refuses the template's own name" 2 "$rc"

r=$(make_repo)
run "$r" scripts/setup.sh acme 'bad name'
check "setup: refuses a name with a space" 2 "$rc"
r=$(make_repo)
run "$r" scripts/setup.sh '-acme' image
check "setup: refuses an owner that starts with a dash" 2 "$rc"

# git mv is used when the share directory is tracked.
r=$(make_repo)
git -C "$r" init -q
git -C "$r" add files
git -C "$r" -c user.name=t -c user.email=t@example.com commit -q -m fixture
run "$r" scripts/setup.sh acme tracked-image
git -C "$r" status --porcelain | grep -q '^R' \
    && ok "setup: tracked share dir is moved with git mv" \
    || bad "setup: tracked share dir is moved with git mv" "$(git -C "$r" status --porcelain)"

# A second run in an already set up copy does not fail and keeps the names.
r=$(make_repo)
scripts_out=$(cd "$r" && scripts/setup.sh acme first-image 2>&1 && scripts/setup.sh acme first-image 2>&1)
check "setup: second run exits 0" 0 "$?"
contains "setup: second run keeps the share dir" "first-image" "$(ls "$r/files/custom/usr/share")"

# ── is-set-up.sh ─────────────────────────────────────────────────────
echo "# is-set-up.sh"
r=$(make_repo)
out=$(cd "$r" && env -u GITHUB_REPOSITORY scripts/is-set-up.sh)
check "is-set-up: fresh copy is not set up" false "$out"
out=$(cd "$r" && GITHUB_REPOSITORY=acme/thing scripts/is-set-up.sh)
check "is-set-up: other repository with template names is not set up" false "$out"
out=$(cd "$r" && GITHUB_REPOSITORY=tuna-os/bst-image-template scripts/is-set-up.sh)
check "is-set-up: the template repository counts as ready" true "$out"
out=$(cd "$r" && GITHUB_REPOSITORY=TUNA-OS/BST-Image-Template scripts/is-set-up.sh)
check "is-set-up: template name match ignores case" true "$out"
out=$(cd "$r" && GITHUB_REPOSITORY=my-org/my-image scripts/is-set-up.sh)
check "is-set-up: my-org/my-image counts as ready" true "$out"
(cd "$r" && scripts/setup.sh acme thing >/dev/null 2>&1)
out=$(cd "$r" && env -u GITHUB_REPOSITORY scripts/is-set-up.sh)
check "is-set-up: true once setup.sh has run" true "$out"

# ── stubs for gh, curl and git ───────────────────────────────────────
stubs="$work/stubs"
mkdir -p "$stubs"
cat > "$stubs/gh" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${STUB_LOG:?}"
printf '%s' "${STUB_GH_OUT-}"
EOF
cat > "$stubs/curl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "${STUB_LOG:?}"
printf 'tarball-bytes'
EOF
cat > "$stubs/git" <<'EOF'
#!/usr/bin/env bash
# Only ls-remote is stubbed; anything else is not expected from the scripts under test.
if [ "$1" = ls-remote ]; then
    printf '%s\n' "$*" >> "${STUB_LOG:?}"
    [ -z "${STUB_SHA-}" ] || printf '%s\tHEAD\n' "$STUB_SHA"
    exit 0
fi
exec /usr/bin/git "$@"
EOF
chmod +x "$stubs"/*
tarball_sha=$(printf 'tarball-bytes' | sha256sum | cut -d' ' -f1)
old=$(printf 'a%.0s' {1..40})
new=$(printf 'b%.0s' {1..40})

# ── update-bst-ci.sh ─────────────────────────────────────────────────
echo "# update-bst-ci.sh"
make_ci_repo() {
    local d
    d=$(make_repo)
    printf 'bst_ci_commit := "%s"\n' "$old" > "$d/Justfile"
    printf 'jobs:\n  a:\n    uses: tuna-os/bst-ci/.github/workflows/x.yml@%s  # main\n' "$old" > "$d/.github/workflows/a.yml"
    printf 'jobs:\n  b:\n    uses: someone/else/.github/workflows/x.yml@%s\n' "$old" > "$d/.github/workflows/b.yml"
    echo "$d"
}
r=$(make_ci_repo)
log="$work/ci.log"
: > "$log"
out=$(cd "$r" && PATH="$stubs:$PATH" STUB_LOG="$log" STUB_GH_OUT="$new" scripts/update-bst-ci.sh 2>&1); rc=$?
check "update-bst-ci: exit 0" 0 "$rc"
contains "update-bst-ci: prints short old -> new" "${old:0:12} -> ${new:0:12}" "$out"
contains "update-bst-ci: Justfile moved" "$new" "$(cat "$r/Justfile")"
contains "update-bst-ci: workflow moved" "@$new" "$(cat "$r/.github/workflows/a.yml")"
lacks "update-bst-ci: old pin gone from the Justfile" "$old" "$(cat "$r/Justfile")"
contains "update-bst-ci: asks the default upstream and branch" "repos/tuna-os/bst-ci/commits/main" "$(cat "$log")"

: > "$log"
out=$(cd "$r" && PATH="$stubs:$PATH" STUB_LOG="$log" STUB_GH_OUT="$new" scripts/update-bst-ci.sh 2>&1); rc=$?
check "update-bst-ci: already current exits 0" 0 "$rc"
contains "update-bst-ci: already current says so" "already at tuna-os/bst-ci@$new" "$out"

r=$(make_ci_repo)
: > "$log"
out=$(cd "$r" && PATH="$stubs:$PATH" STUB_LOG="$log" STUB_GH_OUT="$new" BST_CI_REPO=me/fork BST_CI_BRANCH=dev scripts/update-bst-ci.sh 2>&1)
contains "update-bst-ci: BST_CI_REPO and BST_CI_BRANCH are honoured" "repos/me/fork/commits/dev" "$(cat "$log")"

r=$(make_ci_repo)
out=$(cd "$r" && PATH="$stubs:$PATH" STUB_LOG="$log" STUB_GH_OUT="not-a-sha" scripts/update-bst-ci.sh 2>&1); rc=$?
check "update-bst-ci: unresolvable upstream exits 1" 1 "$rc"
contains "update-bst-ci: unresolvable upstream message" "could not resolve" "$out"
contains "update-bst-ci: unresolvable upstream changes nothing" "$old" "$(cat "$r/Justfile")"

r=$(make_ci_repo)
echo '# nothing here' > "$r/Justfile"
out=$(cd "$r" && PATH="$stubs:$PATH" STUB_LOG="$log" STUB_GH_OUT="$new" scripts/update-bst-ci.sh 2>&1); rc=$?
check "update-bst-ci: no bst_ci_commit exits 1" 1 "$rc"
contains "update-bst-ci: no bst_ci_commit message" "no bst_ci_commit in the Justfile" "$out"

# ── update-dakota.sh ─────────────────────────────────────────────────
echo "# update-dakota.sh"
make_dakota_repo() {
    local d
    d=$(make_repo)
    cat > "$d/elements/dakota.bst" <<EOF
kind: junction

sources:
- kind: tar
  url: https://github.com/projectbluefin/dakota/archive/${old}.tar.gz
  ref: 0000
EOF
    echo "$d"
}
r=$(make_dakota_repo)
: > "$log"
out=$(cd "$r" && PATH="$stubs:$PATH" STUB_LOG="$log" STUB_GH_OUT="$new" scripts/update-dakota.sh 2>&1); rc=$?
check "update-dakota: exit 0" 0 "$rc"
contains "update-dakota: prints old -> new" "$old -> $new" "$out"
dk=$(cat "$r/elements/dakota.bst")
contains "update-dakota: url moved" "url: https://github.com/projectbluefin/dakota/archive/${new}.tar.gz" "$dk"
contains "update-dakota: ref is the tarball's sha256" "ref: $tarball_sha" "$dk"
contains "update-dakota: kind line untouched" "kind: junction" "$dk"
contains "update-dakota: asks for build.yml push runs on testing" "build.yml/runs?branch=testing&event=push&status=success" "$(cat "$log")"

out=$(cd "$r" && PATH="$stubs:$PATH" STUB_LOG="$log" STUB_GH_OUT="$new" scripts/update-dakota.sh 2>&1); rc=$?
check "update-dakota: already current exits 0" 0 "$rc"
contains "update-dakota: already current says so" "already at projectbluefin/dakota@$new" "$out"

r=$(make_dakota_repo)
: > "$log"
out=$(cd "$r" && PATH="$stubs:$PATH" STUB_LOG="$log" STUB_GH_OUT="$new" DAKOTA_REPO=me/dakota DAKOTA_BRANCH=next scripts/update-dakota.sh 2>&1)
contains "update-dakota: DAKOTA_REPO and DAKOTA_BRANCH are honoured" "repos/me/dakota/actions/workflows/build.yml/runs?branch=next" "$(cat "$log")"
contains "update-dakota: url uses DAKOTA_REPO" "github.com/me/dakota/archive/${new}.tar.gz" "$(cat "$r/elements/dakota.bst")"

r=$(make_dakota_repo)
out=$(cd "$r" && PATH="$stubs:$PATH" STUB_LOG="$log" STUB_GH_OUT="" scripts/update-dakota.sh 2>&1); rc=$?
check "update-dakota: no green run exits 1" 1 "$rc"
contains "update-dakota: no green run message" "no successful build.yml push run" "$out"
contains "update-dakota: no green run changes nothing" "$old" "$(cat "$r/elements/dakota.bst")"

# ── pin-junction.sh ──────────────────────────────────────────────────
echo "# pin-junction.sh"
make_junction() { # make_junction <dir> <name> <url> [ref]
    {
        echo "kind: junction"
        echo "sources:"
        echo "- kind: tar"
        echo "  url: $3"
        [ -z "${4-}" ] || echo "  ref: $4"
    } > "$1/elements/$2"
}
r=$(make_repo)
out=$(cd "$r" && scripts/pin-junction.sh elements/dakota.bst 2>&1); rc=$?
check "pin-junction: dakota.bst is refused with exit 2" 2 "$rc"
contains "pin-junction: dakota.bst points at update-dakota" "just update-dakota" "$out"

out=$(cd "$r" && scripts/pin-junction.sh 2>&1); rc=$?
check "pin-junction: no argument fails" 1 "$rc"
contains "pin-junction: no argument prints usage" "usage: scripts/pin-junction.sh" "$out"

make_junction "$r" other.bst "https://example.com/some.tar.gz"
out=$(cd "$r" && scripts/pin-junction.sh elements/other.bst 2>&1); rc=$?
check "pin-junction: non-GitHub url exits 1" 1 "$rc"
contains "pin-junction: non-GitHub url message" "not a github.com/<owner>/<repo>/archive/ tarball" "$out"

make_junction "$r" xfce.bst "https://github.com/acme/desktop/archive/main.tar.gz"
: > "$log"
out=$(cd "$r" && PATH="$stubs:$PATH" STUB_LOG="$log" STUB_SHA="$new" scripts/pin-junction.sh elements/xfce.bst 2>&1); rc=$?
check "pin-junction: branch url without ref exits 0" 0 "$rc"
x=$(cat "$r/elements/xfce.bst")
contains "pin-junction: url pinned to the commit" "url: https://github.com/acme/desktop/archive/${new}.tar.gz" "$x"
contains "pin-junction: ref line added with the digest" "  ref: $tarball_sha" "$x"
contains "pin-junction: prints repo and short sha" "acme/desktop@${new:0:12} (default branch)" "$out"
contains "pin-junction: default branch asks for HEAD" "ls-remote https://github.com/acme/desktop.git HEAD" "$(cat "$log")"

make_junction "$r" kde.bst "https://github.com/acme/desktop/archive/${old}.tar.gz" "stale"
: > "$log"
out=$(cd "$r" && PATH="$stubs:$PATH" STUB_LOG="$log" STUB_SHA="$new" scripts/pin-junction.sh elements/kde.bst testing 2>&1); rc=$?
check "pin-junction: re-pin exits 0" 0 "$rc"
x=$(cat "$r/elements/kde.bst")
contains "pin-junction: re-pin moves the url" "archive/${new}.tar.gz" "$x"
contains "pin-junction: re-pin replaces the old ref" "ref: $tarball_sha" "$x"
lacks "pin-junction: re-pin drops the stale ref" "stale" "$x"
check "pin-junction: re-pin keeps a single ref line" 1 "$(grep -c '^ *ref:' "$r/elements/kde.bst")"
contains "pin-junction: named branch is looked up as refs/heads/<branch>" "refs/heads/testing" "$(cat "$log")"
contains "pin-junction: names the branch in its output" "(testing)" "$out"

make_junction "$r" gone.bst "https://github.com/acme/desktop/archive/main.tar.gz"
out=$(cd "$r" && PATH="$stubs:$PATH" STUB_LOG="$log" STUB_SHA="" scripts/pin-junction.sh elements/gone.bst nobranch 2>&1); rc=$?
check "pin-junction: unknown branch exits 1" 1 "$rc"
contains "pin-junction: unknown branch message" "no branch 'nobranch' in acme/desktop" "$out"
contains "pin-junction: unknown branch leaves the file alone" "archive/main.tar.gz" "$(cat "$r/elements/gone.bst")"

# ── check-examples.sh ────────────────────────────────────────────────
echo "# check-examples.sh"
r=$(make_repo)
mkdir -p "$r/examples/desktops/xfce"
out=$(cd "$r" && scripts/check-examples.sh nope 2>&1); rc=$?
check "check-examples: unknown example exits 2" 2 "$rc"
contains "check-examples: unknown example message" "no example 'nope'" "$out"

# `just bst show` is replaced by a stub that records the arguments and what
# the temporary project looks like, and fails for any target named in
# STUB_JUST_FAIL.
jstubs="$work/just-stubs"
mkdir -p "$jstubs"
cat > "$jstubs/just" <<'EOF'
#!/usr/bin/env bash
{
    echo "args: $*"
    echo "conf: $(tr '\n' '|' < project.conf)"
    echo "files: $(find . -type f | sort | tr '\n' ' ')"
} >> "${STUB_LOG:?}"
for a in "$@"; do
    [ -z "${STUB_JUST_FAIL-}" ] || [ "$a" != "$STUB_JUST_FAIL" ] || exit 1
done
exit 0
EOF
chmod +x "$jstubs/just"

# A git repository with four examples: a plain one, one layered on xfce,
# one with an unpinned junction (needs the project.conf addition), and one
# whose elements are fine but whose junction is pinned.
make_examples_repo() {
    local d ex
    d=$(make_repo)
    ex="$d/examples/desktops"
    mkdir -p "$ex/xfce/elements/custom" "$ex/explicit-base/elements/custom" \
        "$ex/explicit-base/elements/oci/layers" "$ex/tuna-desktop/elements/custom" \
        "$ex/kde/elements/custom"
    printf 'kind: stack\n' > "$ex/xfce/elements/xfce.bst"
    printf 'kind: stack\n' > "$ex/xfce/elements/custom/desktop.bst"
    printf 'kind: stack\n' > "$ex/explicit-base/elements/custom/base.bst"
    printf 'kind: stack\n' > "$ex/explicit-base/elements/oci/layers/stack.bst"
    printf 'kind: junction\nsources:\n- kind: tar\n  url: https://github.com/acme/tuna/archive/main.tar.gz\n' \
        > "$ex/tuna-desktop/elements/tuna-desktop.bst"
    printf 'kind: stack\n' > "$ex/tuna-desktop/elements/custom/tuna-shell.bst"
    printf 'kind: junction\nsources:\n- kind: tar\n  url: https://github.com/acme/kde/archive/%s.tar.gz\n' "$old" \
        > "$ex/kde/elements/kde.bst"
    printf 'kind: stack\n' > "$ex/kde/elements/custom/desktop.bst"
    git -C "$d" init -q
    git -C "$d" add -A
    echo "$d"
}

r=$(make_examples_repo)
tmpdir="$work/tmp-examples"
mkdir -p "$tmpdir"
check_examples() { # check_examples <repo> <args...>; the just stub's log goes to $log
    local dir=$1
    shift
    : > "$log"
    out=$(cd "$dir" && PATH="$jstubs:$PATH" TMPDIR="$tmpdir" STUB_LOG="$log" \
        STUB_JUST_FAIL="${FAIL-}" scripts/check-examples.sh "$@" 2>&1)
    rc=$?
}

check_examples "$r" xfce
check "check-examples: a loading example exits 0" 0 "$rc"
contains "check-examples: reports the example OK" "check-examples: xfce: OK" "$out"
contains "check-examples: shows every element the example adds, sorted" \
    "args: bst show --deps all --format %{name} custom/desktop.bst xfce.bst" "$(cat "$log")"
contains "check-examples: example files are copied over the template" \
    "./elements/xfce.bst" "$(grep '^files:' "$log")"
lacks "check-examples: a plain example leaves project.conf alone" "junctions" "$(grep '^conf:' "$log")"
check "check-examples: the temporary copy is removed" 0 "$(find "$tmpdir" -mindepth 1 | wc -l)"

check_examples "$r" explicit-base
check "check-examples: layered example exits 0" 0 "$rc"
contains "check-examples: layered example has its base's files" "./elements/xfce.bst" "$(grep '^files:' "$log")"
contains "check-examples: layered example has its own files" "./elements/custom/base.bst" "$(grep '^files:' "$log")"
contains "check-examples: layered example shows only its own elements" \
    "custom/base.bst oci/layers/stack.bst" "$(grep '^args:' "$log")"
lacks "check-examples: layered example does not show its base's elements" "xfce.bst" "$(grep '^args:' "$log")"

check_examples "$r" tuna-desktop
check "check-examples: junction example exits 0" 0 "$rc"
contains "check-examples: tuna-desktop marks its junction internal" \
    "junctions:|  internal:|  - tuna-desktop.bst|" "$(grep '^conf:' "$log")"
contains "check-examples: an unpinned junction is reported" \
    "check-examples: tuna-desktop: elements/tuna-desktop.bst is not pinned" "$out"
lacks "check-examples: junctions are not passed to bst show" "tuna-desktop.bst" "$(grep '^args:' "$log")"
contains "check-examples: non-junction elements are still shown" "custom/tuna-shell.bst" "$(grep '^args:' "$log")"
lacks "check-examples: the conf addition stays out of the source checkout" "junctions" "$(cat "$r/project.conf")"

check_examples "$r" kde
check "check-examples: a pinned junction exits 0" 0 "$rc"
lacks "check-examples: a pinned junction is not reported" "is not pinned" "$out"
lacks "check-examples: an example without conf additions adds nothing" "junctions" "$(grep '^conf:' "$log")"

FAIL=custom/desktop.bst check_examples "$r" xfce kde explicit-base
check "check-examples: a failing example exits 1" 1 "$rc"
contains "check-examples: names the failing example" "check-examples: xfce: FAILED" "$out"
contains "check-examples: lists the failed examples" "check-examples: failed: xfce kde" "$out"
contains "check-examples: keeps going after a failure" "check-examples: explicit-base: OK" "$out"
check "check-examples: failed runs still remove the temporary copy" 0 "$(find "$tmpdir" -mindepth 1 | wc -l)"

check_examples "$r"
check "check-examples: no arguments runs every example, exit 0" 0 "$rc"
for ex in explicit-base kde tuna-desktop xfce; do
    contains "check-examples: no arguments includes $ex" "check-examples: ${ex}: OK" "$out"
done
check "check-examples: no arguments runs bst once per example" 4 "$(grep -c '^args:' "$log")"

echo
echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
