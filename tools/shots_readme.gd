extends SceneTree
## Captures du README (docs/img) : accueil puis scènes choisies du Donjon d'Origine. Rendu GL Compatibility. Usage :
## xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/shots_readme.gd -- out=docs/img size=1600x900 only=accueil,niveau3
## Chaque capture : <out>/<nom>.png (à convertir en .jpg ensuite)
var main: Node
var out := "docs/img"

func _facing(cell: Vector2i, dist: int) -> bool:
	var g: DungeonGrid = main.grid
	for d in 4:
		var v: Vector2i = DungeonGrid.DIRS[d]
		var ok := true
		for k in range(1, dist + 1):
			if not g.is_walkable(cell.x - v.x * k, cell.y - v.y * k):
				ok = false
		if ok:
			main.rig.place(g, cell.x - v.x * dist, cell.y - v.y * dist, d)
			return true
	return false

func _shot(name: String) -> void:
	await create_timer(1.8).timeout
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("shot ", name)

func _item(id: String) -> Dictionary:
	for it in main.level.items:
		if str(it.id) == id:
			return it
	return {}

func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2: args[kv[0]] = kv[1]
	var sz := str(args.get("size", "1600x900")).split("x")
	root.size = Vector2i(int(sz[0]), int(sz[1]))
	out = str(args.get("out", "docs/img"))
	var only: Array = str(args.get("only", "")).split(",", false)
	await process_frame
	var dd: Node = root.get_node("Data")
	dd.set_lang("fr")
	if only.is_empty() or only.has("accueil"):
		var home: Node = load("res://scenes/home.tscn").instantiate()
		root.add_child(home)
		await create_timer(3.0).timeout
		for m in get_nodes_in_group("modal"):
			m.close()
		await create_timer(1.2).timeout
		root.get_viewport().get_texture().get_image().save_png("%s/accueil.png" % out)
		home.queue_free()
		await process_frame
	dd.play_origin = "original"
	dd.play_config = dd.original_config.duplicate(true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(2.5).timeout
	# nom -> [niveau (0..6), objet visé, distance] ou [niveau, x, y, direction (0 N, 1 E, 2 S, 3 O)] pour un point de vue précis
	var plan := {
		"niveau1": [0, "fountain_0", 2], "niveau2": [1, "mech_1_1", 2], "niveau3": [2, 12, 1, 2],
		"niveau4": [3, 5, 5, 0], "niveau5": [4, 12, 7, 0], "niveau6": [5, "mech_5_1", 2], "niveau7": [6, 3, 4, 1],
	}
	for name in plan.keys():
		if not only.is_empty() and not only.has(name):
			continue
		var p: Array = plan[name]
		main.load_level(int(p[0]))
		await create_timer(2.5).timeout
		if p.size() == 4:
			main.rig.place(main.grid, int(p[1]), int(p[2]), int(p[3]))
		else:
			var it := _item(str(p[1]))
			if not it.is_empty():
				_facing(Vector2i(int(it.x), int(it.y)), int(p[2]))
		await _shot(name)
	for b in []:
		if not only.is_empty() and not only.has(b[0]):
			continue
		main.load_level(int(b[1]))
		await create_timer(2.5).timeout
		main.wand.paused_if = func(): return true
		for m in main.level.monsters:
			if m.get("isBoss", false):
				_facing(Vector2i(int(m.x), int(m.y)), 3)
		await _shot(b[0])
	for b in [["combat_boss1", 0], ["combat_boss7", 6]]:
		if not only.is_empty() and not only.has(b[0]):
			continue
		main.load_level(int(b[1]))
		await create_timer(2.5).timeout
		main.wand.paused_if = func(): return true
		for m in main.level.monsters:
			if m.get("isBoss", false):
				_facing(Vector2i(int(m.x), int(m.y)), 1)
		main.ctrl.refresh()
		await create_timer(3.0).timeout
		await _shot(b[0])
	if only.is_empty() or only.has("combat"):
		main.load_level(1)
		await create_timer(2.5).timeout
		main.wand.paused_if = func(): return true
		var lst: Dictionary = main.ctrl.combat.lstate().monsters
		for m in main.level.monsters:
			var st: Dictionary = lst.get(str(m.id), {})
			if st.is_empty() or not st.alive or m.get("isBoss", false):
				continue
			_facing(Vector2i(int(st.x), int(st.y)), 1)
			break
		main.ctrl.refresh()
		await create_timer(3.0).timeout
		await _shot("combat")
	quit()
