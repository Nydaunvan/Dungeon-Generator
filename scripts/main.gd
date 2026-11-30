extends Node3D
## Scène principale : couloir 3D, équipe, combat au tour par tour.
## Clavier :
##   ↑/Z/W avancer · ↓/S reculer · ←/Q/A et →/D tourner (touches logiques : AZERTY et QWERTY sans réglage)
##   X ou Espace : attaquer (ou interagir s'il n'y a rien à frapper) · F/Entrée : interagir · C : fuir

var level_index: int = 0
var level: Dictionary = {}
var gs: GameState
var grid: DungeonGrid
var level_node: LevelView
var rig: PlayerRig
var ctrl: CombatController
var env: Environment
var layout: GameLayout
var inter: Interactions
var wand: Wanderers
var dock: EquipDock
var _we: WorldEnvironment
var message_label: Label
var _message_tween: Tween
var _popup_layer: Control
var dmg_popups: DamagePopups
var instinct_ui: InstinctOverlay
var _modal_layer: CanvasLayer

## Temps de jeu d'un donjon aléatoire (départage les égalités du classement des défis).
var _choice_poll := 0.0

var _hint_poll := 0.0

func _process(delta: float) -> void:
	_hint_poll -= delta
	if _hint_poll <= 0.0 and gs != null and layout != null and inter != null:
		_hint_poll = 0.2
		var hint := ""
		if not gs.game_over and not ctrl.in_combat() and get_tree().get_nodes_in_group("modal").is_empty():
			hint = inter.interact_hint()
		layout.set_interact_hint(hint)
	if gs != null and not gs.choice_queue.is_empty():
		# talents / évolutions en attente : présentés dès que le combat (et ses effets) est vraiment terminé, sans attendre une action
		_choice_poll -= delta
		if _choice_poll <= 0.0:
			_choice_poll = 0.25
			_check_choices()
	if _pending_slot >= 0:
		if Time.get_ticks_msec() > _pending_slot_until or gs == null or gs.game_over or RunLog.replaying:
			_pending_slot = -1
		elif get_tree().get_nodes_in_group("modal").is_empty() and _try_slot(_pending_slot):
			_pending_slot = -1
	if _pending_cmd != "":
		if Time.get_ticks_msec() > _pending_until or gs == null or gs.game_over:
			_pending_cmd = ""
		elif settled() and not is_game_paused():
			var c := _pending_cmd
			_pending_cmd = ""
			_on_command(c)
	if gs != null:
		GameClock.advance(delta)         # horloge de jeu : la seule référence de temps de la logique (recharges, fontaines)
	if gs != null and Data.play_origin == "random" and not gs.game_over and not gs.won and not gs.in_village:
		Challenges.track_time(gs, delta)
	_tick_ranked_timer()

## Minuteur d'une partie classée : 2 h d'horloge réelle (pauses, inventaire et fenêtres comprises), une seule session, pas de sauvegarde.
## À zéro, la partie est envoyée en l'état et on revient à l'accueil.
var _ranked_t0_ms := 0
var _ranked_t0_set := false
var _ranked_warned := 0
var _ranked_over := false

func _tick_ranked_timer() -> void:
	if RunLog.replaying:
		return
	if gs == null or layout == null or not is_instance_valid(layout):
		return
	if not RunLog.ranked() or str(gs.cfg.get("runId", "")) == "" or gs.game_over or gs.won:
		layout.set_ranked_timer("", Color.WHITE)
		return
	if not _ranked_t0_set:
		_ranked_t0_set = true
		_ranked_t0_ms = Time.get_ticks_msec()
	RankedRun.checkpoint(gs)               # copie du journal pour reprise après plantage (au plus toutes les 15 s)
	var left := RankedRun.TIME_LIMIT_SEC - int((Time.get_ticks_msec() - _ranked_t0_ms) / 1000)
	var col := Color("ffd88a")
	if left <= 120:
		col = Color("e86a5a")
	elif left <= 600:
		col = Color("f0a050")
	var l := maxi(0, left)
	layout.set_ranked_timer(L.t("ui.ranked.timer_label") % ("%d:%02d:%02d" % [l / 3600, (l % 3600) / 60, l % 60]), col)
	if left <= 600 and _ranked_warned < 1:
		_ranked_warned = 1
		show_message(L.t("ui.ranked.warn_10"), 4.0)
	elif left <= 60 and _ranked_warned < 2:
		_ranked_warned = 2
		show_message(L.t("ui.ranked.warn_1"), 4.0)
	if left <= 0 and not _ranked_over:
		_ranked_over = true
		_ranked_time_up()

func _ranked_time_up() -> void:
	_submit_run()
	_end_ranked_run()
	var m := Dialogs.notice(_modals(), L.t("ui.ranked.time_up_title"), L.t("ui.ranked.time_up_text"))
	m.tree_exited.connect(func(): Data.go_home())

## Envoie la progression de la partie au classement des défis (compte connecté, donjon aléatoire, administration jamais ouverte).
## `announce` : affiche un message de confirmation (fin de partie).
func _submit_run(announce: bool = false) -> void:
	if RunLog.replaying:
		return                              # un rejeu n'envoie jamais rien au classement
	var info := Challenges.run_info(gs, Data.play_origin)
	if info.is_empty():
		return
	var r: Dictionary = await Challenges.submit_run(info)
	if announce and bool(r.get("ok", false)) and int(r.get("sent", 0)) > 0 and is_instance_valid(self) and is_inside_tree():
		show_message(L.fa(L.t("ui.challenges.score_sent"), int((info.metrics as Dictionary).get("levelsCleared", 0))), 3.0)

## Fin d'une partie classée (défaite, abandon, retour à l'accueil, nouvelle partie) : le journal part au serveur, une seule fois.
func _end_ranked_run() -> void:
	if RunLog.ranked() and str(gs.cfg.get("runId", "")) != "":
		RankedRun.submit(gs)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and gs != null and RunLog.ranked():
		RankedRun.checkpoint(gs, true)     # fermeture de la fenêtre en pleine partie classée : le journal sera envoyé au prochain lancement

func _exit_tree() -> void:
	if RunLog.gs == gs:
		RunLog.attach(null)
		Flows.reset()
		Actions.setup(null, null)
	Data.game_scale_mode = false
	Merchant3D.clear_pool()

