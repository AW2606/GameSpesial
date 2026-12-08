extends SceneTree
## Tangkap pratinjau hasil perbaikan aset & fitur interaktif K1-K5 ke _pratinjau/.
## Jalankan: Godot --path . --resolution 1280x720 -s scenes/test/capture_polish.gd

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

	# 1. Dorm lobby: cek pegangan tangga & posisi Bisikan Kenangan di atas Kuning
	await _load_scene("res://scenes/memory_1/Dorm.tscn")
	var sc := current_scene
	sc.get_node("World/Kuning").global_position = Vector2(185, 318)
	sc.get_node("Camera").call("reset_smoothing")
	await _wait_frames(18)
	await _snap("polish_dorm_lobby.png")

	# 2. Balcony: cek popup HP panggilan masuk + geser untuk jawab
	gs.call("set_warmth", 0.2, 0.0)
	await _load_scene("res://scenes/memory_1/Balcony.tscn")
	await _wait_frames(8)
	var ui: Node = root.get_first_node_in_group("story_ui") if root.has_method("get_first_node_in_group") else get_first_node_in_group("story_ui")
	if ui:
		var po: Node = ui.get("_phone_overlay")
		if po:
			po.call_deferred("prompt_incoming", "Ibu")
	await _wait_frames(32)
	await _snap("polish_balcony_phone.png")
	if ui:
		var po2: Node = ui.get("_phone_overlay")
		if po2:
			po2.set("_ringing", false)
			po2.set("_answered", true)

	# 3. Path (K2): cek far_city ITERA pal1 & kelopak Hasya
	await _load_scene("res://scenes/memory_2/Path.tscn")
	sc = current_scene
	sc.get_node("World/Kuning").global_position = Vector2(560, 298)
	sc.get_node("World/Adwa").global_position = Vector2(610, 300)
	sc.get_node("World/Hasya").global_position = Vector2(740, 300)
	sc.get_node("World/Hasya").set("facing", -1)
	sc.get_node("Camera").call("reset_smoothing")
	await _wait_frames(10)
	await _snap("polish_k2_path.png")

	# 4. EmptyPath (K3): cek far_city pal0 & daun lembut tanpa Sapa muncul acak
	gs.call("set_warmth", 0.45, 0.0)
	await _load_scene("res://scenes/memory_3/EmptyPath.tscn")
	sc = current_scene
	sc.get_node("World/Kuning").global_position = Vector2(580, 298)
	sc.get_node("World/Adwa").global_position = Vector2(640, 300)
	sc.get_node("Camera").call("reset_smoothing")
	await _wait_frames(10)
	await _snap("polish_k3_emptypath.png")

	# 5. FinalPath (K5): cek senja emas & Adwa-Hasya saling berhadapan
	gs.call("set_warmth", 0.96, 0.0)
	await _load_scene("res://scenes/memory_5/FinalPath.tscn")
	sc = current_scene
	sc.get_node("World/Adwa").global_position = Vector2(690, 300)
	sc.get_node("World/Hasya").global_position = Vector2(760, 300)
	sc.get_node("World/Kuning").global_position = Vector2(645, 298)
	sc.get_node("Camera").call("reset_smoothing")
	await _wait_frames(10)
	await _snap("polish_k5_finalpath.png")

	print("CAPTURE_POLISH_DONE")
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
	await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var full := ProjectSettings.globalize_path("res://_pratinjau/" + filename)
	img.save_png(full)
	print("Saved: " + full)
