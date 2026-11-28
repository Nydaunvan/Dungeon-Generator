class_name Mechanisms
extends RefCounted
## Mécanismes de donjon : leviers (et vannes) en combinaison, braseros à allumer, dalles à runes, cloches, statues orientables, livres-clés,
## plaques d'indice (inscriptions), autels d'offrande et balances, murs fissurés, prisonniers en cage, fosses et ponts, herses.
## Ce sont des objets de niveau (`lvl.items`, champ `type`) : ils se sauvent, se rejouent et se posent dans l'atelier comme les autres.
##
## Modèle de données commun :
##   group  : identifiant du groupe (vide = l'objet est seul) ; order : rang dans la séquence (0 = sans ordre, tous les éléments suffisent).
##   effets : switchOpensDoorId (ouvre une porte ou une herse), switchRevealMonsterId, switchRevealItemId (révèle un objet caché), switchDisarmsId
##            (bloque un piège, p. ex. la hache pendulaire), message. Quand un groupe est résolu, les effets de TOUS ses membres s'appliquent.
## Les règles de jeu sont dans `MechPlay` (scripts/game/mech_play.gd), la génération dans `MechEvents`, le rendu dans `MechNodes`.

## Éléments qui forment des groupes résolubles (le levier existait déjà).
const ELEMENTS := ["switch", "brazier", "plate", "bell", "statue", "tome"]
## Mécanismes autonomes (un seul objet) et plaque d'indice.
const SINGLES := ["offering", "crack", "prisoner", "chasm"]
const INFO := ["inscription"]
const PENDULUM := "pendulum"
const EFFECT_KEYS := ["switchOpensDoorId", "switchRevealMonsterId", "switchRevealItemId", "switchDisarmsId"]

## Nom de la touche d'icône (atelier), clé de nom par défaut.
const META := {
	"switch": {"icon": "lever", "name": "ui.mech.t_switch"},
	"brazier": {"icon": "flame", "name": "ui.mech.t_brazier"},
	"plate": {"icon": "plate", "name": "ui.mech.t_plate"},
	"bell": {"icon": "bell", "name": "ui.mech.t_bell"},
	"statue": {"icon": "statue", "name": "ui.mech.t_statue"},
	"tome": {"icon": "book", "name": "ui.mech.t_tome"},
	"inscription": {"icon": "scroll", "name": "ui.mech.t_inscription"},
	"offering": {"icon": "altar", "name": "ui.mech.t_offering"},
	"crack": {"icon": "crack", "name": "ui.mech.t_crack"},
	"prisoner": {"icon": "cage", "name": "ui.mech.t_prisoner"},
	"chasm": {"icon": "chasm", "name": "ui.mech.t_chasm"},
	"pendulum": {"icon": "pendulum", "name": "ui.mech.t_pendulum"},
}

const SYMBOLS := 6          # runes gravées sur les dalles (voir TrapPuzzle.RUNES)
const COLORS := 6           # couleurs des manches de levier
const PITCHES := 3          # cloches grave, médiane, aiguë
const FACES := 4            # N, E, S, O
const DEFAULT_BURN := 30    # pas de monstres (0,5 s) pendant lesquels un brasero allumé reste allumé
const WALLS := ["N", "E", "S", "O"]

static func is_mech(t: String) -> bool:
	return ELEMENTS.has(t) or SINGLES.has(t) or INFO.has(t)

static func is_element(t: String) -> bool:
	return ELEMENTS.has(t)

## Types qui portent des effets (tout sauf la plaque d'indice).
static func has_effects(t: String) -> bool:
	return ELEMENTS.has(t) or SINGLES.has(t)

static func group_of(it: Dictionary) -> String:
	var g := str(it.get("group", ""))
	return g if g != "" else str(it.get("id", ""))

static func is_hidden_at_start(it: Dictionary) -> bool:
	return bool(it.get("startHidden", false))

## Éléments d'un groupe, triés par rang puis par identifiant (ordre stable).
static func members(level: Dictionary, gid: String) -> Array:
	var out: Array = []
	for it in level.get("items", []):
		if ELEMENTS.has(str(it.get("type", ""))) and group_of(it) == gid:
			out.append(it)
	out.sort_custom(func(a, b):
		var oa := int(a.get("order", 0))
		var ob := int(b.get("order", 0))
		if oa != ob:
			return oa < ob
		return str(a.id) < str(b.id))
	return out

