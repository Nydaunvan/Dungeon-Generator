class_name TrapPuzzle
extends Control
## Base des puzzles de piège : erreurs permises, signaux de fin, étincelles communes et tracé des runes.
## Chaque puzzle (runes, fils, énigme, dalles) hérite de cette classe et appelle `finish(ok)` quand il est résolu.

signal finished(success: bool)
signal status(text: String)
signal hurt(strong: bool)       # une erreur : la fenêtre tremble (et rougit si c'est la dernière)

const SIZE_PX := Vector2(400, 258)
const RUNES := [
	[[Vector2(0, -1), Vector2(0, 1)], [Vector2(0, -0.45), Vector2(0.62, -1)], [Vector2(0, 0.1), Vector2(0.62, -0.45)]],
	[[Vector2(-0.45, -1), Vector2(-0.45, 1)], [Vector2(-0.45, -0.6), Vector2(0.5, 0), Vector2(-0.45, 0.6)]],
	[[Vector2(-0.4, -1), Vector2(-0.4, 1)], [Vector2(-0.4, -1), Vector2(0.5, -0.5), Vector2(-0.4, 0.05)], [Vector2(-0.4, 0.05), Vector2(0.5, 1)]],
	[[Vector2(0, -1), Vector2(0.7, -0.3), Vector2(0, 0.3), Vector2(-0.7, -0.3), Vector2(0, -1)], [Vector2(0, 0.3), Vector2(-0.6, 1)], [Vector2(0, 0.3), Vector2(0.6, 1)]],
	[[Vector2(0.4, -1), Vector2(-0.4, -0.25), Vector2(0.4, 0.25), Vector2(-0.4, 1)]],
	[[Vector2(0, 1), Vector2(0, -1)], [Vector2(0, -0.15), Vector2(-0.7, -1)], [Vector2(0, -0.15), Vector2(0.7, -1)]],
]
const RUNE_COLORS := [Color("ffd88a"), Color("ff9a52"), Color("6fd0e8"), Color("9be07a"), Color("c49cff"), Color("ff6a6a")]

var allowed := 1
var errors := 0
var done := false
var _font: Font
var _fonts_b: Font
var _sparks: Array = []
var _animated := false

static func make(kind: String, s: Dictionary) -> TrapPuzzle:
	var p: TrapPuzzle
	match kind:
		"rune":
			p = TrapPuzzleRunes.new()
			p.allowed = int(s.puzzleRuneErrors)
			p.set("length", clampi(int(s.puzzleRuneLen), 3, 8))
			p.set("twists", float(s.puzzleTwistsOn) > 0.5)
		"wires":
			p = TrapPuzzleWires.new()
			p.allowed = int(s.puzzleWireErrors)
			p.set("count", clampi(int(s.puzzleWireCount), 3, 6))
		"riddle":
			p = TrapPuzzleRiddle.new()
			p.allowed = int(s.puzzleRiddleErrors)
			p.set("rounds", clampi(int(s.puzzleRiddleCount), 1, 4))
		_:
			p = TrapPuzzleTiles.new()
			p.allowed = int(s.puzzleTilesErrors)
			p.set("rows", clampi(int(s.puzzleTilesRows), 3, 6))
			p.set("twists", float(s.puzzleTwistsOn) > 0.5)
	return p

func _init() -> void:
	custom_minimum_size = SIZE_PX
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = false
	_font = load(UiTheme.F_BODY)
	_fonts_b = load(UiTheme.F_BODY_BOLD)
	set_process(false)

## À surcharger : le puzzle accepte-t-il une action maintenant ?
func accepts() -> bool:
	return false

## À surcharger : applique l'action `i` du joueur (identifiant d'une rune, d'un fil, d'une dalle ou d'une réponse).
func inject(_i: int) -> void:
	pass

## Point d'entrée UNIQUE des actions du joueur : journalisée par la fenêtre du piège (voir TrapModal.apply_input).
func submit(i: int) -> void:
	if not done and accepts():
		Flows.input("trap", ["pz", i])

## À surcharger : démarre le puzzle (appelé quand la fenêtre est prête).
func begin() -> void:
	pass

func finish(ok: bool) -> void:
	if done:
		return
	done = true
	finished.emit(ok)

func misstep() -> bool:
	errors += 1
	return errors > allowed

func errors_left_text() -> String:
	var left := allowed - errors
	return L.fa(L.t("ui.trap_puzzle.erreurs_permises"), maxi(0, left))

