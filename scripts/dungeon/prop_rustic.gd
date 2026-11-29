class_name PropRustic
extends RefCounted
## Accessoires rustiques refaits (Atlas Noir) : tonneau à douelles et cerclage riveté, caisse à planches clouées et ferrures d'angle, sac noué à rapiécer,
## jarre en terre cuite à anses, tabouret et banc. Même constructeur (`PropMeshes.B`) et mêmes noms de modèles / variantes que les anciens : placement, graines et
## sauvegardes ne changent pas. Origine au sol, mêmes encombrements qu'avant (tonneau ø 0,8 × 0,95 ; caisse 0,9 × 1 ; sac ≈ 0,7 de haut).

const MATTE := 0
const METAL := 1
const WOOD := Color("7a5430")
const OAK := Color("8a6238")
const DARK := Color("4a3219")
const IRON := Color("3a3a40")
const IRON_L := Color("5a5a62")
const ROPE := Color("a08a58")
const CLAY := Color("a8603a")

# ------------------------------------------------------------------ tonneau

static func _br(y: float) -> float:
	return 0.285 + 0.105 * pow(sin(PI * clampf(y / 0.95, 0.0, 1.0)), 0.8)

static func _pp(a: float, r: float, y: float) -> Vector3:
	return Vector3(sin(a) * r, y, cos(a) * r)

## Tonneau : 20 douelles bombées (deux facettes chacune, joints sombres), fond à planches et bonde, quatre cercles de fer rivetés ; v1 = ouvert sur du vin, v2 = robinet.
static func barrel(b: PropMeshes.B, v: int) -> void:
	var H := 0.95
	var ns := 20
	var rings := 12
	b.m = PropMeshes.S_WOOD
	# fond intérieur sombre : on le voit entre les douelles
	var inner: Array = []
	for i in rings + 1:
		var y := H * float(i) / float(rings)
		inner.append(Vector2(_br(y) - 0.012, y))
	b.lathe(inner, 20, Color("1a1008"))
	for i in ns:
		var a0 := TAU * float(i) / float(ns) + 0.014
		var a1 := TAU * float(i + 1) / float(ns) - 0.014
		var am := (a0 + a1) * 0.5
		var col := PropMeshes.B.jit(WOOD if v != 1 else OAK, 0.16, i + v * 5)
		var out := Vector3(sin(am), 0.0, cos(am))
		for j in rings:
			var y0 := H * float(j) / float(rings)
			var y1 := H * float(j + 1) / float(rings)
			var r0 := _br(y0)
			var r1 := _br(y1)
			var k := 1.0 + (PropMeshes.B.h(i, j, v + 21) - 0.5) * 0.08
			var c := PropMeshes.B.sh(col, k)
			var A := _pp(a0, r0, y0)
			var Bq := _pp(a0, r1, y1)
			var Cq := _pp(am, r1 + 0.009, y1)
			var D := _pp(am, r0 + 0.009, y0)
			var E := _pp(a1, r1, y1)
			var F := _pp(a1, r0, y0)
			b.tri_flat(A, Bq, Cq, out, c, c, c)
			b.tri_flat(A, Cq, D, out, c, c, c)
			var c2 := PropMeshes.B.sh(c, 0.93)
			b.tri_flat(D, Cq, E, out, c2, c2, c2)
			b.tri_flat(D, E, F, out, c2, c2, c2)
	# fond (couvercle) : disque en retrait, planches séparées par des joints, rebord (jable) en bois
	if v != 1:
		var top := 0.925
		b.lathe([Vector2(0.0, top), Vector2(0.272, top), Vector2(0.272, top - 0.02), Vector2(0.0, top - 0.02)], 20, PropMeshes.B.sh(WOOD, 1.05))
		for k in 5:
			var x := -0.2 + 0.1 * float(k)
			var hz := sqrt(maxf(0.0, 0.27 * 0.27 - x * x))
			b.box(Vector3(x, top + 0.002, 0.0), Vector3(0.004, 0.002, hz), PropMeshes.B.sh(DARK, 0.7))
		b.lathe([Vector2(0.255, top), Vector2(0.29, top + 0.012), Vector2(0.29, top + 0.035), Vector2(0.255, top + 0.02)], 20, DARK)
		b.lathe([Vector2(0.0, top), Vector2(0.05, top), Vector2(0.045, top + 0.012), Vector2(0.0, top + 0.012)], 8, Color("22150a"), Vector3(0.12, 0.0, 0.1))
	else:
		b.lathe([Vector2(0.0, 0.8), Vector2(0.262, 0.8), Vector2(0.262, 0.79), Vector2(0.0, 0.79)], 20, Color("4a0f18"))
		b.lathe([Vector2(0.255, 0.935), Vector2(0.29, 0.935), Vector2(0.29, 0.955), Vector2(0.255, 0.95)], 20, DARK)
	# cercles de fer : plus larges sur le ventre, rivetés
	b.m = METAL
	for y in [0.07, 0.27, 0.66, 0.87]:
		var r := _br(y)
		var hh := 0.065 if y > 0.2 and y < 0.75 else 0.05
		b.hoop(r - 0.004, y, hh, 0.02, IRON)
		b.hoop(r + 0.012, y, hh * 0.8, 0.004, IRON_L)
		for k in 8:
			var a := TAU * (float(k) + 0.5) / 8.0
			b.ellipsoid(_pp(a, r + 0.02, y), Vector3(0.013, 0.013, 0.013), IRON_L, 6, 3)
	if v == 2:
		var tp := Vector3(0.0, 0.2, _br(0.2) + 0.01)
		b.lathe([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.03, 0.12), Vector2(0.0, 0.12)], 8, Color("b08a30"), tp + Vector3(0.0, 0.0, 0.0), 0.0, 0.0, true, 1.0, 1.0)
		b.box(tp + Vector3(0.0, 0.0, 0.06), Vector3(0.012, 0.012, 0.06), Color("b08a30"))
		b.box(tp + Vector3(0.0, 0.14, 0.0), Vector3(0.045, 0.012, 0.012), Color("b08a30"))
	b.m = PropMeshes.S_WOOD

# ------------------------------------------------------------------ caisse

