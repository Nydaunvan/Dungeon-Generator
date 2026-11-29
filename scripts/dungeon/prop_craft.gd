class_name PropCraft
extends RefCounted
## Accessoires de salle refaits, lot 3 (Atlas Noir) : bibliothèque (corps à montants, corniche, plinthe, planches à rebord, livres à nerfs et dorures,
## rouleaux, crâne, flacon), épée et bouclier muraux (rond à planches peintes ou en amande), vaisselle (assiettes, gobelets, pichets, pain, fromage),
## ossements (os longs, côtes, bassin) et chaînes murales (platine rivetée, maillons torsadés, menottes), étal du marché (comptoir à planches, auvent rayé festonné, corbeilles, lanterne).
## Mêmes noms, variantes et encombrements que les anciens modèles de `PropMeshes` : placement, graines et sauvegardes ne changent pas.

const MATTE := 0
const METAL := 1
const GLOW := 2
const WOOD := Color("7a5430")
const OAK := Color("8a6238")
const DARK := Color("3f2a15")
const IRON := Color("3a3a40")
const IRON_L := Color("5a5a62")
const STEEL := Color("c4c8d0")
const BRASS := Color("b08a30")
const GOLD := Color("d9aa3a")
const BONE := Color("e2dac2")
const BONE_D := Color("b8ae92")
const RED := Color("8a2a2a")
const CREAM := Color("d8c9a0")
const PAGE := Color("d9cba2")

static func _sb(b: PropMeshes.B, ctr: Vector3, hs: Vector3, col: Color, seedv: int, bev := 0.006) -> void:
	b.m = PropMeshes.S_WOOD
	PropGothic.bbox(b, ctr, hs, minf(bev, 0.45 * minf(hs.x, minf(hs.y, hs.z))), col, seedv, 0.003)

# ------------------------------------------------------------------ bibliothèque

const BOOK_PAL := [Color("7a2a2a"), Color("2a4a6a"), Color("3a5a2a"), Color("6a4a22"), Color("4a2a5a"), Color("8a6a2a"), Color("2f2f36"), Color("7a3a1a"), Color("224a48"), Color("5a1f33")]

## Livre HD : bloc de pages en papier, dos bombé et plats en cuir grené, nerfs en relief, coins et filets de laiton, étiquette de titre aux lignes de texte, signet.
static func _book(b: PropMeshes.B, x: float, y: float, bw: float, bh: float, bd: float, col: Color, k: int, lean: float) -> void:
	var o := b.push(Transform3D(Basis(Vector3(0, 0, 1), lean), Vector3(x + bw * 0.5, y, 0.02)))
	var zf := bd * 0.5          # face du dos (vers +Z)
	b.m = PropMeshes.S_PAPER
	b.box(Vector3(0, bh * 0.5, -0.004), Vector3(bw * 0.5 - 0.003, bh * 0.5 - 0.006, bd * 0.5 - 0.014), PAGE)                  # bloc de pages
	for j in 3:        # feuillets en relief sur la tranche de tête (lignes plus claires)
		b.box(Vector3(0, bh - 0.0065, -0.004 + (float(j) - 1.0) * bd * 0.18), Vector3(bw * 0.5 - 0.004, 0.0008, 0.002), B.sh(PAGE, 1.06))
	b.m = PropMeshes.S_LEATHER
	b.lathe([Vector2(0.0, 0.002), Vector2(bw * 0.5, 0.002), Vector2(bw * 0.5, bh - 0.002), Vector2(0.0, bh - 0.002)], 12, col, Vector3(0, 0, zf - 0.012), 0.0, 0.0, true, 1.0, 0.34)      # dos bombé
	b.box(Vector3(0, 0.0035, -0.002), Vector3(bw * 0.5, 0.0035, zf - 0.002), B.sh(col, 0.78))                              # plat inférieur
	b.box(Vector3(0, bh - 0.0035, -0.002), Vector3(bw * 0.5, 0.0035, zf - 0.002), B.sh(col, 0.84))                         # plat supérieur
	b.box(Vector3(-bw * 0.5 + 0.0015, bh * 0.5, -zf + 0.012), Vector3(0.0015, bh * 0.5, 0.004), B.sh(col, 0.7))              # charnière arrière
	var nerfs := 2 + int(B.h(k, 4, 71) * 3.0)
	if bw > 0.04:
		for j in nerfs:            # nerfs en relief sur le dos
			var ny := bh * (0.14 + 0.72 * float(j) / float(maxi(1, nerfs - 1)))
			b.box(Vector3(0, ny, zf + 0.0075), Vector3(bw * 0.5 + 0.0006, 0.0038, 0.0032), B.sh(col, 0.9))
	var style := int(B.h(k, 3, 71) * 4.0)
	b.m = PropMeshes.S_BRASS
	if style == 0:       # filets dorés sur chaque nerf
		for j in nerfs:
			var ny := bh * (0.14 + 0.72 * float(j) / float(maxi(1, nerfs - 1)))
			b.box(Vector3(0, ny, zf + 0.0107), Vector3(bw * 0.5 - 0.001, 0.0011, 0.0006), GOLD)
	elif style == 1:     # bandes de tête et de pied et petit fleuron
		b.box(Vector3(0, bh - 0.03, zf + 0.0082), Vector3(bw * 0.5, 0.003, 0.0012), GOLD)
		b.box(Vector3(0, 0.03, zf + 0.0082), Vector3(bw * 0.5, 0.003, 0.0012), GOLD)
		var fo := b.push(Transform3D(Basis(Vector3(0, 0, 1), PI * 0.25), Vector3(0, bh * 0.5, zf + 0.0088)))
		b.box(Vector3.ZERO, Vector3(minf(0.012, bw * 0.28), minf(0.012, bw * 0.28), 0.0008), GOLD)
		b.xf = fo
	if bh > 0.32 and bw > 0.05:      # coins de laiton sur les grands volumes
		for sy in [0.012, bh - 0.012]:
			b.box(Vector3(0, sy, zf + 0.0075), Vector3(bw * 0.5 + 0.001, 0.009, 0.0032), BRASS)
	if style >= 2 and bw > 0.04:     # étiquette de titre : cartouche en papier, deux lignes d'écriture
		b.m = PropMeshes.S_PAPER
		b.box(Vector3(0, bh * 0.62, zf + 0.0086), Vector3(bw * 0.5 - 0.008, bh * 0.1, 0.0009), CREAM)
		b.m = PropMeshes.MATTE
		b.box(Vector3(0, bh * 0.62 + bh * 0.04, zf + 0.0097), Vector3(bw * 0.5 - 0.014, 0.0012, 0.0004), DARK)
		b.box(Vector3(0, bh * 0.62 - bh * 0.035, zf + 0.0097), Vector3(bw * 0.5 - 0.02 - 0.004 * B.h(k, 6, 72), 0.0012, 0.0004), DARK)
	if B.h(k, 9, 73) < 0.14:         # signet de soie qui dépasse de la tranche
		b.m = PropMeshes.S_LEATHER
		b.box(Vector3(bw * 0.18, bh + 0.012, zf - 0.03), Vector3(0.004, 0.022, 0.0016), B.sh(RED, 1.2))
	b.xf = o

