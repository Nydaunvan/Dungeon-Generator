extends SceneTree
## Étal du marchand du niveau 2 du Donjon d'Origine : vue de face (3 puis 1 case) et état des noeuds. Usage :
## xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/render_merchant.gd -- out=/tmp/m
var LB = null
func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2: args[kv[0]] = kv[1]
	root.size = Vector2i(1280, 800)
	await process_frame
	LB = load("res://scripts/dungeon/level_builder.gd")
	var dd: Node = root.get_node("Data")
	dd.play_origin = "original"
	dd.play_config = dd.original_config.duplicate(true)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(2.5).timeout
	main.load_level(1)
	await create_timer(2.5).timeout
	var tm: Dictionary = main.level.travelingMerchant
	var cell := Vector2i(int(tm.x), int(tm.y))
	var nd: Vector2i = LB.merchant_niche_dir(main.grid, cell.x, cell.y)
	print("niche dir=", nd, " spec=", LB.merchant_niche_spec(main.grid, cell.x, cell.y))
	var mn = main.level_node.entities.merchant_node
	print("merchant_node=", mn, " pos=", (mn.position if mn else null), " vis=", (mn.visible if mn else null))
	if mn:
		for n in mn.find_children("Marchand", "", true, false):
			print("Marchand node ", n, " children=", n.get_child_count())
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				print("  mesh ", mi.name, " vis=", mi.is_visible_in_tree(), " aabb=", mi.get_aabb())
	for n in mn.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var sz := mi.get_aabb().size * mi.global_transform.basis.get_scale()
		var arr := [sz.x, sz.y, sz.z]
		arr.sort()
		if arr[0] < 0.12 and arr[1] > 0.6 and arr[2] > 1.2:
			var tex := ""
			var mat := mi.get_active_material(0)
			if mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture:
				tex = (mat as StandardMaterial3D).albedo_texture.resource_path
			print("PANEL ", mi.name, " ", mi.mesh.get_class(), " size=", sz, " gpos=", mi.global_position, " tex=", tex)
	for dist in [3, 1]:
		var v := -nd
		main.rig.place(main.grid, cell.x + v.x * dist, cell.y + v.y * dist, DungeonGrid.DIRS.find(nd))
		await create_timer(1.8).timeout
		root.get_viewport().get_texture().get_image().save_png("%s_d%d.png" % [str(args.get("out", "/tmp/m")), dist])
	pass
	await create_timer(1.0).timeout
	root.get_viewport().get_texture().get_image().save_png("%s_sans.png" % str(args.get("out", "/tmp/m")))
	quit()
