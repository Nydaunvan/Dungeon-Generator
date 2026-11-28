class_name PropMech
extends RefCounted
## Modèles 3D des mécanismes de donjon (voir `Mechanisms` et `MechNodes`) : cloche et son beffroi, statue de chevalier, dalle à rune, cage de prisonnier,
## balance, plaque gravée, mur fissuré et gravats. Même constructeur que les autres accessoires (`PropMeshes.B`) ; origine au sol (sauf les objets muraux,
## dont le dos est en Z = 0), +Z vers l'intérieur de la pièce. Les pierres utilisent le matériau mat commun (`matte_stone`).

const MATTE := 0
const METAL := 1
const GLOW := 2
const SURF_STONE := 3
const B := PropMeshes.B

const ST := PropGothic.ST
const ST_D := PropGothic.ST_D
const ST_L := PropGothic.ST_L
const IRON := Color("34343a")
const IRON_L := Color("55555c")
const BRONZE := Color("a8742c")
const BRONZE_D := Color("7a4e1c")
const WOOD := PropGothic.W_A
const WOOD_D := PropGothic.W_D
const CLOTH := Color("5a4632")
const SKIN := Color("c8a07c")
const RUNE_COL := Color("a8741f")

static func _blk(b: PropMeshes.B, ctr: Vector3, hs: Vector3, col: Color, sd: int, bev := 0.012, wood := false) -> void:
	if wood:
		PropCraft._sb(b, ctr, hs, col, sd, bev)      # bois PBR
	else:
		b.m = MATTE
		PropGothic.bbox(b, ctr, hs, minf(bev, 0.45 * minf(hs.x, minf(hs.y, hs.z))), col, sd, 0.003)

static func _stone(b: PropMeshes.B) -> void:
	b.matte_stone = true
	b.m = MATTE

# ------------------------------------------------------------------ cloche

## Beffroi : deux poteaux de chêne, poutre, ferrures et dalles de pied. Largeur 1,3 m, profondeur 0,5 m, hauteur 2,05 m.
static func bell_frame(b: PropMeshes.B) -> void:
	_stone(b)
	for sx in [-1.0, 1.0]:
		_blk(b, Vector3(sx * 0.58, 0.04, 0.0), Vector3(0.2, 0.04, 0.28), ST_D, 21 if sx < 0 else 22, 0.015)
		_blk(b, Vector3(sx * 0.58, 1.02, 0.0), Vector3(0.07, 0.98, 0.07), WOOD, 23 if sx < 0 else 24, 0.012, true)
		_blk(b, Vector3(sx * 0.58, 0.3, 0.14), Vector3(0.05, 0.035, 0.13), WOOD_D, 25 if sx < 0 else 26, 0.008, true)       # contrefiche
		b.rbox(Vector3(sx * 0.46, 1.72, 0.0), Vector3(0.035, 0.17, 0.035), WOOD_D, Basis(Vector3(0, 0, 1), -sx * 0.7))   # jambe de force
	_blk(b, Vector3(0, 1.98, 0.0), Vector3(0.7, 0.07, 0.08), WOOD, 27, 0.014, true)
	b.m = METAL
	for sx in [-1.0, 1.0]:
		b.box(Vector3(sx * 0.58, 1.98, 0.0), Vector3(0.09, 0.09, 0.012), IRON)         # collier de fer
		for k in 2:
			b.ellipsoid(Vector3(sx * 0.58 + (-0.03 if k == 0 else 0.03), 1.98, 0.09), Vector3(0.012, 0.012, 0.008), IRON_L, 6, 3)
	b.box(Vector3(0, 1.88, 0.0), Vector3(0.12, 0.025, 0.04), IRON)                       # chape de suspension
	b.m = MATTE

