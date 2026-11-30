extends Node
## Accessoires refaits (PropNoble) : chaque modèle se construit, a des sommets, des surfaces, des dimensions plausibles et s'exécute vite. godot --headless --path . res://tools/check_props_noble.tscn
func _ready() -> void:
	await get_tree().process_frame
	var fails: Array = []
	for k in range(PropTex.WOOD, PropTex.COUNT):      # comme au chargement du jeu (LevelAssets.build_all) : les matériaux sont fabriqués d'avance, hors du chronométrage
		PropTex.material(k)
	PropTex.generic_matte()
	PropTex.generic_metal()
	PropTex.generic_gold()
	for n in ["brazier_iron", "brazier_gold", "vase0", "vase1", "gold_pile0", "gold_pile1", "gold_hoard0", "coins0", "coins1", "coins2", "gold_bars", "chandelier"]:
		var t0 := Time.get_ticks_msec()
		var m := PropMeshes.get_mesh(n)
		var ms := Time.get_ticks_msec() - t0
		var bb := m.get_aabb()
		var tris := 0
		for s in m.get_surface_count():
			tris += (m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
		print("%-13s %2d surf  %6d tris  %4d ms  taille %s  pos %s" % [n, m.get_surface_count(), tris, ms, bb.size, bb.position])
		if m.get_surface_count() == 0 or tris < 50:
			fails.append("modèle vide : " + n)
		if bb.size.length() > 6.0 or bb.size.length() < 0.2:
			fails.append("dimensions : " + n)
		if ms > 1500:
			fails.append("construction trop lente : " + n)
	var br := PropMeshes.get_mesh("brazier_iron").get_aabb()
	if br.end.y > 1.6 or br.end.y < 1.3:
		fails.append("hauteur du brasero (la flamme est posée à 1,2 m)")
	var ch := PropMeshes.get_mesh("chandelier").get_aabb()
	if ch.end.y > 1.01 or ch.position.y < -0.4:
		fails.append("le lustre doit monter jusqu'à y = 1 (plafond) : %s" % ch)
	if PropNoble.chandelier_flames().size() != PropNoble.CHAND_N:
		fails.append("foyers du lustre")
	print("PROPS_NOBLE ", "OK" if fails.is_empty() else "ECHEC " + str(fails))
	get_tree().quit(0 if fails.is_empty() else 1)