## Caisse : montants d'angle, trois planches par face (joints, clous), renfort en croix, couvercle à planches et tasseaux, équerres de fer ; v1 : couvercle entrouvert sur de la paille.
static func crate(b: PropMeshes.B, v: int) -> void:
	b.m = PropMeshes.S_WOOD
	b.box(Vector3(0, 0.5, 0), Vector3(0.43, 0.43, 0.43), Color("1a1008"))      # fond sombre derrière les joints
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.box(Vector3(sx * 0.435, 0.5, sz * 0.435), Vector3(0.055, 0.45, 0.055), PropMeshes.B.jit(OAK, 0.1, int(sx * 3 + sz) + v))
	var nails: Array = []
	for side in 4:
		var o := b.push(Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO))
		for k in 3:
			var y := 0.2 + 0.3 * float(k)
			var col := PropMeshes.B.jit(WOOD, 0.16, side * 7 + k + v * 3)
			b.box(Vector3(0, y, 0.45), Vector3(0.385, 0.135, 0.02), col)
			b.box(Vector3(0, y + 0.0, 0.468), Vector3(0.385, 0.004, 0.002), PropMeshes.B.sh(DARK, 0.6))      # fil du bois
			nails.append([side, y])
		if side % 2 == 0:
			var o2 := b.push(Transform3D(Basis(Vector3(0, 0, 1), 0.78), Vector3(0, 0.5, 0.472)))
			b.box(Vector3.ZERO, Vector3(0.52, 0.045, 0.012), PropMeshes.B.sh(OAK, 0.82))
			b.xf = o2
		b.xf = o
	# couvercle : planches transversales, deux tasseaux dessous
	var ajar := v % 2 == 1
	if ajar:
		for k in 8:
			b.ellipsoid(Vector3(-0.25 + 0.07 * float(k), 0.93, -0.1 + 0.2 * PropMeshes.B.h(k, v, 4)), Vector3(0.06, 0.03, 0.035), PropMeshes.B.jit(Color("c2a95a"), 0.12, k), 6, 3)
	for k in 4:
		var x := -0.33 + 0.22 * float(k)
		var o3 := b.push(Transform3D.IDENTITY)
		var rot := Basis.IDENTITY
		var shift := Vector3.ZERO
		if ajar and k == 3:
			rot = Basis(Vector3(0, 0, 1), -0.34)
			shift = Vector3(0.12, 0.05, 0.0)
		b.rbox(Vector3(x, 0.975, 0.0) + shift, Vector3(0.1, 0.022, 0.46), PropMeshes.B.jit(WOOD, 0.14, 40 + k + v), rot)
	b.box(Vector3(0, 0.935, -0.28), Vector3(0.38, 0.018, 0.04), DARK)
	b.box(Vector3(0, 0.935, 0.28), Vector3(0.38, 0.018, 0.04), DARK)
	# équerres de fer et clous
	b.m = METAL
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for y in [0.1, 0.9]:
				b.box(Vector3(sx * 0.46, y, sz * 0.46), Vector3(0.058, 0.065, 0.058), IRON_L)
				b.ellipsoid(Vector3(sx * 0.5, y, sz * 0.4), Vector3(0.012, 0.012, 0.012), IRON_L, 5, 3)
				b.ellipsoid(Vector3(sx * 0.4, y, sz * 0.5), Vector3(0.012, 0.012, 0.012), IRON_L, 5, 3)
	for n in nails:
		var o4 := b.push(Transform3D(Basis(Vector3.UP, float(n[0]) * PI * 0.5), Vector3.ZERO))
		for x in [-0.34, 0.34]:
			b.ellipsoid(Vector3(x, float(n[1]), 0.472), Vector3(0.011, 0.011, 0.006), IRON_L, 5, 3)
		b.xf = o4
	b.m = PropMeshes.S_WOOD

# ------------------------------------------------------------------ sac

## Sac de toile : corps affaissé aux plis irréguliers, goulot noué d'une cordelette, pan froissé, couture et pièce ; v1 : ouvert sur du grain, v2 : couché.
static func sack(b: PropMeshes.B, v: int) -> void:
	b.m = PropMeshes.S_CLOTH
	var cloth := PropMeshes.B.jit(Color("a69064"), 0.1, v)
	var prof := [Vector2(0.0, 0.0), Vector2(0.18, 0.0), Vector2(0.29, 0.035), Vector2(0.345, 0.14), Vector2(0.335, 0.28), Vector2(0.285, 0.4), Vector2(0.2, 0.5), Vector2(0.12, 0.56), Vector2(0.1, 0.6)]
	if v == 1:
		prof = [Vector2(0.0, 0.0), Vector2(0.18, 0.0), Vector2(0.29, 0.035), Vector2(0.345, 0.14), Vector2(0.335, 0.3), Vector2(0.3, 0.42), Vector2(0.26, 0.47)]
	b.lathe(prof, 16, cloth, Vector3.ZERO, 0.03, 0.12, true, 1.12, 0.95)
	if v == 1:
		# bord roulé et grain (blé) à l'intérieur
		b.lathe([Vector2(0.27, 0.45), Vector2(0.3, 0.5), Vector2(0.28, 0.54), Vector2(0.24, 0.5)], 16, PropMeshes.B.sh(cloth, 0.92), Vector3.ZERO, 0.03, 0.12, true, 1.12, 0.95)
		b.ellipsoid(Vector3(0, 0.46, 0), Vector3(0.24, 0.07, 0.2), Color("c8a850"), 12, 4, 0.2, v, false)
		for k in 14:
			b.ellipsoid(Vector3(sin(float(k) * 2.4) * 0.15, 0.51, cos(float(k) * 2.4) * 0.12), Vector3(0.02, 0.012, 0.012), PropMeshes.B.jit(Color("d8b858"), 0.2, k), 5, 3)
	else:
		# pan froissé au-dessus du nœud
		b.lathe([Vector2(0.11, 0.62), Vector2(0.17, 0.7), Vector2(0.2, 0.78), Vector2(0.12, 0.8), Vector2(0.08, 0.72), Vector2(0.0, 0.7)], 10, PropMeshes.B.sh(cloth, 0.96), Vector3.ZERO, 0.04, 0.3, true, 1.2, 0.8)
		for k in 3:
			b.hoop(0.098 - float(k) * 0.002, 0.585 + 0.012 * float(k), 0.014, 0.012, PropMeshes.B.jit(ROPE, 0.1, k))
		b.lathe([Vector2(0.0, 0.0), Vector2(0.012, 0.0), Vector2(0.012, 0.1), Vector2(0.0, 0.1)], 5, ROPE, Vector3(0.1, 0.5, 0.06), 0.0, 0.0, true)
	# couture verticale et pièce rapiécée
	for k in 9:
		var y := 0.07 + 0.045 * float(k)
		var rr := 0.34 - 0.0 * y
		b.box(Vector3(0.0, y, 0.0 + (0.262 + 0.07 * sin(PI * clampf(y / 0.6, 0.0, 1.0)))), Vector3(0.006, 0.014, 0.003), PropMeshes.B.sh(cloth, 0.55))
	b.box(Vector3(0.12, 0.25, 0.27), Vector3(0.07, 0.065, 0.006), PropMeshes.B.sh(Color("7a6a48"), 1.0))

# ------------------------------------------------------------------ jarre