func _ready() -> void:
	Atlas.skin = true
	Data.game_scale_mode = true
	var cfg: Dictionary = Data.active()
	print("Donjon : ", cfg.get("title", "?"))
	var resume := not Data.pending_save.is_empty()
	# Pendant la construction (répartie sur plusieurs images derrière l'écran de chargement), la scène reste figée.
	process_mode = Node.PROCESS_MODE_DISABLED
	var pause_badge := PauseBadge.new()      # pastille « pause » quand une fenêtre ou le volet d'inventaire fige la partie
	add_child(pause_badge)
	pause_badge.setup(self)
	await Loader.step(0.08, L.t("loading.etape_sauvegarde") if resume else L.t("loading.etape_equipe_nouvelle"))
	var pend_log := Data.pending_log
	var pend_transient := Data.pending_transient
	if resume:
		var sv: Dictionary = Saves.normalize(Data.pending_save)
		Saves.migrate_save(sv, cfg)
		gs = GameState.from_save(cfg, sv)
		level_index = clampi(gs.level_index, 0, (cfg.levels as Array).size() - 1)
		Data.pending_save = {}
		Data.pending_log = ""
		Data.pending_transient = {}
	else:
		gs = GameState.create(cfg)
		if (cfg.levels as Array).size() > 0:
			gs.level_state(cfg.levels[0])["stairsPromptShown"] = true
	for c in gs.party:
		print("%s -> PV %d, ATK %d-%d, vitesse %d" % [c.name, c.maxHp, c.atkMin, c.atkMax, c.effSpeed])

	await Loader.step(0.2, L.t("loading.etape_equipe"))
	_setup_environment()
	rig = PlayerRig.new()
	rig.blocked.connect(_on_blocked)
	rig.moved.connect(_on_moved)
	rig.turned.connect(_on_turned)
	rig.extra_block = func(x, y): return (ctrl != null and not ctrl.monster_at(x, y).is_empty()) or (inter != null and inter.blocks_cell(x, y))

	ctrl = CombatController.new()
	add_child(ctrl)
	ctrl.setup(gs, rig)
	Actions.setup(gs, ctrl)
	ctrl.popup.connect(_show_popup)
	ctrl.game_over.connect(_on_game_over)
	ctrl.combat_won.connect(_show_combat_summary)
	ctrl.fx.connect(_on_fx)
	ctrl.fx3d.connect(_on_fx3d)
	ctrl.fx_hit.connect(_on_fx_hit)
	ctrl.fx_attack.connect(_on_fx_attack)

	await Loader.step(0.32, L.t("loading.etape_interface"))
	var ui := CanvasLayer.new()
	add_child(ui)
	var bg := ColorRect.new()    # fond noir de l'interface Atlas Noir (plus de texture brune)
	bg.color = Color("07090a")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bg)
	layout = GameLayout.new()
	ui.add_child(layout)
	card_fx = CardFxOverlay.new()
	ui.add_child(card_fx)
	card_fx.status_source = _hero_status_entries
	await layout.setup(gs, ctrl, rig)
	dmg_popups = DamagePopups.new()
	dmg_popups.gs = gs
	dmg_popups.view = layout.sub_container
	dmg_popups.hud = layout.hud
	dmg_popups.member_head = _member_head_global
	ui.add_child(dmg_popups)
	instinct_ui = InstinctOverlay.new()
	instinct_ui.ctrl = ctrl
	instinct_ui.view = layout.sub_container
	ui.add_child(instinct_ui)
	var ult_ui := UltimateOverlay.new()      # bouton d'ultime (sceau doré, côté droit de la vue)
	ult_ui.ctrl = ctrl
	ult_ui.view = layout.sub_container
	ult_ui.instinct = instinct_ui
	ult_ui.right_limit = func() -> float:      # bord gauche de la colonne de droite (marge de `safe`) ; sans effet en portrait
		var st := layout.safe.get_parent() as Control
		return st.global_position.x + st.size.x + layout.safe.offset_right if st != null else 1.0e9
	ui.add_child(ult_ui)
	card_fx.ref_cam = rig.camera
	card_fx.ref_view = layout.sub_container
	# la vue 3D ne dessine rien tant que le chargement n'est pas fini : tout le temps d'image va à l'écran de chargement (épée fluide)
	layout.sub_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	await Loader.slice()
	layout.command.connect(_on_command)
	layout.monster_pressed.connect(func(d, s): MonsterInfoModal.open(_modals(), d, s))
	layout.menu_pressed.connect(_on_menu)
	layout.credits_pressed.connect(func(): CreditsRoll.open(_modals()))
	# le monde 3D vit dans la vue encadrée
	layout.world.add_child(rig)
	rig.camera.current = true
	await Loader.slice()
	layout.world.add_child(_we)
	await Loader.slice()
	Settings.changed.connect(_apply_quality)
	_apply_quality()
	await Loader.slice()
	var dock_layer := CanvasLayer.new()
	dock_layer.layer = 15
	add_child(dock_layer)
	dock = EquipDock.new()
	dock_layer.add_child(dock)
	dock.setup(gs, ctrl)
	await Loader.slice()
	dock.bag_changed.connect(layout.bag.refresh)
	_modal_layer = CanvasLayer.new()
	_modal_layer.layer = 20
	add_child(_modal_layer)
	inter = Interactions.new()
	add_child(inter)
	inter.setup(gs, ctrl, rig, layout, _modal_layer)
	await Loader.slice()
	wand = Wanderers.new()
	add_child(wand)
	wand.setup(gs, ctrl, rig)
	await Loader.slice()
	wand.paused_if = is_game_paused
	wand.settled_if = settled
	inter.wand = wand
	wand.inter = inter
	inter.message.connect(func(t): show_message(t))
	inter.bag_changed.connect(layout.bag.refresh)
	layout.item_pressed.connect(_on_bag_item)
	layout.item_quick.connect(_on_bag_quick)
	layout.inventory_pressed.connect(_toggle_inventory)
	ctrl.changed.connect(layout.bag.refresh)     # ▲ / ▼ : suivent le personnage actif et son équipement
	layout.potion_quick.connect(func(i): inter.use_potion_at(gs.active_char_id, i))
	layout.scrolls_quick.connect(func(): inter.open_scroll_picker(gs.active_char_id))
	layout.card_pressed.connect(_on_card_pressed)
	layout.chest_pressed.connect(_on_chest_pressed)
	layout.card_opened.connect(inter.open_sheet)
	layout.living_opened.connect(inter.open_living)
	_popup_layer = layout.popup_layer
	message_label = layout.message_label

	ctrl.changed.connect(_check_choices)
	ctrl.changed.connect(_update_music)
	ctrl.changed.connect(_sync_stage)
	layout.stage.gui_input.connect(_on_stage_input)
	if _has_merchant_level():
		await Merchant3D.prewarm(self)     # étal du marchand : chargé ici, pas à l'arrivée à son niveau
	await Loader.step(0.55, L.t("loading.etape_donjon"))
	await _prewarm_dungeon()
	await load_level(level_index, resume, {}, true)
	await Loader.step(0.92, L.t("loading.etape_reprise") if resume else "")
	if resume:
		if not pend_transient.is_empty():
			_restore_transient(pend_transient)
		if pend_log != "":
			gs.add_log(pend_log)
		if ctrl.in_combat():
			ctrl.refresh.call_deferred()    # reprise au milieu d'un combat (retour de l'administration)
	layout.sub_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	process_mode = Node.PROCESS_MODE_INHERIT
	Loader.finish()

## Champs non sauvegardés de la partie suspendue (jauges de combat, ordre des tours, membre visé) : rétablis à la reprise
## depuis l'administration, comme le STATE unique de l'original qui ne les perdait pas.
func _transient() -> Dictionary:
	var g: Dictionary = {}
	var seq := 0
	if ctrl != null and ctrl.combat != null:
		g = ctrl.combat.gauges.duplicate()
		seq = ctrl.combat.turn_seq
	var ac: Dictionary = ctrl.combat.acted.duplicate() if (ctrl != null and ctrl.combat != null) else {}
	return {"gauges": g, "acted": ac, "last_side": int(ctrl.combat._state.get("last_side", -1)) if (ctrl != null and ctrl.combat != null) else -1, "turn_seq": seq, "selected_member": gs.selected_member.duplicate(), "level_id": str(level.get("id", ""))}

func _restore_transient(tr: Dictionary) -> void:
	gs.selected_member = (tr.get("selected_member", {}) as Dictionary).duplicate()
	if ctrl.combat != null and str(tr.get("level_id", "")) == str(level.get("id", "")):
		ctrl.combat.turn_seq = int(tr.get("turn_seq", 0))
		var g: Dictionary = tr.get("gauges", {})
		for k in g:
			ctrl.combat.gauges[k] = float(g[k])
		for k in (tr.get("acted", {}) as Dictionary):
			ctrl.combat.acted[k] = true
		ctrl.combat._state["last_side"] = int(tr.get("last_side", -1))
		ctrl.combat.ensure_gauges()

## Case d'arrivée d'un escalier (resolveStairs de l'original) : coordonnées de l'action si elles existent, sinon départ du niveau ;
## jamais dans un mur ni sur un escalier (on se décale sur une case voisine) et on ne regarde jamais un mur / un escalier.
func _arrival(target: Dictionary, action: Dictionary) -> Dictionary:
	var g := DungeonGrid.new(target)
	var has := func(k: String) -> bool:
		return action.has(k) and action[k] != null and str(action[k]) != ""
	var x: int = int(action.targetX) if has.call("targetX") else int(target.get("startX", 1))
	var y: int = int(action.targetY) if has.call("targetY") else int(target.get("startY", 1))
	var d: int = int(action.targetDir) if has.call("targetDir") else int(target.get("startDir", 0))
	var ch := func(cx: int, cy: int) -> String:
		return g.cell(cx, cy) if (cx >= 0 and cy >= 0 and cx < g.width and cy < g.height) else "#"
	if ch.call(x, y) == "S" or ch.call(x, y) == "#":
		for o in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var c: String = ch.call(x + o.x, y + o.y)
			if c != "S" and c != "#":
				x += o.x
				y += o.y
				break
	var blocked := func(dd: int) -> bool:
		var v: Vector2i = DungeonGrid.DIRS[dd]
		var c: String = ch.call(x + v.x, y + v.y)
		return c == "#" or c == "S"
	if d < 0 or d > 3 or blocked.call(d):
		for dd in 4:
			if not blocked.call(dd):
				d = dd
				break
	return {"x": x, "y": y, "dir": d}

## Applique les réglages graphiques à la vue 3D : résolution, anticrénelage, filtrage des textures, distance d'affichage.
var _quality_dirty: bool = false

func _apply_quality() -> void:
	if layout == null or not is_instance_valid(layout.sub_viewport) or rig == null:
		return
	var vp := layout.sub_viewport
	vp.scaling_3d_scale = Settings.res_scale()
	rig.camera.far = 100.0 * Settings.view_distance()
	_apply_fx()
	if Settings.auto_change:
		_quality_dirty = true
		return
	_quality_dirty = false
	Crumbs.mark("qualité msaa=%d aniso=%d échelle=%.2f" % [Settings.msaa_mode(), Settings.aniso_mode(), Settings.res_scale()])
	vp.msaa_3d = Settings.msaa_mode() as Viewport.MSAA
	vp.anisotropic_filtering_level = Settings.aniso_mode() as Viewport.AnisotropicFiltering
	rig.camera.far = 100.0 * Settings.view_distance()

