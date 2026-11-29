extends Node
## Simulation d'équilibrage : vrais donjons générés (Normal), groupe type, XP réelle, combats abstraits (une action par participant et par manche).
## Mesure par niveau de donjon : niveau moyen des héros, durée des combats, part des PV du groupe perdue, taux de défaite.
## godot --headless --path . res://tools/sim_balance.tscn -- [runs=30] [levels=10] [coef=0.75] [late=0.5] [mult3=1.15] [bosshp=1.8] [sec=4] [party=class_warrior,class_archer,class_mage,class_priest]
var cfg: Dictionary
var sec_per_round := 4.0

func _ready() -> void:
	var runs := 30
	var nlev := 10
	var party_ids := ["class_warrior", "class_archer", "class_mage", "class_priest"]
	var mult3 := -1.0
	var bosshp := -1.0
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() != 2:
			continue
		match kv[0]:
			"runs": runs = int(kv[1])
			"levels": nlev = int(kv[1])
			"coef": Stats.LEVEL_SPELL_COEF = float(kv[1])
			"late": DungeonGenerator.DEPTH_LATE = float(kv[1])
			"mdmg": DungeonGenerator.MONSTER_DMG_DEPTH = float(kv[1])
			"mult3": mult3 = float(kv[1])
			"bosshp": bosshp = float(kv[1])
			"sec": sec_per_round = float(kv[1])
			"party": party_ids = Array(kv[1].split(","))
	await get_tree().process_frame
	var acc: Array = []
	for i in nlev:
		acc.append({"lvl": 0.0, "n": 0, "mon_r": 0.0, "mon_loss": 0.0, "mon_n": 0, "mon_wipe": 0, "boss_r": 0.0, "boss_loss": 0.0, "boss_n": 0, "boss_wipe": 0, "pcrit": 0.0})
	for r in runs:
		var base: Dictionary = Data.original_config.duplicate(true)
		if mult3 > 0.0:
			base["tierSettings"]["mult3"] = mult3
		if bosshp > 0.0:
			base["bossHpMult"] = bosshp
		var picks: Array = []
		for id in party_ids:
			picks.append({"classId": id, "portrait": -1})
		var dcfg: Dictionary = DungeonGenerator.build_config(base, nlev, 20, 20, "normal", [], 1, 1000 + r, picks)
		cfg = dcfg
		_run(dcfg, acc, party_ids)
	print("niv | niv.héros | combat : manches  PV perdus  défaites | boss : manches  PV perdus  défaites")
	for i in nlev:
		var a: Dictionary = acc[i]
		print("%3d | %9.1f | %8.1f  %8.0f %%  %7.0f %% | %8.1f  %8.0f %%  %7.0f %%" % [i + 1, a.lvl / maxf(1, a.n), a.mon_r / maxf(1, a.mon_n),
			100.0 * a.mon_loss / maxf(1, a.mon_n), 100.0 * a.mon_wipe / maxf(1, a.mon_n), a.boss_r / maxf(1, a.boss_n), 100.0 * a.boss_loss / maxf(1, a.boss_n), 100.0 * a.boss_wipe / maxf(1, a.boss_n)])
	get_tree().quit()


func _run(dcfg: Dictionary, acc: Array, party_ids: Array) -> void:
	var heroes: Array = []
	for t in dcfg.party:
		var c := Characters.create(t, dcfg)
		c["xpToNext"] = Characters.xp_to_next(1)
		heroes.append(c)
	for c in heroes:
		_learn(c)
	var lv: Array = dcfg.levels
	for i in lv.size():
		var monsters: Array = lv[i].get("monsters", [])
		var boss: Dictionary = {}
		var normals: Array = []
		for m in monsters:
			if bool(m.get("isBoss", false)):
				boss = m
			else:
				normals.append(m)
		var a: Dictionary = acc[i]
		for c in heroes:
			a.lvl += float(c.level)
			a.n += 1
		for m in normals:
			var res := _fight(heroes, m)
			a.mon_r += res.rounds
			a.mon_loss += res.loss
			a.mon_n += 1
			a.mon_wipe += 1 if res.wipe else 0
			_award(heroes, res.xp)
		if not boss.is_empty():
			var res := _fight(heroes, boss)
			a.boss_r += res.rounds
			a.boss_loss += res.loss
			a.boss_n += 1
			a.boss_wipe += 1 if res.wipe else 0
			_award(heroes, res.xp)


