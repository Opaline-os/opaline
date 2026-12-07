#!/usr/bin/env bash
# End-to-end check of first-time setup, on a throwaway test VM: deletes the
# tester account so the machine has nobody, then clicks through setup like a
# person would and checks the result. Screenshots go to out/smoke-setup/.
#
#   RUN_NAME=setup build/run.sh --headless && RUN_NAME=setup build/smoke-setup.sh
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SHOTS="$ROOT/out/smoke-setup"
mkdir -p "$SHOTS"
export RUN_NAME="${RUN_NAME:-setup}"
failed=0

vm() { "$ROOT/build/run.sh" --ssh "$@"; }
root() { RUN_USER=root "$ROOT/build/run.sh" --ssh "$@"; }
qmp() { "$ROOT/build/qmp.py" "$@"; }
shot() { qmp shot "$SHOTS/$1.png" >/dev/null && echo "  shot: out/smoke-setup/$1.png"; }
pause() { python3 -c "import time; time.sleep($1)"; }
ok() { echo "  ok: $*"; }
bad() { echo "  FAIL: $*"; failed=1; }
check() { local what="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$what"; else bad "$what"; fi; }

# The setup card is 620x600, centred on a 1920x1080 screen.
CARD_X=650 CARD_Y=240
continue_button() { qmp click $((CARD_X + 620 - 44 - 62)) $((CARD_Y + 600 - 28 - 22)); }

echo "== waiting for the VM"
for _ in $(seq 1 60); do vm true 2>/dev/null && break; pause 2; done
vm true || { echo "can't reach the VM. Is RUN_NAME=$RUN_NAME build/run.sh --headless running?"; exit 1; }

echo "== making it a computer nobody has set up"
vm 'echo glass | sudo -S -p "" install -D -m 600 ~/.ssh/authorized_keys /root/.ssh/authorized_keys' >/dev/null 2>&1
# a test image logs tester straight in; a real install boots into the setup
# account instead, so swap one for the other (greetd.run makes greetd think
# it's a fresh boot, which is when it starts that session)
root 'loginctl terminate-user tester; sleep 2; userdel -r tester
      sed -i "/^# test build: log straight in/,\$d" /etc/greetd/config.toml
      cat /usr/share/opaline/greetd/setup-session.toml >> /etc/greetd/config.toml
      rm -f /var/lib/opaline/setup-done /run/greetd.run; systemctl restart greetd' >/dev/null 2>&1
check "the tester account is gone" root '! getent passwd tester'
for _ in $(seq 1 40); do root 'pgrep -u opaline-setup -x qs' >/dev/null 2>&1 && break; pause 2; done
pause 8
shot 01-welcome
check "it boots into the setup account" root 'pgrep -u opaline-setup -x qs'
check "the setup account isn't on the login list" root '! opaline-accounts list | grep -q opaline-setup'

echo "== welcome"
qmp click 960 730
pause 3
shot 02-you

echo "== about you"
qmp type "Robin Hart"
qmp key ret
qmp key ret
qmp type "glass"
qmp key ret
qmp type "glass"
pause 1
shot 03-you-filled
qmp key ret
pause 3
shot 04-computer

echo "== this computer"
qmp click 960 464
qmp type "Chicago"
pause 2
qmp click 960 512
pause 1
shot 05-computer-filled
continue_button
pause 3
shot 06-look

echo "== make it yours"
# the pink swatch: seventh of nine across the card
qmp click $((CARD_X + 44 + 6 * (40 + (532 - 9 * 40) / 8) + 20)) $((CARD_Y + 60 + 61 + 22 + 20))
pause 2
shot 07-look-pink
continue_button
pause 4
shot 08-finishing

echo "== over to the login screen"
for _ in $(seq 1 30); do root 'pgrep -u greetd -x qs && ! pgrep -u opaline-setup -x Hyprland' >/dev/null 2>&1 && break; pause 2; done
pause 6
shot 09-login
check "setup hands over to the login screen" root 'pgrep -u greetd -x qs && ! pgrep -u opaline-setup -x Hyprland'
check "the login screen has Robin picked" root 'grep -qx robin /var/cache/opaline-greeter/last-user'
qmp type "glass"
qmp key ret

echo "== waiting for Robin's desktop"
for _ in $(seq 1 45); do root 'pgrep -u robin -x Hyprland' >/dev/null 2>&1 && break; pause 2; done
pause 10
shot 10-desktop

check "Robin's account exists" root 'getent passwd robin | grep -q "Robin Hart"'
check "Robin is an admin" root 'id -nG robin | grep -qw wheel'
# libcrypt's own crypt() reads the hash's scheme (Fedora uses yescrypt)
check "the password works" root 'h="$(getent shadow robin | cut -d: -f2)" python3 -I -c "
import ctypes, os, sys
c = ctypes.CDLL(\"libcrypt.so.2\"); c.crypt.restype = ctypes.c_char_p
h = os.environ[\"h\"].encode()
sys.exit(0 if c.crypt(b\"glass\", h) == h else 1)"'
check "the computer got its name" root '[ "$(hostname)" != "fedora" ] && hostname | grep -q "^robin-"'
check "the time zone is Chicago" root '[ "$(timedatectl show -p Timezone --value)" = America/Chicago ]'
check "the accent came along" root 'grep -qi e3266f /var/home/robin/.config/opaline/settings.json'
check "Robin has a picture" root 'test -s /var/lib/AccountsService/icons/robin'
check "setup won't run twice" root 'test -e /var/lib/opaline/setup-done'
check "the setup account can't do anything now" root '! su -s /bin/sh opaline-setup -c "pkexec --disable-internal-agent /usr/libexec/opaline/setup-finish </dev/null"'
check "Robin is on their desktop" root 'pgrep -u robin -x Hyprland && pgrep -u robin -x qs'

echo
if (( failed )); then echo "setup test found problems"; exit 1; fi
echo "setup test passed"
