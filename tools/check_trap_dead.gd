extends Node
## Contrôle : une méthode de piège liée à un héros (force, magie, sondage, bravoure) est bloquée quand le meilleur du groupe pour la caractéristique est à terre.
## godot --headless --path . res://tools/check_trap_dead.tscn
func _ready() -> void:
	await get_tree().create_timer(0.5).timeout
	var gs: GameState = _gs()
	var ok := true
	for id in ["force", "dispel", "probe", "volunteer", "disarm", "bypass", "exert", "sacrifice"]:
		if not TrapRules.blocked_by(gs, id).is_empty():
			print("ECHEC : %s bloquée avec tout le groupe vivant" % id)
			ok = false
	var stat_of := {"force": "force", "dispel": "int", "probe": "int", "volunteer": "con"}
	for id in stat_of:
		var gs2: GameState = _gs()
		var top: Dictionary = TrapRules._best_any(gs2, stat_of[id])
		top["hp"] = 0
		if TrapRules.blocked_by(gs2, id).is_empty():
			print("ECHEC : %s non bloquée alors que %s est à terre" % [id, top.get("name")])
			ok = false
		for other in ["disarm", "bypass", "exert", "sacrifice"]:
			if not TrapRules.blocked_by(gs2, other).is_empty():
				print("ECHEC : %s bloquée à tort" % other)
				ok = false
	print("RESULTAT pièges et héros à terre -> ", "OK" if ok else "ECHEC")
	get_tree().quit()

## Groupe d'essai : un guerrier (force/con), un mage (int), une archère (dex).
func _gs() -> GameState:
	var gs: GameState = GameState.create({})
	gs.party = [
		{"id": "w", "name": "Thane", "hp": 50, "force": 16, "int": 8, "con": 15, "dex": 10, "effForce": 16, "effInt": 8, "effCon": 15, "effDex": 10},
		{"id": "m", "name": "Zael", "hp": 30, "force": 8, "int": 17, "con": 9, "dex": 11, "effForce": 8, "effInt": 17, "effCon": 9, "effDex": 11},
		{"id": "a", "name": "Sable", "hp": 40, "force": 10, "int": 10, "con": 10, "dex": 16, "effForce": 10, "effInt": 10, "effCon": 10, "effDex": 16},
	]
	return gs
