class_name PortalKit
extends RefCounted
## Portes et escaliers du niveau, en 3D et à la manière d'Atlas Noir, avec un style propre à chaque thème : encadrement maçonné (ressauts, claveaux, clef,
## impostes) ou charpente, herse à vrais barreaux, vide de l'escalier à la forme de la baie. Purement visuel : la grille, les déplacements, les portes
## (ouverture, verrou) et le rejeu ne changent pas. Tout est construit par le code (aucun fichier), une seule fois par thème, puis partagé.
##
## Repère d'un encadrement (comme les modules de KitDecor) : origine au sol au milieu de l'arête, +Y vers le haut, +Z vers la case d'où on regarde ;
## le panneau de remplissage va de x = ±2 à la baie, sur 4 u de haut. La herse (`gate_mesh`) est centrée sur le milieu de l'arête (y = 0 à mi-hauteur)
## et décalée de GATE_Z vers la case : elle coulisse entre les ressauts de l'encadrement, qui cachent ses bords.
##
## Styles : stone = arc en plein cintre ; dirt = charpente de bois dans la terre ; damp = arc surbaissé moussu ; ruins = arc brisé, gravats ; ice = ogive
## de pierre givrée (stalactites, cristaux) ; lava = arc surbaissé massif à filets de braise ; temple = portique à piliers, frise et corniche ; gothic = ogive.

const CELL := LevelBuilder.CELL
const GATE_Z := 0.05
const STYLES := {
	"stone": {"shape": "round", "hw": 1.5, "y0": 1.9, "steps": [[0.22, 0.38], [0.18, 0.28], [0.12, 0.17]], "keystone": true, "impost": true, "extra": ["studs"], "gate": "portcullis", "tint": 0.0},
	"dirt": {"shape": "timber", "hw": 1.45, "h": 3.2, "extra": ["beams"], "gate": "wood", "tint": 0.0},
	"damp": {"shape": "segment", "hw": 1.55, "y0": 2.3, "rise": 0.95, "steps": [[0.26, 0.36], [0.2, 0.24]], "keystone": true, "impost": true, "extra": ["moss"], "gate": "rusty", "tint": 0.0},
	"ruins": {"shape": "round", "hw": 1.5, "y0": 1.9, "steps": [[0.24, 0.36], [0.18, 0.24]], "keystone": true, "impost": true, "extra": ["rubble", "broken"], "gate": "rusty", "tint": 0.0},
	"ice": {"shape": "pointed", "hw": 1.5, "y0": 0.88, "steps": [[0.2, 0.34], [0.17, 0.24], [0.1, 0.15]], "keystone": true, "impost": true, "extra": ["icicles", "crystals"], "gate": "frost", "tint": 0.0},
	"lava": {"shape": "segment", "hw": 1.5, "y0": 2.4, "rise": 0.9, "steps": [[0.3, 0.42], [0.22, 0.3], [0.12, 0.18]], "keystone": true, "impost": true, "extra": ["embers"], "gate": "forge", "tint": 0.0},
	"temple": {"shape": "square", "hw": 1.45, "h": 3.3, "extra": ["frieze"], "gate": "bronze", "tint": 0.0},
	"lava_kit": {"shape": "pointed", "hw": 1.5, "y0": 0.88, "mat": "lava", "extra": [], "gate": "forge", "steps": [[0.2, 0.34]], "tint": 0.0},      # lava v2 : baie en ogive du kit d'architecture, herse de forge
	"gothic": {"shape": "pointed", "hw": 1.5, "y0": 0.88, "steps": [[0.2, 0.34], [0.17, 0.24], [0.09, 0.15]], "keystone": true, "impost": true, "extra": ["studs"], "gate": "portcullis", "tint": 0.0},
}
const PANEL_Z := 0.08
const SAMPLES := 14

## Nombre d'échantillons d'une courbe d'arc : plus fin en qualité haute (arches, ogives et linteaux plus ronds). `base` : valeur en qualité standard.
static func _samples(base: int = SAMPLES) -> int:
	return base * 2 if Settings.texture_hd() else base

## Interrupteur général (outils, essais) : false = portes et arches d'origine (sprites).
static var enabled := true
static var _meshes: Dictionary = {}
static var _mats: Dictionary = {}
static var _stones: Dictionary = {}

static func style(theme: String) -> Dictionary:
	return STYLES.get(theme, STYLES["stone"])

static func reset_cache() -> void:
	_meshes.clear()
	_mats.clear()
	_stones.clear()

# ------------------------------------------------------------------ géométrie