const B := PropMeshes.B

static func bookshelf(b: PropMeshes.B, v: int) -> void:
	var w := 1.7
	var d := 0.4
	var hh := 2.5
	b.m = PropMeshes.S_WOOD
	for k in 4:      # fond à planches verticales
		b.box(Vector3(-w * 0.5 + 0.17 + float(k) * (w - 0.34) / 3.0, hh * 0.5, -d * 0.5 + 0.02), Vector3((w - 0.34) / 6.0 - 0.002, hh * 0.5 - 0.02, 0.015), B.sh(Color("2e1e0f"), 0.9 + 0.2 * B.h(k, v, 80)))
	for sx in [-1.0, 1.0]:
		_sb(b, Vector3(sx * (w * 0.5 - 0.04), hh * 0.5, 0.0), Vector3(0.04, hh * 0.5, d * 0.5), PropGothic.W_D, 41 if sx < 0.0 else 42, 0.008)
		b.box(Vector3(sx * (w * 0.5 - 0.0795), hh * 0.5, d * 0.5 - 0.01), Vector3(0.002, hh * 0.5 - 0.1, 0.012), PropGothic.W_G)
	_sb(b, Vector3(0, 0.07, 0.015), Vector3(w * 0.5 + 0.015, 0.07, d * 0.5 + 0.015), PropGothic.W_B, 43, 0.012)           # plinthe
	_sb(b, Vector3(0, hh - 0.07, 0.012), Vector3(w * 0.5 + 0.02, 0.07, d * 0.5 + 0.02), PropGothic.W_A, 44, 0.01)          # frise
	_sb(b, Vector3(0, hh + 0.012, 0.0), Vector3(w * 0.5 + 0.06, 0.02, d * 0.5 + 0.06), PropGothic.W_G, 45, 0.008)          # corniche
	_sb(b, Vector3(0, hh - 0.016, 0.0), Vector3(w * 0.5 + 0.035, 0.014, d * 0.5 + 0.035), PropGothic.W_B, 46, 0.006)
	for k in 7:      # denticules sous la corniche
		b.box(Vector3(-w * 0.45 + k * w * 0.15, hh - 0.04, d * 0.5 + 0.034), Vector3(0.025, 0.018, 0.006), PropGothic.W_D)
	for k in 15:     # oves et fers de lance sur la doucine de la corniche
		var ox := -w * 0.5 - 0.04 + (w + 0.08) * float(k) / 14.0
		b.ellipsoid(Vector3(ox, hh - 0.0145, d * 0.5 + 0.038), Vector3(0.017, 0.011, 0.008), B.sh(PropGothic.W_G, 0.92), 8, 5)
	for sx in [-1.0, 1.0]:      # montants cannelés : trois rainures sombres et chapiteau
		for k in 3:
			b.box(Vector3(sx * (w * 0.5 - 0.04) + (float(k) - 1.0) * 0.019, hh * 0.5 + 0.02, d * 0.5 + 0.0012), Vector3(0.004, hh * 0.5 - 0.17, 0.0012), PropGothic.W_D)
		_sb(b, Vector3(sx * (w * 0.5 - 0.04), hh - 0.135, d * 0.5 + 0.004), Vector3(0.05, 0.02, 0.012), PropGothic.W_G, 47 if sx < 0.0 else 48, 0.005)
		for fz in [-1.0, 1.0]:      # pieds en boule sous la plinthe
			b.ellipsoid(Vector3(sx * (w * 0.5 - 0.06), 0.018, fz * (d * 0.5 - 0.05)), Vector3(0.035, 0.022, 0.035), PropGothic.W_D, 10, 6)
	var levels := [0.16, 0.7, 1.24, 1.78]
	for li in levels.size():
		var y: float = levels[li]
		_sb(b, Vector3(0, y - 0.022, 0.0), Vector3(w * 0.5 - 0.075, 0.022, d * 0.5 - 0.004), PropGothic.W_A, 50 + li, 0.005)
		b.m = PropMeshes.S_WOOD
		b.box(Vector3(0, y - 0.022, d * 0.5 + 0.0), Vector3(w * 0.5 - 0.075, 0.012, 0.006), PropGothic.W_G)               # rebord clair
		b.frustum(Vector3(-w * 0.5 + 0.08, y - 0.006, d * 0.5 + 0.0045), Vector3(w * 0.5 - 0.08, y - 0.006, d * 0.5 + 0.0045), 0.0048, 0.0048, 6, B.sh(PropGothic.W_G, 1.1), false)      # petit jonc au bord de la planche
		var x := -w * 0.5 + 0.1
		var idx := v * 100 + li * 20
		var limit := w * 0.5 - 0.1
		var orn_done := false
		while x < limit - 0.04:
			idx += 1
			var r := B.h(idx, v, li)
			if r < 0.07 and x < limit - 0.45:
				var hy := 0.0
				var nbk := 2 + int(B.h(idx, 1, 5) * 3.0)
				for k in nbk:
					var bw := 0.3 + B.h(idx, k, 4) * 0.08
					var o := b.push(Transform3D(Basis(Vector3.UP, (B.h(idx, k, 6) - 0.5) * 0.18), Vector3(x + 0.19, y + hy, 0.0)))
					var col: Color = B.jit(BOOK_PAL[(idx + k) % BOOK_PAL.size()], 0.15, idx + k)
					b.box(Vector3(0, 0.022, 0), Vector3(bw * 0.5, 0.022, 0.12), PAGE)
					b.box(Vector3(0, 0.003, 0), Vector3(bw * 0.5 + 0.004, 0.004, 0.123), col)
					b.box(Vector3(0, 0.041, 0), Vector3(bw * 0.5 + 0.004, 0.004, 0.123), col)
					b.box(Vector3(-bw * 0.5 - 0.002, 0.022, 0.0), Vector3(0.005, 0.021, 0.123), B.sh(col, 1.1))
					b.xf = o
					hy += 0.046
				if not orn_done and (li + v) % 2 == 1:
					orn_done = true
					_ornament(b, Vector3(x + 0.19, y + hy, 0.0), idx, v)
				x += 0.4
				continue
			if r > 0.93:
				if not orn_done and B.h(idx, 8, 9) < 0.7:
					orn_done = true
					_ornament(b, Vector3(x + 0.07, y, 0.02), idx, v)
				x += 0.14
				continue
			var bw := 0.035 + B.h(idx, 2, 3) * 0.05
			var bh := 0.26 + B.h(idx, 5, 3) * 0.19
			var bd := 0.2 + B.h(idx, 6, 3) * 0.09
			var col: Color = B.jit(BOOK_PAL[int(B.h(idx, 7, 3) * float(BOOK_PAL.size())) % BOOK_PAL.size()], 0.2, idx)
			var lean := 0.0
			if B.h(idx, 9, 3) < 0.08:
				lean = 0.22
			_book(b, x, y, bw, bh, bd, col, idx, lean)
			x += bw + (0.0 if lean == 0.0 else 0.04)
	b.m = MATTE

