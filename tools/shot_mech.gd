extends SceneTree
## Capture d'un événement de donjon généré : … --script res://tools/shot_mech.gd -- kind=bells out=/tmp/m.png [seed=1] [step=1] [light=1]
## Fabrique un donjon où seule cette famille d'événement peut apparaître, place le groupe à 2 cases (ou 1) de l'élément et le regarde.
func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2: args[kv[0]] = kv[1]
	var kind := str(args.get("kind", "bells"))
	root.size = Vector2i(1280, 720)
	await process_frame
	var data = root.get_node("Data")
	var DG = load("res://scripts/rules/dungeon_generator.gd")
	var want: String = {"levers": "switch", "valves": "switch", "braziers": "brazier", "plates": "plate", "bells": "bell", "statues": "statue", "tomes": "tome", "offering": "offering", "crack": "crack", "prisoner": "prisoner", "chasm": "chasm"}[kind]
	var base: Dictionary = (data.original_config as Dictionary).duplicate(true)
	var ts: Dictionary = (base.get("trapSettings", {}) as Dictionary).duplicate()
	ts["pendulumChancePct"] = 0.0
	ts["mechChancePct"] = 100.0
	ts["mechMaxPerLevel"] = 1.0
	for k in ["levers", "valves", "braziers", "plates", "bells", "statues", "tomes", "offering", "crack", "prisoner", "chasm"]:
		ts["mechW_" + k] = 1.0 if k == kind else 0.0
	base["trapSettings"] = ts
	var cfg: Dictionary = {}
	var target: Dictionary = {}
	for sd in range(int(args.get("seed", 1)), 200):
		cfg = DG.build_config(base, 1, 17, 17, "normal", [], 1, sd)
		for lv in cfg.levels:
			var mine: Array = lv.items.filter(func(i): return str(i.id).begins_with("mech_") and str(i.type) == want)
			if not mine.is_empty():
				target = mine[0]
				break
		if not target.is_empty():
			print("graine ", sd)
			break
	data.launch(cfg, "random")
	await create_timer(9.0).timeout
	var m = current_scene
	for mo in get_nodes_in_group("modal"):
		mo.queue_free()
	var guard := 0
	while m.wand.level.is_empty() and guard < 600:
		await create_timer(0.1).timeout
		guard += 1
	await create_timer(2.5).timeout
	m.wand.paused_if = func(): return true
	m.layout.sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var tx := int(target.x)
	var ty := int(target.y)
	var best := Vector2i(-1, -1)
	var bd := -1
	var dirs := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	for d in 4:
		for k in [int(args.get("step", 2)), 1]:
			var c: Vector2i = Vector2i(tx, ty) - dirs[d] * k
			var ok := true
			for j in range(1, k + 1):
				var cc: Vector2i = Vector2i(tx, ty) - dirs[d] * j
				if cc.x < 0 or cc.y < 0 or cc.y >= m.level.mapRows.size() or cc.x >= str(m.level.mapRows[cc.y]).length() or str(m.level.mapRows[cc.y])[cc.x] != ".":
					ok = false
			if ok and bd < 0:
				best = c
				bd = d
	print("élément ", target.type, " en ", tx, ",", ty, " ; joueur en ", best, " dir ", bd, " niveau ", m.level.id)
	if bd >= 0:
		m.rig.place(m.grid, best.x, best.y, bd)
	await create_timer(1.5).timeout
	var stack2: Array = [m.level_node]
	while not stack2.is_empty():
		var nd2: Node = stack2.pop_back()
		if str(nd2.name).contains(str(target.id)) and nd2 is Node3D:
			print("noeud ", nd2.name, " visible=", nd2.visible, " pos=", (nd2 as Node3D).global_position, " rig=", m.rig.global_position)
		stack2.append_array(nd2.get_children())
	root.get_viewport().get_texture().get_image().save_png(str(args.get("out", "/tmp/m.png")))
	quit()
