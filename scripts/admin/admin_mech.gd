class_name AdminMech
extends RefCounted
## Atelier : fiches des mécanismes (leviers/vannes, braseros, dalles, cloches, statues, livres, plaques, autels, murs fissurés, prisonniers, fosses, haches).
## Chaque champ édité vit dans l'objet du niveau (voir Mechanisms) ; les cas limites (références cassées, groupes incomplets, ordres doubles…) sont
## signalés par `Mechanisms.validate` et corrigés à la demande par `Mechanisms.sanitize`.

const GROUP_NEW := "__new__"

static func _t(k: String) -> String:
	return AdminLevels._plain(L.t(k))

static func _sel(v: Control, label: String, opts: Array, cur: Variant, cb: Callable, structural: bool = false) -> void:
	v.add_child(Ax.labeled(label, Ax.select(opts, cur, func(val):
		cb.call(val)
		AdminLevels._touch(structural), 36.0, 13)))

static func _opts_n(n: int, namer: Callable) -> Array:
	var out: Array = []
	for i in n:
		out.append([str(i), str(namer.call(i))])
	return out

## Contenu spécifique d'un mécanisme (appelé par AdminLevels._item_details pour tout type de Mechanisms).
static func details(v: VBoxContainer, it: Dictionary, lvl: Dictionary) -> void:
	var t := str(it.get("type", ""))
	if Mechanisms.is_element(t):
		_group_block(v, it, lvl)
	match t:
		"switch":
			_sel(v, _t("ui.mech.ed_style"), [["lever", _t("ui.mech.ed_style_lever")], ["valve", _t("ui.mech.ed_style_valve")]], str(it.get("style", "lever")), func(val): it["style"] = val)
			_sel(v, _t("ui.mech.ed_color"), _opts_n(Mechanisms.COLORS, func(i): return Mechanisms.color_name(i)), str(int(it.get("color", 0))), func(val): it["color"] = int(val))
		"brazier":
			var g := Ax.grid2(v)
			g.add_child(Ax.num(it, "burnTicks", Mechanisms.DEFAULT_BURN, 4, 600, _t("ui.mech.ed_burn"), 2.0, "", func(_x): AdminLevels._touch()))
			g.add_child(Ax.para(_t("ui.mech.ed_burn_help"), 12, Ax.MUTED))
		"plate":
			_sel(v, _t("ui.mech.ed_symbol"), _opts_n(Mechanisms.SYMBOLS, func(i): return Mechanisms.symbol_name(i)), str(int(it.get("symbol", 0))), func(val): it["symbol"] = int(val))
			_dmg(v, it)
		"bell":
			_sel(v, _t("ui.mech.ed_pitch"), _opts_n(Mechanisms.PITCHES, func(i): return Mechanisms.pitch_name(i)), str(int(it.get("pitch", 1))), func(val): it["pitch"] = int(val))
		"statue":
			var faces := _opts_n(Mechanisms.FACES, func(i): return Mechanisms.face_name(i))
			_sel(v, _t("ui.mech.ed_facing"), faces, str(int(it.get("facing", 0))), func(val): it["facing"] = int(val))
			_sel(v, _t("ui.mech.ed_target"), faces, str(int(it.get("targetFacing", 0))), func(val): it["targetFacing"] = int(val))
		"tome":
			v.add_child(Ax.labeled(_t("ui.mech.ed_page_text"), Ax.text_field(it, "text", 36, 13, _t("ui.mech.ed_page_ph"))))
		"inscription":
			v.add_child(Ax.labeled(_t("ui.mech.ed_plaque_text"), Ax.text_field(it, "text", 36, 13, _t("ui.mech.ed_plaque_ph"))))
			var go: Array = [["", _t("ui.mech.ed_none")]]
			for gid in Mechanisms.groups(lvl):
				go.append([gid, _group_title(lvl, str(gid))])
			_sel(v, _t("ui.mech.ed_describe"), go, str(it.get("hintGroup", "")), func(val): it["hintGroup"] = val)
			v.add_child(Ax.para(_t("ui.mech.ed_describe_help"), 12, Ax.MUTED))
		"offering":
			_offering(v, it)
		"crack":
			_wall_pick(v, it, lvl, true)
			v.add_child(Ax.num(it, "crackForce", 50, 10, 100, _t("ui.mech.ed_force"), 5.0, "", func(_x): AdminLevels._touch()))
			v.add_child(Ax.para(_t("ui.mech.ed_force_help"), 12, Ax.MUTED))
			_dmg(v, it)
		"prisoner":
			_wall_pick(v, it, lvl, false)
			AdminLevels._toggle(v, _t("ui.mech.ed_need_key"), bool(it.get("needKey", true)), func(on: bool):
				it["needKey"] = on
				AdminLevels._touch(true))
			if bool(it.get("needKey", true)):
				v.add_child(Ax.para(_t("ui.mech.ed_key_help"), 12, Ax.MUTED))
			v.add_child(Ax.num(it, "rewardGold", 25, 0, 9999, _t("ui.mech.ed_reward"), 5.0, "", func(_x): AdminLevels._touch()))
			v.add_child(Ax.labeled(_t("ui.mech.ed_speech"), Ax.text_field(it, "text", 36, 13, _t("ui.mech.ed_speech_ph"))))
		"chasm":
			AdminLevels._toggle(v, _t("ui.mech.ed_need_rope"), bool(it.get("needKey", false)), func(on: bool):
				it["needKey"] = on
				AdminLevels._touch(true))
			if bool(it.get("needKey", false)):
				v.add_child(Ax.para(_t("ui.mech.ed_key_help"), 12, Ax.MUTED))
			_dmg(v, it)
		"pendulum":
			_sel(v, _t("ui.mech.ed_axis"), [["ns", _t("ui.mech.ed_axis_ns")], ["ew", _t("ui.mech.ed_axis_ew")]], str(it.get("axis", "ns")), func(val): it["axis"] = val)
			AdminLevels._toggle(v, _t("ui.mech.ed_permanent"), bool(it.get("permanent", true)), func(on: bool):
				it["permanent"] = on
				AdminLevels._touch())
			var lv: Array = [["", _t("ui.mech.ed_none")]]
			for o in lvl.get("items", []):
				if str(o.get("type", "")) == "switch":
					lv.append([str(o.id), "%s (%d, %d)" % [str(o.get("name", "")), int(o.x), int(o.y)]])
			_sel(v, _t("ui.mech.ed_lever"), lv, str(it.get("leverId", "")), func(val): it["leverId"] = val)
			_dmg(v, it)
	if Mechanisms.has_effects(t):
		_effects(v, it, lvl)
	_warnings(v, it, lvl)

