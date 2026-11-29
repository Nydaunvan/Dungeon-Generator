class_name Statuses
extends RefCounted
## Statuts (poison, brûlure, étourdissement, célérité…) — portage de STATUS_DEFS, tryApplyStatusFromSpell
## et des ticks du HTML. Un statut : {"type", "remaining", "power", "casterId"}.

static func defs() -> Dictionary:
	return Data.constants.get("STATUS_DEFS", {})

static func def(type: String) -> Dictionary:
	return defs().get(type, {})

## Statuts encore actifs (durée restante > 0 et type connu), du plus prioritaire au moins prioritaire.
const PRIORITY := ["freeze", "stun", "burn", "poison", "lifedrain", "weaken", "warcry", "slow", "haste", "vigor", "weaponfire"]

static func active(holder: Dictionary) -> Array:
	var out: Array = []
	for e in holder.get("statusEffects", []):
		if int(e.get("remaining", 0)) > 0 and not def(str(e.type)).is_empty():
			out.append(e)
	out.sort_custom(func(a, b): return PRIORITY.find(str(a.type)) < PRIORITY.find(str(b.type)))
	return out

## Libellé et icône d'un statut tel que le joueur le voit : le sommeil (étourdissement « endormi » de la berceuse) a les siens.
static func label_of(e: Dictionary) -> String:
	if str(e.get("look", "")) == "sleep":
		return L.t("ui.status.sommeil")
	return str(def(str(e.get("type", ""))).get("label", e.get("type", "")))

static func icon_of(e: Dictionary) -> String:
	if str(e.get("look", "")) == "sleep":
		return "💤"
	return str(def(str(e.get("type", ""))).get("icon", "✨"))

static func has(holder: Dictionary, type: String) -> bool:
	for e in active(holder):
		if str(e.type) == type:
			return true
	return false

## Étourdi / gelé : ne peut pas agir.
static func is_disabled(holder: Dictionary) -> bool:
	for e in active(holder):
		if bool(def(str(e.type)).get("disables", false)):
			return true
	return false

static func speed_bonus(holder: Dictionary) -> int:
	var total := 0
	for e in active(holder):
		total += int(def(str(e.type)).get("speedBonus", 0))
	return total

static func flat_damage_bonus(holder: Dictionary) -> int:
	for e in active(holder):
		var b := int(def(str(e.type)).get("bonusDmgFlat", 0))
		if b > 0:
			return b
	return 0

## Réduction (%) des dégâts infligés par un monstre affaibli / vulnérable.
static func damage_reduction_pct(holder: Dictionary) -> int:
	for e in active(holder):
		var p := int(def(str(e.type)).get("dmgReductionPct", 0))
		if p > 0:
			return p
	return 0

static func resist_reduction_pct(holder: Dictionary) -> int:
	for e in active(holder):
		var p := int(def(str(e.type)).get("resistReductionPct", 0))
		if p > 0:
			return p
	return 0

## Effets DÉTAILLÉS d'un statut actif `e` ({type, remaining, power}), une phrase courte par effet, chiffrée : affichés dans la fiche
## de survol d'un personnage, les détails de caractéristiques de l'inventaire et la fiche du monstre.
static func effect_lines(e: Dictionary) -> Array:
	var sd := def(str(e.get("type", "")))
	var lines: Array = []
	if sd.is_empty():
		return lines
	var turns := int(e.get("remaining", 0))
	if bool(sd.get("dot", false)):
		var power := maxi(1, int(e.get("power", 3)))
		lines.append(L.fa(L.t("ui.status.fx_dot"), [power, power * turns]))
	if bool(sd.get("heals", false)):
		lines.append(L.t("ui.status.fx_heals"))
	if bool(sd.get("disables", false)):
		lines.append(L.t("ui.status.fx_disables"))
	var sp := int(sd.get("speedBonus", 0))
	if sp != 0:
		lines.append(L.fa(L.t("ui.status.fx_speed"), ("+%d" % sp) if sp > 0 else str(sp)))
	if int(sd.get("dmgReductionPct", 0)) > 0:
		lines.append(L.fa(L.t("ui.status.fx_dmg"), int(sd.dmgReductionPct)))
	if int(sd.get("resistReductionPct", 0)) > 0:
		lines.append(L.fa(L.t("ui.status.fx_resist"), int(sd.resistReductionPct)))
	if int(sd.get("statusDurationCutPct", 0)) > 0:
		lines.append(L.fa(L.t("ui.status.fx_cut"), int(sd.statusDurationCutPct)))
	if int(sd.get("bonusDmgFlat", 0)) > 0:
		lines.append(L.fa(L.t("ui.status.fx_flat"), int(sd.bonusDmgFlat)))
	if turns > 0:
		lines.append(L.fa(L.t("ui.status.fx_left"), turns))
	return lines

