#!/usr/bin/env python3
"""Draws the Opaline pebble for fastfetch: half-block characters in 24-bit
colour, so each character cell holds two pixels stacked on top of each other.

    python3 fastfetch_logo.py OUT_FILE [COLUMNS]

The outline is the logo's own path (shell/assets/mark.svg); the colours are
its gradient, rose and mint glows, plus a little light from the top left.
"""
import sys

import numpy as np

# the mark's outline, its S segments with the reflected control points written out
CURVES = [
    ((33, 5), (48.5, 6), (59, 16.5), (58.5, 32)),
    ((58.5, 32), (58, 47.5), (46, 59.5), (30.5, 59)),
    ((30.5, 59), (15, 58.5), (5, 47.5), (5.5, 31.5)),
    ((5.5, 31.5), (6, 15.5), (17.5, 4), (33, 5)),
]
# the highlight stroke: M16 26 c3.5-8 10-12.5 19-12.5
HIGHLIGHT = ((16, 26), (19.5, 18), (26, 13.5), (35, 13.5))
STOPS = [(0, "#e9fbff"), (0.36, "#8ed4fb"), (0.72, "#3d8cf0"), (1, "#b6a6f6")]
SS = 6  # samples per pixel, each way, for clean edges


def bezier(p, n):
    t = np.linspace(0, 1, n)[:, None]
    p0, p1, p2, p3 = (np.array(q, float) for q in p)
    return (1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t ** 2 * p2 + t ** 3 * p3


def inside(poly, x, y):
    """Even-odd point-in-polygon for a grid of points."""
    result = np.zeros(x.shape, bool)
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]
        xj, yj = poly[j]
        crosses = ((yi > y) != (yj > y)) & (x < (xj - xi) * (y - yi) / (yj - yi + 1e-12) + xi)
        result ^= crosses
        j = i
    return result


def hex_rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)


def gradient(t):
    t = np.clip(t, 0, 1)
    out = np.zeros(t.shape + (3,))
    for (a, ca), (b, cb) in zip(STOPS, STOPS[1:]):
        k = np.clip((t - a) / (b - a), 0, 1)[..., None]
        sel = ((t >= a) & (t <= b))[..., None]
        out = np.where(sel, hex_rgb(ca) * (1 - k) + hex_rgb(cb) * k, out)
    return out


def render(cols):
    rows = cols  # two pixels per character row and characters are about twice as tall as wide: a square
    outline = np.concatenate([bezier(c, 120) for c in CURVES])
    lo, hi = outline.min(0), outline.max(0)
    span = (hi - lo).max()

    # sample points in mark units
    py, px = np.mgrid[0:rows * SS, 0:cols * SS].astype(float)
    mx = lo[0] + (px + 0.5) / (cols * SS) * span
    my = lo[1] + (py + 0.5) / (rows * SS) * span
    cover = inside(outline, mx, my).astype(float)

    u, v = (mx - lo[0]) / span, (my - lo[1]) / span
    colour = gradient(((u - 0.18) * 0.64 + (v - 0.04) * 0.92) / (0.64 ** 2 + 0.92 ** 2))
    for (cx, cy, r, tint, a) in ((0.74, 0.72, 0.4, "#ffb8dc", 0.8), (0.24, 0.66, 0.32, "#a6f7dc", 0.7)):
        w = (np.clip(1 - np.hypot(u - cx, v - cy) / r, 0, 1) * a)[..., None]
        colour = colour * (1 - w) + hex_rgb(tint) * w
    # light from the top left, a touch of shade bottom right
    light = (0.5 - (u + v) / 2) * 0.35
    colour = np.clip(colour + light[..., None] * 255, 0, 255)
    # the highlight streak
    hl = bezier(HIGHLIGHT, 60)
    d = np.min(np.hypot(mx[..., None] - hl[:, 0], my[..., None] - hl[:, 1]), axis=-1)
    streak = (np.clip(1 - (d - 2.0) / 1.2, 0, 1) * 0.92)[..., None]
    colour = colour * (1 - streak) + 255 * streak
    # and the sparkle, bottom right
    dot = (np.clip(1 - (np.hypot(mx - 44.5, my - 44) - 2.2) / 1.0, 0, 1) * 0.9)[..., None]
    colour = colour * (1 - dot) + 255 * dot

    # down to pixels: average colour where covered, and how much is covered
    def pool(a):
        return a.reshape(rows, SS, cols, SS, *a.shape[2:]).mean((1, 3))
    cov = pool(cover)
    col = pool(colour * cover[..., None]) / np.maximum(cov, 1e-6)[..., None]
    on = cov > 0.45
    # a lone pixel sticking out of the edge reads as a smudge; drop it
    padded = np.pad(on, 1)
    neighbours = padded[:-2, 1:-1].astype(int) + padded[2:, 1:-1] + padded[1:-1, :-2] + padded[1:-1, 2:]
    on &= neighbours >= 2
    return on, col.round().astype(int)


def esc(kind, rgb):
    return f"\033[{kind};2;{rgb[0]};{rgb[1]};{rgb[2]}m"


def to_text(on, col):
    lines = []
    for r in range(0, on.shape[0], 2):
        line = ""
        for c in range(on.shape[1]):
            top, bottom = on[r, c], on[r + 1, c]
            if top and bottom:
                line += esc(38, col[r, c]) + esc(48, col[r + 1, c]) + "▀\033[0m"
            elif top:
                line += esc(38, col[r, c]) + "▀\033[0m"
            elif bottom:
                line += esc(38, col[r + 1, c]) + "▄\033[0m"
            else:
                line += " "
        lines.append(line.rstrip(" ") if line.strip() else "")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__)
    cols = int(sys.argv[2]) if len(sys.argv) == 3 else 30
    on, col = render(cols)
    with open(sys.argv[1], "w") as f:
        f.write(to_text(on, col))
