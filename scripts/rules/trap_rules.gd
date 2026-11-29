class_name TrapRules
extends RefCounted
## Règles des pièges : réglages (avec défauts), types de piège, méthodes de désamorçage, chances, tirage de l'offre
## (méthodes et puzzle proposés) et récompenses. Logique pure : aucune interface, tout est testable sans scène.

## Tous les réglages sont numériques (0 / 1 pour les interrupteurs) pour tenir dans `cfg.trapSettings`.
const DEFAULTS := {
	"base": 15.0, "rogueBonus": 12.0, "assassinBonus": 6.0, "dexBonus": 0.5, "dexCap": 10.0, "min": 10.0, "max": 95.0,
	"critExtraDmg": 50.0, "dmgPctMin": 15.0, "dmgPctMax": 30.0,
	# méthodes
	"methodCount": 3.0, "statBonus": 2.5, "forceBase": 45.0, "forceFailPct": 125.0, "dispelBase": 40.0, "dispelStaCost": 12.0,
	"probeBase": 65.0, "probeBonus": 20.0, "volunteerBase": 55.0, "volunteerDmgPct": 35.0, "bypassBase": 45.0, "bypassDmgPct": 40.0,
	"exertBase": 70.0, "exertStaPct": 35.0, "exertDmgPct": 60.0,
	# puzzles
	"puzzleChancePct": 50.0, "puzzleTwistsOn": 1.0, "skipDmgPct": 200.0,
	"puzzleRuneOn": 1.0, "puzzleRuneLen": 5.0, "puzzleRuneErrors": 1.0,
	"puzzleWireOn": 1.0, "puzzleWireCount": 5.0, "puzzleWireErrors": 0.0,
	"puzzleRiddleOn": 1.0, "puzzleRiddleCount": 2.0, "puzzleRiddleErrors": 1.0,
	"puzzleTilesOn": 1.0, "puzzleTilesRows": 5.0, "puzzleTilesErrors": 1.0,
	# récompenses
	"rewardChancePct": 15.0, "rewardPerfectPct": 60.0, "puzzleRewardPct": 70.0,
	"rewardGoldMin": 15.0, "rewardGoldMax": 60.0, "rewardXp": 12.0, "rewardHealPct": 30.0,
	# hache pendulaire (piège de couloir : esquive au passage, désactivé par un levier de contrepoids)
	"pendulumChancePct": 35.0, "pendulumMinLevel": 2.0, "pendulumDodgeBase": 55.0, "pendulumDexBonus": 3.0,
	"pendulumMin": 25.0, "pendulumMax": 92.0, "pendulumDmgPct": 130.0,
	# événements de donjon (MechEvents) : chance par niveau, niveau minimum, nombre maximal, poids de chaque famille
	"mechChancePct": 50.0, "mechMinLevel": 1.0, "mechMaxPerLevel": 2.0,
	"mechW_levers": 3.0, "mechW_valves": 2.0, "mechW_braziers": 2.0, "mechW_plates": 2.0, "mechW_bells": 2.0, "mechW_statues": 2.0,
	"mechW_tomes": 2.0, "mechW_offering": 2.0, "mechW_crack": 2.0, "mechW_prisoner": 2.0, "mechW_chasm": 1.0,
}

## Méthodes : icône, caractéristique qui compte, cible du jet.
const METHODS := {
	"disarm": {"icon": "🔓", "stat": "dex"},
	"force": {"icon": "🔨", "stat": "force"},
	"dispel": {"icon": "🔮", "stat": "int"},
	"probe": {"icon": "🔍", "stat": "int"},
	"sacrifice": {"icon": "⚗️", "stat": ""},
	"volunteer": {"icon": "🛡️", "stat": "con"},
	"bypass": {"icon": "🌀", "stat": "dex"},
	"exert": {"icon": "💪", "stat": "con"},   # toujours proposé en plus des méthodes tirées : coûte de l'endurance à tout le groupe
}

