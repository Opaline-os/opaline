#!/usr/bin/env python3
"""Draws the default wallpaper, "swell": one soft ribbon of light rising across
a pale sky, crossed by a few hairline curves.

A straight port of the canvas code in mockup/desktop-light.html, so the
desktop matches the mockup. Coordinates are in 1920x1080 design units and
scaled up to the output size.

    python3 wallpaper.py out.png [width height] [palette]

Palettes: swell (the blue default), coral, mint, graphite. Same light, same
curves; only the colours change. Each has a night version for dark mode
(swell-dark and so on): a deep sky with the same ribbon glowing through it,
rather than the day picture with the lights turned down.
"""

import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

DESIGN_W, DESIGN_H = 1920, 1080

# sky behind it all, the wide soft swell, the main ribbon, its bright crest,
# and the faint counter-glow in the corner
PALETTES = {
    "swell": dict(
        sky=["#f3f6f9", "#e7edf3", "#dde6ef"],
        wide=["#9fe7f3", "#4fb3f7", "#a8d8ff"],
        main=["#64d6ec", "#1f8df0", "#3aa6f7", "#9ad3ff"],
        crest=["#d8fbff", "#bfe6ff", "#ffffff"],
        glow="#ffe6cf",
    ),
    "coral": dict(
        sky=["#f8f4f2", "#f2eae7", "#ebe0dd"],
        wide=["#ffd9c2", "#ff9f80", "#ffc7b8"],
        main=["#ffc49a", "#f0645a", "#ff8f7a", "#ffd0c2"],
        crest=["#fff1e6", "#ffe0d6", "#ffffff"],
        glow="#ffe1ec",
    ),
    "mint": dict(
        sky=["#f2f7f5", "#e6efec", "#dbe8e4"],
        wide=["#b8f2dc", "#4fcfa5", "#a8eedb"],
        main=["#7ee8c4", "#14a37f", "#3cc49c", "#a6f0d8"],
        crest=["#e4fff5", "#c6f5e5", "#ffffff"],
        glow="#fff2c9",
    ),
    "graphite": dict(
        sky=["#f1f2f4", "#e5e7eb", "#d9dce2"],
        wide=["#c9ced8", "#8b94a6", "#c3c9d4"],
        main=["#b4bcc9", "#4c5668", "#77829a", "#c7ced9"],
        crest=["#ffffff", "#e8ebf0", "#ffffff"],
        glow="#ffe9d6",
    ),
    # night: the sky goes deep, the ribbon keeps its colour and glows
    "swell-dark": dict(
        sky=["#0c121c", "#101a28", "#152235"],
        wide=["#0b4a66", "#145da8", "#1d4f8c"],
        main=["#17a0c2", "#1f7aec", "#2c8cf0", "#57b0ff"],
        crest=["#8be6ff", "#62bcff", "#d6f1ff"],
        glow="#3b2d52",
        night=True,
    ),
    "coral-dark": dict(
        sky=["#160f12", "#1d1418", "#251a1f"],
        wide=["#6a2e2a", "#a8433d", "#7a3433"],
        main=["#e07a56", "#e5484d", "#f06c5e", "#ff9f8a"],
        crest=["#ffc7a8", "#ffab98", "#ffe6dc"],
        glow="#3d2440",
        night=True,
    ),
    "mint-dark": dict(
        sky=["#0b1413", "#0f1b19", "#142320"],
        wide=["#0f5446", "#138065", "#125c4c"],
        main=["#2fc79a", "#14a37f", "#26b58e", "#6fe3bd"],
        crest=["#a8f5dc", "#7fe8c6", "#dcfff2"],
        glow="#1d3340",
        night=True,
    ),
    "graphite-dark": dict(
        sky=["#101215", "#15181d", "#1b1f26"],
        wide=["#3a414e", "#566074", "#414a5a"],
        main=["#7b869a", "#5b6678", "#8792a6", "#b3bccb"],
        crest=["#e4e8ef", "#c9d0db", "#ffffff"],
        glow="#2e2a3a",
        night=True,
    ),
}


def hex_rgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i : i + 2], 16) for i in (0, 2, 4)], dtype=np.float32)


