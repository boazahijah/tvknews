#!/usr/bin/env python3
"""Builds the original Arasiyal Seithi brand assets (no party symbols/figures).

Run from the repo root:
    python3 app/design/make_app_icon.py

Outputs (in app/assets/images/):
    app_icon.png                 1024x1024 RGB   legacy launcher / Play icon source
    app_icon_background.png      1024x1024 RGB   adaptive icon background layer
    app_icon_foreground.png      1024x1024 RGBA  adaptive icon foreground layer
    play_store_icon_512.png      512x512 RGB     Play console / store listing icon
    splash_logo.png              768x768 RGBA    pre-Android-12 native splash
    splash_logo_android12.png    1152x1152 RGBA  Android 12+ native splash

The mark is a fan of three clean news cards with a gold bookmark on a deep
red gradient — original artwork drawn here, with no faces, flags, elephants,
party symbols, government emblems or lettering.
"""

from __future__ import annotations

from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "app" / "assets" / "images"

S = 2048  # supersampled drawing canvas
R = 1024  # final icon size
K = S / 1024  # scale factor for the 1024-space geometry

RED = (193, 18, 31, 255)
DEEP = (61, 8, 16, 255)
GOLD = (255, 199, 44, 255)
GOLD_DEEP = (232, 166, 18, 255)
WHITE = (255, 255, 255, 255)
INK = (34, 22, 20, 255)
SOFT = (236, 224, 211, 255)


def lerp(a: tuple[int, ...], b: tuple[int, ...], t: float) -> tuple[int, ...]:
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(len(a)))


def build_background() -> Image.Image:
    """Red gradient, warm gold glow and two subtle golden rings."""
    # Compute the smooth gradient small, then upscale (fast and band-free).
    small = 512
    grad = Image.new("RGBA", (small, small), RED)
    px = grad.load()
    c1, c2, c3 = (204, 24, 37, 255), (162, 14, 28, 255), (110, 10, 22, 255)
    for y in range(small):
        for x in range(small):
            t = (x * 0.35 + y * 0.65) / small
            if t < 0.55:
                px[x, y] = lerp(c1, c2, t / 0.55)
            else:
                px[x, y] = lerp(c2, c3, (t - 0.55) / 0.45)
    bg = grad.resize((S, S), Image.Resampling.BICUBIC)

    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    cx, cy = S * 0.30, S * 0.22
    radius = S * 0.75
    for i in range(28, 0, -1):
        r = radius * i / 28
        alpha = int(60 * (1 - i / 28) ** 1.6)
        gd.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 199, 44, alpha))
    glow = glow.filter(ImageFilter.GaussianBlur(36 * K))
    bg = Image.alpha_composite(bg, glow)

    d = ImageDraw.Draw(bg)
    d.ellipse(
        (S * 0.58, -S * 0.22, S * 1.55, S * 0.75),
        outline=(255, 199, 44, 120),
        width=int(16 * K),
    )
    d.ellipse(
        (-S * 0.10, S * 0.62, S * 0.40, S * 1.12),
        outline=(255, 199, 44, 70),
        width=int(10 * K),
    )
    return bg