## Types de piège : les méthodes et puzzles « naturels » (poids ×4 au tirage) et ceux qui restent possibles, plus rares (poids ×1) : un piège peut ainsi
## proposer des solutions inattendues (forcer une rune, sonder des pointes…), ce qui varie les offres d'un même donjon.
const TYPES := [
	{"id": "spikes", "icon": "🗡️", "methods": ["disarm", "force", "sacrifice", "bypass"], "extra_methods": ["probe", "volunteer"], "puzzles": ["tiles", "wires"], "extra_puzzles": ["riddle", "rune"]},
	{"id": "dart", "icon": "🏹", "methods": ["disarm", "bypass", "volunteer", "probe"], "extra_methods": ["force", "sacrifice"], "puzzles": ["wires", "tiles"], "extra_puzzles": ["riddle", "rune"]},
	{"id": "pit", "icon": "🕳️", "methods": ["bypass", "volunteer", "sacrifice", "probe"], "extra_methods": ["dispel", "force"], "puzzles": ["riddle", "tiles", "rune"], "extra_puzzles": ["wires"]},
	{"id": "gas", "icon": "☁️", "methods": ["disarm", "volunteer", "sacrifice", "dispel"], "extra_methods": ["probe", "bypass"], "puzzles": ["wires", "rune"], "extra_puzzles": ["riddle", "tiles"]},
	{"id": "rune", "icon": "🔥", "methods": ["dispel", "probe", "sacrifice", "disarm"], "extra_methods": ["force", "volunteer"], "puzzles": ["rune", "riddle"], "extra_puzzles": ["wires", "tiles"]},
]
const NATIVE_WEIGHT := 4.0
const EXTRA_WEIGHT := 1.0
const PUZZLES := ["rune", "wires", "riddle", "tiles"]
const PUZZLE_ICONS := {"rune": "ᚱ", "wires": "🧵", "riddle": "📜", "tiles": "▦"}
const SACRIFICE_EXCLUDED := ["key"]      # tout objet du sac peut être sacrifié, sauf les clés

## Forçage pour les captures / tests : {"kind": id, "methods": [ids], "puzzle": id}.
static var debug_offer: Dictionary = {}

## Réglages du jeu : valeurs de `cfg.trapSettings` (si présentes et lisibles) sur les défauts.
static func cfg(game_cfg: Dictionary) -> Dictionary:
	var o: Dictionary = DEFAULTS.duplicate()
	var c = game_cfg.get("trapSettings", {})
	if c is Dictionary:
		for k in o.keys():
			var v = c.get(k)
			if v != null and (v is float or v is int or (v is String and v.is_valid_float())):
				o[k] = float(v)
	o["max"] = maxf(o.max, o.min)
	o["dmgPctMax"] = maxf(o.dmgPctMax, o.dmgPctMin)
	o["dexCap"] = maxf(o.dexCap, 0.0)
	o["methodCount"] = clampf(o.methodCount, 2.0, 4.0)
	return o

## Chance (0-100) qu'un héros esquive la hache pendulaire : base + Dextérité au-dessus de 10 (+ bonus des classes de voleur), bornée.
static func pendulum_dodge(c: Dictionary, s: Dictionary) -> int:
	var raw: float = float(s.pendulumDodgeBase) + maxf(0.0, float(c.get("effDex", c.get("dex", 10))) - 10.0) * float(s.pendulumDexBonus)
	var cid := str(c.get("classId", ""))
	if cid == "class_rogue" or cid == "class_thief":
		raw += float(s.rogueBonus) * 0.5
	elif cid == "class_assassin":
		raw += float(s.assassinBonus) * 0.5
	var lo: float = float(s.pendulumMin)
	return int(round(clampf(raw, lo, maxf(lo, float(s.pendulumMax)))))

## Type du piège : celui de son décor (`trapKind` : spikes, dart, pit, gas) ; à défaut, stable d'après son identifiant.
static func kind_of(item: Dictionary) -> Dictionary:
	var tk := str(item.get("trapKind", ""))
	for t in TYPES:
		if t.id == tk:
			return t
	return TYPES[absi(str(item.get("id", "")).hash()) % TYPES.size()]

static func kind_by_id(id: String) -> Dictionary:
	for t in TYPES:
		if t.id == id:
			return t
	return TYPES[0]

## Objets du sac que l'on peut sacrifier : indices dans `gs.inventory`.
static func sacrifice_candidates(gs: GameState) -> Array:
	var out: Array = []
	for i in gs.inventory.size():
		if not SACRIFICE_EXCLUDED.has(str(gs.inventory[i].get("type", ""))):
			out.append(i)
	return out

static func puzzle_enabled(s: Dictionary, id: String) -> bool:
	match id:
		"rune": return float(s.puzzleRuneOn) > 0.5
		"wires": return float(s.puzzleWireOn) > 0.5
		"riddle": return float(s.puzzleRiddleOn) > 0.5
		"tiles": return float(s.puzzleTilesOn) > 0.5
	return false

