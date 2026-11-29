class_name PropNoble
extends RefCounted
## Accessoires de salle refaits dans l'esprit Atlas Noir (même constructeur que PropGothic, utilisés par tous les thèmes) : brasero à socle de pierre et coupe en fer
## forgé à pointes, jarres de céramique sombre à bandes de bronze, tas d'or (centaines de pièces, lingots, gobelet, couronne, gemmes) et lustre de fer forgé à huit
## bougies. Surfaces de PropMeshes : MATTE (céramique, cire, fond du tas), METAL (fer, bronze, gemmes), GLOW (braises), STONE (pierre PBR), GOLD (or, plus brillant).

const MATTE := 0
const METAL := 1
const GLOW := 2
const STONE := 3
const GOLDS := 4

const GOLD_A := Color("eebb3c")
const GOLD_B := Color("d49a28")
const GOLD_C := Color("f0d068")
const SILVER := Color("b9bcc6")
const COPPER := Color("9a5e34")
const BRONZE_D := Color("6a4f26")

# ------------------------------------------------------------------ brasero

## Brasero : socle octogonal en pierre, coupe de fer (ou de bronze sombre) cerclée, six pointes forgées qui s'évasent puis se referment, lit de braises.
## `gold` : bronze et filets d'or (salle du trésor). La flamme est posée à 1,2 m par RoomProps.
static func brazier(b: PropMeshes.B, gold: bool) -> void:
	var st := PropGothic.ST
	var std := PropGothic.ST_D
	b.m = STONE
	PropGothic.bbox(b, Vector3(0, 0.06, 0), Vector3(0.3, 0.06, 0.3), 0.025, std, 31, 0.006)
	PropGothic.bbox(b, Vector3(0, 0.165, 0), Vector3(0.22, 0.045, 0.22), 0.02, PropMeshes.B.sh(std, 1.08), 32, 0.005)
	b.lathe([Vector2(0.0, 0.21), Vector2(0.17, 0.21), Vector2(0.155, 0.26), Vector2(0.12, 0.3), Vector2(0.105, 0.36), Vector2(0.105, 0.5), Vector2(0.125, 0.56), Vector2(0.16, 0.6), Vector2(0.21, 0.63), Vector2(0.0, 0.63)],
		8, st, Vector3.ZERO, 0.05, 0.0, false)
	var mc := BRONZE_D if gold else PropGothic.IRON_W
	var mh := PropGothic.BRONZE
	b.m = METAL
	b.lathe([Vector2(0.0, 0.62), Vector2(0.09, 0.62), Vector2(0.12, 0.68), Vector2(0.2, 0.74), Vector2(0.3, 0.84), Vector2(0.37, 0.95), Vector2(0.4, 1.02), Vector2(0.36, 1.02),
		Vector2(0.31, 0.94), Vector2(0.22, 0.84), Vector2(0.1, 0.77), Vector2(0.0, 0.75)], 16, mc, Vector3.ZERO, 0.0, 0.0, true)
	b.hoop(0.115, 0.69, 0.04, 0.014, mh, 12)
	# huit sangles verticales le long de la coupe
	for k in 8:
		var a := TAU * float(k) / 8.0 + 0.2
		var d := Vector3(sin(a), 0, cos(a))
		var pts := [d * 0.4 + Vector3(0, 1.0, 0), d * 0.355 + Vector3(0, 0.9, 0), d * 0.275 + Vector3(0, 0.8, 0), d * 0.19 + Vector3(0, 0.7, 0)]
		PropGothic.tube(b, pts, 0.013, 0.011, mh, 5)
	b.m = GOLDS if gold else METAL
	b.hoop(0.385, 1.02, 0.05, 0.026, GOLD_B if gold else mh, 16)
	# pointes forgées
	b.m = METAL
	for k in 6:
		var a := TAU * float(k) / 6.0
		var d := Vector3(sin(a), 0, cos(a))
		var pts := PropGothic.bezier(d * 0.385 + Vector3(0, 1.02, 0), d * 0.5 + Vector3(0, 1.14, 0), d * 0.5 + Vector3(0, 1.32, 0), d * 0.3 + Vector3(0, 1.52, 0), 10)
		PropGothic.tube(b, pts, 0.019, 0.008, mc, 6)
		b.m = GOLDS if gold else METAL
		b.ellipsoid(d * 0.3 + Vector3(0, 1.53, 0), Vector3(0.016, 0.03, 0.016), GOLD_A if gold else PropGothic.IRON_H, 6, 4)
		b.m = METAL
	b.m = GLOW
	b.lathe([Vector2(0.0, 0.99), Vector2(0.3, 0.98), Vector2(0.34, 1.0), Vector2(0.24, 1.05), Vector2(0.0, 1.07)], 12, Color("ff8a30"), Vector3.ZERO, 0.0, 0.3)
	b.m = MATTE
	for k in 7:
		var a := TAU * float(k) / 7.0 + 0.3
		b.rock(Vector3(sin(a) * 0.2, 1.02, cos(a) * 0.2), Vector3(0.075, 0.05, 0.06), k + 5, Color("1c1814"))