## Corps de la cloche, suspendu : le sommet est à l'origine (pivot), la lèvre à 0,68 m plus bas. `pitch` 0 grave (grande), 1 médiane, 2 aiguë (petite).
static func bell_body(b: PropMeshes.B, pitch: int) -> void:
	b.m = PropMeshes.S_BRASS
	var k: float = [1.28, 1.0, 0.76][clampi(pitch, 0, 2)]
	var prof: Array = []
	for p in [[0.0, 0.0], [0.05, 0.0], [0.07, -0.05], [0.1, -0.15], [0.13, -0.27], [0.17, -0.4], [0.215, -0.52], [0.26, -0.6], [0.3, -0.655], [0.315, -0.685], [0.295, -0.69], [0.255, -0.665], [0.0, -0.6]]:
		prof.append(Vector2(float(p[0]) * k, float(p[1]) * k))
	b.lathe(prof, 28, BRONZE, Vector3.ZERO, 0.0, 0.0, true)
	for y in [-0.2, -0.28, -0.56, -0.62]:        # nervures
		b.hoop((0.13 + (-y - 0.2) * 0.34) * k, y * k, 0.012 * k, 0.012 * k, BRONZE_D, 28)
	b.hoop(0.3 * k, -0.672 * k, 0.012 * k, 0.014 * k, BRONZE_D, 28)
	b.hoop(0.035 * k, 0.025, 0.04, 0.012, IRON, 12)                                       # anneau de suspension
	b.ellipsoid(Vector3(0, -0.64 * k, 0), Vector3(0.045, 0.06, 0.045), IRON, 8, 5)       # battant
	b.m = MATTE

# ------------------------------------------------------------------ statue

## Chevalier de pierre sur son socle ; il tend l'épée vers l'avant (+Z) : c'est elle qui montre son orientation. Hauteur 1,75 m.
static func statue(b: PropMeshes.B) -> void:
	_stone(b)
	_blk(b, Vector3(0, 0.1, 0), Vector3(0.46, 0.1, 0.46), ST_D, 31, 0.03)
	_blk(b, Vector3(0, 0.27, 0), Vector3(0.36, 0.07, 0.36), ST, 32, 0.025)
	b.lathe([Vector2(0.0, 0.34), Vector2(0.27, 0.34), Vector2(0.3, 0.42), Vector2(0.25, 0.9), Vector2(0.0, 0.9)], 16, ST, Vector3.ZERO, 0.0, 0.0, true)
	for k in 5:        # plis de la jupe
		var a := TAU * float(k) / 5.0 + 0.3
		b.frustum(Vector3(sin(a) * 0.14, 0.36, cos(a) * 0.14), Vector3(sin(a) * 0.2, 0.88, cos(a) * 0.2), 0.02, 0.012, 5, B.sh(ST, 0.86), false)
	b.ellipsoid(Vector3(0, 1.12, 0), Vector3(0.24, 0.3, 0.17), ST_L, 14, 9)           # cuirasse
	b.box(Vector3(0, 0.93, 0.0), Vector3(0.23, 0.035, 0.17), ST_D)                     # ceinture
	for sx in [-1.0, 1.0]:
		b.ellipsoid(Vector3(sx * 0.28, 1.33, 0), Vector3(0.11, 0.08, 0.1), ST, 10, 6)  # épaulières
	b.ellipsoid(Vector3(0, 1.45, 0), Vector3(0.07, 0.05, 0.07), ST_D, 8, 4)            # gorgerin
	b.ellipsoid(Vector3(0, 1.58, 0.0), Vector3(0.105, 0.125, 0.115), ST, 12, 8)        # heaume
	b.box(Vector3(0, 1.58, 0.1), Vector3(0.07, 0.012, 0.02), B.sh(ST_D, 0.4))          # fente de la visière
	b.box(Vector3(0, 1.545, 0.105), Vector3(0.012, 0.045, 0.012), B.sh(ST_D, 0.5))
	b.frustum(Vector3(0, 1.7, -0.02), Vector3(0, 1.8, -0.12), 0.012, 0.03, 6, ST_D, false)       # cimier
	# bras droit tendu, épée pointée vers l'avant
	b.frustum(Vector3(0.28, 1.3, 0.0), Vector3(0.32, 1.22, 0.38), 0.055, 0.045, 8, ST, false)
	b.ellipsoid(Vector3(0.32, 1.22, 0.4), Vector3(0.05, 0.05, 0.05), ST_L, 8, 5)
	b.box(Vector3(0.32, 1.22, 0.42), Vector3(0.06, 0.012, 0.012), ST_D)                # garde
	b.box(Vector3(0.32, 1.22, 0.86), Vector3(0.03, 0.007, 0.42), ST_L)                 # lame
	b.tri_flat(Vector3(0.29, 1.2235, 1.28), Vector3(0.35, 1.2235, 1.28), Vector3(0.32, 1.2235, 1.4), Vector3(0, 1, 0), ST_L, ST_L, ST_L)
	b.tri_flat(Vector3(0.29, 1.2205, 1.28), Vector3(0.35, 1.2205, 1.28), Vector3(0.32, 1.2205, 1.4), Vector3(0, -1, 0), ST_L, ST_L, ST_L)
	# bras gauche le long du corps, bouclier
	b.frustum(Vector3(-0.28, 1.3, 0.0), Vector3(-0.3, 0.98, 0.1), 0.05, 0.045, 8, ST, false)
	b.ellipsoid(Vector3(-0.32, 1.0, 0.12), Vector3(0.28, 0.4, 0.06), B.sh(ST, 0.92), 12, 8)
	b.ellipsoid(Vector3(-0.32, 1.0, 0.17), Vector3(0.06, 0.06, 0.03), ST_D, 8, 4)
	# cape dans le dos
	b.box(Vector3(0, 1.0, -0.2), Vector3(0.22, 0.42, 0.025), B.sh(ST, 0.88))
	b.matte_stone = true