## Jarre en terre cuite (vase1) : panse ronde, col étroit à lèvre épaisse, deux anses, bandes peintes et frise de points ; l'intérieur du col est sombre.
static func jar(b: PropMeshes.B) -> void:
	b.m = PropMeshes.S_CERAMIC
	var clay := CLAY
	b.lathe([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.125, 0.03), Vector2(0.17, 0.1), Vector2(0.26, 0.24), Vector2(0.3, 0.38), Vector2(0.285, 0.5), Vector2(0.22, 0.6), Vector2(0.14, 0.68),
		Vector2(0.105, 0.74), Vector2(0.105, 0.8), Vector2(0.13, 0.85), Vector2(0.15, 0.87), Vector2(0.15, 0.9), Vector2(0.12, 0.9), Vector2(0.1, 0.87)], 20, clay, Vector3.ZERO, 0.0, 0.0, true)
	b.lathe([Vector2(0.0, 0.84), Vector2(0.1, 0.87), Vector2(0.0, 0.87)], 14, Color("1c120c"))
	# bandes peintes
	var dark := Color("3a2216")
	for yy in [0.3, 0.34, 0.5]:
		var rad := 0.3 if yy < 0.4 else 0.28
		b.lathe([Vector2(rad - 0.004, yy), Vector2(rad + 0.004, yy), Vector2(rad + 0.004, yy + 0.022), Vector2(rad - 0.004, yy + 0.022)], 20, dark)
	for k in 14:
		var a := TAU * float(k) / 14.0
		b.ellipsoid(Vector3(sin(a) * 0.298, 0.42, cos(a) * 0.298), Vector3(0.014, 0.014, 0.014), Color("e8d8b0"), 5, 3)
	for sx in [-1.0, 1.0]:
		var pts := PropGothic.bezier(Vector3(sx * 0.11, 0.8, 0.0), Vector3(sx * 0.34, 0.9, 0.0), Vector3(sx * 0.4, 0.62, 0.0), Vector3(sx * 0.27, 0.56, 0.0), 10)
		PropGothic.tube(b, pts, 0.026, 0.022, PropMeshes.B.sh(clay, 0.95), 7)

# ------------------------------------------------------------------ mobilier

## Tabouret : assise ronde chanfreinée, trois pieds évasés et tourillons.
static func stool(b: PropMeshes.B) -> void:
	b.m = PropMeshes.S_WOOD
	b.lathe([Vector2(0.0, 0.43), Vector2(0.19, 0.43), Vector2(0.21, 0.45), Vector2(0.21, 0.47), Vector2(0.19, 0.49), Vector2(0.0, 0.49)], 16, PropMeshes.B.sh(WOOD, 1.08), Vector3.ZERO, 0.05, 0.0, true)
	for k in 3:
		var a := TAU * float(k) / 3.0 + 0.3
		b.frustum(Vector3(sin(a) * 0.15, 0.44, cos(a) * 0.15), Vector3(sin(a) * 0.25, 0.0, cos(a) * 0.25), 0.026, 0.02, 8, PropMeshes.B.jit(DARK, 0.1, k), false)
	for k in 3:
		var a0 := TAU * float(k) / 3.0 + 0.3
		var a1 := TAU * float(k + 1) / 3.0 + 0.3
		var p0 := Vector3(sin(a0) * 0.2, 0.18, cos(a0) * 0.2)
		var p1 := Vector3(sin(a1) * 0.2, 0.18, cos(a1) * 0.2)
		b.frustum(p0, p1, 0.012, 0.012, 5, DARK, false)

# ------------------------------------------------------------------ pierres et grotte

const STONE := Color("8a8782")
const STONE_D := Color("5f5d5a")
const LIME := Color("8d877a")
const GLOW := 2

## Bloc de roche facetté : dôme bruité aux facettes plates, strates de teinte alternée, lichen sur les faces tournées vers le haut, base écrasée à plat.
## `ctr` : centre (poser à y = 0,45 × rayon vertical pour que le bloc touche le sol).
static func boulder(b: PropMeshes.B, ctr: Vector3, rad: Vector3, seedv: int, col: Color, lichen := 0.22) -> void:
	var seg := 18        # maillage fin (HD) : grosse bosse (grille 6 × 3) + éclats fins par-dessus
	var rings := 9
	var pts: Array = []
	for r in rings + 1:
		var phi := lerpf(0.0, PI * 0.64, float(r) / float(rings))
		var row: Array = []
		for i in seg:
			var a := TAU * float(i) / float(seg)
			var k := 1.0 + ((PropMeshes.B.h(i / 3, r / 3, seedv) - 0.5) * 0.32 + (PropMeshes.B.h(i, r, seedv + 5) - 0.5) * 0.16) * (0.0 if r == 0 else 1.0)
			var u := Vector3(sin(phi) * sin(a), cos(phi), sin(phi) * cos(a))
			row.append(ctr + Vector3(u.x * rad.x, u.y * rad.y, u.z * rad.z) * k)
		pts.append(row)
	for r in rings:
		for i in seg:
			var A: Vector3 = pts[r][i]
			var Bq: Vector3 = pts[r + 1][i]
			var C: Vector3 = pts[r + 1][(i + 1) % seg]
			var D: Vector3 = pts[r][(i + 1) % seg]
			var mid := (A + Bq + C + D) * 0.25
			var hint := mid - ctr
			var band := 1.0 + (0.07 if int((mid.y - ctr.y) / maxf(rad.y, 0.01) * 5.0 + 10.0) % 2 == 0 else -0.06)
			var up := clampf(((A - Bq).cross(C - Bq).normalized() * (1.0 if (A - Bq).cross(C - Bq).dot(hint) > 0.0 else -1.0)).y, 0.0, 1.0)
			var c := PropMeshes.B.sh(PropMeshes.B.jit(col, 0.1, i * 3 + r + seedv), band)
			if up > 0.72:
				c = c.lerp(Color("6c7448"), lichen * (up - 0.72) / 0.28)
			elif up < 0.15:
				c = PropMeshes.B.sh(c, 0.82)
			b.tri_flat(A, Bq, C, hint, c, c, c)
			b.tri_flat(A, C, D, hint, c, c, c)

static func rock(b: PropMeshes.B, v: int) -> void:
	b.m = PropMeshes.S_ROCK
	var rx := 0.28 + 0.05 * float(v)
	var ry := 0.2 + 0.04 * float(v)
	boulder(b, Vector3(0, ry * 0.45, 0), Vector3(rx, ry, 0.24), 20 + v, PropMeshes.B.jit(STONE, 0.1, v))
	boulder(b, Vector3(rx * 0.9, 0.05, 0.12), Vector3(0.1, 0.07, 0.09), 31 + v, PropMeshes.B.sh(STONE_D, 1.05), 0.1)
	boulder(b, Vector3(-rx * 0.7, 0.04, -0.2), Vector3(0.07, 0.05, 0.06), 41 + v, PropMeshes.B.sh(STONE, 0.9), 0.1)

