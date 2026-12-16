#!/usr/bin/env bash
# Ships a release, Update Monday style: builds Opaline for each architecture,
# pushes the system to ghcr.io (where the installer downloads it from and where
# installed computers get their updates), and puts the live USB ISOs on a
# GitHub release.
#
#   build/release.sh                             version is today's date
#   OPALINE_VERSION=2026.12.07 build/release.sh  name it after the Monday it ships
#   ARCHES=x86_64 build/release.sh               just one architecture
#   REUSE_ISOS=1 build/release.sh                finish a run that stopped late
#                                                (say at the private-package step)
#                                                without rebuilding the ISOs
#
# Needs gh logged in with permission to push images:
#   gh auth login --scopes write:packages
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VM="$ROOT/build/vm.sh"
# the Rosetta builder runs x86_64 at close to native speed, and both
# architectures have to end up in one builder to be pushed together
export BUILDER="${BUILDER:-rosetta}"
ARCHES="${ARCHES:-x86_64 aarch64}"
version="${OPALINE_VERSION:-$(date +%Y.%m.%d)}"
# GitHub won't take a release file of 2 GiB or more
max_bytes=$((2 * 1024 * 1024 * 1024 - 1))

die() { echo "release.sh: $*" >&2; exit 1; }

# the system image each architecture's ISO installs, in the builder's storage
local_image() { if [[ "$1" == x86_64 ]]; then echo localhost/opaline:latest-x86_64; else echo localhost/opaline:latest; fi; }
image_id() { "$VM" ssh "sudo podman image inspect --format '{{.Id}}' $(local_image "$1")"; }

# REUSE_ISOS=1 takes an ISO from an earlier run of this version, but only if
# the builder still holds the exact image it was built with and nothing that
# goes into the image has changed since. Anything unexpected means a rebuild.
reusable() {
  local arch="$1" stamp="out/opaline-live-$1.iso.built" v commit id
  [[ -f "out/opaline-live-$arch.iso" && -f "$stamp" ]] || return 1
  read -r v commit id < "$stamp" || return 1
  [[ "$v" == "$version" && -n "$id" ]] || return 1
  git cat-file -e "$commit^{commit}" 2>/dev/null || return 1
  [[ "$(image_id "$arch" 2>/dev/null)" == "$id" ]] || return 1
  # everything that changed since has to be outside the image (no grep -q: see the scopes check)
  local changed
  changed="$(git diff --name-only "$commit" HEAD |
    grep -vE '^(site/|README\.md$|build/(release|run|utm|smoke|smoke-setup|check)\.sh$|build/qmp\.py$)' || true)"
  [[ -z "$changed" ]]
}

[[ "$version" =~ ^[0-9A-Za-z.+-]+$ ]] || die "OPALINE_VERSION '$version' has odd characters in it"
for arch in $ARCHES; do
  [[ "$arch" == x86_64 || "$arch" == aarch64 ]] || die "ARCHES takes x86_64 and aarch64, not '$arch'"
done

# --- before spending an hour building, check the boring stuff --------------
command -v gh >/dev/null || die "needs the GitHub CLI: brew install gh"
[[ "$BUILDER" != rosetta ]] || command -v vfkit >/dev/null || die "needs vfkit for the Rosetta builder: brew install vfkit (or BUILDER=qemu, which is much slower)"
gh auth status >/dev/null 2>&1 || die "gh isn't logged in: gh auth login --scopes write:packages"
# read the headers first: grep -q quitting early would SIGPIPE gh, and pipefail calls that a failure
scopes="$(gh api -i user 2>/dev/null | grep -i '^x-oauth-scopes:' || true)"
[[ "$scopes" == *write:packages* ]] || die "gh can't push images yet: gh auth refresh --scopes write:packages"

cd "$ROOT"
[[ -z "$(git status --porcelain)" ]] || die "there are uncommitted changes; a release should be exactly what's committed"
origin="$(git remote get-url origin 2>/dev/null)" || die "no 'origin' remote; push this repo to GitHub first"
[[ "$origin" =~ github\.com[:/]([^/]+)/([^/.]+) ]] || die "origin ($origin) isn't on GitHub"
repo="${BASH_REMATCH[1]}/${BASH_REMATCH[2]}"
owner="$(gh api user -q .login | tr '[:upper:]' '[:lower:]')"
image="ghcr.io/$owner/opaline"
tag="v$version"
# a draft is a run that stopped partway, and gets picked up below; a published one is done
draft="$(gh release view "$tag" --repo "$repo" --json isDraft -q .isDraft 2>/dev/null || true)"
[[ "$draft" != false ]] || die "$tag is already out; pick another OPALINE_VERSION"

echo "releasing Opaline $version ($ARCHES) to $image and github.com/$repo"
git push origin HEAD

