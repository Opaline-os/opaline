#!/usr/bin/env python3
"""Builds the "Opaline-Delta" cursor theme: a very rounded delta pointer and
matching shapes for everything else, written as SVG and baked to XCursor.

    python3 cursors.py OUT_THEME_DIR [--preview preview.png]

Needs rsvg-convert (librsvg2-tools) and xcursorgen on PATH.
"""

import math
import os
import shutil
import subprocess
import sys
import tempfile

INK = "#16202b"
EDGE = "#ffffff"
ACCENT = "#1f7aec"
DANGER = "#e5484d"

# XCursor nominal sizes. The drawing grid is 32 units, rendered at size*4/3 px
# so a "24" cursor is the size people expect.
SIZES = (16, 20, 24, 28, 32, 40, 48, 56, 64, 72, 80, 96)
GRID = 32


def rounded_polygon(points, radii):
    """SVG path through points with every corner swapped for a soft curve.
    Each corner is cut back by its radius along both edges and bridged with a
    cubic, which gives the squircle-ish corners rather than plain arcs."""
    n = len(points)
    path = []
    for i in range(n):
        prev, cur, nxt = points[i - 1], points[i], points[(i + 1) % n]
        r = radii[i] if isinstance(radii, (list, tuple)) else radii

        def toward(a, b, dist):
            dx, dy = b[0] - a[0], b[1] - a[1]
            length = math.hypot(dx, dy)
            dist = min(dist, length / 2.01)
            return (a[0] + dx / length * dist, a[1] + dy / length * dist)

        p_in = toward(cur, prev, r)
        p_out = toward(cur, nxt, r)
        c1 = (p_in[0] + (cur[0] - p_in[0]) * 0.86, p_in[1] + (cur[1] - p_in[1]) * 0.86)
        c2 = (p_out[0] + (cur[0] - p_out[0]) * 0.86, p_out[1] + (cur[1] - p_out[1]) * 0.86)
        path.append(("L" if path else "M") + f"{p_in[0]:.2f} {p_in[1]:.2f}")
        path.append(f"C{c1[0]:.2f} {c1[1]:.2f} {c2[0]:.2f} {c2[1]:.2f} {p_out[0]:.2f} {p_out[1]:.2f}")
    return " ".join(path) + "Z"


def svg(body, shadow=True):
    filt = (
        '<filter id="s" x="-30%" y="-30%" width="160%" height="160%">'
        '<feGaussianBlur in="SourceAlpha" stdDeviation="0.9"/><feOffset dy="0.8"/>'
        '<feComponentTransfer><feFuncA type="linear" slope="0.32"/></feComponentTransfer>'
        '<feMerge><feMergeNode/><feMergeNode in="SourceGraphic"/></feMerge></filter>'
    )
    g = f'<g filter="url(#s)">{body}</g>' if shadow else body
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {GRID} {GRID}"><defs>{filt}</defs>{g}</svg>'


def shape(d, fill=INK, edge=EDGE, edge_w=1.6):
    # stroke underneath the fill so the outline sits outside the shape
    return f'<path d="{d}" fill="none" stroke="{edge}" stroke-width="{edge_w * 2}" stroke-linejoin="round"/><path d="{d}" fill="{fill}"/>'


# The delta: tip at the hotspot, symmetric about the diagonal, very soft corners.
DELTA_PTS = [(5, 4), (25, 13), (14, 26)]
DELTA = rounded_polygon(DELTA_PTS, [3.2, 7.5, 7.5])
DELTA_HOT = (6, 5)


def double_arrow(angle):
    """A pill-shaped double-headed arrow through the centre, rotated."""
    head = [(16, 4.5), (22, 11.5), (10, 11.5)]
    tail = [(16, 27.5), (10, 20.5), (22, 20.5)]
    body = (
        shape(rounded_polygon(head, 2.6))
        + shape(rounded_polygon(tail, 2.6))
        + f'<rect x="14.2" y="10" width="3.6" height="12" rx="1.8" fill="{INK}"/>'
    )
    return f'<g transform="rotate({angle} 16 16)">{body}</g>'


