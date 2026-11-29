class_name PropCrack
extends RefCounted
## Mur fissuré (mécanisme « crack ») en haute définition : la fissure intacte et la brèche ouverte une fois le mur brisé.
## Repère (comme les autres objets muraux) : origine au pied du mur, Z = 0 dans le plan du mur, +Z vers la pièce, le mur est en -Z.
##
## Fissure : une pièce d'enduit éclaté de 1,5 × 2,4 m, entièrement dessinée par un shader (résolution infinie : bord irrégulier du placage, lézarde principale qui
## s'amincit et dévie, réseau de lézardes secondaires le long de cellules, briques et joints qui affleurent aux lèvres, taches, relief calculé du dessin).
## Les bruits sont des images de 2048 px fabriquées en natif (FastNoiseLite), partagées par toutes les fissures du jeu.
## Brèche : trou à contour irrégulier prolongé par un tunnel qui s'assombrit (profondeur 0,5 m), moellons biseautés en désordre autour des lèvres, éboulis de blocs,
## de cailloux et de gravillons au pied. Pierre PBR du thème pour les moellons, roche PBR pour l'éboulis.

const NOISE_PX := 2048
const W := 1.5
const H := 2.4

static var _nz: ImageTexture
static var _vor: ImageTexture
static var _mat: ShaderMaterial

const SHADER := "
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D nz : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D vor : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 size = vec2(1.5, 2.4);

float fbm(vec2 p) { return texture(nz, p).r * 0.62 + texture(nz, p * 2.7 + 0.31).r * 0.26 + texture(nz, p * 7.9 + 0.67).r * 0.12; }

// forme du placage (< 1 : enduit présent) et chemin de la lézarde principale (abscisse en mètres)
float patch(vec2 uv) {
	vec2 q = (uv - 0.5) * size;
	float e = length(q / vec2(0.7, 1.08));
	e += (texture(nz, uv * 0.8).r - 0.5) * 0.42 + (texture(nz, uv * 3.1 + 0.2).r - 0.5) * 0.05;
	return e;
}
float path_x(float y) { return (texture(nz, vec2(0.37, y * 0.23)).r - 0.5) * 0.34 + (texture(nz, vec2(0.11, y * 0.9)).r - 0.5) * 0.05 + (texture(nz, vec2(0.52, y * 3.1)).r - 0.5) * 0.012; }

// profondeur 0..1 des lézardes (1 = fond noir) : principale + secondaires
vec2 cracks(vec2 uv) {
	vec2 q = (uv - 0.5) * size;
	float px = path_x(q.y);
	float d = abs(q.x - px);
	float taper = smoothstep(1.12, 0.1, abs(q.y)) ;
	float wid = mix(0.006, 0.026, taper);
	float main_c = 1.0 - smoothstep(wid * 0.35, wid, d);
	float near = exp(-d * 5.0);                                   // les lézardes secondaires naissent près de la principale
	float v = texture(vor, uv * 2.2 + vec2(path_x(q.y) * 0.3, 0.0)).r;
	float v2 = texture(vor, uv * 4.7 + 0.5).r;
	float net = (1.0 - smoothstep(0.0, 0.018, v)) * near * near * smoothstep(0.45, 0.7, texture(nz, uv * 3.1).r + near * 0.3);
	float fine = (1.0 - smoothstep(0.0, 0.012, v2)) * near * 0.8;
	return vec2(clamp(main_c + net * 0.8, 0.0, 1.0), fine);
}

float hgt(vec2 uv) {
	vec2 c = cracks(uv);
	float e = patch(uv);
	float lip = smoothstep(0.74, 1.0, e);                         // l'enduit s'amincit vers le bord
	return 0.5 + (texture(nz, uv * 5.0).r - 0.5) * 0.12 - c.x * 0.75 - c.y * 0.25 - lip * 0.32;
}

