"""Niveaux 6 et 7 du Donjon d'Origine."""
from lib import Level
from levels_a import potion, trap, gear, chest, fountain


def level6():
    L = Level(5, "lvl6", "La Forge de Cendre", "lava", 27, 19)
    L.room(10, 13, 7, 5)      # A arrivée
    L.room(1, 11, 7, 6)       # B forge ouest
    L.room(20, 12, 6, 6)      # C forge est
    L.room(1, 1, 8, 6)        # D chapelle de cendre
    L.room(10, 1, 9, 7)       # E salle des vannes
    L.room(20, 1, 6, 7)       # F repaire du boss
    L.corr(8, 15, 9, 15)      # A-B
    L.corr(17, 15, 19, 15)    # A-C
    L.corr(13, 8, 13, 12)     # A-E (hache pendulaire)
    L.corr(9, 3, 9, 3)        # D-E
    L.corr(19, 4, 19, 4)      # E-F
    L.corr(4, 7, 4, 10)       # D-B
    L.corr(22, 8, 22, 9)      # sortie (S en 22,9)
    L.set(22, 9, "S")
    L.start = (13, 17, 0)
    L.set(13, 17, "S")
    L.stairs.append({"id": "st_5_fwd", "x": 22, "y": 9, "action": {"type": "level", "targetId": "lvl7"}, "locked": True})
    L.stairs.append({"id": "st_5_back", "x": 13, "y": 17, "action": {"type": "level", "targetId": "lvl5", "targetX": 25, "targetY": 16, "targetDir": 3}})
    L.style(13, 15, "armes"); L.style(4, 13, "commune"); L.style(22, 14, "ruine"); L.style(4, 3, "autel"); L.style(14, 4, "humide")
    potion(L, "pot_5_a", 16, 17)
    potion(L, "pot_5_b", 7, 12, "stamina")
    potion(L, "pot_5_c", 8, 6)
    trap(L, "trap_5_a", "pit", 18, 15)
    trap(L, "trap_5_b", "pit", 4, 9)
    trap(L, "trap_5_c", "rune", 9, 15)
    trap(L, "trap_5_d", "gas", 4, 8)
    trap(L, "trap_5_e", "spikes", 19, 4)
    gear(L, "wp_5", "weapon", 1, 12, "epic", wt="sword")
    gear(L, "ar_5", "armor", 25, 12, "epic", slot="body")
    gear(L, "jw_5", "jewelry", 5, 5, "legendary")
    L.add({"id": "scroll_5", "gen": "scroll", "name": "Parchemin", "icon": "@icon:misc_scroll", "x": 12, "y": 7, "type": "scroll", "spellId": "spell_elementalist3"})
    chest(L, "chest_5_a", 25, 17, "S", 60, [{"gen": "weapon", "wt": "bow", "rarity": "epic", "source": "chest"}, {"gen": "potion", "kind": "heal"}])
    chest(L, "chest_5_b", 21, 17, "S", 56, [{"gen": "armor", "slot": "hands", "rarity": "epic", "source": "chest"}, {"gen": "potion", "kind": "stamina"}])
    # hache pendulaire sur le couloir du nord ; interrupteur de contrepoids dans la forge est
    L.add({"id": "pend_5", "name": "Hache pendulaire", "icon": "🪓", "x": 13, "y": 11, "type": "pendulum", "axis": "ns", "permanent": True, "leverId": "pend_lever_5",
           "trapDmgMin": 2 + int(5 * 0.8), "trapDmgMax": 5 + int(5 * 1.2)})
    L.add({"id": "pend_lever_5", "name": "Interrupteur de contrepoids", "icon": "@icon:misc_lever", "x": 20, "y": 13, "type": "switch", "switchDisarmsId": "pend_5"})
    # vannes : trois vannes à tourner dans l'ordre ; coffre caché dans la chapelle de cendre
    gid = "mg_5_0"
    chest(L, "mech_5_0_chest", 1, 1, "O", 62, [{"gen": "potion", "kind": "heal"}, {"gen": "weapon", "wt": "staff", "rarity": "legendary", "source": "boss"}], hidden=True)
    for k, (x, y, col) in enumerate([(10, 1, 1), (18, 1, 3), (14, 7, 5)]):
        it = {"id": "mech_5_0_%d" % k, "name": "Levier ou vanne", "icon": "@icon:misc_lever", "x": x, "y": y, "type": "switch", "group": gid, "order": k + 1, "color": col, "style": "valve"}
        if k == 2:
            it["switchRevealItemId"] = "mech_5_0_chest"
        L.add(it)
    L.add({"id": "mech_5_0_plaque", "name": "Plaque gravée", "icon": "📜", "x": 14, "y": 1, "type": "inscription", "text": "", "hintGroup": gid})
    # balance d'offrande (objet à déposer) : coffre caché dans la forge ouest
    chest(L, "mech_5_1_chest", 1, 16, "S", 64, [{"gen": "potion", "kind": "heal"}, {"gen": "jewelry", "rarity": "epic", "source": "chest"}], hidden=True)
    L.add({"id": "mech_5_1", "name": "Autel / balance d'offrande", "icon": "🛐", "x": 8, "y": 1, "type": "offering", "style": "scale", "offerMode": "gold", "offerGold": 102, "offerCategory": "potion",
           "offerCount": 2, "offerHealPct": 30, "switchRevealItemId": "mech_5_1_chest"})
    L.mon({"id": "mon_5_0", "icon": "mon_boucher_ecorche", "x": 4, "y": 14, "patrol": 4, "atk": 2.7, "status": True, "rage": [40, 25], "ability": "spell_fire1"})
    L.mon({"id": "mon_5_1", "icon": "mon_fossoyeur", "x": 23, "y": 14, "patrol": 4, "atk": 2.8, "status": True, "ability": "spell_fire1"})
    L.mon({"id": "mon_5_2", "icon": "mon_devoreur_visages", "x": 14, "y": 3, "patrol": 4, "atk": 2.5, "status": True, "ability": "spell_warlock2"})
    L.mon({"id": "mon_5_3", "icon": "mon_porte_cercueil", "x": 4, "y": 4, "patrol": 4, "atk": 2.5, "status": True, "group": 2})
    L.mon({"id": "mon_5_4", "icon": "mon_gardien_vertebres", "x": 17, "y": 6, "patrol": 4, "atk": 2.4, "status": True, "rage": [36, 28]})
    L.mon({"id": "boss_5", "icon": "boss_dieu_cerf", "x": 22, "y": 5, "boss": True})
    return L