func wait(sec: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(sec).timeout

func alive() -> bool:
	return is_inside_tree() and not done

# ------------------------------------------------------------------ étincelles

func burst(at: Vector2, col: Color, n: int = 14, speed: float = 90.0) -> void:
	for i in n:
		var a := randf() * TAU
		var v := Vector2(cos(a), sin(a)) * speed * (0.3 + randf())
		_sparks.append({"p": at, "v": v, "t": 0.0, "life": 0.5 + randf() * 0.6, "c": col, "s": 1.5 + randf() * 2.0})
	set_process(true)

func _process(d: float) -> void:
	var keep: Array = []
	for s in _sparks:
		s.t += d
		if s.t < s.life:
			s.p += s.v * d
			s.v = (s.v as Vector2) * 0.96 + Vector2(0, 40.0 * d)
			keep.append(s)
	_sparks = keep
	_update(d)
	queue_redraw()
	if _sparks.is_empty() and not _animated:
		set_process(false)

## À surcharger : animation continue (halo qui respire…). `_animated` = vrai tant que le puzzle en a besoin.
func _update(_d: float) -> void:
	pass

func draw_sparks() -> void:
	for s in _sparks:
		var k: float = 1.0 - float(s.t) / float(s.life)
		var c: Color = s.c
		draw_circle(s.p, float(s.s) * (0.6 + k), Color(c.r, c.g, c.b, k))

# ------------------------------------------------------------------ dessin

## Tracé d'une rune (halo large et transparent, puis trait net).
func draw_rune(idx: int, c: Vector2, r: float, col: Color, glow: float = 0.0, width: float = 3.0) -> void:
	for st in RUNES[idx % RUNES.size()]:
		var pts := PackedVector2Array()
		for p in st:
			pts.append(c + (p as Vector2) * r)
		if glow > 0.01:
			draw_polyline(pts, Color(col.r, col.g, col.b, 0.22 * glow), width + 9.0 * glow, true)
			draw_polyline(pts, Color(col.r, col.g, col.b, 0.35 * glow), width + 4.0 * glow, true)
		draw_polyline(pts, col, width, true)

## Dalle de pierre (fond, biseau, fissures légères).
func draw_slab(rc: Rect2, tint: Color, seed_i: int = 0) -> void:
	draw_rect(rc, tint)
	draw_rect(rc, Color(1, 1, 1, 0.07), false, 1.0)
	draw_line(rc.position + Vector2(1, 1), rc.position + Vector2(rc.size.x - 1, 1), Color(1, 1, 1, 0.12), 1.0)
	draw_line(rc.position + Vector2(1, rc.size.y - 1), rc.end - Vector2(1, 1), Color(0, 0, 0, 0.35), 2.0)
	var h := absi(seed_i * 7919) % 100
	var a := rc.position + Vector2(rc.size.x * (0.2 + h * 0.004), 0)
	draw_polyline(PackedVector2Array([a, a + Vector2(rc.size.x * 0.1, rc.size.y * 0.3), a + Vector2(-rc.size.x * 0.05, rc.size.y * 0.55)]), Color(0, 0, 0, 0.28), 1.0)

## Bougie dessinée : soucoupe de laiton, fût de cire ombré en cylindre, bord fondu, coulures, mèche et flamme en trois couches
## (halo doux, goutte orange, cœur jaune puis blanc). `fl` = scintillement (≈1), `t` = temps en secondes ; `x` centre, `base_y` pied.
func draw_candle(x: float, base_y: float, h: float, w: float, fl: float, t: float) -> void:
	var top := base_y - h
	var fy := top - 4.0
	for k in 18:
		var rr := 54.0 - k * 2.8
		draw_circle(Vector2(x, fy - 6.0), rr, Color(1.0, 0.58 + k * 0.01, 0.22, (0.006 + k * 0.0016) * fl))
	var dish := Color("a07a3c")
	draw_colored_polygon(PackedVector2Array([Vector2(x - w * 1.9, base_y + 5), Vector2(x - w * 1.5, base_y), Vector2(x + w * 1.5, base_y), Vector2(x + w * 1.9, base_y + 5)]), dish)
	draw_line(Vector2(x - w * 1.9, base_y + 5), Vector2(x + w * 1.9, base_y + 5), Color("5e4420"), 1.5)
	draw_line(Vector2(x - w * 1.5, base_y), Vector2(x + w * 1.5, base_y), Color("e0c078"), 1.0)
	var cols := [Color("a89870"), Color("cdbd92"), Color("ecdeb4"), Color("f6ecca"), Color("e2d3a6"), Color("b9a97c"), Color("8f805a")]
	var sw := w * 2.0 / cols.size()
	for i in cols.size():
		draw_rect(Rect2(x - w + i * sw, top, sw + 0.6, h), cols[i])
	for dr in [[-0.55, 0.32], [0.35, 0.5], [0.8, 0.2]]:
		var dx: float = x + w * float(dr[0])
		draw_line(Vector2(dx, top), Vector2(dx, top + h * float(dr[1])), Color("f2e8c6"), 1.6)
		draw_circle(Vector2(dx, top + h * float(dr[1])), 1.1, Color("f2e8c6"))
	draw_colored_polygon(PackedVector2Array([Vector2(x - w, top), Vector2(x - w * 0.55, top - 2.2), Vector2(x + w * 0.55, top - 2.2), Vector2(x + w, top), Vector2(x + w * 0.5, top + 2.0), Vector2(x - w * 0.5, top + 2.0)]), Color("faf0cf"))
	draw_circle(Vector2(x, top), w * 0.45, Color(1.0, 0.78, 0.4, 0.9))
	draw_line(Vector2(x, top), Vector2(x, top - 5.0), Color("2a1c12"), 1.4)
	var sway := sin(t * 7.0 + x) * 1.2 * fl
	var fh := 17.0 * fl
	var fw := 5.2
	for layer in 3:
		var kh := fh * (1.0 - layer * 0.3)
		var kw := fw * (1.0 - layer * 0.34)
		var c: Color = [Color(1.0, 0.5, 0.14, 0.85), Color(1.0, 0.78, 0.28), Color(1.0, 0.97, 0.82)][layer]
		var pts := PackedVector2Array()
		for i in 15:
			var u := float(i) / 14.0
			var ww := kw * sin(u * PI) * (1.0 - 0.35 * u)
			pts.append(Vector2(x + sway * u * u - ww, fy - 2.0 - kh * u))
		for i in range(14, -1, -1):
			var u := float(i) / 14.0
			var ww := kw * sin(u * PI) * (1.0 - 0.35 * u)
			pts.append(Vector2(x + sway * u * u + ww, fy - 2.0 - kh * u))
		draw_colored_polygon(pts, c)