static func _dmg(v: Control, it: Dictionary) -> void:
	var g := Ax.grid2(v)
	g.add_child(Ax.num(it, "trapDmgMin", 1, 0, 99, _t("common.degats_min"), 1.0, "", func(_x): AdminLevels._touch()))
	g.add_child(Ax.num(it, "trapDmgMax", 3, 0, 99, _t("common.degats_max"), 1.0, "", func(_x): AdminLevels._touch()))

static func _group_title(lvl: Dictionary, gid: String) -> String:
	var m := Mechanisms.members(lvl, gid)
	var md := Mechanisms.mode(lvl, gid)
	var tail := _t("ui.mech.%s" % ("ed_mode_" + md))
	return "%s · %s · %d" % [gid, tail, m.size()]

## Groupe et rang : un groupe réunit plusieurs éléments à actionner (tous, ou dans l'ordre des rangs).
static func _group_block(v: VBoxContainer, it: Dictionary, lvl: Dictionary) -> void:
	v.add_child(Ax.line())
	v.add_child(Ax.cap(_t("ui.mech.ed_group_cap")))
	var go: Array = [["", _t("ui.mech.ed_alone")]]
	for gid in Mechanisms.groups(lvl):
		if str(gid) != str(it.id):
			go.append([str(gid), _group_title(lvl, str(gid))])
	go.append([GROUP_NEW, _t("ui.mech.ed_new_group")])
	var cur := str(it.get("group", ""))
	_sel(v, _t("ui.mech.ed_group"), go, cur, func(val):
		if val == GROUP_NEW:
			it["group"] = Mechanisms.new_group_id(lvl)
			if int(it.get("order", 0)) <= 0:
				it["order"] = 0
		else:
			it["group"] = val
			if val == "":
				it["order"] = 0
	, true)
	var gid := str(it.get("group", ""))
	if gid == "":
		v.add_child(Ax.para(_t("ui.mech.ed_alone_help"), 12, Ax.MUTED))
		return
	v.add_child(Ax.num(it, "order", 0, 0, 20, _t("ui.mech.ed_order"), 1.0, "", func(_x): AdminLevels._touch(true)))
	var md := Mechanisms.mode(lvl, gid)
	v.add_child(Ax.para(L.fa(L.t("ui.mech.ed_group_state"), [gid, Mechanisms.members(lvl, gid).size(), _t("ui.mech.%s" % ("ed_mode_help_" + md))]), 12, Ax.MUTED))

