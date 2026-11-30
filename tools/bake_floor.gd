extends SceneTree
## Cuit les calques de sol des salles (RoomDecor._overlay_image) en haute définition : un PNG 2048 px par calque dans <out> (par défaut /tmp/floor_bake).
## tools/bake_floor.py les convertit ensuite en WebP dans assets/themes/floor_hd (2048) et floor_lite (1024).
## godot --headless --path . --script res://tools/bake_floor.gd -- out=/tmp/floor_bake size=2048 [only=damier_g#0,joints]
const KINDS := ["joints", "damier", "fissures", "filets", "sang", "paille",
	"joints#0", "joints#1", "joints#2", "joints#3", "damier_g#0", "damier_g#1", "damier_g#2", "damier_g#3", "filets_g#0", "filets_g#1", "filets_g#2", "filets_g#3"]

func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	var out := str(args.get("out", "/tmp/floor_bake"))
	var size := int(args.get("size", 2048))
	var only: Array = str(args.get("only", "")).split(",", false)
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	var RD = load("res://scripts/dungeon/room_decor.gd")
	for k in KINDS:
		if not only.is_empty() and not only.has(k):
			continue
		var t0 := Time.get_ticks_msec()
		var img: Image = RD._overlay_image(k, size)
		img.save_png("%s/%s.png" % [out, k.replace("#", "_")])
		print("baked ", k, " ", Time.get_ticks_msec() - t0, " ms")
	quit()
