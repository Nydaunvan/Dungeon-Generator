extends Node
## Temps de construction de chaque niveau d'un donjon généré, enchaînés comme en partie. `preload=1` : les caches sont d'abord remplis par LevelAssets (comme au chargement du jeu).
## xvfb-run -a godot --path . --rendering-method gl_compatibility res://tools/perf_levels.tscn -- [preload=1] [levels=8] [seed=7]
func _ready() -> void:
	var pre := false
	var nlev := 8
	var seed_v := 7
	var force := false
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			match kv[0]:
				"preload": pre = kv[1] == "1"
				"levels": nlev = int(kv[1])
				"seed": seed_v = int(kv[1])
				"force": force = kv[1] == "1"      # un même plan reconstruit dans chaque thème (deux fois : à froid puis à chaud)
	await get_tree().create_timer(1.0).timeout
	LevelBuilder.profile = true
	# équivalent du chargeur : matériaux des thèmes préparés au démarrage
	var tw := Time.get_ticks_msec()
	for th in ["stone", "dirt", "damp", "ruins", "ice", "lava", "temple"]:
		ThemeMaterials.for_theme(th)
		ProceduralTextures.grille_material(th)
		ProceduralTextures.door(th)
	print("LOADER thèmes : %d ms" % (Time.get_ticks_msec() - tw))
	if pre:
		var t0 := Time.get_ticks_msec()
		LevelAssets.build_all()
		var tp := Time.get_ticks_msec()
		for d in ["monsters", "misc"]:
			for f in DirAccess.get_files_at("res://assets/" + d):
				var fn := f.trim_suffix(".import")
				if fn.get_extension() in ["webp", "png"] and not fn.ends_with("_n.webp"):
					load("res://assets/%s/%s" % [d, fn])
		print("PREFETCH images lourdes : %d ms" % (Time.get_ticks_msec() - tp))
		print("PRELOAD LevelAssets : %d ms" % (Time.get_ticks_msec() - t0))
	var cfg := DungeonGenerator.build_config(Data.config, nlev, 25, 25, "normal", [])
	var tot := 0
	var todo: Array = []
	if force:
		for th in ["stone", "dirt", "damp", "ruins", "ice", "lava", "temple", "gothic", "gothic"]:
			var c: Dictionary = (cfg.levels[1] as Dictionary).duplicate(true)
			c["theme"] = th
			todo.append(c)
	else:
		todo = cfg.levels
	if pre:
		var tm := Time.get_ticks_msec()
		var seen := {}
		for lv0 in cfg.levels:
			for m in lv0.get("monsters", []):
				var k := "%s|%s" % [str(m.get("icon", "")), bool(m.get("isBoss", false))]
				if not seen.has(k):
					seen[k] = true
					EntityLayer.warm_icon(str(m.get("icon", "")), bool(m.get("isBoss", false)))
		print("PRELOAD monstres du donjon : %d ms (%d)" % [Time.get_ticks_msec() - tm, seen.size()])
	for lv in todo:
		var t1 := Time.get_ticks_msec()
		var grid := DungeonGrid.new(lv)
		var view := await LevelBuilder.build(lv, grid)
		add_child(view)
		await get_tree().process_frame
		var d := Time.get_ticks_msec() - t1
		tot += d
		print("niveau %-28s thème=%-8s %5d ms" % [str(lv.get("name", "?")).left(28), str(lv.get("theme", "?")), d])
		view.queue_free()
	print("TOTAL niveaux : %d ms" % tot)
	get_tree().quit()
