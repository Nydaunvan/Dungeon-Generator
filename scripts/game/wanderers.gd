class_name Wanderers
extends Node
## Errance des monstres (patrouille, poursuite en ligne droite) et du marchand itinérant. Portage du ticker JS (500 ms).

signal merchant_moved
signal monsters_moved

const TICK := 0.5
const CHASE_CHANCE := 0.25
const WANDER_CHANCE := 0.15
const WANDER_CHANCE_BOSS := 0.10
## Après un combat (victoire ou fuite) : nombre de pas de monstres (0,5 s chacun) pendant lesquels aucun ne poursuit le joueur ni ne
## s'approche de lui ; et distance minimale que garde un monstre qui rôde avec les autres (pas de combat sur combat).
const CALM_TICKS := 8
const CALM_DIST := 6
const PATROL_GAP := 5
## À l'arrivée dans un niveau (ou à la reprise d'une sauvegarde) : même répit qu'après un combat, plus long, pour laisser le temps au joueur d'arriver.
const ARRIVAL_CALM_TICKS := 24

var gs: GameState
var ctrl: CombatController
var inter: Interactions        # hache pendulaire : elle frappe encore le groupe qui reste sur sa case
var rig: PlayerRig
var level: Dictionary = {}
var grid: DungeonGrid
var view: LevelView
var paused_if: Callable = Callable()   # () -> bool : une fenêtre est ouverte, le volet est déployé…
var settled_if: Callable = Callable()  # () -> bool : le jeu est au repos (partie classée : un pas de monstre ne tombe qu'à ce moment-là)
var engage_pending: bool = false       # un monstre est arrivé au contact : le combat s'engage dans un instant
var _acc: float = 0.0
var _zones: Dictionary = {}            # id -> { Vector2i: true }

func setup(state: GameState, controller: CombatController, r: PlayerRig) -> void:
	gs = state
	ctrl = controller
	rig = r

func bind_level(lvl: Dictionary, g: DungeonGrid, v: LevelView) -> void:
	level = lvl
	grid = g
	view = v
	_zones.clear()
	_acc = 0.0
	gs.stats["calmTicks"] = maxi(int(gs.stats.get("calmTicks", 0)), ARRIVAL_CALM_TICKS)
	# monstres qui ont changé de place lors d'un passage précédent ou avant une sauvegarde
	var st_all: Dictionary = gs.level_state(lvl).monsters
	for m in lvl.get("monsters", []):
		var st: Dictionary = st_all.get(str(m.id), {})
		if not st.is_empty() and st.alive and (int(st.x) != int(m.x) or int(st.y) != int(m.y)):
			v.entities.move_monster(str(m.id), int(st.x), int(st.y), true)
	var tm = lvl.get("travelingMerchant")
	if tm is Dictionary:
		var ls := gs.level_state(lvl)
		if not ls.has("merchant"):
			ls["merchant"] = {"x": int(tm.x), "y": int(tm.y), "discovered": false, "offers": null}
		var m: Dictionary = ls.merchant
		v.entities.add_merchant(int(m.x), int(m.y), bool(lvl.get("outdoor", false)))

func merchant() -> Dictionary:
	if level.is_empty() or not (level.get("travelingMerchant") is Dictionary):
		return {}
	return gs.level_state(level).get("merchant", {})

func _process(delta: float) -> void:
	if grid == null or gs.game_over or gs.won or RunLog.replaying:
		return        # en rejeu, les pas des monstres viennent du journal (voir replay_tick)
	_acc += delta
	if _acc < TICK:
		return
	if RunLog.ranked() and settled_if.is_valid() and not settled_if.call():
		return        # partie classée : on attend le repos du jeu (le pas n'est pas perdu, il tombe à la première image calme)
	_acc = 0.0
	if ctrl.in_combat() or (paused_if.is_valid() and paused_if.call()):
		return
	RunLog.rec("w")
	_tick()

## Rejeu : un pas de monstres enregistré.
func replay_tick() -> void:
	if grid != null and not gs.game_over and not gs.won:
		_tick()

## Rejeu : l'engagement du combat enregistré (le minuteur d'origine n'existe pas en rejeu).
func replay_engage() -> void:
	_fire_engage()

# ------------------------------------------------------------------ helpers

func _monster_cells(except_id: String = "") -> Dictionary:
	var out := {}
	var ls := gs.level_state(level)
	for m in level.get("monsters", []):
		var st: Dictionary = ls.monsters.get(str(m.id), {})
		if st.is_empty() or not st.alive or st.hidden or str(m.id) == except_id:
			continue
		out[Vector2i(int(st.x), int(st.y))] = true
	return out