## Effets visuels Forward+ (étalonnage, halo, occlusion, reflets, ombre de la torche du groupe) pour le niveau affiché.
var _fx_theme := "stone"
var _fx_outdoor := false

func _apply_fx() -> void:
	if env == null or rig == null:
		return
	VisualFx.apply_environment(env, _fx_theme, _fx_outdoor)
	AtlasSpriteMaterial.apply_theme(_fx_theme)      # liseré et brume des monstres Atlas Noir propres au thème
	rig.torch.shadow_enabled = false

func _has_merchant_level() -> bool:
	for lv in gs.cfg.levels:
		if lv.get("travelingMerchant") is Dictionary and not bool(lv.get("outdoor", false)):
			return true
	return false

## `sliced` : chargement derrière l'écran de chargement, réparti sur plusieurs images (l'appelant `await`). Sans cela, tout est immédiat.
var _loading: bool = false

## Charge d'avance ce dont TOUS les niveaux du donjon ont besoin (matériaux, poses et médaillons de chaque monstre et boss) : l'arrivée dans un niveau
## n'a plus rien à fabriquer. Les accessoires 3D, portes, sols et textures de thème sont déjà prêts depuis le chargement du jeu (LevelAssets).
func _prewarm_dungeon() -> void:
	var t0 := Time.get_ticks_msec()
	var seen := {}
	for lv in gs.cfg.levels:
		for m in lv.get("monsters", []):
			var key := "%s|%s" % [str(m.get("icon", "")), bool(m.get("isBoss", false))]
			if seen.has(key):
				continue
			seen[key] = true
			EntityLayer.warm_icon(str(m.get("icon", "")), bool(m.get("isBoss", false)))
			await Loader.slice()
	Crumbs.mark("chargement : monstres de tous les niveaux (%d) %d ms" % [seen.size(), Time.get_ticks_msec() - t0])

func load_level(index: int, at_saved: bool = false, arrival: Dictionary = {}, sliced: bool = false) -> void:
	_loading = true
	Crumbs.mark("niveau %d (%s)" % [index, str(gs.cfg.levels[index].get("theme", ""))])
	if _quality_dirty:
		_apply_quality()
	Settings.settle(5.0)      # la reconstruction du niveau ne doit pas passer pour de la lenteur
	level = gs.cfg.levels[index]
	if Settings.gothic_test and not bool(level.get("outdoor", false)):      # essai du thème gothic : copie du niveau, la partie (cfg, sauvegarde, rejeu) n'est pas modifiée
		level = level.duplicate()
		level["theme"] = "gothic"
	if level_node:
		level_node.entities.release_stall()
		level_node.queue_free()
	level_index = index
	grid = DungeonGrid.new(level)
	# portes déjà ouvertes lors d'un précédent passage
	var ls := gs.level_state(level)
	level_node = await LevelBuilder.build(level, grid, sliced)
	layout.world.add_child(level_node)
	if at_saved:
		rig.place(grid, gs.px, gs.py, gs.pdir)
	elif not arrival.is_empty():
		rig.place(grid, int(arrival.x), int(arrival.y), int(arrival.dir))
	else:
		rig.place(grid, int(level.get("startX", 1)), int(level.get("startY", 1)), int(level.get("startDir", 0)))
	ctrl.bind_level(level, grid, level_node)
	inter.bind_level(level, grid, level_node)
	wand.bind_level(level, grid, level_node)
	for id in ls.get("opened_doors", {}):
		level_node.open_door(str(id), true)
	for it in level.get("items", []):
		var ist := gs.item_state(str(level.id), str(it.id))
		if str(it.get("type", "")) == "switch" and ist.get("triggered", false):
			level_node.entities.pull_switch(str(it.id), false)     # levier déjà actionné : manche en bas dès le chargement
		if ist.get("disarmed", false) and not ist.get("taken", false):
			level_node.entities.disarm_item(str(it.id), false)     # pointes rentrées dès le chargement
		elif ist.get("taken", false):
			level_node.entities.remove_item(str(it.id))
		elif bool(it.get("startHidden", false)) and not ist.get("hidden", true):
			level_node.entities.set_item_visible(str(it.id), true)
	inter.mech.restore_visuals()
	var lvl_id := str(level.id)
	level_node.entities.combat_info = func() -> Dictionary:
		if ctrl == null or ctrl.combat == null or gs.game_over or not ctrl.model_in_combat():
			return {}
		var eng: Dictionary = ctrl.combat.engaged()
		if eng.is_empty():
			return {}
		var mid := str(eng.monster.id)
		var g := 0.0
		for k in ctrl.combat.gauges.keys():
			if str(k) == "mon_" + mid or str(k).begins_with("mon_%s#" % mid):
				g = maxf(g, float(ctrl.combat.gauges[k]))
		return {"id": mid, "gauge": g / 100.0}
	level_node.entities.fountain_ready = func(fid: String) -> bool:
		var fst := gs.item_state(lvl_id, fid)
		if not fst.has("usedAt"):
			return true
		var cd := maxf(5.0, float(gs.cfg.get("fountainCooldownMinutes", 10))) * 60000.0
		return float(GameClock.ms) >= float(fst.usedAt) + cd
	level_node.entities.refresh_fountains(true)
	for it in level.get("items", []):          # coffres déjà ouverts : on les montre ouverts d'emblée
		if str(it.get("type", "")) == "chest":
			var cst: Dictionary = ((gs.level_states.get(lvl_id, {}) as Dictionary).get("items_state", {}) as Dictionary).get(str(it.id), {})
			if bool(cst.get("opened", false)):
				level_node.entities.open_chest(str(it.id), false)
				if bool(cst.get("emptied", false)):
					level_node.entities.empty_chest(str(it.id))
	for m in level.get("monsters", []):
		var mst: Dictionary = ls.monsters.get(str(m.id), {})
		if bool(m.get("startHidden", false)) and not mst.is_empty() and not mst.get("hidden", true):
			level_node.entities.set_monster_visible(str(m.id), true)
	_apply_outdoor(bool(level.get("outdoor", false)))
	_fx_theme = str(level.get("theme", "stone"))
	_fx_outdoor = bool(level.get("outdoor", false))
	_apply_fx()
	if not bool(level.get("outdoor", false)):
		env.ambient_light_energy = float(level.get("lightAmbient", 1.1)) * VisualFx.light_k(_fx_theme, "ambient_k")      # facteurs de thème : 1 sauf thèmes à ambiance propre (gothic)
		rig.torch.light_energy = 2.0 * float(level.get("lightTorch", 1.4)) / 1.4 * VisualFx.light_k(_fx_theme, "player_energy_k")
		rig.torch.omni_range = LevelBuilder.CELL * 6.0 * VisualFx.light_k(_fx_theme, "player_range_k")
		rig.torch.light_color = VisualFx.light_color(_fx_theme, "player_color", Color("ffb060"))      # la torche du groupe est réinitialisée à chaque niveau (rig réutilisé)
		rig.torch.omni_attenuation = VisualFx.light_k(_fx_theme, "player_atten", 1.0)
		rig.torch.light_volumetric_fog_energy = VisualFx.light_k(_fx_theme, "vol_k")
		level_node.torches.light_scale = float(level.get("lightTorch", 1.4)) / 1.4
	if FogMist.level_has_mist(gs.run_seed, str(level.id), bool(level.get("outdoor", false)), str(level.get("mist", "auto"))):
		var mist := FogMist.new()
		level_node.add_child(mist)
		mist.theme = _fx_theme
		mist.setup(grid, env, str(level.id), gs.run_seed)
		mist.combat_probe = func() -> bool:      # brume presque dissipée pendant un combat et devant le marchand (purement visuel)
			if level_node != null and level_node.stage != null and level_node.stage.active:
				return true
			var mm: Dictionary = wand.merchant() if wand != null else {}
			return not mm.is_empty() and absi(int(mm.x) - rig.gx) + absi(int(mm.y) - rig.gy) <= 2
	layout.set_level_name(str(gs.cfg.levels[index].name), index)
	layout.minimap.bind(grid, rig, gs)
	layout.minimap.merchant_cell = func():
		var mm := wand.merchant()
		return Vector2i(int(mm.x), int(mm.y)) if (not mm.is_empty() and mm.discovered) else Vector2i(-1, -1)
	if not wand.merchant_moved.is_connected(layout.minimap.queue_redraw):
		wand.merchant_moved.connect(layout.minimap.queue_redraw)
		wand.monsters_moved.connect(layout.minimap.queue_redraw)
		ctrl.changed.connect(layout.minimap.queue_redraw)
	show_message(str(level.name))
	_update_music()
	_sync_stage()
	_loading = false

