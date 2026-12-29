#!/usr/bin/env python3
"""Builds the Play Store listing art for Arasiyal Seithi.

Run from the repo root:
    python3 app/design/make_store_graphics.py

Outputs (all 24-bit PNG, RGB):
    app/store/listing/icon_512.png
    app/store/listing/feature_graphic_1024x500.png
    app/store/listing/screenshots/phone_*.png   (from app/store/screenshots/raw/*.png)

The raw phone screenshots are captured from the app with the banner hidden
(`--dart-define=SHOW_BANNER_ADS=false`) and then framed on branded 1080x1920
canvases with a short Tamil caption.
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
APP = ROOT / "app"
DESIGN = APP / "design"
ASSETS = APP / "assets" / "images"
FONTS = APP / "assets" / "fonts"
OUT = APP / "store" / "listing"
RAW = APP / "store" / "screenshots" / "raw"

TVK_RED = (193, 18, 31)
TVK_RED_DARK = (122, 12, 22)
TVK_RED_DEEP = (61, 8, 16)
TVK_YELLOW = (255, 199, 44)
CREAM = (255, 248, 239)
INK = (34, 22, 20)
MUTED = (124, 107, 101)


LATIN_FONTS = {
    "bold": [
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
        "/System/Library/Fonts/Supplemental/Arial.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    ],
    "semibold": [
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf",
        "/System/Library/Fonts/Supplemental/Arial.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    ],
}


def font(weight: str, size: int) -> ImageFont.FreeTypeFont:
    """Tamil (and punctuation) text uses the app's bundled Noto Sans Tamil."""
    return ImageFont.truetype(str(FONTS / f"NotoSansTamil-{weight}.ttf"), size)


def latin_font(weight: str, size: int) -> ImageFont.FreeTypeFont:
    """The bundled Tamil font has no Latin glyphs, so Latin copy uses Arial."""
    for path in LATIN_FONTS[weight.lower()]:
        if Path(path).exists():
            return ImageFont.truetype(path, size)
    return ImageFont.truetype(str(FONTS / f"NotoSansTamil-{weight}.ttf"), size)


def vertical_gradient(size: tuple[int, int], top: tuple[int, int, int], bottom: tuple[int, int, int]) -> Image.Image:
    w, h = size
    strip = Image.new("RGB", (1, h))
    px = strip.load()
    for y in range(h):
        t = y / max(1, h - 1)
        px[0, y] = tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
    return strip.resize((w, h), Image.Resampling.BILINEAR)


def diagonal_gradient(size: tuple[int, int], left: tuple[int, int, int], right: tuple[int, int, int]) -> Image.Image:
    w, h = size
    base = Image.new("RGB", (w, h))
    px = base.load()
    for x in range(w):
        for y in range(h):
            t = (x / max(1, w - 1)) * 0.78 + (y / max(1, h - 1)) * 0.22
            px[x, y] = tuple(round(left[i] + (right[i] - left[i]) * t) for i in range(3))
    return base


def brand_accent_bar(width: int, height: int) -> Image.Image:
    """Smooth red-to-gold brand accent strip (not a striped flag ribbon)."""
    img = Image.new("RGB", (width, height))
    px = img.load()
    for x in range(width):
        t = x / max(1, width - 1)
        if t < 0.55:
            s = t / 0.55
            col = tuple(round(TVK_RED_DARK[i] + (TVK_RED[i] - TVK_RED_DARK[i]) * s) for i in range(3))
        else:
            s = (t - 0.55) / 0.45
            col = tuple(round(TVK_RED[i] + (TVK_YELLOW[i] - TVK_RED[i]) * s) for i in range(3))
        for y in range(height):
            px[x, y] = col
    return img


def rounded_icon(size: int, radius: int) -> Image.Image:
    icon = Image.open(ASSETS / "play_store_icon_512.png").convert("RGB").resize((size, size), Image.Resampling.LANCZOS)
    # The supplied portrait mark is used full-bleed inside a rounded frame.
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size - 1, size - 1], radius=radius, fill=255)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(icon, (0, 0), mask)
    return out


def fit_font(
    weight: str,
    text: str,
    max_width: int,
    start: int,
    minimum: int = 18,
    latin: bool = False,
) -> ImageFont.FreeTypeFont:
    make = latin_font if latin else font
    size = start
    while size > minimum:
        f = make(weight, size)
        if f.getlength(text) <= max_width:
            return f
        size -= 1
    return make(weight, minimum)