# ------------------------------------------------------------------ dalle à rune

## Cadre de pierre de la dalle (fixe) : 1,6 m de côté.
static func plate_frame(b: PropMeshes.B) -> void:
	_stone(b)
	_blk(b, Vector3(0, 0.02, 0.73), Vector3(0.8, 0.02, 0.07), ST_D, 41, 0.01)
	_blk(b, Vector3(0, 0.02, -0.73), Vector3(0.8, 0.02, 0.07), ST_D, 42, 0.01)
	_blk(b, Vector3(0.73, 0.02, 0.0), Vector3(0.07, 0.02, 0.66), ST_D, 43, 0.01)
	_blk(b, Vector3(-0.73, 0.02, 0.0), Vector3(0.07, 0.02, 0.66), ST_D, 44, 0.01)
	b.box(Vector3(0, 0.0015, 0.0), Vector3(0.68, 0.0015, 0.68), Color("17120d"))      # fond du puits

## Dalle mobile gravée de la rune `symbol` (0..5, les mêmes que les énigmes de piège) : l'enfoncer la descend de 3 cm. Les traits brillent faiblement.
static func plate_slab(b: PropMeshes.B, symbol: int) -> void:
	_stone(b)
	_blk(b, Vector3(0, 0.035, 0), Vector3(0.64, 0.035, 0.64), ST, 51 + symbol, 0.025)
	_blk(b, Vector3(0, 0.0725, 0), Vector3(0.58, 0.0025, 0.58), B.sh(ST, 0.9), 60, 0.004)
	b.m = GLOW
	var rune: Array = TrapPuzzle.RUNES[clampi(symbol, 0, TrapPuzzle.RUNES.size() - 1)]
	var sc := 0.42
	for stroke in rune:
		for i in range((stroke as Array).size() - 1):
			var a: Vector2 = stroke[i]
			var c: Vector2 = stroke[i + 1]
			var pa := Vector3(a.x * sc, 0.0752, a.y * sc)
			var pc := Vector3(c.x * sc, 0.0752, c.y * sc)
			var d := pc - pa
			var ln := d.length()
			var yaw := atan2(d.x, d.z)
			b.rbox((pa + pc) * 0.5, Vector3(0.022, 0.0012, ln * 0.5 + 0.012), RUNE_COL, Basis(Vector3.UP, yaw))
	b.m = MATTE

# ------------------------------------------------------------------ cage et prisonnier

