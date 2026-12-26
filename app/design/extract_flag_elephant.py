#!/usr/bin/env python3
"""Extract the left elephant from the TVK flag artwork as a transparent sprite.

Used by the animated splash (`TrunkElephant`): the flag's own grey elephant —
reared up, trunk raised, front legs lifted and bent — is cut out of the yellow
band of `assets/images/tvk_flag.png` so the splash elephants look exactly like
the ones on the party flag. The right-hand elephant is produced at runtime by
mirroring this sprite.

Run from the `app/` directory (needs Pillow):

    python3 design/extract_flag_elephant.py

Output: `assets/images/flag_elephant.png` (RGBA, trimmed with a 2px margin).
"""

from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/images/tvk_flag.png"
DST = ROOT / "assets/images/flag_elephant.png"

# Region containing the complete left elephant on the 1080x720 flag artwork.
# The yellow band spans rows 241..478; the medallion starts at x ~441 at tusk
# height, so x1 = 443 keeps the whole tusk tip and none of the medallion.
X0, X1 = 112, 443
Y0, Y1 = 240, 479  # exclusive bottom

# Seed inside the body for the connected-component clean-up.
SEED = (250, 350)

# Colours are recovered from the yellow backdrop by distance from it; the
# farthest an opaque flag colour is from the yellow band (roughly 300 in L1).
ALPHA_NORM = 300.0
TRANSPARENT_BELOW = 14


def extract() -> Image.Image:
    flag = Image.open(SRC).convert("RGB")
    px = flag.load()

    # The yellow band has a slight vertical gradient: sample it per row well
    # clear of the elephant (x 60..100, left of the tail).
    bg_rows = {}
    for y in range(Y0, Y1):
        rs = gs = bs = 0.0
        for x in range(60, 100):
            r, g, b = px[x, y]
            rs += r
            gs += g
            bs += b
        bg_rows[y] = (rs / 40.0, gs / 40.0, bs / 40.0)

    out = Image.new("RGBA", (X1 - X0, Y1 - Y0), (0, 0, 0, 0))
    op = out.load()

    for y in range(Y0, Y1):
        br, bg, bb = bg_rows[y]
        for x in range(X0, X1):
            r, g, b = px[x, y]
            d = abs(r - br) + abs(g - bg) + abs(b - bb)
            if d <= TRANSPARENT_BELOW:
                continue
            a = min(1.0, d / ALPHA_NORM)
            # Un-mix the yellow backdrop from anti-aliased edge pixels.
            fr = (r - (1 - a) * br) / a
            fg = (g - (1 - a) * bg) / a
            fb = (b - (1 - a) * bb) / a
            op[x - X0, y - Y0] = (
                round(max(0.0, min(255.0, fr))),
                round(max(0.0, min(255.0, fg))),
                round(max(0.0, min(255.0, fb))),
                round(a * 255),
            )

    # Keep only the pixels connected to the elephant's body (drops any stray
    # band-edge or medallion-antialiasing specks).
    w, h = out.size
    alpha = out.split()[3].load()
    sx, sy = SEED[0] - X0, SEED[1] - Y0
    visited = [[False] * w for _ in range(h)]
    stack = [(sx, sy)]
    visited[sy][sx] = True
    keep = set()
    while stack:
        cx, cy = stack.pop()
        keep.add((cx, cy))
        for nx, ny in (
            (cx + 1, cy),
            (cx - 1, cy),
            (cx, cy + 1),
            (cx, cy - 1),
            (cx + 1, cy + 1),
            (cx - 1, cy - 1),
            (cx + 1, cy - 1),
            (cx - 1, cy + 1),
        ):
            if (
                0 <= nx < w
                and 0 <= ny < h
                and not visited[ny][nx]
                and alpha[nx, ny] > 10
            ):
                visited[ny][nx] = True
                stack.append((nx, ny))
    for y in range(h):
        for x in range(w):
            if (x, y) not in keep:
                op[x, y] = (0, 0, 0, 0)

    # Trim to the content with a 2px transparent margin.
    bbox = out.getbbox()
    pad = 2
    return out.crop(
        (
            max(0, bbox[0] - pad),
            max(0, bbox[1] - pad),
            min(w, bbox[2] + pad),
            min(h, bbox[3] + pad),
        )
    )


if __name__ == "__main__":
    sprite = extract()
    sprite.save(DST)
    print(f"Wrote {DST.relative_to(ROOT)}: {sprite.size[0]}x{sprite.size[1]} RGBA")
