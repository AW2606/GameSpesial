extends SceneTree
## Uji singkat panduan kontrol pertama + ukuran/jarak tombol.
##   Godot --path . --resolution 1600x720 -s scenes/test/test_guide.gd -- --mobile   (tanpa --mobile = PC)
const OUT := "C:/Users/ADHITY~1/AppData/Local/Temp/claude/s/646413465163/scratchpad/guide_%s.png"


func _wait(n := 1) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.settings["control_pos"] = {}
	gs.settings["control_scale"] = 1.0
	root.get_node("StoryRunner").set("running", true)
	var scn: Node = load("res://scenes/memory_1/Campus.tscn").instantiate()
	root.add_child(scn)
	current_scene = scn
	await _wait(60)
	var c = root.get_node("Controls")
	var l: Dictionary = c._button("left")
	var r: Dictionary = c._button("right")
	print("UJI jari-jari tombol: arah ", l["r"], "  lompat ", c._button("jump")["r"])
	print("UJI celah ◀ ▶: ", snappedf(l["pos"].distance_to(r["pos"]) - l["r"] - r["r"], 0.1))
	var k := get_first_node_in_group("player")
	var g = load("res://scenes/shared/ControlsGuide.gd").show_for(k)
	await _wait(80)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT % ("hp" if c.touch else "pc"))
	for i in 4:
		k.jumped.emit()
	await _wait(400)
	print("UJI panduan hilang setelah dicoba: ", not is_instance_valid(g))
	quit()