# ------------------------------------------------------------------ jarres

## Jarre : v0 amphore à deux anses (glaçure ardoise, bandes et anses de cuivre, clous de bronze) ; v1 urne à couvercle (céramique ivoire usée, bandes de bronze).
static func vase(b: PropMeshes.B, v: int) -> void:
	b.m = PropMeshes.S_CERAMIC
	if v == 0:
		var glaze := Color("33363d")
		b.lathe([Vector2(0.0, 0.0), Vector2(0.1, 0.0), Vector2(0.115, 0.03), Vector2(0.09, 0.07), Vector2(0.12, 0.12), Vector2(0.2, 0.26), Vector2(0.25, 0.42), Vector2(0.24, 0.58),
			Vector2(0.18, 0.72), Vector2(0.1, 0.8), Vector2(0.085, 0.9), Vector2(0.12, 0.98), Vector2(0.125, 1.03), Vector2(0.1, 1.02), Vector2(0.075, 0.97)], 18, glaze, Vector3.ZERO, 0.035, 0.0, true)
		b.m = METAL
		b.hoop(0.238, 0.58, 0.05, 0.014, COPPER, 18)
		b.hoop(0.176, 0.72, 0.035, 0.014, COPPER, 16)
		b.hoop(0.088, 0.86, 0.03, 0.012, COPPER, 12)
		b.hoop(0.122, 1.0, 0.04, 0.012, PropGothic.BRONZE, 14)
		b.hoop(0.112, 0.045, 0.04, 0.012, PropGothic.BRONZE, 14)
		for k in 10:
			var a := TAU * float(k) / 10.0
			b.ellipsoid(Vector3(sin(a) * 0.252, 0.5, cos(a) * 0.252), Vector3(0.017, 0.017, 0.017), PropGothic.GOLD_O, 6, 4)
		for sx in [-1.0, 1.0]:
			var pts := PropGothic.bezier(Vector3(sx * 0.09, 0.92, 0), Vector3(sx * 0.27, 1.0, 0), Vector3(sx * 0.31, 0.72, 0), Vector3(sx * 0.215, 0.62, 0), 10)
			PropGothic.tube(b, pts, 0.021, 0.016, COPPER, 6)
	else:
		var ivory := Color("c4bba4")
		b.lathe([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.15, 0.04), Vector2(0.12, 0.09), Vector2(0.2, 0.2), Vector2(0.27, 0.34), Vector2(0.28, 0.46), Vector2(0.22, 0.58),
			Vector2(0.15, 0.64), Vector2(0.16, 0.68), Vector2(0.0, 0.68)], 18, ivory, Vector3.ZERO, 0.03, 0.0, true)
		b.lathe([Vector2(0.0, 0.66), Vector2(0.17, 0.66), Vector2(0.16, 0.7), Vector2(0.1, 0.76), Vector2(0.05, 0.8), Vector2(0.045, 0.86), Vector2(0.06, 0.9), Vector2(0.0, 0.93)], 14,
			PropMeshes.B.sh(ivory, 0.9), Vector3.ZERO, 0.0, 0.0, true)
		b.m = METAL
		b.hoop(0.268, 0.36, 0.05, 0.014, PropGothic.BRONZE, 18)
		b.hoop(0.28, 0.5, 0.04, 0.014, PropGothic.BRONZE, 18)
		b.hoop(0.158, 0.68, 0.03, 0.012, PropGothic.BRONZE, 14)
		b.ellipsoid(Vector3(0, 0.93, 0), Vector3(0.026, 0.026, 0.026), PropGothic.GOLD_O, 7, 4)

