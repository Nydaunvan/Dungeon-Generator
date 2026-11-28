class_name MechNodes
extends RefCounted
## Nœuds 3D des mécanismes de donjon (voir `Mechanisms`, `MechPlay`, `PropMech`) et leurs animations : brasero qui s'allume, cloche qui se balance, dalle qui
## s'enfonce, statue qui pivote, livre qui luit, balance qui s'équilibre, cage qui s'ouvre, mur qui s'écroule, fosse qui reçoit son pont.
## Les objets posés contre un mur prennent le mur de l'objet (`wall`) ou celui que choisit `LevelBuilder.dart_wall_dir` (comme les leviers) ; sans mur
## (plein air, croisement), ils se posent dans un coin de la case. Chaque nœud porte `mech_type` ; `apply` joue un changement d'état (`animate` faux : immédiat,
## au chargement du niveau).

const CELL := 4.0
const FACE_YAW := [PI, PI * 0.5, 0.0, -PI * 0.5]      # N, E, S, O : la statue regarde vers son +Z local

## Flamme animée : même goutte 3D que les torches et les braseros de salle, halo et lumière vacillante.
class MechFlame extends Node3D:
	var light: OmniLight3D
	var t := 0.0
	var power := 1.0
	var target := 1.0
	func _process(d: float) -> void:
		t += d
		power = move_toward(power, target, d * 2.5)
		var f := 1.0 + sin(t * 9.0) * 0.12 + sin(t * 15.0 + 1.3) * 0.07
		if light != null:
			light.light_energy = 1.4 * f * power
		scale = Vector3.ONE * maxf(0.001, power)
		if target <= 0.0 and power <= 0.001:
			visible = false

