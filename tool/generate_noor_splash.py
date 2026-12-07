#!/usr/bin/env python3
"""Compose Noor's approved mark and title within Android's circular splash safe area."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
CANVAS = 576  # 288 dp at xhdpi.
SAFE_RADIUS = 192  # 96 dp, without a dedicated icon background.
FONT = Path("/usr/share/fonts/truetype/dejavu")


def main():
    image = Image.new("RGBA", (CANVAS, CANVAS))
    with Image.open(ROOT / "assets/images/noor_mosque_roundel.webp") as source:
        mark = source.convert("RGBA").resize((240, 240), Image.Resampling.LANCZOS)
    image.alpha_composite(mark, (168, 122))
    draw = ImageDraw.Draw(image)
    draw.text((288, 375), "Noor", font=ImageFont.truetype(str(FONT / "DejaVuSans-Bold.ttf"), 47),
              fill="#F5DC9B", anchor="mt")
    draw.text((288, 421), "Prayer Times & Dua", font=ImageFont.truetype(str(FONT / "DejaVuSans.ttf"), 22),
              fill="#EDF2E7", anchor="mt")
    alpha = image.getchannel("A")
    radius_squared = max((x - 287.5)**2 + (y - 287.5)**2
                         for y in range(CANVAS) for x in range(CANVAS)
                         if alpha.getpixel((x, y)) > 32)
    if radius_squared >= SAFE_RADIUS**2:
        raise RuntimeError(f"Splash artwork outside Android mask: {radius_squared**0.5:.1f}px")
    image.save(ROOT / "android/app/src/main/res/drawable-xhdpi/noor_splash_mark.webp",
               lossless=True, method=6)


if __name__ == "__main__":
    main()
