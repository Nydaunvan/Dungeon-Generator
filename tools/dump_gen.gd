extends Node
## Écrit un donjon généré (graine 7) dans le fichier donné : outil de référence pour le format des niveaux. -- out=/tmp/x.json
func _ready() -> void:
	var out := "/tmp/gen.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	await get_tree().process_frame
	var picks: Array = []
	for id in ["class_warrior", "class_druid", "class_mage", "class_priest"]:
		picks.append({"classId": id, "portrait": -1})
	var cfg: Dictionary = DungeonGenerator.build_config(Data.original_config.duplicate(true), 4, 25, 19, "normal", [], 1, 7, picks)
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(cfg, "  "))
	get_tree().quit()
