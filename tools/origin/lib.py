"""Outils de dessin du Donjon d'Origine : cartes ASCII, détection des salles (même algorithme que RoomMap.detect), contrôles de cohérence."""
import json, sys
from collections import deque

DIRS = [(0, -1), (1, 0), (0, 1), (-1, 0)]   # N E S O (comme DungeonGrid.DIRS)
WALLN = ["N", "E", "S", "O"]


def from_map(n, lid, name, theme):
    """Niveau dessiné par draw.py (cartes figées dans maps.py)."""
    from maps import MAPS
    rows = MAPS[n]
    L = Level(n - 1, lid, name, theme, len(rows[0]), len(rows))
    L.g = [list(r) for r in rows]
    return L


class Level:
    def __init__(s, idx, lid, name, theme, w, h):
        s.idx, s.id, s.name, s.theme, s.w, s.h = idx, lid, name, theme, w, h
        s.g = [["#"] * w for _ in range(h)]
        s.start = None
        s.stairs, s.doors, s.items, s.monsters = [], [], [], []
        s.styles = {}          # (x, y) quelconque dans la salle -> style
        s.merchant = None
        s.marks = {}

    # ---- dessin
    def room(s, x, y, w, h):
        for j in range(y, y + h):
            for i in range(x, x + w):
                s.g[j][i] = "."

    def corr(s, x1, y1, x2, y2):
        assert x1 == x2 or y1 == y2, (x1, y1, x2, y2)
        for j in range(min(y1, y2), max(y1, y2) + 1):
            for i in range(min(x1, x2), max(x1, x2) + 1):
                s.g[j][i] = "."

    def set(s, x, y, c):
        s.g[y][x] = c

    def at(s, x, y):
        if x < 0 or y < 0 or x >= s.w or y >= s.h:
            return "#"
        return s.g[y][x]

    def wall(s, x, y):
        return s.at(x, y) == "#"

    def rows(s):
        return ["".join(r) for r in s.g]

    # ---- salles (RoomMap.detect)
    def _open(s, x, y):
        return s.at(x, y) not in "#SD"

    def rooms(s):
        inside = set()
        for y in range(s.h - 1):
            for x in range(s.w - 1):
                if s._open(x, y) and s._open(x + 1, y) and s._open(x, y + 1) and s._open(x + 1, y + 1):
                    inside |= {(x, y), (x + 1, y), (x, y + 1), (x + 1, y + 1)}
        seen, out = set(), []
        for k in sorted(inside, key=lambda c: (c[1], c[0])):
            if k in seen:
                continue
            comp, st = [], [k]
            seen.add(k)
            while st:
                c = st.pop()
                comp.append(c)
                for d in DIRS:
                    n = (c[0] + d[0], c[1] + d[1])
                    if n in inside and n not in seen:
                        seen.add(n)
                        st.append(n)
            if len(comp) < 6:
                continue
            xs = [c[0] for c in comp]; ys = [c[1] for c in comp]
            out.append({"cells": set(comp), "rect": (min(xs), min(ys), max(xs) - min(xs) + 1, max(ys) - min(ys) + 1)})
        return out

    def room_of(s, x, y):
        for r in s.rooms():
            if (x, y) in r["cells"]:
                return r
        return None

    def style(s, x, y, st):
        s.styles[(x, y)] = st

    def bfs(s, open_doors=True, src=None):
        sx, sy = src or (s.start[0], s.start[1])
        d = {(sx, sy): 0}
        q = deque([(sx, sy)])
        while q:
            x, y = q.popleft()
            for dx, dy in DIRS:
                n = (x + dx, y + dy)
                c = s.at(*n)
                if n in d or c == "#" or (c == "S" and n != (sx, sy)):
                    continue
                if c == "D" and not open_doors:
                    continue
                d[n] = d[(x, y)] + 1
                if c != "S":
                    q.append(n)
        return d

    def wall_side(s, x, y, prefer=None):
        """Lettre du premier mur voisin (N, E, S, O), ou celle demandée si elle est bien un mur."""
        if prefer and s.wall(x + DIRS[WALLN.index(prefer)][0], y + DIRS[WALLN.index(prefer)][1]):
            return prefer
        for i, d in enumerate(DIRS):
            if s.wall(x + d[0], y + d[1]):
                return WALLN[i]
        return None

    def axis(s, x, y):
        """Axe d'un couloir rectiligne (comme DungeonGenerator._corridor_axis)."""
        if s.at(x, y) != ".":
            return ""
        n = not s.wall(x, y - 1) and s.at(x, y - 1) == "."
        so = not s.wall(x, y + 1) and s.at(x, y + 1) == "."
        e, w = s.wall(x + 1, y), s.wall(x - 1, y)
        if n and so and e and w:
            return "ns"
        e2 = not s.wall(x + 1, y) and s.at(x + 1, y) == "."
        w2 = not s.wall(x - 1, y) and s.at(x - 1, y) == "."
        if e2 and w2 and s.wall(x, y - 1) and s.wall(x, y + 1):
            return "ew"
        return ""

    # ---- contenu
    def add(s, it):
        s.items.append(it)
        return it

    def mon(s, m):
        s.monsters.append(m)
        return m

    def show(s):
        g = [r[:] for r in s.g]
        for it in s.items:
            t = it.get("gen", it.get("type", "?"))
            ch = {"potion": "p", "weapon": "w", "armor": "a", "jewelry": "j", "trap": "^", "fountain": "F", "chest": "C", "key": "k", "scroll": "s",
                  "switch": "L", "brazier": "B", "plate": "P", "bell": "b", "statue": "T", "tome": "t", "inscription": "i", "offering": "O", "crack": "X",
                  "prisoner": "J", "chasm": "H", "pendulum": "A", "stamina": "e"}.get(t, "?")
            if it.get("startHidden"):
                ch = ch.lower() if ch.isupper() else ch
            if g[it["y"]][it["x"]] in ".":
                g[it["y"]][it["x"]] = ch
            else:
                print("  !! objet hors sol", it.get("id"), it["x"], it["y"], g[it["y"]][it["x"]])
        for m in s.monsters:
            g[m["y"]][m["x"]] = "@" if m.get("boss") else "m"
        if s.merchant:
            g[s.merchant[1]][s.merchant[0]] = "M"
        if s.start:
            g[s.start[1]][s.start[0]] = "*" if g[s.start[1]][s.start[0]] == "." else g[s.start[1]][s.start[0]]
        print("== %s (%s) %dx%d" % (s.name, s.theme, s.w, s.h))
        print("    " + "".join(str(i % 10) for i in range(s.w)))
        for j, r in enumerate(g):
            print("%3d %s" % (j, "".join(r)))
        for r in s.rooms():
            print("   salle", r["rect"], len(r["cells"]))

    def check(s):
        errs = []
        reach = s.bfs(True)
        for it in s.items:
            k = (it["x"], it["y"])
            if s.at(*k) != ".":
                errs.append(("objet hors sol", it.get("id"), k))
            elif k not in reach:
                errs.append(("objet inaccessible", it.get("id"), k))
        for m in s.monsters:
            k = (m["x"], m["y"])
            if s.at(*k) != "." or k not in reach:
                errs.append(("monstre mal placé", m["id"], k))
        seen = {}
        for it in s.items:
            k = (it["x"], it["y"])
            seen.setdefault(k, []).append(it.get("id"))
        for k, v in seen.items():
            kinds = [i for i in s.items if (i["x"], i["y"]) == k]
            if len(kinds) > 1:
                # coffre caché + contenu : autorisé seulement pour les cases de départ (butin caché)
                errs.append(("objets superposés", k, v))
        occ = {}
        for m in s.monsters:
            occ.setdefault((m["x"], m["y"]), []).append(m["id"])
        for k, v in occ.items():
            if len(v) > 1:
                errs.append(("monstres superposés", k, v))
        return errs