def cubic(p0, p1, p2, p3, steps=160):
    t = np.linspace(0, 1, steps)[:, None]
    p0, p1, p2, p3 = (np.array(p, dtype=np.float32) for p in (p0, p1, p2, p3))
    return (1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t**2 * p2 + t**3 * p3


def linear_gradient(w, h, start, end, stops, scale):
    """Canvas-style linear gradient: colour by projection onto start->end."""
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    sx, sy = start[0] * scale, start[1] * scale
    vx, vy = (end[0] - start[0]) * scale, (end[1] - start[1]) * scale
    t = ((xs - sx) * vx + (ys - sy) * vy) / (vx * vx + vy * vy)
    t = np.clip(t, 0, 1)
    offsets = np.array([o for o, _ in stops], dtype=np.float32)
    colours = np.stack([hex_rgb(c) for _, c in stops])
    out = np.empty((h, w, 3), dtype=np.float32)
    for ch in range(3):
        out[..., ch] = np.interp(t, offsets, colours[:, ch])
    return out


def stroke_mask(w, h, segments, width, scale, supersample=1):
    """A white-on-black mask of a round-capped polyline."""
    ss = supersample
    img = Image.new("L", (w * ss, h * ss), 0)
    d = ImageDraw.Draw(img)
    pts = np.concatenate(segments) * scale * ss
    flat = [tuple(p) for p in pts]
    lw = max(1, round(width * scale * ss))
    d.line(flat, fill=255, width=lw, joint="curve")
    r = lw / 2
    for x, y in (flat[0], flat[-1]):
        d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    if ss > 1:
        img = img.resize((w, h), Image.LANCZOS)
    return img


def blur(mask, sigma):
    return np.asarray(mask.filter(ImageFilter.GaussianBlur(sigma)), dtype=np.float32) / 255.0


def over(base, colour, alpha):
    a = alpha[..., None]
    return base * (1 - a) + colour * a


def draw(w, h, palette="swell"):
    s = w / DESIGN_W
    p = PALETTES[palette]
    # at night the bright bits are lights in the dark, so they're dialled down
    # or they'd glare; the hairlines become faint starlight
    night = p.get("night", False)
    crest_alpha, glow_alpha, line_dim = (0.4, 0.5, 0.32) if night else (0.55, 0.35, 1.0)

    img = linear_gradient(w, h, (0, 0), (DESIGN_W * 0.3, DESIGN_H), list(zip((0, 0.6, 1), p["sky"])), s)

    def swell(sigma, width, alpha, stops, dy=0.0):
        path = [
            cubic((-200, 1020 + dy), (520, 980 + dy), (760, 420 + dy), (1180, 470 + dy)),
            cubic((1180, 470 + dy), (1520, 510 + dy), (1700, 260 + dy), (2150, 140 + dy)),
        ]
        m = blur(stroke_mask(w, h, path, width, s), sigma * s)
        colour = linear_gradient(w, h, (200, 900), (1700, 200), stops, s)
        return over(img, colour, m * alpha)

    img = swell(120, 420, 0.55, list(zip((0, 0.5, 1), p["wide"])))
    img = swell(60, 190, 0.85, list(zip((0, 0.45, 0.8, 1), p["main"])))
    img = swell(24, 46, crest_alpha, list(zip((0, 0.5, 1), p["crest"])), dy=-40)

    # a faint warm counter-glow so the white isn't clinical
    glow = Image.new("L", (w, h), 0)
    gd = ImageDraw.Draw(glow)
    cx, cy, rx, ry, rot = 1560 * s, 860 * s, 420 * s, 220 * s, -0.3
    t = np.linspace(0, 2 * np.pi, 180)
    ex = cx + rx * np.cos(t) * np.cos(rot) - ry * np.sin(t) * np.sin(rot)
    ey = cy + rx * np.cos(t) * np.sin(rot) + ry * np.sin(t) * np.cos(rot)
    gd.polygon(list(zip(ex, ey)), fill=255)
    img = over(img, hex_rgb(p["glow"]), blur(glow, 140 * s) * glow_alpha)

    # hairline orbits, drawn at 2x and scaled down so they stay smooth
    white = np.array([255, 255, 255], dtype=np.float32)
    for alpha, width, curve in (
        (0.9, 1.4, ((-50, 640), (500, 760), (1100, 330), (1980, 300))),
        (0.63, 1.1, ((720, 1100), (820, 640), (1180, 260), (1600, -40))),
        (0.405, 1.1, ((-40, 210), (600, 140), (1200, 520), (1980, 760))),
    ):
        m = np.asarray(stroke_mask(w, h, [cubic(*curve, steps=400)], width, s, supersample=2), dtype=np.float32) / 255.0
        img = over(img, white, m * alpha * line_dim)

    # fine grain so the gradients never band
    rng = np.random.default_rng(7)
    img += (rng.random((h, w, 1), dtype=np.float32) - 0.5) * 7

    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")


def main():
    args = sys.argv[1:]
    palette = args.pop() if len(args) in (2, 4) and args[-1] in PALETTES else "swell"
    if len(args) not in (1, 3):
        sys.exit(__doc__)
    w, h = (int(args[1]), int(args[2])) if len(args) == 3 else (3840, 2160)
    draw(w, h, palette).save(args[0], optimize=True)


if __name__ == "__main__":
    main()