def make_icon() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    img = Image.open(ASSETS / "play_store_icon_512.png").convert("RGB")
    img.save(OUT / "icon_512.png", optimize=True)


def make_feature_graphic() -> None:
    w, h = 1024, 500
    canvas = diagonal_gradient((w, h), TVK_RED, TVK_RED_DARK).convert("RGBA")

    # Warm golden glow behind the icon.
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse([-90, 40, 340, 470], fill=(255, 199, 44, 70))
    gd.ellipse([640, -180, 1160, 340], fill=(255, 199, 44, 34))
    glow = glow.filter(ImageFilter.GaussianBlur(60))
    canvas = Image.alpha_composite(canvas, glow)

    draw = ImageDraw.Draw(canvas)

    # Subtle decorative ring + dot pattern on the right.
    draw.ellipse([760, -70, 1110, 280], outline=(255, 199, 44, 55), width=3)
    draw.ellipse([850, 300, 1090, 540], outline=(255, 248, 239, 28), width=2)
    for i in range(5):
        for j in range(3):
            draw.ellipse(
                [884 + i * 22, 356 + j * 22, 890 + i * 22, 362 + j * 22],
                fill=(255, 199, 44, 70),
            )

    # App icon (rounded square with a soft shadow and golden rim).
    icon_size = 286
    icon = rounded_icon(icon_size, 64)
    shadow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [67, 122, 67 + icon_size, 122 + icon_size], radius=64, fill=(0, 0, 0, 110)
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(18))
    canvas = Image.alpha_composite(canvas, shadow)
    ix, iy = 58, 108
    draw = ImageDraw.Draw(canvas)
    draw.rounded_rectangle(
        [ix - 5, iy - 5, ix + icon_size + 5, iy + icon_size + 5],
        radius=68,
        outline=TVK_YELLOW,
        width=4,
    )
    canvas.alpha_composite(icon, (ix, iy))

    # Text block.
    x = 392
    max_text_w = w - x - 44
    title_font = fit_font("Bold", "Arasiyal Seithi", max_text_w, 68, 40, latin=True)
    ty = 92
    # "Arasiyal" golden, "Seithi" cream.
    lead_w = title_font.getlength("Arasiyal ")
    draw.text((x, ty), "Arasiyal", font=title_font, fill=TVK_YELLOW)
    draw.text((x + lead_w, ty), "Seithi", font=title_font, fill=CREAM)

    # Golden underline echoing the brand accent bar.
    line_y = ty + int(title_font.size * 1.36)
    draw.rounded_rectangle([x, line_y, x + 92, line_y + 6], radius=3, fill=TVK_YELLOW)

    tamil_font = fit_font("Bold", "தவெக மற்றும் விஜய் செய்திகள்", max_text_w, 42, 28)
    draw.text((x, line_y + 20), "தவெக மற்றும் விஜய் செய்திகள்", font=tamil_font, fill=TVK_YELLOW)

    sub = "விஜய் - தவெக - அரசியல் செய்திகள்"
    sub_font = fit_font("SemiBold", sub, max_text_w, 27, 20)
    draw.text((x, line_y + 84), sub, font=sub_font, fill=(255, 240, 228))

    chip_text = "தமிழில் - விரைவாக - இலவசம்"
    chip_font = font("SemiBold", 20)
    chip_w = int(chip_font.getlength(chip_text)) + 40
    chip_y = line_y + 138
    if chip_y + 42 < h - 24:
        draw.rounded_rectangle(
            [x, chip_y, x + chip_w, chip_y + 42],
            radius=21,
            fill=(143, 22, 33),
            outline=TVK_YELLOW,
            width=2,
        )
        draw.text((x + 20, chip_y + 7), chip_text, font=chip_font, fill=CREAM)

    # Brand accent bar along the bottom edge.
    stripe = brand_accent_bar(w, 16)
    canvas.paste(stripe, (0, h - 16))

    canvas.convert("RGB").save(OUT / "feature_graphic_1024x500.png", optimize=True)


