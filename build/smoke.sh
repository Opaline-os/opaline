#!/usr/bin/env bash
# End-to-end check of a test VM started with `build/run.sh --headless`.
# Checks the session over SSH, then drives each feature and saves screenshots
# to out/smoke/ so a human (or a diff) can eyeball them.
#
#   build/run.sh --headless && build/smoke.sh
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SHOTS="$ROOT/out/smoke"
mkdir -p "$SHOTS"
failed=0

vm() { "$ROOT/build/run.sh" --ssh "$@"; }
qmp() { "$ROOT/build/qmp.py" "$@"; }
shot() { qmp shot "$SHOTS/$1.png" >/dev/null && echo "  shot: out/smoke/$1.png"; }
pause() { python3 -c "import time; time.sleep($1)"; }
ok() { echo "  ok: $*"; }
bad() { echo "  FAIL: $*"; failed=1; }
check() { local what="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$what"; else bad "$what"; fi; }

# Everything inside the VM needs the session's runtime dir and Hyprland socket.
session() {
  vm 'export XDG_RUNTIME_DIR=/run/user/$(id -u); export HYPRLAND_INSTANCE_SIGNATURE=$(ls -t $XDG_RUNTIME_DIR/hypr | head -1); export DBUS_SESSION_BUS_ADDRESS=unix:path=$XDG_RUNTIME_DIR/bus; export WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -m1 "^wayland-[0-9]*$"); '"$*"
}

echo "== waiting for the VM (and watching the boot screen)"
# grab frames while it boots; the boot screen is light, firmware and consoles are dark
boot_frames=0
for i in $(seq 1 60); do
  vm true 2>/dev/null && break
  if (( boot_frames < 12 )) && qmp shot "$SHOTS/00-boot-$i.png" >/dev/null 2>&1; then boot_frames=$((boot_frames + 1)); fi
  pause 2
done
splash="$(python3 - "$SHOTS" <<'PY'
import glob, sys
from PIL import Image, ImageStat
for f in sorted(glob.glob(sys.argv[1] + "/00-boot-*.png"), key=lambda p: int(p.rsplit("-", 1)[1][:-4])):
    img = Image.open(f).convert("RGB")
    if sum(ImageStat.Stat(img.resize((64, 36))).mean) / 3 > 200:
        print(f.rsplit("/", 1)[1]); break
PY
)"
vm true || { echo "can't reach the VM over SSH. Is build/run.sh --headless running?"; exit 1; }
for _ in $(seq 1 30); do session 'pgrep -x qs' >/dev/null 2>&1 && break; pause 2; done
pause 4

echo "== boot"
if [[ -n "$splash" ]]; then ok "the boot screen showed up ($splash)"; else bad "never saw the boot screen (frames in out/smoke/00-boot-*.png)"; fi
check "the boot screen theme is Opaline" vm 'grep -qx "Theme=opaline" /etc/plymouth/plymouthd.conf'

echo "== session"
check "Hyprland is running" session 'pgrep -x Hyprland'
check "the shell (qs) is running" session 'pgrep -x qs'
errors="$(session 'cat $XDG_RUNTIME_DIR/quickshell/by-id/*/log.qslog 2>/dev/null | grep -aE "ERROR|caused by|TypeError|ReferenceError|is not defined|Cannot read" | sort -u | head -20')"
if [[ -n "$errors" ]]; then bad "shell log has errors:"; echo "$errors" | sed 's/^/      /'; else ok "shell log is clean"; fi
check "Hyprland got the cursor theme" session 'tr "\0" "\n" < /proc/$(pgrep -x Hyprland)/environ | grep -qx XCURSOR_THEME=Opaline-Delta'
# ask EGL directly rather than trusting opaline-apply, which is what we're testing
lite_expected="$(session 'eglinfo -B -p gbm 2>/dev/null | grep -i "renderer:" | grep -qviE "llvmpipe|softpipe|swrast|lavapipe" && echo 0 || echo 1')"
check "low-power mode matches the hardware (expect $lite_expected)" session "tr '\\0' '\\n' < /proc/\$(pgrep -x qs)/environ | grep -qx OPALINE_LITE=$lite_expected"
check "the delta cursor theme is installed" session 'test -f /usr/share/icons/Opaline-Delta/cursors/left_ptr && test -f /usr/share/icons/Opaline-Delta/cursors/text && ! grep -q Inherits /usr/share/icons/Opaline-Delta/index.theme'
check "VMs draw the cursor in software (so it shows up)" session 'grep -q "vm = true" ~/.config/opaline/hypr/state.lua'
check "the session target is up (portals, auto-lock, admin prompts hang off it)" session 'systemctl --user is-active -q opaline-session.target'
check "auto-lock (hypridle) is running" session 'systemctl --user is-active -q hypridle.service'
check "the sound theme is installed and chosen" session 'test -f /usr/share/sounds/opaline/stereo/desktop-login.wav && [ "$(gsettings get org.gnome.desktop.sound theme-name)" = "'"'"'opaline'"'"'" ]'
check "opaline-sound knows its sounds" session 'opaline-sound --help >/dev/null && ! opaline-sound no-such-sound 2>/dev/null'
check "state.lua was written" session 'grep -q autoArrange ~/.config/opaline/hypr/state.lua'
scheme="$(session 'gdbus call --session --dest org.freedesktop.portal.Desktop --object-path /org/freedesktop/portal/desktop --method org.freedesktop.portal.Settings.ReadOne org.freedesktop.appearance color-scheme 2>&1')"
if [[ "$scheme" == *"uint32 2"* ]]; then ok "apps are told to use light mode (portal: $scheme)"; else bad "portal color-scheme should be light (2), got: $scheme"; fi
failed_units="$(session 'systemctl --user --failed --no-legend --plain | cut -d" " -f1')"
if [[ -n "$failed_units" ]]; then bad "failed user services: $(echo $failed_units)"; else ok "no failed user services"; fi

