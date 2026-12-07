#!/usr/bin/env python3
"""Draws the account pictures people can pick in setup and Settings: soft
gradient circles, each with a simple white motif.

    python3 avatars.py OUT_DIR       writes OUT_DIR/<name>.png at 256px
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

SIZE = 256
S = 4  # supersampling, for smooth edges
W = SIZE * S
# motifs draw into a mask: 255 is white, 0 cuts back out
WHITE = 255
CUT = 0


def gradient(top, bottom):
    y, x = np.mgrid[0:W, 0:W]
    t = np.clip((x * 0.35 + y * 0.65) / W, 0, 1)[..., None]
    rgb = np.array(top) + (np.array(bottom) - np.array(top)) * t
    alpha = np.full((W, W, 1), 255)
    return Image.fromarray(np.concatenate([rgb, alpha], axis=2).astype("uint8"), "RGBA")


def circle_mask():
    m = Image.new("L", (W, W), 0)
    ImageDraw.Draw(m).ellipse((0, 0, W - 1, W - 1), fill=255)
    return m


def u(v):
    """Motif coordinates are given on a 0..100 grid."""
    return v * W / 100


def stroke(d, points, width):
    d.line([(u(x), u(y)) for x, y in points], fill=WHITE, width=int(u(width)), joint="curve")
    r = u(width) / 2
    for x, y in (points[0], points[-1]):
        d.ellipse((u(x) - r, u(y) - r, u(x) + r, u(y) + r), fill=WHITE)


def wave(d):
    pts = [(22 + i, 52 + 9 * math.sin((i / 56) * 2 * math.pi)) for i in range(0, 57)]
    stroke(d, pts, 7)


def sun(d):
    d.ellipse((u(36), u(36), u(64), u(64)), fill=WHITE)
    for k in range(8):
        a = k * math.pi / 4
        stroke(d, [(50 + 21 * math.cos(a), 50 + 21 * math.sin(a)), (50 + 28 * math.cos(a), 50 + 28 * math.sin(a))], 5)


def moon(d):
    d.ellipse((u(28), u(26), u(72), u(70)), fill=WHITE)
    d.ellipse((u(40), u(18), u(82), u(60)), fill=CUT)


def leaf(d):
    # a lens between two points, bulging both ways, plus a stem and a vein
    ax, ay, bx, by = 32, 68, 74, 26
    nx, ny = (by - ay), -(bx - ax)
    length = math.hypot(nx, ny)
    nx, ny = nx / length, ny / length
    side = lambda sign: [(ax + (bx - ax) * t + sign * nx * 17 * math.sin(math.pi * t),
                          ay + (by - ay) * t + sign * ny * 17 * math.sin(math.pi * t))
                         for t in (i / 40 for i in range(41))]
    d.polygon([(u(x), u(y)) for x, y in side(1) + side(-1)[::-1]], fill=WHITE)
    stroke(d, [(24, 76), (38, 62)], 5)
    d.line([(u(38), u(62)), (u(64), u(36))], fill=CUT, width=int(u(2.4)))


def mountain(d):
    d.polygon([(u(18), u(72)), (u(42), u(36)), (u(56), u(56)), (u(64), u(46)), (u(82), u(72))], fill=WHITE)


def drop(d):
    d.ellipse((u(32), u(42), u(68), u(78)), fill=WHITE)
    d.polygon([(u(50), u(18)), (u(33.5), u(54)), (u(66.5), u(54))], fill=WHITE)


def star(d):
    pts = []
    for k in range(10):
        r = 30 if k % 2 == 0 else 13
        a = -math.pi / 2 + k * math.pi / 5
        pts.append((u(50 + r * math.cos(a)), u(52 + r * math.sin(a))))
    d.polygon(pts, fill=WHITE)


def cloud(d):
    for box in ((24, 46, 50, 72), (38, 32, 68, 62), (54, 44, 80, 70)):
        d.ellipse(tuple(u(v) for v in box), fill=WHITE)
    d.rounded_rectangle((u(24), u(56), u(80), u(72)), int(u(8)), fill=WHITE)


def note_(d):
    d.ellipse((u(28), u(58), u(48), u(74)), fill=WHITE)
    d.ellipse((u(52), u(52), u(72), u(68)), fill=WHITE)
    stroke(d, [(46, 66), (46, 30)], 5)
    stroke(d, [(70, 60), (70, 24)], 5)
    stroke(d, [(46, 31), (70, 25)], 7)


def spark(d):
    d.polygon([(u(50), u(18)), (u(57), u(43)), (u(82), u(50)), (u(57), u(57)),
               (u(50), u(82)), (u(43), u(57)), (u(18), u(50)), (u(43), u(43))], fill=WHITE)


def rings(d):
    for r, w in ((28, 5), (17, 5)):
        d.ellipse((u(50 - r), u(50 - r), u(50 + r), u(50 + r)), outline=WHITE, width=int(u(w)))
    d.ellipse((u(44), u(44), u(56), u(56)), fill=WHITE)


def paw(d):
    d.ellipse((u(34), u(48), u(66), u(76)), fill=WHITE)
    for x, y in ((28, 34), (42, 24), (58, 24), (72, 34)):
        d.ellipse((u(x - 7), u(y - 8), u(x + 7), u(y + 8)), fill=WHITE)


AVATARS = [
    ("wave", ((142, 212, 251), (61, 140, 240)), wave),
    ("sun", ((255, 214, 140), (247, 140, 86)), sun),
    ("moon", ((182, 166, 246), (96, 92, 214)), moon),
    ("leaf", ((166, 238, 196), (40, 170, 120)), leaf),
    ("mountain", ((160, 210, 230), (70, 130, 170)), mountain),
    ("drop", ((150, 230, 240), (40, 160, 200)), drop),
    ("star", ((255, 200, 220), (227, 38, 111)), star),
    ("cloud", ((200, 220, 255), (120, 150, 230)), cloud),
    ("note", ((255, 190, 160), (220, 90, 90)), note_),
    ("spark", ((250, 230, 150), (230, 170, 40)), spark),
    ("rings", ((210, 200, 250), (150, 110, 220)), rings),
    ("paw", ((230, 210, 190), (170, 120, 90)), paw),
]


def build(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    mask = circle_mask()
    for name, (top, bottom), draw in AVATARS:
        img = gradient(top, bottom)
        motif = Image.new("L", (W, W), 0)
        draw(ImageDraw.Draw(motif))
        img.paste((255, 255, 255, 255), (0, 0), motif.point(lambda v: v * 235 // 255))
        out = Image.new("RGBA", (W, W), (0, 0, 0, 0))
        out.paste(img, (0, 0), mask)
        out.resize((SIZE, SIZE), Image.LANCZOS).save(os.path.join(out_dir, name + ".png"))


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    build(sys.argv[1])