def four_way():
    arrows = "".join(
        f'<g transform="rotate({a} 16 16)">{shape(rounded_polygon([(16, 3.5), (21, 9.5), (11, 9.5)], 2.4))}</g>' for a in (0, 90, 180, 270)
    )
    return arrows + f'<circle cx="16" cy="16" r="4.2" fill="{INK}" stroke="{EDGE}" stroke-width="1.6"/>'


def ibeam():
    d = "M11.5 5.5c2.3 0 3.6.6 4.5 1.8.9-1.2 2.2-1.8 4.5-1.8M11.5 26.5c2.3 0 3.6-.6 4.5-1.8.9 1.2 2.2 1.8 4.5 1.8M16 7.3v17.4"
    return (
        f'<path d="{d}" fill="none" stroke="{EDGE}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>'
        f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>'
    )


def crosshair():
    d = "M16 5v8M16 19v8M5 16h8M19 16h8"
    return (
        f'<path d="{d}" stroke="{EDGE}" stroke-width="4.6" stroke-linecap="round"/>'
        f'<path d="{d}" stroke="{INK}" stroke-width="2" stroke-linecap="round"/>'
        f'<circle cx="16" cy="16" r="1.6" fill="{INK}" stroke="{EDGE}" stroke-width="1"/>'
    )


def not_allowed():
    return (
        f'<circle cx="16" cy="16" r="10" fill="none" stroke="{EDGE}" stroke-width="6.4"/>'
        f'<circle cx="16" cy="16" r="10" fill="none" stroke="{DANGER}" stroke-width="3.2"/>'
        f'<path d="M9.2 9.2l13.6 13.6" stroke="{EDGE}" stroke-width="6.4" stroke-linecap="round"/>'
        f'<path d="M9.2 9.2l13.6 13.6" stroke="{DANGER}" stroke-width="3.2" stroke-linecap="round"/>'
    )


def spinner(phase, cx=16, cy=16, r=8.5, w=3.2):
    """A ring with a bright arc chasing round it."""
    a0 = phase * 2 * math.pi
    a1 = a0 + math.pi * 1.1
    x0, y0 = cx + r * math.cos(a0), cy + r * math.sin(a0)
    x1, y1 = cx + r * math.cos(a1), cy + r * math.sin(a1)
    return (
        f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="{EDGE}" stroke-width="{w + 3}"/>'
        f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="none" stroke="#c9d4df" stroke-width="{w}"/>'
        f'<path d="M{x0:.2f} {y0:.2f}A{r} {r} 0 1 1 {x1:.2f} {y1:.2f}" fill="none" stroke="{ACCENT}" stroke-width="{w}" stroke-linecap="round"/>'
    )


FRAMES = 12

# name -> (frames as svg strings, hotspot in grid units, frame delay ms)
CURSORS = {
    "default": ([svg(shape(DELTA))], DELTA_HOT, 0),
    "pointer": ([svg(shape(DELTA, fill=ACCENT))], DELTA_HOT, 0),
    "text": ([svg(ibeam())], (16, 16), 0),
    "crosshair": ([svg(crosshair(), shadow=False)], (16, 16), 0),
    "move": ([svg(four_way())], (16, 16), 0),
    "ew-resize": ([svg(double_arrow(90))], (16, 16), 0),
    "ns-resize": ([svg(double_arrow(0))], (16, 16), 0),
    "nwse-resize": ([svg(double_arrow(-45))], (16, 16), 0),
    "nesw-resize": ([svg(double_arrow(45))], (16, 16), 0),
    "not-allowed": ([svg(not_allowed())], (16, 16), 0),
    "wait": ([svg(spinner(i / FRAMES)) for i in range(FRAMES)], (16, 16), 60),
    "progress": (
        [svg(shape(rounded_polygon([(4, 3), (19, 10), (11, 19)], [2.6, 5.5, 5.5])) + spinner(i / FRAMES, 23, 23, 5.5, 2.6)) for i in range(FRAMES)],
        (5, 4),
        60,
    ),
}

