"""Niveaux 6 et 7 du Donjon d'Origine (cartes de maps.py, contenu placé à la main)."""
from lib import from_map
from levels_a import potion, trap, gear, chest, fountain, scroll, plaque, levers


def level6():
    L = from_map(6, "lvl6", "La Forge de Cendre", "lava")
    L.start = (13, 17, 0)
    L.set(13, 17, "S"); L.set(9, 3, "S")
    L.stairs.append({"id": "st_5_fwd", "x": 9, "y": 3, "action": {"type": "level", "targetId": "lvl7"}, "locked": True})
    L.stairs.append({"id": "st_5_back", "x": 13, "y": 17, "action": {"type": "level", "targetId": "lvl5"}})
    # A (1,13), B (9,9), C (23,13), D (17,9) 5x3, E (21,3), F (3,3), G (11,1) 5x3 repaire du boss
    L.style(2, 14, "commune"); L.style(10, 10, "humide"); L.style(24, 14, "ruine"); L.style(19, 10, "armes"); L.style(22, 4, "cellier"); L.style(4, 4, "autel")
    potion(L, "pot_5_a", 9, 17)
    potion(L, "pot_5_b", 6, 15, "stamina")
    potion(L, "pot_5_c", 10, 5)
    trap(L, "trap_5_a", "pit", 18, 17)
    trap(L, "trap_5_b", "pit", 4, 9)
    trap(L, "trap_5_c", "rune", 10, 17)
    trap(L, "trap_5_d", "gas", 1, 5)
    trap(L, "trap_5_e", "spikes", 15, 7)
    gear(L, "wp_5", "weapon", 1, 15, "epic", wt="sword")
    gear(L, "ar_5", "armor", 24, 13, "epic", slot="body")
    gear(L, "jw_5", "jewelry", 5, 3, "legendary")
    scroll(L, "scroll_5", 12, 9, "spell_elementalist3")
    chest(L, "chest_5_a", 23, 13, 60, [{"gen": "weapon", "wt": "bow", "rarity": "epic", "source": "chest"}, {"gen": "potion", "kind": "heal"}])
    chest(L, "chest_5_b", 3, 1, 56, [{"gen": "armor", "slot": "hands", "rarity": "epic", "source": "chest"}, {"gen": "potion", "kind": "stamina"}])
    # hache pendulaire sur l'impasse du nord-ouest, qui garde un coffre ; interrupteur de contrepoids dans le couloir de l'escalier
    L.add({"id": "pend_5", "name": "Hache pendulaire", "icon": "🪓", "x": 6, "y": 1, "type": "pendulum", "axis": "ew", "permanent": True, "leverId": "pend_lever_5",
           "trapDmgMin": 2 + int(5 * 0.8), "trapDmgMax": 5 + int(5 * 1.2)})
    L.add({"id": "pend_lever_5", "name": "Interrupteur de contrepoids", "icon": "@icon:misc_lever", "x": 9, "y": 2, "type": "switch", "switchDisarmsId": "pend_5"})
    # vannes : trois vannes à tourner dans l'ordre ; coffre caché dans la première salle
    gid = "mg_5_0"
    chest(L, "mech_5_0_chest", 1, 13, 62, [{"gen": "potion", "kind": "heal"}, {"gen": "weapon", "wt": "staff", "rarity": "legendary", "source": "boss"}], hidden=True)
    levers(L, 5, [(17, 9), (23, 3), (10, 11)], gid, "mech_5_0_chest", style="valve", colors=(1, 3, 5))
    plaque(L, "mech_5_0_plaque", 17, 11, gid)
    # balance d'offrande (or) dans la salle de l'autel : coffre caché dans la forge est
    chest(L, "mech_5_1_chest", 25, 15, 64, [{"gen": "potion", "kind": "heal"}, {"gen": "jewelry", "rarity": "epic", "source": "chest"}], hidden=True)
    L.add({"id": "mech_5_1", "name": "Autel / balance d'offrande", "icon": "🛐", "x": 4, "y": 3, "type": "offering", "style": "scale", "offerMode": "gold", "offerGold": 102, "offerCategory": "potion",
           "offerCount": 2, "offerHealPct": 30, "switchRevealItemId": "mech_5_1_chest"})
    L.mon({"id": "mon_5_0", "icon": "mon_boucher_ecorche", "x": 2, "y": 14, "patrol": 4, "atk": 2.7, "status": True, "rage": [40, 25], "ability": "spell_fire1"})
    L.mon({"id": "mon_5_1", "icon": "mon_fossoyeur", "x": 24, "y": 14, "patrol": 4, "atk": 2.8, "status": True, "ability": "spell_fire1"})
    L.mon({"id": "mon_5_2", "icon": "mon_devoreur_visages", "x": 13, "y": 7, "patrol": 4, "atk": 2.5, "status": True, "ability": "spell_warlock2"})
    L.mon({"id": "mon_5_3", "icon": "mon_porte_cercueil", "x": 4, "y": 4, "patrol": 4, "atk": 2.5, "status": True, "group": 2})
    L.mon({"id": "mon_5_4", "icon": "mon_gardien_vertebres", "x": 19, "y": 10, "patrol": 4, "atk": 2.4, "status": True, "rage": [36, 28]})
    L.mon({"id": "boss_5", "icon": "boss_dieu_cerf", "x": 13, "y": 2, "boss": True})
    return L