static func _ornament(b: PropMeshes.B, p: Vector3, idx: int, v: int) -> void:
	var k := int(B.h(idx, v, 77) * 4.0)
	match k:
		0:       # crâne
			PropRustic.skull(b, p + Vector3(0, 0.0, 0.0), 0.0 + B.h(idx, 1, 78) * 0.6 - 0.3)
		1:       # flacon bleu
			b.lathe([Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.06, 0.07), Vector2(0.025, 0.13), Vector2(0.022, 0.19), Vector2(0.0, 0.19)], 10, Color("2a5a7a"), p, 0.0, 0.0, true)
			b.m = MATTE
			b.lathe([Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.024, 0.03), Vector2(0.0, 0.03)], 8, Color("a08a58"), p + Vector3(0, 0.19, 0))
		2:       # rouleaux de parchemin
			for j in 3:
				var z := -0.08 + 0.08 * float(j)
				b.m = PropMeshes.S_PAPER
				b.frustum(p + Vector3(-0.1, 0.045, z), p + Vector3(0.1, 0.045, z), 0.04, 0.04, 14, B.jit(Color("cdbd90"), 0.1, j + idx), true)
				b.m = PropMeshes.S_LEATHER
				b.frustum(p + Vector3(-0.045, 0.045, z), p + Vector3(-0.025, 0.045, z), 0.043, 0.043, 12, RED, false)
			b.m = PropMeshes.MATTE
		_:       # bougie fichée dans une soucoupe
			b.m = PropMeshes.S_BRASS
			b.lathe([Vector2(0.0, 0.0), Vector2(0.07, 0.0), Vector2(0.075, 0.012), Vector2(0.06, 0.016), Vector2(0.0, 0.008)], 24, BRASS, p, 0.0, 0.0, true)
			b.m = PropMeshes.S_WAX
			b.lathe([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.0245, 0.15), Vector2(0.02, 0.158), Vector2(0.0, 0.152)], 20, Color("eee3c4"), p + Vector3(0, 0.01, 0), 0.0, 0.05, true)
			b.m = PropMeshes.MATTE
			b.box(p + Vector3(0, 0.172, 0), Vector3(0.0018, 0.012, 0.0018), Color("1a1410"))
			b.m = PropMeshes.MATTE

