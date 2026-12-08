#!/usr/bin/env bash
# Puts out/opaline.qcow2 into a UTM virtual machine with GPU acceleration,
# which is a lot smoother than build/run.sh (that one draws everything on the CPU).
#
#   build/utm.sh     create out/opaline.utm (or refresh its disk) and open it in UTM
#
# UTM_DISK=path uses that disk instead of out/opaline.qcow2 (build/oobe.sh --utm
# hands over one that starts at first-time setup). UTM_NAME=name makes a VM of
# that name (out/name.utm) instead of "opaline", say a second one to show off
# while the first stays yours.
#
# Needs UTM (https://mac.getutm.app). Once the VM has a disk this leaves it
# alone, since people end up living in that VM. UTM_FRESH=1 swaps in a fresh
# copy of the built disk, which throws away everything inside it.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
IMAGE="${UTM_DISK:-$ROOT/out/opaline.qcow2}"
NAME="${UTM_NAME:-opaline}"
[[ "$NAME" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || { echo "utm.sh: UTM_NAME '$NAME' should be letters, numbers, dots, dashes and underscores." >&2; exit 1; }
BUNDLE="$ROOT/out/$NAME.utm"
# sound comes out of the Mac's speakers; the image has the guest driver
SOUND=virtio-sound-pci
VARS="$(brew --prefix qemu 2>/dev/null || echo /opt/homebrew)/share/qemu/edk2-arm-vars.fd"

[[ -f "$IMAGE" ]] || { echo "utm.sh: no $IMAGE yet. Run build/image.sh first." >&2; exit 1; }
[[ -d /Applications/UTM.app ]] || { echo "utm.sh: UTM isn't installed (https://mac.getutm.app)." >&2; exit 1; }

if [[ -f "$BUNDLE/Data/disk.qcow2" && "${UTM_FRESH:-}" != 1 ]]; then
  echo "utm.sh: the $NAME VM already has a disk, and whatever's set up in it. Leaving it alone." >&2
  echo "        To start over from a fresh copy (everything inside is lost): UTM_FRESH=1 $0" >&2
  exit 1
fi

if /Applications/UTM.app/Contents/MacOS/utmctl status "$NAME" 2>/dev/null | grep -qE "started|starting|paused"; then
  echo "utm.sh: the $NAME VM is running in UTM. Shut it down first, then run this again." >&2
  exit 1
fi

mkdir -p "$BUNDLE/Data"
# APFS clone: instant, and takes no extra space until the VM writes to it
rm -f "$BUNDLE/Data/disk.qcow2"
cp -c "$IMAGE" "$BUNDLE/Data/disk.qcow2"

if [[ ! -f "$BUNDLE/config.plist" ]]; then
  [[ -f "$VARS" ]] || { echo "utm.sh: can't find UEFI vars template at $VARS (is qemu from Homebrew installed?)" >&2; exit 1; }
  cp "$VARS" "$BUNDLE/Data/efi_vars.fd"
  chmod 644 "$BUNDLE/Data/efi_vars.fd"
  # 02: = locally administered, so it can't clash with a real card
  mac="$(printf '02:%02x:%02x:%02x:%02x:%02x' $((RANDOM % 256)) $((RANDOM % 256)) $((RANDOM % 256)) $((RANDOM % 256)) $((RANDOM % 256)))"
  cat > "$BUNDLE/config.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Backend</key><string>QEMU</string>
  <key>ConfigurationVersion</key><integer>4</integer>
  <key>Information</key>
  <dict>
    <key>Name</key><string>$NAME</string>
    <key>IconCustom</key><false/>
    <key>Icon</key><string>linux</string>
    <key>Notes</key><string>Test VM for the opaline desktop. Refreshed by build/utm.sh.</string>
    <key>UUID</key><string>$(uuidgen)</string>
  </dict>
  <key>System</key>
  <dict>
    <key>Architecture</key><string>aarch64</string>
    <key>Target</key><string>virt</string>
    <key>CPU</key><string>default</string>
    <key>CPUFlagsAdd</key><array/>
    <key>CPUFlagsRemove</key><array/>
    <key>CPUCount</key><integer>${UTM_CPUS:-4}</integer>
    <key>ForceMulticore</key><false/>
    <key>MemorySize</key><integer>${UTM_MEM:-4096}</integer>
    <key>JITCacheSize</key><integer>0</integer>
  </dict>
  <key>QEMU</key>
  <dict>
    <key>DebugLog</key><false/>
    <key>UEFIBoot</key><true/>
    <key>RNGDevice</key><true/>
    <key>BalloonDevice</key><false/>
    <key>TPMDevice</key><false/>
    <key>Hypervisor</key><true/>
    <key>TSO</key><false/>
    <key>RTCLocalTime</key><false/>
    <key>PS2Controller</key><false/>
    <key>InterruptRemapping</key><true/>
    <key>MemoryLock</key><true/>
    <key>AdditionalArguments</key><array/>
  </dict>
  <key>Input</key>
  <dict>
    <key>UsbBusSupport</key><string>3.0</string>
    <key>UsbSharing</key><false/>
    <key>MaximumUsbShare</key><integer>3</integer>
  </dict>
  <key>Sharing</key>
  <dict>
    <key>DirectoryShareMode</key><string>None</string>
    <key>DirectoryShareReadOnly</key><false/>
    <key>ClipboardSharing</key><false/>
  </dict>
  <key>Display</key>
  <array>
    <dict>
      <key>Hardware</key><string>virtio-gpu-gl-pci</string>
      <key>DynamicResolution</key><true/>
      <key>UpscalingFilter</key><string>Linear</string>
      <key>DownscalingFilter</key><string>Linear</string>
      <key>NativeResolution</key><false/>
    </dict>
  </array>
  <key>Drive</key>
  <array>
    <dict>
      <key>ImageName</key><string>disk.qcow2</string>
      <key>ReadOnly</key><false/>
      <key>ImageType</key><string>Disk</string>
      <key>Interface</key><string>VirtIO</string>
      <key>InterfaceVersion</key><integer>1</integer>
      <key>Identifier</key><string>$(uuidgen)</string>
    </dict>
  </array>
  <key>Network</key>
  <array>
    <dict>
      <key>Mode</key><string>Shared</string>
      <key>Hardware</key><string>virtio-net-pci</string>
      <key>MacAddress</key><string>$mac</string>
      <key>IsolateFromHost</key><false/>
      <key>PortForward</key><array/>
    </dict>
  </array>
  <key>Serial</key><array/>
  <key>Sound</key>
  <array>
    <dict>
      <key>Hardware</key><string>$SOUND</string>
    </dict>
  </array>
</dict>
</plist>
PLIST
  plutil -lint -s "$BUNDLE/config.plist"
  echo "made $BUNDLE"
else
  # VMs made before sound was added get it now; nothing else in them changes
  if ! plutil -extract Sound.0.Hardware raw -o - "$BUNDLE/config.plist" >/dev/null 2>&1; then
    plutil -replace Sound -json "[{\"Hardware\": \"$SOUND\"}]" "$BUNDLE/config.plist"
    echo "gave $NAME sound"
    # UTM keeps a VM's settings in memory and won't see the edit until it restarts
    if pgrep -xq UTM; then
      echo "        Quit UTM (Cmd+Q) and open it again so it picks that up, or the VM stays silent."
    fi
  fi
  echo "refreshed the disk in $BUNDLE"
fi

open -a UTM "$BUNDLE"
if [[ -n "${UTM_DISK:-}" ]]; then
  echo "UTM should show a VM called \"$NAME\". Hit play; it boots $(basename "$IMAGE")."
else
  echo "UTM should show a VM called \"$NAME\". Hit play; it logs in as tester / glass."
fi
