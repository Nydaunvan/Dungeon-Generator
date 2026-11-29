class_name MechEvents
extends RefCounted
## Événements de donjon générés : combinaisons de leviers ou de vannes, braseros à allumer ensemble, dalles à runes, cloches, statues à orienter, livres-clés, autel
## d'offrande, mur fissuré, prisonnier en cage, fosse à franchir. Ce sont des OBJETS ajoutés au niveau (aucune case de carte ne change) ; la récompense est un
## coffre caché que le mécanisme révèle. Passage à part, avec son propre générateur par niveau (seedé par l'identifiant du niveau) : il ne consomme AUCUN
## tirage du hasard général, donc ne change ni la carte, ni les monstres, ni le butin d'une graine (même principe que la hache pendulaire).
## Réglages : TrapRules.DEFAULTS (mechChancePct, mechMinLevel, mechMaxPerLevel et les poids mechW_*), carte « Événements de donjon » de l'atelier.

const KINDS := ["levers", "valves", "braziers", "plates", "bells", "statues", "tomes", "offering", "crack", "prisoner", "chasm"]
const PLAQUE_NEAR := 4      # la plaque est à au plus 4 pas du plus proche levier/vanne/statue…
const PLAQUE_FAR := 8       # … et à au plus 8 pas du plus éloigné (paliers élargis ensuite jusqu'à NEAR)
const NEAR := 12            # pas maximum entre les éléments d'un même événement et leur plaque d'indice

## Ajoute des événements aux niveaux `lvls` (modifie leurs `items`). `run_bonus` : échelle des dégâts/butins comme les autres pièges.
static func place(lvls: Array, cfg: Dictionary, run_bonus: int, trap_mult: float, legacy: bool = false) -> void:
	var s := TrapRules.cfg(cfg)
	var chance := float(s.mechChancePct)
	if legacy or chance <= 0.0 or float(s.mechMaxPerLevel) < 1.0:      # ancien labyrinthe : pas de coffres cachés, donc pas d'événements
		return
	for i in lvls.size():
		var lv: Dictionary = lvls[i]
		if i + 1 < int(s.mechMinLevel):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("mech|" + str(lv.id))
		var ctx := _context(lv)
		if ctx.is_empty():
			continue
		var n := 0
		var tried := {}
		var want := 0
		while want < int(s.mechMaxPerLevel):
			# le 1er événement suit la chance du niveau, les suivants (si le réglage en autorise plusieurs) deux fois moins souvent
			var p := minf(100.0, chance * trap_mult) / (1.0 if want == 0 else 2.0)
			if rng.randf() * 100.0 >= p:
				break
			want += 1
			var kind := _pick_kind(rng, s, tried)
			if kind == "":
				break
			tried[kind] = true
			if _build(kind, lv, ctx, rng, i, n, run_bonus):
				_add_reward(lv, i, n, run_bonus)
				n += 1

# ------------------------------------------------------------------ contexte du niveau

static func _context(lv: Dictionary) -> Dictionary:
	var rows: Array = lv.mapRows
	if lv.stairs.is_empty():
		return {}
	var grid: Array = []
	for r in rows:
		grid.append((r as String).split(""))
	var dist := DungeonGenerator.bfs(grid, int(lv.startX), int(lv.startY))
	var occupied := {}
	var specials: Array = [Vector2i(int(lv.startX), int(lv.startY))]
	for m in lv.monsters:
		occupied[DungeonGenerator._key(int(m.x), int(m.y))] = true
	for it in lv.items:
		occupied[DungeonGenerator._key(int(it.x), int(it.y))] = true
		if str(it.get("type", "")) == "fountain":
			specials.append(Vector2i(int(it.x), int(it.y)))
	for d in lv.doors:
		occupied[DungeonGenerator._key(int(d.x), int(d.y))] = true
		specials.append(Vector2i(int(d.x), int(d.y)))
	for st in lv.stairs:
		occupied[DungeonGenerator._key(int(st.x), int(st.y))] = true
		specials.append(Vector2i(int(st.x), int(st.y)))
	var tm = lv.get("travelingMerchant")
	if tm is Dictionary:
		specials.append(Vector2i(int(tm.x), int(tm.y)))
	# chemin forcé de l'arrivée à la sortie : on y évite dalles et braseros (un événement ne doit pas se déclencher « par accident »)
	var path := {}
	var cur := Vector2i(int(lv.stairs[0].x), int(lv.stairs[0].y))
	var guard := 0
	while int(dist[cur.y][cur.x]) > 0 and guard < 100000:
		guard += 1
		path[DungeonGenerator._key(cur.x, cur.y)] = true
		var nxt := Vector2i(-1, -1)
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nn: Vector2i = cur + d
			if nn.y >= 0 and nn.y < dist.size() and nn.x >= 0 and nn.x < dist[0].size() and int(dist[nn.y][nn.x]) >= 0 and int(dist[nn.y][nn.x]) == int(dist[cur.y][cur.x]) - 1:
				nxt = nn
				break
		if nxt.x < 0:
			break
		cur = nxt
	var rooms: Array = RoomMap.detect(rows)
	return {"rows": rows, "grid": grid, "dist": dist, "occupied": occupied, "specials": specials, "path": path, "rooms": rooms, "room_of": RoomMap.index(rooms)}

