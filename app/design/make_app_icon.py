#!/usr/bin/env python3
"""Builds the Arasiyal Seithi brand assets from the supplied illustration.

Run from the repo root:
    python3 app/design/make_app_icon.py

Source artwork:
    app/design/icon_source.png   (232x233 RGBA illustration; artist watermark kept)

Outputs (in app/assets/images/):
    app_icon.png                 1024x1024 RGB   legacy launcher / Play icon source
    app_icon_background.png      1024x1024 RGB   adaptive icon background layer
    app_icon_foreground.png      1024x1024 RGBA  adaptive icon foreground layer (transparent)
    play_store_icon_512.png      512x512 RGB     Play console / store listing icon
    splash_logo.png              768x768 RGBA    pre-Android-12 native splash
    splash_logo_android12.png    1152x1152 RGBA  Android 12+ native splash
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
DESIGN = ROOT / "app" / "design"
ASSETS = ROOT / "app" / "assets" / "images"
SOURCE = DESIGN / "icon_source.png"

S = 1024  # final icon size


def load_square_source() -> Image.Image:
    """Load the supplied illustration, centre-crop it to a square and upscale
    it with Lanczos + a gentle unsharp pass so the 232px source stays crisp."""
    src = Image.open(SOURCE).convert("RGB")
    w, h = src.size
    side = min(w, h)
    left = (w - side) // 2
    top = (h - side) // 2
    src = src.crop((left, top, left + side, top + side))
    upscaled = src.resize((S, S), Image.Resampling.LANCZOS)
    return upscaled.filter(ImageFilter.UnsharpMask(radius=2.2, percent=70, threshold=2))


def make_splash_logo(icon: Image.Image, canvas: int, box: int) -> Image.Image:
    """Rounded-square app mark centred on a transparent splash canvas."""
    out = Image.new("RGBA", (canvas, canvas), (0, 0, 0, 0))
    mark = icon.resize((box, box), Image.Resampling.LANCZOS).convert("RGBA")
    mask = Image.new("L", (box, box), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, box - 1, box - 1), radius=int(box * 0.24), fill=255
    )
    mark.putalpha(mask)
    out.alpha_composite(mark, ((canvas - box) // 2, (canvas - box) // 2))
    return out


def main() -> None:
    ASSETS.mkdir(parents=True, exist_ok=True)

    icon = load_square_source()

    # Full app mark (used by BrandMark in-app, legacy launcher icons and the
    # Play listing icon).
    icon.save(ASSETS / "app_icon.png", optimize=True)
    icon.resize((512, 512), Image.Resampling.LANCZOS).save(
        ASSETS / "play_store_icon_512.png", optimize=True
    )

    # Adaptive icon: the full-bleed illustration sits in the background layer
    # so launchers mask it to their icon shape; the foreground layer is
    # transparent (no extra artwork added or inset).
    icon.save(ASSETS / "app_icon_background.png", optimize=True)
    Image.new("RGBA", (S, S), (0, 0, 0, 0)).save(
        ASSETS / "app_icon_foreground.png", optimize=True
    )

    make_splash_logo(icon, 768, 640).save(ASSETS / "splash_logo.png", optimize=True)
    make_splash_logo(icon, 1152, 640).save(
        ASSETS / "splash_logo_android12.png", optimize=True
    )

    for name in (
        "app_icon.png",
        "app_icon_background.png",
        "app_icon_foreground.png",
        "play_store_icon_512.png",
        "splash_logo.png",
        "splash_logo_android12.png",
    ):
        print(f"wrote {ASSETS / name}")


if __name__ == "__main__":
    main()
