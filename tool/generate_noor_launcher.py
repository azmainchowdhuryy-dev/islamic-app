#!/usr/bin/env python3
"""Generate launcher sizes from Noor's approved emblem; do not redraw the mark."""

from argparse import ArgumentParser
from collections import deque
from pathlib import Path

from PIL import Image, ImageDraw, ImageChops, ImageColor

ROOT = Path(__file__).resolve().parents[1]
RES = ROOT / "android/app/src/main/res"
MASTER = ROOT / "assets/images/noor_mosque_roundel.webp"
BACKGROUND_TOP = "#07553C"
BACKGROUND_BOTTOM = "#05291E"
DENSITIES = {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}


def save(image, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    image.save(path, "WEBP", lossless=True, method=6)


def prepare_original(path):
    """Drop only light neutral pixels connected to a corner (the PNG backing)."""
    image = Image.open(path).convert("RGBA")
    width, height = image.size
    if width != height:
        raise ValueError("Expected the approved square Noor emblem")
    pixels = image.load()
    pending = deque(((0, 0), (width - 1, 0), (0, height - 1), (width - 1, height - 1)))
    while pending:
        x, y = pending.popleft()
        if not (0 <= x < width and 0 <= y < height):
            continue
        r, g, b, a = pixels[x, y]
        if a != 0 and min(r, g, b) >= 135 and max(r, g, b) - min(r, g, b) <= 48:
            pixels[x, y] = (0, 0, 0, 0)
            pending.extend(((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)))
    return image.resize((512, 512), Image.Resampling.LANCZOS)


def background(side):
    top, bottom = (ImageColor.getrgb(color) for color in (BACKGROUND_TOP, BACKGROUND_BOTTOM))
    ramp = Image.new("RGB", (1, side))
    ramp.putdata([tuple(round(a + (b - a) * y / (side - 1))
                        for a, b in zip(top, bottom)) for y in range(side)])
    return ramp.resize((side, side)).convert("RGBA")


def overlay(art, canvas, side):
    offset = (canvas.width - side) // 2
    canvas.alpha_composite(art.resize((side, side), Image.Resampling.LANCZOS), (offset, offset))
    return canvas


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--original", type=Path, help="Replace the source from the approved PNG only")
    args = parser.parse_args()
    if args.original:
        save(prepare_original(args.original), MASTER)
    with Image.open(MASTER) as source:
        art = source.convert("RGBA")

    # 236px = 59dp in the 108dp layer. The gold motif stays inside the 66dp safe circle.
    save(overlay(art, Image.new("RGBA", (432, 432)), 236),
         RES / "drawable-nodpi/ic_launcher_v4_foreground.webp")
    # 288dp canvas with the full gold motif within the system icon mask.
    save(overlay(art, Image.new("RGBA", (576, 576)), 363),
         RES / "drawable-xhdpi/noor_splash_mark.webp")
    for density, side in DENSITIES.items():
        large = side * 4
        for is_round in (False, True):
            icon = background(large)
            mask = Image.new("L", (large, large))
            draw = ImageDraw.Draw(mask)
            bounds = (1, 1, large - 2, large - 2)
            if is_round:
                draw.ellipse(bounds, fill=255)
            else:
                draw.rounded_rectangle(bounds, radius=large // 5, fill=255)
            icon.putalpha(mask)
            rendered = overlay(art, Image.new("RGBA", icon.size), round(large * 0.89))
            rendered.putalpha(ImageChops.multiply(rendered.getchannel("A"), mask))
            icon.alpha_composite(rendered)
            suffix = "_round" if is_round else ""
            save(icon.resize((side, side), Image.Resampling.LANCZOS),
                 RES / f"mipmap-{density}/ic_launcher_v4{suffix}.webp")


if __name__ == "__main__":
    main()
