extends CanvasLayer
## Chargement du jeu (autoload `Loader`).
## - `boot()` : au lancement, charge tout (polices, images, textures de thèmes, sons et musiques) derrière l'écran de chargement ;
##   sur le Web, attend ensuite un geste de l'utilisateur (les navigateurs ne laissent sortir le son qu'à partir de là).
## - `go(scène, genre)` : changement de scène derrière l'écran de chargement ; la partie (`main.gd`) rend compte de son avancement
##   avec `step()` puis termine par `finish()`.

## Images gardées en mémoire pendant toute la session. Celles de BOOT_DIRS sont lues derrière l'écran de chargement ; « monsters » (sprites 3D)
## et « misc » (marchand 3D : étal, textures, magicien) sont les plus lourdes : elles sont lues juste après l'affichage de l'accueil, sur des
## fils de travail, pendant que le joueur est dans les menus (même contenu en mémoire, mais le jeu démarre bien plus vite). Sur le Web
## (pas de fils de travail), elles restent lues au démarrage comme avant. Une image demandée avant la fin de sa lecture est simplement attendue.
const BOOT_DIRS := ["home", "ui", "themes", "icons", "portraits", "sheets"]
const LATE_DIRS := ["monsters", "misc"]
const IMAGE_EXT := ["png", "jpg", "jpeg", "webp"]
const HOME_SCENE := "res://scenes/home.tscn"

var screen: LoadingScreen
var booted := false
var _busy := false
var _keep: Array = []          # garde les ressources chargées en mémoire (le cache de Godot ne retient pas les ressources inutilisées)
var _token := 0
var _last_yield_us := 0
var _fade: Tween
var _f0 := 1.0                 # facteur d'échelle de l'interface au moment où l'écran apparaît

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

## Le jeu change l'échelle de l'interface en cours de chargement : on la compense pour que l'écran garde exactement la même taille.
func _process(_delta: float) -> void:
	if visible and screen != null:
		_fit()

## Recalage immédiat (appelé dès que l'échelle de l'interface change, sans attendre l'image suivante).
func refit() -> void:
	if visible and screen != null:
		_fit()

func _fit() -> void:
	var win := get_window()
	var f := maxf(win.content_scale_factor, 0.001)
	var base := minf(win.size.x / 1280.0, win.size.y / 720.0)
	scale = Vector2.ONE * (_f0 / f)
	screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	screen.position = Vector2.ZERO
	screen.size = Vector2(win.size) / maxf(base * _f0, 0.001)

func is_active() -> bool:
	return _busy

# ------------------------------------------------------------------ écran

func _show(subtitle: String) -> void:
	# écran neuf à chaque chargement : aucun reste du précédent (barre, texte, fondu en cours)
	if _fade != null and _fade.is_valid():
		_fade.kill()
	if screen != null:
		screen.queue_free()
	screen = LoadingScreen.new()
	add_child(screen)
	screen.set_subtitle(subtitle)
	_f0 = get_window().content_scale_factor
	_fit()
	visible = true
	_busy = true
	_token += 1

func _hide(fade: float = 0.4) -> void:
	_busy = false
	if screen == null or not visible:
		return
	var token := _token
	_fade = create_tween()
	_fade.tween_property(screen, "modulate:a", 0.0, fade)
	await _fade.finished
	if token == _token and not _busy:
		visible = false

## Rend la main à l'affichage dès que ~5 ms de calcul se sont écoulées (écran de chargement fluide).
func _slice() -> void:
	if Time.get_ticks_usec() - _last_yield_us > 5000:
		await get_tree().process_frame
		_last_yield_us = Time.get_ticks_usec()

## Pour le code qui travaille longtemps : `await Loader.slice()` rend la main à l'affichage (donc à l'épée) toutes les ~8 ms.
func slice() -> void:
	await _slice()