static func _pick_kind(rng: RandomNumberGenerator, s: Dictionary, tried: Dictionary) -> String:
	var total := 0.0
	for k in KINDS:
		if not tried.has(k):
			total += maxf(0.0, float(s.get("mechW_" + k, 0.0)))
	if total <= 0.0:
		return ""
	var r := rng.randf() * total
	for k in KINDS:
		if tried.has(k):
			continue
		r -= maxf(0.0, float(s.get("mechW_" + k, 0.0)))
		if r < 0.0:
			return k
	return ""

# ------------------------------------------------------------------ choix de cases

static func _wall_touch(rows: Array, x: int, y: int) -> bool:
	return DungeonGenerator._wall_at(rows, x + 1, y) or DungeonGenerator._wall_at(rows, x - 1, y) or DungeonGenerator._wall_at(rows, x, y + 1) or DungeonGenerator._wall_at(rows, x, y - 1)

## Cases libres du niveau : accessibles, à 2 cases au moins d'un point spécial et à 5 pas au moins de l'arrivée.
static func _free(ctx: Dictionary, want_wall: bool, off_path: bool, in_room: int) -> Array:
	var out: Array = []
	var rows: Array = ctx.rows
	for y in rows.size():
		for x in (rows[y] as String).length():
			var k := DungeonGenerator._key(x, y)
			if (rows[y] as String)[x] != "." or ctx.occupied.has(k) or int(ctx.dist[y][x]) < 5:
				continue
			if off_path and ctx.path.has(k):
				continue
			if want_wall and not _wall_touch(rows, x, y):
				continue
			var ri: int = int(ctx.room_of.get(Vector2i(x, y), -1))
			if in_room == 1 and ri < 0:
				continue
			if in_room == 0 and ri >= 0:
				continue
			var close := false
			for sp in ctx.specials:
				if maxi(absi(sp.x - x), absi(sp.y - y)) <= 1:
					close = true
					break
			if not close:
				out.append(Vector2i(x, y))
	return out

static func _steps(ctx: Dictionary, a: Vector2i) -> Array:
	return DungeonGenerator.bfs(ctx.grid, a.x, a.y)

static func _take(ctx: Dictionary, c: Vector2i) -> void:
	ctx.occupied[DungeonGenerator._key(c.x, c.y)] = true

