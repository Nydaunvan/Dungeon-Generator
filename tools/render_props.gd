extends Node3D
## Rendu de contrôle des accessoires de salle (PropMeshes / PropNoble) : une rangée de modèles sous une lumière chaude, vue de près. Capture PNG.
## Usage : godot --path . --rendering-method gl_compatibility res://tools/render_props.tscn -- out=/chemin/dossier [theme=gothic]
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
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("050403")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("40342a")
	env.ambient_light_energy = 0.9
	VisualFx.apply_environment(env, theme, false)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(30, 14)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("2a2a30")
	fm.roughness = 0.8
	floor_mesh.material = fm
	var fi := MeshInstance3D.new()
	fi.mesh = floor_mesh
	add_child(fi)
	var rows := [
		[["brazier_iron", 0.0], ["brazier_gold", 0.0], ["vase0", 0.0], ["vase1", 0.0], ["gold_pile0", 0.0], ["gold_pile1", 0.0], ["coins1", 0.0]],
		[["gold_hoard0", 0.0], ["gold_bars", 0.0], ["candelabra_g1", 0.0], ["altar_g", 0.0]],
	]
	var shots := {"rangee": Vector3(0.0, 1.5, 5.0), "hoard": Vector3(0.0, 1.4, 4.2)}
	var ri := 0
	for row in rows:
		var x := -float(row.size() - 1) * 0.9 - 0.0
		x = -float(row.size() - 1) * 1.1
		for it in row:
			var mi := MeshInstance3D.new()
			mi.mesh = PropMeshes.get_mesh(str(it[0]))
			mi.position = Vector3(x, 0, -4.0 * float(ri))
			add_child(mi)
			var nm := str(it[0])
			var fl := Vector3.ZERO
			if nm.begins_with("brazier"):
				fl = Vector3(0, 1.2, 0)
			if fl != Vector3.ZERO:
				var l := OmniLight3D.new()
				l.light_color = Color("ffb060") if nm == "brazier_iron" else Color("ffd070")
				l.light_energy = 2.5
				l.omni_range = 5.0
				l.position = mi.position + fl + Vector3(0, 0.1, 0)
				add_child(l)
			x += 2.2
		ri += 1
	var key := OmniLight3D.new()      # lumière d'inspection : la torche du joueur
	key.light_color = Color("ffb060")
	key.light_energy = 4.5
	key.omni_range = 14.0
	key.position = Vector3(0, 2.2, 3.5)
	add_child(key)
	var cam := Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	cam.current = true
	DirAccess.make_dir_recursive_absolute(out)
	var views := [["a_braseros_jarres", Vector3(-3.3, 1.2, 2.6), Vector3(-3.3, 0.6, 0)], ["b_or", Vector3(3.3, 1.1, 2.4), Vector3(3.3, 0.2, 0)], ["c_tresor", Vector3(0.0, 1.5, -0.8), Vector3(0.0, 0.3, -4.0)], ["d_ensemble", Vector3(0.0, 1.8, 7.5), Vector3(0.0, 0.5, 0)]]
	for v in views:
		cam.position = v[1]
		cam.look_at(v[2])
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/props_%s.png" % [out, v[0]])
	get_tree().quit()
