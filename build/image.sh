#!/usr/bin/env bash
# Builds the OS image inside the builder VM and copies the result back here.
#
#   build/image.sh            container image + test VM disk  -> out/opaline.qcow2
#   build/image.sh iso        container image + installer ISO -> out/opaline.iso
#   build/image.sh container  just the container image (fast check that it builds)
#
# OPALINE_VERSION=2026.12.07 names a release; otherwise it's today's date plus -dev.
#
# Test disks get the "tester" user from build/bib-config.toml and log straight in.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VM="$ROOT/build/vm.sh"
kind="${1:-qcow2}"
BIB=quay.io/centos-bootc/bootc-image-builder:latest

# releases are named for the Monday they ship: OPALINE_VERSION=2026.12.07
version="${OPALINE_VERSION:-$(date +%Y.%m.%d)-dev}"
[[ "$version" =~ ^[0-9A-Za-z.+-]+$ ]] || { echo "$(basename "$0"): OPALINE_VERSION '$version' has odd characters in it" >&2; exit 1; }

case "$kind" in
  qcow2) tag=localhost/opaline:test; args="--build-arg AUTOLOGIN_USER=tester" ;;
  iso)   tag=localhost/opaline:latest; args="" ;;
  container) tag=localhost/opaline:test; args="--build-arg AUTOLOGIN_USER=tester" ;;
  *) sed -n '2,8p' "$0"; exit 1 ;;
esac

"$VM" start >/dev/null
"$VM" sync

echo "building $tag, version $version (first run pulls ~1 GB of base images)"
# shellcheck disable=SC2086 # args is intentionally split
"$VM" ssh "cd ~/opaline && sudo podman build --layers $args --build-arg OPALINE_VERSION=$version -t $tag ."

[[ "$kind" == container ]] && { echo "container image built: $tag"; exit 0; }

case "$kind" in
  qcow2) bib_type=qcow2; result=qcow2/disk.qcow2; out=opaline.qcow2; config="-v ./out/bib-config.toml:/config.toml:ro" ;;
  iso)   bib_type=anaconda-iso; result=bootiso/install.iso; out=opaline.iso; config="" ;;
esac

if [[ "$kind" == qcow2 ]]; then
  # the tester user is the last table in bib-config.toml, so this key lands on it
  { cat "$ROOT/build/bib-config.toml"; printf 'key = "%s"\n' "$("$VM" pubkey)"; } |
    "$VM" ssh 'mkdir -p ~/opaline/out && sudo tee ~/opaline/out/bib-config.toml >/dev/null'
fi

echo "turning it into $bib_type"
"$VM" ssh "cd ~/opaline && sudo rm -rf out/qcow2 out/bootiso out/manifest-*.json && sudo podman run --rm --privileged --pull=newer \
  --security-opt label=type:unconfined_t \
  -v /var/lib/containers/storage:/var/lib/containers/storage \
  -v ./out:/output $config \
  $BIB --type $bib_type --rootfs xfs --use-librepo=True $tag"

mkdir -p "$ROOT/out"
echo "copying $out back"
"$VM" ssh "sudo cat ~/opaline/out/$result" > "$ROOT/out/$out.part"
mv "$ROOT/out/$out.part" "$ROOT/out/$out"
ls -lh "$ROOT/out/$out"
