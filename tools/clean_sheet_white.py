#!/usr/bin/env python3
"""Retire le blanc résiduel d'une planche de monstre AVANT make_monster.py.
Usage : python3 tools/clean_sheet_white.py planche.png sortie.png
Trois cas, traités séparément :
  1. îlots blancs opaques du fond (creux de la silhouette, ≥ 150 px, franchement blancs : min RVB > 232, peu saturés) → rendus transparents ;
  2. frange claire du détourage (pixels clairs à moins de 3 px du vide) → rendue transparente ;
  3. petits points blancs DANS le dessin (reste de détourage le long des reliefs, < 150 px) → repeints avec la couleur voisine la plus proche
     (les rendre transparents ferait des trous). Les pâleurs franches du dessin (os, peau claire, chitine) ne sont pas touchées : seuil de blanc strict.
  4. piqûres transparentes minuscules dans la silhouette (< 200 px) → rebouchées (sinon un point blanc de liseré apparaît à chaque trou)."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
a = np.asarray(Image.open(sys.argv[1]).convert("RGBA")).copy()
rgb = a[..., :3].astype(float); al = a[..., 3].astype(float)
mx, mn = rgb.max(axis=2), rgb.min(axis=2)
sat = (mx - mn) / np.maximum(mx, 1)
vis = al > 0
white = (mn > 232) & (sat < 0.06) & vis
lab, n = ndi.label(white)
sz = ndi.sum(white, lab, range(1, n + 1))
island = np.isin(lab, [i + 1 for i, s in enumerate(sz) if s >= 150])
# 2. frange : pixels clairs proches du vide
void_near = ~ndi.binary_erosion(vis & ~island, iterations=3)
fringe = (mn > 205) & (sat < 0.14) & vis & void_near
for _ in range(3):                                      # la frange se propage de proche en proche vers l'intérieur (1 px par tour)
    fringe |= (mn > 205) & (sat < 0.14) & vis & ndi.binary_dilation(fringe | island, iterations=1)
kill = ndi.binary_dilation(island | fringe, iterations=1) & vis
# 3. points blancs internes : repeints
speck = white & ~kill
speck = ndi.binary_dilation(speck, iterations=1) & vis & ~kill
src_ok = vis & ~kill & ~speck
idx = ndi.distance_transform_edt(~src_ok, return_distances=False, return_indices=True)
for c in range(3):
    ch = rgb[..., c]
    rgb[..., c] = np.where(speck, ch[idx[0], idx[1]], ch)
a[..., :3] = np.clip(rgb, 0, 255).astype(np.uint8)
a[..., 3] = np.where(kill, 0, a[..., 3])
# 4. trous minuscules dans la silhouette (piqûres du détourage, < 200 px) : rebouchés avec la couleur voisine ; make_monster y dessinerait sinon un point blanc de liseré
opaque = a[..., 3] > 40
holes = ndi.binary_fill_holes(opaque) & ~opaque
hl, hn = ndi.label(holes)
hs = ndi.sum(holes, hl, range(1, hn + 1))
small = np.isin(hl, [i + 1 for i, v in enumerate(hs) if v < 200])
small = ndi.binary_dilation(small, iterations=1) & ~(a[..., 3] > 200)
if small.any():
    idx2 = ndi.distance_transform_edt(~(a[..., 3] > 200), return_distances=False, return_indices=True)
    for c in range(3):
        a[..., c] = np.where(small, a[..., c][idx2[0], idx2[1]], a[..., c])
    a[..., 3] = np.where(small, 255, a[..., 3])
print("trous rebouchés :", int(hn - (hs >= 200).sum()))
solid = a[..., 3] > 0                                    # poussières isolées
lab2, n2 = ndi.label(solid)
s2 = ndi.sum(solid, lab2, range(1, n2 + 1))
a[..., 3] = np.where(np.isin(lab2, [i + 1 for i, s in enumerate(s2) if s >= 500]), a[..., 3], 0)
Image.fromarray(a, "RGBA").save(sys.argv[2])
print("transparents :", int(kill.sum()), "; repeints :", int(speck.sum()))