void fragment() {
	vec2 uv = UV;
	float e = patch(uv);
	if (e > 1.0) discard;
	vec2 c = cracks(uv);
	vec2 q = (uv - 0.5) * size;
	float d = abs(q.x - path_x(q.y));
	float n = fbm(uv * 4.0);
	float grain = texture(nz, uv * 48.0).r;
	vec3 plaster = mix(vec3(0.50, 0.47, 0.42), vec3(0.37, 0.34, 0.30), smoothstep(0.35, 0.7, n));
	plaster *= 0.9 + 0.2 * grain;
	// taches d'humidité et salpêtre le long de la lézarde
	plaster = mix(plaster, vec3(0.30, 0.28, 0.23), smoothstep(0.55, 0.9, fbm(uv * 2.3 + 0.2)) * 0.45 * exp(-d * 3.5));
	// moellons qui affleurent près des lèvres (joints plus clairs)
	float brick = smoothstep(0.0, 0.05, abs(fract(q.y * 5.2 + floor(q.x * 3.6 + 0.5) * 0.5) - 0.5) - 0.02);
	vec3 stone = mix(vec3(0.34, 0.30, 0.26), vec3(0.5, 0.45, 0.38), brick) * (0.75 + 0.5 * texture(nz, uv * 14.0).r);
	float expose = smoothstep(0.08, 0.02, d) * smoothstep(0.2, 0.55, fbm(uv * 8.0));
	vec3 col = mix(plaster, stone, expose);
	// lèvre du placage : tranche claire de plâtre
	float lip = smoothstep(0.86, 0.99, e);
	col = mix(col, vec3(0.62, 0.58, 0.52), lip * 0.7);
	col = mix(col, vec3(0.035, 0.03, 0.025), c.x);
	col *= 1.0 - c.y * 0.55;
	// relief : différences finies du champ de hauteur (espace UV, mises à l'échelle du mur)
	float e0 = hgt(uv);
	vec2 s = vec2(1.0 / 700.0);
	float ex = hgt(uv + vec2(s.x, 0.0)) - e0;
	float ey = hgt(uv + vec2(0.0, s.y)) - e0;
	vec3 nm = normalize(vec3(-ex * 6.0, ey * 6.0, 1.0));
	NORMAL_MAP = nm * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;
	ALBEDO = col;
	ROUGHNESS = mix(0.93, 1.0, c.x);
	SPECULAR = 0.18;
	AO = 1.0 - c.x * 0.5;
}
"

static func _noise_images() -> void:
	if _nz != null:
		return
	var f := FastNoiseLite.new()
	f.seed = 4417
	f.noise_type = FastNoiseLite.TYPE_PERLIN
	f.frequency = 0.012
	f.fractal_type = FastNoiseLite.FRACTAL_FBM
	f.fractal_octaves = 5
	f.fractal_gain = 0.55
	var a := f.get_seamless_image(NOISE_PX, NOISE_PX, false, false, 0.2)
	a.convert(Image.FORMAT_L8)
	a.adjust_bcs(1.0, 1.9, 1.0)       # plus de contraste : les masques (taches, briques) tranchent
	a.generate_mipmaps()
	_nz = ImageTexture.create_from_image(a)
	var v := FastNoiseLite.new()
	v.seed = 913
	v.noise_type = FastNoiseLite.TYPE_CELLULAR
	v.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	v.frequency = 0.018
	var b := v.get_seamless_image(NOISE_PX, NOISE_PX, false, false, 0.2)
	b.convert(Image.FORMAT_L8)
	b.generate_mipmaps()
	_vor = ImageTexture.create_from_image(b)

static func _material() -> ShaderMaterial:
	if _mat != null:
		return _mat
	_noise_images()
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("nz", _nz)
	_mat.set_shader_parameter("vor", _vor)
	return _mat

## Quad vertical (largeur W, hauteur H, bas à y = 0) avec UV et tangentes, légèrement en avant du mur.
static func _quad(mesh: ArrayMesh, z: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts := [Vector3(-W * 0.5, 0.0, z), Vector3(W * 0.5, 0.0, z), Vector3(W * 0.5, H, z), Vector3(-W * 0.5, H, z)]
	var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for i in [0, 2, 1, 0, 3, 2]:
		st.set_normal(Vector3(0, 0, 1))
		st.set_uv(uvs[i])
		st.add_vertex(pts[i])
	st.generate_tangents()
	st.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, _material())

# ------------------------------------------------------------------ fissure intacte