## Laisse la barre (et l'épée) finir de se remplir avant de lever le rideau, au plus `max_s` secondes.
func _wait_full(max_s: float = 1.5) -> void:
	var t0 := Time.get_ticks_msec()
	while screen != null and not screen.is_full() and Time.get_ticks_msec() - t0 < int(max_s * 1000.0):
		await get_tree().process_frame

func _frames(n: int = 2) -> void:
	for i in n:
		await get_tree().process_frame

# ------------------------------------------------------------------ démarrage du programme

func boot() -> void:
	if not Crumbs.last_exit_clean():
		Crumbs.mark("!!! la session précédente s'est arrêtée brutalement (voir les lignes au-dessus)")
	Crumbs.mark("démarrage v%s | %s | %s %s | %s" % [AppVersion.number(), OS.get_name(), RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_api_version(), "%s/%s dyn=%.2f" % [Settings.preset, Settings.level, Settings.dyn_scale]])
	var sampler := Timer.new()
	sampler.wait_time = 10.0
	sampler.autostart = true
	sampler.timeout.connect(Crumbs.sample)
	add_child(sampler)
	Sound.menu_music(true, 2.0)   # dès le lancement
	_show(L.t("loading.sous_titre_jeu"))
	await _frames(2)
	# poids de chaque étape dans la barre : les sons (synthétisés par le code) sont de loin les plus longs
	var phases := [
		{"label": L.t("loading.polices"), "w": 0.04},
		{"label": L.t("loading.images"), "w": 0.17},
		{"label": L.t("loading.moteur"), "w": 0.12},
		{"label": L.t("loading.decor"), "w": 0.04},
		{"label": L.t("loading.shaders"), "w": 0.08},
		{"label": L.t("loading.sons_effets"), "w": 0.55},
	]
	var base := 0.0
	var lap_t0 := [Time.get_ticks_msec()]
	var lap := func(name: String):      # durée de chaque étape du chargement, écrite dans le journal de session (diagnostic du temps de démarrage)
		var now := Time.get_ticks_msec()
		Crumbs.mark("chargement : %s %d ms" % [name, now - int(lap_t0[0])])
		print("CHARGEMENT ", name, " ", now - int(lap_t0[0]), " ms")
		lap_t0[0] = now
	var upd := _start_update_check()       # la recherche de mise à jour se fait pendant le chargement, pas après
	# 1. polices
	screen.set_progress(base, phases[0].label)
	await _load_fonts()
	lap.call("polices")
	base += float(phases[0].w)
	# 2. images
	screen.set_progress(base, phases[1].label)
	await _load_images(base, float(phases[1].w))
	lap.call("images")
	base += float(phases[1].w)
	# 3. code du jeu : tous les scripts et les scènes sont compilés maintenant, pas au premier clic sur « Jouer »
	screen.set_progress(base, phases[2].label)
	await _preload_code(base, float(phases[2].w))
	lap.call("code")
	base += float(phases[2].w)
	# 4. textures procédurales et matériaux des thèmes
	screen.set_progress(base, phases[3].label)
	await _build_decor()
	lap.call("décor")
	# accessoires 3D, portes, sols et matériaux PBR de tous les thèmes : construits dans un fil de travail pendant les textures d'effets et les icônes (voir LevelAssets)
	var assets_task := -1
	if OS.has_feature("web"):
		LevelAssets.build_all()
	else:
		assets_task = WorkerThreadPool.add_task(LevelAssets.build_all, false, "LevelAssets")
	await WarmUp.pregen_effect_resources(get_tree())       # textures d'effets de sorts : une par image, pas toutes d'un coup pendant la préparation des effets
	lap.call("textures d'effets")
	base += float(phases[3].w)
	# 5. shaders : une mini-scène (murs, portes, torches, fontaine, monstres, sorts) est dessinée hors écran une fois
	screen.set_progress(base, phases[4].label)
	await WarmUp.icons(self)
	lap.call("icônes")
	if assets_task >= 0:
		while not WorkerThreadPool.is_task_completed(assets_task):      # le préchauffage des shaders utilise ces maillages : on attend la fin du fil
			await get_tree().process_frame
		WorkerThreadPool.wait_for_task_completion(assets_task)
	lap.call("accessoires et sols (fil de travail)")
	await WarmUp.run(self, func(f: float): screen.set_progress(base + float(phases[4].w) * f))
	lap.call("shaders")
	base += float(phases[4].w)
	# 6. sons et musiques
	var sound_w := float(phases[5].w)
	await Sound.preload_all(func(f: float, text: String):
		screen.set_progress(base + sound_w * f, text))
	lap.call("sons")
	screen.set_progress(1.0, L.t("loading.pret"))
	while not screen.is_full():
		await get_tree().process_frame
	await _check_updates(upd)
	lap.call("mise à jour")
	await get_tree().create_timer(0.25).timeout
	booted = true
	_prefetch_late()

