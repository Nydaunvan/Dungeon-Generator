extends Node3D
## Rendu de contrôle du mur fissuré : fissure intacte (gauche) et brèche ouverte (droite) dans un mur de pierre, sous une torche. Capture PNG.
## Usage : godot --path . --rendering-method gl_compatibility res://tools/render_crack.tscn -- out=/chemin [theme=stone] [w=2560] [h=1440] [view=duo|close]
## Outil de contrôle seulement : jamais chargé par le jeu.
func _ready() -> void:
	var out := "/tmp"
	var theme := "stone"
	var w := 1920
	var h := 1080
	var view := "duo"
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			match kv[0]:
				"out": out = kv[1]
				"theme": theme = kv[1]
				"w": w = int(kv[1])
				"h": h = int(kv[1])
				"view": view = kv[1]
	get_window().size = Vector2i(w, h)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("050403")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("40342a")
	env.ambient_light_energy = 0.8
	VisualFx.apply_environment(env, theme, false)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var mats := ThemeMaterials.for_theme(theme)
	var wall := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.orientation = PlaneMesh.FACE_Z
	pm.size = Vector2(9, 3.2)
	wall.mesh = pm
	wall.material_override = mats.get("wall")
	wall.position = Vector3(0, 1.6, 0)
	add_child(wall)
	var fl := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(9, 5)
	fl.mesh = fm
	fl.material_override = mats.get("floor")
	fl.position = Vector3(0, 0, 2.5)
	add_child(fl)
	var xs := [-1.6, 1.6] if view == "duo" else [0.0]
	var intact := view == "closec"
	for i in xs.size():
		var mi := MeshInstance3D.new()
		mi.mesh = PropMeshes.get_mesh("mech_crack_open" if ((view == "close" or i == 1) and not intact) else "mech_crack")
		mi.position = Vector3(xs[i], 0, 0)
		add_child(mi)
	for x in [-3.2, 0.0, 3.2]:
		var l := OmniLight3D.new()
		l.light_color = Color("ffb060")
		l.light_energy = 2.6
		l.omni_range = 6.0
		l.position = Vector3(x, 2.1, 0.5)
		add_child(l)
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	cam.position = Vector3(0, 1.25, 4.4) if view == "duo" else Vector3(0, 1.2, 2.6)
	cam.look_at(Vector3(0, 1.1, 0))
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
