extends Node
## Atelier : la fiche de chaque mécanisme se construit sans erreur, les valeurs par défaut sont posées, la herse et les avertissements fonctionnent.
## Lancer : xvfb-run -a godot --path . --rendering-method gl_compatibility res://tools/check_admin_mech.tscn
func _ready() -> void:
	await get_tree().create_timer(1.5).timeout
	var ok := true
	var lvl := {"id": "t", "name": "t", "mapRows": ["#####", "#...#", "#.D.#", "#...#", "#####"], "startX": 1, "startY": 1, "monsters": [], "items": [], "doors": [{"id": "d1", "x": 2, "y": 2, "locked": true}], "stairs": []}
	var types := ["switch", "brazier", "plate", "bell", "statue", "tome", "inscription", "offering", "crack", "prisoner", "chasm", "pendulum"]
	var n := 0
	for t in types:
		var it: Dictionary = AdminLevels._new_item(lvl, 1 + n % 3, 1, t)
		n += 1
		var box := VBoxContainer.new()
		add_child(box)
		AdminLevels._item_details(box, it, lvl)
		if box.get_child_count() == 0:
			ok = false
			print("  ECHEC : fiche vide pour ", t)
		if str(it.get("name", "")) == "" or str(it.get("name", "")) == L.t("common.nouvel_objet"):
			ok = false
			print("  ECHEC : nom par défaut pour ", t)
		for k in Mechanisms.defaults(t):
			if not it.has(k):
				ok = false
				print("  ECHEC : champ manquant ", t, " ", k)
		box.queue_free()
	var warns: Array = Mechanisms.validate(lvl)
	print("avertissements : ", warns.size())
	var host := VBoxContainer.new()
	add_child(host)
	AdminMech.level_warnings(host, lvl)
	var door_box := VBoxContainer.new()
	add_child(door_box)
	AdminMech.door_card(door_box, lvl, lvl.doors[0])
	if door_box.get_child_count() < 2:
		ok = false
		print("  ECHEC : fiche de porte")
	# suppression d'un objet : les références sont nettoyées
	var sw: Dictionary = lvl.items[0]
	sw["switchOpensDoorId"] = "d1"
	var ch: Dictionary = AdminLevels._new_item(lvl, 3, 3, "chest")
	ch["startHidden"] = true
	sw["switchRevealItemId"] = str(ch.id)
	AdminLevels._remove_item(lvl, str(ch.id))
	if str(sw.get("switchRevealItemId", "x")) != "":
		ok = false
		print("  ECHEC : référence vers un objet supprimé non nettoyée")
	print("RESULTAT atelier mécanismes -> ", "OK" if ok else "ECHEC")
	get_tree().quit()
