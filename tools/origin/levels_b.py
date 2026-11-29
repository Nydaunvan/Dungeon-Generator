"""Niveaux 3 à 5 du Donjon d'Origine (cartes de maps.py, contenu placé à la main)."""
from lib import from_map
from levels_a import potion, trap, gear, chest, fountain, scroll, plaque, levers


def level3():
    L = from_map(3, "lvl3", "Les Ruines Oubliées", "ruins")
    L.start = (13, 17, 0)
    L.set(13, 17, "S"); L.set(1, 1, "S")
    L.stairs.append({"id": "st_2_fwd", "x": 1, "y": 1, "action": {"type": "level", "targetId": "lvl4"}, "locked": True})
    L.stairs.append({"id": "st_2_back", "x": 13, "y": 17, "action": {"type": "level", "targetId": "lvl2"}})
    # A (17,11) 3x5, B (23,11), C (19,3) 5x3, D (11,1), E (9,9), F (3,3), G (1,11) repaire du boss (cul-de-sac au bout du couloir du fond)
    L.style(18, 13, "commune"); L.style(24, 12, "cellier"); L.style(21, 4, "ruine"); L.style(12, 2, "autel"); L.style(10, 10, "humide"); L.style(4, 4, "ruine")
    fountain(L, "fountain_2", 4, 3)
    potion(L, "pot_2_a", 7, 5)
    potion(L, "pot_2_b", 9, 13, "stamina")
    potion(L, "pot_2_c", 23, 17)
    trap(L, "trap_2_a", "rune", 7, 3)
    trap(L, "trap_2_b", "pit", 13, 9)
    trap(L, "trap_2_c", "dart", 9, 15)
    gear(L, "wp_2", "weapon", 11, 7, "rare", wt="staff")
    gear(L, "ar_2", "armor", 1, 4, "uncommon", slot="body")
    gear(L, "jw_2", "jewelry", 18, 13, "rare")
    scroll(L, "scroll_2", 21, 17, "spell_nature1")
    chest(L, "chest_2_a", 25, 12, 36, [{"gen": "weapon", "wt": "dagger", "rarity": "epic", "source": "chest"}, {"gen": "potion", "kind": "heal"}])
    # cloches : à sonner dans l'ordre ; coffre caché dans la salle voisine du couloir
    gid = "mg_2_0"
    chest(L, "mech_2_0_chest", 18, 15, 38, [{"gen": "potion", "kind": "heal"}, {"gen": "jewelry", "rarity": "epic", "source": "chest"}], hidden=True)
    for k, (x, y, p) in enumerate([(10, 9, 1), (12, 3, 0), (21, 5, 2)]):
        it = {"id": "mech_2_0_%d" % k, "name": "Cloche", "icon": "🔔", "x": x, "y": y, "type": "bell", "group": gid, "order": k + 1, "pitch": p}
        if k == 2:
            it["switchRevealItemId"] = "mech_2_0_chest"
        L.add(it)
    plaque(L, "mech_2_0_plaque", 19, 3, gid)
    # mur fissuré : au fond d'une impasse, coffre caché dans la salle de l'est
    chest(L, "mech_2_1_chest", 24, 13, 40, [{"gen": "potion", "kind": "heal"}, {"gen": "armor", "slot": "feet", "rarity": "rare", "source": "chest"}], hidden=True)
    L.add({"id": "mech_2_1", "name": "Mur fissuré", "icon": "🧱", "x": 3, "y": 1, "type": "crack", "wall": "N", "crackForce": 52, "trapDmgMin": 1, "trapDmgMax": 4, "switchRevealItemId": "mech_2_1_chest"})
    # fosse à franchir : elle garde le repaire du boss ; la corde est au fond d'une impasse
    L.add({"id": "mech_2_2", "name": "Fosse à franchir", "icon": "🕳️", "x": 1, "y": 9, "type": "chasm", "needKey": True, "trapDmgMin": 3, "trapDmgMax": 7})
    L.add({"id": "mech_2_2_rope", "name": "Corde et grappin", "icon": "@icon:misc_key", "x": 5, "y": 11, "type": "key", "opensDoorId": "mech_2_2"})
    L.mon({"id": "mon_2_0", "icon": "mon_moine_decharne", "x": 9, "y": 5, "patrol": 5, "atk": 2.1, "ability": "spell_holy1", "status": True, "rage": [42, 24]})
    L.mon({"id": "mon_2_1", "icon": "mon_chien_ossuaire", "x": 7, "y": 13, "patrol": 5, "atk": 1.7, "group": 2, "status": True})
    L.mon({"id": "mon_2_2", "icon": "mon_porte_pustules", "x": 3, "y": 15, "patrol": 4, "atk": 2.4, "status": True, "ability": "spell_nature1"})
    L.mon({"id": "mon_2_3", "icon": "mon_veuve", "x": 21, "y": 4, "patrol": 4, "atk": 1.9, "status": True})
    L.mon({"id": "boss_2", "icon": "boss_matriarche_sutures", "x": 2, "y": 12, "boss": True})
    return L