## Accumulateur : surface (nom) -> sommets, normales, couleurs. Les triangles sont orientés d'après un indice « côté visible ».
class G:
	var s := {}

	func _surf(k: String) -> Dictionary:
		if not s.has(k):
			s[k] = {"v": [], "n": [], "c": []}
		return s[k]

	func tri(k: String, a: Vector3, b: Vector3, c: Vector3, hint: Vector3, col := Color.WHITE) -> void:
		var g := (c - a).cross(b - a)
		if g.length_squared() < 1e-10:
			return
		if g.dot(hint) < 0.0:
			var t := b
			b = c
			c = t
			g = (c - a).cross(b - a)
		var n := g.normalized()
		var d := _surf(k)
		for p in [a, b, c]:
			(d.v as Array).append(p)
			(d.n as Array).append(n)
			(d.c as Array).append(col)

	func quad(k: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, hint: Vector3, col := Color.WHITE) -> void:
		tri(k, a, b, c, hint, col)
		tri(k, a, c, d, hint, col)

	## Boîte alignée sur les axes.
	func box(k: String, mn: Vector3, mx: Vector3, col := Color.WHITE) -> void:
		var p := [Vector3(mn.x, mn.y, mn.z), Vector3(mx.x, mn.y, mn.z), Vector3(mx.x, mx.y, mn.z), Vector3(mn.x, mx.y, mn.z),
			Vector3(mn.x, mn.y, mx.z), Vector3(mx.x, mn.y, mx.z), Vector3(mx.x, mx.y, mx.z), Vector3(mn.x, mx.y, mx.z)]
		quad(k, p[4], p[5], p[6], p[7], Vector3(0, 0, 1), col)
		quad(k, p[0], p[1], p[2], p[3], Vector3(0, 0, -1), col)
		quad(k, p[0], p[4], p[7], p[3], Vector3(-1, 0, 0), col)
		quad(k, p[1], p[5], p[6], p[2], Vector3(1, 0, 0), col)
		quad(k, p[3], p[2], p[6], p[7], Vector3(0, 1, 0), col)
		quad(k, p[0], p[1], p[5], p[4], Vector3(0, -1, 0), col)

	## Boîte tournée : demi-dimensions `hs`, centre `ctr`, orientation `bs`.
	func rbox(k: String, ctr: Vector3, hs: Vector3, bs: Basis, col := Color.WHITE) -> void:
		var p: Array = []
		for sz in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				for sx in [-1.0, 1.0]:
					p.append(ctr + bs * Vector3(sx * hs.x, sy * hs.y, sz * hs.z))
		# indices : x + 2 y + 4 z (0 = -1, 1 = +1)
		var f := [[4, 5, 7, 6, Vector3(0, 0, 1)], [0, 1, 3, 2, Vector3(0, 0, -1)], [0, 4, 6, 2, Vector3(-1, 0, 0)], [1, 5, 7, 3, Vector3(1, 0, 0)],
			[2, 3, 7, 6, Vector3(0, 1, 0)], [0, 1, 5, 4, Vector3(0, -1, 0)]]
		for q in f:
			quad(k, p[q[0]], p[q[1]], p[q[2]], p[q[3]], bs * (q[4] as Vector3), col)

	## Pyramide à base carrée (pointe de barreau, boss de fer) : base centrée en `b` de demi-côté `hw`, pointe en `tip`.
	func pyramid(k: String, b: Vector3, hw: float, tip: Vector3, col := Color.WHITE) -> void:
		var up := (tip - b).normalized()
		var ax := Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.UP
		var u := up.cross(ax).normalized() * hw
		var v := up.cross(u).normalized() * hw
		var q := [b + u + v, b - u + v, b - u - v, b + u - v]
		for i in 4:
			var a: Vector3 = q[i]
			var c: Vector3 = q[(i + 1) % 4]
			tri(k, a, c, tip, (a + c) * 0.5 - b, col)
		quad(k, q[0], q[1], q[2], q[3], -up, col)

	## Prisme à `sides` pans (barreau rond) de `b` à `t`, rayon `r` (rayon du haut `r2` si donné), bouts fermés.
	func cyl(k: String, b: Vector3, t: Vector3, r: float, sides := 8, col := Color.WHITE, r2 := -1.0) -> void:
		var up := (t - b).normalized()
		var ax := Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.UP
		var u := up.cross(ax).normalized()
		var v := up.cross(u).normalized()
		var rt := r if r2 < 0.0 else r2
		for i in sides:
			var a0 := TAU * float(i) / float(sides)
			var a1 := TAU * float(i + 1) / float(sides)
			var d0 := u * cos(a0) + v * sin(a0)
			var d1 := u * cos(a1) + v * sin(a1)
			var mid := (d0 + d1) * 0.5
			quad(k, b + d0 * r, b + d1 * r, t + d1 * rt, t + d0 * rt, mid, col)
			tri(k, b, b + d1 * r, b + d0 * r, -up, col)
			tri(k, t, t + d0 * rt, t + d1 * rt, up, col)

	## Barre plate d'un point à un autre dans le plan du vantail (x, y) : largeur `w` dans le plan, épaisseur `d` en profondeur, centrée en profondeur `z`.
	func bar2d(k: String, a: Vector2, b: Vector2, z: float, w: float, d: float, col := Color.WHITE, over := 0.0) -> void:
		var dir := b - a
		var len := dir.length()
		if len < 1e-4:
			return
		var ang := atan2(dir.y, dir.x)
		var mid := (a + b) * 0.5
		rbox(k, Vector3(mid.x, mid.y, z), Vector3(len * 0.5 + over, w * 0.5, d * 0.5), Basis(Vector3(0, 0, 1), ang), col)

	## Bloc d'arc (voussoir) : centre `c` (x, y), rayons r0 < r1, angles a0, a1 (rad), profondeur z0..z1.
	func wedge(k: String, c: Vector2, r0: float, r1: float, a0: float, a1: float, z0: float, z1: float, col := Color.WHITE) -> void:
		var am := (a0 + a1) * 0.5
		var rad := Vector3(cos(am), sin(am), 0)
		var tan_ := Vector3(-sin(am), cos(am), 0)
		var P := func(a: float, r: float, z: float) -> Vector3:
			return Vector3(c.x + r * cos(a), c.y + r * sin(a), z)
		quad(k, P.call(a0, r0, z1), P.call(a1, r0, z1), P.call(a1, r1, z1), P.call(a0, r1, z1), Vector3(0, 0, 1), col)
		quad(k, P.call(a0, r0, z0), P.call(a1, r0, z0), P.call(a1, r1, z0), P.call(a0, r1, z0), Vector3(0, 0, -1), col)
		quad(k, P.call(a0, r0, z0), P.call(a1, r0, z0), P.call(a1, r0, z1), P.call(a0, r0, z1), -rad, col)
		quad(k, P.call(a0, r1, z0), P.call(a1, r1, z0), P.call(a1, r1, z1), P.call(a0, r1, z1), rad, col)
		quad(k, P.call(a0, r0, z0), P.call(a0, r1, z0), P.call(a0, r1, z1), P.call(a0, r0, z1), tan_, col)
		quad(k, P.call(a1, r0, z0), P.call(a1, r1, z0), P.call(a1, r1, z1), P.call(a1, r0, z1), -tan_, col)

	## Ellipsoïde facetté (cristal, gravat, touffe de mousse).
	func blob(k: String, ctr: Vector3, rad: Vector3, col := Color.WHITE, seg := 6, rings := 3, seedv := 0) -> void:
		var pts: Array = []
		for r in rings + 1:
			var phi := PI * float(r) / float(rings)
			var row: Array = []
			for i in seg:
				var a := TAU * float(i) / float(seg)
				var j := 1.0 + (PortalKit.hash01(i, r, seedv) - 0.5) * 0.35 * (0.0 if r == 0 or r == rings else 1.0)
				row.append(ctr + Vector3(sin(phi) * cos(a) * rad.x, cos(phi) * rad.y, sin(phi) * sin(a) * rad.z) * j)
			pts.append(row)
		for r in rings:
			for i in seg:
				var a: Vector3 = pts[r][i]
				var b: Vector3 = pts[r + 1][i]
				var c: Vector3 = pts[r + 1][(i + 1) % seg]
				var d: Vector3 = pts[r][(i + 1) % seg]
				var mid := (a + b + c + d) * 0.25 - ctr
				tri(k, a, b, c, mid, col)
				tri(k, a, c, d, mid, col)