# ------------------------------------------------------------------ épée et boucliers

## Épée : pommeau, fusée cordée, garde à quillons recourbés, lame à gouttière et pointe. Origine au pommeau, lame vers +Y, face vers +Z.
static func sword(b: PropMeshes.B, ln: float, blade := STEEL) -> void:
	b.m = METAL
	b.ellipsoid(Vector3(0, 0.014, 0), Vector3(0.026, 0.022, 0.026), BRASS, 8, 5)
	b.m = MATTE
	b.frustum(Vector3(0, 0.03, 0), Vector3(0, 0.2, 0), 0.015, 0.014, 8, Color("2a1c12"), false)
	for k in 6:
		b.hoop(0.0165, 0.045 + 0.027 * float(k), 0.006, 0.002, Color("6a5030"), 8)
	b.m = METAL
	b.box(Vector3(0, 0.214, 0), Vector3(0.012, 0.014, 0.012), BRASS)
	for sx in [-1.0, 1.0]:
		b.box(Vector3(sx * 0.06, 0.218, 0), Vector3(0.05, 0.009, 0.011), BRASS)
		b.ellipsoid(Vector3(sx * 0.115, 0.226, 0), Vector3(0.012, 0.016, 0.012), BRASS, 6, 4)
	var y0 := 0.235
	var y1 := y0 + ln
	b.box(Vector3(0, y0 + ln * 0.5, 0.0), Vector3(0.027, ln * 0.5, 0.004), blade)
	b.box(Vector3(0, y0 + ln * 0.48, 0.0044), Vector3(0.0055, ln * 0.4, 0.0012), B.sh(blade, 0.62))      # gouttière
	b.box(Vector3(-0.0275, y0 + ln * 0.5, 0.0), Vector3(0.0012, ln * 0.5, 0.0048), B.sh(blade, 1.12))     # fil de lame
	b.box(Vector3(0.0275, y0 + ln * 0.5, 0.0), Vector3(0.0012, ln * 0.5, 0.0048), B.sh(blade, 1.12))
	b.tri_flat(Vector3(-0.0275, y1, 0.0042), Vector3(0.0275, y1, 0.0042), Vector3(0, y1 + 0.085, 0.0), Vector3(0, 0, 1), blade, blade, blade)
	b.tri_flat(Vector3(-0.0275, y1, -0.0042), Vector3(0.0275, y1, -0.0042), Vector3(0, y1 + 0.085, 0.0), Vector3(0, 0, -1), blade, blade, blade)
	b.m = MATTE

