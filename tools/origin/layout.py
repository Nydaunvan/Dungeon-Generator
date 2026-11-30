"""Dessine et exporte le Donjon d'Origine : python3 tools/origin/layout.py [--show] -> tools/origin/spec.json
Les cartes et le contenu sont écrits à la main dans levels_a.py, levels_b.py, levels_c.py ; tools/build_origin.gd les complète avec les formules du jeu."""
import json, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import levels_a, levels_b, levels_c
from lib import DIRS

BOSS_LOOT = {  # rareté et type du butin de chaque boss, capacité spéciale et rage
    "boss_0": {"gen": "weapon", "wt": "axe", "rarity": "rare"},
    "boss_1": {"gen": "armor", "slot": "body", "rarity": "rare"},
    "boss_2": {"gen": "jewelry", "rarity": "epic"},
    "boss_3": {"gen": "armor", "slot": "head", "rarity": "legendary"},
    "boss_4": {"gen": "weapon", "wt": "dagger", "rarity": "epic"},
    "boss_5": {"gen": "jewelry", "rarity": "legendary"},
    "boss_6": {"gen": "weapon", "wt": "sword", "rarity": "mythic"},
}
BOSS_ABILITY = {"boss_0": "spell_warrior1", "boss_1": "spell_nature2", "boss_2": "spell_warlock2", "boss_3": "spell_holy1", "boss_4": "spell_fire1", "boss_5": "spell_nature3", "boss_6": "spell_crusader3"}
BOSS_RAGE = {"boss_0": [45, 30], "boss_1": [40, 28], "boss_2": [50, 35], "boss_3": [45, 30], "boss_4": [40, 32], "boss_5": [50, 38], "boss_6": [55, 40]}
MON_LOOT = {  # butin porté par certains monstres (caché jusqu'à leur mort)
    "mon_0_1": {"gen": "potion", "kind": "heal"}, "mon_0_2": {"gen": "weapon", "wt": "dagger", "rarity": "uncommon"},
    "mon_1_1": {"gen": "jewelry", "rarity": "rare"}, "mon_1_3": {"gen": "potion", "kind": "stamina"},
    "mon_2_0": {"gen": "armor", "slot": "feet", "rarity": "rare"}, "mon_2_2": {"gen": "potion", "kind": "heal"},
    "mon_3_1": {"gen": "weapon", "wt": "staff", "rarity": "rare"}, "mon_3_4": {"gen": "potion", "kind": "stamina"},
    "mon_4_0": {"gen": "jewelry", "rarity": "epic"}, "mon_4_4": {"gen": "armor", "slot": "hands", "rarity": "rare"},
    "mon_5_0": {"gen": "weapon", "wt": "mace", "rarity": "epic"}, "mon_5_2": {"gen": "armor", "slot": "body", "rarity": "rare"},
    "mon_6_0": {"gen": "jewelry", "rarity": "epic"}, "mon_6_2": {"gen": "weapon", "wt": "bow", "rarity": "epic"}, "mon_6_5": {"gen": "potion", "kind": "heal"},
}
MERCHANT_STOCK = ["lib_balanced_sword", "lib_light_plate", "lib_swift_boots", "lib_haste_ring", "lib_light_dagger", "lib_apprentice_robe"]


def export(levels):
    out = []
    for L in levels:
        errs = L.check()
        if errs:
            print("ERREURS", L.name, errs)
            sys.exit(1)
        sx, sy, sd = L.start
        if sd is None:
            sd = 1
        # S : une seule case ouverte autour (une arche dans le mur du fond)
        for st in [t for t in L.stairs if t["id"].endswith("fwd") and t["action"]["type"] != "victory" or t["id"].endswith("fwd")]:
            n = sum(1 for d in DIRS if L.at(st["x"] + d[0], st["y"] + d[1]) not in "#")
            assert n == 1, ("escalier à plusieurs ouvertures", L.name, st["x"], st["y"], n)
        # départ : direction vers la première case ouverte
        for d in [1, 2, 0, 3]:
            v = DIRS[d]
            if L.at(sx + v[0], sy + v[1]) == ".":
                sd = d
                break
        styles = {}
        for (x, y), st in L.styles.items():
            r = L.room_of(x, y)
            assert r, ("style hors salle", L.name, x, y)
            styles["%d,%d" % (r["rect"][0], r["rect"][1])] = st
        items = []
        for it in L.items:
            it = dict(it)
            if it.get("gen") in ("potion", "scroll"):
                it.pop("gen")
            items.append(it)
        mons = []
        for m in L.monsters:
            m = dict(m)
            if m["id"] in MON_LOOT:
                m["loot"] = MON_LOOT[m["id"]]
            if m.get("boss"):
                m["loot"] = BOSS_LOOT[m["id"]]
                m["ability"] = BOSS_ABILITY[m["id"]]
                m["rage"] = BOSS_RAGE[m["id"]]
            mons.append(m)
        lv = {"idx": L.idx, "id": L.id, "name": L.name, "theme": L.theme, "mapRows": L.rows(), "startX": sx, "startY": sy, "startDir": sd,
              "stairs": L.stairs, "doors": L.doors, "roomStyles": styles, "items": items, "monsters": mons}
        if L.merchant:
            lv["travelingMerchant"] = {"x": L.merchant[0], "y": L.merchant[1], "patrolRadius": 0, "lootSlotCount": 6, "lootItemIds": MERCHANT_STOCK}
        out.append(lv)
    return out


