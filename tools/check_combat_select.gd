extends SceneTree
## Début de combat : le héros sélectionné est le premier de la file d'initiative, même si un autre l'était avant.
## xvfb-run -a godot --rendering-driver opengl3 --path . --script res://tools/check_combat_select.gd
var main: Node
func _facing(cell: Vector2i, dist: int) -> bool:
	var g = main.grid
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
func _init() -> void:
	await process_frame
	var dd: Node = root.get_node("Data")
	dd.set_lang("fr")
	dd.play_origin = "original"
	dd.play_config = dd.original_config.duplicate(true)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(2.0).timeout
	var fails: Array = []
	main.load_level(1)
	await create_timer(2.0).timeout
	main.wand.paused_if = func(): return true
	var gs = main.gs
	var last := str(gs.party[0].id)      # Thane, le plus lent : jamais le premier de la file
	gs.active_char_id = last
	for m in main.level.monsters:
		if m.get("isBoss", false):
			continue
		if _facing(Vector2i(int(m.x), int(m.y)), 1):
			break
	main.ctrl.refresh()
	await create_timer(1.0).timeout
	var cb = main.ctrl.combat
	var expected := ""
	for k in cb.round_order():
		if str(k).begins_with("char_"):
			expected = str(k).substr(5)
			break
	print("en combat: ", cb.in_combat(), " ordre: ", cb.round_order(), " actif: ", gs.active_char_id, " attendu: ", expected, " (avant: ", last, ")")
	if not cb.in_combat():
		fails.append("pas de combat")
	if expected == "" or gs.active_char_id != expected:
		fails.append("le héros sélectionné n'est pas le premier de la file")
	print("COMBAT_SELECT ", "OK" if fails.is_empty() else "ECHEC " + str(fails))
	quit()
