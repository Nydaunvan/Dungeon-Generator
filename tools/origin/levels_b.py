"""Niveaux 3 à 5 du Donjon d'Origine."""
from lib import Level
from levels_a import potion, trap, gear, chest, fountain


def level3():
    L = Level(2, "lvl3", "Les Ruines Oubliées", "ruins", 27, 19)
    L.room(21, 1, 5, 4)       # A arrivée
    L.room(8, 1, 10, 6)       # B grande salle en ruine
    L.room(1, 2, 5, 5)        # C chapelle
    L.room(1, 11, 6, 6)       # D cellier
    L.room(9, 10, 7, 7)       # E salle commune
    L.room(19, 11, 7, 7)      # F repaire du boss
    L.corr(18, 2, 20, 2)      # A-B
    L.corr(6, 4, 7, 4)        # B-C
    L.corr(3, 7, 3, 10)       # C-D
    L.corr(12, 7, 12, 9)      # B-E
    L.corr(7, 13, 8, 13)      # D-E
    L.corr(16, 14, 18, 14)    # E-F (fosse)
    L.corr(22, 8, 22, 10)     # sortie (S en 22,8)
    L.corr(3, 17, 3, 17)      # cul-de-sac (mur fissuré)
    L.set(22, 8, "S")
    L.start = (25, 1, 3)
    L.set(25, 1, "S")
    L.stairs.append({"id": "st_2_fwd", "x": 22, "y": 8, "action": {"type": "level", "targetId": "lvl4"}, "locked": True})
    L.stairs.append({"id": "st_2_back", "x": 25, "y": 1, "action": {"type": "level", "targetId": "lvl2", "targetX": 22, "targetY": 9, "targetDir": 2}})
    L.style(23, 3, "ruine"); L.style(12, 3, "ruine"); L.style(3, 4, "autel"); L.style(3, 14, "cellier"); L.style(12, 13, "commune")
    fountain(L, "fountain_2", 3, 2)
    potion(L, "pot_2_a", 5, 6)
    potion(L, "pot_2_b", 14, 16, "stamina")
    potion(L, "pot_2_c", 24, 16)
    trap(L, "trap_2_a", "rune", 7, 4)
    trap(L, "trap_2_b", "pit", 12, 8)
    trap(L, "trap_2_c", "dart", 3, 9)
    gear(L, "wp_2", "weapon", 17, 6, "rare", wt="staff")
    gear(L, "ar_2", "armor", 1, 16, "uncommon", slot="body")
    gear(L, "jw_2", "jewelry", 10, 16, "rare")
    L.add({"id": "scroll_2", "gen": "scroll", "name": "Parchemin", "icon": "@icon:misc_scroll", "x": 24, "y": 4, "type": "scroll", "spellId": "spell_nature1"})
    chest(L, "chest_2_a", 5, 16, "S", 36, [{"gen": "weapon", "wt": "dagger", "rarity": "epic", "source": "chest"}, {"gen": "potion", "kind": "heal"}])
    # cloches : à sonner dans l'ordre ; coffre caché dans la chapelle
    gid = "mg_2_0"
    chest(L, "mech_2_0_chest", 1, 2, "O", 38, [{"gen": "potion", "kind": "heal"}, {"gen": "jewelry", "rarity": "epic", "source": "chest"}], hidden=True)
    for k, (x, y, p) in enumerate([(8, 1, 1), (17, 1, 0), (12, 6, 2)]):
        it = {"id": "mech_2_0_%d" % k, "name": "Cloche", "icon": "🔔", "x": x, "y": y, "type": "bell", "group": gid, "order": k + 1, "pitch": p}
        if k == 2:
            it["switchRevealItemId"] = "mech_2_0_chest"
        L.add(it)
    L.add({"id": "mech_2_0_plaque", "name": "Plaque gravée", "icon": "📜", "x": 14, "y": 1, "type": "inscription", "text": "", "hintGroup": gid})
    # mur fissuré : au fond du cul-de-sac, coffre caché dans la salle commune
    chest(L, "mech_2_1_chest", 15, 16, "S", 40, [{"gen": "potion", "kind": "heal"}, {"gen": "armor", "slot": "feet", "rarity": "rare", "source": "chest"}], hidden=True)
    L.add({"id": "mech_2_1", "name": "Mur fissuré", "icon": "🧱", "x": 3, "y": 17, "type": "crack", "wall": "S", "crackForce": 52, "trapDmgMin": 1, "trapDmgMax": 4, "switchRevealItemId": "mech_2_1_chest"})
    # fosse à franchir : la corde est dans le cellier
    L.add({"id": "mech_2_2", "name": "Fosse à franchir", "icon": "🕳️", "x": 17, "y": 14, "type": "chasm", "needKey": True, "trapDmgMin": 3, "trapDmgMax": 7})
    L.add({"id": "mech_2_2_rope", "name": "Corde et grappin", "icon": "@icon:misc_key", "x": 1, "y": 13, "type": "key", "opensDoorId": "mech_2_2"})
    L.mon({"id": "mon_2_0", "icon": "mon_moine_decharne", "x": 14, "y": 4, "patrol": 5, "atk": 2.1, "ability": "spell_holy1", "status": True, "rage": [42, 24]})
    L.mon({"id": "mon_2_1", "icon": "mon_chien_ossuaire", "x": 4, "y": 14, "patrol": 5, "atk": 1.7, "group": 2, "status": True})
    L.mon({"id": "mon_2_2", "icon": "mon_porte_pustules", "x": 12, "y": 12, "patrol": 4, "atk": 2.4, "status": True, "ability": "spell_nature1"})
    L.mon({"id": "mon_2_3", "icon": "mon_veuve", "x": 4, "y": 5, "patrol": 4, "atk": 1.9, "status": True})
    L.mon({"id": "boss_2", "icon": "boss_matriarche_sutures", "x": 22, "y": 14, "boss": True})
    return L