# Every name apps ask for, pointed at one of ours.
ALIASES = {
    "default": "left_ptr arrow top_left_arrow context-menu alias copy help question_arrow whats_this dnd-copy dnd-link link vertical-text",
    "pointer": "hand1 hand2 pointing_hand",
    "text": "xterm ibeam",
    "crosshair": "cross tcross cell color-picker",
    "move": "fleur all-scroll grab grabbing openhand closedhand dnd-move size_all dnd-none",
    "ew-resize": "sb_h_double_arrow col-resize e-resize w-resize h_double_arrow size_hor left_side right_side split_h",
    "ns-resize": "sb_v_double_arrow row-resize n-resize s-resize v_double_arrow size_ver top_side bottom_side split_v",
    "nwse-resize": "se-resize nw-resize bd_double_arrow size_fdiag top_left_corner bottom_right_corner",
    "nesw-resize": "ne-resize sw-resize fd_double_arrow size_bdiag top_right_corner bottom_left_corner",
    "not-allowed": "crossed_circle no-drop forbidden circle dnd-no-drop pirate",
    "wait": "watch",
    "progress": "left_ptr_watch half-busy",
}


def render(svg_text, px, path):
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False) as f:
        f.write(svg_text)
    try:
        subprocess.run(["rsvg-convert", "-w", str(px), "-h", str(px), "-o", path, f.name], check=True)
    finally:
        os.unlink(f.name)


def build(theme_dir):
    cursors_dir = os.path.join(theme_dir, "cursors")
    os.makedirs(cursors_dir, exist_ok=True)
    work = tempfile.mkdtemp()
    try:
        for name, (frames, (hx, hy), delay) in CURSORS.items():
            lines = []
            for size in SIZES:
                px = round(size * 4 / 3)
                k = px / GRID
                for i, frame in enumerate(frames):
                    png = os.path.join(work, f"{name}-{size}-{i}.png")
                    render(frame, px, png)
                    line = f"{size} {round(hx * k)} {round(hy * k)} {png}"
                    lines.append(line + (f" {delay}" if delay else ""))
            cfg = os.path.join(work, name + ".cfg")
            with open(cfg, "w") as f:
                f.write("\n".join(lines) + "\n")
            subprocess.run(["xcursorgen", cfg, os.path.join(cursors_dir, name)], check=True)
            for alias in ALIASES.get(name, "").split():
                link = os.path.join(cursors_dir, alias)
                if os.path.lexists(link):
                    os.unlink(link)
                os.symlink(name, link)
    finally:
        shutil.rmtree(work)

    # No Inherits= on purpose: Hyprland loads inherited themes over this one,
    # which would swap the delta for someone else's arrow. Every shape is here.
    with open(os.path.join(theme_dir, "index.theme"), "w") as f:
        f.write("[Icon Theme]\nName=Opaline Delta\nComment=Soft, rounded delta cursors\n")


def preview(path):
    """A strip of every cursor at 64px on the wallpaper's sky colour, for eyeballing."""
    names = list(CURSORS)
    cell, pad = 96, 16
    sheet = f'<svg xmlns="http://www.w3.org/2000/svg" width="{len(names) * cell + pad * 2}" height="{cell + pad * 2}"><rect width="100%" height="100%" fill="#e9eef4"/>'
    for i, name in enumerate(names):
        body = CURSORS[name][0][len(CURSORS[name][0]) // 3]
        inner = body.split(">", 1)[1].rsplit("</svg>", 1)[0]
        sheet += f'<svg x="{pad + i * cell + 16}" y="{pad + 16}" width="64" height="64" viewBox="0 0 32 32">{inner}</svg>'
    sheet += "</svg>"
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False) as f:
        f.write(sheet)
    subprocess.run(["rsvg-convert", "-o", path, f.name], check=True)
    os.unlink(f.name)


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    build(sys.argv[1])
    if "--preview" in sys.argv:
        preview(sys.argv[sys.argv.index("--preview") + 1])
