"""Niveaux 1 et 2 du Donjon d'Origine : cartes dessinées par draw.py (maps.py), contenu placé à la main. Voir layout.py."""
from lib import from_map


def potion(L, id_, x, y, kind="heal"):
    t = L.idx // 3
    if kind == "heal":
        return L.add({"id": id_, "gen": "potion", "name": "Potion de soin", "icon": "@icon:potion_heal", "x": x, "y": y, "type": "potion", "heal": 12 + t * 8})
    return L.add({"id": id_, "gen": "potion", "name": "Potion d'endurance", "icon": "@icon:potion_endurance", "x": x, "y": y, "type": "potion", "staminaRestore": 18 + t * 9})


def trap(L, id_, kind, x, y):
    i = L.idx
    names = {"spikes": ("Pointes au sol", "🔺"), "dart": ("Fléchettes dissimulées", "🎯"), "pit": ("Fosse dissimulée", "🕳️"), "gas": ("Vapeurs toxiques", "☠️"), "rune": ("Rune de flammes", "🔥")}
    n, ic = names[kind]
    return L.add({"id": id_, "name": n, "icon": ic, "x": x, "y": y, "type": "trap", "trapKind": kind, "permanent": True,
                  "trapDmgMin": 2 + int(i * 0.8), "trapDmgMax": 5 + int(i * 1.2)})


def gear(L, id_, gen, x, y, rarity, **kw):
    d = {"id": id_, "gen": gen, "x": x, "y": y, "rarity": rarity}
    d.update(kw)
    return L.add(d)


def chest(L, id_, x, y, gold, contents, hidden=False, wall=None):
    w = L.wall_side(x, y, wall)
    assert w, ("coffre sans mur", id_, x, y)
    c = {"id": id_, "name": "Coffre", "icon": "@icon:chest", "x": x, "y": y, "type": "chest", "wall": w, "gold": gold, "contents": contents}
    if hidden:
        c["name"] = "Coffre dissimulé"
        c["startHidden"] = True
    return L.add(c)


def fountain(L, id_, x, y, name="Fontaine de vie"):
    return L.add({"id": id_, "name": name, "icon": "@icon:misc_fountain", "x": x, "y": y, "type": "fountain"})


def scroll(L, id_, x, y, spell):
    return L.add({"id": id_, "gen": "scroll", "name": "Parchemin", "icon": "@icon:misc_scroll", "x": x, "y": y, "type": "scroll", "spellId": spell})


def plaque(L, id_, x, y, group):
    return L.add({"id": id_, "name": "Plaque gravée", "icon": "📜", "x": x, "y": y, "type": "inscription", "text": "", "hintGroup": group})


def levers(L, n, pts, gid, chest_id, style="lever", colors=(0, 2, 4)):
    """Trois leviers (ou vannes) à actionner dans l'ordre ; le dernier révèle le coffre caché."""
    for k, (x, y) in enumerate(pts):
        it = {"id": "mech_%d_%d" % (n, k) if False else "%s_%d" % (gid, k), "name": "Levier ou vanne", "icon": "@icon:misc_lever", "x": x, "y": y, "type": "switch",
              "group": gid, "order": k + 1, "color": colors[k], "style": style}
        if k == len(pts) - 1:
            it["switchRevealItemId"] = chest_id
        L.add(it)