def level7():
    L = Level(6, "lvl7", "Le Sanctuaire d'Atlas Noir", "gothic", 31, 21)
    L.room(1, 15, 6, 5)       # A arrivée
    L.room(9, 14, 7, 6)       # B crypte
    L.room(1, 8, 7, 5)        # C cloître
    L.room(10, 6, 11, 7)      # D nef centrale
    L.room(1, 1, 9, 5)        # E bibliothèque
    L.room(12, 1, 8, 4)       # H chapelle nord
    L.room(23, 8, 7, 6)       # F armurerie
    L.room(21, 15, 8, 5)      # G repaire du boss (abside)
    L.room(23, 1, 7, 5)       # I caveau du sanctuaire (porte verrouillée)
    L.corr(7, 17, 8, 17)      # A-B
    L.corr(3, 13, 3, 14)      # A-C
    L.corr(8, 10, 9, 10)      # C-D
    L.corr(12, 13, 12, 13)    # B-D
    L.corr(15, 5, 15, 5)      # D-H
    L.corr(4, 6, 4, 7)        # C-E
    L.corr(10, 3, 11, 3)      # E-H
    L.corr(21, 10, 22, 10)    # D-F
    L.corr(26, 14, 26, 14)    # F-G
    L.corr(16, 17, 20, 17)    # B-G (fosse)
    L.corr(26, 6, 26, 7)      # F-I (porte)
    L.corr(29, 17, 29, 17)    # arche finale
    L.set(26, 6, "D")
    L.set(29, 17, "S")
    L.start = (1, 19, 0)
    L.set(1, 19, "S")
    L.doors.append({"id": "door_6", "x": 26, "y": 6, "locked": True})
    L.stairs.append({"id": "st_6_fwd", "x": 29, "y": 17, "action": {"type": "victory"}})
    L.stairs.append({"id": "st_6_back", "x": 1, "y": 19, "action": {"type": "level", "targetId": "lvl6", "targetX": 22, "targetY": 9, "targetDir": 2}})
    L.style(3, 17, "commune"); L.style(12, 16, "humide"); L.style(3, 10, "cellier"); L.style(15, 9, "autel"); L.style(4, 3, "bibliotheque"); L.style(15, 2, "ruine"); L.style(26, 10, "armes")
    fountain(L, "fountain_6", 13, 6)
    potion(L, "pot_6_a", 6, 15)
    potion(L, "pot_6_b", 20, 8, "stamina")
    potion(L, "pot_6_c", 10, 19)
    potion(L, "pot_6_d", 28, 12)
    trap(L, "trap_6_a", "spikes", 11, 3)
    trap(L, "trap_6_b", "dart", 22, 10)
    trap(L, "trap_6_c", "gas", 8, 10)
    trap(L, "trap_6_d", "rune", 12, 13)
    trap(L, "trap_6_e", "pit", 26, 14)
    gear(L, "wp_6", "weapon", 2, 12, "epic", wt="mace")
    gear(L, "ar_6", "armor", 17, 2, "epic", slot="head")
    gear(L, "jw_6", "jewelry", 29, 8, "legendary")
    L.add({"id": "scroll_6", "gen": "scroll", "name": "Parchemin", "icon": "@icon:misc_scroll", "x": 8, "y": 1, "type": "scroll", "spellId": "spell_warlock4"})
    L.add({"id": "key_6", "name": "Clé du niveau 7", "icon": "@icon:misc_key", "x": 1, "y": 1, "type": "key", "opensDoorId": "door_6"})
    # caveau : trois coffres (salle « trésor »), butin le plus rare du donjon
    chest(L, "chest_6_a", 23, 1, "N", 90, [{"gen": "weapon", "wt": "sword", "rarity": "legendary", "source": "boss"}, {"gen": "potion", "kind": "heal"}])
    chest(L, "chest_6_b", 29, 1, "N", 85, [{"gen": "armor", "slot": "body", "rarity": "legendary", "source": "boss"}, {"gen": "potion", "kind": "stamina"}])
    chest(L, "chest_6_c", 24, 5, "S", 80, [{"gen": "jewelry", "rarity": "mythic", "source": "boss"}])
    # hache pendulaire sur le couloir de la crypte ; interrupteur dans le cloître
    L.add({"id": "pend_6", "name": "Hache pendulaire", "icon": "🪓", "x": 18, "y": 17, "type": "pendulum", "axis": "ew", "permanent": True, "leverId": "pend_lever_6",
           "trapDmgMin": 2 + int(6 * 0.8), "trapDmgMax": 5 + int(6 * 1.2)})
    L.add({"id": "pend_lever_6", "name": "Interrupteur de contrepoids", "icon": "@icon:misc_lever", "x": 9, "y": 19, "type": "switch", "switchDisarmsId": "pend_6"})
    # leviers : trois leviers à tirer dans l'ordre ; coffre caché à la bibliothèque
    gid = "mg_6_0"
    chest(L, "mech_6_0_chest", 9, 1, "N", 92, [{"gen": "potion", "kind": "heal"}, {"gen": "jewelry", "rarity": "legendary", "source": "boss"}], hidden=True)
    for k, (x, y, col) in enumerate([(10, 6, 0), (20, 6, 2), (20, 12, 4)]):
        it = {"id": "mech_6_0_%d" % k, "name": "Levier ou vanne", "icon": "@icon:misc_lever", "x": x, "y": y, "type": "switch", "group": gid, "order": k + 1, "color": col, "style": "lever"}
        if k == 2:
            it["switchRevealItemId"] = "mech_6_0_chest"
        L.add(it)
    L.add({"id": "mech_6_0_plaque", "name": "Plaque gravée", "icon": "📜", "x": 15, "y": 12, "type": "inscription", "text": "", "hintGroup": gid})
    # fosse à franchir : la corde est dans le cloître
    L.add({"id": "mech_6_1", "name": "Fosse à franchir", "icon": "🕳️", "x": 20, "y": 17, "type": "chasm", "needKey": True, "trapDmgMin": 5, "trapDmgMax": 11})
    L.add({"id": "mech_6_1_rope", "name": "Corde et grappin", "icon": "@icon:misc_key", "x": 1, "y": 12, "type": "key", "opensDoorId": "mech_6_1"})
    L.mon({"id": "mon_6_0", "icon": "mon_devoreur_visages", "x": 4, "y": 10, "patrol": 4, "atk": 2.5, "status": True, "ability": "spell_warlock2", "rage": [38, 26]})
    L.mon({"id": "mon_6_1", "icon": "mon_gardien_vertebres", "x": 15, "y": 3, "patrol": 4, "atk": 2.4, "status": True, "rage": [36, 28]})
    L.mon({"id": "mon_6_2", "icon": "mon_boucher_ecorche", "x": 26, "y": 11, "patrol": 4, "atk": 2.7, "status": True, "ability": "spell_fire1"})
    L.mon({"id": "mon_6_3", "icon": "mon_porte_cercueil", "x": 14, "y": 10, "patrol": 4, "atk": 2.5, "status": True, "group": 2, "ability": "spell_frost1"})
    L.mon({"id": "mon_6_4", "icon": "mon_fossoyeur", "x": 12, "y": 17, "patrol": 4, "atk": 2.8, "status": True, "ability": "spell_nature1"})
    L.mon({"id": "mon_6_5", "icon": "mon_veuve", "x": 5, "y": 3, "patrol": 4, "atk": 1.9, "status": True, "group": 2})
    L.mon({"id": "boss_6", "icon": "boss_paladin_renverse", "x": 25, "y": 17, "boss": True})
    return L
