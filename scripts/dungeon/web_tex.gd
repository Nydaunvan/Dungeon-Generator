class_name WebTex
extends RefCounted
## Toile d'araignée haute définition (512 × 512, alpha) fabriquée par le code : fils radiaux irréguliers, fils de capture en spirale qui s'affaissent entre deux rayons,
## fils d'ancrage, déchirures, gouttelettes de rosée et touffes de poussière accrochées. Chaque fil est dessiné avec un profil lissé (largeur ≈ 1,5 px, bords fondus)
## dans un tampon d'alpha (fusion par maximum) ; la couleur est uniforme (blanc bleuté) pour que les mipmaps ne noircissent pas les bords.

const N := 512
static var _cache: Dictionary = {}

## Matériau (variante 0 : toile d'orbe tombante ; 1 : toile d'angle en éventail plus serrée).
static func material(variant: int) -> StandardMaterial3D:
	if _cache.has(variant):
		return _cache[variant]
	var img := _image(variant)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.albedo_color = Color(0.86, 0.88, 0.93, 0.9)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	m.metallic_specular = 0.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.emission_enabled = true                       # un léger éclat propre : la soie reste visible dans la pénombre
	m.emission = Color(0.55, 0.58, 0.66)
	m.emission_energy_multiplier = 0.55
	m.emission_texture = m.albedo_texture
	_cache[variant] = m
	return m

static func _rand(a: int, b: int, c: int) -> float:
	var v := absi((a * 73856093) ^ (b * 19349663) ^ (c * 83492791)) & 0x7fffffff
	return float(v % 10007) / 10007.0

## Fil de `a` à `b` (pixels), largeur `w`, intensité `k` : alpha = profil fondu, fusion par maximum.
static func _line(buf: PackedFloat32Array, a: Vector2, b: Vector2, w: float, k: float) -> void:
	var len := a.distance_to(b)
	var steps := maxi(1, int(len * 1.2))
	var r := int(ceil(w)) + 1
	for s in steps + 1:
		var p := a.lerp(b, float(s) / float(steps))
		var px := int(floor(p.x))
		var py := int(floor(p.y))
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var x := px + dx
				var y := py + dy
				if x < 0 or y < 0 or x >= N or y >= N:
					continue
				var d := Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(p)
				var al := clampf(1.0 - d / w, 0.0, 1.0)
				al = al * al * (3.0 - 2.0 * al) * k
				var i := y * N + x
				if al > buf[i]:
					buf[i] = al

static func _dot(buf: PackedFloat32Array, p: Vector2, rad: float, k: float) -> void:
	var r := int(ceil(rad)) + 1
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var x := int(p.x) + dx
			var y := int(p.y) + dy
			if x < 0 or y < 0 or x >= N or y >= N:
				continue
			var d := Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(p)
			var al := clampf(1.0 - d / rad, 0.0, 1.0) * k
			var i := y * N + x
			if al > buf[i]:
				buf[i] = al

static func _image(variant: int) -> Image:
	var buf := PackedFloat32Array()
	buf.resize(N * N)
	var hub := Vector2(N * (0.5 + (0.06 if variant == 0 else -0.14)), N * 0.1)
	var fan0 := 0.06 if variant == 0 else 0.02
	var fan1 := 0.94 if variant == 0 else 0.62
	var nr := 13 if variant == 0 else 11
	var rays: Array = []          # {dir, len}
	for i in nr:
		var t := float(i) / float(nr - 1)
		var ang := PI * lerpf(fan0, fan1, t + (_rand(i, variant, 3) - 0.5) * 0.05)
		var ln := N * (0.42 + 0.5 * _rand(i, variant, 5)) * (1.0 - 0.28 * absf(t - 0.5) * 2.0)
		var dir := Vector2(cos(ang), sin(ang))
		var room := N * 0.9
		if dir.x > 0.01:
			room = minf(room, (N - 12.0 - hub.x) / dir.x)
		elif dir.x < -0.01:
			room = minf(room, (hub.x - 12.0) / -dir.x)
		if dir.y > 0.01:
			room = minf(room, (N - 12.0 - hub.y) / dir.y)
		rays.append({"dir": dir, "len": minf(ln, room)})      # le fil d'ancrage reste dans l'image : la toile n'est jamais tranchée net
	# rayons : fil porteur un peu plus épais, qui s'affine vers l'ancrage
	for ry in rays:
		var tip: Vector2 = hub + (ry.dir as Vector2) * float(ry.len)
		ry["tip"] = tip
		_line(buf, hub, hub.lerp(tip, 0.55), 1.7, 0.95)
		_line(buf, hub.lerp(tip, 0.55), tip, 1.25, 0.8)
		if _rand(int(tip.x), int(tip.y), variant) < 0.5:      # fil d'ancrage qui file au-delà (accroché au mur ou au plafond)
			_line(buf, tip, tip + (ry.dir as Vector2) * 9.0, 1.0, 0.55)
	# moyeu : petit disque de soie dense
	_dot(buf, hub, 7.0, 0.9)
	for k in 3:
		_line(buf, hub + Vector2(-3 + k * 3, -9), hub + Vector2(-2 + k * 2, 2), 1.2, 0.8)       # fils tirés vers le point d'attache haut
	# spirale de capture : de plus en plus large, chaque segment s'affaisse vers le moyeu ; quelques segments déchirés
	var turns := 15
	for t in turns:
		var f := (float(t) + 1.2) / float(turns + 1)
		for i in nr - 1:
			if _rand(t, i, variant + 20) < 0.07:      # déchirure
				continue
			var ra: Dictionary = rays[i]
			var rb: Dictionary = rays[i + 1]
			var pa: Vector2 = hub + (ra.dir as Vector2) * float(ra.len) * f * 0.95
			var pb: Vector2 = hub + (rb.dir as Vector2) * float(rb.len) * f * 0.95
			var mid := (pa + pb) * 0.5
			var sag := (hub - mid).normalized() * pa.distance_to(pb) * (0.1 + 0.07 * _rand(t, i, 9))
			var prev := pa
			for s in range(1, 7):
				var u := float(s) / 6.0
				var c := pa.lerp(pb, u) + sag * sin(u * PI)
				_line(buf, prev, c, 0.95, 0.62 + 0.25 * _rand(t, i, 11))
				prev = c
			# gouttelettes de rosée sur le fil
			if _rand(t, i, 13) < 0.28:
				var dp := pa.lerp(pb, 0.3 + 0.4 * _rand(t, i, 14)) + sag * 0.9
				_dot(buf, dp, 2.4 + 1.2 * _rand(t, i, 15), 1.0)
	# poussière et débris accrochés (touffes floues)
	for k in 7:
		var q := Vector2(N * (0.2 + 0.6 * _rand(k, variant, 31)), N * (0.15 + 0.55 * _rand(k, variant, 32)))
		_dot(buf, q, 3.2 + 3.0 * _rand(k, variant, 33), 0.35)
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var a := clampf(buf[y * N + x], 0.0, 1.0)
			img.set_pixel(x, y, Color(0.93, 0.95, 1.0, a))
	return img
