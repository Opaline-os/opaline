#!/usr/bin/env python3
"""Draws the pictures the boot screen needs: the pebble, its shadow, and the
password field and dots for unlocking an encrypted disk.

    python3 bootsplash.py MARK_SVG OUT_DIR
"""
import os
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFilter

INK = (22, 32, 43)


def logo(mark_svg, out):
    subprocess.run(["rsvg-convert", "-w", "256", "-h", "256", "-o", out, mark_svg], check=True)


def shadow(out, w=256, h=64):
    """A soft oval of ink, the kind a hovering pebble casts on a light floor."""
    big = Image.new("L", (w, h), 0)
    ImageDraw.Draw(big).ellipse((w * 0.12, h * 0.28, w * 0.88, h * 0.72), fill=150)
    alpha = big.filter(ImageFilter.GaussianBlur(h * 0.14))
    img = Image.new("RGBA", (w, h), INK + (0,))
    img.putalpha(alpha)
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
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    mark, out_dir = sys.argv[1:]
    os.makedirs(out_dir, exist_ok=True)
    logo(mark, os.path.join(out_dir, "logo.png"))
    shadow(os.path.join(out_dir, "shadow.png"))
    field(os.path.join(out_dir, "field.png"))
    bullet(os.path.join(out_dir, "bullet.png"))