## Gravats : blocs et débris de brique à joints de mortier, éclats et poussière.
static func rubble(b: PropMeshes.B, v: int) -> void:
	b.m = PropMeshes.S_ROCK
	b.lathe([Vector2(0.0, 0.0), Vector2(0.62, 0.0), Vector2(0.62, 0.012), Vector2(0.0, 0.03)], 14, Color("3d3a36"), Vector3(0.05, 0.0, 0.0), 0.0, 0.25)
	for i in 7:
		var a := PropMeshes.B.h(i, v, 31) * TAU
		var r := 0.12 + PropMeshes.B.h(i, v, 32) * 0.4
		var s := 0.1 + PropMeshes.B.h(i, v, 33) * 0.2
		if i == 0:
			r = 0.0
			s = 0.3
		boulder(b, Vector3(sin(a) * r, s * 0.5, cos(a) * r), Vector3(s * 1.1, s * 0.75, s), v * 10 + i, STONE if i % 2 == 0 else STONE_D, 0.12)
	for i in 5:
		var a := PropMeshes.B.h(i, v, 41) * TAU
		var r := 0.3 + PropMeshes.B.h(i, v, 42) * 0.35
		boulder(b, Vector3(sin(a) * r, 0.02, cos(a) * r), Vector3(0.05, 0.035, 0.045), i + 70, PropMeshes.B.sh(STONE_D, 0.9), 0.0)
	# briques cassées : parpaing de terre cuite et mortier clair en bout
	for i in 3:
		var a := PropMeshes.B.h(i, v, 51) * TAU
		var r := 0.2 + PropMeshes.B.h(i, v, 52) * 0.35
		var yaw := PropMeshes.B.h(i, v, 53) * TAU
		var tilt := (PropMeshes.B.h(i, v, 54) - 0.5) * 0.5
		var bs := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
		var c := Vector3(sin(a) * r, 0.05, cos(a) * r)
		b.rbox(c, Vector3(0.12, 0.045, 0.06), PropMeshes.B.jit(Color("8a4a30"), 0.12, i), bs)
		b.rbox(c + bs * Vector3(0.121, 0.0, 0.0), Vector3(0.004, 0.047, 0.062), Color("b8ae98"), bs)

## Stalagmite / stalactite : colonne de calcaire aux coulées en bandes, base évasée en cuvette, deux petites pointes voisines.
static func stalagmite(b: PropMeshes.B, v: int, hang: bool) -> void:
	var ht := 0.85 + 0.35 * float(v)
	var o := b.xf
	if hang:
		b.xf = b.xf * Transform3D(Basis.from_scale(Vector3(1, -1, 1)), Vector3(0, ht, 0))
	b.m = PropMeshes.S_ROCK
	var prof: Array = [Vector2(0.0, 0.0), Vector2(0.3, 0.0), Vector2(0.28, 0.05)]
	var n := 12
	for i in n + 1:
		var t := float(i) / float(n)
		var r := 0.2 * pow(1.0 - t, 0.75) * (1.0 + 0.1 * sin(t * 21.0 + float(v) * 2.0)) + 0.012
		prof.append(Vector2(r, 0.05 + t * (ht - 0.05)))
	prof.append(Vector2(0.0, ht))
	b.lathe(prof, 12, PropMeshes.B.jit(LIME, 0.08, v), Vector3.ZERO, 0.07, 0.22, true)
	b.lathe([Vector2(0.0, 0.0), Vector2(0.42, 0.0), Vector2(0.36, 0.035), Vector2(0.26, 0.06), Vector2(0.0, 0.06)], 12, PropMeshes.B.sh(LIME, 0.78), Vector3.ZERO, 0.0, 0.3, true)
	for k in 2:
		var a := 1.6 + float(k) * 3.0 + float(v)
		var hh := ht * (0.28 + 0.12 * float(k))
		b.lathe([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.05, hh * 0.5), Vector2(0.02, hh * 0.85), Vector2(0.0, hh)], 8, PropMeshes.B.sh(LIME, 0.95), Vector3(sin(a) * 0.27, 0.02, cos(a) * 0.27), 0.05, 0.2, true)
	b.xf = o

## Champignons luisants : pieds renflés, chapeaux bombés aux lamelles claires dessous et taches, lueur verte.
static func mushrooms(b: PropMeshes.B, v: int) -> void:
	for k in 5:
		var a := PropMeshes.B.h(k, v, 61) * TAU
		var r := 0.04 + PropMeshes.B.h(k, v, 62) * 0.2
		var x := sin(a) * r
		var z := cos(a) * r
		var s := 0.55 + PropMeshes.B.h(k, v, 63) * 0.8
		var lean := (PropMeshes.B.h(k, v, 64) - 0.5) * 0.04 * s
		var h := 0.13 * s
		b.m = MATTE
		b.lathe([Vector2(0.0, 0.0), Vector2(0.03 * s, 0.0), Vector2(0.022 * s, h * 0.4), Vector2(0.017 * s, h * 0.8), Vector2(0.02 * s, h)], 8, PropMeshes.B.jit(Color("d9d2b8"), 0.06, k), Vector3(x, 0, z), 0.0, 0.0, true)
		var cap_c := Vector3(x + lean, h + 0.004, z)
		b.ellipsoid(cap_c + Vector3(0, -0.006 * s, 0), Vector3(0.082 * s, 0.014 * s, 0.082 * s), Color("2a5a48"), 10, 2)      # dessous sombre
		b.ellipsoid(cap_c + Vector3(0, 0.002 * s, 0), Vector3(0.06 * s, 0.01 * s, 0.06 * s), Color("9fe8c4"), 10, 2)      # lamelles
		b.m = GLOW
		var tint := Color("5affb0").lerp(Color("4ad8e8"), PropMeshes.B.h(k, v, 65))
		b.ellipsoid(cap_c + Vector3(0, 0.012 * s, 0), Vector3(0.082 * s, 0.05 * s, 0.082 * s), tint, 12, 5, 0.04, k + v)
		for sp in 3:
			var sa := PropMeshes.B.h(sp, k, 66 + v) * TAU
			var sr := 0.03 * s * PropMeshes.B.h(sp, k, 67)
			b.ellipsoid(cap_c + Vector3(sin(sa) * sr, 0.058 * s, cos(sa) * sr), Vector3(0.011 * s, 0.006 * s, 0.011 * s), Color("e8fff4"), 5, 3)
		b.m = MATTE