## Bouclier mural : deux épées croisées derrière ; v0 rond (planches, quartiers peints, cerclage, umbo à pointe), v1 en amande (champ bleu, croix dorée, bordure rivetée).
static func shield_wall(b: PropMeshes.B, v: int) -> void:
	for sg in [-1.0, 1.0]:
		var o := b.push(Transform3D(Basis(Vector3(0, 0, 1), sg * 0.75), Vector3(-sg * 0.42, -0.45, 0.04)))
		sword(b, 0.72)
		b.xf = o
	var o2 := b.push(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 0.07)))
	if v == 0:
		b.m = MATTE
		b.lathe([Vector2(0.0, 0.0), Vector2(0.4, 0.0), Vector2(0.4, 0.03), Vector2(0.3, 0.05), Vector2(0.16, 0.065), Vector2(0.0, 0.07)], 20, Color("6a4a2a"), Vector3.ZERO, 0.0, 0.0, false, 1.0, 1.0, Color("5a3e22"))
		# quartiers peints, en relief léger
		for q in 4:
			var col: Color = RED if q % 2 == 0 else CREAM
			var a0 := TAU * float(q) / 4.0 + 0.04
			var a1 := TAU * float(q + 1) / 4.0 - 0.04
			for s in 6:
				var t0 := lerpf(a0, a1, float(s) / 6.0)
				var t1 := lerpf(a0, a1, float(s + 1) / 6.0)
				var r0 := 0.12
				var r1 := 0.37
				var h0 := 0.0695
				var h1 := 0.038
				var A := Vector3(sin(t0) * r0, h0, cos(t0) * r0)
				var Bv := Vector3(sin(t0) * r1, h1, cos(t0) * r1)
				var C := Vector3(sin(t1) * r1, h1, cos(t1) * r1)
				var D := Vector3(sin(t1) * r0, h0, cos(t1) * r0)
				b.quad(A, Bv, C, D, Vector3.UP, B.jit(col, 0.06, q * 7 + s))
		b.m = METAL
		b.hoop(0.392, 0.018, 0.034, 0.016, IRON, 28)
		for k in 18:
			var a := TAU * float(k) / 18.0
			b.ellipsoid(Vector3(sin(a) * 0.392, 0.036, cos(a) * 0.392), Vector3(0.012, 0.008, 0.012), IRON_L, 6, 3)
		b.lathe([Vector2(0.0, 0.07), Vector2(0.105, 0.068), Vector2(0.1, 0.1), Vector2(0.06, 0.125), Vector2(0.0, 0.13)], 16, IRON_L, Vector3.ZERO, 0.0, 0.0, true)
		b.frustum(Vector3(0, 0.125, 0), Vector3(0, 0.19, 0), 0.02, 0.0, 8, IRON_L, false)
		for k in 6:
			var a := TAU * float(k) / 6.0
			b.ellipsoid(Vector3(sin(a) * 0.088, 0.088, cos(a) * 0.088), Vector3(0.011, 0.011, 0.011), BRASS, 6, 3)
		b.m = MATTE
	else:
		var cs := Color("2a4a7a")
		var csd := Color("1e3558")
		b.m = MATTE
		var top := 0.26
		var bot := -0.64
		b.box(Vector3(0, 0.08, 0.075), Vector3(0.34, 0.18, 0.022), cs)
		b.tri_flat(Vector3(-0.34, -0.1, 0.097), Vector3(0.34, -0.1, 0.097), Vector3(0, bot, 0.097), Vector3(0, 0, 1), cs, cs, csd)
		b.tri_flat(Vector3(-0.34, -0.1, 0.053), Vector3(0.34, -0.1, 0.053), Vector3(0, bot, 0.053), Vector3(0, 0, -1), csd, csd, csd)
		b.m = METAL
		b.box(Vector3(0, -0.12, 0.101), Vector3(0.04, 0.4, 0.004), GOLD)
		b.box(Vector3(0, 0.1, 0.101), Vector3(0.26, 0.04, 0.004), GOLD)
		for sx in [-1.0, 1.0]:
			b.box(Vector3(sx * 0.345, 0.08, 0.075), Vector3(0.014, 0.18, 0.028), IRON)
			b.rbox(Vector3(sx * 0.17, -0.37, 0.1), Vector3(0.014, 0.3, 0.014), IRON, Basis(Vector3(0, 0, 1), sx * 0.46))
			b.rbox(Vector3(sx * 0.17, -0.37, 0.054), Vector3(0.014, 0.3, 0.012), IRON, Basis(Vector3(0, 0, 1), sx * 0.46))
		b.box(Vector3(0, top, 0.075), Vector3(0.355, 0.014, 0.028), IRON)
		for k in 7:
			b.ellipsoid(Vector3(-0.3 + k * 0.1, top, 0.105), Vector3(0.011, 0.011, 0.008), IRON_L, 6, 3)
		b.ellipsoid(Vector3(0, 0.1, 0.108), Vector3(0.05, 0.05, 0.02), BRASS, 10, 5)
		b.m = MATTE
	b.xf = o2

# ------------------------------------------------------------------ vaisselle

static func _plate(b: PropMeshes.B, p: Vector3, r: float, col: Color) -> void:
	b.m = METAL
	b.lathe([Vector2(0.0, 0.0), Vector2(r * 0.55, 0.0), Vector2(r * 0.9, 0.012), Vector2(r, 0.02), Vector2(r * 0.96, 0.021), Vector2(r * 0.86, 0.014), Vector2(0.0, 0.008)], 18, col, p, 0.0, 0.0, true)
	b.m = MATTE

static func _mug(b: PropMeshes.B, p: Vector3, col: Color, tall: float) -> void:
	b.m = METAL
	b.lathe([Vector2(0.0, 0.0), Vector2(0.042, 0.0), Vector2(0.05, tall), Vector2(0.052, tall + 0.004), Vector2(0.046, tall + 0.004), Vector2(0.0, tall * 0.9)], 12, col, p, 0.0, 0.0, true)
	b.hoop(0.047, p.y + tall * 0.2, 0.004, 0.003, B.sh(col, 0.7), 12)
	b.hoop(0.049, p.y + tall * 0.75, 0.004, 0.003, B.sh(col, 0.7), 12)
	b.frustum(p + Vector3(0.052, tall * 0.8, 0), p + Vector3(0.085, tall * 0.5, 0), 0.006, 0.006, 5, B.sh(col, 0.8), false)
	b.frustum(p + Vector3(0.085, tall * 0.5, 0), p + Vector3(0.05, tall * 0.2, 0), 0.006, 0.006, 5, B.sh(col, 0.8), false)
	b.m = MATTE