def level4():
    L = Level(3, "lvl4", "Le Temple des Murmures", "temple", 29, 19)
    L.room(1, 1, 5, 5)        # A arrivée
    L.room(9, 1, 7, 4)        # B vestibule
    L.room(19, 1, 9, 6)       # C grande nef
    L.room(1, 9, 6, 5)        # D scriptorium
    L.room(10, 8, 8, 6)       # E salle des dalles
    L.room(21, 10, 7, 7)      # F repaire du boss
    L.room(1, 15, 6, 3)       # G sacristie
    L.corr(6, 3, 8, 3)        # A-B
    L.corr(16, 3, 18, 3)      # B-C
    L.corr(3, 6, 3, 8)        # A-D
    L.corr(12, 5, 12, 7)      # B-E
    L.corr(7, 11, 9, 11)      # D-E
    L.corr(18, 11, 20, 11)    # E-F
    L.corr(24, 7, 24, 9)      # C-F
    L.corr(3, 14, 3, 14)      # D-G
    L.corr(14, 14, 14, 16)    # sortie (S en 14,16)
    L.set(14, 16, "S")
    L.start = (1, 1, 1)
    L.set(1, 1, "S")
    L.stairs.append({"id": "st_3_fwd", "x": 14, "y": 16, "action": {"type": "level", "targetId": "lvl5"}, "locked": True})
    L.stairs.append({"id": "st_3_back", "x": 1, "y": 1, "action": {"type": "level", "targetId": "lvl3", "targetX": 22, "targetY": 8, "targetDir": 2}})
    L.style(3, 3, "commune"); L.style(12, 2, "humide"); L.style(23, 3, "autel"); L.style(3, 11, "bibliotheque"); L.style(13, 10, "armes")
    potion(L, "pot_3_a", 8, 11)
    potion(L, "pot_3_b", 26, 6, "stamina")
    potion(L, "pot_3_c", 17, 13)
    trap(L, "trap_3_a", "pit", 12, 6)
    trap(L, "trap_3_b", "gas", 7, 11)
    trap(L, "trap_3_c", "dart", 24, 8)
    trap(L, "trap_3_d", "spikes", 14, 15)
    gear(L, "wp_3", "weapon", 5, 5, "rare", wt="bow")
    gear(L, "ar_3", "armor", 27, 6, "epic", slot="head")
    gear(L, "jw_3", "jewelry", 15, 4, "rare")
    L.add({"id": "scroll_3", "gen": "scroll", "name": "Parchemin", "icon": "@icon:misc_scroll", "x": 2, "y": 13, "type": "scroll", "spellId": "spell_holy1"})
    # sacristie : deux coffres (salle « trésor »)
    chest(L, "chest_3_a", 1, 17, "S", 44, [{"gen": "weapon", "wt": "mace", "rarity": "epic", "source": "chest"}, {"gen": "potion", "kind": "heal"}, {"gen": "potion", "kind": "stamina"}])
    chest(L, "chest_3_b", 4, 17, "S", 40, [{"gen": "armor", "slot": "body", "rarity": "epic", "source": "chest"}])
    # livres-clés : trois pages dans trois salles ; coffre caché au vestibule
    gid = "mg_3_0"
    chest(L, "mech_3_0_chest", 9, 1, "N", 46, [{"gen": "potion", "kind": "heal"}, {"gen": "jewelry", "rarity": "epic", "source": "chest"}], hidden=True)
    for k, (x, y) in enumerate([(1, 9), (27, 1), (6, 17)]):
        it = {"id": "mech_3_0_%d" % k, "name": "Page %s" % ["I", "II", "III"][k], "icon": "📖", "x": x, "y": y, "type": "tome", "group": gid, "order": 0,
              "text": ["« …quand les flammes veillent, la pierre cède… »", "« …mais seul celui qui a lu chaque page… »", "« …trouvera ce que les anciens ont caché. »"][k]}
        if k == 2:
            it["switchRevealItemId"] = "mech_3_0_chest"
        L.add(it)
    # autel d'offrande (or), coffre caché dans la nef
    chest(L, "mech_3_1_chest", 19, 6, "S", 48, [{"gen": "potion", "kind": "heal"}, {"gen": "weapon", "wt": "sword", "rarity": "legendary", "source": "boss"}], hidden=True)
    L.add({"id": "mech_3_1", "name": "Autel / balance d'offrande", "icon": "🛐", "x": 22, "y": 1, "type": "offering", "style": "altar", "offerMode": "gold", "offerGold": 66, "offerCategory": "potion",
           "offerCount": 2, "offerHealPct": 30, "switchRevealItemId": "mech_3_1_chest"})
    L.mon({"id": "mon_3_0", "icon": "mon_veuve", "x": 12, "y": 2, "patrol": 4, "atk": 1.9, "status": True, "ability": "spell_holy1"})
    L.mon({"id": "mon_3_1", "icon": "mon_porte_pustules", "x": 3, "y": 11, "patrol": 4, "atk": 2.4, "status": True, "rage": [38, 22]})
    L.mon({"id": "mon_3_2", "icon": "mon_chien_ossuaire", "x": 22, "y": 4, "patrol": 5, "atk": 1.7, "group": 3, "status": True})
    L.mon({"id": "mon_3_3", "icon": "mon_nourrice_putride", "x": 14, "y": 10, "patrol": 4, "atk": 2.3, "status": True, "ability": "spell_nature1"})
    L.mon({"id": "mon_3_4", "icon": "mon_veilleur_os", "x": 4, "y": 16, "patrol": 3, "atk": 2.0, "ability": "spell_arc1"})
    L.mon({"id": "boss_3", "icon": "boss_abbe_mille_plaies", "x": 24, "y": 13, "boss": True})
    return L


