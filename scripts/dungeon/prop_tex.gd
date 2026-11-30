class_name PropTex
extends RefCounted
## Matériaux PBR « haute définition » des accessoires de salle : bois à fil, cuir grené, papier fibreux, cire, laiton brossé. Les textures sont fabriquées par le code
## (bruit FastNoiseLite étiré, puis carte de relief convertie en carte de normales : tout se passe dans le moteur, en natif, quelques dizaines de millisecondes par texture),
## sans fichier d'image. Projection triplanaire (aucun UV dans les maillages) multipliée par la couleur de sommet : la variation de teinte d'une planche, d'un livre ou
## d'une bougie reste celle du modèle, la matière (fil, grain, rugosité, relief) vient d'ici. Rendu GL Compatibility : pas de diffusion sous la surface (la cire imite
## la translucidité par une faible émission chaude et un liseré), pas de reflets d'environnement (le laiton garde un léger éclat propre).

const WOOD := 5
const LEATHER := 6
const PAPER := 7
const WAX := 8
const BRASS := 9
const ROCK := 10          ## roche brute (cailloux, éboulis, stalagmites, fûts) : fissures, grain, relief marqué
const BONE := 11          ## os : ivoire fibreux, pores, reflet doux
const CLOTH := 12         ## toile et sacs : tissage visible, mat
const CERAMIC := 13       ## poterie et vaisselle : émail lisse, fines craquelures
const MARBLE := 14        ## marbre veiné (décor de salle, pas une surface de PropMeshes)
const COUNT := 14          ## nombre total de surfaces d'un maillage de PropMeshes (0 à 4 d'origine + celles-ci)

static var _mats: Dictionary = {}

## Facteur de définition : 2 en qualité haute (textures deux fois plus grandes dans chaque sens, motif identique à l'écran mais avec une octave de détail en plus), 1 sinon.
static func _q() -> int:
	return 2 if Settings.texture_hd() else 1

## Matériau de la surface `kind` (WOOD, LEATHER, PAPER, WAX, BRASS), construit une seule fois.
static func material(kind: int) -> Material:
	if _mats.has(kind):
		return _mats[kind]
	var m: StandardMaterial3D
	match kind:
		WOOD: m = _wood()
		LEATHER: m = _leather()
		PAPER: m = _paper()
		WAX: m = _wax()
		ROCK: m = _rock()
		BONE: m = _bone()
		CLOTH: m = _cloth()
		CERAMIC: m = _ceramic()
		MARBLE: m = _marble()
		_: m = _brass()
	_mats[kind] = m
	return m

static func _noise(seed_v: int, freq: float, octaves: int, ntype: int = FastNoiseLite.TYPE_PERLIN) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_v
	n.noise_type = ntype
	n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_FBM
	n.fractal_octaves = octaves
	n.fractal_gain = 0.55
	return n

## Bruit sans couture de `size` px : fréquence divisée par q et une octave de plus par doublement, pour que le motif garde sa taille à l'écran et gagne du détail fin.
static func _seam(seed_v: int, freq: float, octaves: int, size: int, ntype: int = FastNoiseLite.TYPE_PERLIN) -> Image:
	var q := _q()
	var img := _noise(seed_v, freq / q, octaves + q - 1, ntype).get_seamless_image(size * q, size * q, false, false, 0.2)
	img.convert(Image.FORMAT_L8)
	return img

## Image de bruit sans couture, étirée : `sx`, `sy` = taille réelle de la grille de bruit avant étirement jusqu'à `size`.
static func _stretched(n: FastNoiseLite, size: int, sx: int, sy: int) -> Image:
	var img := n.get_seamless_image(sx, sy, false, false, 0.2)
	if sx != size or sy != size:
		img.resize(size, size, Image.INTERPOLATE_CUBIC)
	return img

