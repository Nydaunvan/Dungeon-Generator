extends Control
## Scène d'accueil : choix du mode de jeu.

var screen: HomeScreen
var _modal_layer: CanvasLayer

func _ready() -> void:
	Atlas.skin = false
	theme = UiTheme.shared()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen = HomeScreen.new()
	add_child(screen)
	_modal_layer = CanvasLayer.new()
	_modal_layer.layer = 20
	add_child(_modal_layer)
	screen.action.connect(_on_action)
	screen.nav.connect(_on_nav)
	Updater.cleanup()
	# après une mise à jour : notes de la nouvelle version (pas au tout premier lancement)
	var seen := str(Updater.pref("last_seen_version", ""))
	if seen != AppVersion.number():
		Updater.set_pref("last_seen_version", AppVersion.number())
		if seen != "":
			DocModal.whats_new.call_deferred(_modal_layer)
	ServerNotice.popup_once(_modal_layer)
	StaffBadges.refresh()
	ServerFlags.refresh()
	SuperAdmin.alert_popup(_modal_layer)
	if Data.hub_open_pending:      # retour d'une partie lancée depuis le mode en ligne : on rouvre directement sa fenêtre
		Data.hub_open_pending = false
		_open_random.call_deferred()

## Échap sur l'accueil (aucune fenêtre ouverte) : propose de quitter le jeu, comme le bouton « Quitter » du menu.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or event.keycode != KEY_ESCAPE:
		return
	if _modal_layer.get_child_count() > 0:
		return
	for n in get_tree().get_nodes_in_group("modal"):
		if not n.is_queued_for_deletion():
			return
	get_viewport().set_input_as_handled()
	_on_nav("Quitter")

func _on_nav(name: String) -> void:
	match name:
		"Guide": Dialogs.guide(_modal_layer)
		"Quitter": Dialogs.confirm(_modal_layer, "", L.t("ui.app_header.quitter_confirm"), func(): get_tree().quit(), L.t("ui.app_header.quitter"))
		"Paramètres": SettingsModal.open(_modal_layer)
		"Compte": AccountModal.open(_modal_layer)
		"Tchat": ChatDock.open_panel()
		"Admin": Data.open_admin()
		"Lang": get_tree().reload_current_scene()

func _launch_original() -> void:
	Data.launch_original()

func _launch_generated(cfg: Dictionary) -> void:
	Data.launch(cfg, "random")
	Data.hub_return = Cloud.is_configured()      # partie libre lancée depuis le mode en ligne : on y revient à la fin

func _on_action(name: String) -> void:
	match name:
		"origin":
			Dialogs.confirm(_modal_layer, L.t("common.le_donjon_origine"),
				L.t("home.ce_donjon_sert_de_demonstration"),
				_launch_original, "Commencer")
		"random": _open_random()
		"create": CreateChoiceModal.open(_modal_layer)
		"saves": SlotsModal.open(_modal_layer, Callable(), func(d): Data.launch_save(d))
		"load-code": _load_code()
		"import-json": _import_json()
		"tutorial": DocModal.tutorial(_modal_layer)
		"changelog": DocModal.changelog(_modal_layer)
		"credits": CreditsRoll.open(_modal_layer)

## Donjon aléatoire : d'abord les défis en cours et leurs classements (si le service en ligne est configuré), puis les réglages habituels.
func _open_random() -> void:
	if Cloud.is_configured():
		ChallengesModal.open(_modal_layer, _open_expedition)
	else:
		_open_expedition()

## Écran « Préparer l'expédition » ; Annuler, croix ou Échap : en mode en ligne on retourne sur la fenêtre des défis, sinon sur l'accueil principal.
func _open_expedition() -> void:
	GeneratorDialog.open(_modal_layer, _launch_generated, {}, func():
		if Cloud.is_configured():
			ChallengesModal.open(_modal_layer, _open_expedition))

func _soon(what: String) -> void:
	Dialogs.notice(_modal_layer, what, L.t("home.cette_partie_est_en_cours"))

func _load_code() -> void:
	Files.paste_dialog(_modal_layer, L.t("common.charger_un_donjon_depuis_un"),
		L.t("home.collez_le_code_recu_il"),
		func(text: String):
			if text.strip_edges() == "":
				return
			Dialogs.confirm(_modal_layer, "", L.t("home.demarrer_une_nouvelle_partie"), func():
				var cfg := Data.decode_code(text)
				if cfg.is_empty():
					Form.alert(_modal_layer, L.t("common.ce_code_est_invalide_ou"))
					return
				Data.ensure_defaults(cfg)
				Data.config = cfg
				Data.save_config()
				Data.own_dungeon_launched = false
				Data.launch(cfg, "custom", Data.ADMIN_LOCK)))

func _import_json() -> void:
	Files.pick_text(self, func(text: String):
		if not Saves.is_valid_json(text):
			Form.alert(_modal_layer, L.t("common.ce_fichier_n_est_pas"))
			return
		if not Data.launch_import(Saves.parse_import(text)):
			Form.alert(_modal_layer, L.t("common.ce_fichier_ne_contient_pas")))