## Salle de combat scellée : active pendant un combat (monstre ou groupe entier visible), sinon le couloir normal.
func _sync_stage() -> void:
	if level_node == null or level_node.stage == null or ctrl == null or ctrl.combat == null:
		return
	var stage := level_node.stage
	stage.camera = rig.camera
	if not ctrl.in_combat():
		stage.exit()
		return
	if not ctrl.model_in_combat():
		return       # dernier coup en cours d'affichage : la scène reste telle quelle jusqu'à la fin de l'effet
	var eng := ctrl.combat.engaged()
	var def: Dictionary = eng.monster
	var mst: Dictionary = ctrl.combat.lstate().monsters[str(def.id)]
	var sel := -1
	if bool(def.get("isGroup", false)) and mst.has("members"):
		sel = gs.selected_member_idx(str(def.id), mst)
	stage.enter(str(level.get("theme", "stone")), Vector2i(rig.gx, rig.gy), int(eng.dir), def, mst, sel)

## Clic sur un monstre du groupe pendant le combat : il devient la cible.
func _on_stage_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	if level_node == null or level_node.stage == null or not level_node.stage.active:
		return
	var idx := level_node.stage.pick(ev.position)
	if idx < 0:
		return
	var eng_now := ctrl.combat.engaged()
	if eng_now.is_empty():
		return
	var def: Dictionary = eng_now.monster
	RunLog.rec("tgt", idx)
	gs.selected_member[str(def.id)] = idx
	ctrl.changed.emit()

## Ciel, brouillard clair et pas de torche dans le village ; ténèbres dans les donjons.
func _apply_outdoor(outdoor: bool) -> void:
	env.background_color = Color("030201")
	env.fog_light_color = Color("030201")
	env.fog_density = 0.035
	env.ambient_light_color = Color("40342a")
	env.ambient_light_energy = 1.1
	Outdoor.apply_environment(env, outdoor)      # village : ciel procédural, ambiance du ciel, brume d'horizon (écrase les réglages ci-dessus)
	rig.torch.visible = not outdoor
	rig.camera.position.y = -0.55 if outdoor else 0.0      # village : yeux à ~1,45 u (au lieu de 2) pour que le joueur ne dépasse pas les maisons
	rig.camera.far = 300.0 if outdoor else 100.0      # le village est long : on voit jusqu'à la porte du fond
	if outdoor and level_node != null:
		_add_village_weather()

## Heure et météo du village (cycle jour/nuit, pluie) : purement visuel.
func _add_village_weather() -> void:
	var sun := level_node.get_node_or_null("Sun") as DirectionalLight3D
	if sun == null:
		return
	var vw := VillageWeather.new()
	level_node.add_child(vw)
	vw.setup(env, sun, rig.camera, rig.torch)

func _setup_environment() -> void:
	env = WarmUp.make_environment()
	_we = WorldEnvironment.new()
	_we.environment = env

## Carte plein écran (M) ; un second appui la referme.
func _toggle_map() -> void:
	for n in get_tree().get_nodes_in_group("modal"):
		if not n.is_queued_for_deletion():
			if n.has_meta("full_map"):
				n.close()
			return
	var mc := layout.minimap.merchant_cell
	var m := FullMapModal.open(_modals(), grid, rig, gs, mc)
	m.set_meta("full_map", true)
	Sound.map_open()

func _unhandled_input(event: InputEvent) -> void:
	if RunLog.replaying:
		return                              # rejeu : aucune commande du clavier ne doit modifier la partie
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# clic sur le coffre / levier / objet au sol désigné : même effet que la touche d'action
		if gs != null and not gs.game_over and get_tree().get_nodes_in_group("modal").is_empty() and not ctrl.in_combat() and inter != null:
			if inter.click_interact((event as InputEventMouseButton).position):
				RunLog.rec("i")
				get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed):
		return
	# Touches modifiables dans Paramètres › Commandes (voir Keybinds) ; Échap reste géré par chaque fenêtre.
	var act := Keybinds.action_for(event)
	if act == "":
		return
	var is_move := act in ["forward", "back", "strafe_left", "strafe_right", "turn_left", "turn_right"]
	if event.echo and not is_move:
		return
	if act == "map":
		_toggle_map()
		get_viewport().set_input_as_handled()
		return
	if act == "inventory":
		_toggle_inventory()
		get_viewport().set_input_as_handled()
		return
	if act.begins_with("slot_"):
		# en combat : 1 = attaque, 2… = sorts ; en exploration : 2… lancent les sorts du personnage sélectionné (soins, protections…), comme un clic sur la barre
		if get_tree().get_nodes_in_group("modal").is_empty() and not gs.game_over:
			var slot := int(act.substr(5)) - 1
			if layout != null and layout.spell_bar != null:
				layout.spell_bar.flash(slot)      # le disque s'allume à l'appui de sa touche
			if not _try_slot(slot):
				# le jeu n'était pas prêt (effet du coup précédent encore en cours, tour qui vient de passer au héros) : l'appui n'est pas perdu,
				# il est gardé un instant et exécuté dès que le héros peut agir (avant : il fallait appuyer une seconde fois)
				_pending_slot = slot
				_pending_slot_until = Time.get_ticks_msec() + PENDING_SLOT_MS
		get_viewport().set_input_as_handled()
		return
	if not get_tree().get_nodes_in_group("modal").is_empty():
		return
	var cmd := ""
	match act:
		"forward": cmd = "forward"
		"back": cmd = "back"
		"strafe_left": cmd = "left"
		"strafe_right": cmd = "right"
		"turn_left": cmd = "turn_left"
		"turn_right": cmd = "turn_right"
		"attack": cmd = "attack"
		"interact": cmd = "interact"
		"flee": cmd = "flee"
	if cmd != "":
		_on_command(cmd)
		get_viewport().set_input_as_handled()

var _pending_slot := -1
var _pending_slot_until := 0
const PENDING_SLOT_MS := 1500

## Exécute la touche de barre d'action `slot` (0 = attaque, 1… = sorts du héros actif). Renvoie faux si le jeu n'est pas encore prêt
## (la touche doit alors être gardée en attente), vrai si elle a été exécutée ou n'a rien à faire.
func _try_slot(slot: int) -> bool:
	if gs.game_over:
		return true
	if RunLog.ranked() and not settled():
		return false                        # partie classée : une commande n'est acceptée qu'au repos du jeu
	if ctrl.in_combat():
		if not ctrl.hero_ready():
			return false                    # effet du coup précédent en cours, ou tour d'un autre : on attend son tour
		if slot == 0:
			ctrl.attack()
			return true
	elif slot == 0:
		return true                         # hors combat, 1 n'attaque rien
	elif ctrl.is_busy():
		return false
	var c := gs.char_by_id(gs.active_char_id)
	var known: Array = c.get("spellsKnown", []) if not c.is_empty() else []
	if slot == 7:       # touche 8 : technique ultime (7e sort) de la classe évoluée, si la jauge est pleine
		var ult := Characters.ultimate_id(gs.cfg, c)
		if ult != "":
			ctrl.cast(ult)
	elif slot - 1 < known.size():
		ctrl.cast(str(known[slot - 1]))
	return true

## Touche « inventaire » et bouton « Inventaire » de la besace : volet d'inventaire du personnage actif (en combat : sa fiche).
func _toggle_inventory() -> void:
	if not get_tree().get_nodes_in_group("modal").is_empty() or gs.game_over:
		return
	var who := gs.active_char_id
	if ctrl.in_combat():
		inter.open_sheet(who)
	else:
		dock.toggle_for(who)

## Équivalent de isGamePaused() de l'original : volet d'inventaire déployé ou fenêtre bloquante ouverte
## (piège, fontaine, marchand, sauvegarde, évolution, fiche…). Plus rien n'avance pendant ce temps.
## Jeu au repos (voir CombatController.is_settled) : plus de chargement de niveau, de pas de monstre ni d'animation en cours.
func settled() -> bool:
	return not _loading and ctrl != null and ctrl.is_settled() and (wand == null or not wand.engage_pending)

func is_game_paused() -> bool:
	return (dock != null and dock.is_open) or not get_tree().get_nodes_in_group("modal").is_empty()

var _pending_cmd := ""
var _pending_until := 0
const PENDING_MS := 3000

