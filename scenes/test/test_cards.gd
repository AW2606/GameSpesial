extends SceneTree
## Uji singkat tata letak kartu: kertas tujuan vs baris kode (CodeStage) dan vs keterangan narasi (kelas).
##   Godot --path . --resolution 1600x720 -s scenes/test/test_cards.gd -- --mobile
const OUT := "C:/Users/ADHITY~1/AppData/Local/Temp/claude/s/646413465163/scratchpad/cards_%s.png"
var ok := true

func _check(cond: bool, what: String) -> void:
	print("UJI ", "✔ " if cond else "✘ ", what)
	if not cond:
		ok = false

func _wait(n := 20) -> void:
	for i in n:
		await process_frame

func _open(path: String) -> Node:
	var scn: Node = load(path).instantiate()
	root.add_child(scn)
	current_scene = scn
	await _wait(40)
	return scn


func _rect(c: Control) -> Rect2:
	return Rect2(c.position, c.size)

func _initialize() -> void:
	await process_frame
	root.get_node("StoryRunner").set("running", true)
	var ui
	# 1. kelas: kertas tujuan + keterangan narasi
	if "--kode" not in OS.get_cmdline_user_args():
		await _open("res://scenes/memory_2/Classroom.tscn")
		ui = get_first_node_in_group("story_ui")
		ui.show_caption({"text": "Dosennya menjelaskan dengan semangat, dan Adwa ingin mencatat semuanya.", "hold": 20.0})
		ui.set_objective("Tangkap catatan kuliah untuk Adwa", false, "Sentuh simbol-simbol yang melayang di kelas; lompat dua kali ({lompat} lagi di udara) untuk yang tinggi")
		await _wait(120)
		var gb: float = ui._goal_page.position.y + ui._goal_page.size.y
		var cy: float = ui._caption.position.y
		print("tujuan bawah ", gb, "  keterangan atas ", cy)
		_check(cy - gb >= 14.0, "keterangan berjarak lega di bawah kertas tujuan")
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT % "kelas")
	else:
		await _open("res://scenes/memory_2/CodeStage.tscn")
		ui = get_first_node_in_group("story_ui")
		ui.set_objective("Temukan titik koma yang hilang", false, "Cari titik koma kecil yang bersembunyi, sentuh, lalu bawa ke ujung baris yang berkedip")
		await _wait(30)
		print("tujuan x ", ui._goal_page.position.x, " lebar layar ", ui._vw())
		_check(ui._goal_page.position.x > ui._vw() / 2.0 - 80.0, "kertas tujuan pindah ke kanan atas")
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OUT % "kode")
	print("HASIL ", "LULUS" if ok else "GAGAL")
	quit(0 if ok else 1)
