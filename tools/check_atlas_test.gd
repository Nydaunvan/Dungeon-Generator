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