## Cage de fer sur socle de pierre (1,1 × 0,9 m, 1,85 m de haut) ; la face avant (+Z) reste ouverte : la porte est un modèle à part (`cage_door`).
static func cage(b: PropMeshes.B) -> void:
	_stone(b)
	_blk(b, Vector3(0, 0.07, 0.0), Vector3(0.62, 0.07, 0.52), ST_D, 61, 0.025)
	b.m = METAL
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.frustum(Vector3(sx * 0.5, 0.14, sz * 0.4), Vector3(sx * 0.5, 1.75, sz * 0.4), 0.03, 0.03, 8, IRON, true)
			b.ellipsoid(Vector3(sx * 0.5, 1.78, sz * 0.4), Vector3(0.04, 0.04, 0.04), IRON_L, 8, 5)
	for k in 9:       # barreaux latéraux et du fond
		var x := -0.4 + 0.1 * float(k)
		b.frustum(Vector3(x, 0.14, -0.4), Vector3(x, 1.75, -0.4), 0.012, 0.012, 5, IRON, false)
	for k in 7:
		var z := -0.3 + 0.1 * float(k)
		for sx in [-1.0, 1.0]:
			b.frustum(Vector3(sx * 0.5, 0.14, z), Vector3(sx * 0.5, 1.75, z), 0.012, 0.012, 5, IRON, false)
	for y in [0.3, 0.95, 1.7]:
		b.box(Vector3(0, y, -0.4), Vector3(0.5, 0.014, 0.014), IRON_L)
		for sx in [-1.0, 1.0]:
			b.box(Vector3(sx * 0.5, y, 0.0), Vector3(0.014, 0.014, 0.4), IRON_L)
	b.box(Vector3(0, 1.74, 0.4), Vector3(0.5, 0.016, 0.016), IRON_L)               # linteau de la porte
	b.lathe([Vector2(0.0, 1.76), Vector2(0.62, 1.76), Vector2(0.5, 1.95), Vector2(0.0, 2.1)], 4, IRON, Vector3.ZERO, 0.0, 0.0, false, 1.0, 0.82)
	b.m = MATTE

## Porte de la cage : pivot sur son bord gauche (origine), 1,0 m de large ; s'ouvre en tournant autour de Y.
static func cage_door(b: PropMeshes.B) -> void:
	b.m = METAL
	for x in [0.0, 1.0]:
		b.frustum(Vector3(x, 0.14, 0), Vector3(x, 1.72, 0), 0.022, 0.022, 6, IRON, true)
	for k in 9:
		b.frustum(Vector3(0.1 + 0.1 * float(k), 0.16, 0), Vector3(0.1 + 0.1 * float(k), 1.72, 0), 0.011, 0.011, 5, IRON, false)
	for y in [0.2, 0.9, 1.66]:
		b.box(Vector3(0.5, y, 0), Vector3(0.5, 0.014, 0.014), IRON_L)
	b.box(Vector3(0.9, 0.95, 0.03), Vector3(0.05, 0.07, 0.025), IRON_L)           # serrure
	b.ellipsoid(Vector3(0.9, 0.95, 0.06), Vector3(0.018, 0.018, 0.012), BRONZE, 6, 4)
	b.m = MATTE

## Prisonnier : silhouette voûtée sous un manteau à capuche, assise (0,95 m), mains enchaînées. Il est enfermé dans la cage (derrière les barreaux).
static func prisoner(b: PropMeshes.B) -> void:
	b.m = MATTE
	b.lathe([Vector2(0.0, 0.14), Vector2(0.32, 0.14), Vector2(0.34, 0.3), Vector2(0.27, 0.6), Vector2(0.17, 0.82), Vector2(0.0, 0.88)], 14, CLOTH, Vector3(0, 0, -0.05), 0.0, 0.08, true, 1.0, 0.85)
	b.ellipsoid(Vector3(0, 0.98, 0.0), Vector3(0.1, 0.115, 0.11), SKIN, 10, 7)
	b.lathe([Vector2(0.0, 0.88), Vector2(0.15, 0.88), Vector2(0.17, 1.0), Vector2(0.1, 1.1), Vector2(0.0, 1.12)], 12, B.sh(CLOTH, 0.85), Vector3(0, 0, -0.02), 0.0, 0.0, true)
	b.box(Vector3(0, 0.99, 0.095), Vector3(0.06, 0.014, 0.012), Color("2a1e14"))
	b.ellipsoid(Vector3(-0.2, 0.52, 0.2), Vector3(0.05, 0.04, 0.06), SKIN, 8, 5)       # mains
	b.ellipsoid(Vector3(0.2, 0.52, 0.2), Vector3(0.05, 0.04, 0.06), SKIN, 8, 5)
	b.m = METAL
	for sx in [-1.0, 1.0]:
		b.hoop(0.04, 0.5, 0.01, 0.008, IRON, 8)
		for k in 5:       # chaîne jusqu'au barreau du fond
			b.rbox(Vector3(sx * (0.2 + 0.03 * float(k)), 0.52 - 0.02 * float(k), 0.12 - 0.12 * float(k) / 5.0 - 0.0), Vector3(0.012, 0.018, 0.012), IRON_L, Basis(Vector3.UP, 0.4 * float(k)))
	b.m = MATTE