def level1():
    L = from_map(1, "lvl1", "Les Caves Supérieures", "stone")
    L.start = (1, 17, 0)
    L.set(25, 1, "S")
    # le caveau (3x3) n'a plus qu'une entrée : la porte verrouillée
    L.set(24, 5, "#"); L.set(20, 5, "D")
    L.doors.append({"id": "door_0", "x": 20, "y": 5, "locked": True})
    L.stairs.append({"id": "st_0_fwd", "x": 25, "y": 1, "action": {"type": "level", "targetId": "lvl2"}, "locked": True})
    # styles : A cellier (3,11 5x3), B armurerie (5,3), C ruine (13,9), D bibliothèque (19,13)
    L.style(4, 12, "cellier"); L.style(6, 4, "armes"); L.style(14, 10, "ruine"); L.style(21, 14, "bibliotheque")
    fountain(L, "fountain_0", 6, 3)
    potion(L, "pot_0_a", 16, 5)
    potion(L, "pot_0_b", 1, 13, "stamina")
    trap(L, "trap_0_a", "spikes", 17, 10)
    trap(L, "trap_0_b", "dart", 9, 17)
    trap(L, "trap_0_c", "gas", 10, 7)
    L.add({"id": "key_0", "name": "Clé du niveau 1", "icon": "@icon:misc_key", "x": 13, "y": 15, "type": "key", "opensDoorId": "door_0"})
    gear(L, "wp_0", "weapon", 7, 13, "uncommon", wt="sword")
    gear(L, "ar_0", "armor", 7, 5, "common", slot="body")
    gear(L, "jw_0", "jewelry", 1, 1, "uncommon")
    scroll(L, "scroll_0", 3, 3, "spell_fire1")
    # caveau (salle « trésor » d'office)
    chest(L, "chest_0_a", 22, 5, 22, [{"gen": "weapon", "wt": "axe", "rarity": "rare", "source": "chest"}, {"gen": "potion", "kind": "heal"}])
    chest(L, "chest_0_b", 22, 7, 18, [{"gen": "jewelry", "rarity": "uncommon"}, {"gen": "potion", "kind": "stamina"}])
    # énigme : trois leviers à tirer dans l'ordre (plaque d'indice), coffre caché
    gid = "mg_0_0"
    chest(L, "mech_0_0_chest", 3, 13, 24, [{"gen": "potion", "kind": "heal"}, {"gen": "armor", "slot": "head", "rarity": "rare", "source": "chest"}], hidden=True)
    levers(L, 0, [(13, 9), (5, 5), (15, 13)], gid, "mech_0_0_chest")
    plaque(L, "mech_0_0_plaque", 14, 11, gid)
    L.mon({"id": "mon_0_0", "icon": "mon_rampant_suture", "x": 14, "y": 5, "group": 2, "patrol": 4, "atk": 2.2})
    L.mon({"id": "mon_0_1", "icon": "mon_porc_cadavre", "x": 14, "y": 12, "patrol": 5, "atk": 2.4, "rage": [46, 21], "status": True})
    L.mon({"id": "mon_0_2", "icon": "mon_mange_main", "x": 5, "y": 12, "patrol": 4, "atk": 1.8, "ability": "spell_arc1"})
    L.mon({"id": "mon_0_3", "icon": "mon_crane_murmure", "x": 21, "y": 14, "patrol": 3, "atk": 2.0, "ability": "spell_frost1"})
    L.mon({"id": "boss_0", "icon": "boss_roi_pierres", "x": 15, "y": 2, "boss": True})
    return L


