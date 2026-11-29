extends SceneTree
## Événements de donjon générés : reproductibles, sans effet sur le reste d'une graine (carte, monstres, objets inchangés quand on les coupe), sans anomalie
## (Mechanisms.validate vide), éléments accessibles, clés placées avant la fosse, récompense cachée.
## Lancer : xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/check_mech_events.gd
func _init() -> void:
	root.size = Vector2i(1280, 800)
	await process_frame
	await create_timer(1.5).timeout
	var data = root.get_node("Data")
	var DG = load("res://scripts/rules/dungeon_generator.gd")
	var ok := true
	var levels_total := 0
	var with_ev := 0
	var kinds := {}
	var invariant := true
	var warnings := 0
	var unreachable := 0
	var plaques := 0
	var far_sum := 0
	for sd in 30:
		var cfg: Dictionary = DG.build_config(data.original_config, 4, 15, 15, "normal", [], 1, 900 + sd)
		var base0: Dictionary = (data.original_config as Dictionary).duplicate(true)
		var ts: Dictionary = (base0.get("trapSettings", {}) as Dictionary).duplicate()
		ts["mechChancePct"] = 0.0
		base0["trapSettings"] = ts
		var cfg0: Dictionary = DG.build_config(base0, 4, 15, 15, "normal", [], 1, 900 + sd)
		var cfg_b: Dictionary = DG.build_config(data.original_config, 4, 15, 15, "normal", [], 1, 900 + sd)
		if str(cfg.levels) != str(cfg_b.levels):
			ok = false
			print("  ECHEC : génération non reproductible, graine ", 900 + sd)
		for li in cfg.levels.size():
			levels_total += 1
			var lv: Dictionary = cfg.levels[li]
			var lv0: Dictionary = cfg0.levels[li]
			var rest: Array = lv.items.filter(func(i): return not str(i.id).begins_with("mech_"))
			if str(lv.mapRows) != str(lv0.mapRows) or str(rest) != str(lv0.items) or str(lv.monsters) != str(lv0.monsters):
				invariant = false
			var mine: Array = lv.items.filter(func(i): return str(i.id).begins_with("mech_"))
			if mine.is_empty():
				continue
			with_ev += 1
			var seen_ids := {}
			for it in lv.items:
				if seen_ids.has(str(it.id)):
					ok = false
					print("  ECHEC : identifiant en double ", it.id)
				seen_ids[str(it.id)] = true
			for it in mine:
				kinds[str(it.type)] = int(kinds.get(str(it.type), 0)) + 1
			var w: Array = Mechanisms.validate(lv)
			warnings += w.size()
			for x in w:
				print("  avertissement niveau ", li + 1, " : ", x.key, " ", x.args)
			var grid: Array = []
			for r in lv.mapRows:
				grid.append((r as String).split(""))
			var dist: Array = DG.bfs(grid, int(lv.startX), int(lv.startY))
			for it in mine:
				if int(dist[int(it.y)][int(it.x)]) < 0 or str(lv.mapRows[int(it.y)])[int(it.x)] != ".":
					unreachable += 1
				if str(it.type) == "chasm" and bool(it.needKey):
					var key: Array = lv.items.filter(func(k): return str(k.get("opensDoorId", "")) == str(it.id))
					if key.size() != 1 or int(dist[int(key[0].y)][int(key[0].x)]) >= int(dist[int(it.y)][int(it.x)]):
						ok = false
						print("  ECHEC : corde absente ou après la fosse")
			# plaque d'indice : lue AVANT le groupe, et tout près de lui
			for pl in mine.filter(func(i): return str(i.type) == "inscription"):
				var members: Array = mine.filter(func(i): return str(i.get("group", "")) == str(pl.hintGroup) and str(i.type) != "inscription")
				if members.is_empty():
					continue
				var dpl := int(dist[int(pl.y)][int(pl.x)])
				var dmin := 1 << 20
				var near := 1 << 20
				var pf: Array = DG.bfs(grid, int(pl.x), int(pl.y))
				for m in members:
					dmin = mini(dmin, int(dist[int(m.y)][int(m.x)]))
					near = mini(near, int(pf[int(m.y)][int(m.x)]))
				plaques += 1
				if dpl >= dmin:
					ok = false
					print("  ECHEC : plaque après le mécanisme (", pl.id, ")")
				if near > int(load("res://scripts/rules/mech_events.gd").NEAR):
					ok = false
					print("  ECHEC : plaque trop loin (", near, " pas) ", pl.id)
				far_sum += near
			var hidden: Array = lv.items.filter(func(i): return str(i.id).begins_with("mech_") and str(i.type) == "chest")
			for c in hidden:
				if not bool(c.get("startHidden", false)):
					ok = false
	print("plaques : %d, distance moyenne au mécanisme : %.1f pas" % [plaques, float(far_sum) / maxf(1.0, float(plaques))])
	print("niveaux avec événement : %d / %d ; familles : %s ; avertissements : %d ; inaccessibles : %d" % [with_ev, levels_total, str(kinds), warnings, unreachable])
	if with_ev == 0 or not invariant or warnings > 0 or unreachable > 0 or kinds.size() < 6:
		ok = false
	print("RESULTAT événements -> ", "OK" if ok else "ECHEC (invariant=%s)" % invariant)
	quit()