## Recherche de mise à jour au lancement (Windows et Linux) : sablier derrière lequel le jeu interroge GitHub ; s'il y a du
## nouveau, la fenêtre s'affiche au-dessus de l'écran de chargement et le jeu attend la réponse du joueur ; sinon on continue.
func _start_update_check() -> Dictionary:
	Updater.fix_windows_icon_once()
	if not Updater.can_self_update() or not bool(Updater.pref("auto_check", true)):
		return {}
	var u := Updater.new()
	add_child(u)
	var st := {"node": u, "got": [], "t0": Time.get_ticks_msec()}
	u.check_done.connect(func(d: Dictionary): st.got.append(d))
	u.check()
	return st

func _check_updates(st: Dictionary) -> void:
	if st.is_empty():
		return
	var u: Node = st.node
	var got: Array = st.got
	if got.is_empty():
		screen.show_hourglass(L.t("ui.update.recherche"))      # la réponse n'est pas encore arrivée : le sablier reste visible au moins un instant
		while got.is_empty():
			await get_tree().process_frame
		var left := 900 - (Time.get_ticks_msec() - int(st.t0))
		if left > 0:
			await get_tree().create_timer(left / 1000.0).timeout
		screen.hide_hourglass()
	var r: Dictionary = got[0]
	u.queue_free()
	if r.is_empty() or r.has("error"):
		return
	var host := CanvasLayer.new()
	host.layer = layer + 50
	get_tree().root.add_child(host)
	var m := UpdateModal.open(host, r)
	await m.closed

## Après le chargement initial : bascule vers l'accueil puis lève le rideau.
func finish_boot() -> void:
	get_tree().change_scene_to_file(HOME_SCENE)
	await _frames(3)
	_hide(0.5)

# ------------------------------------------------------------------ changements de scène

var _keep_screen := false

## Génère un donjon DERRIÈRE l'écran de chargement à l'épée : `builder()` (calcul lourd, sans toucher à l'interface) tourne sur un fil de
## travail, l'épée continue de s'animer, puis `on_done(résultat)` est appelé, normalement pour lancer la partie (`Data.launch`) sur le même écran.
func generate(builder: Callable, on_done: Callable) -> void:
	if _busy:
		return
	_show(_subtitle("game"))
	Sound.menu_music(false, 1.0)
	await _frames(2)
	screen.set_progress(0.004, L.t("ui.generator_dialog.generation_des_couloirs_et_du"))
	var box := {}
	var tid := WorkerThreadPool.add_task(func(): box["cfg"] = builder.call())
	var t0 := Time.get_ticks_msec()
	while not WorkerThreadPool.is_task_completed(tid):
		await get_tree().process_frame
		var sec := float(Time.get_ticks_msec() - t0) / 1000.0
		screen.set_progress(0.004 + 0.03 * (1.0 - exp(-sec / 2.5)))     # avance sans jamais se figer, sans promettre une durée
	WorkerThreadPool.wait_for_task_completion(tid)
	var cfg: Dictionary = box.get("cfg", {})
	if cfg.is_empty():
		_hide(0.3)
		return
	_keep_screen = true
	on_done.call(cfg)