## « single » : un élément seul sans ordre (effet immédiat) ; « seq » : au moins un rang > 0 (à actionner dans l'ordre) ; « all » : tous une fois.
static func mode(level: Dictionary, gid: String) -> String:
	var m := members(level, gid)
	if m.size() <= 1 and (m.is_empty() or int(m[0].get("order", 0)) <= 0):
		return "single"
	for it in m:
		if int(it.get("order", 0)) > 0:
			return "seq"
	return "all"

## Identifiants des groupes d'éléments d'un niveau, dans l'ordre d'apparition.
static func groups(level: Dictionary) -> Array:
	var out: Array = []
	for it in level.get("items", []):
		if ELEMENTS.has(str(it.get("type", ""))):
			var g := group_of(it)
			if not out.has(g):
				out.append(g)
	return out

static func find_item(level: Dictionary, id: String) -> Dictionary:
	for d in level.get("items", []):
		if str(d.id) == id:
			return d
	return {}

## Valeurs initiales d'un objet qu'on vient de poser (atelier) ou de générer.
static func defaults(t: String) -> Dictionary:
	match t:
		"switch": return {"style": "lever", "color": 0, "group": "", "order": 0}
		"brazier": return {"burnTicks": DEFAULT_BURN, "group": "", "order": 0}
		"plate": return {"symbol": 0, "group": "", "order": 0, "trapDmgMin": 2, "trapDmgMax": 5}
		"bell": return {"pitch": 1, "group": "", "order": 0}
		"statue": return {"facing": 0, "targetFacing": 0, "group": "", "order": 0}
		"tome": return {"text": "", "group": "", "order": 0}
		"inscription": return {"text": "", "hintGroup": ""}
		"offering": return {"style": "altar", "offerMode": "gold", "offerGold": 50, "offerCategory": "potion", "offerCount": 2, "offerHealPct": 0}
		"crack": return {"wall": "N", "crackForce": 50, "trapDmgMin": 1, "trapDmgMax": 3}
		"prisoner": return {"wall": "N", "needKey": true, "rewardGold": 25, "text": ""}
		"chasm": return {"needKey": false, "trapDmgMin": 2, "trapDmgMax": 6}
		"pendulum": return {"axis": "ns", "permanent": true, "leverId": "", "trapDmgMin": 2, "trapDmgMax": 6}
	return {}

## Nom par défaut d'un objet de ce type (texte affiché).
static func default_name(t: String) -> String:
	return L.t(str(META.get(t, {}).get("name", "common.nouvel_objet")))

# ------------------------------------------------------------------ textes d'indice

static func color_name(i: int) -> String:
	return L.t("ui.mech.color_%d" % clampi(i, 0, COLORS - 1))

static func symbol_name(i: int) -> String:
	return L.t("ui.mech.symbol_%d" % clampi(i, 0, SYMBOLS - 1))

static func symbol_of(i: int) -> String:
	return L.t("ui.mech.symbol_of_%d" % clampi(i, 0, SYMBOLS - 1))

static func pitch_name(i: int) -> String:
	return L.t("ui.mech.pitch_%d" % clampi(i, 0, PITCHES - 1))

static func face_name(i: int) -> String:
	return L.t("ui.mech.face_%d" % posmod(i, FACES))

## Description d'un élément pour une plaque d'indice (« le levier rouge », « la rune du soleil », « la cloche grave »…).
static func element_label(it: Dictionary) -> String:
	match str(it.get("type", "")):
		"switch":
			return L.fa(L.t("ui.mech.lbl_valve") if str(it.get("style", "lever")) == "valve" else L.t("ui.mech.lbl_lever"), color_name(int(it.get("color", 0))))
		"plate": return L.fa(L.t("ui.mech.lbl_plate"), symbol_of(int(it.get("symbol", 0))))
		"bell": return L.fa(L.t("ui.mech.lbl_bell"), pitch_name(int(it.get("pitch", 1))))
		"statue": return L.fa(L.t("ui.mech.lbl_statue"), [str(it.get("name", "")), face_name(int(it.get("targetFacing", 0)))])
		"brazier": return str(it.get("name", L.t("ui.mech.t_brazier")))
		"tome": return str(it.get("name", L.t("ui.mech.t_tome")))
	return str(it.get("name", ""))