## Statut « mauvais » pour celui qui le porte (dégâts sur la durée, incapacité, ralentissement, affaiblissement).
static func is_harmful(e: Dictionary) -> bool:
	var sd := def(str(e.get("type", "")))
	return bool(sd.get("dot", false)) or bool(sd.get("disables", false)) or int(sd.get("speedBonus", 0)) < 0 or int(sd.get("dmgReductionPct", 0)) > 0

## Libellé de la pastille de portrait (gel, brûlure, poison) ou "".
static func badge_type(c: Dictionary) -> String:
	for t in ["freeze", "burn", "poison"]:
		if has(c, t):
			return t
	return ""

## Tente d'appliquer le statut d'un sort. `spell_override` permet de forcer type/durée (sommeil).
static func apply_from_spell(gs: GameState, spell: Dictionary, holder: Dictionary, display_name: String,
		caster_id: String, is_party: bool) -> bool:
	var type := str(spell.get("statusEffect", ""))
	var sdef := def(type)
	if type == "" or sdef.is_empty():
		return false
	if GameRng.f("combat") * 100.0 > float(spell.get("statusChance", 0)):
		return false
	var duration := maxi(1, int(spell.get("statusDuration", 3)))
	var power := maxi(1, int(spell.get("statusPower", 3)))
	if is_party and (bool(sdef.get("dot", false)) or bool(sdef.get("disables", false))) and has(holder, "vigor"):
		var cut := int(def("vigor").get("statusDurationCutPct", 0))
		if cut > 0:
			duration = maxi(1, int(round(duration * (1.0 - cut / 100.0))))
	var list: Array = holder.get("statusEffects", [])
	var look := str(spell.get("statusLook", ""))
	var found := false
	for e in list:
		if str(e.type) == type:
			e["remaining"] = duration
			e["power"] = power
			e["casterId"] = caster_id
			e["look"] = look
			found = true
	if not found:
		list.append({"type": type, "remaining": duration, "power": power, "casterId": caster_id, "look": look})
	holder["statusEffects"] = list
	var shown := {"look": look, "type": type}
	gs.log_combat(L.fa(L.t("rules.statuses.est_affecte_par"), [icon_of(shown), display_name, label_of(shown)]), is_party)
	if is_party:
		Characters.recompute(holder, gs.cfg)
	return true

## Retire les statuts négatifs (dégâts sur la durée / incapacitants) — sort de dissipation.
static func dispel(holder: Dictionary) -> Array:
	var removed: Array = []
	var kept: Array = []
	for e in holder.get("statusEffects", []):
		var d := def(str(e.type))
		if not d.is_empty() and (bool(d.get("dot", false)) or bool(d.get("disables", false))):
			removed.append(str(d.label))
		else:
			kept.append(e)
	holder["statusEffects"] = kept
	return removed

static func give(holder: Dictionary, type: String, duration: int, caster_id: String) -> void:
	var list: Array = (holder.get("statusEffects", []) as Array).filter(func(e): return str(e.type) != type)
	list.append({"type": type, "remaining": duration, "power": 1, "casterId": caster_id})
	holder["statusEffects"] = list