# ------------------------------------------------------------------ or

## Pièce frappée : tranche, liseré en relief, champ en retrait et médaillon central bombé (profil de révolution à 12 pans).
static func coin(b: PropMeshes.B, p: Vector3, tilt: Vector3, r: float, col: Color) -> void:
	var o := b.push(Transform3D(Basis.from_euler(tilt), p))
	var th := 0.011
	b.lathe([Vector2(r, 0.0), Vector2(r, th), Vector2(r * 0.93, th * 1.3), Vector2(r * 0.8, th * 1.3), Vector2(r * 0.76, th * 0.8), Vector2(r * 0.38, th * 0.8),
		Vector2(r * 0.34, th * 1.15), Vector2(r * 0.16, th * 1.3), Vector2(0.0, th * 1.15)], 12, col)
	b.xf = o

static func _coin_col(i: int, v: int) -> Color:
	var k := PropMeshes.B.h(i, v, 77)
	if k < 0.1:
		return PropMeshes.B.jit(SILVER, 0.08, i)
	return PropMeshes.B.jit(GOLD_A if k < 0.5 else (GOLD_B if k < 0.8 else GOLD_C), 0.07, i + v)

## Hauteur du tas à la fraction `t` du rayon (0 au centre, 1 au bord).
static func _mound_y(ht: float, t: float) -> float:
	return ht * (1.0 - pow(clampf(t, 0.0, 1.0), 1.7))

static func gem(b: PropMeshes.B, p: Vector3, col: Color, r: float, seedv: int) -> void:
	var m0 := b.m
	b.m = METAL
	b.ellipsoid(p, Vector3(r, r * 0.9, r), col, 6, 3, 0.0, seedv, true)
	b.m = m0

## Pièce du tas : disque à liseré relief et médaillon, 8 pans (assez léger pour en poser plus d'un millier).
static func coin_lite(b: PropMeshes.B, p: Vector3, tilt: Vector3, r: float, col: Color) -> void:
	var o := b.push(Transform3D(Basis.from_euler(tilt), p))
	var th := 0.009
	b.lathe([Vector2(r, 0.0), Vector2(r, th), Vector2(r * 0.82, th * 1.5), Vector2(r * 0.74, th * 0.8), Vector2(r * 0.3, th * 0.9), Vector2(0.0, th * 1.3)], 8, col)
	b.xf = o

