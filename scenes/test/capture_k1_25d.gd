extends SceneTree
## Tangkap pratinjau 2.5D untuk semua adegan Kenangan 1 (K1) ke _pratinjau/.
## Jalankan: Godot --path . --resolution 1280x720 -s scenes/test/capture_k1_25d.gd

func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var out_dir := ProjectSettings.globalize_path("res://_pratinjau")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var runner := root.get_node("StoryRunner")
	var gs := root.get_node("GameState")
	runner.set("running", true)
	gs.set("objective", "")
	gs.call("set_warmth", 0.0, 0.0)

	# 1. Campus (Gerbang ITERA)
	await _load_scene("res://scenes/memory_1/Campus.tscn")
	await _wait_frames(8)
	await _snap("k1_25d_campus_gate.png")

	# 2. Campus (Embung A, Gedung E, GKU 1)
	var sc := current_scene
	var k := sc.get_node("World/Kuning")
	var adwa := sc.get_node("World/Adwa")
	var cam := sc.get_node("Camera")
	k.global_position = Vector2(900, 286)
	adwa.global_position = Vector2(850, 300)
	cam.global_position = Vector2(920, 240)
	cam.call("reset_smoothing")
	await _wait_frames(8)
	await _snap("k1_25d_campus_embung.png")

	# 3. Campus (Asrama TB2)
	k.global_position = Vector2(2320, 286)
	adwa.global_position = Vector2(2260, 300)
	cam.global_position = Vector2(2280, 240)
	cam.call("reset_smoothing")
	await _wait_frames(8)
	await _snap("k1_25d_campus_tb2.png")

	# 3. Dorm Part A (Tangga Bernada)
	await _load_scene("res://scenes/memory_1/Dorm.tscn")
	sc = current_scene
	k = sc.get_node("World/Kuning")
	k.global_position = Vector2(410, 260)
	for i in 5:
		sc.call("_light_step", i, false)
	sc.get_node("Camera").call("reset_smoothing")
	await _wait_frames(8)
	await _snap("k1_25d_dorm_stairs.png")

	# 4. Dorm Part B (Kamar Malam)
	sc.call("_go_to_room")
	sc.call("_roommate_at_desk")
	sc.get_node("World/Kuning").global_position = Vector2(1910, 234)
	sc.get_node("Camera").call("reset_smoothing")
	await _wait_frames(8)
	await _snap("k1_25d_dorm_night.png")

	# 5. RainMinigame
	await _load_scene("res://scenes/memory_1/RainMinigame.tscn")
	sc = current_scene
	for _i in 3:
		sc.call("_spawn_drop")
	await _wait_frames(18)
	await _snap("k1_25d_rain.png")

	# 6. Balcony (Malam & Bunga Mekar)
	gs.call("set_warmth", 0.2, 0.0)
	await _load_scene("res://scenes/memory_1/Balcony.tscn")
	await _wait_frames(10)
	await _snap("k1_25d_balcony.png")

	print("CAPTURE_K1_25D_DONE")
	quit()


func _load_scene(path: String) -> void:
	change_scene_to_file(path)
	await process_frame
	await process_frame
	await process_frame


func _wait_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _snap(filename: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var full := ProjectSettings.globalize_path("res://_pratinjau/" + filename)
	img.save_png(full)
	print("Saved: ", full)
