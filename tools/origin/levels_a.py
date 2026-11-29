"""Niveaux 1 à 3 du Donjon d'Origine (cartes et contenu). Voir layout.py."""
from lib import Level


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


def chest(L, id_, x, y, wall, gold, contents, hidden=False):
    c = {"id": id_, "name": "Coffre", "icon": "@icon:chest", "x": x, "y": y, "type": "chest", "wall": wall, "gold": gold, "contents": contents}
    if hidden:
        c["name"] = "Coffre dissimulé"
        c["startHidden"] = True
    return L.add(c)


def fountain(L, id_, x, y, name="Fontaine de vie"):
    return L.add({"id": id_, "name": name, "icon": "@icon:misc_fountain", "x": x, "y": y, "type": "fountain"})


def level1():
    L = Level(0, "lvl1", "Les Caves Supérieures", "stone", 27, 19)
    # salles
    L.room(1, 1, 4, 3)       # A  arrivée
    L.room(8, 1, 7, 5)       # B  grande salle
    L.room(21, 1, 5, 4)      # C  caveau (porte verrouillée)
    L.room(1, 8, 5, 5)       # D  bibliothèque
    L.room(8, 9, 6, 5)       # E  salle des leviers
    L.room(17, 10, 7, 7)     # F  repaire du boss
    # couloirs
    L.corr(5, 2, 7, 2)       # A-B
    L.corr(15, 3, 20, 3)     # B-C (porte en 20,3)
    L.corr(2, 4, 2, 7)       # A-D
    L.corr(10, 6, 10, 8)     # B-E
    L.corr(6, 10, 7, 10)     # D-E
    L.corr(14, 12, 16, 12)   # E-F
    L.corr(24, 13, 25, 13)   # sortie
    L.set(20, 3, "D")
    L.set(25, 13, "S")
    L.start = (1, 1, 1)
    L.doors.append({"id": "door_0", "x": 20, "y": 3, "locked": True})
    L.stairs.append({"id": "st_0_fwd", "x": 25, "y": 13, "action": {"type": "level", "targetId": "lvl2"}, "locked": True})
    # styles des salles (A: cellier, B: armurerie, D: bibliothèque, E: ruine)
    L.style(2, 2, "cellier"); L.style(10, 3, "armes"); L.style(3, 10, "bibliotheque"); L.style(10, 11, "ruine")
    # --- objets
    fountain(L, "fountain_0", 11, 1)
    potion(L, "pot_0_a", 14, 5)
    potion(L, "pot_0_b", 1, 12, "stamina")
    trap(L, "trap_0_a", "spikes", 10, 7)
    trap(L, "trap_0_b", "dart", 7, 10)
    trap(L, "trap_0_c", "gas", 15, 12)
    L.add({"id": "key_0", "name": "Clé du niveau 1", "icon": "@icon:misc_key", "x": 5, "y": 12, "type": "key", "opensDoorId": "door_0"})
    gear(L, "wp_0", "weapon", 2, 6, "uncommon", wt="sword")
    gear(L, "ar_0", "armor", 4, 1, "common", slot="body")
    gear(L, "jw_0", "jewelry", 13, 1, "uncommon")
    L.add({"id": "scroll_0", "gen": "scroll", "name": "Parchemin", "icon": "@icon:misc_scroll", "x": 3, "y": 9, "type": "scroll", "spellId": "spell_fire1"})
    # coffres du caveau (salle « trésor » d'office)
    chest(L, "chest_0_a", 25, 1, "N", 22, [{"gen": "weapon", "wt": "axe", "rarity": "rare", "source": "chest"}, {"gen": "potion", "kind": "heal"}])
    chest(L, "chest_0_b", 21, 4, "S", 18, [{"gen": "jewelry", "rarity": "uncommon"}, {"gen": "potion", "kind": "stamina"}])
    # --- énigme : trois leviers à tirer dans l'ordre (plaque d'indice), coffre caché
    gid = "mg_0_0"
    chest(L, "mech_0_0_chest", 8, 13, "O", 24, [{"gen": "potion", "kind": "heal"}, {"gen": "armor", "slot": "head", "rarity": "rare", "source": "chest"}], hidden=True)
    for k, (x, y) in enumerate([(8, 9), (13, 9), (13, 13)]):
        it = {"id": "mech_0_0_%d" % k, "name": "Levier ou vanne", "icon": "@icon:misc_lever", "x": x, "y": y, "type": "switch", "group": gid, "order": k + 1, "color": [0, 2, 4][k], "style": "lever"}
        if k == 2:
            it["switchRevealItemId"] = "mech_0_0_chest"
        L.add(it)
    L.add({"id": "mech_0_0_plaque", "name": "Plaque gravée", "icon": "📜", "x": 10, "y": 13, "type": "inscription", "text": "", "hintGroup": gid})
    # --- monstres : palier 1
    L.mon({"id": "mon_0_0", "icon": "mon_rampant_suture", "x": 12, "y": 4, "group": 2, "patrol": 4, "atk": 2.2})
    L.mon({"id": "mon_0_1", "icon": "mon_porc_cadavre", "x": 11, "y": 12, "patrol": 5, "atk": 2.4, "rage": [46, 21], "status": True})
    L.mon({"id": "mon_0_2", "icon": "mon_mange_main", "x": 3, "y": 11, "patrol": 4, "atk": 1.8, "ability": "spell_arc1"})
    L.mon({"id": "mon_0_3", "icon": "mon_crane_murmure", "x": 23, "y": 3, "patrol": 3, "atk": 2.0, "ability": "spell_frost1"})
    L.mon({"id": "boss_0", "icon": "boss_roi_pierres", "x": 20, "y": 13, "boss": True})
    return L