## Change de scène derrière l'écran de chargement. genre : "game" (nouvelle partie), "save" (partie chargée), "admin", "home".
func go(path: String, kind: String = "game") -> void:
	if _busy and not _keep_screen:
		return
	if _keep_screen:
		_keep_screen = false        # l'écran de chargement est déjà affiché (génération du donjon) : on poursuit sur le même, sans le refaire
	else:
		_show(_subtitle(kind))
	Sound.menu_music(kind == "home" or kind == "admin", 1.0)
	await _frames(2)
	screen.set_progress(0.04)
	get_tree().change_scene_to_file(path)
	if kind == "game" or kind == "save":
		var token := _token
		# garde-fou : si la scène de jeu ne rend jamais la main, on ne laisse pas l'écran bloqué
		await get_tree().create_timer(60.0).timeout
		if _busy and token == _token:
			_hide(0.3)
	else:
		await _frames(3)
		screen.set_progress(1.0)
		await _wait_full(1.0)
		await get_tree().create_timer(0.15).timeout
		_hide(0.3)

func _subtitle(kind: String) -> String:
	match kind:
		"game": return L.t("loading.sous_titre_partie")
		"save": return L.t("loading.sous_titre_sauvegarde")
		"admin": return L.t("loading.sous_titre_editeur")
		"home": return L.t("loading.sous_titre_accueil")
	return L.t("loading.sous_titre_jeu")

## Précise le genre de chargement en cours (ex. partie chargée depuis une sauvegarde).
func set_kind(kind: String) -> void:
	if _busy and screen != null:
		screen.set_subtitle(_subtitle(kind))

## Avancement du chargement de la partie (appelé par main.gd). Sans effet hors chargement.
func step(v: float, text: String = "") -> void:
	if not _busy or screen == null:
		return
	screen.set_progress(v, text)
	await _frames(2)

## La partie est prête : l'écran de chargement s'efface.
func finish() -> void:
	if not _busy or screen == null:
		return
	screen.set_progress(1.0, L.t("loading.pret"))
	# quelques images derrière l'écran : les premières compilations de shaders se font ici, pas devant le joueur
	await _frames(5)
	await _wait_full()
	_hide(0.45)

# ------------------------------------------------------------------ étapes de chargement

func _load_fonts() -> void:
	var names := _list("res://assets/fonts", ["ttf", "otf"])
	for n in names:
		UiTheme.font("res://assets/fonts/" + n)
		await _slice()

func _load_images(base: float, weight: float) -> void:
	var paths: Array = []
	var dirs: Array = BOOT_DIRS.duplicate()
	if OS.has_feature("web"):
		dirs.append_array(LATE_DIRS)
	for d in dirs:
		for n in _list("res://assets/" + d, IMAGE_EXT):
			paths.append("res://assets/%s/%s" % [d, n])
	await _load_threaded(paths, base, weight, _window())

## Nombre de lectures simultanées : suit le nombre de coeurs (entre 4 et 12) ; le fil principal ne fait que ramasser les résultats.
func _window() -> int:
	return clampi(OS.get_processor_count(), 4, 12)

## Lecture en arrière-plan des images lourdes (monstres, marchand), sans écran de chargement : deux à la fois pour ne pas gêner le menu.
func _prefetch_late() -> void:
	if OS.has_feature("web"):
		return
	var paths: Array = []
	for d in LATE_DIRS:
		for n in _list("res://assets/" + d, IMAGE_EXT):
			paths.append("res://assets/%s/%s" % [d, n])
	var t0 := Time.get_ticks_msec()
	var pending: Array = []
	var next := 0
	while next < paths.size() or not pending.is_empty():
		while next < paths.size() and pending.size() < 2:
			var p: String = paths[next]
			next += 1
			if ResourceLoader.load_threaded_request(p, "", false, ResourceLoader.CACHE_MODE_REUSE) == OK:
				pending.append(p)
		var still: Array = []
		for p in pending:
			var st := ResourceLoader.load_threaded_get_status(p)
			if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				still.append(p)
			elif st == ResourceLoader.THREAD_LOAD_LOADED:
				var res := ResourceLoader.load_threaded_get(p)
				if res != null:
					_keep.append(res)
		pending = still
		await get_tree().process_frame
	Crumbs.mark("chargement : images lourdes en arrière-plan %d ms" % (Time.get_ticks_msec() - t0))