static func hash01(a: int, b: int, c: int) -> float:
	var v := absi((a * 73856093) ^ (b * 19349663) ^ (c * 83492791)) & 0x7fffffff
	return float(v % 10007) / 10007.0

## Symétrique en x d'un point.
static func _mx(p: Vector3, sx: float) -> Vector3:
	return Vector3(p.x * sx, p.y, p.z)

# ------------------------------------------------------------------ arcs

## Demi-arc gauche de l'intrados : {c, R, a0, a1} (angles décroissants de la naissance à l'axe x = 0) ; null pour les styles à linteau.
static func _arc(st: Dictionary) -> Variant:
	var hw: float = st.hw
	var y0: float = st.get("y0", 0.0)
	match str(st.shape):
		"round":
			return {"c": Vector2(0.0, y0), "R": hw, "a0": PI, "a1": PI * 0.5}
		"pointed":
			return {"c": Vector2(hw, y0), "R": 2.0 * hw, "a0": PI, "a1": PI * 2.0 / 3.0}
		"segment":
			var rise: float = st.rise
			var R := (hw * hw + rise * rise) / (2.0 * rise)
			var c := Vector2(0.0, y0 + rise - R)
			return {"c": c, "R": R, "a0": atan2(y0 - c.y, -hw), "a1": PI * 0.5}
	return null

static func _pt(arc: Dictionary, r: float, a: float) -> Vector2:
	var c: Vector2 = arc.c
	return Vector2(c.x + r * cos(a), c.y + r * sin(a))

## Contour gauche (de la base à l'axe) de la courbe de rayon `r` : points (x, y).
static func _left_curve(arc: Dictionary, r: float, n_base: int = SAMPLES) -> Array:
	var n := _samples(n_base)
	var out: Array = []
	var a0: float = arc.a0
	var a1: float = arc.a1
	for i in n + 1:
		out.append(_pt(arc, r, lerpf(a0, a1, float(i) / float(n))))
	return out

## Intrados complet de la baie (polygone y vers le haut, y = 0 au sol) : sert au vide de l'escalier et à la forme de la herse.
static func opening(theme: String) -> PackedVector2Array:
	var st := style(theme)
	var hw: float = st.hw
	var out := PackedVector2Array()
	var arc = _arc(st)
	if arc == null:
		var h: float = st.h
		return PackedVector2Array([Vector2(-hw, 0.0), Vector2(-hw, h), Vector2(hw, h), Vector2(hw, 0.0)])
	var R: float = arc.R
	var left := _left_curve(arc, R)
	var p0: Vector2 = left[0]
	out.append(Vector2(p0.x, 0.0))
	for p in left:
		out.append(p)
	for i in range(left.size() - 2, -1, -1):
		out.append(Vector2(-(left[i] as Vector2).x, (left[i] as Vector2).y))
	out.append(Vector2(-p0.x, 0.0))
	return out

## Hauteur de la baie à l'abscisse x (0 hors baie).
static func _top_at(poly: PackedVector2Array, x: float) -> float:
	var best := 0.0
	for i in poly.size() - 1:
		var a := poly[i]
		var b := poly[i + 1]
		if absf(a.x - b.x) < 1e-5:
			continue
		if x >= minf(a.x, b.x) and x <= maxf(a.x, b.x):
			best = maxf(best, lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)))
	return best

# ------------------------------------------------------------------ encadrement

static func _frame_geometry(theme: String, kind: String) -> G:
	var st := style(theme)
	var g := G.new()
	var arc = _arc(st)
	if arc == null:
		if str(st.shape) == "timber":
			_timber(g, st, kind)
		else:
			_portico(g, st, kind)
	else:
		_masonry(g, st, arc, kind)
	return g

## Panneau de remplissage (face avant en z = PANEL_Z) entre le carré [-2, 2] x [0, 4] et la courbe `curve` (moitié gauche, de la base à l'axe), répété à droite.
static func _infill(g: G, curve: Array, surf: String = "stone") -> void:
	var n := curve.size() - 1
	var ic := maxi(1, int(round(float(n) * 4.0 / 6.0)))
	var q: Array = []
	for i in n + 1:
		if i <= ic:
			q.append(Vector2(-2.0, 4.0 * float(i) / float(ic)))
		else:
			q.append(Vector2(-2.0 + 2.0 * float(i - ic) / float(n - ic), 4.0))
	for sx in [-1.0, 1.0]:
		for i in n:
			var a: Vector2 = curve[i]
			var b: Vector2 = curve[i + 1]
			var qa: Vector2 = q[i]
			var qb: Vector2 = q[i + 1]
			var v := [Vector3(a.x, a.y, PANEL_Z), Vector3(b.x, b.y, PANEL_Z), Vector3(qb.x, qb.y, PANEL_Z), Vector3(qa.x, qa.y, PANEL_Z)]
			g.quad(surf, _mx(v[0], sx), _mx(v[1], sx), _mx(v[2], sx), _mx(v[3], sx), Vector3(0, 0, 1))