## Tas de pièces : cœur d'or sombre et chaud (aucun creux brun entre les pièces), croûte dense de petites pièces d'or et d'argent posées à plat ou de travers,
## pièces éparses au pied du tas, gemmes et bijoux ; pour le grand trésor, gobelet, couronne et lingots.
static func mound(b: PropMeshes.B, rad: float, ht: float, v: int, ncoin: int, hoard: bool) -> void:
	b.m = GOLDS
	var prof: Array = []
	for p in [[1.0, 0.0], [0.95, 0.07], [0.85, 0.2], [0.72, 0.36], [0.56, 0.54], [0.4, 0.7], [0.24, 0.84], [0.1, 0.94], [0.0, 0.97]]:
		prof.append(Vector2(rad * 0.96 * float(p[0]), ht * 0.93 * float(p[1])))
	b.lathe(prof, 32, Color("8a5f1c"), Vector3.ZERO, 0.0, 0.12, true)
	var n := int(float(ncoin) * 2.6)
	for i in n:
		var a := PropMeshes.B.h(i, v, 71) * TAU
		var t := sqrt(PropMeshes.B.h(i, v, 72)) * 0.97
		var y := _mound_y(ht, t) * 0.97 + 0.006
		var spread := 0.35 + 1.0 * t      # plus couchées au sommet, plus dressées sur les flancs
		var tilt := Vector3((PropMeshes.B.h(i, v, 73) - 0.5) * spread * 1.7, PropMeshes.B.h(i, v, 74) * TAU, (PropMeshes.B.h(i, v, 75) - 0.5) * spread * 1.7)
		var cr := (0.021 + 0.011 * PropMeshes.B.h(i, v, 76)) * (1.0 + rad * 0.25)
		coin_lite(b, Vector3(sin(a) * rad * t, y - cr * 0.2 * t, cos(a) * rad * t), tilt, cr, _coin_col(i, v))
	# pièces éparses au pied : le tas se fond dans le sol
	for i in int(float(ncoin) * 0.12):
		var a := PropMeshes.B.h(i, v, 91) * TAU
		var r := rad * (0.98 + 0.32 * PropMeshes.B.h(i, v, 92))
		coin_lite(b, Vector3(sin(a) * r, 0.004, cos(a) * r), Vector3((PropMeshes.B.h(i, v, 93) - 0.5) * 0.3, PropMeshes.B.h(i, v, 94) * TAU, (PropMeshes.B.h(i, v, 95) - 0.5) * 0.3), 0.026 + 0.01 * PropMeshes.B.h(i, v, 96), _coin_col(i, v + 5))
	var gems := [Color("c02a3a"), Color("2a6ac0"), Color("2ac07a"), Color("8a3ac0"), Color("d8b028")]
	for i in (12 if hoard else 5):
		var a := PropMeshes.B.h(i, v, 81) * TAU
		var t := 0.1 + PropMeshes.B.h(i, v, 82) * 0.7
		gem(b, Vector3(sin(a) * rad * t, _mound_y(ht, t) + 0.015, cos(a) * rad * t), gems[i % gems.size()], 0.03 + 0.012 * PropMeshes.B.h(i, v, 83), i)
	if hoard:
		b.m = GOLDS
		var t := 0.5
		goblet(b, Vector3(sin(0.9) * rad * t, _mound_y(ht, t) - 0.01, cos(0.9) * rad * t))
		crown(b, Vector3(sin(3.6) * rad * 0.36, _mound_y(ht, 0.36) + 0.03, cos(3.6) * rad * 0.36), Vector3(0.35, 0.5, 0.25))
		bars(b, Vector3(-0.78, 0.0, 0.72), 0.4)
		bars(b, Vector3(0.74, 0.0, -0.78), -1.1)
	b.m = MATTE

## Couronne : bandeau d'or, cinq fleurons, gemmes serties.
static func crown(b: PropMeshes.B, p: Vector3, tilt: Vector3) -> void:
	var o := b.push(Transform3D(Basis.from_euler(tilt), p))
	b.m = GOLDS
	b.lathe([Vector2(0.15, 0.0), Vector2(0.165, 0.0), Vector2(0.165, 0.06), Vector2(0.15, 0.06)], 14, GOLD_A, Vector3.ZERO, 0.04, 0.0, false)
	for k in 5:
		var a := TAU * float(k) / 5.0
		b.frustum(Vector3(sin(a) * 0.16, 0.06, cos(a) * 0.16), Vector3(sin(a) * 0.17, 0.15, cos(a) * 0.17), 0.028, 0.005, 6, GOLD_C, false)
	for k in 5:
		var a := TAU * (float(k) + 0.5) / 5.0
		gem(b, Vector3(sin(a) * 0.168, 0.03, cos(a) * 0.168), [Color("c02a3a"), Color("2a6ac0"), Color("2ac07a")][k % 3], 0.02, k)
	b.m = GOLDS
	b.xf = o

## Lingots empilés en pyramide, arêtes chanfreinées.
static func bars(b: PropMeshes.B, p: Vector3, yaw: float) -> void:
	var m0 := b.m
	b.m = GOLDS
	var o := b.push(Transform3D(Basis(Vector3.UP, yaw), p))
	for lv in 3:
		for k in (3 - lv):
			PropGothic.bbox(b, Vector3(-0.1 * float(2 - lv) + 0.2 * float(k), 0.04 + float(lv) * 0.08, 0.0), Vector3(0.095, 0.04, 0.05), 0.014, PropMeshes.B.jit(GOLD_A, 0.1, lv * 5 + k), lv * 5 + k, 0.002)
	b.xf = o
	b.m = m0

