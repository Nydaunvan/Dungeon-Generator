class_name MechPlay
extends RefCounted
## Règles de jeu des mécanismes (voir `Mechanisms` pour les données). Tout passe par la touche d'action (`Interactions.interact_here`, journal « i »),
## par le pas du groupe sur une case (`step`, dalles et fosses) ou par le pas de monstres de 0,5 s (`tick`, braseros) : rien ne dépend du temps réel,
## donc une partie classée se rejoue à l'identique. Les jets de dés passent par le flux « trap » de `GameRng`.
## États sauvegardés : par objet (`gs.item_state`) : triggered / pressed / lit / read / done / freed / broken / spanned / facing ; par groupe
## (`level_state.mech[groupe]`) : seq (éléments actionnés dans l'ordre), solved.

var inter: Interactions

const THIEVES := ["class_rogue", "class_thief", "class_assassin"]
const MAGES := ["class_mage", "class_elementalist", "class_warlock", "class_magearcher"]
const HOLY := ["class_priest", "class_cleric", "class_paladin", "class_crusader"]
const NATURE := ["class_druid", "class_warden", "class_stormcaller"]
const BARDS := ["class_bard", "class_minstrel", "class_skald"]

func _init(i: Interactions) -> void:
	inter = i

# ------------------------------------------------------------------ états

func _lid() -> String:
	return str(inter.level.get("id", ""))

func _st(it: Dictionary) -> Dictionary:
	return inter.gs.item_state(_lid(), str(it.id))

func _gst(gid: String) -> Dictionary:
	return inter.gs.level_state(inter.level).get_or_add("mech", {}).get_or_add(gid, {})

func solved(it: Dictionary) -> bool:
	return bool(_gst(Mechanisms.group_of(it)).get("solved", false))

func _has_class(ids: Array) -> bool:
	for c in inter.gs.alive_party():
		if ids.has(str(c.get("classId", ""))):
			return true
	return false

func _log(msg: String, hit: bool = false) -> void:
	inter._logp(msg, hit)

func _ents() -> EntityLayer:
	return inter.view.entities

func _vis(it: Dictionary, key: String, value: Variant, animate: bool = true) -> void:
	if inter.view != null and inter.view.entities != null:
		inter.view.entities.mech_set(str(it.id), key, value, animate)

# ------------------------------------------------------------------ chargement d'un niveau

## Remet à l'écran l'état déjà atteint (braseros allumés, dalles enfoncées, statues tournées, portes de cage ouvertes…), sans animation.
func restore_visuals() -> void:
	var now := int(inter.gs.stats.get("mechTicks", 0))
	for it in inter.level.get("items", []):
		var t := str(it.get("type", ""))
		if not Mechanisms.is_mech(t) or t == "switch":
			continue
		var st := _st(it)
		match t:
			"brazier":
				if st.has("lit") and int(st.lit) > now:
					_vis(it, "lit", true, false)
			"plate":
				if st.get("pressed", false):
					_vis(it, "pressed", true, false)
			"statue": _vis(it, "facing", facing_of(it), false)
			"tome":
				if st.get("read", false):
					_vis(it, "read", true, false)
			"offering":
				if st.get("done", false):
					_vis(it, "done", true, false)
			"prisoner":
				if st.get("freed", false):
					_vis(it, "freed", true, false)
			"crack":
				if st.get("broken", false):
					_vis(it, "broken", true, false)
			"chasm":
				if st.get("spanned", false):
					_vis(it, "spanned", true, false)

# ------------------------------------------------------------------ ciblage

## L'objet peut-il être actionné à la touche d'action ? (les dalles et fosses se déclenchent en marchant, jamais ici)
func can_interact(it: Dictionary) -> bool:
	var st := _st(it)
	match str(it.get("type", "")):
		"brazier", "bell", "statue":
			return not solved(it)
		"tome": return not st.get("read", false)
		"inscription": return true
		"offering": return not st.get("done", false)
		"crack": return not st.get("broken", false)
		"prisoner": return not st.get("freed", false)
	return false

func hint_key(it: Dictionary) -> String:
	return "game.mech.%s" % ("hint_" + str(it.get("type", "")))

func interact(it: Dictionary) -> void:
	match str(it.get("type", "")):
		"brazier": _light(it)
		"bell": _ring(it)
		"statue": _turn(it)
		"tome": _read(it)
		"inscription": _log(L.fa(L.t("game.mech.inscription_lit"), Mechanisms.hint_text(inter.level, it)))
		"offering": _offer(it)
		"crack": _crack(it)
		"prisoner": _free(it)

