#!/usr/bin/env python3
"""Prepares the website's pictures of the real island.

pictures.py <pictures folder> <media folder>. Take the pictures with a
development build: `Nook --site-pictures <folder> <sample files folder>`.
The folder also holds light.png and glass.png, the music page in those
styles. Needs Pillow.
"""
import sys
from pathlib import Path
from PIL import Image

SRC, OUT = Path(sys.argv[1]), Path(sys.argv[2])
PAGES = ["now-calendar", "now-agents", "keep-clipboard", "keep-files", "play-music", "desk-windows", "mac-upkeep"]
NAMES = {**{name: name for name in PAGES}, "light": "style-light", "glass": "style-glass",
         **{f"halo-{name}": f"halo-{name}" for name in ["rest", *range(8)]}}
for name, saved in NAMES.items():
    Image.open(SRC / f"{name}.png").convert("RGBA").save(OUT / f"{saved}.webp", quality=90, method=4)
print(len(NAMES), "pictures")