## Éclaircit/contraste une image de bruit (moyenne 0,5) pour qu'elle serve d'albedo neutre (valeurs 0,7 à 1,0 environ ; `lo` = facteur de luminosité de `Image.adjust_bcs`) et renvoie [albedo RGB8, normales, rugosité].
static func _maps(height: Image, lo: float, contrast: float, bump: float, rough_contrast: float) -> Dictionary:
	var h := height.duplicate() as Image
	h.convert(Image.FORMAT_RGB8)
	var normal := h.duplicate() as Image
	normal.bump_map_to_normal_map(bump)
	normal.generate_mipmaps(true)
	var alb := h.duplicate() as Image
	alb.adjust_bcs(lo, contrast, 1.0)
	alb.generate_mipmaps()
	var rough := h.duplicate() as Image
	rough.adjust_bcs(1.75, rough_contrast, 1.0)      # facteur de la rugosité du matériau : moyenne proche de 1
	rough.generate_mipmaps()
	return {"albedo": ImageTexture.create_from_image(alb), "normal": ImageTexture.create_from_image(normal), "rough": ImageTexture.create_from_image(rough)}

static func _base(m: StandardMaterial3D, t: Dictionary, scale: float, rough: float, normal_scale: float) -> void:
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = t.albedo
	m.normal_enabled = true
	m.normal_texture = t.normal
	m.normal_scale = normal_scale
	m.roughness = rough
	m.roughness_texture = t.rough
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.uv1_triplanar = true
	m.uv1_world_triplanar = false
	m.uv1_scale = Vector3(scale, scale, scale)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.cull_mode = BaseMaterial3D.CULL_DISABLED

## Bois : fibres longues (bruit étiré 1 : 12), veines plus larges, pores ; mat, relief marqué.
static func _wood() -> StandardMaterial3D:
	var q := _q()
	var fine := _stretched(_noise(11, 0.09 / q, 5 + q - 1), 512 * q, 512 * q, 40 * q)
	var broad := _stretched(_noise(12, 0.03 / q, 3 + q - 1), 512 * q, 128 * q, 9 * q)
	fine.convert(Image.FORMAT_L8)
	broad.convert(Image.FORMAT_L8)
	var fd := fine.get_data()
	var bd := broad.get_data()
	for i in fd.size():      # mélange natif impossible sans canal alpha : une seule passe d'octets (262 144 valeurs)
		fd[i] = int(float(fd[i]) * 0.62 + float(bd[i]) * 0.38)
	var mixed := Image.create_from_data(512 * q, 512 * q, false, Image.FORMAT_L8, fd)
	var t := _maps(mixed, 1.85, 1.25, 3.2, 0.9)
	var m := StandardMaterial3D.new()
	_base(m, t, 1.5, 0.82, 1.1)
	m.metallic_specular = 0.25
	return m

## Cuir : grain de peau (cellules serrées) sur un fond de plis doux ; un peu plus lisse que le bois, reflet discret.
static func _leather() -> StandardMaterial3D:
	var n := _noise(21, 0.07 / _q(), 1, FastNoiseLite.TYPE_CELLULAR)
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	n.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	var grain := _stretched(n, 512 * _q(), 512 * _q(), 512 * _q())
	var t := _maps(grain, 1.7, 1.2, 4.0, 0.7)
	var m := StandardMaterial3D.new()
	_base(m, t, 5.0, 0.62, 1.0)
	m.metallic_specular = 0.45
	return m

## Papier : fibres fines croisées, très peu de contraste ; presque mat.
static func _paper() -> StandardMaterial3D:
	var a := _stretched(_noise(31, 0.35 / _q(), 3 + _q() - 1), 256 * _q(), 256 * _q(), 48 * _q())
	var t := _maps(a, 1.95, 0.55, 1.6, 0.4)
	var m := StandardMaterial3D.new()
	_base(m, t, 4.0, 0.92, 0.6)
	m.metallic_specular = 0.1
	return m

