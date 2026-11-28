class_name SliderSkin
extends RefCounted
## Habillage commun des curseurs (HSlider) : piste sombre à filet de bronze, remplissage doré, pouce rond en métal doré à biseau.
## Le pouce est dessiné à haute résolution (anti-crénelé) puis affiché à sa taille logique par `HiResIcon` : net à toute échelle d'interface.

## Texture à taille logique fixe, dessinée depuis une image bien plus grande (les icônes de thème ne se redimensionnent pas toutes seules).
class HiResIcon extends Texture2D:
	var src: Texture2D
	var logical := 26

	func _get_width() -> int:
		return logical

	func _get_height() -> int:
		return logical

	func _has_alpha() -> bool:
		return true

	func _draw(to_canvas_item: RID, pos: Vector2, modulate: Color, transpose: bool) -> void:
		RenderingServer.canvas_item_add_texture_rect(to_canvas_item, Rect2(pos, Vector2(logical, logical)), src.get_rid(), false, modulate, transpose)

	func _draw_rect(to_canvas_item: RID, rect: Rect2, tile: bool, modulate: Color, transpose: bool) -> void:
		RenderingServer.canvas_item_add_texture_rect(to_canvas_item, rect, src.get_rid(), tile, modulate, transpose)

	func _draw_rect_region(to_canvas_item: RID, rect: Rect2, _src_rect: Rect2, modulate: Color, transpose: bool, _clip: bool) -> void:
		RenderingServer.canvas_item_add_texture_rect(to_canvas_item, rect, src.get_rid(), false, modulate, transpose)

static var _knobs: Dictionary = {}

const RES := 96

## Pouce : disque cerclé de brun sombre, biseau de bronze éclairé en haut à gauche, face dorée bombée, reflet.
static func _knob_image(hot: bool) -> Image:
	var img := Image.create(RES, RES, true, Image.FORMAT_RGBA8)
	var c := Vector2(RES * 0.5, RES * 0.5)
	var rad := RES * 0.5 - 2.0
	var light := Vector2(-0.55, -0.7).normalized()
	for y in RES:
		for x in RES:
			var p := (Vector2(x + 0.5, y + 0.5) - c) / rad
			var r := p.length()
			var aa := clampf((1.0 - r) * rad, 0.0, 1.0)      # bord lissé sur ~1 px de l'image
			if aa <= 0.0:
				continue
			var col: Color
			if r > 0.86:
				col = Color("140e07")
			elif r > 0.66:
				var t := clampf(p.dot(light) * 0.5 + 0.5, 0.0, 1.0)      # biseau éclairé d'un côté
				col = Color("6e4413").lerp(Color("f4d089"), t)
			else:
				var k := clampf((p - light * 0.28).length() / 0.95, 0.0, 1.0)
				col = Color("fff0c2").lerp(Color("b97a24"), pow(k, 0.9))
				var spec := clampf(1.0 - (p - light * 0.38).length() / 0.26, 0.0, 1.0)
				col = col.lerp(Color.WHITE, spec * 0.55)
			if hot:
				col = col.lerp(Color("fff3d0"), 0.18)
			# liseré sombre entre biseau et face, pour détacher la face
			var edge := clampf(1.0 - absf(r - 0.66) / 0.035, 0.0, 1.0)
			col = col.lerp(Color("3a2409"), edge * 0.55)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, aa))
	img.generate_mipmaps()
	return img

static func knob(logical: int = 26, hot: bool = false) -> Texture2D:
	var key := "%d|%s" % [logical, hot]
	if not _knobs.has(key):
		var t := HiResIcon.new()
		t.src = ImageTexture.create_from_image(_knob_image(hot))
		t.logical = logical
		_knobs[key] = t
	return _knobs[key]

static func _box(col: Color, bw := 0, bc := Color.BLACK, rad := 6, marg := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(rad)
	if bw > 0:
		s.border_color = bc
		s.set_border_width_all(bw)
	s.content_margin_top = marg
	s.content_margin_bottom = marg
	s.anti_aliasing = true
	return s

## Applique l'habillage à un curseur. `thick` : demi-épaisseur de la piste (px logiques).
static func apply(s: HSlider, thick: int = 5, knob_px: int = 26) -> void:
	var track := _box(Color("0c0804"), 1, Color("5a3d17"), thick + 1, thick)
	var fill := _box(Color("d9a444"), 0, Color.BLACK, thick + 1, thick)
	fill.set_border_width_all(1)
	fill.border_color = Color("f0c868")      # liseré plus clair : léger relief
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	var fill_hi := fill.duplicate() as StyleBoxFlat
	fill_hi.bg_color = Color("e6b556")
	s.add_theme_stylebox_override("grabber_area_highlight", fill_hi)
	s.add_theme_icon_override("grabber", knob(knob_px, false))
	s.add_theme_icon_override("grabber_highlight", knob(knob_px, true))
	s.add_theme_icon_override("grabber_disabled", knob(knob_px, false))
	s.add_theme_constant_override("center_grabber", 0)
	s.custom_minimum_size.y = maxf(s.custom_minimum_size.y, float(knob_px + 2))