static func _mesh(name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = PropMeshes.get_mesh(name)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi

static func wall_dir(it: Dictionary, grid: DungeonGrid, level: Dictionary) -> Vector2i:
	var w := str(it.get("wall", ""))
	if w != "" and EntityLayer.WALL_SIDES.has(w):
		return EntityLayer.WALL_SIDES[w]["d"]
	if grid != null and not bool(level.get("outdoor", false)):
		return LevelBuilder.dart_wall_dir(grid, level, int(it.x), int(it.y), str(it.id))
	return Vector2i.ZERO

## Pose d'un objet posé au sol : contre le mur (centre à `off` m du mur, face à la pièce) ou, sans mur, dans un coin de la case.
static func _floor_pose(node: Node3D, it: Dictionary, wd: Vector2i, off: float) -> void:
	var cx := float(int(it.x)) * CELL
	var cz := float(int(it.y)) * CELL
	if wd != Vector2i.ZERO:
		node.position = Vector3(cx + float(wd.x) * (CELL * 0.5 - off), 0.0, cz + float(wd.y) * (CELL * 0.5 - off))
		node.rotation.y = atan2(float(-wd.x), float(-wd.y))
	else:
		var hs := absi(str(it.id).hash())
		var ox := 1.0 if (hs & 1) == 0 else -1.0
		var oz := 1.0 if (hs & 2) == 0 else -1.0
		node.position = Vector3(cx + ox, 0.0, cz + oz)
		node.rotation.y = atan2(-ox, -oz)

## Pose d'un objet fixé au mur (le dos du modèle est en Z = 0, sur la face du mur).
static func _wall_pose(node: Node3D, it: Dictionary, wd: Vector2i) -> void:
	node.position = Vector3((float(int(it.x)) + float(wd.x) * 0.5) * CELL, 0.0, (float(int(it.y)) + float(wd.y) * 0.5) * CELL)
	node.rotation.y = TrapDart.yaw_for(wd)

static func make(it: Dictionary, grid: DungeonGrid, level: Dictionary) -> Node3D:
	var t := str(it.get("type", ""))
	var root := Node3D.new()
	root.name = "Mech_" + str(it.id)
	root.set_meta("mech_type", t)
	var wd := wall_dir(it, grid, level)
	match t:
		"brazier":
			root.add_child(_mesh("brazier_iron"))
			var fl := _flame(0.9)
			fl.name = "Flame"
			fl.position = Vector3(0, 1.02, 0)
			fl.visible = false
			fl.target = 0.0
			root.add_child(fl)
			_floor_pose(root, it, wd, 0.9)
			root.set_meta("click_h", 1.0)
		"bell":
			root.add_child(_mesh("mech_bell_frame"))
			var body := Node3D.new()
			body.name = "Body"
			body.position = Vector3(0, 1.86, 0)
			body.add_child(_mesh("mech_bell_body%d" % clampi(int(it.get("pitch", 1)), 0, 2)))
			root.add_child(body)
			_floor_pose(root, it, wd, 0.8)
			root.set_meta("click_h", 1.2)
		"statue":
			var st := _mesh("mech_statue")
			st.name = "Statue"
			st.rotation.y = FACE_YAW[posmod(int(it.get("facing", 0)), 4)]
			root.add_child(st)
			_floor_pose(root, it, wd, 0.8)
			root.set_meta("click_h", 1.2)
		"plate":
			root.add_child(_mesh("mech_plate_frame"))
			var slab := _mesh("mech_plate_slab%d" % clampi(int(it.get("symbol", 0)), 0, Mechanisms.SYMBOLS - 1))
			slab.name = "Slab"
			root.add_child(slab)
			root.position = Vector3(float(int(it.x)) * CELL, 0.0, float(int(it.y)) * CELL)
		"inscription":
			var pl := _mesh("mech_plaque%d" % (absi(str(it.id).hash()) % 4))
			root.add_child(pl)
			if wd != Vector2i.ZERO:
				_wall_pose(root, it, wd)
			else:
				_floor_pose(root, it, wd, 0.6)
			root.set_meta("click_h", 1.5)
		"crack":
			if wd == Vector2i.ZERO:
				return null      # une fissure se loge dans un mur : sans mur voisin, l'objet reste une icône
			var cr := _mesh("mech_crack")
			cr.name = "Crack"
			root.add_child(cr)
			var op := _mesh("mech_crack_open")
			op.name = "Open"
			op.visible = false
			root.add_child(op)
			_wall_pose(root, it, wd)
			root.set_meta("click_h", 1.2)
		"tome":
			var shelf := _mesh("bookshelf%d" % (absi(str(it.id).hash()) % 3))
			root.add_child(shelf)
			var gl := _glow_quad(Color(1.0, 0.82, 0.4), 0.5)
			gl.name = "Glow"
			gl.position = Vector3(0.1 + 0.5 * float(absi(str(it.id).hash()) % 3 - 1), 1.42, 0.22)
			root.add_child(gl)
			_floor_pose(root, it, wd, 0.2)
			root.set_meta("click_h", 1.3)
		"offering":
			if str(it.get("style", "altar")) == "scale":
				root.add_child(_mesh("mech_scale_base"))
				var beam := _mesh("mech_scale_beam")
				beam.name = "Beam"
				beam.position = Vector3(0, 1.74, 0)
				beam.rotation.z = 0.2
				root.add_child(beam)
				for sd in [-1.0, 1.0]:
					var pan := _mesh("mech_scale_pan")
					pan.name = "PanL" if sd < 0.0 else "PanR"
					root.add_child(pan)
				_place_pans(root, 0.2)
				_floor_pose(root, it, wd, 0.7)
			else:
				var al := _mesh("altar")
				al.scale = Vector3.ONE * 0.62
				root.add_child(al)
				var ag := _glow_quad(Color(1.0, 0.85, 0.5), 1.6)
				ag.name = "Glow"
				ag.position = Vector3(0, 0.95, 0.0)
				ag.visible = false
				root.add_child(ag)
				_floor_pose(root, it, wd, 0.9)
			root.set_meta("click_h", 1.1)
		"prisoner":
			root.add_child(_mesh("mech_cage"))
			var pr := _mesh("mech_prisoner")
			pr.name = "Prisoner"
			pr.position = Vector3(0, 0.07, -0.05)
			root.add_child(pr)
			var door := Node3D.new()
			door.name = "Door"
			door.position = Vector3(-0.5, 0.0, 0.4)
			door.add_child(_mesh("mech_cage_door"))
			root.add_child(door)
			_floor_pose(root, it, wd, 0.7)
			root.set_meta("click_h", 1.0)
		"chasm":
			var pit := TrapPit.make(str(level.get("theme", "stone")))
			pit.name = "Pit"
			root.add_child(pit)
			var pk := _mesh("mech_planks")
			pk.name = "Planks"
			pk.visible = false
			root.add_child(pk)
			root.position = Vector3(float(int(it.x)) * CELL, 0.0, float(int(it.y)) * CELL)
		_:
			root.free()
			return null
	root.visible = not bool(it.get("startHidden", false))
	return root

static func _glow_quad(col: Color, size: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = ProceduralTextures.glow()
	m.albedo_color = Color(col.r, col.g, col.b, 0.8)
	m.render_priority = -1
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func _flame(size: float) -> MechFlame:
	var fl := MechFlame.new()
	var col := Color(1.0, 0.72, 0.32)
	var k := size * 1.4
	var m1 := MeshInstance3D.new()
	m1.mesh = TorchLayer._get_flame_mesh()
	m1.material_override = TorchLayer._get_flame_mat("mech", false, col)
	m1.scale = Vector3.ONE * k
	m1.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fl.add_child(m1)
	var m2 := MeshInstance3D.new()
	m2.mesh = TorchLayer._get_flame_mesh()
	m2.material_override = TorchLayer._get_flame_mat("mech", true, col)
	m2.scale = Vector3(0.52, 0.72, 0.52) * k
	m2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fl.add_child(m2)
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	var g := MeshInstance3D.new()
	g.mesh = q
	g.material_override = TorchLayer._get_glow_mat("mech", Color(1.0, 0.69, 0.38))
	g.scale = Vector3.ONE * size * 1.6
	g.position = Vector3(0, TorchLayer.FLAME_H * 0.44 * k, 0)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fl.add_child(g)
	var li := OmniLight3D.new()
	li.light_color = Color(1.0, 0.68, 0.34)
	li.omni_range = 7.0
	li.light_energy = 1.4
	li.shadow_enabled = false
	li.position = Vector3(0, 0.45, 0)
	fl.add_child(li)
	fl.light = li
	return fl

## Plateaux de la balance accrochés aux extrémités du fléau incliné de `ang` (rad) ; le fléau (pivot en y = 1,74) tourne autour de Z.
static func _place_pans(root: Node3D, ang: float) -> void:
	for sd in [-1.0, 1.0]:
		var pan := root.get_node_or_null("PanL" if sd < 0.0 else "PanR") as Node3D
		if pan != null:
			pan.position = Vector3(sd * 0.7 * cos(ang), 1.74 + sd * 0.7 * sin(ang) - 0.03, 0.0)

static func _balance_step(a: float, node: Node3D, beam: Node3D) -> void:
	beam.rotation.z = a
	_place_pans(node, a)

# ------------------------------------------------------------------ changements d'état

static func apply(node: Node3D, key: String, value: Variant, animate: bool = true) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.has_meta("wall_lever"):
		if key == "reset":
			WallLever.reset(node)
		return
	var animated := animate and node.is_inside_tree()
	match key:
		"lit":
			var fl := node.get_node_or_null("Flame") as MechFlame
			if fl != null:
				fl.visible = true
				fl.target = 1.0 if bool(value) else 0.0
				if not animated:
					fl.power = fl.target
					fl.visible = bool(value)
		"ring":
			var body := node.get_node_or_null("Body") as Node3D
			if body != null and animated:
				var tw := body.create_tween()
				for a in [0.35, -0.28, 0.18, -0.1, 0.0]:
					tw.tween_property(body, "rotation:z", a, 0.22).set_trans(Tween.TRANS_SINE)
		"pressed":
			var slab := node.get_node_or_null("Slab") as Node3D
			if slab != null:
				_move_y(slab, -0.03 if bool(value) else 0.0, animated)
		"reset":
			var sl := node.get_node_or_null("Slab") as Node3D
			if sl != null:
				_move_y(sl, 0.0, animated)
		"facing":
			var st := node.get_node_or_null("Statue") as Node3D
			if st != null:
				var yaw: float = FACE_YAW[posmod(int(value), 4)]
				if animated:
					var cur := st.rotation.y
					var delta := fposmod(yaw - cur + PI, TAU) - PI      # plus court chemin
					var tw2 := st.create_tween()
					tw2.tween_property(st, "rotation:y", cur + delta, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				else:
					st.rotation.y = yaw
		"read":
			var gl := node.get_node_or_null("Glow") as Node3D
			if gl != null:
				gl.visible = false
		"done":
			var g2 := node.get_node_or_null("Glow") as Node3D
			if g2 != null and str(node.get_meta("mech_type", "")) == "offering":
				g2.visible = true
			var beam := node.get_node_or_null("Beam") as Node3D
			if beam != null:
				if animated:
					var tw3 := beam.create_tween()
					tw3.tween_method(_balance_step.bind(node, beam), beam.rotation.z, 0.0, 1.0).set_trans(Tween.TRANS_SINE)
				else:
					beam.rotation.z = 0.0
					_place_pans(node, 0.0)
		"freed":
			var door := node.get_node_or_null("Door") as Node3D
			var pr := node.get_node_or_null("Prisoner") as Node3D
			if door != null:
				if animated:
					door.create_tween().tween_property(door, "rotation:y", -1.9, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				else:
					door.rotation.y = -1.9
			if pr != null:
				if animated:
					var tw4 := pr.create_tween()
					tw4.tween_interval(0.9)
					tw4.tween_property(pr, "scale", Vector3.ZERO, 0.6)
					tw4.tween_callback(func(): pr.visible = false)
				else:
					pr.visible = false
		"broken":
			var cr := node.get_node_or_null("Crack") as Node3D
			var op := node.get_node_or_null("Open") as Node3D
			if cr != null:
				cr.visible = false
			if op != null:
				op.visible = true
		"spanned":
			var pk := node.get_node_or_null("Planks") as Node3D
			if pk != null:
				pk.visible = true

static func _move_y(n: Node3D, y: float, animated: bool) -> void:
	if animated:
		n.create_tween().tween_property(n, "position:y", y, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		n.position.y = y