## Cire : presque lisse, légèrement grumeleuse ; émission chaude faible et liseré imitent la lumière qui traverse la cire.
static func _wax() -> StandardMaterial3D:
	var a := _stretched(_noise(41, 0.05 / _q(), 3 + _q() - 1), 128 * _q(), 128 * _q(), 128 * _q())
	var t := _maps(a, 2.0, 0.12, 0.6, 0.25)
	var m := StandardMaterial3D.new()
	_base(m, t, 6.0, 0.34, 0.45)
	m.metallic_specular = 0.6
	m.emission_enabled = true
	m.emission = Color("ffb868")
	m.emission_energy_multiplier = 0.1
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.8
	return m

## Laiton brossé : stries fines sur toute la longueur, métallique, éclat propre pour ne pas s'éteindre dans la pénombre.
static func _brass() -> StandardMaterial3D:
	var a := _stretched(_noise(51, 0.2 / _q(), 4 + _q() - 1), 256 * _q(), 256 * _q(), 6 * _q())
	var t := _maps(a, 1.85, 0.9, 1.4, 0.8)
	var m := StandardMaterial3D.new()
	_base(m, t, 5.0, 0.36, 0.5)
	m.metallic = 0.7
	m.metallic_specular = 0.75
	m.emission_enabled = true
	m.emission = Color("c89a38")
	m.emission_energy_multiplier = 0.1
	return m


static var _forged: Dictionary = {}

## Fer forgé (herses) : martelé, piqûres de rouille, rayures de forge ; neutre (la teinte vient du matériau et des couleurs de sommet). Mis en cache.
static func forged_maps() -> Dictionary:
	if _forged.is_empty():
		var a := _seam(77, 0.05, 5, 256)
		var pits := _seam(78, 0.35, 3, 256, FastNoiseLite.TYPE_CELLULAR)
		var ad := a.get_data()
		var pd := pits.get_data()
		for i in ad.size():
			ad[i] = mini(255, int(float(ad[i]) * 0.85 + float(pd[i]) * 0.3))
		a = Image.create_from_data(a.get_width(), a.get_height(), false, Image.FORMAT_L8, ad)
		_forged = _maps(a, 1.9, 0.9, 1.6, 0.9)
	return _forged


## Pierre brute : cellules (blocs) + bruit fractal (grain) ; crevasses sombres le long des arêtes des cellules ; relief fort, très rugueuse.
static func _rock() -> StandardMaterial3D:
	var cell := _noise(61, 0.03, 1, FastNoiseLite.TYPE_CELLULAR)
	cell.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var q := _q()
	cell.frequency = 0.03 / q
	var a := cell.get_seamless_image(512 * q, 512 * q, false, false, 0.2)
	a.convert(Image.FORMAT_L8)
	var g := _seam(62, 0.06, 6, 512)
	var ad := a.get_data()
	var gd := g.get_data()
	for i in ad.size():
		ad[i] = mini(255, int(float(gd[i]) * 0.7 + float(ad[i]) * 0.45))
	a = Image.create_from_data(a.get_width(), a.get_height(), false, Image.FORMAT_L8, ad)
	var t := _maps(a, 1.9, 1.15, 3.4, 0.8)
	var m := StandardMaterial3D.new()
	_base(m, t, 1.6, 0.96, 1.35)
	m.metallic_specular = 0.2
	return m

## Os : fibres longues claires, petits pores, légèrement satiné.
static func _bone() -> StandardMaterial3D:
	var q := _q()
	var fib := _stretched(_noise(71, 0.12 / q, 4 + q - 1), 256 * q, 256 * q, 24 * q)
	fib.convert(Image.FORMAT_L8)
	var pores := _seam(72, 0.3, 2, 256, FastNoiseLite.TYPE_CELLULAR)
	var fd := fib.get_data()
	var pd := pores.get_data()
	for i in fd.size():
		fd[i] = clampi(int(float(fd[i]) * 0.8 + (255.0 - float(pd[i])) * 0.12), 0, 255)
	fib = Image.create_from_data(fib.get_width(), fib.get_height(), false, Image.FORMAT_L8, fd)
	var t := _maps(fib, 2.0, 0.5, 1.8, 0.5)
	var m := StandardMaterial3D.new()
	_base(m, t, 5.0, 0.6, 0.8)
	m.metallic_specular = 0.45
	return m

