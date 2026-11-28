extends Node
## Affiche le tirage de thèmes et de monstres d'un donjon généré : godot --headless --path . res://tools/show_draw.tscn -- levels=6 seed=42
func _ready() -> void:
	await get_tree().process_frame
	var n := 6
	var sd := 42
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			if kv[0] == "levels": n = int(kv[1])
			if kv[0] == "seed": sd = int(kv[1])
	seed(sd)
	var cfg: Dictionary = DungeonGenerator.build_config(Data.config, n, 15, 13, "normal", [])
	var i := 1
	for lv in cfg.levels:
		var names := {}
		var boss := ""
		var cnt := 0
		for m in lv.monsters:
			if m.get("isBoss", false):
				boss = "%s [P%d]" % [m.name, DungeonGenerator.tier_of(Data.config, str(m.icon).replace("@icon:", ""))]
			else:
				cnt += 1
				var lbl := "%s[P%d]" % [m.name, DungeonGenerator.tier_of(Data.config, str(m.icon).replace("@icon:", ""))]
				names[lbl] = int(names.get(lbl, 0)) + 1
		print("ÉTAGE %d | thème %-7s | %d monstres | %s" % [i, lv.theme, cnt, ", ".join(names.keys().map(func(k): return "%s×%d" % [k, names[k]]))])
		print("          boss : %s" % boss)
		i += 1
	get_tree().quit()