# ------------------------------------------------------------------ groupes : séquence, tous, résolution

## Un élément de `it`'s groupe vient d'être actionné. Renvoie « wrong » (mauvais ordre : tout retombe), « partial » ou « done ».
func press(it: Dictionary) -> String:
	var gid := Mechanisms.group_of(it)
	var g := _gst(gid)
	if g.get("solved", false):
		return "done"
	var md := Mechanisms.mode(inter.level, gid)
	var mem := Mechanisms.members(inter.level, gid)
	var seq: Array = g.get_or_add("seq", [])
	if seq.has(str(it.id)):
		return "partial"
	if md == "seq":
		var want := int(mem[seq.size()].get("order", 0)) if seq.size() < mem.size() else -1
		if int(it.get("order", 0)) != want:
			return "wrong"
	seq.append(str(it.id))
	if seq.size() >= mem.size():
		return "done"
	return "partial"

## Mauvais ordre : tous les éléments du groupe reviennent à leur position de départ.
func reset_group(it: Dictionary) -> void:
	var gid := Mechanisms.group_of(it)
	var g := _gst(gid)
	g["seq"] = []
	for e in Mechanisms.members(inter.level, gid):
		var st := _st(e)
		st.erase("triggered")
		st.erase("pressed")
		st.erase("rang")
		_vis(e, "reset", true)

## Groupe résolu : les effets de TOUS ses membres s'appliquent, une seule fois.
func solve(it: Dictionary) -> void:
	var gid := Mechanisms.group_of(it)
	var g := _gst(gid)
	if g.get("solved", false):
		return
	g["solved"] = true
	Sound.sfx("mech_ok")
	inter.ctrl.fx.emit("switch")
	for e in Mechanisms.members(inter.level, gid):
		_vis(e, "done", true)
		inter.apply_effects(e)
	if Mechanisms.members(inter.level, gid).size() > 1:
		_log(L.t("game.mech.groupe_resolu"))
	_reward(Mechanisms.members(inter.level, gid))

## Une solution isolée (offrande, mur, prisonnier…) : effets de l'objet lui-même.
func solve_single(it: Dictionary) -> void:
	Sound.sfx("mech_ok")
	inter.apply_effects(it)
	_reward([it])

## Récompense de résolution : or et XP configurés (`solveGold`, `solveXp`, cumulés sur les membres du groupe). Sans aucun effet ni récompense
## (mécanisme posé seul dans l'atelier), une récompense par défaut proportionnelle au niveau moyen du groupe : résoudre rapporte toujours quelque chose.
## Aucun tirage : même résultat à chaque partie rejouée.
func _reward(members: Array) -> void:
	var gold := 0
	var xp := 0
	var configured := false
	for e in members:
		gold += maxi(0, int(e.get("solveGold", 0)))
		xp += maxi(0, int(e.get("solveXp", 0)))
		if int(e.get("rewardGold", 0)) > 0 or str(e.get("message", "")) != "":
			configured = true
		for k in Mechanisms.EFFECT_KEYS:
			if str(e.get(k, "")) != "":
				configured = true
	var gs := inter.gs
	if gold == 0 and xp == 0:
		if configured:
			return
		var lv := 1
		var alive: Array = gs.alive_party()
		if not alive.is_empty():
			var sum := 0
			for c in alive:
				sum += int(c.get("level", 1))
			lv = maxi(1, int(round(float(sum) / alive.size())))
		gold = 10 + 5 * lv
		xp = 8 + 4 * lv
	if gold > 0:
		gs.gold += gold
		Sound.coins()
	if xp > 0:
		var alive2: Array = gs.alive_party()
		if not alive2.is_empty():
			var share := maxi(1, int(round(float(xp) / alive2.size())))
			for c in alive2:
				Characters.award_xp(gs, c, share)
	if gold > 0 and xp > 0:
		_log(L.fa(L.t("game.mech.recompense_or_xp"), [gold, xp]), true)
	elif gold > 0:
		_log(L.fa(L.t("game.mech.recompense_or"), gold), true)
	elif xp > 0:
		_log(L.fa(L.t("game.mech.recompense_xp"), xp), true)
	inter.ctrl.changed.emit()

# ------------------------------------------------------------------ levier en groupe