def level4():
    L = from_map(4, "lvl4", "Le Temple des Murmures", "temple")
    L.start = (1, 17, 0)
    L.set(1, 17, "S"); L.set(19, 9, "S")
    L.stairs.append({"id": "st_3_fwd", "x": 19, "y": 9, "action": {"type": "level", "targetId": "lvl5"}, "locked": True})
    L.stairs.append({"id": "st_3_back", "x": 1, "y": 17, "action": {"type": "level", "targetId": "lvl3"}})
    # A (3,11), B (3,3) 5x3 nef, C (19,13) 5x3, D (25,9), E (21,3) sacristie, F (13,1), G (11,9) repaire du boss
    L.style(5, 4, "commune"); L.style(21, 14, "humide"); L.style(26, 10, "armes"); L.style(4, 12, "bibliotheque"); L.style(14, 2, "ruine")
    potion(L, "pot_3_a", 2, 7)
    potion(L, "pot_3_b", 27, 7, "stamina")
    potion(L, "pot_3_c", 9, 17)
    trap(L, "trap_3_a", "pit", 14, 5)
    trap(L, "trap_3_b", "gas", 9, 5)
    trap(L, "trap_3_c", "dart", 21, 7)
    trap(L, "trap_3_d", "spikes", 16, 15)
    gear(L, "wp_3", "weapon", 7, 5, "rare", wt="bow")
    gear(L, "ar_3", "armor", 27, 13, "epic", slot="head")
    gear(L, "jw_3", "jewelry", 17, 3, "rare")
    scroll(L, "scroll_3", 1, 5, "spell_holy1")
    # sacristie : deux coffres (salle « trésor »)
    chest(L, "chest_3_a", 21, 3, 44, [{"gen": "weapon", "wt": "mace", "rarity": "epic", "source": "chest"}, {"gen": "potion", "kind": "heal"}, {"gen": "potion", "kind": "stamina"}])
    chest(L, "chest_3_b", 23, 3, 40, [{"gen": "armor", "slot": "body", "rarity": "epic", "source": "chest"}])
    # livres-clés : trois pages dans trois salles ; coffre caché dans la chapelle du nord
    gid = "mg_3_0"
    chest(L, "mech_3_0_chest", 14, 3, 46, [{"gen": "potion", "kind": "heal"}, {"gen": "jewelry", "rarity": "epic", "source": "chest"}], hidden=True)
    for k, (x, y) in enumerate([(4, 12), (26, 9), (21, 15)]):
        it = {"id": "mech_3_0_%d" % k, "name": "Page %s" % ["I", "II", "III"][k], "icon": "📖", "x": x, "y": y, "type": "tome", "group": gid, "order": 0,
              "text": ["« …quand les flammes veillent, la pierre cède… »", "« …mais seul celui qui a lu chaque page… »", "« …trouvera ce que les anciens ont caché. »"][k]}
        if k == 2:
            it["switchRevealItemId"] = "mech_3_0_chest"
        L.add(it)
    # autel d'offrande (or) dans la nef, coffre caché dans la salle de l'est
    chest(L, "mech_3_1_chest", 27, 11, 48, [{"gen": "potion", "kind": "heal"}, {"gen": "weapon", "wt": "sword", "rarity": "legendary", "source": "boss"}], hidden=True)
    L.add({"id": "mech_3_1", "name": "Autel / balance d'offrande", "icon": "🛐", "x": 5, "y": 3, "type": "offering", "style": "altar", "offerMode": "gold", "offerGold": 66, "offerCategory": "potion",
           "offerCount": 2, "offerHealPct": 30, "switchRevealItemId": "mech_3_1_chest"})
    L.mon({"id": "mon_3_0", "icon": "mon_veuve", "x": 11, "y": 1, "patrol": 4, "atk": 1.9, "status": True, "ability": "spell_holy1"})
    L.mon({"id": "mon_3_1", "icon": "mon_porte_pustules", "x": 5, "y": 4, "patrol": 4, "atk": 2.4, "status": True, "rage": [38, 22]})
    L.mon({"id": "mon_3_2", "icon": "mon_chien_ossuaire", "x": 25, "y": 3, "patrol": 5, "atk": 1.7, "group": 3, "status": True})
    L.mon({"id": "mon_3_3", "icon": "mon_nourrice_putride", "x": 13, "y": 13, "patrol": 4, "atk": 2.3, "status": True, "ability": "spell_nature1"})
    L.mon({"id": "mon_3_4", "icon": "mon_veilleur_os", "x": 7, "y": 17, "patrol": 3, "atk": 2.0, "ability": "spell_arc1"})
    L.mon({"id": "boss_3", "icon": "boss_abbe_mille_plaies", "x": 12, "y": 10, "boss": True})
    return L