# ------------------------------------------------------------------ balance

## Socle de la balance : piédestal de pierre et montant de fer (2,0 m).
static func scale_base(b: PropMeshes.B) -> void:
	_stone(b)
	_blk(b, Vector3(0, 0.09, 0), Vector3(0.45, 0.09, 0.3), ST_D, 71, 0.03)
	_blk(b, Vector3(0, 0.5, 0), Vector3(0.18, 0.32, 0.14), ST, 72, 0.02)
	b.m = METAL
	b.frustum(Vector3(0, 0.8, 0), Vector3(0, 1.74, 0), 0.038, 0.028, 10, IRON, true)
	b.ellipsoid(Vector3(0, 1.78, 0), Vector3(0.07, 0.07, 0.07), BRONZE, 10, 6)
	b.m = MATTE

## Fléau (origine = pivot, longueur 1,4 m) et crochets d'extrémité.
static func scale_beam(b: PropMeshes.B) -> void:
	b.m = PropMeshes.S_BRASS
	b.box(Vector3(0, 0, 0), Vector3(0.7, 0.025, 0.02), IRON_L)
	b.rbox(Vector3(0, 0.09, 0), Vector3(0.012, 0.09, 0.012), IRON, Basis.IDENTITY)
	b.ellipsoid(Vector3(0, 0.19, 0), Vector3(0.025, 0.025, 0.025), BRONZE, 8, 5)
	for sx in [-1.0, 1.0]:
		b.ellipsoid(Vector3(sx * 0.7, 0.0, 0), Vector3(0.032, 0.032, 0.032), BRONZE, 8, 5)
		b.hoop(0.026, -0.03, 0.01, 0.007, IRON, 8)
	b.m = MATTE

## Plateau : l'origine est le crochet, trois chaînes descendent à la coupelle (0,6 m plus bas).
static func scale_pan(b: PropMeshes.B) -> void:
	b.m = PropMeshes.S_BRASS
	for k in 3:
		var a := TAU * float(k) / 3.0
		b.frustum(Vector3(0, 0, 0), Vector3(sin(a) * 0.26, -0.58, cos(a) * 0.26), 0.006, 0.006, 4, IRON, false)
	b.lathe([Vector2(0.0, -0.63), Vector2(0.18, -0.63), Vector2(0.3, -0.58), Vector2(0.31, -0.57), Vector2(0.28, -0.57), Vector2(0.0, -0.6)], 18, BRONZE, Vector3.ZERO, 0.0, 0.0, true)
	b.hoop(0.3, -0.575, 0.01, 0.008, BRONZE_D, 18)
	b.m = MATTE

# ------------------------------------------------------------------ plaque gravée et mur fissuré

## Tablette de pierre scellée au mur (0,95 × 0,72 m, centre à 1,5 m) : cadre, rivets, lignes de texte gravées. `seed` varie la gravure.
static func plaque(b: PropMeshes.B, seed: int) -> void:
	_stone(b)
	_blk(b, Vector3(0, 1.5, 0.045), Vector3(0.475, 0.36, 0.045), ST, 81, 0.02)
	_blk(b, Vector3(0, 1.5, 0.095), Vector3(0.41, 0.3, 0.008), B.sh(ST, 0.86), 82, 0.004)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			b.m = METAL
			b.ellipsoid(Vector3(sx * 0.43, 1.5 + sy * 0.32, 0.092), Vector3(0.017, 0.017, 0.012), BRONZE, 6, 3)
	b.m = MATTE
	var dark := B.sh(ST_D, 0.5)
	for row in 5:
		var y := 1.5 + 0.2 - 0.095 * float(row)
		var x0 := -0.34
		while x0 < 0.3:
			var w := 0.04 + 0.1 * B.h(row * 11 + int(x0 * 100.0), seed, 5)
			if x0 + w > 0.34:
				break
			b.box(Vector3(x0 + w * 0.5, y, 0.1045), Vector3(w * 0.5, 0.011, 0.0012), dark)
			x0 += w + 0.035