func _on_command(cmd: String) -> void:
	if gs.game_over:
		return
	if RunLog.ranked() and not settled():
		# partie classée : une commande n'est acceptée qu'au repos (voir RunLog). Un déplacement ou un quart de tour demandé pendant
		# un effet en cours (fontaine, coup…) est gardé en attente trois secondes puis exécuté dès que le jeu est au repos, au lieu d'être perdu
		if cmd in ["forward", "right", "back", "left", "turn_left", "turn_right"]:
			_pending_cmd = cmd
			_pending_until = Time.get_ticks_msec() + PENDING_MS
		return
	if is_game_paused() and cmd in ["forward", "right", "back", "left", "turn_left", "turn_right"]:
		return
	match cmd:
		"forward", "right", "back", "left", "turn_left", "turn_right":
			if ctrl.in_combat():
				show_message(L.t("main.en_combat_attaquez_ou_fuyez"))
				return
			match cmd:
				"forward": rig.step(0)
				"right": rig.step(1)
				"back": rig.step(2)
				"left": rig.step(3)
				"turn_left": rig.turn(false)
				"turn_right": rig.turn(true)
		"attack":
			if ctrl.in_combat():
				ctrl.attack()
			else:
				_interact()
		"interact": _interact()
		"flee":
			if ctrl.in_combat():
				if get_tree().get_nodes_in_group("modal").is_empty():
					Dialogs.confirm(_modals(), L.t("main.fuir_le_combat"), L.t("main.fuir_permet_echapper_immediatement"),
							ctrl.do_flee, L.t("main.flee_btn"), L.t("common.annuler"))
			else:
				show_message(L.t("main.personne_ne_vous_menace"))

## Case juste devant le joueur.
func _front() -> Vector2i:
	var v: Vector2i = DungeonGrid.DIRS[rig.dir]
	return Vector2i(rig.gx + v.x, rig.gy + v.y)

func _interact() -> void:
	RunLog.rec("i")
	if inter.interact_here():
		return
	var f := _front()
	var ch := grid.cell(f.x, f.y)
	if ch == "D":
		if grid.is_open(str(grid.door_at(f.x, f.y).get("id", ""))):
			show_message(L.t("main.la_porte_est_deja_ouverte"))
		else:
			inter.try_door(f.x, f.y)
	elif ch == "S":
		_use_stairs(f)
	elif not (ch == "#" and inter.bump_merchant(f.x, f.y)):
		show_message(L.t("main.rien_a_faire_ici"))

## Clic sur une carte : cible d'un sort, fiche (en combat) ou volet d'équipement (hors combat).
func _on_card_pressed(id: String) -> void:
	ctrl.card_pressed(id)   # choisit le héros actif (ou la cible d'un sort) ; l'inventaire ne s'ouvre que par le coffre

## Icône coffre d'un portrait : inventaire du héros (hors combat) ; en combat, sa fiche de groupe.
func _on_chest_pressed(id: String) -> void:
	if ctrl.pending_spell != "":
		ctrl.card_pressed(id)
	elif ctrl.in_combat():
		inter.open_sheet(id)
	else:
		dock.toggle_for(id)

## Clic sur un objet de la besace : le volet d'équipement l'affiche ; en combat, menu rapide.
func _on_bag_item(idx: int) -> void:
	if idx < 0 or idx >= gs.inventory.size():
		return
	if ctrl.in_combat():
		inter.open_item_menu(idx)
		return
	var who := gs.active_char_id
	var c := gs.char_by_id(who)
	if c.is_empty() or int(c.hp) <= 0:
		var alive := gs.alive_party()
		if alive.is_empty():
			return
		who = str(alive[0].id)
	dock.open_for(who, gs.inventory[idx])

## Clic droit sur une case de la besace : boire la potion / équiper l'objet pour le personnage actif.
func _on_bag_quick(idx: int) -> void:
	if idx < 0 or idx >= gs.inventory.size():
		return
	if ctrl.in_combat():
		inter.open_item_menu(idx)
		return
	var c := gs.char_by_id(gs.active_char_id)
	if c.is_empty() or int(c.hp) <= 0:
		_on_bag_item(idx)
		return
	var it: Dictionary = gs.inventory[idx]
	if str(it.get("type", "")) == "potion":
		inter.use_potion_at(gs.active_char_id, idx)
	elif Inventory.can_equip(it):
		if Actions.equip(gs.active_char_id, idx):
			layout.bag.refresh()
	else:
		_on_bag_item(idx)

func _on_turned() -> void:
	# Un simple quart de tour ne déclenche ni objet, ni tour de jeu (comme l'original).
	layout.minimap.reveal()
	ctrl.refresh()

func _on_moved() -> void:
	inter.step_stamina()
	layout.minimap.mark_visited()
	layout.minimap.reveal()
	ctrl.step_tick()
	inter.step_items()
	_refresh_when_free()
	ctrl.combat.end_turn_gain()

var _waiting_refresh: bool = false

## Un combat qui devait s'engager sur cette case attend la fin de la fenêtre ouverte (piège, fontaine, marchand…).
func _refresh_when_free() -> void:
	if get_tree().get_nodes_in_group("modal").is_empty():
		ctrl.refresh()
		return
	if _waiting_refresh:
		return
	_waiting_refresh = true
	while is_inside_tree() and not get_tree().get_nodes_in_group("modal").is_empty():
		await get_tree().process_frame
	_waiting_refresh = false
	if is_inside_tree():
		ctrl.refresh()

func _on_blocked(x: int, y: int) -> void:
	var mon := ctrl.monster_at(x, y)
	if not mon.is_empty():
		gs.add_log(L.fa(L.t("main.vous_barre_la_route"), str(mon.get("name", L.t("main.un_monstre")))))
		Sound.sfx("blocked")
		ctrl.refresh()   # engage le combat
		ctrl.combat.end_turn_gain()
		return
	if inter.bump_village(x, y):
		Sound.sfx("blocked")
		return
	if grid.cell(x, y) == "#":
		if inter.bump_fountain(x, y) or inter.bump_merchant(x, y):
			return
		Sound.sfx("blocked")
		inter.bump_wall(x, y)
	match grid.cell(x, y):
		"D": inter.try_door(x, y)
		"S": _use_stairs(Vector2i(x, y))

func _use_stairs(p: Vector2i) -> void:
	var st := grid.stairs_at(p.x, p.y)
	if st.is_empty():
		return
	if not inter.stairs_open(st):
		return
	var action: Dictionary = st.get("action", {})
	var going_up := true
	if str(action.get("type", "")) == "level":
		for i in (gs.cfg.levels as Array).size():
			if gs.cfg.levels[i].id == action.get("targetId"):
				going_up = i <= gs.level_index
	Sound.sfx("stairs", going_up)
	StairsDust.pulse(layout.world, rig.camera, going_up)
	match str(action.get("type", "victory")) if not action.is_empty() else "victory":
		"level":
			var levels: Array = gs.cfg.levels
			for i in levels.size():
				if levels[i].id == action.get("targetId"):
					_transition_regen(levels[i])
					load_level(i, false, _arrival(levels[i], action))
					gs.add_log(L.fa(L.t("main.le_groupe_se_deplace_vers"), levels[i].get("name", "")))
					_prompt_save_on_level(levels[i])
					return
			gs.add_log(L.t("main.l_escalier_semble_mener_nulle"))
			_victory_by_stairs()
		"victory":
			gs.add_log(L.t("main.le_groupe_decouvre_l_escalier"))
			_victory_by_stairs()
		"villageExit":
			Dialogs.confirm_flow(_modals(), "sortie_village", L.t("main.sortie_du_village"), L.t("main.voulez_vous_rester_au_village"),
				_continue_next, L.t("main.aller_vers_un_donjon_plus"), L.t("main.rester_au_village"))
		"villageReturn":
			if gs.village_prev.is_empty():
				gs.add_log(L.t("main.il_n_y_a_nulle"))
				show_message(L.t("main.nulle_part_ou_revenir"))
			else:
				Dialogs.confirm_flow(_modals(), "retour_donjon", L.t("main.retour_au_donjon"), L.t("main.voulez_vous_revenir_au_donjon"),
					_return_to_dungeon, L.t("main.revenir_au_donjon_precedent"), L.t("main.rester_au_village"))
		_:
			show_message(L.t("main.escalier"))

func _victory_by_stairs() -> void:
	var before := gs.inventory.size()
	gs.inventory = gs.inventory.filter(func(it): return str(it.get("type", "")) != "key")
	if gs.inventory.size() < before:
		gs.add_log(L.fa(L.t("main.cle_devenue_inutile_ont_ete"), (before - gs.inventory.size())))
	gs.won = true
	gs.stats["dungeonsCompleted"] = int(gs.stats.get("dungeonsCompleted", 0)) + 1
	Challenges.track_level_cleared(gs)
	_submit_run(true)
	if Data.play_origin == "custom":
		MyDungeons.report_gallery_clear()       # donjon téléchargé de la galerie : compté une fois pour les badges « Testeur »
	_show_victory()