def level5():
    L = from_map(5, "lvl5", "Les Galeries de Givre", "ice")
    L.start = (25, 19, 0)
    L.set(25, 19, "S"); L.set(1, 1, "S")
    L.stairs.append({"id": "st_4_fwd", "x": 1, "y": 1, "action": {"type": "level", "targetId": "lvl6"}, "locked": True})
    L.stairs.append({"id": "st_4_back", "x": 25, "y": 19, "action": {"type": "level", "targetId": "lvl4"}})
    # A (23,9), B (17,15) 5x3, C (11,13), D (3,11) 3x5, E (11,5) fontaine, F (19,1) 5x3, G (3,3) repaire du boss
    L.style(24, 10, "commune"); L.style(19, 16, "humide"); L.style(12, 14, "cellier"); L.style(4, 13, "bibliotheque"); L.style(12, 6, "autel"); L.style(21, 2, "ruine")
    fountain(L, "fountain_4", 12, 5)
    potion(L, "pot_4_a", 1, 13)
    potion(L, "pot_4_b", 17, 13, "stamina")
    potion(L, "pot_4_c", 10, 19)
    trap(L, "trap_4_a", "pit", 21, 13)
    trap(L, "trap_4_b", "pit", 9, 7)
    trap(L, "trap_4_c", "rune", 8, 3)
    trap(L, "trap_4_d", "dart", 13, 17)
    gear(L, "wp_4", "weapon", 25, 6, "epic", wt="axe")
    gear(L, "ar_4", "armor", 1, 6, "rare", slot="hands")
    gear(L, "jw_4", "jewelry", 9, 1, "epic")
    scroll(L, "scroll_4", 19, 9, "spell_elementalist2")
    chest(L, "chest_4_a", 19, 15, 50, [{"gen": "armor", "slot": "body", "rarity": "epic", "source": "chest"}, {"gen": "potion", "kind": "heal"}])
    chest(L, "chest_4_b", 22, 1, 52, [{"gen": "jewelry", "rarity": "epic", "source": "chest"}, {"gen": "potion", "kind": "stamina"}])
    # dalles à runes : à fouler dans l'ordre ; coffre caché dans la salle de la fontaine
    gid = "mg_4_0"
    chest(L, "mech_4_0_chest", 11, 7, 54, [{"gen": "potion", "kind": "heal"}, {"gen": "weapon", "wt": "dagger", "rarity": "epic", "source": "chest"}], hidden=True)
    for k, (x, y, sy) in enumerate([(25, 11, 2), (18, 16, 0), (12, 14, 4)]):
        it = {"id": "mech_4_0_%d" % k, "name": "Dalle à rune", "icon": "⬇️", "x": x, "y": y, "type": "plate", "group": gid, "order": k + 1, "symbol": sy, "trapDmgMin": 5, "trapDmgMax": 9}
        if k == 2:
            it["switchRevealItemId"] = "mech_4_0_chest"
        L.add(it)
    plaque(L, "mech_4_0_plaque", 11, 13, gid)
    # statues : à tourner vers la bonne face ; coffre caché dans la salle nord-est
    gid2 = "mg_4_1"
    chest(L, "mech_4_1_chest", 23, 3, 56, [{"gen": "potion", "kind": "heal"}, {"gen": "armor", "slot": "feet", "rarity": "epic", "source": "chest"}], hidden=True)
    for k, (x, y, fc, tg) in enumerate([(4, 12, 0, 1), (21, 2, 3, 2), (6, 7, 1, 3)]):
        it = {"id": "mech_4_1_%d" % k, "name": "Gardien %s" % ["I", "II", "III"][k], "icon": "🗿", "x": x, "y": y, "type": "statue", "group": gid2, "order": 0, "facing": fc, "targetFacing": tg}
        if k == 2:
            it["switchRevealItemId"] = "mech_4_1_chest"
        L.add(it)
    plaque(L, "mech_4_1_plaque", 4, 15, gid2)
    L.mon({"id": "mon_4_0", "icon": "mon_gardien_vertebres", "x": 2, "y": 15, "patrol": 4, "atk": 2.6, "status": True, "rage": [40, 25]})
    L.mon({"id": "mon_4_1", "icon": "mon_porte_cercueil", "x": 20, "y": 16, "patrol": 4, "atk": 2.5, "status": True, "group": 2, "ability": "spell_frost1"})
    L.mon({"id": "mon_4_2", "icon": "mon_veuve", "x": 9, "y": 3, "patrol": 4, "atk": 1.9, "status": True})
    L.mon({"id": "mon_4_3", "icon": "mon_chien_ossuaire", "x": 20, "y": 2, "patrol": 5, "atk": 1.7, "status": True, "group": 2})
    L.mon({"id": "mon_4_4", "icon": "mon_fossoyeur", "x": 13, "y": 9, "patrol": 4, "atk": 2.8, "status": True, "ability": "spell_arc1"})
    L.mon({"id": "boss_4", "icon": "boss_bourreau_cendre", "x": 4, "y": 4, "boss": True})
    return L