## Bougie : dans une soucoupe de laiton à bord relevé, cire coulée en filets et en flaque, mèche noircie (la flamme est posée par RoomProps).
static func candle(b: PropMeshes.B, v: int) -> void:
	var BR := Color("b88c34")
	var BRD := Color("8f6a22")
	var WX := Color("eee3c4")
	b.m = PropMeshes.S_BRASS
	# socle large à tore et godron, tige tournée à perles, coupelle à rebord relevé, anneau de prise
	b.lathe([Vector2(0.0, 0.0), Vector2(0.092, 0.0), Vector2(0.118, 0.01), Vector2(0.126, 0.02), Vector2(0.122, 0.03), Vector2(0.1, 0.034), Vector2(0.075, 0.03), Vector2(0.05, 0.036),
		Vector2(0.03, 0.05), Vector2(0.026, 0.07), Vector2(0.034, 0.078), Vector2(0.026, 0.088), Vector2(0.0, 0.09)], 32, BR, Vector3.ZERO, 0.0, 0.0, true)
	b.hoop(0.118, 0.014, 0.006, 0.006, BRD, 32)
	b.hoop(0.098, 0.032, 0.004, 0.004, BRD, 32)
	var ring := PropGothic.bezier(Vector3(0.115, 0.026, 0.0), Vector3(0.2, 0.08, 0.0), Vector3(0.21, -0.05, 0.0), Vector3(0.11, 0.012, 0.0), 14)
	PropGothic.tube(b, ring, 0.011, 0.011, BR, 8)
	b.lathe([Vector2(0.0, 0.0), Vector2(0.056, 0.0), Vector2(0.062, 0.006), Vector2(0.05, 0.014), Vector2(0.0, 0.012)], 24, BR, Vector3(0, 0.066, 0), 0.0, 0.0, true)       # bobèche
	b.m = PropMeshes.S_WAX
	b.lathe([Vector2(0.0, 0.0), Vector2(0.066, 0.0), Vector2(0.074, 0.006), Vector2(0.06, 0.014), Vector2(0.0, 0.014)], 24, PropMeshes.B.sh(WX, 0.95), Vector3(0, 0.074, 0), 0.0, 0.2, true)      # flaque figée
	# fût de cire : léger fuseau, sommet fondu en cratère, bord irrégulier
	b.lathe([Vector2(0.0, 0.0), Vector2(0.042, 0.0), Vector2(0.0425, 0.18), Vector2(0.039, 0.3), Vector2(0.04, 0.346), Vector2(0.036, 0.362), Vector2(0.026, 0.352), Vector2(0.018, 0.34), Vector2(0.0, 0.338)],
		28, WX, Vector3(0, 0.086, 0), 0.0, 0.09, true)
	for k in 5:        # coulures : fuseau aminci et goutte arrondie, orientées au hasard de la variante
		var a := TAU * float(k) / 5.0 + 0.4 + PropMeshes.B.h(k, v, 70) * 0.8
		var hh := 0.07 + 0.11 * PropMeshes.B.h(k, v, 71)
		var rr := 0.0425 + 0.0015
		b.ellipsoid(Vector3(sin(a) * rr, 0.43 - hh * 0.5, cos(a) * rr), Vector3(0.0085, hh * 0.5, 0.0085), PropMeshes.B.sh(WX, 1.0), 8, 5)
		b.ellipsoid(Vector3(sin(a) * rr, 0.43 - hh, cos(a) * rr), Vector3(0.0125, 0.013, 0.0125), WX, 8, 4)
	# mèche : fil noirci recourbé
	b.m = PropMeshes.MATTE
	var wick := PropGothic.bezier(Vector3(0, 0.42, 0), Vector3(0, 0.45, 0), Vector3(0.004, 0.46, 0.002), Vector3(0.008, 0.452, 0.003), 6)
	PropGothic.tube(b, wick, 0.0032, 0.002, Color("1a1410"), 5)


static func _sb(b: PropMeshes.B, ctr: Vector3, hs: Vector3, col: Color, seedv := 0, bev := 0.02) -> void:
	PropGothic.bbox(b, ctr, hs, minf(bev, minf(hs.x, minf(hs.y, hs.z)) * 0.45), col, seedv, 0.004)

const EMBER := Color("ff6a1a")
const CLOTH_R := Color("8a2a2a")

## Cheminée : âtre, piédroits d'assises irrégulières, linteau à corbeaux, manteau saillant, hotte, fond noirci de briques, bûches, chenets et lit de braises.
static func fireplace(b: PropMeshes.B) -> void:
	b.m = MATTE
	var sd := 0.3
	_sb(b, Vector3(0, 0.07, 0.0), Vector3(1.04, 0.07, 0.32), STONE_D, 1, 0.025)
	for sx in [-1.0, 1.0]:
		for k in 5:
			var off := (PropMeshes.B.h(k, int(sx), 3) - 0.5) * 0.03
			var w := 0.22 + (0.03 if k % 2 == 0 else 0.0)
			_sb(b, Vector3(sx * (0.78 + off), 0.35 + float(k) * 0.28, 0.0), Vector3(w, 0.135, sd - 0.005), PropMeshes.B.jit(STONE if k % 2 == 0 else STONE_D, 0.12, k + int(sx * 3)), k * 3 + int(sx) + 5, 0.015)
	_sb(b, Vector3(0, 1.45, 0.0), Vector3(1.0, 0.16, sd), STONE, 11, 0.02)
	for k in 5:
		_sb(b, Vector3(-0.8 + 0.4 * float(k), 1.45, sd + 0.012), Vector3(0.185, 0.125, 0.014), PropMeshes.B.jit(STONE, 0.1, k + 9), 20 + k, 0.01)
	for sx in [-1.0, 1.0]:
		_sb(b, Vector3(sx * 1.0, 1.62, 0.04), Vector3(0.12, 0.1, 0.24), PropMeshes.B.sh(STONE, 0.92), 30 + int(sx), 0.02)
		_sb(b, Vector3(sx * 1.0, 1.5, 0.12), Vector3(0.09, 0.07, 0.16), PropMeshes.B.sh(STONE, 0.85), 33 + int(sx), 0.02)
	_sb(b, Vector3(0, 1.8, 0.04), Vector3(1.14, 0.07, 0.38), PropMeshes.B.sh(STONE, 1.05), 40, 0.025)
	_sb(b, Vector3(0, 2.2, -0.02), Vector3(0.8, 0.33, 0.24), STONE_D, 41, 0.02)
	_sb(b, Vector3(0, 2.18, 0.0), Vector3(0.62, 0.4, 0.2), PropMeshes.B.sh(STONE_D, 0.9), 42, 0.02)
	b.box(Vector3(0, 0.95, -0.22), Vector3(0.56, 0.88, 0.04), Color("0e0b09"))
	for r in 6:
		for k in 3:
			b.box(Vector3(-0.38 + 0.38 * float(k) + (0.19 if r % 2 == 1 else 0.0) - 0.19, 0.18 + 0.17 * float(r), -0.183), Vector3(0.17, 0.07, 0.01), PropMeshes.B.sh(Color("2a1d16"), 0.8 + 0.4 * PropMeshes.B.h(k, r, 61)))
	_sb(b, Vector3(0, 0.06, 0.55), Vector3(0.9, 0.05, 0.3), STONE, 50, 0.02)
	b.lathe([Vector2(0.0, 0.14), Vector2(0.4, 0.13), Vector2(0.4, 0.17), Vector2(0.0, 0.2)], 12, Color("2a2420"), Vector3(0, 0.0, 0.0), 0.0, 0.3, true)
	b.m = 2
	for k in 9:
		var a := PropMeshes.B.h(k, 0, 71) * TAU
		var r := PropMeshes.B.h(k, 0, 72) * 0.3
		b.ellipsoid(Vector3(sin(a) * r, 0.19, cos(a) * r * 0.5), Vector3(0.07, 0.025, 0.06), PropMeshes.B.jit(EMBER, 0.2, k), 6, 3, 0.2, k, true)
	b.m = MATTE
	for lg in [[0.0, 0.26, 0.05, 0.2, 0.07], [0.0, 0.24, 0.0, -0.5, 0.065], [0.02, 0.36, 0.02, 1.4, 0.06]]:
		var o := b.push(Transform3D(Basis(Vector3.UP, float(lg[3])) * Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(float(lg[0]), float(lg[1]), float(lg[2]))))
		b.lathe([Vector2(0.0, -0.4), Vector2(float(lg[4]), -0.4), Vector2(float(lg[4]), 0.4), Vector2(0.0, 0.4)], 8, Color("3b2412"), Vector3.ZERO, 0.1, 0.12, true)
		b.m = 2
		b.lathe([Vector2(0.0, 0.4), Vector2(float(lg[4]) * 0.9, 0.4), Vector2(float(lg[4]) * 0.9, 0.41), Vector2(0.0, 0.41)], 8, EMBER)
		b.m = MATTE
		b.xf = o
	b.m = METAL
	for sx in [-0.45, 0.45]:
		b.box(Vector3(sx, 0.2, 0.18), Vector3(0.025, 0.12, 0.025), IRON)
		b.ellipsoid(Vector3(sx, 0.34, 0.18), Vector3(0.04, 0.04, 0.04), IRON_L, 7, 4)
		b.box(Vector3(sx, 0.03, 0.1), Vector3(0.025, 0.02, 0.1), IRON)
	b.box(Vector3(0, 0.3, 0.18), Vector3(0.46, 0.018, 0.018), IRON)
	b.m = MATTE