## Dessus de table : assiettes d'étain, pain et fromage, gobelets de bois, pichet d'étain, bouteille verte, bol et cruche rouge.
static func tableware(b: PropMeshes.B) -> void:
	var y := 0.8
	_plate(b, Vector3(-0.55, y, -0.12), 0.15, Color("b5b5bb"))
	_plate(b, Vector3(0.7, y, 0.12), 0.15, Color("b5b5bb"))
	b.m = MATTE
	b.ellipsoid(Vector3(-0.55, y + 0.055, -0.12), Vector3(0.105, 0.05, 0.065), Color("b5783a"), 12, 6)
	for k in 3:       # entailles du pain
		b.box(Vector3(-0.6 + 0.05 * float(k), y + 0.096, -0.12), Vector3(0.016, 0.003, 0.04), Color("e0b878"))
	# fromage entamé
	b.frustum(Vector3(0.7, y + 0.021, 0.12), Vector3(0.7, y + 0.075, 0.12), 0.085, 0.085, 14, Color("e0c050"), true)
	b.tri_flat(Vector3(0.7, y + 0.021, 0.12), Vector3(0.7, y + 0.075, 0.12), Vector3(0.785, y + 0.075, 0.12), Vector3(0, 0, 1), Color("f0d878"), Color("f0d878"), Color("f0d878"))
	for k in 4:
		b.ellipsoid(Vector3(0.7 + (B.h(k, 4, 4) - 0.5) * 0.1, y + 0.076, 0.12 + (B.h(k, 5, 4) - 0.5) * 0.1), Vector3(0.012, 0.004, 0.012), Color("a88428"), 6, 3)
	_mug(b, Vector3(-1.05, y, 0.1), Color("a8a8ae"), 0.12)
	_mug(b, Vector3(0.15, y, 0.1), Color("a8a8ae"), 0.12)
	_mug(b, Vector3(1.05, y, -0.1), Color("6a4a28"), 0.1)
	# pichet d'étain
	b.m = METAL
	b.lathe([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.078, 0.1), Vector2(0.06, 0.2), Vector2(0.045, 0.24), Vector2(0.0, 0.24)], 12, Color("9a9aa2"), Vector3(-0.2, y, -0.15), 0.0, 0.0, true)
	b.hoop(0.07, y + 0.1, 0.006, 0.004, Color("7a7a82"), 12)
	b.m = MATTE
	# bouteille verte
	b.lathe([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.05, 0.14), Vector2(0.02, 0.22), Vector2(0.02, 0.3), Vector2(0.026, 0.305), Vector2(0.0, 0.305)], 10, Color("2c4a2e"), Vector3(0.45, y, -0.18), 0.0, 0.0, true)
	b.lathe([Vector2(0.0, 0.0), Vector2(0.021, 0.0), Vector2(0.021, 0.02), Vector2(0.0, 0.02)], 8, Color("8a6a40"), Vector3(0.45, y + 0.3, -0.18))
	# cruche rouge
	b.lathe([Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.075, 0.09), Vector2(0.05, 0.17), Vector2(0.03, 0.19), Vector2(0.0, 0.19)], 12, Color("8a3a2a"), Vector3(-0.85, y, -0.12), 0.0, 0.0, true)
	b.frustum(Vector3(-0.78, y + 0.15, -0.12), Vector3(-0.74, y + 0.08, -0.12), 0.01, 0.01, 5, Color("6a2a1c"), false)

# ------------------------------------------------------------------ ossements

static func _bone(b: PropMeshes.B, a: Vector3, bp: Vector3, r: float, k: int) -> void:
	var col := B.jit(BONE, 0.05, k)
	b.frustum(a, bp, r * 0.78, r * 0.78, 7, col, false)
	var dir := (bp - a).normalized()
	var side := dir.cross(Vector3.UP).normalized()
	for e in [a, bp]:
		for sd in [-1.0, 1.0]:
			b.ellipsoid(e + side * sd * r * 0.6 + dir * (0.0 if e == a else 0.0), Vector3(r * 1.1, r * 1.0, r * 1.1), col, 7, 4)

static func _rib_cage(b: PropMeshes.B, o: Vector3, yaw: float) -> void:
	var t := b.push(Transform3D(Basis(Vector3.UP, yaw), o))
	b.frustum(Vector3(0, 0.025, -0.02), Vector3(0, 0.025, 0.28), 0.014, 0.014, 6, BONE_D, false)       # colonne
	for k in 6:
		var z := 0.04 + 0.04 * float(k)
		var sc := 1.0 - 0.07 * float(k)
		for sd in [-1.0, 1.0]:
			var prev := Vector3(0, 0.03, z)
			for sgm in 6:
				var tt := float(sgm + 1) / 6.0
				var q := Vector3(sd * sin(tt * PI * 0.55) * 0.12 * sc, 0.03 + sin(tt * PI * 0.9) * 0.07 * sc, z + tt * 0.03 + (0.0 if tt < 0.6 else 0.02))
				b.frustum(prev, q, 0.0085 - 0.001 * tt, 0.0075 - 0.001 * tt, 5, BONE, false)
				prev = q
	b.xf = t