## Offres déjà tirées dans la partie (tous les niveaux du donjon) : {"methods": {id: n}, "puzzles": {id: n}}. Sert à varier les offres : plus une méthode
## ou un puzzle a déjà été proposé, moins il a de chances de l'être de nouveau. Rien n'est ajouté à la sauvegarde : on relit les offres retenues (`trapOffer`).
static func seen_offers(gs: GameState) -> Dictionary:
	var m := {}
	var p := {}
	for lid in gs.level_states:
		var items: Dictionary = (gs.level_states[lid] as Dictionary).get("items_state", {})
		for iid in items:
			var o = (items[iid] as Dictionary).get("trapOffer")
			if o is Dictionary:
				for id in o.get("methods", []):
					m[str(id)] = int(m.get(str(id), 0)) + 1
				var pz := str(o.get("puzzle", ""))
				if pz != "":
					p[pz] = int(p.get(pz, 0)) + 1
	return {"methods": m, "puzzles": p}

## Tirage pondéré sans remise de `n` éléments : poids de base / (1 + déjà proposés)³.
static func _weighted_pick(pool: Array, base: Dictionary, seen: Dictionary, n: int) -> Array:
	var left: Array = pool.duplicate()
	var out: Array = []
	while out.size() < n and not left.is_empty():
		var ws: Array = []
		var tot := 0.0
		for id in left:
			var w := float(base.get(id, 1.0)) / pow(1.0 + float(seen.get(id, 0)), 3.0)
			ws.append(w)
			tot += w
		var r := GameRng.f("trap") * tot
		var k := left.size() - 1
		for i in left.size():
			r -= float(ws[i])
			if r < 0.0:
				k = i
				break
		out.append(left[k])
		left.remove_at(k)
	return out

## Offre d'un piège : le type, 2 à 4 méthodes et, une fois sur deux environ, un puzzle. Tirée une seule fois par piège :
## `state` (l'état du piège dans le niveau, sauvegardé) la retient, et le piège propose ensuite toujours les mêmes choix.
## `seen` (voir `seen_offers`) rend moins probables les méthodes et puzzles déjà proposés ailleurs dans le donjon.
static func draw_offer(s: Dictionary, item: Dictionary, state: Dictionary, seen: Dictionary = {}) -> Dictionary:
	if not debug_offer.is_empty():
		return {"kind": kind_by_id(str(debug_offer.get("kind", "spikes"))), "methods": (debug_offer.get("methods", []) as Array).duplicate(),
			"puzzle": str(debug_offer.get("puzzle", ""))}
	var saved = state.get("trapOffer")
	if saved is Dictionary and saved.has("kind") and saved.get("methods") is Array:
		return {"kind": kind_by_id(str(saved.kind)), "methods": (saved.methods as Array).duplicate(), "puzzle": str(saved.get("puzzle", ""))}
	var kind := kind_of(item)
	var base := {}
	var pool: Array = []
	for id in kind.methods:
		base[id] = NATIVE_WEIGHT
		pool.append(id)
	for id in kind.get("extra_methods", []):
		base[id] = EXTRA_WEIGHT
		pool.append(id)
	var methods: Array = _weighted_pick(pool, base, seen.get("methods", {}), mini(int(s.methodCount), pool.size()))
	var puzzle := ""
	var pbase := {}
	var pz: Array = []
	for p in kind.puzzles:
		if puzzle_enabled(s, p):
			pbase[p] = NATIVE_WEIGHT
			pz.append(p)
	for p in kind.get("extra_puzzles", []):
		if puzzle_enabled(s, p):
			pbase[p] = EXTRA_WEIGHT
			pz.append(p)
	if not pz.is_empty() and GameRng.f("trap") * 100.0 < float(s.puzzleChancePct):
		puzzle = str(_weighted_pick(pz, pbase, seen.get("puzzles", {}), 1)[0])
	state["trapOffer"] = {"kind": kind.id, "methods": methods.duplicate(), "puzzle": puzzle}
	return {"kind": kind, "methods": methods, "puzzle": puzzle}

static func _best(gs: GameState, stat: String) -> Dictionary:
	var best: Dictionary = {}
	var bv := -1.0
	for c in gs.alive_party():
		var v := float(c.get("eff" + stat.capitalize(), c.get(stat, 10)))
		if v > bv:
			bv = v
			best = c
	return best

## Le meilleur de TOUT le groupe pour une caractéristique, vivant ou non (le héros « désigné » pour une méthode liée à un seul personnage).
static func _best_any(gs: GameState, stat: String) -> Dictionary:
	var best: Dictionary = {}
	var bv := -1.0
	for c in gs.party:
		var v := float(c.get("eff" + stat.capitalize(), c.get(stat, 10)))
		if v > bv:
			bv = v
			best = c
	return best

