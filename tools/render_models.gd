extends Node3D
## Rendu de contrôle d'une liste de modèles d'accessoires (PropMeshes), alignés sur un sol sombre, vue de près. Capture PNG.
## godot --path . --rendering-method gl_compatibility res://tools/render_models.tscn -- out=/chemin models=barrel,crate0,sack [theme=stone] [name=lot1]
## Outil de contrôle seulement : jamais chargé par le jeu.
var out := "/tmp"
var theme := "stone"
var models: PackedStringArray = ["barrel", "crate", "sack"]
var shot := "models"

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			match kv[0]:
				"out": out = kv[1]
				"theme": theme = kv[1]
				"models": models = kv[1].split(",")
				"name": shot = kv[1]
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
	floor_mesh.size = Vector2(60, 14)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color("2a2522")
	fm.roughness = 0.8
	floor_mesh.material = fm
	var fi := MeshInstance3D.new()
	fi.mesh = floor_mesh
	add_child(fi)
	var gap := 2.4
	var x0 := -float(models.size() - 1) * gap * 0.5
	for i in models.size():
		var mi := MeshInstance3D.new()
		mi.mesh = PropMeshes.get_mesh(models[i])
		mi.position = Vector3(x0 + float(i) * gap, 0.0, 0.0)
		add_child(mi)
	var key := OmniLight3D.new()
	key.light_color = Color("ffb060")
	key.light_energy = 4.5
	key.omni_range = 16.0
	key.position = Vector3(0, 2.4, 3.6)
	add_child(key)
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	cam.current = true
	var span := maxf(3.0, float(models.size()) * gap * 0.62)
	cam.position = Vector3(0.0, 1.3, span)
	cam.look_at(Vector3(0.0, 0.5, 0.0))
	DirAccess.make_dir_recursive_absolute(out)
	for i in 4:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, shot])
	get_tree().quit()