static func bones(b: PropMeshes.B, v: int) -> void:
	b.m = PropMeshes.S_BONE
	var n := 5 + v
	for i in n:
		var a := B.h(i, v, 91) * TAU
		var r := 0.05 + B.h(i, v, 92) * 0.4
		var p := Vector3(sin(a) * r, 0.025, cos(a) * r)
		var ln := 0.3 + B.h(i, v, 93) * 0.3
		var yaw := B.h(i, v, 94) * TAU
		var d := Vector3(sin(yaw), 0.0, cos(yaw)) * ln * 0.5
		_bone(b, p - d, p + d, 0.022, i + v * 9)
	PropRustic.skull(b, Vector3(0.05, 0.0, 0.0) + Vector3(0.15, 0, 0.1) * float(v), B.h(v, 4, 95) * TAU)
	if v >= 1:
		_rib_cage(b, Vector3(-0.42, 0.0, -0.25), 1.0)
		# bassin
		for sd in [-1.0, 1.0]:
			b.ellipsoid(Vector3(0.3 + sd * 0.07, 0.04, -0.34), Vector3(0.07, 0.035, 0.05), BONE_D, 8, 4)
	if v >= 2:
		_bone(b, Vector3(0.3, 0.025, 0.3), Vector3(0.6, 0.025, 0.4), 0.02, 77)

# ------------------------------------------------------------------ chaînes murales

static func _link(b: PropMeshes.B, p: Vector3, flat: bool, col: Color) -> void:
	var bs := Basis(Vector3.UP, 0.0 if flat else PI * 0.5)
	for sx in [-1.0, 1.0]:
		b.rbox(p + bs * Vector3(sx * 0.02, 0, 0), Vector3(0.0065, 0.04, 0.0065), col, bs)
	for sy in [-1.0, 1.0]:
		b.rbox(p + Vector3(0, sy * 0.037, 0), Vector3(0.0166, 0.0062, 0.0062) if flat else Vector3(0.0062, 0.0062, 0.0166), col, bs if flat else Basis.IDENTITY)

static func wall_chains(b: PropMeshes.B) -> void:
	b.m = METAL
	b.m = METAL
	PropGothic.bbox(b, Vector3(0, 0, 0.014), Vector3(0.3, 0.075, 0.014), 0.008, IRON, 61, 0.003)
	b.m = METAL
	for sx in [-0.24, -0.08, 0.08, 0.24]:
		b.ellipsoid(Vector3(sx, 0, 0.03), Vector3(0.016, 0.016, 0.01), IRON_L, 6, 3)
	for sx in [-0.27, 0.27]:
		b.ellipsoid(Vector3(sx, 0.045, 0.03), Vector3(0.011, 0.011, 0.008), IRON_L, 6, 3)
	for ci in 2:
		var x := -0.18 + 0.36 * ci
		var links := 9 + ci * 2
		b.hoop(0.012, -0.075, 0.016, 0.006, IRON_L, 8)
		for k in links:
			var y := -0.1 - k * 0.058
			_link(b, Vector3(x, y, 0.05), k % 2 == 0, IRON if k % 3 else B.sh(IRON, 1.25))
		var yb := -0.1 - links * 0.058
		# menotte : deux demi-anneaux articulés
		b.hoop(0.05, yb - 0.035, 0.012, 0.011, IRON, 14)
		b.box(Vector3(x, yb - 0.01, 0.05), Vector3(0.016, 0.014, 0.014), IRON_L)
		b.ellipsoid(Vector3(x, yb - 0.01, 0.065), Vector3(0.01, 0.01, 0.006), BRASS, 6, 3)
	b.m = MATTE

# ------------------------------------------------------------------ étal du marché