func _award(heroes: Array, xp: int) -> void:
	var share := int(round(float(xp) / heroes.size()))
	for c in heroes:
		c["xp"] = int(c.xp) + share
		while int(c.xp) >= int(c.xpToNext) and int(c.level) < Characters.MAX_LEVEL:
			c["xp"] = int(c.xp) - int(c.xpToNext)
			c["level"] = int(c.level) + 1
			c["statGrowthAccum"] = float(c.get("statGrowthAccum", 0.0)) + 0.4
			while float(c["statGrowthAccum"]) >= 1.0:
				c["statGrowthAccum"] = float(c["statGrowthAccum"]) - 1.0
				for k in ["force", "dex", "con", "int"]:
					c[k] = int(c.get(k, 10)) + 1
			c["baseMaxStamina"] = int(c.get("baseMaxStamina", c.maxStamina)) + 2
			c["xpToNext"] = int(round(int(c.xpToNext) * 1.6))
			var cls := Characters.class_def(cfg, str(c.classId))
			var evo: Array = cls.get("evolvesTo", [])
			if int(c.level) == int(cls.get("evolveLevel", 0)) and not evo.is_empty() and evo[0] != null:
				c["classId"] = str(evo[randi() % evo.size()]) if evo[1] != null else str(evo[0])
			Characters.recompute(c, cfg)
			_learn(c)


func _learn(c: Dictionary) -> void:
	var cls := Characters.class_def(cfg, str(c.classId))
	var known: Array = c.get("spellsKnown", [])
	for step in cls.get("spellProgression", []):
		if int(step.get("level", 99)) <= int(c.level) and not known.has(step.spellId):
			known.append(step.spellId)
	c["spellsKnown"] = known


func _spell(id: String) -> Dictionary:
	for s in cfg.get("spells", []):
		if s.id == id:
			return s
	return {}


## Combat abstrait : manche = une action par participant vivant. Les héros commencent à PV et endurance pleins (70 % d'endurance).
func _fight(heroes: Array, def: Dictionary) -> Dictionary:
	var mons: Array = []
	var n := 1
	if bool(def.get("isGroup", false)):
		n = int(def.get("groupSize", 2))
	for k in n:
		var d := Stats.monster_derived(def)
		mons.append({"hp": float(d.maxHp), "max": float(d.maxHp), "amin": int(d.atkMin), "amax": int(d.atkMax), "rp": int(def.get("resistPhys", 0)), "rm": int(def.get("resistMagic", 0)),
			"ab": str(def.get("abilitySpellId", "")), "abc": int(def.get("abilityChance", 0)), "enrage": int(def.get("enrageThreshold", 0)), "enb": int(def.get("enrageBonusPct", 0)),
			"speed": float(def.get("speed", 12)), "boss": bool(def.get("isBoss", false))})
	var party: Array = []
	var total_max := 0.0
	for c in heroes:
		party.append({"c": c, "hp": float(c.maxHp), "sta": 0.7 * float(c.maxStamina), "cd": {}, "ult": 0.0, "shield": 0.0})
		total_max += float(c.maxHp)
	var rounds := 0
	while rounds < 60:
		rounds += 1
		var alive_m: Array = mons.filter(func(m): return m.hp > 0)
		var alive_h: Array = party.filter(func(h): return h.hp > 0)
		if alive_m.is_empty() or alive_h.is_empty():
			break
		for h in alive_h:
			if h.hp <= 0:
				continue
			alive_m = mons.filter(func(m): return m.hp > 0)
			if alive_m.is_empty():
				break
			_hero_act(h, party, alive_m)
		for m in mons:
			if m.hp <= 0:
				continue
			var targets: Array = party.filter(func(h): return h.hp > 0)
			if targets.is_empty():
				break
			_mon_act(m, targets)
	var left := 0.0
	var wipe := true
	for h in party:
		left += maxf(0.0, h.hp)
		if h.hp > 0:
			wipe = false
	var mons_alive := mons.any(func(m): return m.hp > 0)
	var xp_mult := 1.0
	if bool(def.get("isGroup", false)):
		xp_mult = 2.0 if n == 3 else 1.5
	return {"rounds": rounds, "loss": 1.0 - left / total_max, "wipe": wipe or mons_alive, "xp": int(round(int(def.get("xpReward", 0)) * xp_mult))}