def level5():
    L = Level(4, "lvl5", "Les Galeries de Givre", "ice", 27, 21)
    L.room(1, 15, 5, 5)       # A arrivée
    L.room(9, 14, 8, 6)       # B salle des dalles
    L.room(1, 8, 6, 5)        # C
    L.room(10, 7, 9, 5)       # D salle des statues
    L.room(21, 1, 5, 6)       # E
    L.room(19, 13, 6, 7)      # F repaire du boss
    L.room(1, 1, 7, 5)        # G fontaine
    L.corr(6, 17, 8, 17)      # A-B
    L.corr(3, 13, 3, 14)      # A-C
    L.corr(7, 10, 9, 10)      # C-D
    L.corr(13, 12, 13, 13)    # B-D
    L.corr(19, 9, 22, 9); L.corr(22, 7, 22, 8)     # D-E
    L.corr(17, 17, 18, 17)    # B-F
    L.corr(3, 6, 3, 7)        # G-C
    L.corr(8, 3, 20, 3)       # G-E (long couloir)
    L.corr(25, 16, 25, 16)    # sortie (S en 25,16)
    L.set(25, 16, "S")
    L.start = (1, 19, 0)
    L.set(1, 19, "S")
    L.stairs.append({"id": "st_4_fwd", "x": 25, "y": 16, "action": {"type": "level", "targetId": "lvl6"}, "locked": True})
    L.stairs.append({"id": "st_4_back", "x": 1, "y": 19, "action": {"type": "level", "targetId": "lvl4", "targetX": 14, "targetY": 16, "targetDir": 0}})
    L.style(3, 17, "commune"); L.style(12, 16, "humide"); L.style(3, 10, "cellier"); L.style(14, 9, "autel"); L.style(23, 3, "ruine"); L.style(4, 3, "bibliotheque")
    fountain(L, "fountain_4", 4, 1)
    potion(L, "pot_4_a", 5, 12)
    potion(L, "pot_4_b", 17, 7, "stamina")
    potion(L, "pot_4_c", 20, 17)
    trap(L, "trap_4_a", "pit", 21, 9)
    trap(L, "trap_4_b", "pit", 3, 7)
    trap(L, "trap_4_c", "rune", 12, 3)
    trap(L, "trap_4_d", "dart", 17, 17)
    gear(L, "wp_4", "weapon", 25, 5, "epic", wt="axe")
    gear(L, "ar_4", "armor", 1, 12, "rare", slot="hands")
    gear(L, "jw_4", "jewelry", 7, 1, "epic")
    L.add({"id": "scroll_4", "gen": "scroll", "name": "Parchemin", "icon": "@icon:misc_scroll", "x": 5, "y": 5, "type": "scroll", "spellId": "spell_elementalist2"})
    chest(L, "chest_4_a", 7, 5, "S", 50, [{"gen": "armor", "slot": "body", "rarity": "epic", "source": "chest"}, {"gen": "potion", "kind": "heal"}])
    chest(L, "chest_4_b", 25, 1, "N", 52, [{"gen": "jewelry", "rarity": "epic", "source": "chest"}, {"gen": "potion", "kind": "stamina"}])
    # dalles à runes : à fouler dans l'ordre ; coffre caché dans la salle de la fontaine
    gid = "mg_4_0"
    chest(L, "mech_4_0_chest", 1, 1, "O", 54, [{"gen": "potion", "kind": "heal"}, {"gen": "weapon", "wt": "dagger", "rarity": "epic", "source": "chest"}], hidden=True)
    for k, (x, y, sy) in enumerate([(9, 14, 2), (16, 14, 0), (12, 19, 4)]):
        it = {"id": "mech_4_0_%d" % k, "name": "Dalle à rune", "icon": "⬇️", "x": x, "y": y, "type": "plate", "group": gid, "order": k + 1, "symbol": sy, "trapDmgMin": 5, "trapDmgMax": 9}
        if k == 2:
            it["switchRevealItemId"] = "mech_4_0_chest"
        L.add(it)
    L.add({"id": "mech_4_0_plaque", "name": "Plaque gravée", "icon": "📜", "x": 13, "y": 14, "type": "inscription", "text": "", "hintGroup": gid})
    # statues : à tourner vers la bonne face ; coffre caché dans la salle nord-est
    gid2 = "mg_4_1"
    chest(L, "mech_4_1_chest", 21, 6, "S", 56, [{"gen": "potion", "kind": "heal"}, {"gen": "armor", "slot": "feet", "rarity": "epic", "source": "chest"}], hidden=True)
    for k, (x, y, fc, tg) in enumerate([(10, 7, 0, 1), (18, 7, 3, 2), (14, 11, 1, 3)]):
        it = {"id": "mech_4_1_%d" % k, "name": "Gardien %s" % ["I", "II", "III"][k], "icon": "🗿", "x": x, "y": y, "type": "statue", "group": gid2, "order": 0, "facing": fc, "targetFacing": tg}
        if k == 2:
            it["switchRevealItemId"] = "mech_4_1_chest"
        L.add(it)
    L.add({"id": "mech_4_1_plaque", "name": "Plaque gravée", "icon": "📜", "x": 14, "y": 7, "type": "inscription", "text": "", "hintGroup": gid2})
    L.mon({"id": "mon_4_0", "icon": "mon_gardien_vertebres", "x": 3, "y": 10, "patrol": 4, "atk": 2.6, "status": True, "rage": [40, 25]})
    L.mon({"id": "mon_4_1", "icon": "mon_porte_cercueil", "x": 15, "y": 9, "patrol": 4, "atk": 2.5, "status": True, "group": 2, "ability": "spell_frost1"})
    L.mon({"id": "mon_4_2", "icon": "mon_veuve", "x": 5, "y": 3, "patrol": 4, "atk": 1.9, "status": True})
    L.mon({"id": "mon_4_3", "icon": "mon_chien_ossuaire", "x": 22, "y": 4, "patrol": 5, "atk": 1.7, "status": True, "group": 2})
    L.mon({"id": "mon_4_4", "icon": "mon_fossoyeur", "x": 12, "y": 17, "patrol": 4, "atk": 2.8, "status": True, "ability": "spell_arc1"})
    L.mon({"id": "boss_4", "icon": "boss_bourreau_cendre", "x": 22, "y": 16, "boss": True})
    return L
