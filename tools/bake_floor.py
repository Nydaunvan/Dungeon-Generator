#!/usr/bin/env python3
"""Convertit les PNG cuits par tools/bake_floor.gd (2048 px) en WebP : assets/themes/floor_hd (2048) et assets/themes/floor_lite (1024).
Usage : python3 tools/bake_floor.py [dossier_png]   (par défaut /tmp/claude-0/floor_bake puis /tmp/floor_bake)"""
import os, sys
from PIL import Image

src = sys.argv[1] if len(sys.argv) > 1 else next(d for d in ("/tmp/claude-0/floor_bake", "/tmp/floor_bake") if os.path.isdir(d))
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "themes")
for name in sorted(os.listdir(src)):
    if not name.endswith(".png"):
        continue
    im = Image.open(os.path.join(src, name)).convert("RGBA")
    for sub, size in (("floor_hd", 2048), ("floor_lite", 1024)):
        out = os.path.join(root, sub)
        os.makedirs(out, exist_ok=True)
        r = im if im.width == size else im.resize((size, size), Image.LANCZOS)
        r.save(os.path.join(out, name[:-4] + ".webp"), "WEBP", quality=90, method=6)
    print("ok", name)
