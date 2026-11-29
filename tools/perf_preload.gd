extends Node
## Mesure le coût de chaque cache « paresseux » (accessoires, matériaux PBR, portes, toiles) : ce qui n'est pas préchargé au démarrage est payé en pleine partie.
## xvfb-run -a godot --path . --rendering-method gl_compatibility res://tools/perf_preload.tscn
func _ready() -> void:
	await get_tree().create_timer(1.0).timeout
	var tot := 0
	var rows: Array = []
	for m in PropMeshes.MODELS:
		var t0 := Time.get_ticks_usec()
		PropMeshes.get_mesh(m)
		rows.append([m, (Time.get_ticks_usec() - t0) / 1000])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	var sum := 0
	for r in rows:
		sum += int(r[1])
	print("PropMeshes : %d modèles, total %d ms ; plus lents : %s" % [rows.size(), sum, str(rows.slice(0, 8))])
	tot += sum
	for th in ["stone", "dirt", "damp", "ruins", "ice", "lava", "temple", "gothic", "lava_kit"]:
		var t1 := Time.get_ticks_usec()
		PortalKit.all_meshes(th)
		var d := int((Time.get_ticks_usec() - t1) / 1000)
		tot += d
		print("PortalKit %s : %d ms" % [th, d])
	print("TOTAL mesures : %d ms" % tot)
	get_tree().quit()