## Gobelet d'or : pied, tige à nœud serti, coupe évasée à bord renforcé.
static func goblet(b: PropMeshes.B, p: Vector3) -> void:
	var m0 := b.m
	b.m = GOLDS
	b.lathe([Vector2(0.0, 0.0), Vector2(0.075, 0.0), Vector2(0.07, 0.018), Vector2(0.03, 0.04), Vector2(0.02, 0.07), Vector2(0.034, 0.085), Vector2(0.02, 0.1), Vector2(0.02, 0.14),
		Vector2(0.07, 0.17), Vector2(0.08, 0.25), Vector2(0.072, 0.26), Vector2(0.066, 0.19), Vector2(0.0, 0.17)], 14, GOLD_A, p, 0.0, 0.0, true)
	gem(b, p + Vector3(0, 0.085, 0.034), Color("c02a3a"), 0.012, 3)
	b.m = m0

## Pièces posées au sol : une dizaine éparses et deux petites piles, une gemme.
static func coin_scatter(b: PropMeshes.B, v: int) -> void:
	b.m = GOLDS
	for i in 11:
		var a := PropMeshes.B.h(i, v, 101) * TAU
		var r := PropMeshes.B.h(i, v, 102) * 0.42
		coin(b, Vector3(sin(a) * r, 0.002, cos(a) * r), Vector3((PropMeshes.B.h(i, v, 103) - 0.5) * 0.25, PropMeshes.B.h(i, v, 104) * TAU, (PropMeshes.B.h(i, v, 105) - 0.5) * 0.25), 0.05, _coin_col(i, v))
	for s in 2:
		var a := PropMeshes.B.h(s, v, 111) * TAU
		var r := 0.12 + PropMeshes.B.h(s, v, 112) * 0.2
		for k in (4 + s * 2):
			coin(b, Vector3(sin(a) * r + (PropMeshes.B.h(k, s, 113) - 0.5) * 0.012, 0.002 + 0.013 * float(k), cos(a) * r), Vector3(0.0, PropMeshes.B.h(k, s, 114) * TAU, 0.0), 0.05, _coin_col(k + 20 * s, v))
	gem(b, Vector3(-0.2, 0.025, 0.25), Color("2a6ac0") if v % 2 == 0 else Color("c02a3a"), 0.035, v)
	b.m = MATTE

# ------------------------------------------------------------------ lustre

const CHAND_R := 0.62
const CHAND_N := 8

static func _candle_h(i: int) -> float:
	return 0.15 + 0.07 * PropMeshes.B.h(i, 3, 5)

## Foyers du lustre (repère du modèle : origine au centre de l'anneau, la chaîne monte jusqu'à y = 1).
static func chandelier_flames() -> Array:
	var out: Array = []
	for i in CHAND_N:
		var a := TAU * float(i) / float(CHAND_N)
		out.append(Vector3(sin(a) * CHAND_R, 0.025 + 0.075 + _candle_h(i) + 0.05, cos(a) * CHAND_R))
	return out

