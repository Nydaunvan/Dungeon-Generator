"""Dessine les cartes du Donjon d'Origine : labyrinthe de couloirs étroits + quelques petites salles (mêmes règles que le générateur :
salles de 3x3 à 5x5 cases, au plus un tiers du sol). Graine fixe -> carte figée dans maps.py.
python3 tools/origin/draw.py <niveau 1-7> [graine_min graine_max]  : affiche les meilleures cartes ; avec --freeze N : écrit la carte dans maps.py."""
import random, sys, os, json
from collections import deque
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import Level, DIRS

# niveau -> (largeur, hauteur de la grille, salles [x, y, w, h] en cases du labyrinthe, noeud de départ)
PLANS = {
 1: (27, 19, [(2, 1, 2, 2), (6, 0, 3, 2), (10, 2, 2, 2), (1, 5, 3, 2), (6, 4, 2, 3), (9, 6, 3, 2)], (0, 8)),
 2: (27, 19, [(0, 0, 2, 2), (4, 1, 2, 2), (8, 0, 3, 2), (11, 3, 2, 2), (3, 5, 3, 2), (8, 5, 2, 2), (10, 7, 2, 2)], (0, 8)),
 3: (27, 19, [(1, 1, 2, 2), (5, 0, 2, 2), (9, 1, 3, 2), (4, 4, 2, 2), (0, 5, 2, 2), (8, 5, 2, 3), (11, 5, 2, 2)], (6, 8)),
 4: (29, 19, [(1, 1, 3, 2), (6, 0, 2, 2), (10, 1, 2, 2), (12, 4, 2, 2), (5, 4, 2, 2), (1, 5, 2, 2), (9, 6, 3, 2)], (0, 8)),
 5: (27, 21, [(1, 1, 2, 2), (5, 2, 2, 2), (9, 0, 3, 2), (11, 4, 2, 2), (1, 5, 2, 3), (5, 6, 2, 2), (8, 7, 3, 2)], (12, 9)),
 6: (27, 19, [(1, 1, 2, 2), (5, 0, 3, 2), (10, 1, 2, 2), (4, 4, 2, 2), (8, 4, 3, 2), (0, 6, 2, 2), (11, 6, 2, 2)], (6, 8)),
 7: (31, 21, [(1, 1, 3, 2), (6, 0, 2, 2), (10, 1, 3, 2), (13, 4, 2, 2), (4, 4, 2, 2), (8, 5, 2, 2), (1, 6, 2, 2), (5, 8, 3, 2), (11, 8, 3, 2)], (14, 9)),
}


def carve(mw, mh, rects, rng):
    gw, gh = 2 * mw + 1, 2 * mh + 1
    g = [["#"] * gw for _ in range(gh)]
    unit = [[-1] * mw for _ in range(mh)]
    members = []
    for ry in range(mh):
        for rx in range(mw):
            g[2 * ry + 1][2 * rx + 1] = "."
    for (x, y, w, h) in rects:
        uid = len(members)
        nodes = []
        for ry in range(y, y + h):
            for rx in range(x, x + w):
                unit[ry][rx] = uid
                nodes.append((rx, ry))
        members.append(nodes)
        for cy in range(2 * y + 1, 2 * (y + h - 1) + 2):
            for cx in range(2 * x + 1, 2 * (x + w - 1) + 2):
                g[cy][cx] = "."
    for ry in range(mh):
        for rx in range(mw):
            if unit[ry][rx] < 0:
                unit[ry][rx] = len(members)
                members.append([(rx, ry)])
    visited = [False] * len(members)
    first = unit[0][0]
    visited[first] = True
    stack = [first]
    while stack:
        u = stack[-1]
        cands = []
        for a in members[u]:
            for d in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
                b = (a[0] + d[0], a[1] + d[1])
                if b[0] < 0 or b[1] < 0 or b[0] >= mw or b[1] >= mh:
                    continue
                vb = unit[b[1]][b[0]]
                if vb != u and not visited[vb]:
                    cands.append((a, b, vb))
        if not cands:
            stack.pop()
            continue
        a, b, vb = rng.choice(cands)
        g[2 * a[1] + 1 + (b[1] - a[1])][2 * a[0] + 1 + (b[0] - a[0])] = "."
        visited[vb] = True
        stack.append(vb)
    for ry in range(mh):
        for rx in range(mw):
            if rx < mw - 1 and unit[ry][rx] != unit[ry][rx + 1] and rng.random() < 0.12:
                g[2 * ry + 1][2 * rx + 2] = "."
            if ry < mh - 1 and unit[ry][rx] != unit[ry + 1][rx] and rng.random() < 0.12:
                g[2 * ry + 2][2 * rx + 1] = "."
    return g, unit


def build(n, seed):
    w, h, rects, st = PLANS[n]
    mw, mh = (w - 1) // 2, (h - 1) // 2
    rng = random.Random(seed)
    g, unit = carve(mw, mh, rects, rng)
    L = Level(n - 1, "x", "x", "stone", w, h)
    L.g = g
    L.start = (2 * st[0] + 1, 2 * st[1] + 1, 0)
    return L, rects


def stats(L):
    floor = sum(1 for r in L.g for c in r if c == ".")
    rs = L.rooms()
    rc = sum(len(r["cells"]) for r in rs)
    return floor, rc, rs


def score(L):
    floor, rc, rs = stats(L)
    if rc / floor > 0.33 or len(rs) < 5:
        return -1, {}
    if sum(1 for dd in DIRS if L.at(L.start[0] + dd[0], L.start[1] + dd[1]) == ".") != 1:
        return -1, {}
    d = L.bfs(True)
    best = (-1, None)
    for (x, y), k in d.items():
        n = sum(1 for dd in DIRS if L.at(x + dd[0], y + dd[1]) == ".")
        if n != 1 or L.room_of(x, y) is not None or k < 50 or k > 95:
            continue
        de = L.bfs(True, (x, y))
        for r in rs:
            kr = min(d[c] for c in r["cells"])
            ke = min(de[c] for c in r["cells"])
            if ke <= 16 and kr >= 40 and kr + 0 < k:
                sc = k + kr
                if sc > best[0]:
                    best = (sc, {"exit": (k, x, y), "boss": (kr, r["rect"]), "ratio": round(rc / floor, 2), "floor": floor, "rooms": len(rs)})
    return best[0], best[1] or {}


if __name__ == "__main__":
    n = int(sys.argv[1])
    if "--freeze" in sys.argv:
        seed = int(sys.argv[sys.argv.index("--freeze") + 1])
        L, _ = build(n, seed)
        path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "maps.py")
        cur = {}
        if os.path.exists(path):
            ns = {}
            exec(open(path, encoding="utf-8").read(), ns)
            cur = ns["MAPS"]
        cur[n] = L.rows()
        with open(path, "w", encoding="utf-8") as f:
            f.write('"""Cartes figées du Donjon d\'Origine (produites par draw.py, puis retouchées à la main si besoin)."""\nMAPS = {\n')
            for k in sorted(cur):
                f.write(" %d: [\n" % k)
                for r in cur[k]:
                    f.write('  "%s",\n' % r)
                f.write(" ],\n")
            f.write("}\n")
        L.show()
        sys.exit()
    lo, hi = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (1, 400)
    best = []
    for s in range(lo, hi):
        L, _ = build(n, s)
        sc, info = score(L)
        if sc > 0:
            best.append((sc, s, info))
    best.sort(reverse=True)
    for b in best[:8]:
        print(b)