## Encadrement maçonné : ressauts d'archivolte en claveaux, jambages en assises, imposte, clef, remplissage ; ornements du style.
static func _masonry(g: G, st: Dictionary, arc: Dictionary, kind: String) -> void:
	var steps: Array = st.steps
	var extra: Array = st.get("extra", [])
	var R0: float = arc.R
	var t_in := 0.0
	var total := 0.0
	for s in steps:
		total += float(s[0])
	if kind == "stair":      # l'escalier a un ressaut de plus, plus épais : encadrement plus imposant
		steps = steps.duplicate()
		steps.append([0.1, 0.12])
	var si := 0
	var t_acc := 0.0
	for s in steps:
		var th: float = s[0]
		var zf: float = float(s[1]) * 1.35      # saillie en profondeur (l'épaisseur radiale est bornée par la case : hw + ressauts <= 2)
		var r_in := R0 + t_acc
		var r_out := r_in + th
		var arc_len := absf(float(arc.a0) - float(arc.a1)) * (r_in + th * 0.5)
		var n := maxi(3, int(ceil(arc_len / 0.55)))
		for sx in [-1.0, 1.0]:
			for k in n:
				var u0 := float(k) / float(n)
				var u1 := float(k + 1) / float(n)
				var a0: float = lerpf(float(arc.a0), float(arc.a1), u0)
				var a1: float = lerpf(float(arc.a0), float(arc.a1), u1)
				var zk := zf - (0.035 if (k + si) % 2 == 1 else 0.0)
				if extra.has("broken") and sx > 0.0 and si == 0 and k >= n - 2:
					continue      # ruines : les deux derniers claveaux de l'intrados, à droite, sont tombés
				if extra.has("broken") and sx > 0.0 and si == 1 and k == n - 1:
					continue
				var c: Vector2 = arc.c
				var cc := Vector2(-c.x * sx, c.y)
				var aa0 := a0 if sx < 0.0 else PI - a0
				var aa1 := a1 if sx < 0.0 else PI - a1
				g.wedge("stone", cc, r_in, r_out, aa0, aa1, 0.0, zk)
				if extra.has("studs") and si == 0 and k % 2 == 0:
					var am := (aa0 + aa1) * 0.5
					var pc := cc + Vector2(cos(am), sin(am)) * (r_in + th * 0.5)
					g.blob("iron", Vector3(pc.x, pc.y, zk + 0.012), Vector3(0.035, 0.035, 0.02), Color.WHITE, 6, 3, k)
		# jambages : assises de pierre sous la naissance
		var x_in := _pt(arc, r_in, float(arc.a0)).x
		var x_out := _pt(arc, r_out, float(arc.a0)).x
		var y_top := _pt(arc, r_in + th * 0.5, float(arc.a0)).y
		var y := 0.0
		var ci := 0
		while y < y_top - 0.02:
			var h := minf(0.62 + 0.3 * hash01(ci, si, 11), y_top - y)
			if y_top - y - h < 0.25:
				h = y_top - y
			var wid := th + (0.05 if (ci + si) % 2 == 1 else 0.0)
			for sx in [-1.0, 1.0]:
				var lo := x_out - (wid - th)
				var hi := x_in
				var mn := Vector3(minf(lo * sx, hi * sx), y + 0.012, 0.0)
				var mx := Vector3(maxf(lo * sx, hi * sx), y + h - 0.012, zf - (0.03 if ci % 2 == 1 else 0.0))
				g.box("stone", mn, mx)
			y += h
			ci += 1
		t_acc += th
		si += 1
	total = t_acc
	# imposte : bloc saillant à la naissance de l'arc
	if bool(st.get("impost", false)):
		var xi := _pt(arc, R0, float(arc.a0)).x
		var yi := _pt(arc, R0 + 0.05, float(arc.a0)).y
		var zi: float = float((steps[0] as Array)[1]) * 1.35 + 0.05
		for sx in [-1.0, 1.0]:
			var xo := _pt(arc, R0 + total, float(arc.a0)).x - 0.07
			g.box("stone", Vector3(minf(xo * sx, xi * sx), yi - 0.1, 0.0), Vector3(maxf(xo * sx, xi * sx), yi + 0.08, zi))
	# clef
	if bool(st.get("keystone", false)):
		var ya := _pt(arc, R0, float(arc.a1)).y
		var zk: float = float((steps[0] as Array)[1]) * 1.35 + 0.07
		g.box("stone", Vector3(-0.17, ya - 0.02, 0.0), Vector3(0.17, ya + total + 0.1, zk))
		if extra.has("studs"):
			g.blob("iron", Vector3(0.0, ya + total * 0.5 + 0.04, zk + 0.01), Vector3(0.05, 0.05, 0.025), Color.WHITE, 6, 3, 3)
	# remplissage : jusqu'à la courbe extérieure
	var curve := _left_curve(arc, R0 + total)
	var base: Vector2 = curve[0]
	var full: Array = [Vector2(base.x, 0.0)]
	full.append_array(curve)
	_infill(g, full)
	_extras(g, st, arc, total)

