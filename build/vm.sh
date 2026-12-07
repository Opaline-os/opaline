#!/usr/bin/env bash
# Boots a throwaway Fedora VM on an Apple Silicon Mac to build the OS image in.
# Linux can't build a Linux image on macOS directly, so this is the workaround.
#
#   build/vm.sh start     boot the builder (first run sets it up)
#   build/vm.sh ssh [cmd] shell into it, or run one command
#   build/vm.sh sync      copy this repo to ~/opaline inside it
#   build/vm.sh pubkey    print the SSH public key (test disks trust it too)
#   build/vm.sh stop      shut it down
#
# Needs: qemu (brew install qemu) and xorriso (brew install xorriso).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VM_DIR="${VM_DIR:-$ROOT/../vm}"
BASE="$VM_DIR/fedora-45.qcow2"
DISK="$VM_DIR/builder.qcow2"
KEY="$VM_DIR/id_ed25519"
PORT="${BUILDER_SSH_PORT:-2222}"
FIRMWARE="$(brew --prefix qemu 2>/dev/null || echo /opt/homebrew)/share/qemu/edk2-aarch64-code.fd"

die() { echo "vm.sh: $*" >&2; exit 1; }

ssh_vm() {
  ssh -q -i "$KEY" -p "$PORT" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
      -o ConnectTimeout=5 builder@127.0.0.1 "$@"
}

prepare() {
  [[ -f "$BASE" ]] || die "missing $BASE. Download Fedora-Cloud-Base-Generic-45 aarch64 qcow2 there first."
  [[ -f "$FIRMWARE" ]] || die "can't find UEFI firmware at $FIRMWARE (is qemu from Homebrew installed?)"
  [[ -f "$KEY" ]] || ssh-keygen -q -t ed25519 -N "" -C opaline-builder -f "$KEY"

  if [[ ! -f "$DISK" ]]; then
    qemu-img create -q -f qcow2 -b "$BASE" -F qcow2 "$DISK" 80G
  fi

  local seed="$VM_DIR/seed"
  mkdir -p "$seed"
  cat > "$seed/meta-data" <<EOF
instance-id: opaline-builder
local-hostname: builder
EOF
  cat > "$seed/user-data" <<EOF
#cloud-config
users:
  - name: builder
    sudo: ALL=(ALL) NOPASSWD:ALL
    shell: /bin/bash
    ssh_authorized_keys:
      - $(cat "$KEY.pub")
EOF
  xorriso -as mkisofs -quiet -o "$VM_DIR/seed.iso" -V cidata -J -r "$seed" 2>/dev/null
}

start() {
  if ssh_vm true 2>/dev/null; then echo "builder already running"; return; fi
  prepare
  echo "booting builder (logs: $VM_DIR/builder-console.log)"
  qemu-system-aarch64 \
    -machine virt,highmem=on -accel hvf -cpu host -smp "${BUILDER_CPUS:-6}" -m "${BUILDER_MEM:-8192}" \
    -bios "$FIRMWARE" \
    -drive if=virtio,file="$DISK",format=qcow2 \
    -drive if=virtio,file="$VM_DIR/seed.iso",format=raw,readonly=on \
    -netdev user,id=net0,hostfwd=tcp:127.0.0.1:"$PORT"-:22 -device virtio-net-pci,netdev=net0 \
    -display none -serial file:"$VM_DIR/builder-console.log" \
    -pidfile "$VM_DIR/builder.pid" -daemonize

  for _ in $(seq 1 90); do
    ssh_vm true 2>/dev/null && { echo "builder is up"; return; }
    sleep 2
  done
  die "builder didn't come up in 3 minutes. Check $VM_DIR/builder-console.log"
}

sync_repo() {
  # rsync isn't on the cloud image, and tar over ssh is plenty for a repo this size.
  # out/ is left alone: it holds root-owned results from bootc-image-builder.
  COPYFILE_DISABLE=1 tar -C "$ROOT" --exclude ./out --exclude ./.git -czf - . |
    ssh_vm 'mkdir -p ~/opaline && find ~/opaline -mindepth 1 -maxdepth 1 ! -name out -exec rm -rf {} + && tar -C ~/opaline -xzf - 2>/dev/null'
  echo "synced to builder:~/opaline"
}

stop() {
  ssh_vm sudo poweroff 2>/dev/null || true
  [[ -f "$VM_DIR/builder.pid" ]] && kill "$(cat "$VM_DIR/builder.pid")" 2>/dev/null || true
  rm -f "$VM_DIR/builder.pid"
  echo "builder stopped"
}

case "${1:-}" in
  start) start ;;
  stop) stop ;;
  ssh) shift; ssh_vm "$@" ;;
  sync) sync_repo ;;
  pubkey) [[ -f "$KEY.pub" ]] || prepare; cat "$KEY.pub" ;;
  *) sed -n '2,11p' "$0"; exit 1 ;;
esac
