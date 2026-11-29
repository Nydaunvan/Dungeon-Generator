extends Node3D
## Rendu de contrôle des portes et escaliers 3D d'un thème (PortalKit) : une herse vue de face et un escalier (verrouillé ou non). Capture PNG.
## godot --path . --rendering-method gl_compatibility res://tools/render_portes.tscn -- out=/chemin/dossier theme=ice [locked=1] [old=1]
## Outil de contrôle seulement : jamais chargé par le jeu.
var out := "/tmp"
var theme := "ice"
var locked := true
var rise := -1.0   # rise=0..1 : herse relevée de cette fraction de la course du jeu (0,5 = mi-course, 1 = en haut)

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			match kv[0]:
				"out": out = kv[1]
				"theme": theme = kv[1]
				"locked": locked = kv[1] == "1"
				"rise": rise = float(kv[1])
				"old": PortalKit.enabled = kv[1] != "1"
	get_window().size = Vector2i(1280, 720)
	var rows := ["###S#######", "#.....#...#", "#.....D...#", "#.....#...#", "###########"]
	var lv := {"id": "render_portes", "name": "Essai", "theme": theme, "mapRows": rows, "startX": 2, "startY": 2,
		"doors": [{"id": "d1", "x": 6, "y": 2, "locked": locked}], "stairs": [{"id": "s1", "x": 3, "y": 0, "locked": locked, "action": {"type": "next"}}],
		"items": [], "monsters": [], "lightAmbient": 1.1, "lightTorch": 1.4}
	var grid := DungeonGrid.new(lv)
	var view := await LevelBuilder.build(lv, grid)
	add_child(view)
	if rise >= 0.0:
		for id in view.doors:
			for leaf in view.doors[id]:
				LevelView.tuck_leaf(leaf)
				leaf.position.y = LevelBuilder.CELL * 0.5 + LevelBuilder.CELL * 1.15 * rise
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
	DirAccess.make_dir_recursive_absolute(out)
	var shots := [["porte", Vector3(16.0, 1.6, 8.0), -90.0], ["escalier", Vector3(12.0, 1.6, 7.0), 0.0], ["porte_proche", Vector3(18.5, 1.6, 8.0), -90.0],
		["escalier_oblique", Vector3(9.0, 1.4, 6.0), 28.0], ["escalier_proche", Vector3(12.0, 1.5, 3.6), 0.0], ["escalier_bas", Vector3(12.6, 0.5, 5.0), 12.0]]
	for s in shots:
		cam.position = s[1]
		cam.rotation = Vector3(0.0, deg_to_rad(float(s[2])), 0.0)
		for i in 12:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/portes_%s_%s%s.png" % [out, theme, s[0], ("_r%d" % int(rise * 100.0)) if rise >= 0.0 else ""])
	get_tree().quit()