## Ornements propres au style (mousse, gravats, glace, braise…).
static func _extras(g: G, st: Dictionary, arc: Dictionary, total: float) -> void:
	var extra: Array = st.get("extra", [])
	var R0: float = arc.R
	var zf: float = float((st.steps[0] as Array)[1])
	var ytop := _pt(arc, R0, float(arc.a1)).y
	var xin := absf(_pt(arc, R0, float(arc.a0)).x)
	var xout := absf(_pt(arc, R0 + total, float(arc.a0)).x)
	if extra.has("moss"):
		for i in 14:
			var sx := -1.0 if i % 2 == 0 else 1.0
			var x := lerpf(xin, xout, hash01(i, 2, 5))
			var y := 0.04 + hash01(i, 3, 5) * 0.5 if i < 8 else ytop + total * hash01(i, 4, 5) + 0.02
			var z := zf * 0.6 if i < 8 else 0.12
			var ax := x * sx if i < 8 else (hash01(i, 5, 5) - 0.5) * 1.6
			g.blob("moss", Vector3(ax, y, z), Vector3(0.12 + 0.1 * hash01(i, 6, 5), 0.07, 0.07), Color.WHITE, 7, 3, i)
	if extra.has("rubble"):
		for i in 9:
			var sx := -1.0 if i % 2 == 0 else 1.0
			var x := (xin + 0.1 + 0.55 * hash01(i, 7, 5)) * sx
			var z := 0.2 + 0.45 * hash01(i, 8, 5)
			var r := 0.07 + 0.1 * hash01(i, 9, 5)
			g.blob("stone", Vector3(x, r * 0.6, z), Vector3(r * 1.3, r * 0.8, r), Color.WHITE, 6, 3, i)
		g.blob("stone", Vector3(1.9, 0.1, 0.35), Vector3(0.28, 0.12, 0.2), Color.WHITE, 7, 3, 21)
	if extra.has("icicles"):
		var curve := _left_curve(arc, R0, 10)
		for sx in [-1.0, 1.0]:
			for i in range(1, curve.size()):
				if i % 2 == 0:
					continue
				var p: Vector2 = curve[i]
				var len_ := 0.18 + 0.32 * hash01(i, int(sx), 13)
				var top := Vector3(p.x * sx, p.y - 0.01, zf * 0.7)
				g.pyramid("ice", top, 0.035, top + Vector3(0, -len_, 0.0))
	if extra.has("crystals"):
		for sx in [-1.0, 1.0]:
			for i in 5:
				var x: float = (xout + 0.02 + 0.25 * hash01(i, 14, 5)) * sx
				var z := 0.1 + 0.35 * hash01(i, 15, 5)
				var h := 0.25 + 0.5 * hash01(i, 16, 5)
				var lean := (hash01(i, 17, 5) - 0.5) * 0.3
				g.pyramid("ice", Vector3(x, 0.0, z), 0.055, Vector3(x + lean * sx, h, z + lean))
	if extra.has("embers"):
		# filets de braise dans le fond du ressaut intérieur : une rainure lumineuse le long de l'intrados
		var curve := _left_curve(arc, R0 + 0.01, 10)
		for sx in [-1.0, 1.0]:
			for i in curve.size() - 1:
				var a: Vector2 = curve[i]
				var b: Vector2 = curve[i + 1]
				var m := Vector3((a.x + b.x) * 0.5 * sx, (a.y + b.y) * 0.5, 0.02)
				var dx: float = (b.x - a.x) * sx
				var dy := b.y - a.y
				var ang := atan2(dy, dx)
				g.rbox("ember", m, Vector3(sqrt(dx * dx + dy * dy) * 0.5, 0.012, 0.01), Basis(Vector3(0, 0, 1), ang))
			g.box("ember", Vector3(sx * (xin + 0.003) - 0.012, 0.0, 0.02), Vector3(sx * (xin + 0.003) + 0.012, _pt(arc, R0, float(arc.a0)).y, 0.04))

## Charpente (thème terre) : poteaux, linteau, jambes de force en croix de Saint-André, remplissage de roche.
static func _timber(g: G, st: Dictionary, kind: String) -> void:
	var hw: float = st.hw
	var h: float = st.h
	var post := 0.34
	var zf := 0.4
	var beam_h := 0.36
	for sx in [-1.0, 1.0]:
		var x0 := hw
		var x1 := hw + post
		g.box("wood", Vector3(minf(x0 * sx, x1 * sx), 0.0, 0.0), Vector3(maxf(x0 * sx, x1 * sx), h, zf), Color(0.95, 0.95, 0.95))
		g.box("wood", Vector3(minf((x0 - 0.04) * sx, (x1 + 0.1) * sx), 0.0, 0.0), Vector3(maxf((x0 - 0.04) * sx, (x1 + 0.1) * sx), 0.22, zf + 0.06), Color(0.75, 0.75, 0.75))      # sabot de pierre... remplacé par un patin de bois
		# jambe de force
		var a := Vector3(sx * (hw + 0.02), h - 0.9, zf - 0.04)
		var b := Vector3(sx * (hw - 0.75), h - 0.02, zf - 0.04)
		var mid := (a + b) * 0.5
		var d := b - a
		g.rbox("wood", mid, Vector3(d.length() * 0.5, 0.11, 0.1), Basis(Vector3(0, 0, 1), atan2(d.y, d.x)), Color(0.85, 0.85, 0.85))
	g.box("wood", Vector3(-hw - post - 0.2, h, 0.0), Vector3(hw + post + 0.2, h + beam_h, zf + 0.04))
	g.box("wood", Vector3(-hw - post - 0.1, h + beam_h, 0.0), Vector3(hw + post + 0.1, h + beam_h + 0.2, zf - 0.04), Color(0.8, 0.8, 0.8))
	if kind == "stair":
		g.box("wood", Vector3(-hw - post - 0.3, h + beam_h + 0.2, 0.0), Vector3(hw + post + 0.3, h + beam_h + 0.4, zf - 0.08), Color(0.7, 0.7, 0.7))
	# chevilles de fer
	for sx in [-1.0, 1.0]:
		for y in [0.7, 1.7, 2.7]:
			g.blob("iron", Vector3(sx * (hw + post * 0.5), y, zf + 0.012), Vector3(0.05, 0.05, 0.022), Color.WHITE, 6, 3, int(y * 10))
	_rect_infill(g, hw + post + 0.2, h + beam_h + (0.4 if kind == "stair" else 0.2))

## Portique (thème temple) : deux piliers à base et chapiteau, linteau à frise de bronze, corniche saillante.
static func _portico(g: G, st: Dictionary, kind: String) -> void:
	var hw: float = st.hw
	var h: float = st.h
	var pw := 0.55
	var zf := 0.42
	for sx in [-1.0, 1.0]:
		var x0 := hw
		var x1 := hw + pw
		var lo := minf(x0 * sx, x1 * sx)
		var hi := maxf(x0 * sx, x1 * sx)
		g.box("stone", Vector3(lo - 0.05 * absf(sx), 0.0, 0.0), Vector3(hi + 0.05 * absf(sx), 0.3, zf + 0.06))
		g.box("stone", Vector3(lo, 0.3, 0.0), Vector3(hi, h - 0.3, zf))
		g.box("stone", Vector3(lo - 0.06, h - 0.3, 0.0), Vector3(hi + 0.06, h, zf + 0.08))
		# cannelures : trois filets creusés (teinte sombre par recul)
		for k in 3:
			var cx := lerpf(lo + 0.1, hi - 0.1, float(k) / 2.0)
			g.box("stone", Vector3(cx - 0.015, 0.35, zf), Vector3(cx + 0.015, h - 0.35, zf + 0.012))
	var top := h + 0.5
	g.box("stone", Vector3(-hw - pw - 0.1, h, 0.0), Vector3(hw + pw + 0.1, top, zf + 0.04))
	g.box("stone", Vector3(-hw - pw - 0.18, top, 0.0), Vector3(hw + pw + 0.18, top + 0.14, zf + 0.16))
	# frise : petits panneaux de bronze alternés
	var n := 9
	for i in n:
		var cx := lerpf(-hw - pw + 0.2, hw + pw - 0.2, float(i) / float(n - 1))
		var half := 0.1 if i % 2 == 0 else 0.06
		g.box("bronze", Vector3(cx - half, h + 0.12, zf + 0.045), Vector3(cx + half, top - 0.12, zf + 0.062))
	g.box("bronze", Vector3(-hw - pw, h + 0.04, zf + 0.045), Vector3(hw + pw, h + 0.08, zf + 0.056))
	if kind == "stair":
		g.box("stone", Vector3(-hw - pw - 0.26, top + 0.14, 0.0), Vector3(hw + pw + 0.26, top + 0.3, zf + 0.22))
	_rect_infill(g, hw + pw + 0.18, top + (0.3 if kind == "stair" else 0.14))