# --- build: each live.sh run also builds that architecture's system image ---
isos=()
for arch in $ARCHES; do
  echo
  echo "=== $arch"
  iso="out/opaline-live-$arch.iso"
  if [[ "${REUSE_ISOS:-}" == 1 ]] && reusable "$arch"; then
    echo "reusing $iso from $(cut -d' ' -f2 "$iso.built" | cut -c1-7), built for $version"
  else
    [[ "${REUSE_ISOS:-}" == 1 ]] && echo "can't reuse $iso (missing, another version, or the system changed since), building it"
    rm -f "$iso.built"
    # ONLINE: the installer downloads the system, so the ISO fits on a release
    ARCH="$arch" ONLINE=1 OPALINE_VERSION="$version" OPALINE_IMAGE="$image:latest" "$ROOT/build/live.sh"
    built_id="$(image_id "$arch")"
    echo "$version $(git rev-parse HEAD) $built_id" > "$iso.built"
  fi
  size="$(stat -f %z "$iso")"
  ((size <= max_bytes)) || die "$iso is $((size / 1024 / 1024)) MB, over GitHub's 2 GB limit for release files"
  isos+=("$iso")
done

# --- push the system: one name, every architecture -------------------------
echo
echo "pushing the system to $image"
gh auth token | "$VM" ssh "sudo podman login ghcr.io --username $owner --password-stdin >/dev/null"
trap '"$VM" ssh "sudo podman logout ghcr.io" >/dev/null 2>&1 || true' EXIT
images=""
for arch in $ARCHES; do images+=" $(local_image "$arch")"; done
"$VM" ssh "set -e
  sudo podman manifest rm opaline-release >/dev/null 2>&1 || true
  sudo podman manifest create opaline-release >/dev/null
  for i in $images; do sudo podman manifest add opaline-release containers-storage:\$i >/dev/null; done
  for t in $version latest; do
    sudo podman manifest push --all --compression-format gzip opaline-release docker://$image:\$t
  done
  sudo podman manifest rm opaline-release >/dev/null"

# The first push makes a private package, and the installer can't download a
# private one. GitHub only lets you flip that on the website.
public() {
  local token
  token="$(curl -fsS "https://ghcr.io/token?scope=repository:$owner/opaline:pull" 2>/dev/null | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')"
  [[ -n "$token" ]] && curl -fsS -o /dev/null -H "Authorization: Bearer $token" \
    -H "Accept: application/vnd.oci.image.index.v1+json" "https://ghcr.io/v2/$owner/opaline/manifests/latest"
}
until public; do
  echo
  echo "The image is private, so installers can't download it. Make it public (once, ever):"
  echo "  https://github.com/users/$owner/packages/container/opaline/settings"
  echo "  -> Danger Zone -> Change visibility -> Public"
  [[ -t 0 ]] || die "run this again once it's public (REUSE_ISOS=1 skips rebuilding the ISOs)"
  read -r -p "Press Enter once it's public... "
done

# --- the release ------------------------------------------------------------
echo
echo "making the GitHub release"
(cd out && shasum -a 256 "${isos[@]#out/}") > out/SHA256SUMS
notes="$(cat <<EOF
Opaline $version.

**Which one?** Almost every laptop and desktop is \`x86_64\` (Intel or AMD). \`aarch64\` is for ARM machines and for VMs on an Apple Silicon Mac.

1. Flash the ISO to a USB stick (8 GB or bigger) with [Fedora Media Writer](https://fedoraproject.org/workstation/download) or [balenaEtcher](https://etcher.balena.io).
2. Boot from it (usually F12, F2 or Esc right at power-on). It's UEFI-only, and Secure Boot can stay on.
3. Try it, then hit Install. It downloads Opaline as it installs (about 2 GB), so have Wi-Fi or a cable handy.

Already running Opaline? You'll get this one on its own, through Settings > Updates.

To check the download: \`shasum -a 256 -c SHA256SUMS\` (or \`sha256sum -c SHA256SUMS\` on Linux).
EOF
)"
# A draft first, then each file on its own: a connection that drops halfway
# through a 2 GB upload costs that one file, not the whole release. Nobody sees
# it until every file is there. Running this again picks up a stopped draft.
[[ "$draft" == true ]] || gh release create "$tag" --repo "$repo" --draft \
  --target "$(git rev-parse HEAD)" --title "Opaline $version" --notes "$notes"
for file in "${isos[@]}" out/SHA256SUMS; do
  name="$(basename "$file")"
  size="$(stat -f %z "$file")"
  if [[ "$(gh release view "$tag" --repo "$repo" --json assets -q ".assets[] | select(.name == \"$name\") | .size" 2>/dev/null)" == "$size" ]]; then
    echo "$name is already up"
    continue
  fi
  for try in 1 2 3 4 5; do
    echo "uploading $name ($((size / 1024 / 1024)) MB)"
    gh release upload "$tag" "$file" --repo "$repo" --clobber && break
    ((try < 5)) || die "couldn't upload $name in 5 tries; run this again and it'll carry on from here"
    echo "the upload dropped; trying again in a minute"
    sleep 60
  done
done
gh release edit "$tag" --repo "$repo" --draft=false --latest

echo
echo "out: https://github.com/$repo/releases/tag/$tag"