static func _wall_pick(v: Control, it: Dictionary, lvl: Dictionary, must_be_wall: bool) -> void:
	var cur := str(it.get("wall", ""))
	if cur == "" or not Mechanisms.WALLS.has(cur):
		it["wall"] = AdminLevels._chest_auto_wall(lvl, int(it.x), int(it.y))
	var ws: Array = []
	for w in Mechanisms.WALLS:
		ws.append([w, _t("ui.mech.%s" % ("ed_wall_" + w))])
	_sel(v, _t("ui.mech.ed_wall"), ws, str(it.get("wall", "N")), func(val): it["wall"] = val)

static func _offering(v: VBoxContainer, it: Dictionary) -> void:
	_sel(v, _t("ui.mech.ed_off_style"), [["altar", _t("ui.mech.ed_off_altar")], ["scale", _t("ui.mech.ed_off_scale")]], str(it.get("style", "altar")), func(val): it["style"] = val)
	_sel(v, _t("ui.mech.ed_off_mode"), [["gold", _t("ui.mech.ed_off_gold")], ["count", _t("ui.mech.ed_off_count")]], str(it.get("offerMode", "gold")), func(val): it["offerMode"] = val, true)
	if str(it.get("offerMode", "gold")) == "gold":
		v.add_child(Ax.num(it, "offerGold", 50, 1, 99999, _t("ui.mech.ed_off_amount"), 5.0, "", func(_x): AdminLevels._touch()))
	else:
		var cats: Array = []
		for c in ["potion", "weapon", "armor", "jewelry", "scroll"]:
			cats.append([c, _t("ui.mech.%s" % ("cat_" + c))])
		_sel(v, _t("ui.mech.ed_off_cat"), cats, str(it.get("offerCategory", "potion")), func(val): it["offerCategory"] = val)
		v.add_child(Ax.num(it, "offerCount", 2, 1, 12, _t("ui.mech.ed_off_n"), 1.0, "", func(_x): AdminLevels._touch()))
	v.add_child(Ax.num(it, "offerHealPct", 0, 0, 100, _t("ui.mech.ed_off_heal"), 5.0, "%", func(_x): AdminLevels._touch()))

## Effets du groupe : un groupe résolu applique ceux de tous ses membres (porte, herse, monstre, objet caché, piège bloqué, message).
static func _effects(v: VBoxContainer, it: Dictionary, lvl: Dictionary) -> void:
	v.add_child(Ax.line())
	v.add_child(Ax.cap(_t("ui.mech.ed_effects")))
	var doors: Array = [["", _t("admin.levels.porte_aucune")]]
	for d in lvl.get("doors", []):
		var key := "ui.mech.ed_gate" if bool(d.get("gate", false)) else "admin.levels.porte_2"
		doors.append([d.id, L.fa(L.t(key), [int(d.x), int(d.y)])])
	var mons: Array = [["", _t("admin.levels.monstre_aucun")]]
	for m in lvl.get("monsters", []):
		mons.append([m.id, str(m.get("name", ""))])
	var its: Array = [["", _t("admin.levels.objet_aucun")]]
	var traps: Array = [["", _t("ui.mech.ed_none")]]
	for o in lvl.get("items", []):
		if o.id == it.id:
			continue
		var ot := str(o.get("type", ""))
		its.append([o.id, str(o.get("name", ""))])
		if ot == "pendulum" or ot == "trap":
			traps.append([o.id, "%s (%d, %d)" % [str(o.get("name", "")) if str(o.get("name", "")) != "" else _t("ui.mech.t_pendulum" if ot == "pendulum" else "common.piege"), int(o.x), int(o.y)]])
	_sel(v, _t("ui.atelier.lv_sw_door"), doors, str(it.get("switchOpensDoorId", "")), func(val): it["switchOpensDoorId"] = val, true)
	_sel(v, _t("ui.atelier.lv_sw_mon"), mons, str(it.get("switchRevealMonsterId", "")), func(val): it["switchRevealMonsterId"] = val, true)
	_sel(v, _t("ui.atelier.lv_sw_item"), its, str(it.get("switchRevealItemId", "")), func(val): it["switchRevealItemId"] = val, true)
	_sel(v, _t("ui.mech.ed_disarm"), traps, str(it.get("switchDisarmsId", "")), func(val): it["switchDisarmsId"] = val, true)
	v.add_child(Ax.labeled(_t("common.message_affiche"), Ax.text_field(it, "message", 36, 13)))
	v.add_child(Ax.num(it, "solveGold", 0, 0, 99999, _t("ui.mech.ed_solve_gold"), 5.0, "", func(_x): AdminLevels._touch()))
	v.add_child(Ax.num(it, "solveXp", 0, 0, 99999, _t("ui.mech.ed_solve_xp"), 5.0, "", func(_x): AdminLevels._touch()))
	v.add_child(Ax.para(_t("ui.mech.ed_solve_help"), 12, Ax.MUTED))