## Trône : estrade à deux degrés, siège de pierre à coussin rouge galonné, dossier haut en ogive à pointes de fer, accoudoirs à crânes, crânes en frise.
static func throne(b: PropMeshes.B) -> void:
	b.m = MATTE
	_sb(b, Vector3(0, 0.07, 0.0), Vector3(0.96, 0.07, 0.85), STONE_D, 1, 0.03)
	_sb(b, Vector3(0, 0.2, 0.05), Vector3(0.76, 0.07, 0.65), STONE, 2, 0.03)
	_sb(b, Vector3(0, 0.5, 0.05), Vector3(0.5, 0.23, 0.46), PropMeshes.B.sh(STONE, 0.95), 3, 0.03)
	b.lathe([Vector2(0.0, 0.0), Vector2(0.5, 0.0), Vector2(0.52, 0.04), Vector2(0.46, 0.09), Vector2(0.0, 0.1)], 14, CLOTH_R, Vector3(0, 0.74, 0.05), 0.0, 0.0, true, 1.0, 0.92)
	b.m = METAL
	b.hoop(0.5, 0.76, 0.02, 0.012, Color("e0b040"), 16)
	b.m = MATTE
	_sb(b, Vector3(0, 1.3, -0.38), Vector3(0.54, 0.98, 0.1), STONE, 4, 0.04)
	for sx in [-1.0, 1.0]:
		_sb(b, Vector3(sx * 0.58, 1.3, -0.38), Vector3(0.07, 0.9, 0.11), PropMeshes.B.sh(STONE, 0.88), 5 + int(sx), 0.03)
	b.lathe([Vector2(0.0, 0.0), Vector2(0.54, 0.0), Vector2(0.5, 0.2), Vector2(0.3, 0.38), Vector2(0.0, 0.46)], 16, STONE, Vector3(0, 2.28, -0.38), 0.0, 0.0, true, 1.0, 0.2)
	b.lathe([Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.06, 0.2), Vector2(0.0, 0.36)], 8, PropMeshes.B.sh(STONE, 0.9), Vector3(0, 2.7, -0.38), 0.0, 0.0, true, 1.0, 0.7)
	for sx in [-1.0, 1.0]:
		_sb(b, Vector3(sx * 0.62, 0.62, 0.05), Vector3(0.1, 0.07, 0.4), STONE, 10 + int(sx), 0.02)
		_sb(b, Vector3(sx * 0.62, 0.34, 0.0), Vector3(0.1, 0.19, 0.34), PropMeshes.B.sh(STONE, 0.8), 12 + int(sx), 0.02)
		skull(b, Vector3(sx * 0.62, 0.7, 0.4), sx * 0.2)
	b.m = METAL
	for k in 7:
		var x := -0.5 + float(k) * 0.167
		b.frustum(Vector3(x, 2.2, -0.38), Vector3(x, 2.5 - absf(x) * 0.28, -0.38), 0.025, 0.0, 6, IRON_L, true)
	b.m = MATTE
	skull(b, Vector3(0, 2.0, -0.28), 0.0)
	skull(b, Vector3(-0.35, 1.8, -0.28), 0.1)
	skull(b, Vector3(0.35, 1.8, -0.28), -0.1)

## Crâne : crâne bombé, pommettes, orbites profondes, ouverture nasale, rangée de dents et mâchoire.
static func skull(b: PropMeshes.B, p: Vector3, yaw: float) -> void:
	var m0 := b.m
	b.m = PropMeshes.S_BONE
	var bone := Color("e2dac2")
	var dark := Color("0e0a08")
	var o := b.push(Transform3D(Basis(Vector3.UP, yaw), p))
	b.ellipsoid(Vector3(0, 0.105, -0.005), Vector3(0.09, 0.093, 0.105), bone, 12, 8, 0.02, 3)
	b.ellipsoid(Vector3(0, 0.07, 0.055), Vector3(0.07, 0.05, 0.05), PropMeshes.B.sh(bone, 0.97), 10, 6)
	for sx in [-1.0, 1.0]:
		b.ellipsoid(Vector3(sx * 0.062, 0.075, 0.07), Vector3(0.022, 0.016, 0.026), PropMeshes.B.sh(bone, 1.04), 7, 4)
		b.ellipsoid(Vector3(sx * 0.036, 0.105, 0.082), Vector3(0.027, 0.03, 0.024), dark, 9, 6)
		b.ellipsoid(Vector3(sx * 0.036, 0.126, 0.086), Vector3(0.03, 0.008, 0.016), PropMeshes.B.sh(bone, 1.05), 7, 3)
	b.tri_flat(Vector3(-0.012, 0.065, 0.107), Vector3(0.012, 0.065, 0.107), Vector3(0.0, 0.092, 0.1), Vector3(0, 0, 1), dark, dark, dark)
	for k in 8:
		b.box(Vector3(-0.0385 + 0.011 * float(k), 0.044, 0.1), Vector3(0.0045, 0.0085, 0.004), PropMeshes.B.sh(bone, 1.08))
	b.ellipsoid(Vector3(0, 0.016, 0.06), Vector3(0.05, 0.018, 0.045), PropMeshes.B.sh(bone, 0.94), 10, 4)
	for k in 6:
		b.box(Vector3(-0.027 + 0.011 * float(k), 0.03, 0.095), Vector3(0.0045, 0.007, 0.004), PropMeshes.B.sh(bone, 1.02))
	b.xf = o
	b.m = m0

