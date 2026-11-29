extends Node3D
## Capture des deux toiles d'araignée HD devant un mur sombre : godot --path . --rendering-method gl_compatibility res://tools/render_web.tscn -- out=/tmp/r
func _ready() -> void:
	var out := "/tmp/r"
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2 and kv[0] == "out":
			out = kv[1]
	get_window().size = Vector2i(1280, 720)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("050403")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("40342a")
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var wall := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 6)
	pm.orientation = PlaneMesh.FACE_Z
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color("3a342e")
	wm.roughness = 0.9
	pm.material = wm
	wall.mesh = pm
	wall.position = Vector3(0, 1.5, -0.4)
	add_child(wall)
	var t0 := Time.get_ticks_msec()
	for v in 2:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(1.5, 1.5)
		qm.material = WebTex.material(v)
		q.mesh = qm
		q.position = Vector3(-1.1 + 2.2 * float(v), 1.6, 0.0)
		add_child(q)
	print("génération des toiles : ", Time.get_ticks_msec() - t0, " ms")
	var l := OmniLight3D.new()
	l.light_color = Color("ffb060")
	l.light_energy = 3.0
	l.omni_range = 9.0
	l.position = Vector3(0.2, 2.0, 2.2)
	add_child(l)
	var cam := Camera3D.new()
	cam.fov = 42.0
	add_child(cam)
	cam.current = true
	cam.position = Vector3(0, 1.5, 3.4)
	cam.look_at(Vector3(0, 1.5, 0))
	await get_tree().create_timer(0.6).timeout
	get_viewport().get_texture().get_image().save_png(out + "/web.png")
	get_tree().quit()