## Texte d'une plaque d'indice : le sien (`text`), sinon celui que décrit son groupe (`hintGroup`) : ordre des éléments, orientations…
static func hint_text(level: Dictionary, it: Dictionary) -> String:
	var own := str(it.get("text", "")).strip_edges()
	if own != "":
		return own
	var gid := str(it.get("hintGroup", ""))
	if gid == "":
		return L.t("ui.mech.hint_blank")
	var m := members(level, gid)
	if m.is_empty():
		return L.t("ui.mech.hint_blank")
	var parts: PackedStringArray = []
	for e in m:
		parts.append(element_label(e))
	var md := mode(level, gid)
	var t0 := str(m[0].get("type", ""))
	if t0 == "statue":
		return L.fa(L.t("ui.mech.hint_statues"), "; ".join(parts))
	if md == "seq":
		return L.fa(L.t("ui.mech.hint_seq"), ", ".join(parts))
	if t0 == "brazier":
		return L.fa(L.t("ui.mech.hint_braziers"), m.size())
	if t0 == "tome":
		return L.fa(L.t("ui.mech.hint_tomes"), m.size())
	return L.fa(L.t("ui.mech.hint_all"), ", ".join(parts))

# ------------------------------------------------------------------ cohérence

## Références cassées, groupes incomplets, ordres doubles… Chaque anomalie : {id, key (clé de langue), args}. Sert à l'atelier (liste d'avertissements)
## et aux tests ; aucun avertissement ne bloque la partie : `sanitize` corrige l'essentiel à la volée.
static func validate(level: Dictionary) -> Array:
	var out: Array = []
	var ids := {}
	for it in level.get("items", []):
		ids[str(it.id)] = it
	var door_ids := {}
	for d in level.get("doors", []):
		door_ids[str(d.id)] = d
	for st in level.get("stairs", []):
		door_ids[str(st.id)] = st
	var mon_ids := {}
	for m in level.get("monsters", []):
		mon_ids[str(m.id)] = m
	for it in level.get("items", []):
		var t := str(it.get("type", ""))
		var id := str(it.id)
		if has_effects(t):
			var did := str(it.get("switchOpensDoorId", ""))
			if did != "" and not door_ids.has(did):
				out.append({"id": id, "key": "ui.mech.w_door_missing", "args": [str(it.get("name", id))]})
			var mid := str(it.get("switchRevealMonsterId", ""))
			if mid != "" and not mon_ids.has(mid):
				out.append({"id": id, "key": "ui.mech.w_monster_missing", "args": [str(it.get("name", id))]})
			var rid := str(it.get("switchRevealItemId", ""))
			if rid != "":
				if not ids.has(rid):
					out.append({"id": id, "key": "ui.mech.w_item_missing", "args": [str(it.get("name", id))]})
				elif not bool(ids[rid].get("startHidden", false)):
					out.append({"id": id, "key": "ui.mech.w_item_visible", "args": [str(it.get("name", id)), str(ids[rid].get("name", rid))]})
			var pid := str(it.get("switchDisarmsId", ""))
			if pid != "" and not ids.has(pid):
				out.append({"id": id, "key": "ui.mech.w_trap_missing", "args": [str(it.get("name", id))]})
			if bool(it.get("startHidden", false)) and t != "switch" and ELEMENTS.has(t):
				out.append({"id": id, "key": "ui.mech.w_hidden_element", "args": [str(it.get("name", id))]})
		if t == "inscription":
			var hg := str(it.get("hintGroup", ""))
			if hg != "" and members(level, hg).is_empty():
				out.append({"id": id, "key": "ui.mech.w_hint_group", "args": [str(it.get("name", id)), hg]})
			elif hg == "" and str(it.get("text", "")).strip_edges() == "":
				out.append({"id": id, "key": "ui.mech.w_hint_empty", "args": [str(it.get("name", id))]})
		if t == "prisoner" or t == "chasm":
			if bool(it.get("needKey", false)) and not _has_key_for(level, id):
				out.append({"id": id, "key": "ui.mech.w_no_key", "args": [str(it.get("name", id))]})
		if t == PENDULUM:
			var lid := str(it.get("leverId", ""))
			if lid != "" and not ids.has(lid):
				out.append({"id": id, "key": "ui.mech.w_lever_missing", "args": [str(it.get("name", id))]})
	for gid in groups(level):
		var m := members(level, gid)
		var md := mode(level, gid)
		if md == "seq":
			var seen := {}
			for e in m:
				var o := int(e.get("order", 0))
				if o <= 0:
					out.append({"id": str(e.id), "key": "ui.mech.w_order_zero", "args": [gid]})
				elif seen.has(o):
					out.append({"id": str(e.id), "key": "ui.mech.w_order_dup", "args": [gid, o]})
				seen[o] = true
		if m.size() == 1 and md == "seq":
			out.append({"id": str(m[0].id), "key": "ui.mech.w_group_alone", "args": [str(m[0].get("name", gid)) if str(gid) == str(m[0].id) else gid]})
		var effects := 0
		for e in m:
			for k in EFFECT_KEYS:
				if str(e.get(k, "")) != "":
					effects += 1
		var gname: String = str(gid) if m.is_empty() or str(gid) != str(m[0].id) else str(m[0].get("name", gid))      # objet seul : son nom, pas son identifiant interne
		if effects == 0 and str(m[0].get("message", "")) == "" and m.size() > 0:
			var any_msg := false
			for e in m:
				if str(e.get("message", "")) != "":
					any_msg = true
			if not any_msg:
				out.append({"id": str(m[0].id), "key": "ui.mech.w_no_effect", "args": [gname]})
		if m.size() > 0 and str(m[0].get("type", "")) == "statue":
			pass
	return out