def level2():
    L = from_map(2, "lvl2", "La Crypte Profonde", "damp")
    L.start = (1, 17, 0)
    L.set(1, 17, "S"); L.set(5, 1, "S")
    L.stairs.append({"id": "st_1_fwd", "x": 5, "y": 1, "action": {"type": "level", "targetId": "lvl3"}, "locked": True})
    L.stairs.append({"id": "st_1_back", "x": 1, "y": 17, "action": {"type": "level", "targetId": "lvl1"}})
    # A (21,15) prisonnier, B (7,11) marché du marchand ambulant, C (17,11), D (23,7), E (17,1) chapelle, F (1,1), G (9,3) repaire du boss
    L.style(22, 16, "humide"); L.style(9, 12, "commune"); L.style(18, 12, "cellier"); L.style(24, 8, "ruine"); L.style(19, 2, "autel"); L.style(2, 2, "bibliotheque")
    L.merchant = (9, 13)
    potion(L, "pot_1_a", 5, 15)
    potion(L, "pot_1_b", 19, 8, "stamina")
    potion(L, "pot_1_c", 25, 17)
    trap(L, "trap_1_a", "gas", 5, 17)
    trap(L, "trap_1_b", "spikes", 12, 17)
    trap(L, "trap_1_c", "rune", 14, 13)
    gear(L, "wp_1", "weapon", 9, 11, "uncommon", wt="mace")
    gear(L, "ar_1", "armor", 19, 1, "uncommon", slot="feet")
    gear(L, "jw_1", "jewelry", 15, 5, "rare")
    scroll(L, "scroll_1", 3, 9, "spell_frost1")
    chest(L, "chest_1_a", 21, 3, 30, [{"gen": "armor", "slot": "hands", "rarity": "rare", "source": "chest"}, {"gen": "potion", "kind": "heal"}])
    # hache pendulaire sur le couloir qui mène à l'escalier (derrière le boss) ; interrupteur de contrepoids au bout de l'impasse voisine
    L.add({"id": "pend_1", "name": "Hache pendulaire", "icon": "🪓", "x": 8, "y": 1, "type": "pendulum", "axis": "ew", "permanent": True, "leverId": "pend_lever_1",
           "trapDmgMin": 2 + int(1 * 0.8), "trapDmgMax": 5 + int(1 * 1.2)})
    L.add({"id": "pend_lever_1", "name": "Interrupteur de contrepoids", "icon": "@icon:misc_lever", "x": 15, "y": 1, "type": "switch", "switchDisarmsId": "pend_1"})
    # braseros : allumer les trois ; coffre caché dans la bibliothèque
    gid = "mg_1_0"
    chest(L, "mech_1_0_chest", 2, 1, 28, [{"gen": "potion", "kind": "heal"}, {"gen": "potion", "kind": "stamina"}], hidden=True)
    for k, (x, y) in enumerate([(17, 1), (25, 7), (19, 13)]):
        it = {"id": "mech_1_0_%d" % k, "name": "Brasero %s" % ["I", "II", "III"][k], "icon": "🔥", "x": x, "y": y, "type": "brazier", "burnTicks": 44, "group": gid, "order": 0}
        if k == 2:
            it["switchRevealItemId"] = "mech_1_0_chest"
        L.add(it)
    plaque(L, "mech_1_0_plaque", 19, 3, gid)
    # prisonnier en cage : clé au fond d'une impasse, coffre caché dans la salle voisine
    chest(L, "mech_1_1_chest", 25, 8, 34, [{"gen": "potion", "kind": "heal"}], hidden=True)
    L.add({"id": "mech_1_1", "name": "Prisonnier en cage", "icon": "⛓️", "x": 22, "y": 17, "type": "prisoner", "wall": "S", "needKey": True, "rewardGold": 30,
           "text": "Merci ! Ils cachent un butin non loin d'ici : cherchez ce qui n'est pas à sa place.", "switchRevealItemId": "mech_1_1_chest"})
    L.add({"id": "mech_1_1_key", "name": "Clé de la cage", "icon": "@icon:misc_key", "x": 11, "y": 15, "type": "key", "opensDoorId": "mech_1_1"})
    L.mon({"id": "mon_1_0", "icon": "mon_crache_os", "x": 5, "y": 9, "patrol": 4, "atk": 2.2, "ability": "spell_frost1", "status": True})
    L.mon({"id": "mon_1_1", "icon": "mon_veilleur_os", "x": 19, "y": 2, "patrol": 4, "atk": 2.0, "rage": [40, 25], "status": True})
    L.mon({"id": "mon_1_2", "icon": "mon_nourrice_putride", "x": 14, "y": 15, "patrol": 4, "atk": 2.3, "status": True, "group": 2})
    L.mon({"id": "mon_1_3", "icon": "mon_mange_main", "x": 14, "y": 13, "patrol": 3, "atk": 1.9, "ability": "spell_nature1"})
    L.mon({"id": "boss_1", "icon": "boss_mere_des_vers", "x": 10, "y": 4, "boss": True})
    return L
