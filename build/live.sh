#!/usr/bin/env bash
# Builds the live USB: boots into Opaline, offers to install it.
#
#   build/live.sh                 -> out/opaline-live-aarch64.iso (for VMs on this Mac)
#   ARCH=x86_64 build/live.sh     -> out/opaline-live-x86_64.iso  (for a laptop)
#
# The stick carries Opaline with it (about 4.5 GB), so installing needs no
# internet. ONLINE=1 leaves that out and has the installer download it instead
# (and the AI model, to save space), which is what releases do to fit under
# GitHub's 2 GB file limit.
#
# TEST=1 makes a test build (-test in the name) the builder's SSH key can log
# into as liveuser, for poking at it while testing. Don't hand those out.
#
# Flash the x86_64 one to a USB stick with Fedora Media Writer, balenaEtcher
# or dd. It's UEFI-only, which is every laptop from the last decade.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VM="$ROOT/build/vm.sh"
ARCH="${ARCH:-aarch64}"

# releases are named for the Monday they ship: OPALINE_VERSION=2026.12.07
version="${OPALINE_VERSION:-$(date +%Y.%m.%d)-dev}"
[[ "$version" =~ ^[0-9A-Za-z.+-]+$ ]] || { echo "$(basename "$0"): OPALINE_VERSION '$version' has odd characters in it" >&2; exit 1; }

# Where installs look for updates (and where an ONLINE=1 stick downloads
# Opaline from). Worked out from the GitHub repo this folder pushes to, so it's
# ghcr.io/<you>/opaline:latest unless OPALINE_IMAGE says otherwise.
image="${OPALINE_IMAGE:-}"
source_label=""
origin="$(git -C "$ROOT" remote get-url origin 2>/dev/null || true)"
if [[ "$origin" =~ github\.com[:/]([^/]+)/([^/.]+) ]]; then
  owner="$(tr '[:upper:]' '[:lower:]' <<<"${BASH_REMATCH[1]}")"
  image="${image:-ghcr.io/$owner/opaline:latest}"
  # links the image to the repo on GitHub's side
  source_label="--label org.opencontainers.image.source=https://github.com/${BASH_REMATCH[1]}/${BASH_REMATCH[2]}"
fi
if [[ -z "$image" && -n "${ONLINE:-}" ]]; then
  echo "$(basename "$0"): an ONLINE=1 stick downloads Opaline, so it needs to know from where. Push this repo to GitHub first, or set OPALINE_IMAGE=ghcr.io/you/opaline:latest" >&2
  exit 1
fi
[[ -z "$image" ]] && echo "note: no GitHub repo or OPALINE_IMAGE, so what this installs won't get updates"
[[ -z "$image" || "$image" =~ ^[a-z0-9][a-z0-9./_:-]*$ ]] || { echo "$(basename "$0"): OPALINE_IMAGE '$image' isn't an image name (lowercase, no spaces)" >&2; exit 1; }

case "$ARCH" in
  aarch64) platform=linux/arm64; suffix="" ;;
  x86_64)  platform=linux/amd64; suffix="-x86_64" ;;
  *) echo "live.sh: ARCH is aarch64 or x86_64, not '$ARCH'" >&2; exit 1 ;;
esac

# Rosetta can't run bootc's image check (see the end of the Containerfile)
lint_arg=""
[[ "${BUILDER:-qemu}" == rosetta && "$ARCH" == x86_64 ]] && lint_arg="--build-arg LINT=0"

system=localhost/opaline:latest$suffix
live=localhost/opaline-live:latest$suffix
iso="opaline-live-$ARCH.iso"
key_arg=""
if [[ -n "${TEST:-}" ]]; then
  iso="opaline-live-$ARCH-test.iso"
  live="$live-test"
  key_arg="--build-arg TEST_SSH_KEY='$("$VM" pubkey)'"
fi

"$VM" start >/dev/null
"$VM" sync

echo "building the system image ($system, version $version, updates from ${image:-nowhere})"
"$VM" ssh "cd ~/opaline && sudo podman build --layers --platform $platform --build-arg OPALINE_VERSION=$version --build-arg OPALINE_IMAGE=$image $lint_arg $source_label -t $system ."

echo "building the live layer on top ($live)"
"$VM" ssh "cd ~/opaline/live && sudo podman build --layers --platform $platform --build-arg BASE=$system $key_arg -t $live ."

# everything below happens in the builder; the work dir holds ~10 GB at peak
"$VM" ssh "sudo rm -rf ~/opaline/out/live-work && mkdir -p ~/opaline/out/live-work"
if [[ -z "${ONLINE:-}" ]]; then
  # An OCI directory, not an oci-archive: the installer reads a directory
  # straight off the stick, while an archive gets unpacked into /var/tmp first,
  # which on a live system is RAM and runs out partway through.
  echo "packing the system to install"
  "$VM" ssh "sudo podman push --compression-format=gzip --force-compression $system oci:\$HOME/opaline/out/live-work/opaline:latest"
fi

# The ISO's files get labeled for SELinux here, and the builder's kernel only
# accepts labels its own loaded policy knows. If the image's policy is newer,
# or it has policy modules the builder doesn't (flatpak-selinux and friends),
# labeling fails on whatever types those add, so give the builder the same.
echo "matching the builder's SELinux policy to the image's"
modules="$("$VM" ssh "sudo podman run --rm --platform $platform $system rpm -qa '*-selinux' --qf '%{NAME}\n'" | sort -u | tr '\n' ' ')"
"$VM" ssh "sudo dnf -y -q install --skip-unavailable selinux-policy-targeted $modules >/dev/null &&
  sudo dnf -y -q upgrade selinux-policy-targeted $modules >/dev/null"

echo "making the ISO"
"$VM" ssh "set -e; cd ~/opaline
  src=\$(sudo podman image mount $live)
  trap 'sudo podman image unmount $live >/dev/null' EXIT
  sudo podman run --rm --privileged --security-opt label=disable \
    -v \"\$src\":/src:ro -v ./out/live-work:/work -v ./out:/out -v ./live/assemble.sh:/assemble.sh:ro \
    registry.fedoraproject.org/fedora:45 bash /assemble.sh $ARCH $iso
  sudo rm -rf out/live-work"

mkdir -p "$ROOT/out"
echo "copying $iso back"
"$VM" ssh "cat ~/opaline/out/$iso" > "$ROOT/out/$iso.part"
mv "$ROOT/out/$iso.part" "$ROOT/out/$iso"
ls -lh "$ROOT/out/$iso"
