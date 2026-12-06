#!/usr/bin/env python3
"""Regenerate Noor's shared badge and Android launcher assets (Inkscape + Pillow)."""

from pathlib import Path
import subprocess
import tempfile

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / "android/app/src/main/res"
MASTER = ROOT / "tool/noor_mosque_roundel.svg"
BACKGROUND = "#05261D"
DENSITIES = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}


def save(image, path):
    image.save(path, "WEBP", lossless=True, method=6)


def overlay_badge(badge, canvas, badge_side):
    offset = (canvas.width - badge_side) // 2
    badge = badge.resize((badge_side, badge_side), Image.Resampling.LANCZOS)
    canvas.alpha_composite(badge, (offset, offset))
    return canvas


with tempfile.TemporaryDirectory() as temporary:
    rendered = Path(temporary) / "roundel.png"
    subprocess.run(
        ["inkscape", str(MASTER), f"--export-filename={rendered}",
         "--export-width=768", "--export-height=768"], check=True)
    with Image.open(rendered) as source:
        master = source.convert("RGBA")

save(
    master.resize((384, 384), Image.Resampling.LANCZOS),
    ROOT / "assets/images/noor_mosque_roundel.webp",
)

# At 4 px per dp, 248 px = 62 dp, within Android's 66 dp safe circle.
adaptive = overlay_badge(master, Image.new("RGBA", (432, 432)), 248)
save(adaptive, RES / "drawable-nodpi/ic_launcher_v4_foreground.webp")

for density, side in DENSITIES.items():
    # Render masks at 4x for antialiased edges, then downsample once.
    large = side * 4
    for round_icon in (False, True):
        icon = Image.new("RGBA", (large, large))
        bounds = (2, 2, large - 3, large - 3)
        if round_icon:
            ImageDraw.Draw(icon).ellipse(bounds, fill=BACKGROUND)
        else:
            ImageDraw.Draw(icon).rounded_rectangle(
                bounds, radius=large // 5, fill=BACKGROUND
            )
        overlay_badge(master, icon, int(large * 0.88))
        suffix = "_round" if round_icon else ""
        save(
            icon.resize((side, side), Image.Resampling.LANCZOS),
            RES / f"mipmap-{density}/ic_launcher_v4{suffix}.webp",
        )