static func crack() -> ArrayMesh:
	var b := PropMeshes.B.new()
	b.ao = false
	b.m = PropMeshes.S_ROCK
	for k in 9:        # éclats d'enduit tombés au pied, de tailles variées
		var r := 0.03 + 0.05 * PropMeshes.B.h(k, 1, 71)
		var x := -0.55 + 1.1 * PropMeshes.B.h(k, 2, 71)
		b.rock(Vector3(x, r * 0.55, 0.06 + 0.32 * PropMeshes.B.h(k, 3, 71)), Vector3(r * 1.3, r * 0.6, r), k + 40, PropMeshes.B.jit(Color("9a9284"), 0.12, k))
	for k in 26:       # poussière de plâtre et gravillons
		var r2 := 0.008 + 0.014 * PropMeshes.B.h(k, 4, 71)
		b.rock(Vector3(-0.7 + 1.4 * PropMeshes.B.h(k, 5, 71), r2 * 0.5, 0.03 + 0.5 * PropMeshes.B.h(k, 6, 71)), Vector3(r2, r2 * 0.6, r2), k + 90, PropMeshes.B.jit(Color("b0a898"), 0.15, k))
	var mesh := b.commit()
	_quad(mesh, 0.012)
	return mesh

# ------------------------------------------------------------------ brèche ouverte

const CX := 0.0
const CY := 1.08
const RX := 0.62
const RY := 1.04
const NR := 30             # points du contour

static func _outline(k: float) -> Array:
	var pts: Array = []
	for i in NR:
		var a := TAU * float(i) / NR
		var j := 1.0 + 0.2 * (_h(i, 11, 53) - 0.5) + 0.1 * sin(a * 3.0 + 1.0)
		# le bas du trou touche le sol : contour aplati à y = 0,05
		var y := CY + cos(a) * RY * j * k
		pts.append(Vector2(CX + sin(a) * RX * j * k, maxf(y, 0.05)))
	return pts

static func _h(a: int, b: int, c: int) -> float:
	return PropMeshes.B.h(a, b, c)

static func _j(c: Color, amt: float, k: int) -> Color:
	return PropMeshes.B.jit(c, amt, k)