## Anomalies qui concernent cet objet (ou son groupe), avec le bouton de correction.
static func _warnings(v: VBoxContainer, it: Dictionary, lvl: Dictionary) -> void:
	var mine: Array = []
	for w in Mechanisms.validate(lvl):
		var wid := str(w.get("id", ""))
		if wid == str(it.id):
			mine.append(w)
	if mine.is_empty():
		return
	v.add_child(Ax.line())
	for w in mine:
		var l := Ax.para("⚠ " + L.fa(L.t(str(w.key)), w.get("args", [])), 12, Ax.RED)
		v.add_child(l)
	v.add_child(Ax.btn(_t("ui.mech.ed_fix"), func():
		Mechanisms.sanitize(lvl)
		AdminLevels._touch(true), "ghost", 32.0, 12, 12))

## Liste d'avertissements de tout le niveau (en tête de l'onglet Objets).
static func level_warnings(host: VBoxContainer, lvl: Dictionary) -> void:
	var all: Array = Mechanisms.validate(lvl)
	if all.is_empty():
		return
	var p := Ax.panel(Color(0.2, 0.08, 0.06, 0.55), Ax.RED_LINE, 10, 12, 10)
	var col := Ax.vbox(4)
	p.add_child(col)
	col.add_child(Ax.lab(L.fa(L.t("ui.mech.ed_warn_n"), all.size()), 13, Ax.RED, 600))
	for w in all:
		col.add_child(Ax.para("• " + L.fa(L.t(str(w.key)), w.get("args", [])), 12, Ax.CREAM))
	col.add_child(Ax.btn(_t("ui.mech.ed_fix_all"), func():
		Mechanisms.sanitize(lvl)
		AdminLevels._touch(true), "ghost", 32.0, 12, 12))
	host.add_child(p)

## Fiche d'une porte : verrouillée (clé) ou herse (ne s'ouvre que par un mécanisme : levier, combinaison, offrande…).
static func door_card(v: VBoxContainer, lvl: Dictionary, d: Dictionary) -> void:
	v.add_child(Ax.lab(_t("ui.mech.door_title"), 15, Ax.CREAM, 600))
	var gate := bool(d.get("gate", false))
	AdminLevels._toggle(v, _t("ui.mech.door_gate"), gate, func(on: bool):
		d["gate"] = on
		if on:
			d["locked"] = false
		AdminLevels._touch(true))
	if gate:
		v.add_child(Ax.para(_t("ui.mech.door_gate_help"), 12, Ax.MUTED))
	else:
		AdminLevels._toggle(v, _t("ui.mech.door_locked"), d.get("locked", true) != false, func(on: bool):
			d["locked"] = on
			AdminLevels._touch(true))
	var by: PackedStringArray = []
	for it in lvl.get("items", []):
		if Mechanisms.has_effects(str(it.get("type", ""))) and str(it.get("switchOpensDoorId", "")) == str(d.id):
			by.append("%s (%d, %d)" % [str(it.get("name", "")), int(it.x), int(it.y)])
	if by.is_empty():
		v.add_child(Ax.para(_t("ui.mech.door_no_mech") if gate else "", 12, Ax.RED if gate else Ax.MUTED))
	else:
		v.add_child(Ax.para(L.fa(L.t("ui.mech.door_opened_by"), ", ".join(by)), 12, Ax.MUTED))
