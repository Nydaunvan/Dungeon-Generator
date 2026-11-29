extends Node
## Complète la spec du Donjon d'Origine (tools/origin/spec.json, écrite par tools/origin/layout.py) avec les formules du jeu :
## stats des monstres et des boss, résistances, effets, équipement par rareté, butin caché, clés de sortie, groupe de héros.
## Le hasard est figé (graine fixe) : le donjon est identique à chaque génération. -- spec=... out=...
const SEED := 20260101

var gen: DungeonGenerator
var legend_n := 0

func _ready() -> void:
	var spec_path := "res://tools/origin/spec.json"
	var out := "/tmp/origin_levels.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("spec="):
			spec_path = a.substr(5)
		elif a.begins_with("out="):
			out = a.substr(4)
	await get_tree().process_frame
	seed(SEED)
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(spec_path))
	var cfg: Dictionary = Data.original_config.duplicate(true)
	gen = DungeonGenerator.new(cfg, "normal", 1, [])
	gen.diff_mult = 1.0
	var levels: Array = []
	var n: int = (spec.levels as Array).size()
	for i in n:
		levels.append(_level(spec.levels[i], i, n, cfg))
	var party := _party(cfg)
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"title": spec.title, "levels": levels, "party": party}, "  "))
	print("OK : %d niveaux, %d héros -> %s" % [levels.size(), party.size(), out])
	get_tree().quit()

# ------------------------------------------------------------------ équipement

func _legend_name() -> String:
	var names: Array = DungeonGenerator.LEGENDARY_NAMES
	var s: String = str(names[legend_n % names.size()])
	legend_n += 1
	return s

## Objet d'équipement `g` ({gen, wt|slot, rarity}) posé en (x, y), avec les formules du générateur mais un type et une rareté imposés.
func _gear(g: Dictionary, id: String, x: int, y: int, i: int, source: String) -> Dictionary:
	gen.lvl_i = i
	var scale := 1.1 if source == "chest" else (1.3 if (source == "boss" and g.gen != "weapon") else 1.0)
	var it: Dictionary
	match str(g.gen):
		"weapon":
			var wt := str(g.get("wt", "sword"))
			var fl := gen.flavor(DungeonGenerator.EQUIP_ICONS.get(wt, DungeonGenerator.EQUIP_ICONS.sword), L.t("rules.dungeon_generator.arme_trouvee"))
			var ex := {"weaponType": wt, "bonusAtkMin": int(round((2 + i) * (scale if source == "chest" else 1.0))), "bonusAtkMax": int(round((3 + i * 2) * (scale if source == "chest" else 1.0)))}
			if source == "boss":
				ex.bonusAtkMin = 3 + i * 2
				ex.bonusAtkMax = 5 + i * 2
			ex.merge(gen.weapon_stats(wt), true)
			it = gen._item(id, fl, x, y, "weapon", ex)
		"armor":
			var slot := str(g.get("slot", "body"))
			var fl2 := gen.flavor(DungeonGenerator.EQUIP_ICONS.get(slot, DungeonGenerator.EQUIP_ICONS.body), L.t("rules.dungeon_generator.equipement_trouve"))
			var ex2 := {"slot": slot}
			ex2.merge(gen._scaled(gen.armor_stats(), scale) if scale != 1.0 else gen.armor_stats(), true)
			it = gen._item(id, fl2, x, y, "armor", ex2)
		_:
			var fl3 := gen.flavor(DungeonGenerator.EQUIP_ICONS.jewelry, L.t("rules.dungeon_generator.bijou_trouve"))
			it = gen._item(id, fl3, x, y, "jewelry", gen._scaled(gen.armor_stats(), scale) if scale != 1.0 else gen.armor_stats())
	var tier := str(g.get("rarity", "common"))
	if tier == "legendary" or tier == "mythic":
		Rarity.upgrade_to(it, tier, func(): return randf())
		it["name"] = _legend_name()
	else:
		Rarity.apply(it, tier, func(): return randf())
	return it