def validate(L):
    """Règles des cartes : salles de 3x3 à 5x5 au plus, au plus un tiers du sol en salles, tout le sol relié, obstacles contournables."""
    floor = sum(1 for r in L.g for c in r if c not in "#S")
    rs = L.rooms()
    rc = sum(len(r["cells"]) for r in rs)
    assert rc * 3 <= floor, ("trop de salles", L.name, rc, floor)
    for r in rs:
        assert r["rect"][2] <= 5 and r["rect"][3] <= 5 and len(r["cells"]) == r["rect"][2] * r["rect"][3], ("salle hors gabarit", L.name, r["rect"])
    reach = L.bfs(True)
    assert len([k for k in reach if L.at(*k) != "S"]) == floor, ("sol non relié", L.name, floor - len(reach))
    sx, sy, _ = L.start
    # obstacles : fosse, hache pendulaire, porte -> clé, corde et interrupteur doivent rester atteignables sans les franchir
    blocked = {(i["x"], i["y"]) for i in L.items if i.get("type") in ("chasm", "pendulum")}
    doors = {(d["x"], d["y"]) for d in L.doors}
    seen = {(sx, sy)}
    q = [(sx, sy)]
    while q:
        x, y = q.pop()
        for d in DIRS:
            n = (x + d[0], y + d[1])
            if n in seen or L.at(*n) == "#" or n in blocked or n in doors or (L.at(*n) == "S" and n != (sx, sy)):
                continue
            seen.add(n)
            q.append(n)
    for it in L.items:
        if it.get("type") == "key" or it.get("id", "").startswith("pend_lever"):
            assert (it["x"], it["y"]) in seen, ("clé ou interrupteur derrière un obstacle", L.name, it["id"])
    for it in L.items:
        if it.get("type") == "pendulum":
            ax = L.axis(it["x"], it["y"])
            assert ax == it["axis"], ("hache hors couloir droit", L.name, it["id"], ax)
            lv = next(i for i in L.items if i["id"] == it["leverId"])
            dd = L.bfs(True, (it["x"], it["y"]))[(lv["x"], lv["y"])]
            assert 4 <= dd <= 14, ("interrupteur trop près ou trop loin", L.name, dd)
    dist = L.bfs(True)
    for m in L.monsters:
        assert dist[(m["x"], m["y"])] >= 8, ("monstre trop près du départ", L.name, m["id"], dist[(m["x"], m["y"])])
    # un monstre n'est jamais sur un piège, ni à moins de trois cases : le piège visible au pied d'un ennemi prête à confusion
    for it in L.items:
        if it.get("type") == "trap":
            for m in L.monsters:
                dd = abs(m["x"] - it["x"]) + abs(m["y"] - it["y"])
                assert dd >= 3, ("piège trop près d'un monstre", L.name, it["id"], m["id"], dd)
    return rc, floor


def link_stairs(levels):
    """Escalier de retour de chaque niveau : arrive sur l'escalier d'avant, tourné vers la case ouverte."""
    for i in range(1, len(levels)):
        p = next(t for t in levels[i - 1].stairs if t["id"].endswith("fwd"))
        dirn = next(k for k, d in enumerate(DIRS) if levels[i - 1].at(p["x"] + d[0], p["y"] + d[1]) == ".")
        b = next(t for t in levels[i].stairs if t["id"].endswith("back"))
        b["action"].update({"targetId": "lvl%d" % i, "targetX": p["x"], "targetY": p["y"], "targetDir": dirn})


def main():
    levels = [levels_a.level1(), levels_a.level2(), levels_b.level3(), levels_b.level4(), levels_b.level5(), levels_c.level6(), levels_c.level7()]
    link_stairs(levels)
    for L in levels:
        rc, floor = validate(L)
        print("%-30s sol %3d, salles %3d (%d %%)" % (L.name, floor, rc, round(100 * rc / floor)))
    if "--show" in sys.argv:
        for L in levels:
            L.show()
    spec = {"title": "Les Sept Sceaux d'Atlas Noir", "levels": export(levels)}
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "spec.json")
    open(path, "w", encoding="utf-8").write(json.dumps(spec, ensure_ascii=False, indent=1) + "\n")
    print("OK :", len(levels), "niveaux ->", path)


main()
