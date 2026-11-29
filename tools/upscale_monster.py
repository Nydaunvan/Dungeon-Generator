#!/usr/bin/env python3
"""Agrandit un monstre Atlas Noir dont l'illustration source est trop petite pour sa taille d'affichage (rendu pixelisé).
Les 5 poses sont agrandies x2 (Lanczos sur alpha prémultiplié : pas de frange) puis un masque flou léger restitue la netteté ; les normales restent telles quelles.
Usage : python3 tools/upscale_monster.py mon_devoreur_visages [facteur=2]
Le shader doit connaître la taille d'origine pour rogner le liseré (EntityLayer.NATIVE_SIZE)."""
import sys, numpy as np
from pathlib import Path
from PIL import Image, ImageFilter
ROOT = Path(__file__).resolve().parent.parent
mid = sys.argv[1]; f = float(sys.argv[2]) if len(sys.argv) > 2 else 2.0
for suf in ["", "_attack", "_attack2", "_hit", "_dead"]:
    p = ROOT / "assets/monsters" / f"{mid}{suf}.webp"
    im = Image.open(p).convert("RGBA")
    a = np.asarray(im).astype(np.float32) / 255
    pm = a.copy(); pm[..., :3] *= pm[..., 3:4]
    size = (round(im.width * f), round(im.height * f))
    up = np.asarray(Image.fromarray((pm * 255 + 0.5).astype(np.uint8), "RGBA").resize(size, Image.LANCZOS)).astype(np.float32) / 255
    al = np.clip(up[..., 3:4], 0, 1)
    rgb = np.where(al > 1e-4, up[..., :3] / np.maximum(al, 1e-4), 0)
    rgb = np.clip(rgb, 0, 1)
    img = Image.fromarray((rgb * 255 + 0.5).astype(np.uint8), "RGB").filter(ImageFilter.UnsharpMask(radius=2.2, percent=70, threshold=2))
    out = np.dstack([np.asarray(img), (al[..., 0] * 255 + 0.5).astype(np.uint8)])
    Image.fromarray(out, "RGBA").save(p, lossless=True, quality=100, method=6)
    print("agrandi", p.name, im.size, "->", size)