def level2():
    L = Level(1, "lvl2", "La Crypte Profonde", "damp", 27, 19)
    L.room(1, 13, 5, 5)       # A  arrivée
    L.room(8, 13, 6, 5)       # B  marché du marchand ambulant
    L.room(1, 6, 6, 5)        # C  ossuaire
    L.room(10, 4, 7, 5)       # D  crypte centrale (braseros)
    L.room(20, 2, 5, 5)       # G  chapelle haute
    L.room(19, 12, 7, 6)      # F  repaire du boss
    L.corr(6, 15, 7, 15)      # A-B
    L.corr(3, 11, 3, 12)      # A-C
    L.corr(7, 8, 9, 8)        # C-D
    L.corr(12, 9, 12, 12)     # D-B
    L.corr(17, 4, 19, 4)      # D-G
    L.corr(14, 15, 18, 15)    # B-F (hache pendulaire)
    L.corr(22, 9, 22, 11)     # sortie (S en 22,9)
    L.set(22, 9, "S")
    L.start = (1, 17, 0)
    L.set(1, 17, "S")
    L.stairs.append({"id": "st_1_fwd", "x": 22, "y": 9, "action": {"type": "level", "targetId": "lvl3"}, "locked": True})
    L.stairs.append({"id": "st_1_back", "x": 1, "y": 17, "action": {"type": "level", "targetId": "lvl1", "targetX": 25, "targetY": 13, "targetDir": 3}})
    L.style(3, 15, "commune"); L.style(3, 8, "humide"); L.style(13, 6, "cellier"); L.style(22, 4, "autel")
    L.merchant = (10, 17)
    # objets
    potion(L, "pot_1_a", 5, 13)
    potion(L, "pot_1_b", 16, 8, "stamina")
    potion(L, "pot_1_c", 24, 16)
    trap(L, "trap_1_a", "gas", 8, 8)
    trap(L, "trap_1_b", "spikes", 3, 12)
    trap(L, "trap_1_c", "rune", 12, 10)
    gear(L, "wp_1", "weapon", 6, 7, "uncommon", wt="mace")
    gear(L, "ar_1", "armor", 20, 6, "uncommon", slot="feet")
    gear(L, "jw_1", "jewelry", 15, 5, "rare")
    L.add({"id": "scroll_1", "gen": "scroll", "name": "Parchemin", "icon": "@icon:misc_scroll", "x": 1, "y": 10, "type": "scroll", "spellId": "spell_frost1"})
    chest(L, "chest_1_a", 24, 2, "N", 30, [{"gen": "armor", "slot": "hands", "rarity": "rare", "source": "chest"}, {"gen": "potion", "kind": "heal"}])
    # hache pendulaire et son interrupteur de contrepoids
    L.add({"id": "pend_1", "name": "Hache pendulaire", "icon": "🪓", "x": 16, "y": 15, "type": "pendulum", "axis": "ew", "permanent": True, "leverId": "pend_lever_1",
           "trapDmgMin": 2 + int(1 * 0.8), "trapDmgMax": 5 + int(1 * 1.2)})
    L.add({"id": "pend_lever_1", "name": "Interrupteur de contrepoids", "icon": "@icon:misc_lever", "x": 13, "y": 17, "type": "switch", "switchDisarmsId": "pend_1"})
    # braseros : allumer les trois ; coffre caché dans l'ossuaire
    gid = "mg_1_0"
    chest(L, "mech_1_0_chest", 1, 6, "O", 28, [{"gen": "potion", "kind": "heal"}, {"gen": "potion", "kind": "stamina"}], hidden=True)
    for k, (x, y) in enumerate([(10, 4), (16, 4), (13, 8)]):
        it = {"id": "mech_1_0_%d" % k, "name": "Brasero %s" % ["I", "II", "III"][k], "icon": "🔥", "x": x, "y": y, "type": "brazier", "burnTicks": 44, "group": gid, "order": 0}
        if k == 2:
            it["switchRevealItemId"] = "mech_1_0_chest"
        L.add(it)
    L.add({"id": "mech_1_0_plaque", "name": "Plaque gravée", "icon": "📜", "x": 13, "y": 4, "type": "inscription", "text": "", "hintGroup": gid})
    # prisonnier en cage : clé dans l'ossuaire, coffre caché à la chapelle
    chest(L, "mech_1_1_chest", 20, 2, "N", 34, [{"gen": "potion", "kind": "heal"}], hidden=True)
    L.add({"id": "mech_1_1", "name": "Prisonnier en cage", "icon": "⛓️", "x": 5, "y": 17, "type": "prisoner", "wall": "S", "needKey": True, "rewardGold": 30,
           "text": "Merci ! Ils cachent un butin non loin d'ici : cherchez ce qui n'est pas à sa place.", "switchRevealItemId": "mech_1_1_chest"})
    L.add({"id": "mech_1_1_key", "name": "Clé de la cage", "icon": "@icon:misc_key", "x": 6, "y": 10, "type": "key", "opensDoorId": "mech_1_1"})
    # monstres : paliers 1 et 2
    L.mon({"id": "mon_1_0", "icon": "mon_crache_os", "x": 4, "y": 8, "patrol": 4, "atk": 2.2, "ability": "spell_frost1", "status": True})
    L.mon({"id": "mon_1_1", "icon": "mon_veilleur_os", "x": 22, "y": 4, "patrol": 4, "atk": 2.0, "rage": [40, 25], "status": True})
    L.mon({"id": "mon_1_2", "icon": "mon_nourrice_putride", "x": 4, "y": 14, "patrol": 4, "atk": 2.3, "status": True, "group": 2})
    L.mon({"id": "mon_1_3", "icon": "mon_mange_main", "x": 16, "y": 7, "patrol": 3, "atk": 1.9, "ability": "spell_nature1"})
    L.mon({"id": "boss_1", "icon": "boss_mere_des_vers", "x": 22, "y": 15, "boss": True})
    return L