## Remplissage autour d'une baie rectangulaire de demi-largeur `hx` et de hauteur `hy`.
static func _rect_infill(g: G, hx: float, hy: float) -> void:
	hx = minf(hx, 2.0)
	hy = minf(hy, 4.0)
	var z := PANEL_Z
	var n := Vector3(0, 0, 1)
	g.quad("stone", Vector3(-2, 0, z), Vector3(-hx, 0, z), Vector3(-hx, 4, z), Vector3(-2, 4, z), n)
	g.quad("stone", Vector3(hx, 0, z), Vector3(2, 0, z), Vector3(2, 4, z), Vector3(hx, 4, z), n)
	g.quad("stone", Vector3(-hx, hy, z), Vector3(hx, hy, z), Vector3(hx, 4, z), Vector3(-hx, 4, z), n)

# ------------------------------------------------------------------ herse

## Herse : barreaux verticaux à pointe, traverses et bossages, épousant la forme de la baie ; centrée à mi-hauteur (y local = y - 2), décalée de GATE_Z.
static func _gate_geometry(theme: String) -> G:
	var st := style(theme)
	var kind := str(st.gate)
	var poly := opening(theme)
	var hw: float = st.hw
	if kind != "wood":
		return _forged_gate(theme, kind, poly, hw)
	var g := G.new()
	var wood := kind == "wood"
	var bar_w := 0.1 if wood else 0.036
	var bar_d := 0.09 if wood else 0.036
	var gap := 0.3 if wood else 0.3
	var nb := int(floor((2.0 * hw - 0.1) / gap)) + 1
	var x0 := -float(nb - 1) * gap * 0.5
	var z := GATE_Z
	var surf := "wood" if wood else ("iron" if kind != "bronze" else "bronze")
	var yo := -CELL * 0.5
	for i in nb:
		var x := x0 + float(i) * gap
		var top := _top_at(poly, x)
		if top <= 0.5:
			continue
		if kind == "rusty" and hash01(i, 5, 9) < 0.14 and str(theme) == "ruins":
			top = top * (0.45 + 0.3 * hash01(i, 6, 9))      # ruines : barreaux cassés
		var y1 := top - 0.3
		var lean := 0.0
		if kind == "rusty" and str(theme) == "ruins" and hash01(i, 7, 9) < 0.25:
			lean = (hash01(i, 8, 9) - 0.5) * 0.12
		g.rbox(surf, Vector3(x + lean * 0.5, (y1 - 0.08) * 0.5 + yo, z), Vector3(bar_w, (y1 + 0.08) * 0.5, bar_d), Basis(Vector3(0, 0, 1), -lean / maxf(y1, 0.1)))
		if wood:
			g.box("wood", Vector3(x - bar_w - 0.0, y1 - 0.1 + yo, z - bar_d), Vector3(x + bar_w, y1 + 0.0 + yo + 0.1, z + bar_d), Color(0.8, 0.8, 0.8))
			g.pyramid("wood", Vector3(x, y1 + 0.1 + yo, z), bar_w * 0.95, Vector3(x, y1 + 0.34 + yo, z), Color(0.9, 0.9, 0.9))
		else:
			g.pyramid(surf, Vector3(x + lean, y1 + yo, z), bar_d * 1.5, Vector3(x + lean, y1 + 0.28 + yo, z))
			g.pyramid(surf, Vector3(x, 0.02 + yo, z), bar_d * 1.5, Vector3(x, -0.24 + yo, z))
		if kind == "frost":
			g.pyramid("ice", Vector3(x, y1 - 0.05 + yo, z), bar_d * 1.2, Vector3(x, y1 - 0.5 * (0.4 + hash01(i, 3, 9)) + yo, z))
	for yc in [0.55, 1.5, 2.45]:
		var x_lo := -hw + 0.05
		var x_hi := hw - 0.05
		var xl := x_lo
		var xh := x_hi
		# la traverse s'arrête là où la baie se referme
		while xl < 0.0 and _top_at(poly, xl) < yc + 0.12:
			xl += 0.05
		while xh > 0.0 and _top_at(poly, xh) < yc + 0.12:
			xh -= 0.05
		if xl >= xh:
			continue
		if wood:
			g.box("iron", Vector3(xl, yc - 0.07 + yo, z + bar_d * 0.9), Vector3(xh, yc + 0.07 + yo, z + bar_d * 0.9 + 0.025))
		else:
			g.box(surf, Vector3(xl, yc - 0.035 + yo, z - 0.02), Vector3(xh, yc + 0.035 + yo, z + 0.02))
			for i in nb:
				var x := x0 + float(i) * gap
				if x > xl and x < xh:
					g.pyramid("bronze" if kind == "bronze" else surf, Vector3(x, yc + yo, z + 0.03), 0.045, Vector3(x, yc + yo, z + 0.085))
		if kind == "frost":
			for i in nb:
				var x := x0 + float(i) * gap + gap * 0.5
				if x > xl and x < xh:
					g.pyramid("ice", Vector3(x, yc - 0.03 + yo, z), 0.03, Vector3(x, yc - 0.03 - 0.12 - 0.1 * hash01(i, 4, 9) + yo, z))
	if kind == "forge":
		for yc in [0.55, 1.5, 2.45]:
			g.box("ember", Vector3(-hw + 0.1, yc - 0.006 + yo, z + 0.022), Vector3(hw - 0.1, yc + 0.006 + yo, z + 0.03))
	return g