## Premier passage dans un niveau : le groupe reprend son souffle (PV et endurance en pourcentage du maximum).
func _transition_regen(target: Dictionary) -> void:
	var tls := gs.level_state(target)
	if tls.get("transitionRegenDone", false):
		return
	tls["transitionRegenDone"] = true
	Challenges.track_level_cleared(gs)
	_submit_run()
	var sta: Dictionary = gs.cfg.get("staminaSettings", {})
	var hp_pct := int(sta.get("levelTransitionHpPct", 25))
	var st_pct := int(sta.get("levelTransitionStaPct", 35))
	if hp_pct <= 0 and st_pct <= 0:
		return
	for c in gs.alive_party():
		if hp_pct > 0:
			c["hp"] = mini(int(c.maxHp), int(c.hp) + int(round(int(c.maxHp) * hp_pct / 100.0)))
		if st_pct > 0:
			c["stamina"] = mini(int(c.get("maxStamina", 100)), int(c.get("stamina", 0)) + int(round(int(c.get("maxStamina", 100)) * st_pct / 100.0)))
	gs.add_log(L.t("main.le_groupe_reprend_son_souffle"))

## Première arrivée dans un niveau : proposition de sauvegarde.
func _prompt_save_on_level(target: Dictionary) -> void:
	var tls := gs.level_state(target)
	if tls.get("stairsPromptShown", false) or (RunLog.ranked() and str(gs.cfg.get("runId", "")) != ""):
		return
	tls["stairsPromptShown"] = true
	Dialogs.confirm(_modals(), L.t("main.nouveau_niveau_du_donjon"), L.t("main.c_est_le_bon_moment"),
		func(): SlotsModal.open(_modals(), snapshot, Data.launch_save, Callable(), _slot_opts()), L.t("main.save_now"), L.t("main.continue_without_saving"))

func _on_menu(name: String) -> void:
	match name:
		"Accueil": _leave_game()
		"Guide": Dialogs.guide(_modals())
		"Vivantes": inter.open_sheet(gs.active_char_id, "living")
		"Quitter": Dialogs.confirm(_modals(), "", L.t("ui.app_header.quitter_confirm"), func(): get_tree().quit(), L.t("ui.app_header.quitter"))
		"Son": SoundModal.open(_modals())
		"Paramètres": SettingsModal.open(_modals())
		"Compte": AccountModal.open(_modals())
		"Tchat": ChatDock.open_panel()
		"Lang":
			Sound.stop_ambient()
			Data.reload_game(snapshot())
		"Carte": _toggle_map()
		"Journal": _open_full_log()
		"Stats": StatsModal.open(_modals(), gs)
		"Admin":
			if RunLog.ranked():
				show_message(L.t("main.ranked_no_admin"))
				return
			Challenges.mark_admin_used(gs)
			Data.resume_game = snapshot()
			Sound.stop_ambient()
			Data.open_admin()
		"Slots":
			if RunLog.ranked() and str(gs.cfg.get("runId", "")) != "":
				show_message(L.t("ui.ranked.no_save"))
				return
			if not ctrl.in_combat():
				SlotsModal.open(_modals(), snapshot, Data.launch_save, Callable(), _slot_opts())
		"Nouveau":
			Dialogs.confirm(_modals(), "", L.t("main.commencer_une_nouvelle_partie"), _restart)
		"Exporter":
			if RunLog.ranked():
				show_message(L.t("main.ranked_no_export"))
				return
			var snap := snapshot()
			Files.save_text(_modals(), Data.export_name(str(gs.cfg.get("title", "")), "_sauvegarde"), Saves.export_text(snap.config, snap.save, snap.origin))
		"Importer":
			if RunLog.ranked():
				show_message(L.t("main.ranked_no_export"))
				return
			Files.pick_text(_modals(), _import_text)
		"Sauvegarder":
			if RunLog.ranked() and str(gs.cfg.get("runId", "")) != "":
				show_message(L.t("ui.ranked.no_save"))
				return
			SlotsModal.open(_modals(), snapshot, Data.launch_save, Callable(), _slot_opts())
		"Charger": SlotsModal.open(_modals(), Callable(), Data.launch_save)
		_: show_message(L.fa(L.t("main.a_venir"), name))

## Options de la fenêtre des emplacements : journal, état du menu 💾, provenance de la partie en cours.
func _slot_opts() -> Dictionary:
	return {"log": func(t: String): gs.add_log(t), "status": layout.save_menu.set_status,
		"current_origin": "" if (gs.game_over or gs.won) else Data.play_origin}

## « ⬆ Importer » du menu 💾 : fichier de sauvegarde ou de configuration (`importSaveFile`).
func _import_text(text: String) -> void:
	if not Saves.is_valid_json(text):
		Form.alert(_modals(), L.t("common.ce_fichier_n_est_pas"))
		return
	if not Data.launch_import(Saves.parse_import(text)):
		Form.alert(_modals(), L.t("common.ce_fichier_ne_contient_pas"))

## « 📖 Grimoire complet de l'aventure » (`openFullLogModal`) : tout le journal, séparateurs d'expédition compris.
func _open_full_log() -> void:
	var lm := Modal.open_framed(_modals(), L.t("main.grimoire_complet_de_l_aventure"), 640.0)
	if gs.full_log.is_empty():
		lm.add_text(L.t("main.rien_a_afficher_pour_le"), UiTheme.DIM, 14, true)
	var first := true
	for e in gs.full_log:
		if str(e.get("type", "entry")) == "divider":
			var d := Label.new()
			d.text = "⚔️ " + L.u(str(e.get("text", "")))
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			d.add_theme_font_override("font", UiTheme.font(UiTheme.F_TITLE))
			d.add_theme_font_size_override("font_size", int(UiMetrics.rem(0.82)))
			d.add_theme_color_override("font_color", Color("ffd88a"))
			var box := VBoxContainer.new()
			box.add_theme_constant_override("separation", int(UiMetrics.css(6.0)))
			if not first:
				var sp := Control.new()
				sp.custom_minimum_size = Vector2(0, UiMetrics.css(18.0))
				box.add_child(sp)
			box.add_child(d)
			var ln := ColorRect.new()
			ln.color = Color(0.66, 0.47, 0.23, 0.35)
			ln.custom_minimum_size = Vector2(0, 1)
			box.add_child(ln)
			lm.content.add_child(box)
		else:
			var l := Label.new()
			l.text = _strip_tags(str(e.get("text", "")))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.custom_minimum_size = Vector2(120, 0)
			l.add_theme_font_size_override("font_size", int(UiMetrics.rem(0.8)))
			var hit := bool(e.get("playerHit", false))
			l.add_theme_color_override("font_color", Color("ffb4b4") if hit else UiTheme.PARCH)
			if hit:
				l.add_theme_font_override("font", UiTheme.font(UiTheme.F_BODY_BOLD))
			lm.content.add_child(l)
		first = false
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(lm):
		var sc: ScrollContainer = lm._scroll
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)

## Bouton de fenêtre au style de `.modal-actions > button`.
func _modal_button(text: String, cb: Callable, primary: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, UiMetrics.css(40.0))
	var st := IronBox.modal_styles(primary)
	for k in st:
		b.add_theme_stylebox_override(k, st[k])
	b.add_theme_font_size_override("font_size", int(UiMetrics.rem(0.9)))
	b.add_theme_color_override("font_color", Color("ffd88a") if primary else Color("e2d2b0"))
	b.pressed.connect(cb)
	return b

