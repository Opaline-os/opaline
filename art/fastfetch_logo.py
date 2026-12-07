#!/usr/bin/env python3
"""Draws the Opaline logo for fastfetch: half-block characters in 24-bit
colour, so each character cell holds two pixels stacked on top of each other.

    python3 fastfetch_logo.py MARK_SVG OUT_FILE [COLUMNS]

Shapes and colours come straight from the logo (shell/assets/mark.svg): each
pane's outline and gradient, and the tinted joint where they overlap. The thin
highlight lines are left out; at this size they're smaller than a pixel.
"""
import re
import sys
import xml.etree.ElementTree as ET

import numpy as np

SVG = "{http://www.w3.org/2000/svg}"
SS = 6  # samples per pixel, each way, for clean edges


def bezier(p, n):
    t = np.linspace(0, 1, n)[:, None]
    p0, p1, p2, p3 = (np.array(q, float) for q in p)
    return (1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t ** 2 * p2 + t ** 3 * p3


def outline(d):
    """Points along a path. The logo only uses absolute M, L, H, V, C and Z."""
    tokens = re.findall(r"[A-Za-z]|-?\d*\.?\d+(?:e-?\d+)?", d)
    points, cur, cmd, i = [], (0.0, 0.0), None, 0
    while i < len(tokens):
        if tokens[i].isalpha():
            cmd = tokens[i]
            i += 1
            if cmd in "Zz":
                continue
        if cmd not in "MLHVC":
            sys.exit(f"fastfetch_logo.py: the logo uses path command {cmd!r}, which this doesn't read yet")
        if cmd == "H":
            cur = (float(tokens[i]), cur[1]); i += 1; points.append(cur)
        elif cmd == "V":
            cur = (cur[0], float(tokens[i])); i += 1; points.append(cur)
        elif cmd == "C":
            c = [tuple(map(float, tokens[i + k:i + k + 2])) for k in (0, 2, 4)]
            points.extend(map(tuple, bezier((cur, *c), 12)[1:]))
            cur = c[2]; i += 6
        else:
            cur = (float(tokens[i]), float(tokens[i + 1])); i += 2; points.append(cur)
    return np.array(points)


def read_logo(path):
    """(outline, paint) for each filled shape, bottom to top, where paint is a
    gradient (x1, y1, x2, y2, stops) or a flat (colour, opacity)."""
    root = ET.parse(path).getroot()
    gradients = {}
    for g in root.iter(SVG + "linearGradient"):
        stops = [(float(s.get("offset", 0)), s.get("stop-color"), float(s.get("stop-opacity", 1)))
                 for s in g.iter(SVG + "stop")]
        gradients[g.get("id")] = tuple(float(g.get(k)) for k in ("x1", "y1", "x2", "y2")) + (stops,)
    shapes = []
    for group in root.findall(SVG + "g"):
        body = next(p for p in group.iter(SVG + "path") if p.get("fill"))
        fill = body.get("fill")
        if fill.startswith("url(#"):
            paint = gradients[fill[5:-1]]
        else:
            paint = (fill, float(body.get("fill-opacity", 1)))
        shapes.append((outline(body.get("d")), paint))
    return shapes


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


def paint_at(paint, x, y):
    """Colour and opacity of a paint at each sample point."""
    if len(paint) == 2:
        colour, opacity = paint
        return np.broadcast_to(hex_rgb(colour), x.shape + (3,)), np.full(x.shape, opacity)
    x1, y1, x2, y2, stops = paint
    dx, dy = x2 - x1, y2 - y1
    t = np.clip(((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy), 0, 1)
    rgb = np.zeros(t.shape + (3,))
    alpha = np.zeros(t.shape)
    for (a, ca, oa), (b, cb, ob) in zip(stops, stops[1:]):
        k = np.clip((t - a) / max(b - a, 1e-9), 0, 1)
        sel = (t >= a) & (t <= b)
        rgb = np.where(sel[..., None], hex_rgb(ca) * (1 - k[..., None]) + hex_rgb(cb) * k[..., None], rgb)
        alpha = np.where(sel, oa * (1 - k) + ob * k, alpha)
    return rgb, alpha


def render(mark, cols):
    rows = cols  # two pixels per character row and characters are about twice as tall as wide: a square
    shapes = read_logo(mark)
    every = np.concatenate([o for o, _ in shapes])
    lo, hi = every.min(0), every.max(0)
    span = (hi - lo).max()
    lo = lo - ((span - (hi - lo)) / 2)  # center the shorter side

    # sample points in logo units
    py, px = np.mgrid[0:rows * SS, 0:cols * SS].astype(float)
    mx = lo[0] + (px + 0.5) / (cols * SS) * span
    my = lo[1] + (py + 0.5) / (rows * SS) * span

    colour = np.zeros(mx.shape + (3,))
    cover = np.zeros(mx.shape)
    for shape, paint in shapes:
        inside_shape = inside(shape, mx, my)
        rgb, alpha = paint_at(paint, mx, my)
        a = (alpha * inside_shape)[..., None]
        colour = colour * (1 - a) + rgb * a
        cover = np.maximum(cover, inside_shape)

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
    if len(sys.argv) not in (3, 4):
        sys.exit(__doc__)
    cols = int(sys.argv[3]) if len(sys.argv) == 4 else 30
    on, col = render(sys.argv[1], cols)
    with open(sys.argv[2], "w") as f:
        f.write(to_text(on, col))
