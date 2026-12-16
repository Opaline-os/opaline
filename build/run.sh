#!/usr/bin/env bash
# Boots out/opaline.qcow2 on this Mac. Each run starts from a fresh copy-on-write
# layer, so poking around never dirties the built image.
#
#   build/run.sh             open a window you can use (close it to stop)
#   build/run.sh --headless  no window; drive it with build/qmp.py instead
#   build/run.sh --ssh [cmd] shell into it as tester (or run one command);
#                            RUN_USER=root once something has given root the key
#   build/run.sh --stop      shut it down
#
# RUN_NAME=other build/run.sh ... runs a second, separate instance (own disk
# layer, control socket and SSH port), e.g. for build/smoke.sh while you use one.
#
# Software rendering only (Homebrew QEMU has no virgl), so expect it to be slower
# than real hardware; build/utm.sh runs the same disk with GPU acceleration.
#
# LIVE=1 boots the live USB (out/opaline-live-<arch>.iso, plugged in as a USB
# stick) next to an empty 40 GB disk, to try the installer. INSTALLED=1 then
# boots that disk on its own, like pulling the stick out and restarting.
# LIVE_ISO=path picks a different ISO (a TEST=1 build, say).
#
# ARCH=x86_64 boots out/opaline-x86_64.qcow2 instead. A Mac can't run x86 code
# natively, so that's fully emulated and very slow: good for checking the image
# boots, not for using it.
# shellcheck disable=SC2054 # the commas all over are QEMU's own option syntax
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/out"
case "${ARCH:-aarch64}" in
  aarch64 | arm64) arch=aarch64; IMAGE="$OUT/opaline.qcow2" ;;
  x86_64 | amd64 | x64) arch=x86_64; IMAGE="$OUT/opaline-x86_64.qcow2" ;;
  *) echo "run.sh: ARCH must be aarch64 or x86_64" >&2; exit 1 ;;
esac
NAME="${RUN_NAME:-run}"
RUN="$OUT/$NAME.qcow2"
TARGET="$OUT/$NAME-target.qcow2"
ISO="${LIVE_ISO:-$OUT/opaline-live-$arch.iso}"
PIDFILE="$OUT/$NAME.pid"
# macOS caps socket paths at 104 bytes, so this can't live under out/
QMP_SOCK="${QMP_SOCK:-/tmp/opaline-$(id -u)-$NAME.qmp}"
QEMU_SHARE="$(brew --prefix qemu 2>/dev/null || echo /opt/homebrew)/share/qemu"

SSH_PORT="${RUN_SSH_PORT:-$([[ "$NAME" == run ]] && echo 2223 || echo 2224)}"
if [[ "${1:-}" == --ssh ]]; then
  shift
  exec ssh -q -i "$ROOT/../vm/id_ed25519" -p "$SSH_PORT" -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
    -o ConnectTimeout=5 "${RUN_USER:-tester}"@127.0.0.1 "$@"
fi

if [[ "${1:-}" == --stop ]]; then
  [[ -f "$PIDFILE" ]] && kill "$(cat "$PIDFILE")" 2>/dev/null && echo "stopped" || echo "not running"
  rm -f "$PIDFILE" "$QMP_SOCK"
  exit 0
fi

[[ -f "$PIDFILE" ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null && { echo "already running (build/run.sh --stop)"; exit 1; }
rm -f "$QMP_SOCK"

if [[ -n "${LIVE:-}" ]]; then
  [[ -f "$ISO" ]] || { echo "run.sh: no $ISO yet. Run build/live.sh first." >&2; exit 1; }
  rm -f "$TARGET"
  qemu-img create -q -f qcow2 "$TARGET" 40G
  disks=(-drive if=none,id=stick,file="$ISO",format=raw,readonly=on -device usb-storage,drive=stick,removable=on
         -drive if=virtio,file="$TARGET",format=qcow2)
elif [[ -n "${INSTALLED:-}" ]]; then
  [[ -f "$TARGET" ]] || { echo "run.sh: nothing installed yet. Run LIVE=1 build/run.sh and install first." >&2; exit 1; }
  disks=(-drive if=virtio,file="$TARGET",format=qcow2)
else
  [[ -f "$IMAGE" ]] || { echo "run.sh: no $IMAGE yet. Run build/image.sh first." >&2; exit 1; }
  rm -f "$RUN"
  qemu-img create -q -f qcow2 -b "$IMAGE" -F qcow2 "$RUN"
  disks=(-drive if=virtio,file="$RUN",format=qcow2)
fi

# The Mac window needs QEMU in the foreground (closing it stops the VM);
# headless runs go to the background so build/qmp.py can drive them.
mode=(-display cocoa)
[[ "${1:-}" == --headless ]] && mode=(-display none -daemonize)

if [[ "$arch" == x86_64 ]]; then
  # newer QEMU won't take split edk2 firmware through -bios on x86, so it goes
  # in as flash: the code read-only, plus this run's own copy of the variables
  cp "$QEMU_SHARE/edk2-i386-vars.fd" "$OUT/$NAME-vars.fd"
  # -vga none: q35 adds a VGA card of its own otherwise, which is what the
  # window and screenshots show, while Opaline draws on the virtio GPU
  machine=(qemu-system-x86_64 -machine q35 -vga none -accel tcg,thread=multi -cpu max
           -drive if=pflash,format=raw,readonly=on,file="$QEMU_SHARE/edk2-x86_64-code.fd"
           -drive if=pflash,format=raw,file="$OUT/$NAME-vars.fd")
else
  machine=(qemu-system-aarch64 -machine virt,highmem=on -accel hvf -cpu host -bios "$QEMU_SHARE/edk2-aarch64-code.fd")
fi

"${machine[@]}" -smp "${RUN_CPUS:-4}" -m "${RUN_MEM:-4096}" \
  -device qemu-xhci -device usb-tablet -device usb-kbd \
  "${disks[@]}" \
  -device virtio-gpu-pci,xres=1920,yres=1080 \
  -netdev user,id=net0,hostfwd=tcp:127.0.0.1:"$SSH_PORT"-:22 -device virtio-net-pci,netdev=net0 \
  -qmp unix:"$QMP_SOCK",server,nowait \
  -serial file:"$OUT/$NAME-console.log" \
  -pidfile "$PIDFILE" \
  "${mode[@]}"

[[ "${1:-}" == --headless ]] && echo "booting headless (console log: out/$NAME-console.log, control: build/qmp.py)"