## Toile : fils de chaîne et de trame (armure toile), irrégularités des fils ; très mate.
static func _cloth() -> StandardMaterial3D:
	var N := 256 * _q()
	var thread := 8 * _q()                 # pixels par fil : 32 fils par motif (fils plus larges en pixels sous qualité haute)
	var n := _seam(81, 0.2, 2, 256)
	var nd := n.get_data()
	var od := PackedByteArray()
	od.resize(N * N)
	for y in N:
		var ty := (y % thread) / float(thread)
		var yy := y / thread
		for x in N:
			var tx := (x % thread) / float(thread)
			var over := ((x / thread) + yy) % 2 == 0
			var prof := sin(tx * PI) if over else sin(ty * PI)       # le fil dessus bombe, celui du dessous est creusé
			var v := 0.45 + 0.35 * prof + (float(nd[y * N + x]) / 255.0 - 0.5) * 0.35
			od[y * N + x] = clampi(int(v * 255.0), 0, 255)
	var img := Image.create_from_data(N, N, false, Image.FORMAT_L8, od)
	var t := _maps(img, 1.9, 0.7, 3.0, 0.35)
	var m := StandardMaterial3D.new()
	_base(m, t, 6.0, 1.0, 1.0)
	m.metallic_specular = 0.05
	return m

## Poterie : émail doux et brillant, fines craquelures (cellules très fines) en relief léger.
static func _ceramic() -> StandardMaterial3D:
	var cr := _noise(91, 0.06, 1, FastNoiseLite.TYPE_CELLULAR)
	cr.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var q := _q()
	cr.frequency = 0.06 / q
	var a := cr.get_seamless_image(256 * q, 256 * q, false, false, 0.2)
	a.convert(Image.FORMAT_L8)
	var g := _seam(92, 0.02, 3, 256)
	var ad := a.get_data()
	var gd := g.get_data()
	for i in ad.size():
		var v := 0.82 + (float(gd[i]) / 255.0 - 0.5) * 0.3 - (1.0 - clampf(float(ad[i]) / 255.0 * 6.0, 0.0, 1.0)) * 0.06
		ad[i] = clampi(int(v * 255.0), 0, 255)
	a = Image.create_from_data(a.get_width(), a.get_height(), false, Image.FORMAT_L8, ad)
	var t := _maps(a, 1.4, 0.5, 0.8, 0.4)
	var m := StandardMaterial3D.new()
	_base(m, t, 4.0, 0.28, 0.35)
	m.metallic_specular = 0.7
	return m

# ------------------------------------------------------------------ surfaces génériques (MATTE, METAL, OR) de PropMeshes

static var _generic: Dictionary = {}

## Matière mate générique (modèles sans matériau précis) : grain fin et petit relief de pierre-plâtre.
static func generic_matte() -> StandardMaterial3D:
	if not _generic.has("matte"):
		var q := _q()
		var a := _stretched(_noise(101, 0.05 / q, 5 + q - 1), 256 * q, 256 * q, 256 * q)
		a.convert(Image.FORMAT_L8)
		var cl := _seam(102, 0.12, 2, 256, FastNoiseLite.TYPE_CELLULAR)
		var ad := a.get_data()
		var cd := cl.get_data()
		for i in ad.size():
			ad[i] = mini(255, int(float(ad[i]) * 0.8 + float(cd[i]) * 0.2))
		a = Image.create_from_data(a.get_width(), a.get_height(), false, Image.FORMAT_L8, ad)
		var t := _maps(a, 1.9, 0.7, 2.2, 0.6)
		var m := StandardMaterial3D.new()
		_base(m, t, 2.5, 0.9, 0.85)
		m.metallic_specular = 0.3
		_generic["matte"] = m
	return _generic["matte"]