## Demi-largeur libre de la baie à la hauteur `y` (le point le plus à droite dont la voûte est encore au-dessus de `y`).
static func _half_at(poly: PackedVector2Array, y: float, hw: float) -> float:
	var x := 0.0
	while x < hw and _top_at(poly, x + 0.02) >= y:
		x += 0.02
	return x

## Herse de fer forgé : cadre-guide qui suit l'intrados de la baie (le vantail coulisse dans les rainures des piédroits et de la voûte), barreaux ronds terminés en
## pointe vers le bas, traverses doublées (devant et derrière) rivetées à chaque croisement. Tout est découpé dans la baie, rien ne déborde sur la maçonnerie.
## Profondeur totale : de GATE_Z - 0.04 à GATE_Z + 0.04 ; les ressauts de l'encadrement, plus en avant, cachent les bords.
static func _forged_gate(theme: String, kind: String, poly: PackedVector2Array, hw: float) -> G:
	var g := G.new()
	var z := GATE_Z
	var yo := -CELL * 0.5
	var surf := "iron" if kind != "bronze" else "bronze"
	var rusty := kind == "rusty"
	var ruins := str(theme) == "ruins"
	var inset := 0.07
	var n := poly.size()
	# --- cadre : segments de l'intrados décalés vers l'intérieur
	var inner: Array = []
	for i in n:
		var a := poly[i]
		var prev := poly[maxi(i - 1, 0)]
		var nxt := poly[mini(i + 1, n - 1)]
		var t := (nxt - prev).normalized()
		var nrm := Vector2(-t.y, t.x)
		if nrm.dot(Vector2(0.0, 1.0) - a) < 0.0:
			nrm = -nrm
		inner.append(a + nrm * inset)
	for i in n - 1:
		var a2: Vector2 = inner[i]
		var b2: Vector2 = inner[i + 1]
		g.bar2d(surf, Vector2(a2.x, a2.y + yo), Vector2(b2.x, b2.y + yo), z, 0.085, 0.07, Color(0.92, 0.92, 0.92), 0.035)
		# fine moulure au bord intérieur (relief du cadre)
		g.bar2d(surf, Vector2(a2.x, a2.y + yo), Vector2(b2.x, b2.y + yo), z + 0.036, 0.04, 0.014, Color(1, 1, 1), 0.03)
	for i in range(1, n - 1, 3):      # clous de cadre
		var q: Vector2 = inner[i]
		g.pyramid(surf, Vector3(q.x, q.y + yo, z + 0.04), 0.022, Vector3(q.x, q.y + yo, z + 0.075), Color(1, 1, 1))
	# --- barreaux
	var gap := 0.26
	var span := _half_at(poly, 0.9, hw) - 0.17
	var nb := int(floor(span / gap)) * 2 + 1
	var r := 0.024
	var bars: Array = []
	for i in nb:
		var x := (float(i) - float(nb - 1) * 0.5) * gap
		var top := _top_at(poly, x) - inset - 0.01
		if top <= 0.8:
			continue
		if rusty and ruins and hash01(i, 5, 9) < 0.14:
			top = top * (0.5 + 0.3 * hash01(i, 6, 9))      # ruines : barreaux cassés
		bars.append([x, top])
		var shade := 0.86 + 0.14 * hash01(i, 11, 9)
		var col := Color(shade, shade, shade)
		var lean := 0.0
		if rusty and ruins and hash01(i, 7, 9) < 0.25:
			lean = (hash01(i, 8, 9) - 0.5) * 0.1
		g.cyl(surf, Vector3(x, 0.3 + yo, z), Vector3(x + lean, top + yo, z), r, 8, col)
		g.cyl(surf, Vector3(x, 0.3 + yo, z), Vector3(x, 0.36 + yo, z), r * 1.55, 8, col)      # bague
		g.pyramid(surf, Vector3(x, 0.3 + yo, z), r * 1.0, Vector3(x, 0.0 + yo, z), col)      # pointe vers le sol
		if kind == "frost":
			g.pyramid("ice", Vector3(x, top - 0.05 + yo, z), 0.02, Vector3(x, top - 0.28 * (0.4 + hash01(i, 3, 9)) + yo, z))
	# --- traverses : doubles, clouées à chaque barreau, arrêtées à l'intérieur du cadre
	for yc in [0.2, 1.0, 1.9, 2.55]:
		var half := _half_at(poly, yc + 0.1, hw) - inset - 0.03
		if half < 0.25:
			continue
		var tall := 0.1 if yc < 0.3 else 0.065
		g.box(surf, Vector3(-half, yc - tall * 0.5 + yo, z + 0.03), Vector3(half, yc + tall * 0.5 + yo, z + 0.044), Color(0.95, 0.95, 0.95))
		g.box(surf, Vector3(-half, yc - tall * 0.5 + yo, z - 0.044), Vector3(half, yc + tall * 0.5 + yo, z - 0.03), Color(0.8, 0.8, 0.8))
		for b in bars:
			var bx: float = b[0]
			if absf(bx) > half - 0.04 or float(b[1]) < yc:
				continue
			g.box(surf, Vector3(bx - 0.04, yc - tall * 0.5 - 0.018 + yo, z - 0.05), Vector3(bx + 0.04, yc + tall * 0.5 + 0.018 + yo, z + 0.05), Color(0.7, 0.7, 0.7))      # manchon
			g.pyramid("bronze" if kind == "bronze" else surf, Vector3(bx, yc + yo, z + 0.05), 0.022, Vector3(bx, yc + yo, z + 0.078), Color(1.1, 1.1, 1.1))      # rivet
		if kind == "frost":
			for k in 4:
				var ix := lerpf(-half, half, (float(k) + 0.5) / 4.0)
				g.pyramid("ice", Vector3(ix, yc - 0.03 + yo, z), 0.026, Vector3(ix, yc - 0.03 - 0.13 - 0.1 * hash01(k, 4, 9) + yo, z))
		if kind == "forge":
			g.box("ember", Vector3(-half + 0.03, yc - 0.006 + yo, z + 0.046), Vector3(half - 0.03, yc + 0.006 + yo, z + 0.052))
	return g

# ------------------------------------------------------------------ matériaux