## Héros à terre dont dépend la méthode (force, magie, sondage, bravoure : le meilleur du groupe pour la caractéristique) ; {} si la méthode est utilisable.
## Une méthode liée à un personnage est grisée quand ce personnage est à terre (au lieu de passer silencieusement à un autre, plus faible).
static func blocked_by(gs: GameState, id: String) -> Dictionary:
	if not (id in ["force", "dispel", "probe", "volunteer"]):
		return {}
	var top := _best_any(gs, str(METHODS[id].stat))
	return top if (not top.is_empty() and int(top.get("hp", 0)) <= 0) else {}

## Chance (0-100) d'une méthode, le personnage qui s'en charge, et le détail pour l'infobulle.
## `disarm_chance` : chance classique de crochetage (calculée par `Interactions.trap_breakdown`).
static func method_chance(gs: GameState, s: Dictionary, id: String, disarm_chance: int, probe_bonus: float) -> Dictionary:
	var who: Dictionary = {}
	var raw := 0.0
	var detail := ""
	match id:
		"disarm":
			raw = float(disarm_chance)
		"force":
			who = _best(gs, "force")
			raw = float(s.forceBase) + float(s.statBonus) * maxf(0.0, float(who.get("effForce", 10)) - 10.0)
		"dispel":
			who = _best(gs, "int")
			raw = float(s.dispelBase) + float(s.statBonus) * maxf(0.0, float(who.get("effInt", 10)) - 10.0)
		"probe":
			who = _best(gs, "int")
			raw = float(s.probeBase) + float(s.statBonus) * maxf(0.0, float(who.get("effInt", 10)) - 10.0)
		"volunteer":
			who = _best(gs, "con")
			raw = float(s.volunteerBase) + float(s.statBonus) * maxf(0.0, float(who.get("effCon", 10)) - 10.0)
		"bypass":
			var tot := 0.0
			var n := 0
			for c in gs.alive_party():
				tot += maxf(0.0, float(c.get("effDex", 10)) - 10.0)
				n += 1
			raw = float(s.bypassBase) + float(s.statBonus) * (tot / maxf(1.0, float(n)))
		"exert":
			var tot_c := 0.0
			var n_c := 0
			for c in gs.alive_party():
				tot_c += maxf(0.0, float(c.get("effCon", 10)) - 10.0)
				n_c += 1
			raw = float(s.exertBase) + float(s.statBonus) * (tot_c / maxf(1.0, float(n_c)))
		"sacrifice":
			return {"chance": 100, "who": who, "raw": 100}
	if id != "probe":
		raw += probe_bonus
	var ch := int(round(clampf(raw, float(s.min), maxf(float(s.min), float(s.max)))))
	return {"chance": ch, "who": who, "raw": int(round(raw)), "detail": detail}

## Endurance que « Effort collectif » retire à chaque héros vivant : part de son maximum, sans dépasser ce qui lui reste. [{id, amt}]
static func exert_costs(gs: GameState, s: Dictionary) -> Array:
	var out: Array = []
	for c in gs.alive_party():
		var amt := mini(int(c.get("stamina", 0)), int(round(float(c.get("maxStamina", 100)) * float(s.exertStaPct) / 100.0)))
		out.append({"id": str(c.get("id", "")), "amt": maxi(0, amt)})
	return out

static func exert_total(gs: GameState, s: Dictionary) -> int:
	var t := 0
	for e in exert_costs(gs, s):
		t += int(e.amt)
	return t

## Seuil du d20 pour une chance donnée (même formule que le crochetage).
static func threshold(chance: int) -> int:
	return clampi(int(ceil(21.0 - chance / 5.0)), 2, 20)

## Récompense éventuelle : {} ou {"kind": "gold"|"xp"|"heal", "amount": n}.
## `source` : "perfect" (20 naturel), "dice" (jet réussi), "puzzle".
static func roll_reward(s: Dictionary, source: String) -> Dictionary:
	var pct := float(s.rewardChancePct)
	if source == "perfect":
		pct = float(s.rewardPerfectPct)
	elif source == "puzzle":
		pct = float(s.puzzleRewardPct)
	if GameRng.f("trap") * 100.0 >= pct:
		return {}
	var k := GameRng.i("trap") % 3
	if k == 0:
		var lo := int(s.rewardGoldMin)
		return {"kind": "gold", "amount": GameRng.range_i("trap", lo, maxi(lo, int(s.rewardGoldMax)))}
	if k == 1:
		return {"kind": "xp", "amount": maxi(1, int(s.rewardXp))}
	return {"kind": "heal", "amount": maxi(1, int(s.rewardHealPct))}