## Levier ou vanne d'un groupe (combinaison). Les leviers seuls gardent le comportement d'origine (`Interactions._trigger_switch`).
func pull_in_group(it: Dictionary) -> void:
	var st := _st(it)
	var valve := str(it.get("style", "lever")) == "valve"
	inter.view.entities.pull_switch(str(it.id))
	Sound.sfx("clank")
	var res := press(it)
	if res == "wrong":
		st.erase("triggered")
		_log(L.fa(L.t("game.mech.valve_mauvais") if valve else L.t("game.mech.levier_mauvais"), str(it.get("name", ""))))
		Sound.sfx("mech_fail")
		reset_group(it)
		return
	st["triggered"] = true
	_log(L.fa(L.t("game.mech.valve_tourne") if valve else L.t("game.interactions.actionne"), str(it.get("name", ""))))
	if res == "done":
		solve(it)

# ------------------------------------------------------------------ brasero

func _burn_ticks(it: Dictionary) -> int:
	var t := clampi(int(it.get("burnTicks", Mechanisms.DEFAULT_BURN)), 4, 400)
	if _has_class(MAGES):
		t = int(round(t * 1.5))      # un lanceur de sorts entretient mieux la flamme
	return t

func _light(it: Dictionary) -> void:
	var st := _st(it)
	var now := int(inter.gs.stats.get("mechTicks", 0))
	var was := st.has("lit") and int(st.lit) > now
	st["lit"] = now + _burn_ticks(it)
	Sound.sfx("ignite")
	_vis(it, "lit", true)
	_log(L.fa(L.t("game.mech.brasero_rallume") if was else L.t("game.mech.brasero_allume"), str(it.get("name", ""))))
	var gid := Mechanisms.group_of(it)
	var all := true
	for e in Mechanisms.members(inter.level, gid):
		var es := _st(e)
		if not (es.has("lit") and int(es.lit) > now):
			all = false
	if all:
		for e in Mechanisms.members(inter.level, gid):
			_st(e)["lit"] = 1 << 40      # le dernier est allumé : tous restent allumés pour de bon
		solve(it)

## Un pas de monstres (0,5 s) : les braseros allumés se consument, ceux qui s'éteignent sont éteints.
func tick() -> void:
	var gs := inter.gs
	var now := int(gs.stats.get("mechTicks", 0)) + 1
	gs.stats["mechTicks"] = now
	for it in inter.level.get("items", []):
		if str(it.get("type", "")) != "brazier":
			continue
		var st := _st(it)
		if st.has("lit") and int(st.lit) <= now and not solved(it):
			st.erase("lit")
			_vis(it, "lit", false)
			_log(L.fa(L.t("game.mech.brasero_eteint"), str(it.get("name", ""))))

# ------------------------------------------------------------------ cloche

func _ring(it: Dictionary) -> void:
	var st := _st(it)
	var pitch := clampi(int(it.get("pitch", 1)), 0, Mechanisms.PITCHES - 1)
	Sound.sfx("bell", pitch)
	_vis(it, "ring", true)
	st["rang"] = true
	var res := press(it)
	if res == "wrong":
		_log(L.t("game.mech.cloche_fausse"))
		Sound.sfx("mech_fail")
		reset_group(it)
		return
	_log(L.fa(L.t("game.mech.cloche_sonne"), Mechanisms.pitch_name(pitch)))
	if res == "done":
		solve(it)

# ------------------------------------------------------------------ statue

func _turn(it: Dictionary) -> void:
	var st := _st(it)
	var f := (int(st.get("facing", it.get("facing", 0))) + 1) % Mechanisms.FACES
	st["facing"] = f
	Sound.sfx("wood_thud")
	_vis(it, "facing", f)
	_log(L.fa(L.t("game.mech.statue_tourne"), [str(it.get("name", "")), Mechanisms.face_name(f)]))
	var gid := Mechanisms.group_of(it)
	for e in Mechanisms.members(inter.level, gid):
		var cur := int(_st(e).get("facing", e.get("facing", 0)))
		if cur != int(e.get("targetFacing", 0)):
			return
	solve(it)

## Orientation courante d'une statue (état ou départ).
func facing_of(it: Dictionary) -> int:
	return int(_st(it).get("facing", it.get("facing", 0)))

# ------------------------------------------------------------------ livre-clé