def level7():
    L = from_map(7, "lvl7", "Le Sanctuaire d'Atlas Noir", "gothic")
    L.start = (29, 19, 0)
    L.set(29, 19, "S"); L.set(11, 3, "S")
    # le caveau (D, 3x3) n'a plus qu'une entrée : la porte verrouillée
    L.set(19, 14, "#"); L.set(16, 11, "D")
    L.doors.append({"id": "door_6", "x": 16, "y": 11, "locked": True})
    L.stairs.append({"id": "st_6_fwd", "x": 11, "y": 3, "action": {"type": "victory"}})
    L.stairs.append({"id": "st_6_back", "x": 29, "y": 19, "action": {"type": "level", "targetId": "lvl6"}})
    # A (23,17) 5x3 arrivée, B (27,9), C (21,3) 5x3, D (17,11) caveau, E (11,17) 5x3, F (3,13), G (3,3) 5x3, H (9,9) repaire du boss, I (13,1)
    L.style(25, 18, "commune"); L.style(28, 10, "armes"); L.style(23, 4, "ruine"); L.style(13, 18, "humide"); L.style(4, 14, "cellier"); L.style(5, 4, "bibliotheque"); L.style(14, 2, "autel")
    fountain(L, "fountain_6", 4, 13)
    potion(L, "pot_6_a", 28, 19)
    potion(L, "pot_6_b", 20, 7, "stamina")
    potion(L, "pot_6_c", 9, 19)
    potion(L, "pot_6_d", 29, 13)
    trap(L, "trap_6_a", "spikes", 6, 1)
    trap(L, "trap_6_b", "dart", 16, 9)
    trap(L, "trap_6_c", "gas", 4, 7)
    trap(L, "trap_6_d", "rune", 12, 13)
    trap(L, "trap_6_e", "pit", 24, 15)
    gear(L, "wp_6", "weapon", 1, 13, "epic", wt="mace")
    gear(L, "ar_6", "armor", 20, 1, "epic", slot="head")
    gear(L, "jw_6", "jewelry", 29, 6, "legendary")
    scroll(L, "scroll_6", 8, 1, "spell_warlock4")
    L.add({"id": "key_6", "name": "Clé du niveau 7", "icon": "@icon:misc_key", "x": 25, "y": 11, "type": "key", "opensDoorId": "door_6"})
    # caveau : trois coffres (salle « trésor »), butin le plus rare du donjon
    chest(L, "chest_6_a", 17, 11, 90, [{"gen": "weapon", "wt": "sword", "rarity": "legendary", "source": "boss"}, {"gen": "potion", "kind": "heal"}])
    chest(L, "chest_6_b", 19, 11, 85, [{"gen": "armor", "slot": "body", "rarity": "legendary", "source": "boss"}, {"gen": "potion", "kind": "stamina"}])
    chest(L, "chest_6_c", 18, 13, 80, [{"gen": "jewelry", "rarity": "mythic", "source": "boss"}])
    # hache pendulaire sur le couloir de l'escalier de la victoire ; interrupteur de contrepoids sur le chemin
    L.add({"id": "pend_6", "name": "Hache pendulaire", "icon": "🪓", "x": 9, "y": 6, "type": "pendulum", "axis": "ns", "permanent": True, "leverId": "pend_lever_6",
           "trapDmgMin": 2 + int(6 * 0.8), "trapDmgMax": 5 + int(6 * 1.2)})
    L.add({"id": "pend_lever_6", "name": "Interrupteur de contrepoids", "icon": "@icon:misc_lever", "x": 5, "y": 7, "type": "switch", "switchDisarmsId": "pend_6"})
    # leviers : trois leviers à tirer dans l'ordre ; coffre caché à la bibliothèque
    gid = "mg_6_0"
    chest(L, "mech_6_0_chest", 5, 3, 92, [{"gen": "potion", "kind": "heal"}, {"gen": "jewelry", "rarity": "legendary", "source": "boss"}], hidden=True)
    levers(L, 6, [(21, 3), (13, 19), (3, 15)], gid, "mech_6_0_chest")
    plaque(L, "mech_6_0_plaque", 11, 17, gid)
    # fosse à franchir : sur le chemin du retour du boss vers l'escalier ; la corde est au fond d'une impasse près du départ
    L.add({"id": "mech_6_1", "name": "Fosse à franchir", "icon": "🕳️", "x": 7, "y": 8, "type": "chasm", "needKey": True, "trapDmgMin": 5, "trapDmgMax": 11})
    L.add({"id": "mech_6_1_rope", "name": "Corde et grappin", "icon": "@icon:misc_key", "x": 21, "y": 19, "type": "key", "opensDoorId": "mech_6_1"})
    L.mon({"id": "mon_6_0", "icon": "mon_devoreur_visages", "x": 4, "y": 14, "patrol": 4, "atk": 2.5, "status": True, "ability": "spell_warlock2", "rage": [38, 26]})
    L.mon({"id": "mon_6_1", "icon": "mon_gardien_vertebres", "x": 14, "y": 2, "patrol": 4, "atk": 2.4, "status": True, "rage": [36, 28]})
    L.mon({"id": "mon_6_2", "icon": "mon_boucher_ecorche", "x": 28, "y": 10, "patrol": 4, "atk": 2.7, "status": True, "ability": "spell_fire1"})
    L.mon({"id": "mon_6_3", "icon": "mon_porte_cercueil", "x": 23, "y": 4, "patrol": 4, "atk": 2.5, "status": True, "group": 2, "ability": "spell_frost1"})
    L.mon({"id": "mon_6_4", "icon": "mon_fossoyeur", "x": 13, "y": 18, "patrol": 4, "atk": 2.8, "status": True, "ability": "spell_nature1"})
    L.mon({"id": "mon_6_5", "icon": "mon_veuve", "x": 5, "y": 4, "patrol": 4, "atk": 1.9, "status": True, "group": 2})
    L.mon({"id": "boss_6", "icon": "boss_paladin_renverse", "x": 10, "y": 10, "boss": True})
    return L
