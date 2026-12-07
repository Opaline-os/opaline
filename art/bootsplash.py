#!/usr/bin/env python3
"""Draws the pictures the boot screen needs: the logo's two panes (each on its
own so they can spin apart and snap back together), the "Opaline" under them,
and the password field and dots for unlocking an encrypted disk.

    python3 bootsplash.py MARK_SVG FONT OUT_DIR PANES_DIR

FONT is Plus Jakarta Sans (the variable one), the same face as the desktop.
PANES_DIR gets each pane as its own SVG too, for the shell's Panes.qml, which
plays the same animation in setup and the installer.
"""
import os
import subprocess
import sys
import xml.etree.ElementTree as ET

from PIL import Image, ImageDraw, ImageFont

INK = (22, 32, 43)


SVG = "http://www.w3.org/2000/svg"
# Each pane goes on a square this many logo units wide, centered on the pane,
# so it can turn all the way round without its corners getting cut off.
# opaline.script has the panes' centers; these come from the paths in mark.svg.
PANE_CANVAS = 184
PANES = {"a": (113, 103.5), "b": (144.5, 167)}
PANE_SCALE = 3  # pixels per logo unit; the boot screen scales down from here


def panes(mark_svg, out_dir, svg_dir):
    ET.register_namespace("", SVG)
    for pane, (cx, cy) in PANES.items():
        tree = ET.parse(mark_svg)
        root = tree.getroot()
        for group in root.findall(f"{{{SVG}}}g"):
            if group.get("id") != pane:
                root.remove(group)
        half = PANE_CANVAS / 2
        root.set("viewBox", f"{cx - half} {cy - half} {PANE_CANVAS} {PANE_CANVAS}")
        size = str(PANE_CANVAS * PANE_SCALE)
        root.set("width", size)
        root.set("height", size)
        svg = os.path.join(svg_dir, f"pane-{pane}.svg")
        tree.write(svg)
        subprocess.run(["rsvg-convert", "-o", os.path.join(out_dir, f"pane-{pane}.png"), svg], check=True)


def wordmark(font_path, out, size=160, weight=600):
    """The name under the logo. Drawn big; the boot screen scales it to the screen."""
    font = ImageFont.truetype(font_path, size)
    font.set_variation_by_axes([weight])
    left, top, right, bottom = font.getbbox("Opaline")
    pad = size // 10
    img = Image.new("RGBA", (right - left + 2 * pad, bottom - top + 2 * pad), INK + (0,))
    ImageDraw.Draw(img).text((pad - left, pad - top), "Opaline", font=font, fill=INK + (255,))
    img.save(out)


def field(out, w=600, h=92, radius=30):
    """The frosted password pill. Drawn at 2x and scaled down for smooth edges."""
    s = 2
    img = Image.new("RGBA", (w * s, h * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, w * s - 1, h * s - 1), radius * s, fill=(255, 255, 255, 200),
                        outline=(255, 255, 255, 245), width=3 * s)
    img.resize((w, h), Image.LANCZOS).save(out)


def bullet(out, size=28):
    s = 4
    img = Image.new("RGBA", (size * s, size * s), (0, 0, 0, 0))
    ImageDraw.Draw(img).ellipse((0, 0, size * s - 1, size * s - 1), fill=INK + (255,))
    img.resize((size, size), Image.LANCZOS).save(out)


if __name__ == "__main__":
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    mark, font, out_dir, svg_dir = sys.argv[1:]
    os.makedirs(out_dir, exist_ok=True)
    os.makedirs(svg_dir, exist_ok=True)
    panes(mark, out_dir, svg_dir)
    wordmark(font, os.path.join(out_dir, "wordmark.png"))
    field(os.path.join(out_dir, "field.png"))
    bullet(os.path.join(out_dir, "bullet.png"))