func _read(it: Dictionary) -> void:
	var st := _st(it)
	st["read"] = true
	Sound.sfx("page")
	_vis(it, "read", true)
	var tx := str(it.get("text", "")).strip_edges()
	_log(L.fa(L.t("game.mech.page_lue"), tx if tx != "" else L.t("game.mech.page_vide")))
	var gid := Mechanisms.group_of(it)
	var mem := Mechanisms.members(inter.level, gid)
	var n := 0
	for e in mem:
		if _st(e).get("read", false):
			n += 1
	if n >= mem.size():
		solve(it)
	elif mem.size() > 1:
		_log(L.fa(L.t("game.mech.pages_n"), [n, mem.size()]))

# ------------------------------------------------------------------ dalles

## Le groupe marche sur une dalle ou au bord d'une fosse. Renvoie vrai si l'objet a réagi.
func step(it: Dictionary) -> bool:
	match str(it.get("type", "")):
		"plate":
			_plate(it)
			return true
		"chasm":
			_chasm(it)
			return true
	return false

func _plate(it: Dictionary) -> void:
	var st := _st(it)
	if st.get("pressed", false) or solved(it):
		return
	var gid := Mechanisms.group_of(it)
	var res := press(it)
	if res == "wrong":
		var g := _gst(gid)
		if _has_class(THIEVES) and not g.get("forgiven", false):
			g["forgiven"] = true
			_log(L.t("game.mech.dalle_voleur"))
			return
		Sound.sfx("mech_fail")
		_log(L.fa(L.t("game.mech.dalle_fausse"), Mechanisms.symbol_of(int(it.get("symbol", 0)))))
		reset_group(it)
		var hits: Array = []
		for c in inter.gs.alive_party():
			hits.append(inter._hit_for(it, c, 1.0))
		if not hits.is_empty():
			var keep := bool(it.get("permanent", true))
			it["permanent"] = true      # la dalle n'est pas un piège à usage unique
			inter._apply_trap_hits(it, hits)
			it["permanent"] = keep
		return
	st["pressed"] = true
	Sound.sfx("clank")
	_vis(it, "pressed", true)
	_log(L.fa(L.t("game.mech.dalle_enfoncee"), Mechanisms.symbol_of(int(it.get("symbol", 0)))))
	if res == "done":
		solve(it)

# ------------------------------------------------------------------ autel d'offrande et balance

func _offer(it: Dictionary) -> void:
	var gs := inter.gs
	var mode := str(it.get("offerMode", "gold"))
	var scale := str(it.get("style", "altar")) == "scale"
	if mode == "gold":
		var need := maxi(0, int(it.get("offerGold", 50)))
		if _has_class(HOLY):
			need = int(ceil(need * 0.5))      # les fidèles donnent moins : l'autel les reconnaît
		if gs.gold < need:
			_log(L.fa(L.t("game.mech.balance_manque_or") if scale else L.t("game.mech.autel_manque_or"), [need, gs.gold]))
			Sound.sfx("blocked")
			return
		gs.gold -= need
		Sound.coins()
		_log(L.fa(L.t("game.mech.offrande_or"), need))
	else:
		var cat := str(it.get("offerCategory", "potion"))
		var need_n := maxi(1, int(it.get("offerCount", 2)))
		var idxs: Array = []
		for i in gs.inventory.size():
			if str(gs.inventory[i].get("type", "")) == cat:
				idxs.append(i)
		if idxs.size() < need_n:
			_log(L.fa(L.t("game.mech.balance_manque_objets") if scale else L.t("game.mech.autel_manque_objets"), [need_n, L.t("ui.mech.%s" % ("cat_" + cat)), idxs.size()]))
			Sound.sfx("blocked")
			return
		for k in need_n:
			gs.inventory.remove_at(int(idxs[idxs.size() - 1 - k]))
		inter.bag_changed.emit()
		_log(L.fa(L.t("game.mech.offrande_objets"), [need_n, L.t("ui.mech.%s" % ("cat_" + cat))]))
	_st(it)["done"] = true
	_vis(it, "done", true)
	var heal := clampi(int(it.get("offerHealPct", 0)), 0, 100)
	if heal > 0:
		var pct := float(heal) / 100.0
		for c in gs.alive_party():
			var add := int(ceil(float(c.get("maxHp", 1)) * pct))
			c["hp"] = mini(int(c.get("maxHp", 1)), int(c.hp) + add)
			inter.ctrl.popup.emit("+%d" % add, Color("7fe08a"), "char:" + str(c.id))
		Sound.sfx("heal")
		_log(L.t("game.mech.benediction"))
	inter.ctrl.changed.emit()
	solve_single(it)