echo "== desktop"
qmp move 960 600
pause 2
shot 01-desktop
# a close look at the pointer, to check it's the delta and not a default arrow
python3 -c "from PIL import Image; Image.open('$SHOTS/01-desktop.png').crop((930, 570, 1010, 650)).resize((320, 320), Image.NEAREST).save('$SHOTS/01-cursor-zoom.png')" 2>/dev/null \
  && echo "  shot: out/smoke/01-cursor-zoom.png"
# the delta is navy; a fallback arrow (Hyprland's or Adwaita's) is pure black
if python3 - "$SHOTS/01-desktop.png" <<'PY'
import sys
from PIL import Image
img = Image.open(sys.argv[1]).convert("RGB").crop((958, 598, 984, 628))
pixels = [img.getpixel((x, y)) for x in range(img.width) for y in range(img.height)]
dark = [p for p in pixels if sum(p) < 220]
sys.exit(0 if len(dark) > 20 and sum(b - r for r, g, b in dark) / len(dark) > 8 else 1)
PY
then ok "the pointer on screen is the delta"; else bad "the pointer on screen isn't the delta (see 01-cursor-zoom.png)"; fi

echo "== app grid"
session 'qs -p /usr/share/opaline/shell ipc --any-display call grid toggle'
pause 2
shot 02-grid
qmp type "calc"
pause 1
shot 03-grid-search
qmp key esc
pause 1

echo "== notification"
session 'notify-send -a Network -i opaline:wifi "Connected to Morning Glory" "You are online. Signal is strong."'
pause 2
shot 04-toast

echo "== settings"
session 'qs -p /usr/share/opaline/shell ipc --any-display call settings open'
pause 2
shot 05-settings
session 'qs -p /usr/share/opaline/shell ipc --any-display call settings close'
# let the closing spring settle first; until it has, the panel still owns the edge
pause 3

echo "== edge pull"
# rest against the edge first, the way a hand would, so the bubble wakes up
qmp move 1900 540
pause 0.4
qmp move 1919 540
pause 0.6
qmp drag 1919 540 1560 520 700
pause 2
shot 06-edge-pull
session 'qs -p /usr/share/opaline/shell ipc --any-display call settings close'
pause 1

echo "== accent"
session 'jq ".accent = \"#e3266f\"" ~/.config/opaline/settings.json > /tmp/s.json && mv /tmp/s.json ~/.config/opaline/settings.json'
pause 2
check "accent reached GTK" session 'grep -q e3266f ~/.config/gtk-4.0/opaline.css'
check "nearest named accent is pink" session '[ "$(gsettings get org.gnome.desktop.interface accent-color)" = "'"'"'pink'"'"'" ]'

echo "== windows and auto-arrange"
session 'hyprctl dispatch "hl.dsp.exec_cmd(\"gnome-calculator\")"; hyprctl dispatch "hl.dsp.exec_cmd(\"nautilus --new-window\")"'
pause 6
shot 07-windows-floating
check "windows float by default" session 'hyprctl clients -j | jq -e "[.[] | select(.mapped)] | length > 0 and all(.floating)"'
session 'jq ".autoArrange = true" ~/.config/opaline/settings.json > /tmp/s.json && mv /tmp/s.json ~/.config/opaline/settings.json'
pause 4
shot 08-windows-arranged
check "auto-arrange tiles open windows" session 'hyprctl clients -j | jq -e "[.[] | select(.mapped)] | all(.floating | not)"'
session 'jq ".autoArrange = false | .accent = \"#1f7aec\"" ~/.config/opaline/settings.json > /tmp/s.json && mv /tmp/s.json ~/.config/opaline/settings.json'
pause 3
check "turning it off floats them again" session 'hyprctl clients -j | jq -e "[.[] | select(.mapped)] | all(.floating)"'

echo "== settings pages"
ipc() { session "qs -p /usr/share/opaline/shell ipc --any-display call $*"; }
n=20
for page in wifi bluetooth notifications display power accounts printers updates shortcuts; do
  ipc settings page "$page"
  pause 1.5
  shot "$n-settings-$page"
  n=$((n + 1))
done
ipc settings close
pause 2

