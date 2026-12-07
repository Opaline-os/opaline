#!/usr/bin/env python3
"""Pokes the test VM started by build/run.sh through QEMU's control socket.

    build/qmp.py shot out/shot.png        screenshot
    build/qmp.py move X Y                 move the pointer (screen pixels)
    build/qmp.py click X Y [right]
    build/qmp.py drag X1 Y1 X2 Y2 [ms]    press, glide, release
    build/qmp.py key meta_l               tap a key (QEMU key names, + for combos: meta_l+l)
    build/qmp.py type "hello"             type text (US layout; use \n for Enter)
"""

import json
import os
import socket
import sys
import time

# same default as build/run.sh (macOS caps socket paths at 104 bytes)
SOCK = os.environ.get("QMP_SOCK", f"/tmp/opaline-{os.getuid()}-{os.environ.get('RUN_NAME', 'run')}.qmp")
SCREEN = (1920, 1080)  # matches -device virtio-gpu-pci,xres,yres in run.sh


class Qmp:
    def __init__(self, path):
        self.s = socket.socket(socket.AF_UNIX)
        try:
            self.s.connect(path)
        except OSError as e:
            sys.exit(f"qmp.py: can't reach the VM at {path} ({e.strerror}). Is build/run.sh running?")
        self.f = self.s.makefile("rw")
        self.f.readline()  # greeting
        self.cmd("qmp_capabilities")

    def cmd(self, name, **args):
        self.f.write(json.dumps({"execute": name, "arguments": args}) + "\n")
        self.f.flush()
        while True:
            msg = json.loads(self.f.readline())
            if "event" in msg:
                continue
            if "error" in msg:
                sys.exit(f"qmp.py: {name} failed: {msg['error'].get('desc')}")
            return msg.get("return")

    def pointer(self, x, y):
        sx, sy = (round(v * 32767 / (d - 1)) for v, d in ((x, SCREEN[0]), (y, SCREEN[1])))
        self.cmd("input-send-event", events=[
            {"type": "abs", "data": {"axis": "x", "value": sx}},
            {"type": "abs", "data": {"axis": "y", "value": sy}},
        ])

    def button(self, down, which="left"):
        self.cmd("input-send-event", events=[{"type": "btn", "data": {"down": down, "button": which}}])


# US layout: character -> (qcode, needs shift)
KEYS = {" ": ("spc", False), "\n": ("ret", False), "\t": ("tab", False)}
for plain, shifted, code in (
    ("-", "_", "minus"), ("=", "+", "equal"), ("[", "{", "bracket_left"), ("]", "}", "bracket_right"),
    ("\\", "|", "backslash"), (";", ":", "semicolon"), ("'", '"', "apostrophe"), ("`", "~", "grave_accent"),
    (",", "<", "comma"), (".", ">", "dot"), ("/", "?", "slash"),
):
    KEYS[plain], KEYS[shifted] = (code, False), (code, True)
for digit, shifted in zip("1234567890", "!@#$%^&*()"):
    KEYS[digit], KEYS[shifted] = (digit, False), (digit, True)
for letter in "abcdefghijklmnopqrstuvwxyz":
    KEYS[letter], KEYS[letter.upper()] = (letter, False), (letter, True)


def keyspec(name):
    return {"type": "qcode", "data": name}


def main(argv):
    if len(argv) < 2:
        sys.exit(__doc__)
    q = Qmp(SOCK)
    op, rest = argv[1], argv[2:]

    if op == "shot":
        path = os.path.abspath(rest[0] if rest else "out/shot.png")
        q.cmd("screendump", filename=path, format="png")
        print(path)
    elif op == "move":
        q.pointer(float(rest[0]), float(rest[1]))
    elif op == "click":
        q.pointer(float(rest[0]), float(rest[1]))
        which = rest[2] if len(rest) > 2 else "left"
        q.button(True, which)
        time.sleep(0.05)
        q.button(False, which)
    elif op == "drag":
        x1, y1, x2, y2 = map(float, rest[:4])
        ms = float(rest[4]) if len(rest) > 4 else 400
        steps = max(2, int(ms / 16))
        q.pointer(x1, y1)
        time.sleep(0.15)
        q.button(True)
        for i in range(1, steps + 1):
            t = i / steps
            q.pointer(x1 + (x2 - x1) * t, y1 + (y2 - y1) * t)
            time.sleep(ms / 1000 / steps)
        time.sleep(0.05)
        q.button(False)
    elif op == "key":
        q.cmd("send-key", keys=[keyspec(k) for k in rest[0].split("+")])
    elif op == "type":
        for ch in rest[0]:
            if ch not in KEYS:
                sys.exit(f"qmp.py: don't know how to type {ch!r}")
            code, shift = KEYS[ch]
            q.cmd("send-key", keys=([keyspec("shift")] if shift else []) + [keyspec(code)])
            time.sleep(0.03)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv)
