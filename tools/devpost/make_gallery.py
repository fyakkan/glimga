"""Builds the Devpost gallery images (1800x1200) from real app screenshots.

    python3 -I tools/devpost/make_gallery.py

Reads docs/devpost/screens/*.jpg (release-build screenshots from the Android
phone / tablet emulator) and writes docs/devpost/gallery/. Cream background,
navy caption in the app font (Figtree), phones with rounded corners and a
soft shadow.
"""

import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
SCREENS = os.path.join(ROOT, "docs", "devpost", "screens")
OUT = os.path.join(ROOT, "docs", "devpost", "gallery")
FONT = os.path.join(ROOT, "assets", "google_fonts", "Figtree-Bold.ttf")
FONT_REGULAR = os.path.join(ROOT, "assets", "google_fonts", "Figtree-Medium.ttf")

W, H = 1800, 1200
CREAM = (0xFB, 0xF6, 0xEE)
NAVY = (0x1B, 0x23, 0x40)
SOFT = (0x4B, 0x53, 0x73)

SLIDES = [
    ("01_today_card", "One idea, picked for right now", ["01_today"]),
    ("02_filters", "Who you're with, how much time, free today", ["02_filters"]),
    ("03_smile_unlock", "Smile to unlock – processed on your phone, nothing saved", ["03_locked"]),
    ("04_secret_of_the_day", "A little-known Munich secret, every day", ["04_secret"]),
    ("05_bingo_good_news", "Bingo of the day and 3 good things in Munich", ["05_news", "05_bingo"]),
    ("06_scenic_walk", "The beautiful way, not the direct one", ["06_picker", "06_route"]),
    ("07_me_christmas", "Saved ideas, settings, photo credits – in its Christmas look", ["07_me", "07_credits"]),
    ("08_tablet", "Made for tablets too", ["08_tablet"]),
]


def rounded(img, radius):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, img.width - 1, img.height - 1), radius, fill=255)
    out = img.convert("RGBA")
    out.putalpha(mask)
    return out


def place(canvas, shot, x, y, radius):
    """Pastes a rounded screenshot with a soft drop shadow at (x, y)."""
    pad = 60
    shadow = Image.new("RGBA", (shot.width + 2 * pad, shot.height + 2 * pad), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        (pad, pad + 14, pad + shot.width, pad + shot.height + 14), radius, fill=(27, 35, 64, 70)
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(22))
    canvas.alpha_composite(shadow, (x - pad, y - pad))
    canvas.alpha_composite(rounded(shot, radius), (x, y))


def caption(canvas, text, size=58, y=56, color=NAVY, font_path=FONT):
    draw = ImageDraw.Draw(canvas)
    font = ImageFont.truetype(font_path, size)
    while draw.textlength(text, font=font) > W - 160 and size > 30:
        size -= 2
        font = ImageFont.truetype(font_path, size)
    draw.text(((W - draw.textlength(text, font=font)) / 2, y), text, font=font, fill=color)


def slide(name, text, shots):
    canvas = Image.new("RGBA", (W, H), CREAM + (255,))
    caption(canvas, text)
    top, bottom = 170, 40
    images = [Image.open(os.path.join(SCREENS, s + ".jpg")).convert("RGB") for s in shots]
    if len(images) == 1 and images[0].width > images[0].height:  # tablet
        img = images[0]
        w = 1480
        h = round(img.height * w / img.width)
        img = img.resize((w, h), Image.LANCZOS)
        place(canvas, img, (W - w) // 2, top + (H - top - bottom - h) // 2, 28)
    else:
        h = H - top - bottom
        scaled = [im.resize((round(im.width * h / im.height), h), Image.LANCZOS) for im in images]
        gap = 90
        total = sum(s.width for s in scaled) + gap * (len(scaled) - 1)
        x = (W - total) // 2
        for s in scaled:
            place(canvas, s, x, top, 40)
            x += s.width + gap
    path = os.path.join(OUT, name + ".png")
    canvas.convert("RGB").save(path, optimize=True)
    return path


def thumbnail():
    canvas = Image.new("RGBA", (W, H), CREAM + (255,))
    icon = Image.open(os.path.join(ROOT, "assets", "branding", "icon.png")).convert("RGBA")
    icon = icon.resize((420, 420), Image.LANCZOS)
    place(canvas, icon, (W - 420) // 2, 170, 96)
    caption(canvas, "Glimga", size=150, y=650)
    caption(canvas, "The small bright moments that make Munich shine.", size=56, y=860, color=SOFT,
            font_path=FONT_REGULAR)
    path = os.path.join(OUT, "00_thumbnail.png")
    canvas.convert("RGB").save(path, optimize=True)
    return path


def main():
    os.makedirs(OUT, exist_ok=True)
    paths = [thumbnail()] + [slide(*s) for s in SLIDES]
    for p in paths:
        size = os.path.getsize(p)
        with Image.open(p) as im:
            assert im.size == (W, H), p
        assert size < 5 * 1024 * 1024, f"{p} is over 5 MB"
        print(f"{os.path.basename(p):32} {im.size[0]}x{im.size[1]}  {size / 1e6:.2f} MB")


if __name__ == "__main__":
    sys.exit(main())