## Râtelier d'armes : montants et lisses chanfreinés, ferrures ; v0 : quatre lances à fer en feuille, douille et fanion ; v1 : épées sur chevilles.
static func weapon_rack(b: PropMeshes.B, v: int) -> void:
	b.m = PropMeshes.S_WOOD
	for sx in [-0.8, 0.8]:
		_sb(b, Vector3(sx, 0.95, -0.1), Vector3(0.055, 0.95, 0.045), DARK, 1 + int(sx * 3), 0.012)
		_sb(b, Vector3(sx, 1.95, -0.1), Vector3(0.08, 0.03, 0.06), WOOD, 3 + int(sx * 3), 0.01)
		_sb(b, Vector3(sx, 0.04, -0.1), Vector3(0.12, 0.04, 0.2), DARK, 5 + int(sx * 3), 0.01)
	if v == 0:
		for y in [0.55, 1.35]:
			_sb(b, Vector3(0, y, -0.04), Vector3(0.82, 0.04, 0.04), WOOD, int(y * 10), 0.01)
			b.m = METAL
			for sx in [-0.8, 0.8]:
				b.box(Vector3(sx, y, -0.075), Vector3(0.075, 0.03, 0.004), IRON)
			b.m = PropMeshes.S_WOOD
		for k in 4:
			_spear(b, 0.05, 1.85 + 0.12 * float(k % 2), -0.55 + 0.37 * float(k), 0.03 + 0.02 * float(k % 2), 0.02 * float(1 - (k % 2) * 2), k)
	else:
		_sb(b, Vector3(0, 1.0, -0.12), Vector3(0.78, 0.55, 0.02), PropMeshes.B.sh(DARK, 0.85), 9, 0.008)
		for k in 3:
			var y := 0.62 + 0.38 * float(k)
			for sx in [-0.62, 0.62]:
				_sb(b, Vector3(sx, y - 0.03, 0.0), Vector3(0.025, 0.025, 0.1), WOOD, k * 2 + int(sx * 3), 0.008)
			var o := b.push(Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(0.62 + 0.05 * float(k % 2), y, 0.05)))
			PropMeshes._sword(b, 0.7 - 0.05 * float(k))
			b.xf = o
	b.m = PropMeshes.S_WOOD

static func _spear(b: PropMeshes.B, y0: float, y1: float, x: float, z: float, lean: float, k: int) -> void:
	var o := b.push(Transform3D(Basis(Vector3(0, 0, 1), lean), Vector3(x, y0, z)))
	var ln := y1 - y0
	b.frustum(Vector3.ZERO, Vector3(0, ln, 0), 0.02, 0.017, 8, PropMeshes.B.jit(WOOD, 0.1, k * 7), false)
	b.m = METAL
	b.lathe([Vector2(0.024, ln - 0.05), Vector2(0.03, ln - 0.03), Vector2(0.03, ln + 0.05), Vector2(0.018, ln + 0.07)], 8, IRON_L, Vector3.ZERO, 0.0, 0.0, true)
	var c := Color("c4c8d0")
	var by := ln + 0.07
	var lf := [Vector3(0, by, 0.0), Vector3(0.05, by + 0.1, 0.0), Vector3(0, by + 0.3, 0.0), Vector3(-0.05, by + 0.1, 0.0)]
	for sz in [-1.0, 1.0]:
		var ridge := Vector3(0, by + 0.1, sz * 0.012)
		for i in 4:
			b.tri_flat(lf[i], lf[(i + 1) % 4], ridge, Vector3(0, 0, sz), PropMeshes.B.sh(c, 0.9 + 0.12 * float(i % 2)), c, c)
	b.m = MATTE
	b.lathe([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.04, -0.05), Vector2(0.06, -0.12), Vector2(0.0, -0.1)], 8, CLOTH_R, Vector3(0, ln - 0.06, 0.0), 0.05, 0.1, true)
	b.xf = o

## Mannequin d'entraînement : poteau sur pied en croix à jambes de force, torse de paille sanglé et cordé, cible peinte, tête de toile cousue sous un casque rouillé, bouclier et épée.
static func dummy(b: PropMeshes.B) -> void:
	b.m = PropMeshes.S_CLOTH
	_sb(b, Vector3(0, 0.05, 0), Vector3(0.45, 0.05, 0.08), DARK, 1, 0.012)
	_sb(b, Vector3(0, 0.05, 0), Vector3(0.08, 0.05, 0.45), DARK, 2, 0.012)
	for k in 4:
		var a := TAU * float(k) / 4.0 + PI * 0.25
		b.frustum(Vector3(sin(a) * 0.3, 0.1, cos(a) * 0.3), Vector3(sin(a) * 0.06, 0.55, cos(a) * 0.06), 0.025, 0.02, 6, WOOD, false)
	b.frustum(Vector3(0, 0.1, 0), Vector3(0, 1.75, 0), 0.06, 0.055, 10, WOOD, false)
	_sb(b, Vector3(0, 1.3, 0), Vector3(0.58, 0.05, 0.05), WOOD, 3, 0.012)
	b.lathe([Vector2(0.0, 0.7), Vector2(0.2, 0.72), Vector2(0.24, 1.0), Vector2(0.23, 1.3), Vector2(0.14, 1.42), Vector2(0.0, 1.43)], 14, Color("a8925a"), Vector3.ZERO, 0.06, 0.14, true, 1.0, 0.75)
	for yy in [0.8, 1.0, 1.2]:
		b.hoop(0.222 + 0.01 * sin(yy * 6.0), yy, 0.035, 0.018, ROPE, 14)
	for rr in 3:
		var rad := 0.13 - 0.04 * float(rr)
		var o5 := b.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.06, 0.178 + 0.004 * float(rr))))
		b.lathe([Vector2(0.0, 0.0), Vector2(rad, 0.0), Vector2(rad, 0.004), Vector2(0.0, 0.004)], 14, CLOTH_R if rr % 2 == 0 else Color("e8dcc0"))
		b.xf = o5
	for sx in [-1.0, 1.0]:
		for k in 5:
			var a := (PropMeshes.B.h(k, int(sx), 5) - 0.5) * 0.8
			b.frustum(Vector3(sx * 0.58, 1.3, 0.0), Vector3(sx * (0.66 + 0.04 * PropMeshes.B.h(k, 2, 5)), 1.3 + a * 0.15, a * 0.1), 0.012, 0.002, 4, Color("c4aa66"), false)
	b.ellipsoid(Vector3(0, 1.58, 0), Vector3(0.15, 0.17, 0.15), Color("b09a6c"), 12, 8, 0.05, 4)
	b.box(Vector3(0, 1.57, 0.147), Vector3(0.004, 0.06, 0.003), Color("3a2c18"))
	for sx in [-1.0, 1.0]:
		for ang in [0.78, -0.78]:
			var o2 := b.push(Transform3D(Basis(Vector3(0, 0, 1), ang), Vector3(sx * 0.05, 1.62, 0.145)))
			b.box(Vector3.ZERO, Vector3(0.025, 0.004, 0.003), Color("2a1c10"))
			b.xf = o2
	b.m = METAL
	b.lathe([Vector2(0.17, 1.52), Vector2(0.175, 1.62), Vector2(0.13, 1.74), Vector2(0.0, 1.82)], 12, Color("6a5a4a"), Vector3.ZERO, 0.0, 0.0, true)
	b.hoop(0.172, 1.53, 0.03, 0.012, IRON_L, 12)
	b.m = PropMeshes.S_CLOTH
	var o := b.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.5, 1.15, 0.1)))
	b.lathe([Vector2(0.0, 0.0), Vector2(0.28, 0.0), Vector2(0.28, 0.03), Vector2(0.0, 0.06)], 16, WOOD, Vector3.ZERO, 0.0, 0.0, false, 1.0, 1.0, CLOTH_R)
	b.xf = o
	PropMeshes._sword(b, 0.5)

