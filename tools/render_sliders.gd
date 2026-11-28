extends Control
## Rendu de contrôle des curseurs (SliderSkin), à l'échelle 1 et à l'échelle d'interface 1,7. godot --path . res://tools/render_sliders.tscn -- out=/tmp
## Outil de contrôle seulement : jamais chargé par le jeu.
func _ready() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	get_window().size = Vector2i(1280, 720)
	var bg := ColorRect.new()
	bg.color = Color("1d140d")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var v := VBoxContainer.new()
	v.position = Vector2(30, 30)
	v.add_theme_constant_override("separation", 22)
	add_child(v)
	for val in [0.1, 0.5, 0.9, 1.0]:
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.01
		s.value = val
		s.custom_minimum_size = Vector2(540, 30)
		SliderSkin.apply(s)
		v.add_child(s)
	var v2 := VBoxContainer.new()
	v2.position = Vector2(640, 30)
	v2.scale = Vector2(1.0, 1.0)
	v2.add_theme_constant_override("separation", 14)
	add_child(v2)
	for val in [0.3, 0.7]:
		var s := HSlider.new()
		s.max_value = 1.0
		s.step = 0.01
		s.value = val
		s.custom_minimum_size = Vector2(400, 24)
		SliderSkin.apply(s, 3, 20)
		v2.add_child(s)
	for i in 8:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(out)
	get_viewport().get_texture().get_image().save_png("%s/sliders.png" % out)
	get_tree().quit()