func _potion(kind: String, id: String, x: int, y: int, i: int) -> Dictionary:
	if kind == "stamina":
		return {"id": id, "name": L.t("common.potion_endurance"), "icon": "@icon:potion_endurance", "x": x, "y": y, "type": "potion", "staminaRestore": 15 + i * 5}
	return {"id": id, "name": L.t("common.potion_de_soin"), "icon": "@icon:potion_heal", "x": x, "y": y, "type": "potion", "heal": 10 + i * 4}

func _make(g: Dictionary, id: String, x: int, y: int, i: int, source: String) -> Dictionary:
	if str(g.gen) == "potion":
		return _potion(str(g.get("kind", "heal")), id, x, y, i)
	return _gear(g, id, x, y, i, source)

# ------------------------------------------------------------------ niveaux

func _icon_name(icon: String) -> String:
	for cat in Data.constants.get("ICON_CATALOG", []):
		for e in cat[1]:
			if str(e[0]) == icon:
				return str(e[1])
	return icon

func _level(sp: Dictionary, i: int, n: int, cfg: Dictionary) -> Dictionary:
	var lv: Dictionary = sp.duplicate(true)
	lv.erase("idx")
	var sx := int(lv.startX)
	var sy := int(lv.startY)
	var items: Array = []
	for it in lv.items:
		if it.has("gen"):
			var g: Dictionary = it
			items.append(_make(g, str(it.id), int(it.x), int(it.y), i, "floor"))
			continue
		if it.has("contents"):
			var cont: Array = []
			var k := 0
			for c in it.contents:
				cont.append(_make(c, "%s_%d" % [it.id, k], int(it.x), int(it.y), i, str(c.get("source", "chest"))))
				k += 1
			it["contents"] = cont
		items.append(it)
	var mons: Array = []
	var base_force := 8.0 + DungeonGenerator._depth_bonus(i, 3)
	var base_dex := 8.0 + DungeonGenerator._depth_bonus(i, 2)
	var base_con := 6.0 + DungeonGenerator._depth_bonus(i, 2)
	var baseline := base_force + base_dex + base_con
	var bbf := 22.0 + DungeonGenerator._depth_bonus(i, 6)
	var bbd := 16.0 + DungeonGenerator._depth_bonus(i, 4)
	var bbc := 20.0 + DungeonGenerator._depth_bonus(i, 6)
	var li := 0
	for sm in lv.monsters:
		var icon := str(sm.icon)
		var nm := _icon_name(icon)
		if sm.get("boss", false):
			var prof: Dictionary = DungeonGenerator.BOSS_PROFILE.get(icon, {})
			var bf := int(round(bbf * float(prof.get("force", 1.0)))) + randi_range(-3, 3)
			var bd := int(round(bbd * float(prof.get("dex", 1.0)))) + randi_range(-3, 3)
			var bc := int(round(bbc * float(prof.get("con", 1.0)))) + randi_range(-3, 3)
			var power := float(bf + bd + bc) / (bbf + bbd + bbc)
			var sp_rng: Array = prof.get("speed", [8, 12])
			var ability := str(sm.get("ability", ""))
			var b := {"id": sm.id, "name": "👑 " + nm, "icon": "@icon:" + icon, "x": sm.x, "y": sm.y, "isBoss": true,
				"force": bf, "dex": bd, "con": bc, "speed": randi_range(int(sp_rng[0]), int(sp_rng[1])),
				"resistPhys": randi_range(10, 25) if randf() < 0.4 else 0, "resistMagic": randi_range(10, 25) if randf() < 0.4 else 0,
				"abilitySpellId": ability, "abilityChance": randi_range(35, 50) if ability != "" else 0,
				"enrageThreshold": int(sm.rage[0]), "enrageBonusPct": int(sm.rage[1]), "patrolRadius": randi_range(2, 3),
				"attackSpeed": gen.rand_f1(2.2, 3),
				"xpReward": maxi(20, int(round((60 + i * 25) * power))), "goldReward": maxi(15, int(round((30 + i * 15) * power))), "opensDoorId": ""}
			b.merge(Resist.roll(icon, true, 100.0, true), true)
			b["hpMult"] = float(cfg.get("bossFinalHpMult", 2.2)) if i == n - 1 else float(cfg.get("bossHpMult", 1.8))
			b["dmgMult"] = 1.0 + float(cfg.get("bossDmgPct", 10)) / 100.0
			var rw := 1.0 + float(cfg.get("bossRewardPct", 25)) / 100.0
			b["xpReward"] = int(round(int(b.xpReward) * rw))
			b["goldReward"] = int(round(int(b.goldReward) * rw))
			b.merge(MonsterEffects.roll(icon, true, 100.0, true, i), true)
			var lid := "loot_boss_%d" % i
			items.append(_hidden(_make(sm.loot, lid, sx, sy, i, "boss")))
			b["lootItemId"] = lid
			b["lootChance"] = 100
			if (lv.stairs[0].action.type == "level"):
				var kid := "key_exit_%d" % i
				items.append({"id": kid, "name": L.t("rules.dungeon_generator.cle_de_l_arche"), "icon": "@icon:misc_key", "x": sx, "y": sy, "type": "key", "opensDoorId": lv.stairs[0].id, "startHidden": true})
				b["lootItemId2"] = kid
				b["lootChance2"] = 100
			mons.append(b)
			continue
		var tmult := DungeonGenerator.tier_mult(cfg, DungeonGenerator.tier_of(cfg, icon))
		var mf := maxi(4, int(round((base_force + randi_range(-2, 2)) * tmult)))
		var md := maxi(4, int(round((base_dex + randi_range(-2, 2)) * tmult)))
		var mc := maxi(4, int(round((base_con + randi_range(-2, 2)) * tmult)))
		var pw := float(mf + md + mc) / baseline
		var grp := int(sm.get("group", 0))
		var m := {"id": sm.id, "name": nm, "icon": "@icon:" + icon, "x": sm.x, "y": sm.y,
			"force": mf, "dex": md, "con": mc, "speed": randi_range(11, 18), "abilitySpellId": "", "abilityChance": 0,
			"patrolRadius": int(sm.get("patrol", 6)), "attackSpeed": float(sm.get("atk", 2.0)),
			"xpReward": maxi(3, int(round((10 + i * 6) * pw))), "goldReward": maxi(1, int(round((4 + i * 3) * pw))),
			"opensDoorId": "", "isGroup": grp > 0, "groupSize": grp}
		var dd := 1.0 + DungeonGenerator.MONSTER_DMG_DEPTH * i
		if dd != 1.0:
			m["dmgMult"] = dd
		m.merge(gen._resist(), true)
		m.merge(Resist.roll(icon, false, 100.0, true), true)
		if sm.get("status", false):
			m.merge(MonsterEffects.roll(icon, false, 100.0, true, i), true)
		if sm.has("rage"):
			m["enrageThreshold"] = int(sm.rage[0])
			m["enrageBonusPct"] = int(sm.rage[1])
		else:
			m["enrageThreshold"] = 0
			m["enrageBonusPct"] = 0
		if sm.has("loot"):
			var lid2 := "loot_%d_%d" % [i, li]
			li += 1
			items.append(_hidden(_make(sm.loot, lid2, sx, sy, i, "monster")))
			m["lootItemId"] = lid2
			m["lootChance"] = 70
		mons.append(m)
	lv["items"] = items
	lv["monsters"] = mons
	return lv

func _hidden(it: Dictionary) -> Dictionary:
	it["startHidden"] = true
	return it

# ------------------------------------------------------------------ groupe

## Thane, Mira et Zael gardent leur fiche d'origine ; Sable l'archère cède la place à un druide (fiche tirée avec les formules du générateur).
func _party(cfg: Dictionary) -> Array:
	var base: Array = (cfg.get("party", []) as Array).duplicate(true)
	var gp: Array = DungeonGenerator.generate_party(cfg, "normal", [{"classId": "class_druid", "portrait": -1}])
	var d: Dictionary = gp[0]
	d["id"] = "c2"
	d["name"] = "Sylve"
	d["portrait"] = ""
	d.erase("hpDoubleStart")
	d.erase("portrait")
	var out: Array = []
	for h in base:
		out.append(d if str(h.id) == "c2" else h)
	return out
