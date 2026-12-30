#!/usr/bin/env python3
"""Cuts the website's pieces out of pictures of the real island.

pieces.py <pictures folder> <media folder>. Take the pictures with a
development build: `Nook --site-pictures <folder> <sample files folder>`.
The folder also holds light.png and glass.png, the music page in those
styles, and bar.png, the closed island. Needs Pillow. Writes
media/pieces.json with where each piece sits on its page.
"""
import json, sys
from pathlib import Path
from PIL import Image, ImageDraw

SRC, OUT = Path(sys.argv[1]), Path(sys.argv[2])
PANEL = (31, 34, 42, 255)

# Boxes are in pixels at three a point: (box, corner radius, rounded only on top).
PAGES = {
    "now-calendar": {
        "week": ((114, 282, 2466, 432), 40), "event1": ((114, 523, 2466, 834), 36),
        "event2": ((114, 853, 2466, 1068), 36, True),
    },
    "now-agents": {
        "claude": ((114, 276, 1278, 570), 46), "codex": ((1302, 276, 2466, 570), 46),
        "spending": ((114, 594, 1278, 882), 46), "working": ((1302, 584, 2466, 894), 46),
        "trend": ((114, 912, 2466, 1068), 46, True),
    },
    "keep-clipboard": {
        "clip1": ((114, 276, 2462, 588), 46), "clip2": ((113, 610, 2463, 923), 46),
        "clip3": ((114, 946, 2462, 1066), 46, True),
    },
    "keep-files": {
        name: ((132 + 264 * (i % 4), 292 + 294 * (i // 4), 352 + 264 * (i % 4), 510 + 294 * (i // 4)), 36)
        for i, name in enumerate(["brief", "times", "logo", "packing", "ferry", "poster", "lookout", "sketch"])
    },
    "play-music": {
        "art": ((114, 276, 282, 444), 36), "title": ((312, 330, 624, 450), 30), "progress": ((102, 480, 2478, 548), 34),
        "back": ((748, 572, 884, 676), 52), "pause": ((1236, 572, 1344, 676), 52), "next": ((1696, 572, 1832, 676), 52),
    },
    "desk-windows": {
        **{f"tile{i}": ((126 + 264 * i, 270, 342 + 264 * i, 462), 38) for i in range(9)},
        **{f"desk{i}": ((102 + 1206 * (i % 2), 520 + 132 * (i // 2), 1272 + 1206 * (i % 2), 646 + 132 * (i // 2)), 30) for i in range(5)},
    },
    "mac-upkeep": {
        f"mac{i}": ((102 + 1206 * (i % 2), 270 + 132 * (i // 2), 1272 + 1206 * (i % 2), 396 + 132 * (i // 2)), 30) for i in range(10)
    },
}
# Smaller cuts that only float in the opening.
OPENING = {
    "event": ("now-calendar", (114, 523, 990, 834), 48),
    "music": ("play-music", (84, 246, 660, 474), 48), "timer": ("now-timer", (1920, 284, 2516, 526), 48),
    "cpu": ("mac-system", (162, 311, 690, 533), 48), "cleaner": ("mac-upkeep", (72, 258, 1282, 398), 44),
    "windows": ("desk-windows", (112, 262, 636, 410), 44), "note": ("keep-clipboard", (114, 276, 1290, 588), 46),
}


def rounded(image, radius, top_only=False):
    big = Image.new("L", (image.width * 2, image.height * 2))
    ImageDraw.Draw(big).rounded_rectangle((0, 0, big.width - 1, big.height - 1 + (radius * 4 if top_only else 0)), radius * 2, fill=255)
    image.putalpha(big.resize(image.size, Image.LANCZOS))
    return image


def save(image, name, quality=90):
    image.save(OUT / f"{name}.webp", quality=quality, method=4)


def picture(name):
    return Image.open(SRC / f"{name}.png").convert("RGBA")


pages, pieces = {}, {}
for page, cuts in PAGES.items():
    whole = picture(page)
    w, h = whole.size
    pages[page] = {"height": h / 3, "pieces": list(cuts)}
    empty = whole.copy()
    draw = ImageDraw.Draw(empty)
    for name, (box, *corner) in cuts.items():
        save(rounded(whole.crop(box), *corner), name)
        draw.rectangle((box[0], box[1], box[2] - 1, box[3] - 1), fill=PANEL)
        pieces[name] = {"x": (box[0] + box[2]) / 6, "y": (box[1] + box[3]) / 6, "w": (box[2] - box[0]) / 3,
                        "ratio": (box[2] - box[0]) / (box[3] - box[1])}
    save(whole, page)
    save(empty, f"{page}-empty")
for name, (page, box, radius) in OPENING.items():
    save(rounded(picture(page).crop(box), radius), name)
    pieces[name] = {"ratio": (box[2] - box[0]) / (box[3] - box[1])}
for style in ("light", "glass"):
    save(picture(style), f"style-{style}")
bar = picture("bar")
save(bar, "bar")
for name in ["rest"] + [str(i) for i in range(8)]:
    save(picture(f"halo-{name}"), f"halo-{name}")
(OUT / "pieces.json").write_text(json.dumps({"pages": pages, "pieces": pieces, "bar": [bar.width / 3, bar.height / 3]}, indent=1))
print(len(pieces), "pieces")