echo "== dark mode"
session 'jq ".appearance = \"dark\"" ~/.config/opaline/settings.json > /tmp/s.json && mv /tmp/s.json ~/.config/opaline/settings.json'
pause 3
ipc settings open
pause 2
shot 30-dark
ipc settings close
scheme="$(session 'gdbus call --session --dest org.freedesktop.portal.Desktop --object-path /org/freedesktop/portal/desktop --method org.freedesktop.portal.Settings.ReadOne org.freedesktop.appearance color-scheme 2>&1')"
if [[ "$scheme" == *"uint32 1"* ]]; then ok "dark mode reaches apps (portal: $scheme)"; else bad "portal color-scheme should be dark (1), got: $scheme"; fi
check "GTK 3 apps get the dark theme" session '[ "$(gsettings get org.gnome.desktop.interface gtk-theme)" = "'"'"'adw-gtk3-dark'"'"'" ]'
session 'jq ".appearance = \"light\"" ~/.config/opaline/settings.json > /tmp/s.json && mv /tmp/s.json ~/.config/opaline/settings.json'
pause 3
check "and back to light" session '[ "$(gsettings get org.gnome.desktop.interface color-scheme)" = "'"'"'prefer-light'"'"'" ]'

echo "== background services"
check "clipboard history is running" session 'systemctl --user is-active -q opaline-clipboard.service'
check "Night Light's filter is running" session 'systemctl --user is-active -q opaline-nightlight.service'
check "lock and sleep timers were written" session 'head -1 ~/.config/hypr/hypridle.conf | grep -q "written by opaline-apply" && grep -q "timeout = 600" ~/.config/hypr/hypridle.conf'
check "the update status is known" vm 'jq -e ".state" /var/lib/opaline/update-status.json'
check "bootc won't restart the computer by itself" vm '[ "$(systemctl is-enabled bootc-fetch-apply-updates.timer 2>&1)" = masked ]'
check "printing is ready" vm 'systemctl is-enabled -q cups.socket'

echo "== clipboard history"
# wl-copy stays around to serve the clipboard; detach it or SSH waits on it forever
session 'setsid -f wl-copy "smoke test clipboard" </dev/null >/dev/null 2>&1'
pause 1
check "copied text lands in the history" session 'cliphist list | grep -q "smoke test clipboard"'
ipc clipboard toggle
pause 1.5
shot 31-clipboard
qmp key esc
pause 1

echo "== emoji"
ipc emoji toggle
pause 1.5
shot 32-emoji
qmp type "rocket"
pause 1
shot 33-emoji-search
qmp key esc
pause 1

echo "== alt+tab"
before="$(session 'hyprctl activewindow -j | jq -r .address')"
ipc switcher next
pause 1
shot 34-switcher
ipc switcher commit
pause 1
after="$(session 'hyprctl activewindow -j | jq -r .address')"
if [[ -n "$before" && "$before" != "$after" ]]; then ok "alt+tab switched windows"; else bad "alt+tab didn't switch windows ($before -> $after)"; fi
qmp key alt+tab
pause 1.5
back="$(session 'hyprctl activewindow -j | jq -r .address')"
if [[ "$back" == "$before" ]]; then ok "a quick alt+tab tap flips back"; else bad "a quick alt+tab tap should flip back ($after -> $back)"; fi

echo "== admin password prompt"
# a fresh name each run, since the file's made by root and can't be cleaned up as tester
marker="/var/tmp/opaline-polkit-$(date +%s)"
session "hyprctl dispatch 'hl.dsp.exec_cmd(\"pkexec touch $marker\")'"
pause 3
shot 35-polkit
qmp type "glass"
qmp key ret
pause 3
check "the glass prompt took the password" vm "test -e $marker"

echo "== lock"
session 'qs -p /usr/share/opaline/shell ipc --any-display call lock lock'
pause 3
shot 09-lock
check "the lock engaged" session '[ "$(qs -p /usr/share/opaline/shell ipc --any-display call lock locked)" = true ]'
qmp type "wrong"
qmp key ret
pause 4
shot 10-lock-wrong
qmp type "glass"
qmp key ret
pause 4
shot 11-unlocked
check "unlocking with the right password works" session '[ "$(qs -p /usr/share/opaline/shell ipc --any-display call lock locked)" = false ]'

echo "== log out, then back in through the login screen"
session 'hyprctl dispatch "hl.dsp.exit()"' >/dev/null 2>&1
for _ in $(seq 1 30); do vm 'pgrep -u greetd -x qs' >/dev/null 2>&1 && break; pause 2; done
pause 6
shot 12-login
check "the login screen is up" vm 'pgrep -u greetd -x qs'
qmp type "glass"
qmp key ret
for _ in $(seq 1 30); do vm 'pgrep -u tester -x Hyprland' >/dev/null 2>&1 && break; pause 2; done
pause 8
shot 13-logged-back-in
check "logging in from the login screen opens the desktop" vm 'pgrep -u tester -x Hyprland && ! pgrep -u greetd -x qs'

echo
if (( failed )); then echo "smoke test found problems"; exit 1; fi
echo "smoke test passed"