## Colonne brisée : base et plinthe chanfreinées, fût cannelé, sommet éclaté en dalles, éclats au sol.
static func column_stump(b: PropMeshes.B) -> void:
	b.m = PropMeshes.S_ROCK
	_sb(b, Vector3(0, 0.08, 0), Vector3(0.4, 0.08, 0.4), STONE_D, 1, 0.03)
	b.lathe([Vector2(0.0, 0.16), Vector2(0.31, 0.16), Vector2(0.34, 0.2), Vector2(0.28, 0.25), Vector2(0.265, 0.3), Vector2(0.27, 1.2), Vector2(0.255, 1.3), Vector2(0.0, 1.3)], 20, STONE, Vector3.ZERO, 0.09, 0.0, true)
	for k in 5:
		var a := TAU * float(k) / 5.0 + 0.4
		var h := 0.16 + PropMeshes.B.h(k, 2, 9) * 0.2
		var o := b.push(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.25), Vector3(sin(a) * 0.17, 1.3 + h * 0.4, cos(a) * 0.17)))
		_sb(b, Vector3.ZERO, Vector3(0.1, h * 0.5, 0.07), PropMeshes.B.jit(STONE, 0.1, k), k + 3, 0.02)
		b.xf = o
	for k in 4:
		var a := TAU * float(k) / 4.0 + 1.0
		boulder(b, Vector3(sin(a) * 0.5, 0.06, cos(a) * 0.5), Vector3(0.12, 0.09, 0.1), k + 3, STONE_D, 0.1)

## Colonne couchée : fût cannelé en tambours disjoints, base chanfreinée, éclats.
static func column_fallen(b: PropMeshes.B) -> void:
	b.m = PropMeshes.S_ROCK
	var drums := [[0.0, 0.55], [0.58, 0.55], [1.2, 0.35]]
	for i in drums.size():
		var ln := float(drums[i][1])
		var o := b.push(Transform3D(Basis(Vector3(0, 0, 1), -PI * 0.5), Vector3(-0.9 + float(drums[i][0]) * 1.0, 0.29 - 0.01 * float(i), 0.04 * float(i))))
		b.lathe([Vector2(0.0, 0.0), Vector2(0.27, 0.0), Vector2(0.29, 0.04), Vector2(0.27, 0.07), Vector2(0.27, ln - 0.07), Vector2(0.29, ln - 0.04), Vector2(0.27, ln), Vector2(0.0, ln)], 20, PropMeshes.B.jit(STONE, 0.06, i), Vector3.ZERO, 0.09, 0.0, true)
		b.xf = o
	_sb(b, Vector3(1.1, 0.1, 0.2), Vector3(0.3, 0.1, 0.3), STONE_D, 7, 0.03)
	for k in 3:
		boulder(b, Vector3(0.95 + 0.12 * float(k), 0.08, -0.15 + 0.14 * float(k)), Vector3(0.12, 0.09, 0.1), k + 4, STONE_D, 0.1)
	boulder(b, Vector3(-1.05, 0.06, 0.25), Vector3(0.14, 0.08, 0.1), 5, STONE_D, 0.1)

## Applique murale : platine rivetée, bras en volute, coupelle de fer et bougie (la flamme est posée à (0, 0,3, 0,27)).
static func sconce(b: PropMeshes.B) -> void:
	b.m = METAL
	b.box(Vector3(0, 0, 0.012), Vector3(0.05, 0.14, 0.012), IRON)
	for sy in [-1.0, 1.0]:
		b.ellipsoid(Vector3(0.0, sy * 0.1, 0.028), Vector3(0.013, 0.013, 0.009), IRON_L, 6, 3)
	var arm := PropGothic.bezier(Vector3(0, 0.02, 0.03), Vector3(0, -0.12, 0.08), Vector3(0, 0.02, 0.2), Vector3(0, -0.02, 0.23), 10)
	PropGothic.tube(b, arm, 0.014, 0.011, IRON, 6)
	var brace := PropGothic.bezier(Vector3(0, -0.13, 0.03), Vector3(0, -0.14, 0.14), Vector3(0, -0.12, 0.2), Vector3(0, -0.05, 0.235), 8)
	PropGothic.tube(b, brace, 0.01, 0.009, IRON, 5)
	b.lathe([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.078, 0.05), Vector2(0.068, 0.062), Vector2(0.03, 0.04), Vector2(0.0, 0.035)], 12, IRON, Vector3(0, -0.02, 0.24), 0.0, 0.0, true)
	b.m = PropMeshes.S_WAX
	b.lathe([Vector2(0.034, 0.035), Vector2(0.034, 0.25), Vector2(0.029, 0.262), Vector2(0.02, 0.254), Vector2(0.0, 0.252)], 20, Color("e8dcc0"), Vector3(0, -0.02, 0.24), 0.0, 0.08, true)
