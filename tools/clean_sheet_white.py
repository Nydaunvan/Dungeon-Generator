#!/usr/bin/env python3
"""Retire le blanc résiduel d'une planche de monstre AVANT make_monster.py (fond blanc resté dans les creux de la silhouette, frange claire du détourage).
Usage : python3 tools/clean_sheet_white.py planche.png sortie.png
Un îlot blanc est supprimé s'il est franchement blanc (min RVB > 228, peu saturé) ou s'il touche le vide / un îlot déjà supprimé (clair, peu saturé).
Les reflets clairs des objets (peau, or) restent : ils ne touchent pas le vide et ne sont pas franchement blancs."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
a = np.asarray(Image.open(sys.argv[1]).convert("RGBA")).copy()
rgb = a[..., :3].astype(float); al = a[..., 3].astype(float)
mx, mn = rgb.max(axis=2), rgb.min(axis=2)
sat = (mx - mn) / np.maximum(mx, 1)
vis = al > 0
strong = (mn > 228) & (sat < 0.08) & vis
loose = (mn > 195) & (sat < 0.16) & vis
kill = np.zeros_like(vis)
lab, n = ndi.label(strong)
sz = ndi.sum(strong, lab, range(1, n + 1))
kill |= np.isin(lab, [i + 1 for i, s in enumerate(sz) if s >= 12])
for _ in range(6):                                       # propage aux pixels clairs voisins du vide ou d'un îlot supprimé
    near = ndi.binary_dilation(kill | ~vis, iterations=2)
    grow = loose & near & ~kill
    if not grow.any():
        break
    kill |= grow
kill = ndi.binary_dilation(kill, iterations=1) & vis    # mange le liseré anti-crénelage
a[..., 3] = np.where(kill, 0, a[..., 3])
solid = a[..., 3] > 0                                    # poussières isolées
lab2, n2 = ndi.label(solid)
s2 = ndi.sum(solid, lab2, range(1, n2 + 1))
a[..., 3] = np.where(np.isin(lab2, [i + 1 for i, s in enumerate(s2) if s >= 500]), a[..., 3], 0)
Image.fromarray(a, "RGBA").save(sys.argv[2])
print("pixels retirés :", int(kill.sum()))