# ------------------------------------------------------------------ puzzles

## Fils : une couleur par fil, et un indice qui désigne exactement le bon (prédicats vrais pour lui, ajoutés jusqu'à
## ce qu'il ne reste que lui). Retourne {"colors": [...], "target": i, "clues": [{"k": clé, "a": ...}]}.
const WIRE_COLORS := ["red", "blue", "yellow", "green", "violet", "white"]

const WARM := ["red", "yellow"]
const COLD := ["blue", "green", "violet"]

static func make_wires(n: int) -> Dictionary:
	n = clampi(n, 3, 6)
	var cols := WIRE_COLORS.duplicate()
	GameRng.shuffle("trap", cols)
	cols = cols.slice(0, n)
	var target := GameRng.i("trap") % n
	var tc: String = cols[target]
	var preds: Array = []
	# chaque prédicat : clé du texte, argument, test sur l'indice d'un fil
	for i in n:
		if i != target:
			var c: String = cols[i]
			preds.append({"k": "not_color", "a": c, "ok": func(j: int): return cols[j] != c})
			if absi(i - target) > 1:
				preds.append({"k": "not_next", "a": c, "ok": func(j: int): return not ((j > 0 and cols[j - 1] == c) or (j < n - 1 and cols[j + 1] == c))})
			if absi(i - target) == 2:
				preds.append({"k": "gap", "a": c, "ok": func(j: int): return (j >= 2 and cols[j - 2] == c) or (j <= n - 3 and cols[j + 2] == c)})
	if WARM.has(tc):
		preds.append({"k": "temp_warm", "a": "", "ok": func(j: int): return WARM.has(cols[j])})
	elif COLD.has(tc):
		preds.append({"k": "temp_cold", "a": "", "ok": func(j: int): return COLD.has(cols[j])})
	else:
		preds.append({"k": "temp_neutral", "a": "", "ok": func(j: int): return not WARM.has(cols[j]) and not COLD.has(cols[j])})
	preds.append({"k": "pos_not_end", "a": "", "ok": func(j: int): return j != 0 and j != n - 1})
	preds.append({"k": "pos_first_half" if target < n / 2 else "pos_last_half", "a": "",
		"ok": (func(j: int): return j < n / 2) if target < n / 2 else (func(j: int): return j >= n / 2)})
	if target > 0:
		var cb: String = cols[target - 1]
		preds.append({"k": "below_color", "a": cb, "ok": func(j: int): return j > 0 and cols[j - 1] == cb})
	if target < n - 1:
		var ca: String = cols[target + 1]
		preds.append({"k": "above_color", "a": ca, "ok": func(j: int): return j < n - 1 and cols[j + 1] == ca})
	if target > 0 and target < n - 1:
		var up: String = cols[target - 1]
		var dn: String = cols[target + 1]
		preds.append({"k": "between", "a": up + "|" + dn, "ok": func(j: int): return j > 0 and j < n - 1 and cols[j - 1] == up and cols[j + 1] == dn})
	var valid: Array = []
	for p in preds:
		if p.ok.call(target):
			valid.append(p)
	GameRng.shuffle("trap", valid)
	var clues: Array = []
	var alive: Array = range(n)
	var min_clues := 3 if n >= 5 else 2
	for p in valid:
		var left: Array = []
		for j in alive:
			if p.ok.call(j):
				left.append(j)
		# un indice est retenu s'il élimine des fils, ou s'il en faut davantage pour le niveau de difficulté
		if left.size() < alive.size() or (alive.size() == 1 and clues.size() < min_clues):
			alive = left
			clues.append({"k": p.k, "a": p.a})
		if alive.size() == 1 and clues.size() >= min_clues:
			break
	if alive.size() > 1:
		clues.append({"k": "pos_nth", "a": str(target + 1)})
	return {"colors": cols, "target": target, "clues": clues}

## Dalles : un chemin de bas en haut, une dalle par rangée, de colonne voisine à colonne voisine (5 colonnes).
static func make_tiles(rows: int, cols: int = 5) -> Array:
	var path: Array = []
	var c := GameRng.i("trap") % cols
	for r in rows:
		path.append(c)
		var opts: Array = []
		for d in [-1, 0, 1]:
			if c + d >= 0 and c + d < cols:
				opts.append(c + d)
		c = opts[GameRng.i("trap") % opts.size()]
	return path
