extends SceneTree
## Uji tombol Back HP + pengatur tombol sentuh.
##   Godot --path . --resolution 1600x720 -s scenes/test/test_controls.gd -- --mobile
const OUT := "C:/Users/ADHITY~1/AppData/Local/Temp/claude/s/646413465163/scratchpad/ctl_%s.png"

var ok := true


func _check(cond: bool, what: String) -> void:
	print("UJI ", "✔ " if cond else "✘ ", what)
	if not cond:
		ok = false


func _wait(n := 20) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT % name)


func _touch(idx: int, pos_canvas: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = pos_canvas * _k()
	e.pressed = pressed
	Input.parse_input_event(e)


func _drag(idx: int, pos_canvas: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = idx
	e.position = pos_canvas * _k()
	Input.parse_input_event(e)


func _k() -> float:
	return root.size.y / 360.0


func _initialize() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.settings["control_pos"] = {}
	gs.settings["control_scale"] = 1.0
	root.get_node("StoryRunner").set("running", true)
	var scn: Node = load("res://scenes/memory_1/Campus.tscn").instantiate()
	root.add_child(scn)
	await _wait(60)
	var controls = root.get_node("Controls")
	var menu = get_first_node_in_group("notebook_menu")
	_check(menu != null, "menu buku terdaftar untuk tombol Back")
	var jump0: Vector2 = controls.button_pos("jump")

	# 1. tombol Back membuka & menutup menu
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait()
	_check(menu.is_open and paused, "Back membuka menu (game dijeda)")
	await _shot("1_menu")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait()
	_check(not menu.is_open and not paused, "Back lagi menutup menu")

	# 2. pengaturan
	menu.open("pengaturan")
	await _wait()
	_check(menu._scale_slider != null, "bagian 'Tombol sentuh' ada di Pengaturan")
	await _shot("2_pengaturan")

	# 3. atur posisi: geser tombol lompat ke kiri-atas, perbesar
	menu._edit_controls()
	await _wait()
	_check(controls.editing and not menu._root.visible, "mode atur tombol terbuka")
	_touch(3, jump0, true)
	await _wait(3)
	for i in 10:
		_drag(3, jump0.lerp(jump0 + Vector2(-90, -50), (i + 1) / 10.0))
		await _wait(2)
	_touch(3, jump0 + Vector2(-90, -50), false)
	await _wait(5)
	controls._edit_slider.value = 1.4
	await _wait(5)
	await _shot("3_atur")
	var moved: Vector2 = controls.button_pos("jump")
	_check(moved.distance_to(jump0 + Vector2(-90, -50)) < 3.0, "tombol lompat ikut digeser jari (%s → %s)" % [jump0, moved])
	_check(absf(float(controls._button("jump")["r"]) - controls.R_JUMP * 1.4) < 0.1, "ukuran tombol membesar")

	# 4. Back saat mengatur = selesai, kembali ke menu, tersimpan
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait()
	_check(not controls.editing and menu._root.visible, "Back menutup pengatur dan kembali ke menu")
	var saved: Dictionary = gs.settings.get("control_pos", {})
	_check(saved.has("jump") and absf(float(gs.settings["control_scale"]) - 1.4) < 0.01, "posisi & ukuran tersimpan")
	_check(absf(menu._scale_slider.value - 1.4) < 0.01, "slider di Pengaturan ikut berubah")
	menu.close()
	await _wait(40)
	_check(controls.button_pos("jump").distance_to(moved) < 3.0, "posisi baru dipakai saat bermain")
	await _shot("4_main")

	# 5. kembalikan semula
	controls.reset_layout()
	await _wait()
	_check(controls.button_pos("jump").distance_to(jump0) < 1.0, "Kembalikan semula memulihkan posisi bawaan")
	print("UJI SELESAI: ", "LULUS" if ok else "GAGAL")
	quit()