## Pierre du thème en projection triplanaire (même principe que KitDecor._with_theme_stone), clé par thème.
static func _stone_mat(theme: String) -> Material:
	if _stones.has(theme):
		return _stones[theme]
	var wall := ThemeMaterials.for_theme(theme).get("wall") as StandardMaterial3D
	var m: StandardMaterial3D
	if wall != null and wall.albedo_texture != null:
		m = wall.duplicate() as StandardMaterial3D
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_triplanar_sharpness = 8.0
		m.uv1_scale = Vector3.ONE * 0.25
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	else:
		m = StandardMaterial3D.new()
		m.albedo_color = Color(0.3, 0.3, 0.33)
		m.roughness = 0.9
	_stones[theme] = m
	return m

static func _door_tint(theme: String, key: String, fallback: String) -> Color:
	var tints: Dictionary = Data.constants.get("DOOR_TINTS", {})
	var t: Dictionary = tints.get(theme, tints.get("stone", {}))
	return Color(str(t.get(key, fallback)))

static func _acc_mat(key: String, theme: String) -> Material:
	var ck := key + "|" + theme
	if _mats.has(ck):
		return _mats[ck]
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	match key:
		"iron":
			var fm := PropTex.forged_maps()
			m.albedo_texture = fm.albedo
			m.normal_enabled = true
			m.normal_texture = fm.normal
			m.normal_scale = 0.9
			m.roughness_texture = fm.rough
			m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			m.uv1_triplanar = true
			m.uv1_world_triplanar = false
			m.uv1_scale = Vector3.ONE * 3.0
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			var metal := _door_tint(theme, "metal", "#7a7a78")
			m.albedo_color = Color(0.2, 0.2, 0.22).lerp(metal.darkened(0.45), 0.7)
			m.metallic = 0.55
			m.metallic_specular = 0.5
			m.roughness = 0.5
			if theme == "damp" or theme == "ruins":
				m.albedo_color = Color(0.36, 0.24, 0.16)      # fer rouillé
				m.roughness = 0.85
				m.metallic = 0.3
			elif theme == "ice":
				m.albedo_color = Color(0.3, 0.38, 0.48)      # fer givré
				m.metallic = 0.75
				m.roughness = 0.4
			elif theme == "lava":
				m.albedo_color = Color(0.13, 0.1, 0.1)
		"bronze":
			m.albedo_color = Color(0.72, 0.52, 0.2)
			m.metallic = 0.7
			m.roughness = 0.38
			m.emission_enabled = true
			m.emission = Color("b08a30")
			m.emission_energy_multiplier = 0.08
		"wood":
			m.albedo_color = Color(0.42, 0.28, 0.15)
			m.roughness = 0.95
		"moss":
			m.albedo_color = Color(0.2, 0.34, 0.14)
			m.roughness = 1.0
		"ice":
			m.albedo_color = Color(0.62, 0.84, 1.0, 0.7)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.12
			m.metallic_specular = 0.9
			m.emission_enabled = true
			m.emission = Color(0.25, 0.55, 0.9)
			m.emission_energy_multiplier = 0.55
		"ember":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(1.0, 0.42, 0.08)
			m.vertex_color_use_as_albedo = false
	_mats[ck] = m
	return m

static func _commit(g: G, style_name: String) -> ArrayMesh:
	var theme := str(style(style_name).get("mat", style_name))      # thème dont on prend la pierre et les teintes
	var mesh := ArrayMesh.new()
	var keys: Array = g.s.keys()
	keys.sort()
	for k in keys:
		var d: Dictionary = g.s[k]
		if (d.v as Array).is_empty():
			continue
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = PackedVector3Array(d.v)
		arr[Mesh.ARRAY_NORMAL] = PackedVector3Array(d.n)
		arr[Mesh.ARRAY_COLOR] = PackedColorArray(d.c)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _stone_mat(theme) if k == "stone" else _acc_mat(str(k), theme))
	return mesh

## Encadrement `kind` ("door" ou "stair") du thème, mis en cache.
static func frame_mesh(theme: String, kind: String) -> ArrayMesh:
	var key := "%s|%s|f" % [theme, kind]
	if not _meshes.has(key):
		_meshes[key] = _commit(_frame_geometry(theme, kind), theme)
	return _meshes[key]

## Herse du thème, mise en cache.
static func gate_mesh(theme: String) -> ArrayMesh:
	var key := theme + "||g"
	if not _meshes.has(key):
		_meshes[key] = _commit(_gate_geometry(theme), theme)
	return _meshes[key]

## Tous les maillages d'un thème (préchauffage, mesures).
static func all_meshes(theme: String) -> Array:
	return [frame_mesh(theme, "door"), frame_mesh(theme, "stair"), gate_mesh(theme)]

# ------------------------------------------------------------------ pose

## Pose les encadrements de toutes les portes et escaliers du niveau (un MultiMesh par type), sauf ceux que le kit d'architecture fournit déjà.
static func add_frames(view: LevelView, grid: DungeonGrid, theme: String, skip_door: bool, skip_stair: bool) -> void:
	var doors: Array = []
	var stairs: Array = []
	var half := CELL * 0.5
	for y in grid.height:
		for x in grid.width:
			var ch := grid.cell(x, y)
			if ch == "#" or ch == "S":
				continue
			var c := Vector3(x * CELL, 0.0, y * CELL)
			for d in DungeonGrid.DIRS:
				var n := grid.cell(x + d.x, y + d.y)
				if n != "D" and n != "S":
					continue
				var xf := Transform3D(Basis(Vector3.UP, LevelBuilder._rot(d)), c + Vector3(d.x * half, 0.0, d.y * half))
				if n == "D":
					doors.append(xf)
				else:
					stairs.append(xf)
	if not skip_door:
		_multi(view, frame_mesh(theme, "door"), doors, "PortalDoors")
	if not skip_stair:
		_multi(view, frame_mesh(theme, "stair"), stairs, "PortalStairs")

static func _multi(view: Node3D, mesh: Mesh, xfs: Array, nm: String) -> void:
	if xfs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	var mi := MultiMeshInstance3D.new()
	mi.name = nm
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.add_child(mi)

## Vantail de herse (nœud prêt à poser : origine au milieu de l'arête, à mi-hauteur).
static func gate_instance(theme: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = gate_mesh(theme)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
