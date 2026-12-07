#!/usr/bin/env bash
# First-time setup, the way a brand new computer shows it. The built image
# comes with a test account (tester / glass); this boots it, deletes that
# account, and so leaves a computer with nobody on it, which starts at setup.
#
#   build/oobe.sh         open it in a QEMU window (close the window to stop it)
#   build/oobe.sh --utm   make a fresh disk like that and put it in UTM (GPU, smoother)
#
# Runs as its own instance (RUN_NAME=oobe), so it doesn't touch build/run.sh's.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export RUN_NAME="${RUN_NAME:-oobe}" RUN_SSH_PORT="${RUN_SSH_PORT:-2225}"

vm() { "$ROOT/build/run.sh" --ssh "$@"; }
root() { RUN_USER=root "$ROOT/build/run.sh" --ssh "$@"; }
pid() { cat "$ROOT/out/$RUN_NAME.pid" 2>/dev/null; }

wait_for_ssh() {
  for _ in $(seq 1 90); do
    vm true 2>/dev/null && return 0
    kill -0 "$(pid)" 2>/dev/null || { echo "oobe.sh: the VM closed before it finished booting" >&2; exit 1; }
    sleep 2
  done
  echo "oobe.sh: the VM never answered on SSH (port $RUN_SSH_PORT)" >&2
  exit 1
}

# $1: what to do once nobody's left (restart the login screen, or shut down)
forget_tester() {
  vm 'echo glass | sudo -S -p "" install -D -m 600 ~/.ssh/authorized_keys /root/.ssh/authorized_keys' >/dev/null 2>&1
  # Test images log tester straight in (greetd's [initial_session]); with
  # tester gone that login would fail on every boot and leave the screen
  # black, so it's swapped for the first-time setup session a real install has.
  root "loginctl terminate-user tester 2>/dev/null; sleep 2; userdel -r tester &&
        sed -i '/^# test build: log straight in/,\$d' /etc/greetd/config.toml &&
        cat /usr/share/opaline/greetd/setup-session.toml >> /etc/greetd/config.toml &&
        rm -f /var/lib/opaline/setup-done /run/greetd.run" >/dev/null 2>&1 ||
    { echo "oobe.sh: couldn't reset the VM to a fresh computer" >&2; exit 1; }
  # a poweroff drops the SSH connection mid-command, so don't read its exit code
  root "$1" >/dev/null 2>&1 || true
}

if [[ "${1:-}" == --utm ]]; then
  fresh="$ROOT/out/oobe-fresh.qcow2"
  echo "oobe.sh: booting the image once, out of sight, to clear out the test account"
  "$ROOT/build/run.sh" --headless >/dev/null
  wait_for_ssh
  forget_tester "systemctl poweroff"
  for _ in $(seq 1 60); do kill -0 "$(pid)" 2>/dev/null || break; sleep 1; done
  kill -0 "$(pid)" 2>/dev/null && { echo "oobe.sh: the VM didn't shut down" >&2; "$ROOT/build/run.sh" --stop; exit 1; }
  rm -f "$ROOT/out/$RUN_NAME.pid"
  # run.sh's disk is a thin layer on top of the image; UTM wants one whole disk
  qemu-img convert -O qcow2 "$ROOT/out/$RUN_NAME.qcow2" "$fresh"
  rm -f "$ROOT/out/$RUN_NAME.qcow2"
  echo "This copy starts at first-time setup, like a brand new computer."
  UTM_DISK="$fresh" exec "$ROOT/build/utm.sh"
fi

"$ROOT/build/run.sh" &
qemu=$!
echo "oobe.sh: booting; the window shows the normal login screen for a moment, then setup"
sleep 3
wait_for_ssh
forget_tester "systemctl restart greetd"
echo "oobe.sh: setup is up. Close the window when you're done; nothing you do in it is kept."
wait "$qemu"