## « Quitter la partie en cours » (leaveGameOverlay de l'original).
func _leave_game() -> void:
	_submit_run()
	if gs.game_over or gs.won:
		_end_ranked_run()
		Data.go_home()
		return
	if RunLog.ranked() and str(gs.cfg.get("runId", "")) != "":
		_leave_ranked()
		return
	var header: Array = [[L.t("common.voulez_vous_sauvegarder_votre"), UiTheme.PARCH, 14]]
	var sent: Dictionary = Challenges.run_info(gs, Data.play_origin) if Cloud.is_signed_in() else {}
	if not sent.is_empty():
		header.append([L.fa(L.t("ui.leave.free_sent"), int((sent.metrics as Dictionary).get("levelsCleared", 0))), Color("9cc79a"), 13])
	var origin: String = Data.play_origin
	if origin == "custom":
		header.append([L.t("main.cette_creation_repartira_une"), UiTheme.PARCH, 13])
	var opts: Array = [
		{"icon": "💾", "title": L.t("ui.leave.opt_save_t"), "desc": L.t("ui.leave.opt_save_d"), "btn": L.t("ui.leave.opt_save_b"), "primary": true, "cb": func():
			SlotsModal.open(_modals(), snapshot, Data.launch_save, func(_i): Data.go_home(), _slot_opts())},
	]
	if origin != "original":
		opts.append({"icon": "📤", "title": L.t("ui.leave.opt_export_t"), "desc": L.t("ui.leave.opt_export_d"), "btn": L.t("ui.leave.opt_export_b"), "cb": func():
			var snap := snapshot()
			Files.save_text(_modals(), Data.export_name(str(gs.cfg.get("title", "")), "_sauvegarde"), Saves.export_text(snap.config, snap.save, snap.origin), func(_t): Data.go_home())})
	if origin == "custom":
		opts.append({"icon": "📋", "title": L.t("ui.leave.opt_code_t"), "desc": L.t("ui.leave.opt_code_d"), "extra": func(card: VBoxContainer):
			var out: TextEdit = null
			var status: Label = null
			card.add_child(_modal_button(L.t("common.generer_un_code_a_partager"), func():
				Form.generate_code(gs.cfg, out, status)))
			out = Form.code_area(card, "", true, 70.0, 6.0)
			out.visible = false
			status = Form.status_label(card)})
	opts.append({"icon": "🚪", "title": L.t("ui.leave.opt_quit_t"), "desc": L.t("ui.leave.opt_quit_d"), "btn": L.t("ui.leave.opt_quit_b"), "danger": true, "cb": func():
		_end_ranked_run()
		Data.go_home()})
	LeaveModal.open(_modals(), L.t("common.quitter_la_partie_en_cours"), header, opts, L.t("common.annuler_rester_dans_la_partie"))

## « Quitter » pendant une partie classée : dit clairement ce que chaque choix entraîne (pause reprenable une fois, ou fin de partie envoyée en l'état).
func _leave_ranked() -> void:
	var cleared := int(gs.stats.get("levelsCleared", 0))
	var header: Array = [[L.fa(L.t("ui.leave.ranked_levels"), cleared), UiTheme.GOLD, 18], [L.t("ui.leave.ranked_intro"), UiTheme.PARCH, 14]]
	if str(gs.cfg.get("rankedKind", "")) == "hardcore_month":
		header.append([L.t("ui.leave.hc_note"), Color("e0b87a"), 13])
	elif str(gs.cfg.get("rankedKind", "")) == "weekly":
		header.append([L.t("ui.leave.weekly_note"), Color("9cc79a"), 13])
	elif str(gs.cfg.get("rankedKind", "")) == "daily":
		header.append([L.t("ui.leave.daily_note"), Color("9cc79a"), 13])
	var opts: Array = [
		{"icon": "📤" if cleared > 0 else "🏳", "title": L.t("ui.leave.opt_finish_t") if cleared > 0 else L.t("ui.leave.opt_abandon_t"),
			"desc": L.t("ui.leave.opt_finish_d") if cleared > 0 else L.t("ui.leave.opt_abandon_d"),
			"btn": L.fa(L.t("ui.leave.btn_finish"), cleared) if cleared > 0 else L.t("ui.leave.btn_abandon"), "danger": cleared == 0, "cb": func():
			_end_ranked_run()
			Data.go_home()},
	]
	LeaveModal.open(_modals(), L.t("ui.leave.ranked_title"), header, opts, L.t("common.annuler_rester_dans_la_partie"))

## Instantané de la partie pour une sauvegarde.
func snapshot() -> Dictionary:
	gs.level_index = level_index
	gs.px = rig.gx
	gs.py = rig.gy
	gs.pdir = rig.dir
	return {"config": gs.cfg, "save": gs.to_save(), "origin": Data.play_origin, "transient": _transient()}

func _modals() -> Node:
	return _modal_layer

## Bouton « Retour à l'accueil » d'une fin de partie : le menu en ligne si la partie en venait (hub_return), sinon le menu général.
func _home() -> void:
	_end_ranked_run()
	Data.go_home()   # hub_return (parties lancées du mode en ligne) rouvre la fenêtre en ligne ; sinon accueil

func _restart() -> void:
	var cfg: Dictionary = Data.active()
	var was_hub := Data.hub_return
	if RunLog.ranked():
		# la partie classée est terminée : « repartir de zéro » donne une partie libre (la graine et l'essai du serveur sont consommés)
		_end_ranked_run()
		cfg = cfg.duplicate(true)
		for k in ["runSeed", "runId", "rankedKind", "rankedTest"]:
			cfg.erase(k)
	Data.launch(cfg, Data.play_origin, Data.ADMIN_KEEP)
	Data.hub_return = was_hub

static func _strip_tags(s: String) -> String:
	var re := RegEx.new()
	re.compile("<[^>]+>|\\[/?[a-z_]+[^\\]]*\\]")
	return re.sub(s, "", true)

func _on_fx(type: String) -> void:
	# fontaine : le soin se pose sur la carte de chaque héros (au-dessus de l'interface)
	if type == "fountain" and card_fx != null and CardFxOverlay.usable() \
			and card_fx.play_action("fountain", {"solo": gs.party.size() == 1}, rig.camera, layout.sub_container, layout.hud.card_centers()):
		return
	if SpellFxStyles.has_action(type):       # coups, piège, interrupteur, fontaine : effets 3D
		var st: CombatStage = level_node.stage if level_node != null else null
		SpellFxStyles.cast_action(layout.world, rig.camera, type, st.target_point() if st != null and st.active else {})
	else:
		layout.fx_layer.play(type)
	if type == "hit" or type == "trap":
		_shake()

var card_fx: CardFxOverlay

## Héros portant un statut (pour les effets persistants sur leurs cartes, voir CardFxOverlay) : une entrée par héros vivant.
func _hero_status_entries() -> Array:
	var out: Array = []
	if layout == null or layout.hud == null or gs == null:
		return out
	var rects: Array = layout.hud.card_rects()
	for i in mini(gs.party.size(), rects.size()):
		var c: Dictionary = gs.party[i]
		if int(c.get("hp", 1)) <= 0:
			continue
		var looks := StatusAura.looks_for(c)
		if not looks.is_empty():
			out.append({"key": str(c.id), "rect": rects[i], "looks": looks})
	return out

## Attaque normale d'un héros : seule la flèche de l'archer part de sa carte vers le monstre ; les coups de corps à corps restent sur le monstre.
func _on_fx_attack(kind: String, char_id: String) -> void:
	var idx := -1
	for i in gs.party.size():
		if str(gs.party[i].id) == char_id:
			idx = i
	if kind == "bow" and card_fx != null and idx >= 0 and CardFxOverlay.usable():
		var st: CombatStage = level_node.stage if level_node != null else null
		var tgt: Dictionary = st.target_point() if st != null and st.active else {}
		if card_fx.play_action("bow", {"caster": idx, "solo": gs.party.size() == 1}, rig.camera, layout.sub_container, layout.hud.card_centers(), tgt, layout.sub_viewport, layout.hud.card_bottoms()):
			return
	_on_fx(kind)

## Coup de monstre sur un héros : l'effet frappe sa carte (au-dessus de l'interface) ; sinon l'effet d'origine.
func _on_fx_hit(char_id: String) -> void:
	var idx := -1
	for i in gs.party.size():
		if str(gs.party[i].id) == char_id:
			idx = i
	if card_fx != null and idx >= 0 and CardFxOverlay.usable() \
			and card_fx.play_action("hit", {"victim": idx, "solo": gs.party.size() == 1}, rig.camera, layout.sub_container, layout.hud.card_centers()):
		_shake()
		return
	_on_fx("hit")

func _on_fx3d(spell_id: String, ctx: Dictionary = {}) -> void:
	var st: CombatStage = level_node.stage if level_node != null else null
	var active: bool = st != null and st.active
	var tgt: Dictionary = st.target_point() if active else {}
	var c := ctx.duplicate()
	if not c.has("style"):       # appel hors combat (outils) : on retrouve style / mode dans la définition du sort
		for sp in gs.cfg.get("spells", []):
			if str(sp.get("id", "")) == spell_id:
				c["style"] = str(sp.get("style", "arcane"))
				c["mode"] = str(sp.get("mode", "damage"))
				c["status"] = str(sp.get("statusEffect", ""))
				c.merge(SpellFxLibrary.fx_keys(sp))
				break
	c["targets"] = st.target_points() if active else []
	c["solo"] = gs.party.size() == 1
	# tous les sorts et capacités : joués au-dessus de l'interface, depuis la carte du lanceur / jusqu'à la carte visée (option « Effets sur les cartes »)
	if card_fx != null:
		if CardFxOverlay.usable() and card_fx.play(spell_id, tgt, c, rig.camera, layout.sub_container, layout.sub_viewport, layout.hud.card_centers(), layout.hud.card_bottoms()):
			return
	SpellFxLibrary.cast(layout.world, rig.camera, spell_id, tgt, c)

