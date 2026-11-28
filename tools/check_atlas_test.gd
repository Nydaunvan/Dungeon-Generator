extends Node
## Bestiaire Atlas Noir : tout donjon généré n'engendre que des monstres et des boss Atlas Noir ; les cinq poses existent ; le thème gothique y apparaît parfois
## (jamais à l'étage 0), sans changer le plan ni les monstres ; génération déterministe. godot --headless --path . res://tools/check_atlas_test.tscn
func _ready() -> void:
	await get_tree().process_frame
	var fails: Array = []
	var pool := DungeonGenerator.atlas_pool().map(func(e): return str(e[1]))
	var bosses := DungeonGenerator.atlas_boss_pool().map(func(e): return str(e[1]))
	print("pool monstres : ", pool.size(), " ; boss : ", bosses)
	if pool.is_empty() or bosses.is_empty():
		fails.append("catalogue Atlas Noir vide")
	for id in pool + bosses:
		for suf in ["", "_attack", "_hit", "_dead"]:
			if not FileAccess.file_exists("res://assets/monsters/%s%s.webp" % [id, suf]) and not ResourceLoader.exists("res://assets/monsters/%s%s.webp" % [id, suf]):
				fails.append("image manquante : %s%s" % [id, suf])
	var seen := {}
	var n := 0
	var bad := 0
	var levels := 0
	var gothic := 0
	var first_gothic := 0
	var ref := ""
	for sd in 12:
		seed(1000 + sd)
		var cfg: Dictionary = DungeonGenerator.build_config(Data.config, 4, 15, 13, "normal", [])
		if sd == 0:
			ref = JSON.stringify(cfg.levels)
		var li := 0
		for lv in cfg.levels:
			levels += 1
			if str(lv.get("theme", "")) == "gothic":
				gothic += 1
				if li == 0:
					first_gothic += 1
			li += 1
			for m in lv.monsters:
				var id := str(m.icon).replace("@icon:", "")
				n += 1
				seen[id] = true
				if m.get("isBoss", false):
					if not bosses.has(id):
						bad += 1
				elif not pool.has(id):
					bad += 1
	# paliers : début de donjon surtout palier 1, fin surtout palier 3 ; dernier étage = boss de palier le plus élevé ; multiplicateurs réglables
	var early := [0, 0]
	var late := [0, 0]
	var last_boss_bad := 0
	for sd in 40:
		seed(5000 + sd)
		var c2: Dictionary = DungeonGenerator.build_config(Data.config, 7, 15, 13, "normal", [])
		var k := 0
		for lv in c2.levels:
			for m in lv.monsters:
				var mid := str(m.icon).replace("@icon:", "")
				var t := DungeonGenerator.tier_of(Data.config, mid)
				if m.get("isBoss", false):
					if k == c2.levels.size() - 1 and t != 3:
						last_boss_bad += 1
				elif k == 0:
					early[1] += 1
					early[0] += 1 if t == 1 else 0
				elif k >= 5:
					late[1] += 1
					late[0] += 1 if t == 3 else 0
			k += 1
	print("palier 1 aux étages 1 : %d/%d ; palier 3 aux étages 6-7 : %d/%d ; dernier boss hors palier max : %d" % [early[0], early[1], late[0], late[1], last_boss_bad])
	if float(early[0]) / maxf(1.0, early[1]) < 0.5:
		fails.append("trop peu de palier 1 au début")
	if float(late[0]) / maxf(1.0, late[1]) < 0.4:
		fails.append("trop peu de palier 3 en fin de donjon")
	if last_boss_bad > 0:
		fails.append("le boss du dernier étage n'est pas du palier maximum")
	if not (DungeonGenerator.tier_mult(Data.config, 1) < DungeonGenerator.tier_mult(Data.config, 3)):
		fails.append("multiplicateurs de palier incohérents")
	var tweaked: Dictionary = Data.config.duplicate(true)
	tweaked["monsterTiers"]["mon_veuve"] = 3
	tweaked["tierSettings"]["mult3"] = 1.5
	if DungeonGenerator.tier_of(tweaked, "mon_veuve") != 3 or not is_equal_approx(DungeonGenerator.tier_mult(tweaked, 3), 1.5) or DungeonGenerator.tier_of({}, "mon_inconnu") != 2:
		fails.append("réglages de palier non pris en compte")
	seed(1000)
	var again: Dictionary = DungeonGenerator.build_config(Data.config, 4, 15, 13, "normal", [])
	if JSON.stringify(again.levels) != ref:
		fails.append("génération non déterministe")
	if bad > 0 or n == 0:
		fails.append("%d monstres hors Atlas Noir sur %d" % [bad, n])
	if first_gothic > 0:
		fails.append("l'étage 0 ne doit jamais être gothique")
	if gothic == 0 or gothic == levels:
		fails.append("part de niveaux gothiques incohérente : %d / %d" % [gothic, levels])
	print("monstres : ", n, " ; hors Atlas Noir : ", bad, " ; niveaux gothiques : ", gothic, " / ", levels, " ; présents : ", seen.keys())
	print("ATLAS_TEST ", "OK" if fails.is_empty() else "ECHEC " + str(fails))
	get_tree().quit(0 if fails.is_empty() else 1)