func _hero_act(h: Dictionary, party: Array, mons: Array) -> void:
	var c: Dictionary = h.c
	var power := Stats.spell_power(int(c.effInt))
	var bonus := int(c.get("bonusSpellDmg", 0)) + int(floor((int(c.level) - 1) * Stats.LEVEL_SPELL_COEF))
	# ultime
	var cls := Characters.class_def(cfg, str(c.classId))
	var ult_id := str(cls.get("ultimateSpellId", ""))
	var best := {}
	var best_val := 0.0
	var round_now := float(h.get("t", 0.0))
	h["t"] = round_now + 1.0
	# soins
	var weak: Array = party.filter(func(x): return x.hp > 0 and x.hp < 0.55 * float(x.c.maxHp))
	for sid in c.spellsKnown:
		var s := _spell(str(sid))
		if s.is_empty():
			continue
		var mode := str(s.mode)
		var ready: bool = float(h.cd.get(sid, -99.0)) <= round_now and h.sta >= float(s.get("staminaCost", 0))
		if not ready:
			continue
		var val := 0.0
		match mode:
			"damage":
				val = (float(s.dmgMin) + float(s.dmgMax)) * 0.5 + power + bonus
			"damageGroup":
				val = ((float(s.dmgMin) + float(s.dmgMax)) * 0.5 + power + bonus) * mons.size()
			"healSingle":
				if not weak.is_empty() and float(s.get("healMax", 0)) > 0:
					val = 1000.0 + (float(s.healMin) + float(s.healMax)) * 0.5
			"healParty":
				if weak.size() >= 2:
					val = 1100.0 + (float(s.healMin) + float(s.healMax)) * 0.5
		if val > best_val:
			best_val = val
			best = s
	var ult_ready: bool = ult_id != "" and int(c.level) >= 5 and h.ult >= 100.0
	if ult_ready:
		var us := _spell(ult_id)
		if not us.is_empty() and str(us.mode) in ["damage", "damageGroup"]:
			best = us
			best["_ult"] = true
	if best.is_empty():
		# attaque de base
		var target: Dictionary = _lowest(mons)
		var dmg := float(randi_range(int(c.atkMin), int(c.atkMax)))
		if randf() * 100.0 < float(Stats.crit_total(c)):
			dmg *= 2.0
		target.hp -= maxf(1.0, dmg * (1.0 - float(target.rp) / 100.0))
		h.sta = maxf(0.0, h.sta - 2.0) + 1.0
		h.ult = minf(100.0, h.ult + 10.0)
		return
	var mode: String = str(best.mode)
	if best.get("_ult", false):
		best.erase("_ult")
		h.ult = 0.0
	else:
		h.sta -= float(best.get("staminaCost", 0))
		h.cd[best.id] = round_now + float(best.get("cooldownSec", 6)) / sec_per_round
	h.sta = minf(float(c.maxStamina), h.sta + 1.0)
	match mode:
		"damage":
			var tgt: Dictionary = _lowest(mons)
			var d := float(randi_range(int(best.dmgMin) + power + bonus, int(best.dmgMax) + power + bonus))
			var style_phys := str(best.get("style", "")) == "physical"
			tgt.hp -= maxf(1.0, d * (1.0 - float(tgt.rp if style_phys else tgt.rm) / 100.0))
			h.ult = minf(100.0, h.ult + 10.0)
		"damageGroup":
			for tgt in mons:
				var d := float(randi_range(int(best.dmgMin) + power + bonus, int(best.dmgMax) + power + bonus))
				tgt.hp -= maxf(1.0, d * (1.0 - float(tgt.rm) / 100.0))
			h.ult = minf(100.0, h.ult + 10.0)
		"healSingle":
			var ally: Dictionary = weak[0]
			for x in weak:
				if x.hp < ally.hp:
					ally = x
			ally.hp = minf(float(ally.c.maxHp), ally.hp + float(randi_range(int(best.healMin) + power + bonus, int(best.healMax) + power + bonus)))
		"healParty":
			for x in party:
				if x.hp > 0:
					x.hp = minf(float(x.c.maxHp), x.hp + float(randi_range(int(best.healMin) + power + bonus, int(best.healMax) + power + bonus)))


func _lowest(mons: Array) -> Dictionary:
	var t: Dictionary = mons[0]
	for m in mons:
		if m.hp < t.hp:
			t = m
	return t


func _mon_act(m: Dictionary, targets: Array) -> void:
	var h: Dictionary = targets[randi() % targets.size()]
	var c: Dictionary = h.c
	var dmg: float
	var magic := false
	if m.ab != "" and randi() % 100 < int(m.abc):
		var s := _spell(str(m.ab))
		dmg = float(randi_range(int(s.get("dmgMin", 4)), int(s.get("dmgMax", 8))))
		magic = true
	else:
		dmg = float(randi_range(int(m.amin), int(m.amax)))
		if randi() % 100 < int(Stats.dodge_from_dex(int(c.effDex))):
			return
	if m.enrage > 0 and m.hp < float(m.max) * float(m.enrage) / 100.0:
		dmg *= 1.0 + float(m.enb) / 100.0
	dmg = maxf(1.0, dmg * (1.0 - float(Stats.reduction(c, magic)) / 100.0))
	h.hp -= dmg
	h.ult = minf(100.0, h.ult + 6.0)