func layout_stage_target() -> Dictionary:
	var st: CombatStage = level_node.stage if level_node != null else null
	return st.target_point() if st != null and st.active else {}

## Secousse de la caméra (impact subi).
func _shake() -> void:
	var cam := rig.camera
	var tw := create_tween()
	for i in 6:
		var amp := 0.06 * (1.0 - i / 6.0)
		tw.tween_property(cam, "h_offset", randf_range(-amp, amp), 0.05)
		tw.parallel().tween_property(cam, "v_offset", randf_range(-amp, amp), 0.05)
	tw.tween_property(cam, "h_offset", 0.0, 0.05)
	tw.parallel().tween_property(cam, "v_offset", 0.0, 0.05)

## Bilan affiché à la fin d'un combat gagné.
func _show_combat_summary(s: Dictionary) -> void:
	if gs.won:
		return
	Sound.sfx("victory")
	var m := Modal.open(_modals(), L.t("main.victoire"), 420.0)
	var names: Array = []
	for n in s.order:
		var c := int(s.counts[n])
		names.append("%s ×%d" % [n, c] if c > 1 else str(n))
	m.add_text(", ".join(names), UiTheme.GOLD, 17)
	if int(s.xp) > 0:
		m.add_text("⭐ +%d XP" % int(s.xp), UiTheme.PARCH, 15)
	if int(s.gold) > 0:
		m.add_text("💰 +%d or" % int(s.gold), UiTheme.PARCH, 15)
	if not (s.loot as Array).is_empty():
		m.add_text("🎁 " + ", ".join(s.loot), UiTheme.PARCH, 15)
	var recap: Array = []
	for c in gs.party:
		recap.append("%s %d/%d" % [c.name, int(c.hp), int(c.maxHp)])
	m.add_text("❤️ " + " · ".join(recap), UiTheme.DIM, 13)
	# bilan détaillé : durée du combat et, pour chaque héros, dégâts infligés et subis, soins, coups fatals, actions
	if s.has("heroes"):
		var rounds := int(s.get("rounds", 0))
		if rounds > 0:
			m.add_text(L.fa(L.t("main.bilan_rounds_one" if rounds == 1 else "main.bilan_rounds_many"), [rounds]), UiTheme.PARCH, 14)
		m.add_text(L.t("main.bilan_title"), UiTheme.GOLD, 14)
		for h in s.heroes:
			m.add_text(L.fa(L.t("main.bilan_hero"), [h.name, int(h.dealt), int(h.taken), int(h.heal)]), UiTheme.DIM, 13)
	var btns: Array = []
	if LivingSkills.active(gs):
		var news := LivingSkills.news(gs)
		if not news.is_empty():
			m.add_text(L.t("ui.living.news_title"), UiTheme.GOLD, 14)
			var heroes: Array = []
			for n in news:
				var parts := str(n.key).split("|")
				var who := str(gs.char_by_id(parts[0]).get("name", parts[0]))
				var sk := str(LivingCatalog.profile(gs.cfg, parts[1]).get("name", parts[1]))
				if str(n.kind) == "tier":
					m.add_text(L.fa(L.t("ui.living.news_tier"), [sk, who, L.t("ui.living.tier_%d" % int(n.tier))]), UiTheme.PARCH, 13)
				else:
					m.add_text(L.fa(L.t("ui.living.news_evo"), [sk, who]), UiTheme.PARCH, 13)
				if not heroes.has(parts[0]):
					heroes.append(parts[0])
			for hid in heroes:
				var cid: String = hid
				btns.append({"text": L.fa(L.t("ui.living.news_open"), str(gs.char_by_id(cid).get("name", cid))), "cb": func():
					m.close()
					inter.open_sheet(cid, "living")})
			if not Settings.living_intro_seen:
				LivingIntro.open(_modals())
	btns.append({"text": L.t("common.continuer"), "cb": func(): m.close()})
	m.set_buttons(btns, false, btns.size() > 2)

func _on_game_over() -> void:
	_submit_run(true)
	_end_ranked_run()
	show_message(L.t("main.toute_l_equipe_a_peri"), 4.0)
	await get_tree().create_timer(1.6).timeout
	Dialogs.defeat(_modals(), gs, _restart, _home)

func _show_victory() -> void:
	Sound.sfx("victory")
	show_message(L.t("common.victoire"), 3.0)
	await get_tree().create_timer(0.8).timeout
	var maxed := gs.party.all(func(c): return int(c.level) >= Characters.MAX_LEVEL)
	var challenge := RankedRun.is_challenge(gs.cfg)       # défi (semaine, jour) : ni village ni donjon plus difficile, retour à l'accueil seulement
	var random_run := Data.play_origin == "random" and not maxed and not challenge
	Dialogs.victory(_modals(), gs, _restart, _home,
		_continue_next if random_run else Callable())      # plus de bouton « Aller au village » en fin de donjon

# ------------------------------------------------------------------ village et expéditions successives

func _enter_village() -> void:
	gs.level_index = level_index
	gs.px = rig.gx
	gs.py = rig.gy
	gs.pdir = rig.dir
	gs.enter_village()
	load_level(0)

func _return_to_dungeon() -> void:
	if gs.village_prev.is_empty():
		return
	var prev: Dictionary = gs.village_prev
	gs.cfg["levels"] = prev.levels
	gs.px = int(prev.x)
	gs.py = int(prev.y)
	gs.pdir = int(prev.dir)
	gs.in_village = false
	gs.village_prev = {}
	load_level(int(prev.level_index), true)

func _continue_next() -> void:
	var go := func(mods: Array):
		Village.next_dungeon(gs, mods)
		# séparateur « Expédition n°N — titre » du journal complet, juste avant la ligne d'annonce
		gs.full_log.insert(maxi(0, gs.full_log.size() - 1), {"type": "divider", "text": L.fa(L.t("common.expedition_n"), [gs.run_number, str(gs.cfg.get("title", ""))])})
		load_level(0)
	if gs.run_mods_chosen:
		go.call((gs.cfg.get("runModifierIds", []) as Array).duplicate())
	else:
		GeneratorDialog.pick_modifiers(_modals(), go)

## Présente les talents et évolutions en attente dès que le groupe n'est plus en combat.
func _check_choices() -> void:
	if gs.choice_queue.is_empty() or ctrl.in_combat() or gs.game_over:
		return
	TalentModals.process_queue.call_deferred(_modals(), gs, func():
		ctrl.changed.emit()
		layout.bag.refresh())

## Ambiance du thème du niveau ; musique de boss pendant un combat contre un boss.
var _was_combat := false

func _update_music() -> void:
	var lvl: Dictionary = gs.cfg.levels[level_index]
	var theme := "ruins" if bool(lvl.get("outdoor", false)) else str(lvl.get("theme", "stone"))
	var combat := ctrl.in_combat()
	var boss := false
	if combat:
		var eng := ctrl.combat.engaged()
		if not eng.is_empty():
			boss = bool(eng.monster.get("isBoss", false))
	if combat and not _was_combat:
		Sound.sfx("combat_start")
		_pulse_combat_enter()
	_was_combat = combat
	Sound.ambient(theme, boss)

## pulseCombatEnter de l'original : le champ de vision se resserre de 88° à 70° en 380 ms à l'entrée en combat.
func _pulse_combat_enter() -> void:
	if rig == null or rig.camera == null:
		return
	rig.camera.fov = 88.0
	var tw := create_tween()
	tw.tween_property(rig.camera, "fov", 70.0, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func show_message(text: String, seconds: float = 1.8) -> void:
	message_label.text = text
	message_label.modulate.a = 1.0
	if _message_tween:
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_interval(seconds)
	_message_tween.tween_property(message_label, "modulate:a", 0.0, 0.6)

## Haut du membre `idx` du groupe affronté, en pixels de la fenêtre ((-1, -1) si introuvable).
func _member_head_global(idx: int) -> Vector2:
	if level_node == null or level_node.stage == null or layout == null or layout.sub_container == null:
		return Vector2(-1, -1)
	var p: Vector2 = level_node.stage.head_point(idx)
	if p.x < 0.0:
		return p
	var cont: Control = layout.sub_container
	var vp_size := Vector2(cont.get_viewport_rect().size)
	var sv := level_node.stage.camera.get_viewport()
	if sv != null:
		vp_size = sv.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return Vector2(-1, -1)
	return cont.get_global_rect().position + p * (cont.size / vp_size)

## Chiffre de dégâts / soin : empilé en ligne sur le monstre, la carte du héros ou le bandeau d'équipe (voir DamagePopups).
func _show_popup(text: String, color: Color, on: String) -> void:
	if dmg_popups != null:
		dmg_popups.show_popup(text, color, on)
