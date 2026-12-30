#!/usr/bin/env python3
"""Cuts the website's pieces out of pictures of the real island.

pieces.py <pictures folder> <media folder>. Take the pictures with a
development build: `Nook --site-pictures <folder> <sample files folder>`.
Needs Pillow. Writes media/pieces.json with where each piece sits on its page.
"""
import json, sys
from pathlib import Path
from PIL import Image, ImageDraw

SRC, OUT = Path(sys.argv[1]), Path(sys.argv[2])
PANEL = (31, 34, 42, 255)
FILES = ["brief", "times", "logo", "packing", "ferry", "poster", "lookout", "sketch"]

# name: (page, box in pixels at three a point, corner radius)
PIECES = {
    "clip1": ("keep-clipboard", (114, 276, 2462, 588), 46),
    "clip2": ("keep-clipboard", (113, 610, 2463, 923), 46),
    "clip3": ("keep-clipboard", (114, 946, 2462, 1066), 46),
    "music": ("play-music", (84, 246, 660, 474), 48),
    "event": ("now-calendar", (113, 525, 780, 834), 36),
    "timer": ("now-timer", (1920, 284, 2516, 526), 48),
    "cpu": ("mac-system", (162, 311, 690, 533), 48),
    "cleaner": ("mac-upkeep", (72, 258, 1282, 398), 44),
    "windows": ("desk-windows", (112, 258, 636, 410), 44),
}
for i, name in enumerate(FILES):
    x, y = 146 + 264 * (i % 4), 306 + 294 * (i // 4)
    PIECES[name] = ("keep-files", (x - 14, y - 14, x + 206, y + 204), 36)


def rounded(image, radius, top_only=False):
    if radius:
        big = Image.new("L", (image.width * 2, image.height * 2))
        ImageDraw.Draw(big).rounded_rectangle((0, 0, big.width - 1, big.height - 1 + (radius * 4 if top_only else 0)), radius * 2, fill=255)
        image.putalpha(big.resize(image.size, Image.LANCZOS))
    return image


pages, places = {}, {}
for name, (page, box, radius) in PIECES.items():
    picture = pages.setdefault(page, Image.open(SRC / f"{page}.png").convert("RGBA"))
    rounded(picture.crop(box), radius, name == "clip3").save(OUT / f"{name}.webp", quality=92, method=4)
    w, h = picture.size
    places[name] = {"page": page, "x": box[0] / w, "y": box[1] / h,
                    "w": (box[2] - box[0]) / w, "h": (box[3] - box[1]) / h, "ratio": (box[2] - box[0]) / (box[3] - box[1])}

for page, blank in {"keep-clipboard": (104, 262, 2476, 1078), "keep-files": (120, 288, 1164, 830)}.items():
    pages[page].save(OUT / f"{page}.webp", quality=92, method=4)
    empty = pages[page].copy()
    ImageDraw.Draw(empty).rectangle(blank, fill=PANEL)
    empty.save(OUT / f"{page}-empty.webp", quality=92, method=4)
(OUT / "pieces.json").write_text(json.dumps(places, indent=1))
print(len(places), "pieces")