## Fer et métal sombre générique : le fer martelé des herses (forged_maps), métallique.
static func generic_metal() -> StandardMaterial3D:
	if not _generic.has("metal"):
		var m := StandardMaterial3D.new()
		_base(m, forged_maps(), 3.0, 0.5, 0.9)
		m.metallic = 0.55
		m.metallic_specular = 0.6
		_generic["metal"] = m
	return _generic["metal"]

## Or martelé : fines facettes irrégulières (relief), émission chaude pour garder l'éclat dans la pénombre.
static func generic_gold() -> StandardMaterial3D:
	if not _generic.has("gold"):
		var a := _seam(111, 0.18, 4, 256, FastNoiseLite.TYPE_CELLULAR)
		var f := _seam(112, 0.4, 3, 256)
		var ad := a.get_data()
		var fd := f.get_data()
		for i in ad.size():
			ad[i] = mini(255, int(float(ad[i]) * 0.45 + float(fd[i]) * 0.55))
		a = Image.create_from_data(a.get_width(), a.get_height(), false, Image.FORMAT_L8, ad)
		var t := _maps(a, 1.95, 0.5, 1.8, 0.5)
		var m := StandardMaterial3D.new()
		_base(m, t, 6.0, 0.32, 0.7)
		m.metallic = 0.65
		m.metallic_specular = 0.75
		m.emission_enabled = true
		m.emission = Color("d8b040")
		m.emission_energy_multiplier = 0.2
		_generic["gold"] = m
	return _generic["gold"]


## Marbre : veines sinueuses (bruit « ridged » plié) sur un fond nuageux clair, poli.
static func _marble() -> StandardMaterial3D:
	var base := _seam(121, 0.012, 4, 512)
	var vein := _noise(122, 0.02 / _q(), 5 + _q() - 1)
	vein.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	var vi := vein.get_seamless_image(512 * _q(), 512 * _q(), false, false, 0.2)
	vi.convert(Image.FORMAT_L8)
	var bd := base.get_data()
	var vd := vi.get_data()
	for i in bd.size():
		var line := pow(clampf(1.0 - float(vd[i]) / 255.0, 0.0, 1.0), 6.0)
		var v := 0.78 + (float(bd[i]) / 255.0 - 0.5) * 0.25 - line * 0.35
		bd[i] = clampi(int(v * 255.0), 0, 255)
	base = Image.create_from_data(base.get_width(), base.get_height(), false, Image.FORMAT_L8, bd)
	var t := _maps(base, 1.25, 0.9, 0.7, 0.3)
	var m := StandardMaterial3D.new()
	_base(m, t, 0.6, 0.22, 0.4)
	m.metallic_specular = 0.8
	return m

## Variante d'un matériau PropTex pour les décors en primitives (boîtes, cylindres, sphères d'échelles variées) : teinte `col` multipliée au matériau, texture en
## projection triplanaire MONDE (le motif garde sa taille quel que soit l'étirement de la primitive), `rep` = répétitions par mètre.
static func prim_material(kind: int, col: Color, rep: float = 1.0, rough: float = -1.0) -> StandardMaterial3D:
	var m := (material(kind) as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.albedo_color = col
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * rep
	if rough >= 0.0:
		m.roughness = rough
	return m

static func prim_generic(which: String, col: Color, rep: float = 1.0) -> StandardMaterial3D:
	var src: StandardMaterial3D
	match which:
		"metal": src = generic_metal()
		"gold": src = generic_gold()
		_: src = generic_matte()
	var m := src.duplicate() as StandardMaterial3D
	m.albedo_color = col
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * rep
	return m
