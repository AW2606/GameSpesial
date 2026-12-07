extends SceneTree
## Uji singkat lapisan cerita: jembatan + konteks, keterangan di adegan, catatan, tab Kisah.
##   Godot --path . --resolution 1600x720 -s scenes/test/test_story_layer.gd -- --mobile
const OUT := "C:/Users/ADHITY~1/AppData/Local/Temp/claude/s/646413465163/scratchpad/story_%s.png"


func _wait(n := 1) -> void:
	for i in n:
		await process_frame


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT % n)


func _initialize() -> void:
	await process_frame
	var sr = root.get_node("StoryRunner")
	sr.set("running", true)
	sr.set("current_memory", "memory_2")
	root.get_node("GameState").set_flag("memory_1_done")
	var scn: Node = load("res://scenes/memory_2/Path.tscn").instantiate()
	root.add_child(scn)
	current_scene = scn
	await _wait(40)
	var ui = get_first_node_in_group("story_ui")
	var story: Dictionary = sr.get_story("memory_2")
	var br: Dictionary = {}
	var cp: Dictionary = {}
	for b in story["beats"]:
		if b["id"] == "2.2x": br = b
		if b["id"] == "2.3q": cp = b
	ui.show_bridge(br)
	await _wait(260)
	await _shot("bridge")
	await _wait(500)
	ui.set_objective("Temani Adwa menyusuri jalan setapak", false, "Hampiri Adwa, lalu berjalanlah di sampingnya ke kanan")
	ui.show_caption(cp)
	await _wait(90)
	await _shot("caption")
	ui.show_note({"text": "Siang ini aku berpapasan dengan seseorang. Tidak ada yang terjadi. Tapi aku ingat caranya berjalan pulang."})
	await _wait(200)
	await _shot("note")
	ui._advance_pressed = true
	await _wait(30)
	var menu = get_first_node_in_group("notebook_menu")
	menu.open()
	await _wait(30)
	await _shot("kisah")
	quit()