def make_listing_screenshots() -> None:
    """Frame raw 1080x2340 app captures on branded 1080x1920 store screenshots."""
    screenshots = [
        ("01_home", "தவெக மற்றும் விஜய் செய்திகள்", "ஸ்வைப் செய்து படிக்கவும்", "light"),
        ("02_dark", "இருள் பயன்முறை", "கண்களுக்கு வசதியாக இரவிலும் படிக்கலாம்", "dark"),
        ("03_saved", "சேமித்த செய்திகள்", "இணையம் இல்லாமலும் படிக்கலாம்", "dark"),
        ("04_share", "படமாகப் பகிரவும்", "வாட்ஸ்அப், ஸ்டேட்டஸில் தமிழ் செய்திப் படம்", "dark"),
        ("05_textsize", "உங்களுக்கு வசதியான எழுத்து அளவு", "தேவைக்கேற்ப பெரிதாக்கிப் படிக்கலாம்", "light"),
        ("06_article", "முழுச் செய்தியும் செயலிக்குள்ளேயே", "உலாவி தேவையில்லை - செய்தியை இங்கேயே படிக்கலாம்", "dark"),
    ]
    out_dir = OUT / "screenshots"
    out_dir.mkdir(parents=True, exist_ok=True)
    for name, title, subtitle, tone in screenshots:
        raw_path = RAW / f"{name}.png"
        if not raw_path.exists():
            print(f"skip {name}: missing {raw_path}")
            continue
        bg_top, bg_bottom = ((34, 20, 18), (18, 12, 11)) if tone == "dark" else ((255, 248, 239), (253, 236, 222))
        canvas = vertical_gradient((1080, 1920), bg_top, bg_bottom).convert("RGBA")
        deco = Image.new("RGBA", (1080, 1920), (0, 0, 0, 0))
        dd = ImageDraw.Draw(deco)
        if tone == "dark":
            dd.ellipse([620, -220, 1300, 460], fill=(255, 199, 44, 30))
            dd.ellipse([-260, 1380, 380, 2020], fill=(193, 18, 31, 80))
            title_color, sub_color, stripe = CREAM, (255, 199, 44), True
        else:
            dd.ellipse([650, -260, 1320, 420], fill=(255, 199, 44, 85))
            dd.ellipse([-280, 1360, 380, 2020], fill=(193, 18, 31, 26))
            title_color, sub_color, stripe = INK, (138, 14, 27), True
        deco = deco.filter(ImageFilter.GaussianBlur(70))
        canvas = Image.alpha_composite(canvas, deco)

        # Header copy.
        draw = ImageDraw.Draw(canvas)
        tf = fit_font("Bold", title, 960, 60, 40)
        draw.text((540, 74), title, font=tf, fill=title_color, anchor="ma")
        sf = fit_font("SemiBold", subtitle, 940, 34, 24)
        draw.text((540, 166), subtitle, font=sf, fill=sub_color, anchor="ma")
        if stripe:
            draw.rounded_rectangle([480, 230, 600, 238], radius=4, fill=TVK_YELLOW)

        # Phone mockup with the raw app capture.
        raw = Image.open(raw_path).convert("RGB")
        phone_w, phone_h = 560, 1213
        raw_resized = raw.resize((phone_w, phone_h), Image.Resampling.LANCZOS)
        radius = 44
        mask = Image.new("L", (phone_w, phone_h), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, phone_w - 1, phone_h - 1], radius=radius, fill=255)
        px, py = (1080 - phone_w) // 2, 286
        shadow = Image.new("RGBA", (1080, 1920), (0, 0, 0, 0))
        ImageDraw.Draw(shadow).rounded_rectangle(
            [px - 6, py + 10, px + phone_w + 6, py + phone_h + 16], radius=radius + 6, fill=(0, 0, 0, 110)
        )
        shadow = shadow.filter(ImageFilter.GaussianBlur(22))
        canvas = Image.alpha_composite(canvas, shadow)
        draw = ImageDraw.Draw(canvas)
        draw.rounded_rectangle(
            [px - 8, py - 8, px + phone_w + 8, py + phone_h + 8],
            radius=radius + 8,
            fill=(22, 16, 15),
            outline=(255, 199, 44, 190) if tone == "dark" else (193, 18, 31, 60),
            width=2,
        )
        canvas.paste(raw_resized, (px, py), mask)

        # Brand accent bar at the bottom.
        canvas.paste(brand_accent_bar(1080, 14), (0, 1920 - 14))
        canvas.convert("RGB").save(out_dir / f"phone_{name}.png", optimize=True)
        print(f"wrote {out_dir / f'phone_{name}.png'}")


def main() -> None:
    make_icon()
    make_feature_graphic()
    make_listing_screenshots()
    print(f"Done. Listing art in {OUT}")


if __name__ == "__main__":
    main()