func _free(p: Vector2i, except_id: String, include_merchant: bool = true) -> bool:
	if not grid.is_walkable(p.x, p.y):
		return false
	if p == Vector2i(rig.gx, rig.gy):
		return false
	if (_trap_cells.has(p) if _cache_on else _active_trap_at(p)):
		return false
	if (_occupied(p, except_id) if _cache_on else _monster_cells(except_id).has(p)):
		return false
	if include_merchant:
		var mm := merchant()
		if not mm.is_empty() and p == Vector2i(int(mm.x), int(mm.y)):
			return false
	return true

## Piège encore actif (ni désamorcé, ni pris, ni caché) sur la case : aucun monstre ne le franchit, même dans sa zone de patrouille ou en poursuite.
func _active_trap_at(p: Vector2i) -> bool:
	for it in level.get("items", []):
		if not ["trap", "pendulum"].has(str(it.get("type", ""))) or int(it.x) != p.x or int(it.y) != p.y:
			continue
		var st: Dictionary = ((gs.level_states.get(str(level.id), {}) as Dictionary).get("items_state", {}) as Dictionary).get(str(it.id), {})   # lecture seule (item_state créerait l'entrée)
		if not (st.get("taken", false) or st.get("disarmed", false) or st.get("hidden", bool(it.get("startHidden", false)))):
			return true
	return false

## Zone de patrouille : cases atteignables en `radius` pas depuis (ox, oy).
func _zone(key: String, ox: int, oy: int, radius: int) -> Dictionary:
	if _zones.has(key):
		return _zones[key]
	var seen := {Vector2i(ox, oy): 0}
	var queue: Array = [Vector2i(ox, oy)]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		var d: int = seen[c]
		if d >= radius:
			continue
		for v in DungeonGrid.DIRS:
			var n: Vector2i = c + v
			if not seen.has(n) and grid.is_walkable(n.x, n.y):
				seen[n] = d + 1
				queue.append(n)
	_zones[key] = seen
	return seen

func _has_los(from: Vector2i, to: Vector2i) -> bool:
	if from.x != to.x and from.y != to.y:
		return false
	var step := Vector2i(signi(to.x - from.x), signi(to.y - from.y))
	var c := from + step
	while c != to:
		if not grid.is_walkable(c.x, c.y):
			return false
		c += step
	return true

func _wander_target(from: Vector2i, zone: Dictionary, except_id: String, avoid: Vector2i = Vector2i(-1, -1)) -> Vector2i:
	var dirs := DungeonGrid.DIRS.duplicate()
	GameRng.shuffle("wander", dirs)
	var others := {} if _cache_on else _monster_cells(except_id)
	for v in dirs:
		var n: Vector2i = from + v
		if zone.has(n) and _free(n, except_id) and (_apart_fast(n, except_id, from) if _cache_on else _apart(n, others, from)) and (avoid.x < 0 or absi(n.x - avoid.x) + absi(n.y - avoid.y) >= CALM_DIST):
			return n
	return Vector2i(-1, -1)

## Un monstre qui rôde ne s'approche pas d'un autre monstre (sauf s'il l'était déjà : il peut s'en éloigner).
func _apart(n: Vector2i, others: Dictionary, from: Vector2i = Vector2i(-1, -1)) -> bool:
	for c in others:
		var d: int = absi(c.x - n.x) + absi(c.y - n.y)
		if d < PATROL_GAP and (from.x < 0 or d <= absi(c.x - from.x) + absi(c.y - from.y)):
			return false
	return true

# ------------------------------------------------------------------ cache du pas (mêmes résultats que les parcours complets, sans les refaire à chaque monstre)

var _cache_on := false
var force_slow := false            # tests : parcours complets d'origine, pour comparer les résultats
var _occ: Dictionary = {}          # case -> nombre de monstres vivants et visibles
var _trap_cells: Dictionary = {}   # cases portant un piège encore actif
var _ms: Dictionary = {}           # états des monstres du niveau

func _build_cache(ls: Dictionary) -> void:
	_ms = ls.monsters
	_occ = {}
	for m in level.get("monsters", []):
		var st: Dictionary = _ms.get(str(m.id), {})
		if st.is_empty() or not st.alive or st.hidden:
			continue
		var k := Vector2i(int(st.x), int(st.y))
		_occ[k] = int(_occ.get(k, 0)) + 1
	_trap_cells = {}
	for it in level.get("items", []):
		if ["trap", "pendulum"].has(str(it.get("type", ""))):
			var p := Vector2i(int(it.x), int(it.y))
			if _active_trap_at(p):
				_trap_cells[p] = true
	_cache_on = not force_slow

## Un monstre autre que `except_id` occupe-t-il la case ?
func _occupied(p: Vector2i, except_id: String) -> bool:
	var n := int(_occ.get(p, 0))
	if n == 0:
		return false
	if except_id != "":
		var st: Dictionary = _ms.get(except_id, {})
		if not st.is_empty() and st.alive and not st.hidden and int(st.x) == p.x and int(st.y) == p.y:
			n -= 1
	return n > 0