# ------------------------------------------------------------------ mur fissuré

func _crack(it: Dictionary) -> void:
	var gs := inter.gs
	if _has_class(THIEVES):
		_log(L.t("game.mech.mur_voleur"))
	else:
		var best := 0
		for c in gs.alive_party():
			best = maxi(best, int(c.get("effForce", c.get("force", 10))))
		var diff := clampi(int(it.get("crackForce", 50)), 0, 100)
		var chance := clampi(30 + (best - 10) * 5 - (diff - 50) / 2, 8, 95)
		if GameRng.f("trap") * 100.0 >= float(chance):
			Sound.sfx("hit")
			var v: Array = gs.alive_party()
			if not v.is_empty():
				var hit := inter._hit_for(it, v[GameRng.range_i("trap", 0, v.size() - 1)], 1.0)
				var victim: Dictionary = hit.victim
				victim["hp"] = maxi(1, int(victim.hp) - mini(int(hit.dmg), 3 + int(it.get("trapDmgMax", 3))))
				_log(L.fa(L.t("game.mech.mur_echec"), victim.name))
				inter.ctrl.popup.emit("-%d" % int(hit.dmg), Color("ff6a6a"), "char:" + str(victim.id))
				inter.ctrl.changed.emit()
			return
	Sound.sfx("crumble")
	_st(it)["broken"] = true
	_vis(it, "broken", true)
	_log(L.t("game.mech.mur_cede"))
	solve_single(it)

# ------------------------------------------------------------------ prisonnier

func _free(it: Dictionary) -> void:
	var gs := inter.gs
	if bool(it.get("needKey", true)):
		var k := Inventory.find_key(gs, str(it.id))
		if k < 0:
			Sound.sfx("door_locked")
			_log(L.fa(L.t("game.mech.cage_fermee"), str(it.get("name", ""))))
			return
		_log(L.fa(L.t("game.interactions.le_groupe_utilise_pour_deverrouiller"), gs.inventory[k].get("name", L.t("game.interactions.la_cle"))))
		gs.inventory.remove_at(k)
		inter.bag_changed.emit()
	_st(it)["freed"] = true
	_vis(it, "freed", true)
	Sound.sfx("door_open")
	var words := str(it.get("text", "")).strip_edges()
	_log(L.fa(L.t("game.mech.prisonnier_libere"), str(it.get("name", ""))))
	if words != "":
		_log(L.fa(L.t("game.mech.prisonnier_parole"), words))
	var gold := maxi(0, int(it.get("rewardGold", 0)))
	if gold > 0:
		gs.gold += gold
		Sound.coins()
		_log(L.fa(L.t("game.mech.prisonnier_or"), gold))
		inter.ctrl.changed.emit()
	solve_single(it)

# ------------------------------------------------------------------ fosse et pont

func _chasm(it: Dictionary) -> void:
	var st := _st(it)
	if st.get("spanned", false):
		return
	var gs := inter.gs
	if bool(it.get("needKey", false)):
		var k := Inventory.find_key(gs, str(it.id))
		if k >= 0:
			_log(L.fa(L.t("game.mech.pont_jete"), gs.inventory[k].get("name", L.t("game.interactions.la_cle"))))
			gs.inventory.remove_at(k)
			inter.bag_changed.emit()
			_bridge(it)
			return
	if _has_class(NATURE):
		_log(L.t("game.mech.fosse_racines"))
		_bridge(it)
		return
	var s := inter._trap_cfg()
	var hits: Array = []
	var dodged: PackedStringArray = []
	for c in gs.alive_party():
		if GameRng.f("trap") * 100.0 < float(TrapRules.pendulum_dodge(c, s)):
			dodged.append(str(c.name))
			inter.ctrl.popup.emit(L.t("game.mech.saut"), Color("9fd8ff"), "char:" + str(c.id))
		else:
			hits.append(inter._hit_for(it, c, 1.0))
	if hits.is_empty():
		_log(L.t("game.mech.fosse_franchie"))
	else:
		Sound.sfx("wood_thud")
		_log(L.t("game.mech.fosse_chute"))
		var keep := bool(it.get("permanent", true))
		it["permanent"] = true
		inter._apply_trap_hits(it, hits)
		it["permanent"] = keep
	_bridge(it)

func _bridge(it: Dictionary) -> void:
	_st(it)["spanned"] = true
	_vis(it, "spanned", true)
	solve_single(it)
