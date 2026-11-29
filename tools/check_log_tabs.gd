extends Control
## Journal à onglets : Tout / Énigmes / Combat. Contrôle le filtrage, les compteurs d'onglets non lus et la restauration des catégories ; capture /tmp/r/logtabs.png.
## Lancer : xvfb-run -a godot --path . --rendering-method gl_compatibility res://tools/check_log_tabs.tscn
func _ready() -> void:
	await get_tree().create_timer(1.0).timeout
	var gs := GameState.create({})
	gs.log_lines.clear()
	gs.full_log.clear()
	var lp := LogPanel.new()
	lp.size = Vector2(900, 640)
	lp.position = Vector2(20, 20)
	add_child(lp)
	lp.setup(gs)
	gs.add_log("Le groupe avance.")
	gs.log_puzzle("📜 Une inscription : « Dans cet ordre : la dalle du soleil. »")
	gs.log_combat("Le gobelin attaque Aria.", true)
	gs.log_puzzle("⚙️ Le levier est actionné.")
	gs.log_combat("Aria frappe le gobelin.")
	await get_tree().process_frame
	await get_tree().process_frame
	var ok := true
	var all_txt: String = lp.text.get_parsed_text()
	if all_txt.find("inscription") < 0 or all_txt.find("gobelin") < 0:
		ok = false
		print("  ECHEC : « Tout » doit tout afficher")
	lp._set_tab("puzzle")
	await get_tree().process_frame
	var pz: String = lp.text.get_parsed_text()
	if pz.find("inscription") < 0 or pz.find("levier") < 0 or pz.find("gobelin") >= 0 or pz.find("avance") >= 0:
		ok = false
		print("  ECHEC : onglet Énigmes : ", pz)
	gs.log_combat("Un autre coup.")
	if int(lp._unread.get("combat", 0)) != 1:
		ok = false
		print("  ECHEC : compteur de nouveautés combat")
	lp._set_tab("combat")
	await get_tree().process_frame
	var cb: String = lp.text.get_parsed_text()
	if cb.find("gobelin") < 0 or cb.find("autre coup") < 0 or cb.find("inscription") >= 0:
		ok = false
		print("  ECHEC : onglet Combat : ", cb)
	if int(lp._unread.get("combat", 0)) != 0:
		ok = false
		print("  ECHEC : compteur remis à zéro")
	# restauration des catégories depuis le journal complet
	var cats := gs.log_cats()
	if cats != ["", "puzzle", "combat", "puzzle", "combat", "combat"]:
		ok = false
		print("  ECHEC : log_cats = ", cats)
	lp._set_tab("puzzle")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png("/tmp/r/logtabs.png")
	print("RESULTAT journal à onglets -> ", "OK" if ok else "ECHEC")
	get_tree().quit(0 if ok else 1)