def card_layer(
    w: int,
    h: int,
    radius: int,
    fill: tuple[int, int, int, int],
    accent: tuple[int, int, int, int] | None = None,
    *,
    bookmark: bool = False,
    lines: bool = True,
) -> Image.Image:
    """One rounded news-card layer with a category pill, headline/summary bars
    and an optional gold bookmark ribbon."""
    pad = int(120 * K)
    layer = Image.new("RGBA", (w + pad * 2, h + pad * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    x0, y0, x1, y1 = pad, pad, pad + w, pad + h
    d.rounded_rectangle((x0, y0, x1, y1), radius=radius, fill=fill)

    if accent:
        inset = int(radius * 0.42)
        d.rounded_rectangle(
            (x0 + inset, y0 + inset, x1 - inset, y0 + inset + int(h * 0.075)),
            radius=inset,
            fill=accent,
        )

    if lines:
        mx = x0 + int(w * 0.11)
        cy = y0 + int(h * 0.20)
        pw, ph = int(w * 0.30), int(h * 0.055)
        d.rounded_rectangle((mx, cy, mx + pw, cy + ph), radius=ph // 2, fill=accent or GOLD)
        hy = cy + int(h * 0.10)
        for i, frac in enumerate((0.78, 0.62)):
            bh = int(h * 0.062)
            y = hy + i * int(h * 0.10)
            d.rounded_rectangle((mx, y, mx + int(w * frac), y + bh), radius=bh // 2, fill=INK)
        sy = hy + int(h * 0.25)
        for i, frac in enumerate((0.86, 0.82, 0.66, 0.48)):
            bh = int(h * 0.032)
            y = sy + i * int(h * 0.075)
            d.rounded_rectangle((mx, y, mx + int(w * frac), y + bh), radius=bh // 2, fill=SOFT)

    if bookmark:
        bw = int(w * 0.13)
        bh = int(h * 0.24)
        bx = x1 - int(w * 0.15) - bw
        by0 = y0 - int(h * 0.035)
        d.rounded_rectangle((bx, by0, bx + bw, by0 + bh), radius=int(bw * 0.18), fill=GOLD)
        # Cut the V-notch out of the bottom of the bookmark.
        mask = Image.new("L", layer.size, 255)
        md = ImageDraw.Draw(mask)
        md.polygon(
            [
                (bx, by0 + bh),
                (bx + bw // 2, by0 + bh - int(bw * 0.55)),
                (bx + bw, by0 + bh),
            ],
            fill=0,
        )
        r, g, b, a = layer.split()
        layer = Image.merge("RGBA", (r, g, b, ImageChops.multiply(a, mask)))
    return layer


def paste_rotated(
    base: Image.Image,
    layer: Image.Image,
    angle: float,
    center: tuple[float, float],
) -> None:
    """Composites a card with a soft drop shadow, rotated around its centre."""
    alpha = layer.split()[3]
    shadow = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    shadow.paste(Image.new("RGBA", layer.size, (20, 4, 7, 150)), (0, 0), alpha)
    shadow = shadow.filter(ImageFilter.GaussianBlur(21 * K))
    shadow = shadow.rotate(angle, resample=Image.Resampling.BICUBIC, expand=True)
    sx = int(center[0] - shadow.width / 2)
    sy = int(center[1] - shadow.height / 2 + 26 * K)
    base.alpha_composite(shadow, (sx, sy))

    rotated = layer.rotate(angle, resample=Image.Resampling.BICUBIC, expand=True)
    x = int(center[0] - rotated.width / 2)
    y = int(center[1] - rotated.height / 2)
    base.alpha_composite(rotated, (x, y))


def build_foreground() -> Image.Image:
    """Fan of three cards, centred and sized inside the adaptive-icon safe zone."""
    canvas = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    back = card_layer(
        int(470 * K),
        int(620 * K),
        int(54 * K),
        (255, 231, 174, 255),
        GOLD_DEEP,
        lines=False,
        bookmark=False,
    )
    mid = card_layer(
        int(500 * K),
        int(660 * K),
        int(56 * K),
        (255, 241, 219, 255),
        GOLD,
        lines=False,
        bookmark=False,
    )
    front = card_layer(
        int(520 * K),
        int(690 * K),
        int(58 * K),
        WHITE,
        RED,
        bookmark=True,
        lines=True,
    )

    paste_rotated(canvas, back, -17, (S * 0.37, S * 0.47))
    paste_rotated(canvas, mid, -6, (S * 0.46, S * 0.50))
    paste_rotated(canvas, front, 9, (S * 0.57, S * 0.53))

    # Tight-crop the artwork and centre it at a fixed size so the key content
    # stays inside Android's 66/108 adaptive-icon safe circle on every mask.
    bbox = canvas.getbbox()
    assert bbox is not None
    cropped = canvas.crop(bbox)
    target = int(596 * K)
    scale = min(target / cropped.width, target / cropped.height)
    resized = cropped.resize(
        (max(1, round(cropped.width * scale)), max(1, round(cropped.height * scale))),
        Image.Resampling.LANCZOS,
    )
    centered = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    centered.alpha_composite(
        resized,
        ((S - resized.width) // 2, (S - resized.height) // 2),
    )
    return centered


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

    background = build_background()
    foreground = build_foreground()

    # Full icon: background + cards.
    full = Image.alpha_composite(background, foreground).convert("RGB")
    icon = full.resize((R, R), Image.Resampling.LANCZOS)

    icon.save(ASSETS / "app_icon.png", optimize=True)
    icon.resize((512, 512), Image.Resampling.LANCZOS).save(
        ASSETS / "play_store_icon_512.png", optimize=True
    )
    background.convert("RGB").resize((R, R), Image.Resampling.LANCZOS).save(
        ASSETS / "app_icon_background.png", optimize=True
    )
    foreground.resize((R, R), Image.Resampling.LANCZOS).save(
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
