class_name LevelAssets
extends RefCounted
## Tout ce que la construction d'un niveau fabriquait « à la demande » (accessoires 3D, portes et herses de chaque thème, matériaux PBR, toiles) est
## construit UNE FOIS au chargement du jeu : changer de niveau ne génère plus rien. `build_all()` ne touche pas à l'arbre de scène (maillages, images,
## matériaux seulement) : le chargeur l'exécute dans un fil de travail, pendant le chargement des images et du code.

const THEMES := ["stone", "dirt", "damp", "ruins", "ice", "lava", "temple", "gothic", "lava_kit"]

static func build_all() -> void:
	# matériaux PBR procéduraux (bois, cuir, papier, cire, laiton, roche, os, tissu, céramique, marbre) et génériques (mat, métal, or, fer forgé)
	for k in [PropTex.WOOD, PropTex.LEATHER, PropTex.PAPER, PropTex.WAX, PropTex.BRASS, PropTex.ROCK, PropTex.BONE, PropTex.CLOTH, PropTex.CERAMIC, PropTex.MARBLE]:
		PropTex.material(k)
	PropTex.generic_matte()
	PropTex.generic_metal()
	PropTex.generic_gold()
	PropTex.forged_maps()
	for v in 2:
		WebTex.material(v)
	# accessoires 3D de salle (56 modèles)
	for m in PropMeshes.MODELS:
		PropMeshes.get_mesh(m)
	for m in ["gold_pile0", "gold_pile1", "vase0", "vase1", "gold_hoard0"]:
		if PropMeshes.has(m):
			PropMeshes.get_mesh(m)
	# sols de salle : matériaux PBR, dalle gothic, calques (joints, damier, filets d'or…)
	RoomDecor.prebuild()
	# portes, escaliers et herses 3D de chaque thème
	for th in THEMES:
		PortalKit.all_meshes(th)
