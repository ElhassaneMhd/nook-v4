#!/usr/bin/env python3
"""Cuts the website's settings pictures out of pictures of the real window.

settings.py <pictures folder> <media folder>. Take the pictures with a
development build: `Nook --window-pictures <folder> settings`. The page draws
its own sidebar, so only the part beside it is kept. Needs Pillow. Leave out
the pages that list what runs on this Mac, such as Kill Process.
"""
import sys
from pathlib import Path
from PIL import Image

SRC, OUT = Path(sys.argv[1]), Path(sys.argv[2])
PAGES = ["general", "features", "notch", "shortcuts", "clipboard", "screenshot", "switcher", "mouse", "energy",
         "cleaner", "radialMenu", "advanced"]
for page in PAGES:
    whole = Image.open(SRC / f"settings-{page}.png").convert("RGB")
    whole.crop((416, 0, whole.width, whole.height)).save(OUT / f"settings-{page.lower()}.webp", quality=86, method=6)
print(len(PAGES), "pages")
