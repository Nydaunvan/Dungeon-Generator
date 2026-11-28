extends SceneTree
## Mécanismes de donjon : règles de jeu (combinaisons de leviers, braseros qui s'éteignent, dalles dans l'ordre, cloches, statues, livres, autels, balance,
## mur fissuré, prisonnier, fosse), cohérence des données (validation, nettoyage) et rejouabilité (aucun état hors des états sauvegardés).
## Lancer : xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/check_mechanisms.gd
var ok := true
var m

func _fail(msg: String) -> void:
	ok = false
	print("  ECHEC : ", msg)

func _check(cond: bool, msg: String) -> void:
	if not cond:
		_fail(msg)

func _item(id: String, type: String, extra: Dictionary = {}) -> Dictionary:
	var it := {"id": id, "name": id, "icon": "💎", "x": int(m.rig.gx), "y": int(m.rig.gy), "type": type, "startHidden": false}
	it.merge(Mechanisms.defaults(type), true)
	it.merge(extra, true)
	m.level.items.append(it)
	return it

func _st(it: Dictionary) -> Dictionary:
	return m.gs.item_state(str(m.level.id), str(it.id))

func _logs_since(n: int) -> String:
	var out := ""
	for k in range(n, m.gs.full_log.size()):
		out += str(m.gs.full_log[k].get("text", "")) + "\n"
	return out

