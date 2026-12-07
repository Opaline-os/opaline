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
# BUILDER=rosetta picks a second builder that runs on Apple's own
# virtualization (vfkit) with Rosetta, so x86_64 programs run at close to
# native speed instead of under QEMU's emulation: an x86_64 build takes minutes
# instead of an hour. Every command above works with it.
#
# Needs: qemu (brew install qemu) and xorriso (brew install xorriso), plus
# vfkit (brew install vfkit) for BUILDER=rosetta.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VM_DIR="${VM_DIR:-$ROOT/../vm}"
BASE="$VM_DIR/fedora-45.qcow2"
DISK="$VM_DIR/builder.qcow2"
KEY="$VM_DIR/id_ed25519"
PORT="${BUILDER_SSH_PORT:-2222}"
FIRMWARE="$(brew --prefix qemu 2>/dev/null || echo /opt/homebrew)/share/qemu/edk2-aarch64-code.fd"
BUILDER="${BUILDER:-qemu}"
# fixed, so the Rosetta builder can be found in macOS's DHCP leases
ROSETTA_MAC=52:54:00:6f:70:61

die() { echo "vm.sh: $*" >&2; exit 1; }

case "$BUILDER" in
  qemu) ;;
  rosetta) DISK="$VM_DIR/rosetta.raw" ;;
  *) die "BUILDER is qemu or rosetta, not '$BUILDER'" ;;
esac

ssh_vm() {
  local host=127.0.0.1 port="$PORT"
  if [[ "$BUILDER" == rosetta ]]; then
    host="$(cat "$VM_DIR/rosetta.ip" 2>/dev/null)" || return 255
    port=22
  fi
  ssh -q -i "$KEY" -p "$port" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
      -o ConnectTimeout=5 builder@"$host" "$@"
}

prepare() {
  [[ -f "$BASE" ]] || die "missing $BASE. Download Fedora-Cloud-Base-Generic-45 aarch64 qcow2 there first."
  [[ -f "$FIRMWARE" ]] || die "can't find UEFI firmware at $FIRMWARE (is qemu from Homebrew installed?)"
  [[ -f "$KEY" ]] || ssh-keygen -q -t ed25519 -N "" -C opaline-builder -f "$KEY"

  if [[ ! -f "$DISK" && "$BUILDER" == rosetta ]]; then
    # Apple's virtualization only takes raw disks; APFS keeps this one sparse
    qemu-img convert -O raw "$BASE" "$DISK.part" && qemu-img resize -q -f raw "$DISK.part" 80G
    mv "$DISK.part" "$DISK"
  elif [[ ! -f "$DISK" ]]; then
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
  if ssh_vm true 2>/dev/null; then
    [[ "$BUILDER" == rosetta ]] && setup_rosetta
    echo "builder already running"
    return
  fi
  prepare
  if [[ "$BUILDER" == rosetta ]]; then start_rosetta; else start_qemu; fi
}

start_qemu() {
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

start_rosetta() {
  command -v vfkit >/dev/null || die "BUILDER=rosetta needs vfkit: brew install vfkit"
  [[ -d /Library/Apple/usr/libexec/oah/RosettaLinux ]] ||
    die "Rosetta isn't installed: softwareupdate --install-rosetta --agree-to-license"

  local boot="efi,variable-store=$VM_DIR/rosetta-efi.store" mac ip
  [[ -f "$VM_DIR/rosetta-efi.store" ]] || boot+=",create"
  rm -f "$VM_DIR/rosetta.ip"
  echo "booting the Rosetta builder (logs: $VM_DIR/rosetta-console.log)"
  nohup vfkit --cpus "${BUILDER_CPUS:-6}" --memory "${BUILDER_MEM:-8192}" \
    --bootloader "$boot" \
    --device "virtio-blk,path=$DISK" \
    --device "virtio-net,nat,mac=$ROSETTA_MAC" \
    --device "rosetta,mountTag=rosetta" \
    --device "virtio-serial,logFilePath=$VM_DIR/rosetta-console.log" \
    --cloud-init "$VM_DIR/seed/user-data,$VM_DIR/seed/meta-data" \
    --pidfile "$VM_DIR/rosetta.pid" > "$VM_DIR/rosetta-vfkit.log" 2>&1 &

  # macOS's DHCP server hands out the address and writes MACs without leading zeros
  mac="$(sed -E 's/(^|:)0([0-9a-f])/\1\2/g' <<<"$ROSETTA_MAC")"
  for _ in $(seq 1 90); do
    ip="$(awk -v hw="hw_address=1,$mac" '/ip_address=/ {ip = substr($1, 12)} $1 == hw {print ip}' /var/db/dhcpd_leases 2>/dev/null | head -1)"
    if [[ -n "$ip" ]]; then
      echo "$ip" > "$VM_DIR/rosetta.ip"
      if ssh_vm true 2>/dev/null; then setup_rosetta; echo "builder is up"; return; fi
    fi
    sleep 2
  done
  die "the Rosetta builder didn't come up in 3 minutes. Check $VM_DIR/rosetta-vfkit.log and $VM_DIR/rosetta-console.log"
}

# Rosetta arrives as a shared folder. Containers may only map files labeled for
# them, hence the context. Registering it as the handler for x86_64 programs
# (F: opened right now, so it works inside containers too) takes over from QEMU.
setup_rosetta() {
  ssh_vm 'set -e
    command -v podman >/dev/null || sudo dnf -y -q install podman >/dev/null
    sudo mkdir -p /mnt/rosetta
    mountpoint -q /mnt/rosetta ||
      sudo mount -t virtiofs -o context=system_u:object_r:container_ro_file_t:s0 rosetta /mnt/rosetta
    if [ -e /proc/sys/fs/binfmt_misc/qemu-x86_64 ]; then echo 0 | sudo tee /proc/sys/fs/binfmt_misc/qemu-x86_64 >/dev/null; fi
    [ -e /proc/sys/fs/binfmt_misc/rosetta ] ||
      echo ":rosetta:M::\x7fELF\x02\x01\x01\x00\x00\x00\x00\x00\x00\x00\x00\x00\x02\x00\x3e\x00:\xff\xff\xff\xff\xff\xfe\xfe\x00\xff\xff\xff\xff\xff\xff\xff\xff\xfe\xff\xff\xff:/mnt/rosetta/rosetta:CF" |
        sudo tee /proc/sys/fs/binfmt_misc/register >/dev/null'
}

sync_repo() {
  # rsync isn't on the cloud image, and tar over ssh is plenty for a repo this size.
  # out/ is left alone: it holds root-owned results from bootc-image-builder.
  COPYFILE_DISABLE=1 tar -C "$ROOT" --exclude ./out --exclude ./.git -czf - . |
    ssh_vm 'mkdir -p ~/opaline && find ~/opaline -mindepth 1 -maxdepth 1 ! -name out -exec rm -rf {} + && tar -C ~/opaline -xzf - 2>/dev/null'
  echo "synced to builder:~/opaline"
}

stop() {
  local pidfile="$VM_DIR/builder.pid"
  [[ "$BUILDER" == rosetta ]] && pidfile="$VM_DIR/rosetta.pid"
  ssh_vm sudo poweroff 2>/dev/null || true
  [[ -f "$pidfile" ]] && kill "$(cat "$pidfile")" 2>/dev/null || true
  rm -f "$pidfile"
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
