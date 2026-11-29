class_name LevelView
extends Node3D
## Le niveau affiché : mesh statique, torches, portes (ouvrables) et arches d'escalier.

var grid: DungeonGrid
var doors: Dictionary = {}   # id de porte -> Array[MeshInstance3D]
var entities: EntityLayer
var torches: TorchLayer
var stage: CombatStage

var opening: Dictionary = {}  # id -> true pendant l'animation : la porte reste infranchissable
var locks: Dictionary = {}   # id de porte -> Sprite3D (cadenas)

## Part de la montée de la grille après laquelle on peut passer dessous.
const PASSABLE_AT := 0.55

## Ouvre une porte / grille : le cadenas disparaît, le vantail remonte toujours vers le haut
## (durée du son d'ouverture, hauteur CELL × 1,15).
func open_door(id: String, instant: bool = false) -> void:
	if (grid.is_open(id) or grid.is_opening(id)) and not instant:
		return
	if instant:
		grid.opened[id] = true
	else:
		grid.start_opening(id)
	if locks.has(id) and is_instance_valid(locks[id]):
		(locks[id] as Node3D).hide()
	var dur := 0.75
	if not instant:
		dur = Sound.door_open_length()
		Sound.door_open()
	for leaf in doors.get(id, []):
		if not is_instance_valid(leaf):
			continue
		if instant:
			leaf.hide()
			continue
		var y0: float = LevelBuilder.CELL * 0.5
		tuck_leaf(leaf)
		var t := create_tween()
		t.tween_property(leaf, "position:y", y0 + LevelBuilder.CELL * 1.15, dur) \
				.set_trans(Tween.TRANS_LINEAR)
		t.finished.connect(leaf.hide)
	# franchissable dès que le bas de la grille est au-dessus des têtes (≈ mi-course) : voir DungeonGrid.OPEN_PASS_MS (temps de jeu)


## Recule la herse 3D de quelques centimètres dans le mur avant qu'elle ne monte : tant qu'elle est dans la baie, rien ne change (le vide la laisse voir), mais la
## partie qui passe au-dessus de l'ouverture se retrouve DERRIÈRE le panneau de l'encadrement (face en z = +0,08, la herse allait jusqu'à +0,09) au lieu de déborder
## sur le décor. Sans effet sur l'ancienne grille plane.
const TUCK := 0.14
static func tuck_leaf(leaf: MeshInstance3D) -> void:
	if leaf.mesh is ArrayMesh:
		leaf.position -= LevelBuilder._inward(leaf.rotation.y) * TUCK