static func crack_open() -> ArrayMesh:
	var b := PropMeshes.B.new()
	var stone := Color("cfc8ba")
	# tunnel : du contour d'entrée (z = 0,03) au fond (z = -0,55), de plus en plus sombre ; la pierre PBR du thème gothic
	b.ao = false
	b.m = PropMeshes.SURF_STONE
	var o0 := _outline(1.0)
	var o1 := _outline(0.9)
	var o2 := _outline(0.8)
	# le mur n'est pas creusé : l'ébrasement évasé est en saillie devant son plan, le vide sombre est plaqué au fond
	var rings: Array = [[o0, 0.14, 0.62], [o1, 0.09, 0.32], [o2, 0.03, 0.08]]
	for r in 2:
		var A: Array = rings[r][0]
		var B2: Array = rings[r + 1][0]
		var za: float = rings[r][1]
		var zb: float = rings[r + 1][1]
		var ka: float = rings[r][2]
		var kb: float = rings[r + 1][2]
		for i in NR:
			var i2 := (i + 1) % NR
			var pa := Vector3(A[i].x, A[i].y, za)
			var pb := Vector3(A[i2].x, A[i2].y, za)
			var pc := Vector3(B2[i2].x, B2[i2].y, zb)
			var pd := Vector3(B2[i].x, B2[i].y, zb)
			var inward := Vector3(CX - (pa.x + pb.x) * 0.5, CY - (pa.y + pb.y) * 0.5, 0.35)
			var ca := _j(stone, 0.1, i + r * 40) * ka
			var cb := _j(stone, 0.1, i + r * 40 + 7) * kb
			b.tri_flat(pa, pb, pc, inward, ca, ca, cb)
			b.tri_flat(pa, pc, pd, inward, ca, cb, cb)
	# fond : presque noir, on devine à peine la pierre
	var back := Color(0.035, 0.03, 0.026)
	for i in NR:
		var i2 := (i + 1) % NR
		b.tri_flat(Vector3(CX, CY, 0.028), Vector3(o2[i].x, o2[i].y, 0.03), Vector3(o2[i2].x, o2[i2].y, 0.03), Vector3(0, 0, 1), Color(0.07, 0.055, 0.045), back, back)
	# lèvre de plâtre arraché autour du trou : couronne sombre sur le mur
	var o3 := _outline(1.16)
	for i in NR:
		var i2 := (i + 1) % NR
		var cr := Color(0.2, 0.19, 0.17)
		var co := Color(0.5, 0.48, 0.44)
		b.tri_flat(Vector3(o0[i].x, o0[i].y, 0.14), Vector3(o0[i2].x, o0[i2].y, 0.14), Vector3(o3[i2].x, o3[i2].y, 0.01), Vector3(0, 0, 1), cr, cr, co)
		b.tri_flat(Vector3(o0[i].x, o0[i].y, 0.14), Vector3(o3[i2].x, o3[i2].y, 0.01), Vector3(o3[i].x, o3[i].y, 0.01), Vector3(0, 0, 1), cr, co, co)
	# moellons des lèvres : blocs biseautés tournés au hasard, les uns dans le plan du mur, les autres saillants
	b.m = PropMeshes.SURF_STONE
	for i in NR:
		if i % 2 == 1 and _h(i, 2, 53) < 0.55:
			continue
		var p: Vector2 = o0[i]
		var out := Vector2(p.x - CX, p.y - CY).normalized()
		var hs := Vector3(0.07 + 0.09 * _h(i, 3, 53), 0.06 + 0.07 * _h(i, 4, 53), 0.05 + 0.05 * _h(i, 5, 53))
		var at := Vector3(p.x + out.x * 0.1, maxf(p.y + out.y * 0.1, hs.y), 0.1 + 0.06 * _h(i, 6, 53))
		var bs := Basis(Vector3(0, 0, 1), (_h(i, 7, 53) - 0.5) * 1.1).rotated(Vector3(1, 0, 0), (_h(i, 8, 53) - 0.5) * 0.35)
		var old := b.push(Transform3D(bs, at))
		PropGothic.bbox(b, Vector3.ZERO, hs, 0.025, stone, i + 120, 0.008)
		b.xf = old
	# éboulis : gros blocs d'angle, pierres, cailloux et gravillons, en tas devant la brèche
	for k in 6:
		var x := -0.75 + 1.5 * _h(k, 9, 53)
		var hs2 := Vector3(0.1 + 0.07 * _h(k, 10, 53), 0.07 + 0.05 * _h(k, 11, 53), 0.09 + 0.05 * _h(k, 12, 53))
		var bs2 := Basis(Vector3(0, 1, 0), _h(k, 13, 53) * TAU).rotated(Vector3(1, 0, 0), (_h(k, 14, 53) - 0.5) * 0.4)
		var old2 := b.push(Transform3D(bs2, Vector3(x, hs2.y * 0.8, 0.18 + 0.5 * _h(k, 15, 53))))
		PropGothic.bbox(b, Vector3.ZERO, hs2, 0.03, stone, k + 200, 0.01)
		b.xf = old2
	b.m = PropMeshes.S_ROCK
	for k in 46:
		var ang := _h(k, 16, 53) * TAU
		var rr := 0.12 + 0.8 * _h(k, 17, 53)
		var sz := 0.035 + 0.1 * _h(k, 18, 53) * (1.0 - rr * 0.45)
		var pile := 0.1 * (1.0 - clampf(rr / 0.9, 0.0, 1.0))      # le tas monte vers le centre
		b.rock(Vector3(sin(ang) * rr * 0.95, sz * 0.5 + pile, 0.1 + absf(cos(ang)) * 0.62 * rr), Vector3(sz * 1.25, sz * 0.7, sz), k + 300, _j(Color("8d867a"), 0.18, k))
	for k in 64:
		var r3 := 0.01 + 0.016 * _h(k, 19, 53)
		b.rock(Vector3(-1.0 + 2.0 * _h(k, 20, 53), r3 * 0.5, 0.04 + 0.95 * _h(k, 21, 53)), Vector3(r3, r3 * 0.6, r3), k + 500, _j(Color("a49c8c"), 0.2, k))
	b.ao = true
	return b.commit()