## Charge des ressources sur des fils de travail : le fil principal (donc l'épée) ne fait que ramasser les résultats, une image à la fois,
## au lieu de bloquer l'affichage pendant la lecture et le décodage de chaque fichier.
func _load_threaded(paths: Array, base: float, weight: float, window: int = 6) -> void:
	var total := maxi(paths.size(), 1)
	var pending: Array = []
	var next := 0
	var done := 0
	while done < paths.size():
		while next < paths.size() and pending.size() < window:
			var p: String = paths[next]
			next += 1
			if ResourceLoader.load_threaded_request(p, "", false, ResourceLoader.CACHE_MODE_REUSE) == OK:
				pending.append(p)
			else:
				done += 1
		var still: Array = []
		for p in pending:
			var st := ResourceLoader.load_threaded_get_status(p)
			if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				still.append(p)
				continue
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				var res := ResourceLoader.load_threaded_get(p)
				if res != null:
					_keep.append(res)
			done += 1
		pending = still
		screen.set_progress(base + weight * float(done) / total)
		await get_tree().process_frame
	screen.set_progress(base + weight)

## Compile chaque script du jeu puis charge les scènes principales, un fichier à la fois (l'écran reste animé).
func _preload_code(base: float, weight: float) -> void:
	var paths: Array = []
	_collect("res://scripts", ["gd"], paths)
	for sc in ["main", "admin", "home"]:
		paths.append("res://scenes/%s.tscn" % sc)
	await _load_threaded(paths, base, weight, mini(_window(), 6))

func _collect(dir: String, exts: Array, out: Array) -> void:
	for n in ResourceLoader.list_directory(dir):
		var name := String(n)
		if name.ends_with("/"):
			_collect(dir + "/" + name.trim_suffix("/"), exts, out)
			continue
		for suf in [".import", ".remap"]:
			if name.ends_with(suf):
				name = name.trim_suffix(suf)
		var path := dir + "/" + name
		if exts.has(name.get_extension().to_lower()) and not out.has(path):
			out.append(path)

func _build_decor() -> void:
	_keep.append(ProceduralTextures.glow())
	_keep.append(ProceduralTextures.smoke())
	_keep.append(ProceduralTextures.flame())
	_keep.append(ProceduralTextures.arch())
	await _slice()
	for theme in ["stone", "dirt", "damp", "ruins", "ice", "lava", "temple"]:
		_keep.append(ThemeMaterials.for_theme(theme))
		_keep.append(ProceduralTextures.grille_material(theme))
		_keep.append(ProceduralTextures.door(theme))
		await _slice()

## Noms de fichiers d'un dossier (sans les suffixes .import / .remap des exports), filtrés par extension.
func _list(dir: String, exts: Array) -> Array:
	var out: Array = []
	var seen := {}
	var names: PackedStringArray = ResourceLoader.list_directory(dir)
	for n in names:
		var name := String(n)
		if name.ends_with("/"):
			continue
		for suf in [".import", ".remap"]:
			if name.ends_with(suf):
				name = name.trim_suffix(suf)
		if not exts.has(name.get_extension().to_lower()) or seen.has(name):
			continue
		seen[name] = true
		out.append(name)
	out.sort()
	return out

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		Crumbs.mark(Crumbs.CLEAN)