func _init() -> void:
	root.size = Vector2i(1280, 800)
	await process_frame
	await create_timer(1.5).timeout
	var data = root.get_node("Data")
	var DG = load("res://scripts/rules/dungeon_generator.gd")
	var cfg: Dictionary = DG.build_config(data.original_config, 3, 15, 15, "normal", [], 1, 4242)
	data.launch(cfg, "random")
	await create_timer(7.0).timeout
	m = current_scene
	for i in 120:
		if not m.ctrl.model_in_combat() and get_nodes_in_group("modal").is_empty():
			break
		if m.ctrl.model_in_combat() and m.ctrl.in_combat():
			m.ctrl.attack()
		await create_timer(0.4).timeout
	m.wand.paused_if = func(): return true
	var mech = m.inter.mech
	var chest := _item("c_hidden", "chest", {"startHidden": true})

	# ---- 1. leviers en combinaison (ordre imposé)
	print("1. leviers en combinaison")
	var l1 := _item("l1", "switch", {"group": "gl", "order": 1, "color": 0})
	var l2 := _item("l2", "switch", {"group": "gl", "order": 2, "color": 1})
	var l3 := _item("l3", "switch", {"group": "gl", "order": 3, "color": 2, "switchRevealItemId": "c_hidden", "message": "Clac."})
	_check(Mechanisms.mode(m.level, "gl") == "seq", "mode seq")
	m.inter._trigger_switch(l2)       # mauvais ordre
	_check(not _st(l2).get("triggered", false), "levier hors ordre : retombe")
	m.inter._trigger_switch(l1)
	_check(_st(l1).get("triggered", false), "levier 1 enfoncé")
	m.inter._trigger_switch(l3)       # saute le 2
	_check(not _st(l1).get("triggered", false) and not _st(l3).get("triggered", false), "tout retombe après une erreur")
	m.inter._trigger_switch(l1)
	m.inter._trigger_switch(l2)
	_check(not mech.solved(l1), "pas encore résolu")
	m.inter._trigger_switch(l3)
	_check(mech.solved(l1), "combinaison résolue")
	_check(not _st(chest).get("hidden", true), "coffre révélé par la combinaison")
	m.inter._trigger_switch(l3)       # déjà actionné : sans effet
	_check(_st(l3).get("triggered", false), "levier reste enfoncé")

	# ---- 2. cloches (tous, sans ordre) et braseros qui s'éteignent
	print("2. cloches, braseros")
	var chest2 := _item("c_hidden2", "chest", {"startHidden": true})
	var b1 := _item("b1", "bell", {"group": "gb", "pitch": 0})
	var b2 := _item("b2", "bell", {"group": "gb", "pitch": 2, "switchRevealItemId": "c_hidden2"})
	_check(Mechanisms.mode(m.level, "gb") == "all", "mode all")
	mech.interact(b1)
	mech.interact(b1)      # deux fois la même : ne compte qu'une fois
	_check(not mech.solved(b1), "une cloche sur deux")
	mech.interact(b2)
	_check(mech.solved(b1) and not _st(chest2).get("hidden", true), "toutes les cloches : résolu")
	var chest3 := _item("c_hidden3", "chest", {"startHidden": true})
	var f1 := _item("f1", "brazier", {"group": "gf", "burnTicks": 6})
	var f2 := _item("f2", "brazier", {"group": "gf", "burnTicks": 6, "switchRevealItemId": "c_hidden3"})
	mech.interact(f1)
	for k in 12:
		mech.tick()
	_check(not _st(f1).has("lit"), "brasero éteint au bout de burnTicks")
	mech.interact(f1)
	mech.interact(f2)
	_check(mech.solved(f1) and not _st(chest3).get("hidden", true), "braseros allumés ensemble : résolu")
	for k in 40:
		mech.tick()
	_check(_st(f1).has("lit"), "brasero résolu : reste allumé")

	# ---- 3. dalles dans l'ordre : une erreur coûte des PV et remet tout à zéro
	print("3. dalles")
	var chest4 := _item("c_hidden4", "chest", {"startHidden": true})
	var p1 := _item("p1", "plate", {"group": "gp", "order": 1, "symbol": 0})
	var p2 := _item("p2", "plate", {"group": "gp", "order": 2, "symbol": 3, "switchRevealItemId": "c_hidden4"})
	var hp0 := 0
	for c in m.gs.alive_party():
		hp0 += int(c.hp)
	mech.step(p2)       # mauvais ordre (le voleur éventuel pardonne une fois)
	var hp1 := 0
	for c in m.gs.alive_party():
		hp1 += int(c.hp)
	_check(hp1 <= hp0, "erreur de dalle : jamais de PV gagnés")
	mech.step(p1)
	_check(_st(p1).get("pressed", false), "dalle 1 enfoncée")
	mech.step(p2)
	_check(mech.solved(p1) and not _st(chest4).get("hidden", true), "dalles dans l'ordre : résolu")

	# ---- 4. statues
	print("4. statues")
	var chest5 := _item("c_hidden5", "chest", {"startHidden": true})
	var s1 := _item("s1", "statue", {"group": "gs", "facing": 0, "targetFacing": 2, "switchRevealItemId": "c_hidden5"})
	var s2 := _item("s2", "statue", {"group": "gs", "facing": 3, "targetFacing": 3})
	mech.interact(s1)
	_check(mech.facing_of(s1) == 1 and not mech.solved(s1), "statue tourne d'un quart")
	mech.interact(s1)
	_check(mech.facing_of(s1) == 2 and mech.solved(s1) and not _st(chest5).get("hidden", true), "statues orientées : résolu")

	# ---- 5. livres-clés
	print("5. livres")
	var chest6 := _item("c_hidden6", "chest", {"startHidden": true})
	var t1 := _item("t1", "tome", {"group": "gt", "text": "Page un."})
	var t2 := _item("t2", "tome", {"group": "gt", "text": "", "switchRevealItemId": "c_hidden6"})
	mech.interact(t1)
	_check(_st(t1).get("read", false) and not mech.solved(t1), "première page lue")
	mech.interact(t2)
	_check(mech.solved(t1) and not _st(chest6).get("hidden", true), "toutes les pages : résolu")

	# ---- 6. autel d'offrande (or) et balance (objets)
	print("6. offrandes")
	var chest7 := _item("c_hidden7", "chest", {"startHidden": true})
	var al := _item("al", "offering", {"offerMode": "gold", "offerGold": 100000, "switchRevealItemId": "c_hidden7"})
	var g0: int = m.gs.gold
	mech.interact(al)
	_check(not _st(al).get("done", false) and m.gs.gold == g0, "or insuffisant : rien ne se passe")
	al["offerGold"] = 10
	m.gs.gold = 50
	for c in m.gs.alive_party():
		if str(c.classId) in ["class_priest", "class_cleric", "class_paladin", "class_crusader"]:
			al["offerGold"] = 10
	mech.interact(al)
	_check(_st(al).get("done", false) and m.gs.gold < 50 and not _st(chest7).get("hidden", true), "offrande d'or acceptée et or retiré")
	var chest8 := _item("c_hidden8", "chest", {"startHidden": true})
	var sc := _item("sc", "offering", {"style": "scale", "offerMode": "count", "offerCategory": "potion", "offerCount": 2, "switchRevealItemId": "c_hidden8"})
	var inv0: int = m.gs.inventory.size()
	mech.interact(sc)
	_check(not _st(sc).get("done", false), "balance : pas assez de potions")
	for k in 2:
		m.gs.inventory.append({"id": "pot_t%d" % k, "uid": "pot_t%d" % k, "name": "Potion", "type": "potion", "heal": 5})
	mech.interact(sc)
	_check(_st(sc).get("done", false) and m.gs.inventory.size() == inv0 and not _st(chest8).get("hidden", true), "balance : deux potions déposées")

	# ---- 7. mur fissuré (le voleur réussit toujours), prisonnier, fosse
	print("7. mur, prisonnier, fosse")
	var chest9 := _item("c_hidden9", "chest", {"startHidden": true})
	var cr := _item("cr", "crack", {"switchRevealItemId": "c_hidden9", "crackForce": 0})
	var broke := false
	for k in 80:
		mech.interact(cr)
		if _st(cr).get("broken", false):
			broke = true
			break
	_check(broke, "mur fissuré : finit par céder")
	_check(not _st(chest9).get("hidden", true), "mur fissuré : effet appliqué")
	var pr := _item("pr", "prisoner", {"needKey": true, "rewardGold": 33, "text": "Merci."})
	var g1: int = m.gs.gold
	mech.interact(pr)
	_check(not _st(pr).get("freed", false), "cage fermée sans clé")
	m.gs.inventory.append({"id": "key_pr", "uid": "key_pr", "name": "Clé de cage", "type": "key", "opensDoorId": "pr"})
	mech.interact(pr)
	_check(_st(pr).get("freed", false) and m.gs.gold == g1 + 33, "prisonnier libéré avec la clé, récompense versée")
	var ch := _item("ch", "chasm", {"needKey": false})
	mech.step(ch)
	_check(_st(ch).get("spanned", false), "fosse franchie")

	# ---- 8. levier relié à la hache : trouvé en premier, il bloque la hache et donne un indice
	print("8. levier avant la hache")
	var axe := _item("axe_t", "pendulum", {"axis": "ns", "x": int(m.rig.gx) + 3, "y": int(m.rig.gy)})
	var lv := _item("lv_t", "switch", {"switchDisarmsId": "axe_t"})
	var n0: int = m.gs.full_log.size()
	m.inter._trigger_switch(lv)
	var logs := _logs_since(n0)
	_check(_st(axe).get("disarmed", false), "hache bloquée par un levier trouvé avant elle")
	_check(_st(axe).get("known", false), "hache marquée connue")
	_check(logs.find("chaîne") >= 0 or logs.find("chain") >= 0, "indice du levier dans le journal")

	# ---- 8b. récompense de résolution
	print("8b. récompense")
	var gb0: int = int(m.gs.gold)
	var rw := _item("rw1", "switch", {"solveGold": 40})
	m.inter._trigger_switch(rw)
	_check(int(m.gs.gold) >= gb0 + 40, "or de résolution versé (%d -> %d)" % [gb0, int(m.gs.gold)])
	var gb1: int = int(m.gs.gold)
	var rw2 := _item("rw2", "switch", {})
	m.inter._trigger_switch(rw2)
	_check(int(m.gs.gold) > gb1, "récompense par défaut quand rien n'est configuré")
	var gb2: int = int(m.gs.gold)
	var rw3 := _item("rw3", "switch", {"message": "Clic."})
	m.inter._trigger_switch(rw3)
	_check(int(m.gs.gold) == gb2, "pas de récompense par défaut si un message est configuré")

	# ---- 9. validation et nettoyage
	print("9. validation")
	var bad := _item("bad", "switch", {"switchOpensDoorId": "porte_fantome", "switchRevealItemId": "objet_fantome", "group": "gx", "order": 2})
	var bad2 := _item("bad2", "switch", {"group": "gx", "order": 2})
	var w := Mechanisms.validate(m.level)
	var keys: Array = []
	for e in w:
		keys.append(str(e.key))
	_check(keys.has("ui.mech.w_door_missing"), "porte fantôme signalée")
	_check(keys.has("ui.mech.w_item_missing"), "objet fantôme signalé")
	_check(keys.has("ui.mech.w_order_dup"), "rang en double signalé")
	var fixed := Mechanisms.sanitize(m.level)
	_check(fixed >= 2 and str(bad.switchOpensDoorId) == "" and str(bad.switchRevealItemId) == "", "références cassées nettoyées (%d)" % fixed)
	Mechanisms.remove_item(m.level, "bad2")
	_check(Mechanisms.find_item(m.level, "bad2").is_empty(), "objet retiré")
	# aucun état hors des états sauvegardés : tout est du JSON simple
	var js := JSON.stringify(m.gs.level_states)
	_check(js.length() > 0 and JSON.parse_string(js) != null, "états sérialisables")
	print("RESULTAT mécanismes -> ", "OK" if ok else "ECHEC")
	quit()