## Fissure dans le mur (origine au pied du mur, Z = 0) : enduit éclaté et lézardes sombres sur 1,5 × 2,3 m.
static func crack(b: PropMeshes.B) -> void:
	_stone(b)
	b.box(Vector3(0, 1.15, 0.006), Vector3(0.75, 1.1, 0.006), Color("8c8478"))
	var dark := Color("120e0a")
	var pts := [Vector2(0.0, 2.2), Vector2(0.06, 1.9), Vector2(-0.08, 1.6), Vector2(0.05, 1.3), Vector2(-0.06, 1.0), Vector2(0.08, 0.7), Vector2(-0.04, 0.4), Vector2(0.0, 0.05)]
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var c: Vector2 = pts[i + 1]
		var d := c - a
		b.rbox(Vector3((a.x + c.x) * 0.5, (a.y + c.y) * 0.5, 0.016), Vector3(0.016, d.length() * 0.5 + 0.01, 0.006), dark, Basis(Vector3(0, 0, 1), -atan2(d.x, d.y) + 0.0))
	for br in [[1.7, 0.5, 0.42], [1.2, -0.55, -0.38], [0.8, 0.45, 0.3], [1.45, -0.4, -0.5]]:       # lézardes secondaires
		var y0: float = br[0]
		var x1: float = br[1]
		var x0 := -0.02 if x1 < 0.0 else 0.02
		var a2 := Vector2(x0, y0)
		var c2 := Vector2(x1, y0 + float(br[2]))
		var d2 := c2 - a2
		b.rbox(Vector3((a2.x + c2.x) * 0.5, (a2.y + c2.y) * 0.5, 0.016), Vector3(0.011, d2.length() * 0.5, 0.005), dark, Basis(Vector3(0, 0, 1), -atan2(d2.x, d2.y)))
	for k in 6:        # éclats d'enduit au pied
		b.box(Vector3(-0.5 + 0.2 * float(k), 0.025, 0.12 + 0.1 * B.h(k, 3, 9)), Vector3(0.03 + 0.02 * B.h(k, 4, 9), 0.02, 0.03), Color("8c8478"))

## Brèche ouverte une fois le mur brisé : trou sombre aux bords de moellons épars et tas de gravats au pied.
static func crack_open(b: PropMeshes.B) -> void:
	_stone(b)
	b.box(Vector3(0, 1.0, 0.004), Vector3(0.55, 1.0, 0.004), Color("0c0907"))
	for k in 14:
		var a := TAU * float(k) / 14.0
		var rx := 0.58 + 0.08 * B.h(k, 1, 33)
		var ry := 1.02 + 0.1 * B.h(k, 2, 33)
		var p := Vector3(sin(a) * rx, 1.0 + cos(a) * ry, 0.03)
		b.rbox(p, Vector3(0.09 + 0.05 * B.h(k, 3, 33), 0.07 + 0.04 * B.h(k, 4, 33), 0.05), B.jit(ST, 0.1, k), Basis(Vector3(0, 0, 1), B.h(k, 5, 33) * 3.0))
	for k in 12:
		var ang := B.h(k, 6, 33) * TAU
		var r := 0.2 + 0.7 * B.h(k, 7, 33)
		b.rock(Vector3(sin(ang) * r, 0.1 + 0.07 * B.h(k, 8, 33), 0.3 + cos(ang) * 0.4 * r), Vector3(0.1 + 0.09 * B.h(k, 9, 33), 0.09, 0.1 + 0.07 * B.h(k, 10, 33)), k, B.jit(ST_D, 0.12, k))

# ------------------------------------------------------------------ pont de planches (fosse franchie)

static func planks(b: PropMeshes.B) -> void:
	b.m = MATTE
	for k in 7:
		_blk(b, Vector3(-0.9 + 0.3 * float(k), 0.0, 0.0), Vector3(0.14, 0.03, 0.62), B.jit(WOOD, 0.1, k), 91 + k, 0.008)
	for sz in [-1.0, 1.0]:
		b.m = MATTE
		b.frustum(Vector3(-1.0, 0.03, sz * 0.66), Vector3(1.0, 0.03, sz * 0.66), 0.03, 0.03, 6, Color("a08a58"), false)
