extends SceneTree
## Muat semua skrip & scene untuk menangkap galat kompilasi.  godot --headless --path . -s scenes/test/check_all.gd
func _initialize() -> void:
	var n := 0
	for dir in ["res://scenes/", "res://autoload/"]:
		n += _walk(dir)
	print("CHECK selesai: ", n, " berkas")
	quit()


func _walk(path: String) -> int:
	var n := 0
	var d := DirAccess.open(path)
	if d == null:
		return 0
	for f in d.get_files():
		if f.ends_with(".gd") or f.ends_with(".tscn"):
			var r := load(path + f)
			if r == null:
				print("CHECK GAGAL: ", path + f)
			n += 1
	for sub in d.get_directories():
		n += _walk(path + sub + "/")
	return n
