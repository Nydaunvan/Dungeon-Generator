extends Control
## Rendu de contrôle de l'énigme (bougies) à l'échelle 2. godot --path . res://tools/render_enigme.tscn -- out=/tmp
## Outil de contrôle seulement : jamais chargé par le jeu.
func _ready() -> void:
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	get_window().size = Vector2i(1280, 720)
	var bg := ColorRect.new()
	bg.color = Color("0c0d12")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var p := TrapPuzzleRiddle.new()
	p.size = TrapPuzzle.SIZE_PX
	p.position = Vector2(60, 60)
	p.scale = Vector2(2, 2)
	p.allowed = 1
	add_child(p)
	p.begin()
	await get_tree().create_timer(2.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join("enigme.png"))
	get_tree().quit()
