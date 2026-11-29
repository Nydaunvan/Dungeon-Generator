extends SceneTree
## Captures de chaque niveau du Donjon d'Origine (vue de départ, puis face à chaque boss). Usage :
## xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/render_origin.gd -- out=/tmp/o size=1280x800 levels=0,1,2
func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2: args[kv[0]] = kv[1]
	var sz := str(args.get("size", "1280x800")).split("x")
	root.size = Vector2i(int(sz[0]), int(sz[1]))
	await process_frame
	var dd: Node = root.get_node("Data")
	dd.play_origin = "original"
	dd.play_config = dd.original_config.duplicate(true)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(2.5).timeout
	var out := str(args.get("out", "/tmp/o"))
	for s in str(args.get("levels", "0,1,2,3,4,5,6")).split(","):
		var i := int(s)
		main.load_level(i)
		var arr: Dictionary = main._arrival(main.level, {})   # comme à l'arrivée par un escalier : jamais sur la case de l'escalier
		main.rig.place(main.grid, int(arr.x), int(arr.y), int(arr.dir))
		await create_timer(3.0).timeout
		print("L%d rig=(%d,%d) dir=%s" % [i + 1, main.rig.gx, main.rig.gy, str(main.rig.dir)])
		root.get_viewport().get_texture().get_image().save_png("%s_l%d_start.png" % [out, i + 1])
		for m in main.level.monsters:
			if m.get("isBoss", false):
				var g: DungeonGrid = main.grid
				for d in 4:
					var v: Vector2i = DungeonGrid.DIRS[d]
					var from := Vector2i(int(m.x), int(m.y)) - v
					if g.is_walkable(from.x, from.y):
						main.rig.place(g, from.x, from.y, d)
						break
		await create_timer(1.5).timeout
		root.get_viewport().get_texture().get_image().save_png("%s_l%d_boss.png" % [out, i + 1])
	quit()