static func stall(b: PropMeshes.B) -> void:
	var stripes := 8
	var w := 2.2
	b.m = MATTE
	# comptoir : caisson à planches, traverses, plateau chanfreiné
	_sb(b, Vector3(0, 0.42, -0.1), Vector3(0.9, 0.42, 0.3), PropGothic.W_D, 71, 0.01)
	for k in 6:
		_sb(b, Vector3(-0.75 + k * 0.3, 0.42, 0.292), Vector3(0.143, 0.39, 0.014), B.jit(PropGothic.W_A if k % 2 == 0 else PropGothic.W_B, 0.1, k + 2), 72 + k, 0.004)
	_sb(b, Vector3(0, 0.05, 0.28), Vector3(0.9, 0.035, 0.03), PropGothic.W_B, 79, 0.006)
	_sb(b, Vector3(0, 0.8, 0.28), Vector3(0.9, 0.03, 0.03), PropGothic.W_B, 80, 0.006)
	for k in 5:
		_sb(b, Vector3(0, 0.868, -0.38 + 0.19 * float(k)), Vector3(0.995, 0.026, 0.092), B.jit(OAK, 0.1, k + 4), 85 + k, 0.006)
	for sx in [-1.0, 1.0]:
		b.box(Vector3(sx * 0.75, 0.9, 0.3), Vector3(0.012, 0.02, 0.012), PropGothic.W_D)
	# montants, traverses et auvent rayé festonné
	for sx in [-1.0, 1.0]:
		_sb(b, Vector3(sx * 1.0, 1.05, 0.42), Vector3(0.04, 1.05, 0.04), PropGothic.W_B, 90 if sx < 0.0 else 91, 0.006)
		_sb(b, Vector3(sx * 1.0, 1.15, -0.3), Vector3(0.04, 1.15, 0.04), PropGothic.W_B, 92 if sx < 0.0 else 93, 0.006)
		_sb(b, Vector3(sx * 1.0, 1.82, 0.06), Vector3(0.025, 0.025, 0.42), PropGothic.W_D, 94 if sx < 0.0 else 95, 0.004)
	var yb := 2.3
	var zb := -0.33
	var yf := 1.95
	var zf := 0.62
	b.m = MATTE
	for i in stripes:
		var x0 := -w * 0.5 + w * float(i) / stripes
		var x1 := -w * 0.5 + w * float(i + 1) / stripes
		var col: Color = RED if i % 2 == 0 else CREAM
		var n := Vector3(0, zf - zb, yb - yf).normalized()
		var xm := (x0 + x1) * 0.5
		var sag := 0.03
		b.quad(Vector3(x0, yb, zb), Vector3(x0, yf, zf), Vector3(xm, yf - sag, zf), Vector3(xm, yb, zb), n, col)
		b.quad(Vector3(xm, yb, zb), Vector3(xm, yf - sag, zf), Vector3(x1, yf, zf), Vector3(x1, yb, zb), n, B.sh(col, 1.06))
		b.quad(Vector3(x0, yb, zb), Vector3(xm, yb, zb), Vector3(xm, yf - sag, zf), Vector3(x0, yf, zf), -n, B.sh(col, 0.72))
		b.quad(Vector3(xm, yb, zb), Vector3(x1, yb, zb), Vector3(x1, yf, zf), Vector3(xm, yf - sag, zf), -n, B.sh(col, 0.76))
		b.tri_flat(Vector3(x0, yf, zf), Vector3(x1, yf, zf), Vector3(xm, yf - 0.2, zf + 0.025), Vector3(0, 0, 1), col, col, B.sh(col, 0.85))
		b.ellipsoid(Vector3(xm, yf - 0.2, zf + 0.025), Vector3(0.012, 0.012, 0.012), GOLD, 6, 3)
	_sb(b, Vector3(0, yb + 0.02, zb), Vector3(w * 0.5, 0.02, 0.03), PropGothic.W_D, 96, 0.005)
	# marchandises : trois corbeilles tressées de fruits, bol de pièces, balance
	for k in 3:
		var x := -0.62 + 0.62 * k
		b.m = MATTE
		b.lathe([Vector2(0.0, 0.0), Vector2(0.11, 0.0), Vector2(0.16, 0.1), Vector2(0.17, 0.12), Vector2(0.15, 0.12), Vector2(0.0, 0.04)], 14, Color("a8925a"), Vector3(x, 0.9, 0.04), 0.14, 0.0, true)
		for j in 3:
			b.hoop(0.12 + 0.02 * float(j), 0.92 + 0.035 * float(j), 0.006, 0.006, Color("7a6638"), 14)
		var fc: Color = [Color("c0392b"), Color("e08a1e"), Color("7aa63a")][k]
		for j in 9:
			var a := B.h(j, k, 51) * TAU
			var r := B.h(j, k, 52) * 0.1
			b.ellipsoid(Vector3(x + sin(a) * r, 0.985 + 0.025 * float(j % 3), 0.04 + cos(a) * r), Vector3(0.046, 0.046, 0.046), B.jit(fc, 0.1, j), 8, 5)
	b.m = METAL
	b.lathe([Vector2(0.0, 0.0), Vector2(0.14, 0.0), Vector2(0.15, 0.07), Vector2(0.0, 0.05)], 16, Color("b08a30"), Vector3(0.08, 0.9, -0.12), 0.0, 0.0, true)
	for k in 8:
		var a := B.h(k, 7, 61) * TAU
		var r := B.h(k, 8, 61) * 0.1
		b.lathe([Vector2(0.0, 0.0), Vector2(0.026, 0.0), Vector2(0.026, 0.005), Vector2(0.0, 0.005)], 8, GOLD, Vector3(0.08 + sin(a) * r, 0.96 + 0.01 * float(k % 3), -0.12 + cos(a) * r), 0.0, 0.0, true)
	# lanterne suspendue : cadre, chapeau, vitre lumineuse, anneau
	b.frustum(Vector3(0.82, 2.04, 0.5), Vector3(0.82, 1.82, 0.5), 0.006, 0.006, 4, IRON, false)
	b.lathe([Vector2(0.0, 0.0), Vector2(0.085, 0.0), Vector2(0.06, 0.04), Vector2(0.012, 0.075), Vector2(0.0, 0.08)], 8, IRON, Vector3(0.82, 1.74, 0.5), 0.0, 0.0, true)
	b.box(Vector3(0.82, 1.52, 0.5), Vector3(0.075, 0.015, 0.075), IRON)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			b.box(Vector3(0.82 + sx * 0.065, 1.63, 0.5 + sz * 0.065), Vector3(0.008, 0.11, 0.008), IRON)
	b.m = GLOW
	b.box(Vector3(0.82, 1.63, 0.5), Vector3(0.05, 0.09, 0.05), Color("ffb050"))
	b.m = MATTE
