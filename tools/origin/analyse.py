import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from maps import MAPS
from lib import Level, DIRS
import draw
n = int(sys.argv[1])
w, h, rects, st = draw.PLANS[n]
L = Level(n-1, "x", "x", "stone", w, h)
L.g = [list(r) for r in MAPS[n]]
L.start = (2*st[0]+1, 2*st[1]+1, 0)
d = L.bfs(True)
rs = L.rooms()
info = []
for r in rs:
    info.append((min(d[c] for c in r["cells"]), r["rect"]))
info.sort()
letters = "ABCDEFGHIJ"
g = [row[:] for row in L.g]
for i, (k, rect) in enumerate(info):
    for r in rs:
        if r["rect"] == rect:
            for (x, y) in r["cells"]:
                g[y][x] = letters[i]
    print(letters[i], "rect(x,y,w,h)=", rect, "dist", k)
dead = []
for (x, y), k in d.items():
    nb = sum(1 for dd in DIRS if L.at(x+dd[0], y+dd[1]) == ".")
    if nb == 1 and L.room_of(x, y) is None:
        dead.append((k, x, y))
print("impasses (dist,x,y):", sorted(dead))
print("depart", L.start)
# segments droits
segs = []
for y in range(h):
    run = []
    for x in range(w):
        if L.at(x, y) == "." and L.room_of(x, y) is None and L.at(x, y-1) == "#" and L.at(x, y+1) == "#":
            run.append(x)
        else:
            if len(run) >= 6: segs.append(("ew", y, run[0], run[-1]))
            run = []
for x in range(w):
    run = []
    for y in range(h):
        if L.at(x, y) == "." and L.room_of(x, y) is None and L.at(x-1, y) == "#" and L.at(x+1, y) == "#":
            run.append(y)
        else:
            if len(run) >= 6: segs.append(("ns", x, run[0], run[-1]))
            run = []
print("segments droits:", segs)
print("    " + "".join(str(i % 10) for i in range(w)))
for j, r in enumerate(g):
    print("%3d %s" % (j, "".join(r)))
