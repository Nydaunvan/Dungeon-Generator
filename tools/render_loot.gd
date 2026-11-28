extends Node3D
## Rendu de contrôle du butin d'un coffre : équipements de toutes raretés, potion, parchemin, posés sur les places du sol devant un coffre (halo de rareté
## sur l'équipement seulement). Capture PNG. godot --path . --rendering-method gl_compatibility res://tools/render_loot.tscn -- out=/chemin/dossier [theme=gothic]
## Outil de contrôle seulement : jamais chargé par le jeu.
var out := "/tmp"
var theme := "gothic"

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			match kv[0]:
				"out": out = kv[1]
				"theme": theme = kv[1]
	get_window().size = Vector2i(1280, 720)
	var rows := ["#######", "#.....#", "#.....#", "#.....#", "#.....#", "#######"]
	var items := [{"id": "c1", "type": "chest", "x": 3, "y": 3, "wall": "N"}]
	var defs := [["weapon", "@icon:sword_short", "rare"], ["armor", "@icon:helm_cap", "epic"], ["weapon", "@icon:sword_short", "legendary"], ["potion", "@icon:potion_heal", ""],
		["armor", "@icon:helm_cap", "uncommon"], ["weapon", "@icon:sword_short", "common"], ["weapon", "@icon:sword_short", "mythic"]]
	for i in defs.size():
		var d: Array = defs[i]
		var it := {"id": "i%d" % i, "type": d[0], "icon": d[1], "x": 3, "y": 3, "dropSlot": [0, 1, 2, 3, 4, 5, 6][i], "dropDir": -PI * 0.5}
		if str(d[2]) != "":
			it["rarity"] = d[2]
		items.append(it)
	var lv := {"id": "render_loot", "name": "Essai", "theme": theme, "mapRows": rows, "startX": 3, "startY": 4, "doors": [], "stairs": [],
		"items": items, "monsters": [], "lightAmbient": 1.1, "lightTorch": 1.4}
	var grid := DungeonGrid.new(lv)
	var view := await LevelBuilder.build(lv, grid)
	add_child(view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("030201")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("40342a")
	env.ambient_light_energy = 1.1
	VisualFx.apply_environment(env, theme, false)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var cam := Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	cam.current = true
	var torch := OmniLight3D.new()
	torch.light_color = Color("ffb060")
	torch.light_energy = 2.0
	torch.omni_range = 18.0
	cam.add_child(torch)
	view.entities.open_chest("c1", false)
	cam.position = Vector3(12.0, 1.6, 17.6)
	cam.rotation = Vector3(deg_to_rad(-8.0), 0.0, 0.0)
	for c in view.entities.get_children():
		if c.get_child_count() > 0:
			var hh := c.get_node_or_null("RarityHalo")
			if hh != null:
				print("halo ", c.name, " vis=", hh.is_visible_in_tree(), " pos=", hh.global_position, " size=", (hh.mesh as QuadMesh).size, " col=", (hh.material_override as StandardMaterial3D).albedo_color, " item vis=", c.visible, " h=", c.get_meta("h"))
	DirAccess.make_dir_recursive_absolute(out)
	for i in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/loot_%s.png" % [out, theme])
	get_tree().quit()