static func _has_key_for(level: Dictionary, target_id: String) -> bool:
	for it in level.get("items", []):
		if str(it.get("type", "")) == "key" and str(it.get("opensDoorId", "")) == target_id:
			return true
	return false

## Efface les références vers des objets, portes ou monstres qui n'existent plus ; renvoie le nombre de corrections.
static func sanitize(level: Dictionary) -> int:
	var n := 0
	var ids := {}
	for it in level.get("items", []):
		ids[str(it.id)] = true
	var door_ids := {}
	for d in level.get("doors", []):
		door_ids[str(d.id)] = true
	for st in level.get("stairs", []):
		door_ids[str(st.id)] = true
	var mon_ids := {}
	for m in level.get("monsters", []):
		mon_ids[str(m.id)] = true
	for it in level.get("items", []):
		var t := str(it.get("type", ""))
		if has_effects(t):
			if str(it.get("switchOpensDoorId", "")) != "" and not door_ids.has(str(it.switchOpensDoorId)):
				it["switchOpensDoorId"] = ""
				n += 1
			if str(it.get("switchRevealMonsterId", "")) != "" and not mon_ids.has(str(it.switchRevealMonsterId)):
				it["switchRevealMonsterId"] = ""
				n += 1
			if str(it.get("switchRevealItemId", "")) != "" and not ids.has(str(it.switchRevealItemId)):
				it["switchRevealItemId"] = ""
				n += 1
			if str(it.get("switchDisarmsId", "")) != "" and not ids.has(str(it.switchDisarmsId)):
				it["switchDisarmsId"] = ""
				n += 1
		if t == PENDULUM and str(it.get("leverId", "")) != "" and not ids.has(str(it.leverId)):
			it["leverId"] = ""
			n += 1
	return n

## Retire un objet d'un niveau en nettoyant tout ce qui le visait (atelier).
static func remove_item(level: Dictionary, id: String) -> void:
	var items: Array = level.get("items", [])
	for i in range(items.size() - 1, -1, -1):
		if str(items[i].id) == id:
			items.remove_at(i)
	sanitize(level)
	for it in items:      # un groupe qui se vide : les orphelins gardent leur nom de groupe (sans effet)
		if str(it.get("type", "")) == "key" and str(it.get("opensDoorId", "")) == id:
			it["opensDoorId"] = ""

## Identifiant de groupe libre (« g1 », « g2 »…) pour un nouveau groupe.
static func new_group_id(level: Dictionary) -> String:
	var taken := {}
	for g in groups(level):
		taken[g] = true
	var i := 1
	while taken.has("g%d" % i):
		i += 1
	return "g%d" % i