## Lustre de fer forgé : chaîne à maillons, rosace au plafond, moyeu à pendentif, anneau, quatre rayons en S, huit bobèches à cierges et huit pendeloques.
static func chandelier(b: PropMeshes.B) -> void:
	b.ao = false
	b.m = METAL
	var iron := PropGothic.IRON_W
	var ironh := PropGothic.IRON_H
	var bronze := PropGothic.BRONZE
	# chaîne
	for i in 10:
		var o := b.push(Transform3D(Basis(Vector3.UP, PI * 0.5 if i % 2 == 1 else 0.0), Vector3(0, 0.2 + 0.078 * float(i), 0)))
		b.ellipsoid(Vector3.ZERO, Vector3(0.026, 0.05, 0.013), ironh, 8, 5)
		b.xf = o
	# rosace au plafond
	b.lathe([Vector2(0.0, 1.0), Vector2(0.14, 1.0), Vector2(0.12, 0.97), Vector2(0.07, 0.93), Vector2(0.03, 0.9), Vector2(0.0, 0.9)], 12, iron, Vector3.ZERO, 0.0, 0.0, true)
	b.hoop(0.125, 0.975, 0.03, 0.012, bronze, 12)
	# moyeu et pendentif
	b.lathe([Vector2(0.0, 0.2), Vector2(0.03, 0.2), Vector2(0.06, 0.15), Vector2(0.09, 0.09), Vector2(0.08, 0.02), Vector2(0.055, -0.04), Vector2(0.034, -0.12), Vector2(0.02, -0.2), Vector2(0.0, -0.32)], 12, iron, Vector3.ZERO, 0.0, 0.0, true)
	b.hoop(0.088, 0.09, 0.03, 0.012, bronze, 12)
	b.ellipsoid(Vector3(0, -0.05, 0), Vector3(0.045, 0.045, 0.045), bronze, 8, 5)
	# anneau principal et anneau intérieur
	var ring: Array = []
	for i in 25:
		var a := TAU * float(i) / 24.0
		ring.append(Vector3(sin(a) * CHAND_R, 0.0, cos(a) * CHAND_R))
	PropGothic.tube(b, ring, 0.03, 0.03, iron, 6)
	var inner: Array = []
	for i in 25:
		var a := TAU * float(i) / 24.0
		inner.append(Vector3(sin(a) * 0.34, 0.07, cos(a) * 0.34))
	PropGothic.tube(b, inner, 0.017, 0.017, ironh, 5)
	# rayons en S du moyeu à l'anneau
	for k in 4:
		var a := TAU * float(k) / 4.0 + PI / 8.0
		var d := Vector3(sin(a), 0, cos(a))
		var pts := PropGothic.bezier(d * 0.07 + Vector3(0, 0.1, 0), d * 0.25 + Vector3(0, 0.3, 0), d * 0.42 + Vector3(0, -0.12, 0), d * CHAND_R + Vector3(0, 0.0, 0), 14)
		PropGothic.tube(b, pts, 0.02, 0.022, iron, 6)
		b.ellipsoid(d * 0.34 + Vector3(0, 0.07, 0), Vector3(0.03, 0.03, 0.03), bronze, 7, 4)
	# bobèches, pointes et pendeloques
	for i in CHAND_N:
		var a := TAU * float(i) / float(CHAND_N)
		var d := Vector3(sin(a), 0, cos(a))
		var c := d * CHAND_R
		b.lathe([Vector2(0.0, 0.02), Vector2(0.045, 0.02), Vector2(0.06, 0.06), Vector2(0.078, 0.085), Vector2(0.07, 0.092), Vector2(0.03, 0.075), Vector2(0.0, 0.078)], 12, ironh, c, 0.0, 0.0, true)
		b.frustum(c + Vector3(0, 0.07, 0), c + Vector3(0, 0.115, 0), 0.01, 0.003, 5, ironh, false)
		var ad := TAU * (float(i) + 0.5) / float(CHAND_N)
		var p0 := Vector3(sin(ad) * CHAND_R, -0.02, cos(ad) * CHAND_R)
		b.frustum(p0, p0 + Vector3(0, -0.2, 0), 0.02, 0.004, 6, bronze, false)
		b.ellipsoid(p0 + Vector3(0, -0.02, 0), Vector3(0.026, 0.026, 0.026), bronze, 6, 4)
	b.m = MATTE
	for i in CHAND_N:
		var a := TAU * float(i) / float(CHAND_N)
		var c := Vector3(sin(a) * CHAND_R, 0.025, cos(a) * CHAND_R)
		var h := _candle_h(i)
		var cw := PropMeshes.B.jit(Color("e4d9b8"), 0.07, i)
		b.lathe([Vector2(0.03, 0.075), Vector2(0.032, 0.075 + h * 0.5), Vector2(0.027, 0.075 + h), Vector2(0.0, 0.08 + h)], 10, cw, c, 0.0, 0.08, true)
	b.ao = true