## Même règle que `_apart`, en ne regardant que les cases à moins de PATROL_GAP pas de `n`.
func _apart_fast(n: Vector2i, except_id: String, from: Vector2i) -> bool:
	for dx in range(-PATROL_GAP + 1, PATROL_GAP):
		var rem := PATROL_GAP - 1 - absi(dx)
		for dy in range(-rem, rem + 1):
			var c := Vector2i(n.x + dx, n.y + dy)
			if not _occupied(c, except_id):
				continue
			var d := absi(dx) + absi(dy)
			if from.x < 0 or d <= absi(c.x - from.x) + absi(c.y - from.y):
				return false
	return true

# ------------------------------------------------------------------ tick

func _tick() -> void:
	RunLog.trace.append("w t=%d p=%d,%d st=%s lvl=%s" % [GameClock.ms, rig.gx, rig.gy, GameRng.export_state().states.get("wander", "?"), str(level.id)])
	if inter != null:
		inter.pendulum_idle_tick()
		inter.mech.tick()
	if gs.game_over:
		return
	var ls := gs.level_state(level)
	var player := Vector2i(rig.gx, rig.gy)
	var movers: Array = []
	for m in level.get("monsters", []):
		var st: Dictionary = ls.monsters.get(str(m.id), {})
		if st.is_empty() or not st.alive or st.hidden:
			continue
		movers.append({"def": m, "st": st, "pos": Vector2i(int(st.x), int(st.y))})
	# meneur : le monstre avec vue directe sur le joueur le plus proche
	var lead := ""
	var best := 1 << 30
	for e in movers:
		var d: int = absi(e.pos.x - player.x) + absi(e.pos.y - player.y)
		if d > 1 and d < best and _has_los(e.pos, player):
			best = d
			lead = str(e.def.id)
	_build_cache(ls)
	var calm := int(gs.stats.get("calmTicks", 0)) > 0
	if calm:
		gs.stats["calmTicks"] = int(gs.stats.calmTicks) - 1
	var engaged := false
	for e in movers:
		var id := str(e.def.id)
		var p: Vector2i = e.pos
		if absi(p.x - player.x) + absi(p.y - player.y) <= 1:
			continue
		var target := Vector2i(-1, -1)
		if id == lead and not calm:
			if GameRng.f("wander") < CHASE_CHANCE:
				var step := Vector2i(signi(player.x - p.x), signi(player.y - p.y))
				if _free(p + step, id):
					target = p + step
		elif int(e.def.get("patrolRadius", 0)) > 0:
			if GameRng.f("wander") < (WANDER_CHANCE_BOSS if bool(e.def.get("isBoss", false)) else WANDER_CHANCE):
				var zone := _zone(id, int(e.def.x), int(e.def.y), int(e.def.patrolRadius))
				target = _wander_target(p, zone, id, player if calm else Vector2i(-1, -1))
		if target.x < 0:
			continue
		var old_k := Vector2i(int(e.st.x), int(e.st.y))
		_occ[old_k] = int(_occ.get(old_k, 1)) - 1
		e.st["x"] = target.x
		e.st["y"] = target.y
		_occ[target] = int(_occ.get(target, 0)) + 1
		if ctrl.combat != null:
			ctrl.combat.mark_monsters_dirty()
		view.entities.move_monster(id, target.x, target.y)
		if absi(target.x - player.x) + absi(target.y - player.y) <= 1:
			engaged = true
	_cache_on = false
	_tick_merchant()
	if engaged or movers.any(func(e): return int(e.st.x) != int(e.pos.x) or int(e.st.y) != int(e.pos.y)):
		monsters_moved.emit()
	if engaged:
		# le monstre arrive au contact : on attend la fin du glissement avant d'engager le combat
		engage_pending = true
		if not RunLog.replaying:
			get_tree().create_timer(0.45).timeout.connect(_fire_engage)

func _fire_engage() -> void:
	engage_pending = false
	RunLog.rec("e")
	if not gs.game_over:
		_engage_when_free()

## Le combat ne s'engage jamais derrière une fenêtre ouverte (boutique…) : on attend qu'elle se ferme.
func _engage_when_free() -> void:
	while paused_if.is_valid() and paused_if.call() and not gs.game_over:
		await get_tree().process_frame
	if not gs.game_over:
		ctrl.refresh()

func _tick_merchant() -> void:
	var mm := merchant()
	if mm.is_empty():
		return
	var tm: Dictionary = level.travelingMerchant
	if true:   # le marchand ambulant ne bouge plus : place fixe contre un mur de fond
		return
	var zone := _zone("__merchant", int(tm.x), int(tm.y), int(tm.patrolRadius))
	var t := _wander_target(Vector2i(int(mm.x), int(mm.y)), zone, "")
	if t.x < 0:
		return
	mm["x"] = t.x
	mm["y"] = t.y
	view.entities.move_merchant(t.x, t.y)
	merchant_moved.emit()