## `k` cases d'un même coin du niveau : toutes à moins de `radius` pas de la 1re. Vide si le niveau n'en offre pas assez.
static func _cluster(ctx: Dictionary, pool: Array, k: int, radius: int, rng: RandomNumberGenerator) -> Array:
	if pool.size() < k:
		return []
	var shuffled: Array = pool.duplicate()
	for i in range(shuffled.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = tmp
	for first in shuffled.slice(0, mini(shuffled.size(), 12)):
		var from: Array = _steps(ctx, first)
		var near: Array = []
		for c in pool:
			var d := int(from[c.y][c.x])
			if c != first and d >= 1 and d <= radius:
				near.append(c)
		if near.size() < k - 1:
			continue
		var pick: Array = [first]
		var pool2: Array = near.duplicate()
		while pick.size() < k and not pool2.is_empty():
			var idx := rng.randi_range(0, pool2.size() - 1)
			var cand: Vector2i = pool2[idx]
			pool2.remove_at(idx)
			var okc := true
			for p in pick:
				if maxi(absi(p.x - cand.x), absi(p.y - cand.y)) < 2:    # jamais deux éléments collés
					okc = false
					break
			if okc:
				pick.append(cand)
		if pick.size() == k:
			return pick
	return []

## Case de la plaque d'indice. Deux règles : (1) elle se lit TOUJOURS avant le mécanisme : strictement plus près de l'arrivée que n'importe quel élément du groupe ;
## (2) elle reste tout près : on cherche d'abord à moins de PLAQUE_NEAR pas du plus proche élément et PLAQUE_FAR du plus éloigné, puis on élargit par paliers.
## Vide (-1, -1) si aucune case ne respecte (1) : l'événement est alors abandonné plutôt que de poser un indice après l'énigme.
static func _plaque_cell(ctx: Dictionary, cells: Array, rng: RandomNumberGenerator) -> Vector2i:
	var best_d := 1 << 20
	for c in cells:
		best_d = mini(best_d, int(ctx.dist[c.y][c.x]))
	var from: Array = []
	for c in cells:
		from.append(_steps(ctx, c))
	var tiers: Array = [[], [], []]
	for c in _free(ctx, true, false, -1):
		if int(ctx.dist[c.y][c.x]) >= best_d:
			continue
		var dmin := 1 << 20
		var dmax := 0
		for f in from:
			var d := int(f[c.y][c.x])
			if d < 0:
				dmin = 1 << 20
				break
			dmin = mini(dmin, d)
			dmax = maxi(dmax, d)
		if dmin < 2:
			continue
		if dmin <= PLAQUE_NEAR and dmax <= PLAQUE_FAR:
			tiers[0].append(c)
		elif dmin <= PLAQUE_NEAR + 3 and dmax <= PLAQUE_FAR + 4:
			tiers[1].append(c)
		elif dmin <= NEAR:
			tiers[2].append(c)
	for t in tiers:
		if not (t as Array).is_empty():
			return t[rng.randi_range(0, (t as Array).size() - 1)]
	return Vector2i(-1, -1)

## Coffre caché qui récompense l'événement : sur un mur, à quelques pas de `anchor` sans y être collé.
static func _reward_chest(lv: Dictionary, ctx: Dictionary, anchor: Vector2i, rng: RandomNumberGenerator, i: int, idx: int, run_bonus: int) -> Dictionary:
	var from: Array = _steps(ctx, anchor)
	var pool: Array = []
	for c in _free(ctx, true, true, -1):
		var d := int(from[c.y][c.x])
		if d >= 3 and d <= NEAR + 6:
			pool.append(c)
	if pool.is_empty():
		for c in _free(ctx, true, false, -1):
			var d2 := int(from[c.y][c.x])
			if d2 >= 3:
				pool.append(c)
	if pool.is_empty():
		return {}
	var spot: Vector2i = pool[rng.randi_range(0, pool.size() - 1)]
	_take(ctx, spot)
	var wall := "N"
	for w in [["N", 0, -1], ["E", 1, 0], ["S", 0, 1], ["O", -1, 0]]:
		if DungeonGenerator._wall_at(ctx.rows, spot.x + int(w[1]), spot.y + int(w[2])):
			wall = str(w[0])
			break
	var cid := "mech_%d_%d_chest" % [i, idx]
	var contents: Array = [{"id": cid + "_p", "name": L.t("common.potion_de_soin"), "icon": "@icon:potion_heal", "x": spot.x, "y": spot.y, "type": "potion", "heal": 14 + i * 8 + run_bonus * 2}]
	if rng.randf() < 0.5:
		contents.append({"id": cid + "_s", "name": L.t("common.potion_endurance"), "icon": "@icon:potion_endurance", "x": spot.x, "y": spot.y, "type": "potion", "staminaRestore": 20 + i * 9 + run_bonus * 3})
	var chest := {"id": cid, "name": L.t("rules.mech.coffre_cache"), "icon": "@icon:chest", "x": spot.x, "y": spot.y, "type": "chest", "wall": wall,
		"gold": 18 + i * 9 + run_bonus * 4 + rng.randi_range(0, 10), "contents": contents, "startHidden": true}
	lv.items.append(chest)
	return chest

## Or et XP versés à la résolution, en plus du coffre caché : portés par le premier élément de l'événement.
static func _add_reward(lv: Dictionary, i: int, idx: int, run_bonus: int) -> void:
	var pre := "mech_%d_%d" % [i, idx]
	for it in lv.items:
		if (str(it.id) == pre or str(it.id).begins_with(pre + "_")) and Mechanisms.has_effects(str(it.get("type", ""))):
			it["solveGold"] = 12 + i * 6 + run_bonus * 3
			it["solveXp"] = 10 + i * 5 + run_bonus * 2
			return

static func _item(lv: Dictionary, type: String, id: String, c: Vector2i, extra: Dictionary, name: String = "") -> Dictionary:
	var it := {"id": id, "name": name if name != "" else Mechanisms.default_name(type), "icon": {"switch": "@icon:misc_lever", "brazier": "🔥", "plate": "⬇️", "bell": "🔔", "statue": "🗿", "tome": "📖", "inscription": "📜", "offering": "🛐", "crack": "🧱", "prisoner": "⛓️", "chasm": "🕳️"}.get(type, "💎"), "x": c.x, "y": c.y, "type": type}
	var d := Mechanisms.defaults(type)
	for k in d:
		it[k] = d[k]
	for k in extra:
		it[k] = extra[k]
	lv.items.append(it)
	return it

static func _roman(n: int) -> String:
	return ["I", "II", "III", "IV", "V", "VI"][clampi(n, 0, 5)]

# ------------------------------------------------------------------ construction des événements

static func _build(kind: String, lv: Dictionary, ctx: Dictionary, rng: RandomNumberGenerator, i: int, idx: int, run_bonus: int) -> bool:
	var gid := "mg_%d_%d" % [i, idx]
	var pre := "mech_%d_%d" % [i, idx]
	match kind:
		"levers", "valves":
			var cells := _cluster(ctx, _free(ctx, true, true, -1), 3, 9, rng)
			if cells.is_empty():
				return false
			for c in cells:
				_take(ctx, c)
			var chest := _reward_chest(lv, ctx, cells[0], rng, i, idx, run_bonus)
			if chest.is_empty():
				return false
			var plaque := _plaque_cell(ctx, cells, rng)
			if plaque.x < 0:
				lv.items.erase(chest)
				return false
			var colors: Array = [0, 1, 2, 3, 4, 5]
			_shuffle(colors, rng)
			for k in 3:
				_take(ctx, cells[k])
				var ex := {"group": gid, "order": k + 1, "color": colors[k], "style": "valve" if kind == "valves" else "lever"}
				if k == 2:
					ex["switchRevealItemId"] = str(chest.id)
				_item(lv, "switch", "%s_%d" % [pre, k], cells[k], ex)
			_take(ctx, plaque)
			_item(lv, "inscription", pre + "_plaque", plaque, {"hintGroup": gid})
		"braziers":
			var cells := _cluster(ctx, _free(ctx, false, true, 1), 3, 6, rng)
			if cells.is_empty():
				return false
			for c in cells:
				_take(ctx, c)
			var chest := _reward_chest(lv, ctx, cells[0], rng, i, idx, run_bonus)
			if chest.is_empty():
				return false
			var plaque := _plaque_cell(ctx, cells, rng)
			if plaque.x < 0:
				lv.items.erase(chest)
				return false
			for k in 3:
				_take(ctx, cells[k])
				var ex := {"group": gid, "burnTicks": 44}
				if k == 2:
					ex["switchRevealItemId"] = str(chest.id)
				_item(lv, "brazier", "%s_%d" % [pre, k], cells[k], ex, "%s %s" % [Mechanisms.default_name("brazier"), _roman(k)])
			_take(ctx, plaque)
			_item(lv, "inscription", pre + "_plaque", plaque, {"hintGroup": gid})
		"plates":
			var cells := _cluster(ctx, _free(ctx, false, true, 1), 3, 7, rng)
			if cells.is_empty():
				return false
			for c in cells:
				_take(ctx, c)
			var chest := _reward_chest(lv, ctx, cells[0], rng, i, idx, run_bonus)
			if chest.is_empty():
				return false
			var plaque := _plaque_cell(ctx, cells, rng)
			if plaque.x < 0:
				lv.items.erase(chest)
				return false
			var syms: Array = [0, 1, 2, 3, 4, 5]
			_shuffle(syms, rng)
			for k in 3:
				_take(ctx, cells[k])
				var ex := {"group": gid, "order": k + 1, "symbol": syms[k], "trapDmgMin": 2 + int(i * 0.8) + int(run_bonus * 0.5), "trapDmgMax": 5 + int(i * 1.2) + run_bonus}
				if k == 2:
					ex["switchRevealItemId"] = str(chest.id)
				_item(lv, "plate", "%s_%d" % [pre, k], cells[k], ex)
			_take(ctx, plaque)
			_item(lv, "inscription", pre + "_plaque", plaque, {"hintGroup": gid})
		"bells":
			var cells := _cluster(ctx, _free(ctx, false, true, 1), 3, 8, rng)
			if cells.is_empty():
				return false
			for c in cells:
				_take(ctx, c)
			var chest := _reward_chest(lv, ctx, cells[0], rng, i, idx, run_bonus)
			if chest.is_empty():
				return false
			var plaque := _plaque_cell(ctx, cells, rng)
			if plaque.x < 0:
				lv.items.erase(chest)
				return false
			var notes: Array = [0, 1, 2]
			_shuffle(notes, rng)
			for k in 3:
				_take(ctx, cells[k])
				var ex := {"group": gid, "order": k + 1, "pitch": notes[k]}
				if k == 2:
					ex["switchRevealItemId"] = str(chest.id)
				_item(lv, "bell", "%s_%d" % [pre, k], cells[k], ex)
			_take(ctx, plaque)
			_item(lv, "inscription", pre + "_plaque", plaque, {"hintGroup": gid})
		"statues":
			var cells := _cluster(ctx, _free(ctx, false, true, 1), 3, 8, rng)
			if cells.is_empty():
				return false
			for c in cells:
				_take(ctx, c)
			var chest := _reward_chest(lv, ctx, cells[0], rng, i, idx, run_bonus)
			if chest.is_empty():
				return false
			var plaque := _plaque_cell(ctx, cells, rng)
			if plaque.x < 0:
				lv.items.erase(chest)
				return false
			for k in 3:
				_take(ctx, cells[k])
				var target := rng.randi_range(0, 3)
				var start := (target + rng.randi_range(1, 3)) % 4      # jamais déjà dans la bonne position au départ
				var ex := {"group": gid, "facing": start, "targetFacing": target}
				if k == 2:
					ex["switchRevealItemId"] = str(chest.id)
				_item(lv, "statue", "%s_%d" % [pre, k], cells[k], ex, "%s %s" % [L.t("rules.mech.gardien"), _roman(k)])
			_take(ctx, plaque)
			_item(lv, "inscription", pre + "_plaque", plaque, {"hintGroup": gid})
		"tomes":
			var rooms: Array = ctx.rooms.duplicate()
			_shuffle(rooms, rng)
			var cells: Array = []
			var pool: Array = _free(ctx, true, true, 1)
			for r in rooms:
				var cand: Array = pool.filter(func(c: Vector2i) -> bool: return (r.cells as Array).has(c))
				if not cand.is_empty():
					cells.append(cand[rng.randi_range(0, cand.size() - 1)])
				if cells.size() == 3:
					break
			if cells.size() < 3:      # pas assez de salles : on complète avec des recoins espacés d'au moins 5 cases (les pages se cherchent)
				var more: Array = _free(ctx, true, true, -1)
				_shuffle(more, rng)
				for c in more:
					var far := true
					for p in cells:
						if maxi(absi(p.x - c.x), absi(p.y - c.y)) < 5:
							far = false
							break
					if far:
						cells.append(c)
					if cells.size() == 3:
						break
			if cells.size() < 3:
				return false
			for c in cells:
				_take(ctx, c)
			var chest := _reward_chest(lv, ctx, cells[2], rng, i, idx, run_bonus)
			if chest.is_empty():
				return false
			var set := rng.randi_range(1, 3)
			for k in 3:
				_take(ctx, cells[k])
				var ex := {"group": gid, "text": L.t("rules.mech.page_%d_%d" % [set, k + 1])}
				if k == 2:
					ex["switchRevealItemId"] = str(chest.id)
				_item(lv, "tome", "%s_%d" % [pre, k], cells[k], ex, "%s %s" % [L.t("rules.mech.page"), _roman(k)])
		"offering":
			var pool: Array = _free(ctx, false, true, 1)
			if pool.is_empty():
				return false
			var spot: Vector2i = pool[rng.randi_range(0, pool.size() - 1)]
			_take(ctx, spot)
			var chest := _reward_chest(lv, ctx, spot, rng, i, idx, run_bonus)
			if chest.is_empty():
				return false
			_item(lv, "offering", pre, spot, {"style": "altar" if rng.randf() < 0.5 else "scale", "offerMode": "gold", "offerGold": 30 + i * 12 + run_bonus * 8,
				"offerHealPct": 30, "switchRevealItemId": str(chest.id)})
		"crack":
			var pool: Array = []
			for c in _free(ctx, true, true, -1):      # de préférence un cul-de-sac : le mur fissuré garde un passage secret
				var open_n := 0
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if not DungeonGenerator._wall_at(ctx.rows, c.x + d.x, c.y + d.y):
						open_n += 1
				if open_n <= 1:
					pool.append(c)
			if pool.is_empty():
				pool = _free(ctx, true, true, -1)
			if pool.is_empty():
				return false
			var spot: Vector2i = pool[rng.randi_range(0, pool.size() - 1)]
			_take(ctx, spot)
			var chest := _reward_chest(lv, ctx, spot, rng, i, idx, run_bonus)
			if chest.is_empty():
				return false
			var wall := "N"
			for w in [["N", 0, -1], ["E", 1, 0], ["S", 0, 1], ["O", -1, 0]]:
				if DungeonGenerator._wall_at(ctx.rows, spot.x + int(w[1]), spot.y + int(w[2])):
					wall = str(w[0])
					break
			_item(lv, "crack", pre, spot, {"wall": wall, "crackForce": 40 + i * 6, "trapDmgMin": 1 + int(i * 0.5), "trapDmgMax": 3 + i + int(run_bonus * 0.5), "switchRevealItemId": str(chest.id)})
		"prisoner":
			var pool: Array = _free(ctx, true, true, -1)
			if pool.is_empty():
				return false
			var spot: Vector2i = pool[rng.randi_range(0, pool.size() - 1)]
			var from: Array = _steps(ctx, spot)
			var kpool: Array = []
			for c in _free(ctx, false, false, -1):
				var d := int(from[c.y][c.x])
				if d >= 5 and d <= 30 and int(ctx.dist[c.y][c.x]) <= int(ctx.dist[spot.y][spot.x]) + 6:
					kpool.append(c)
			if kpool.is_empty():
				return false
			var kc: Vector2i = kpool[rng.randi_range(0, kpool.size() - 1)]
			_take(ctx, spot)
			_take(ctx, kc)
			var chest := _reward_chest(lv, ctx, spot, rng, i, idx, run_bonus)
			if chest.is_empty():
				return false
			var wall := "N"
			for w in [["N", 0, -1], ["E", 1, 0], ["S", 0, 1], ["O", -1, 0]]:
				if DungeonGenerator._wall_at(ctx.rows, spot.x + int(w[1]), spot.y + int(w[2])):
					wall = str(w[0])
					break
			_item(lv, "prisoner", pre, spot, {"wall": wall, "needKey": true, "rewardGold": 20 + i * 10 + run_bonus * 5,
				"text": L.t("rules.mech.prisoner_text_%d" % rng.randi_range(1, 3)), "switchRevealItemId": str(chest.id)})
			lv.items.append({"id": pre + "_key", "name": L.t("rules.mech.cle_cage"), "icon": "@icon:misc_key", "x": kc.x, "y": kc.y, "type": "key", "opensDoorId": pre})
		"chasm":
			var pool: Array = []
			for c in _free(ctx, false, false, 0):
				if ctx.path.has(DungeonGenerator._key(c.x, c.y)) and DungeonGenerator._corridor_axis(ctx.rows, c.x, c.y) != "":
					pool.append(c)
			if pool.is_empty():
				return false
			var spot: Vector2i = pool[rng.randi_range(0, pool.size() - 1)]
			var need := rng.randf() < 0.5
			var kc := Vector2i(-1, -1)
			if need:
				var kpool: Array = []
				for c in _free(ctx, false, false, -1):
					if int(ctx.dist[c.y][c.x]) < int(ctx.dist[spot.y][spot.x]) - 2:     # la corde se trouve AVANT la fosse
						kpool.append(c)
				if kpool.is_empty():
					need = false
				else:
					kc = kpool[rng.randi_range(0, kpool.size() - 1)]
			_take(ctx, spot)
			_item(lv, "chasm", pre, spot, {"needKey": need, "trapDmgMin": 2 + int(i * 0.8) + int(run_bonus * 0.5), "trapDmgMax": 5 + int(i * 1.2) + run_bonus})
			if need:
				_take(ctx, kc)
				lv.items.append({"id": pre + "_rope", "name": L.t("rules.mech.corde"), "icon": "@icon:misc_key", "x": kc.x, "y": kc.y, "type": "key", "opensDoorId": pre})
	return true

static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t
