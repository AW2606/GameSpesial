extends SceneTree
## Uji singkat: tombol gerak tidak boleh "macet" (jalan sendiri).
##   Godot --path . --resolution 1600x720 -s scenes/test/test_stuck.gd -- --mobile
var ok := true

func _check(cond: bool, what: String) -> void:
	print("UJI ", "✔ " if cond else "✘ ", what)
	if not cond:
		ok = false

func _wait(n := 10) -> void:
	for i in n:
		await process_frame

func _touch(idx: int, p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = idx
	e.position = p * (root.size.y / 360.0)
	e.pressed = on
	Input.parse_input_event(e)

func _initialize() -> void:
	await process_frame
	var gs = root.get_node("GameState")
	gs.settings["control_pos"] = {}
	gs.settings["control_scale"] = 1.0
	root.get_node("StoryRunner").set("running", true)
	root.add_child(load("res://scenes/memory_1/Campus.tscn").instantiate())
	await _wait(60)
	var c = root.get_node("Controls")
	var l: Vector2 = c.button_pos("left")
	var r: Vector2 = c.button_pos("right")
	print("kiri ", l, " kanan ", r, " jarak tepi ", r.x - l.x - 2.0 * c._button("left")["r"])
	# 1. spam ketuk kanan lalu jari dilepas di luar tombol
	for i in 6:
		_touch(0, r, true)
		await _wait(2)
		_touch(0, r, false)
		await _wait(1)
	_touch(0, r, true)
	await _wait(5)
	_touch(0, Vector2(320, 200), false)
	await _wait(5)
	_check(not Input.is_action_pressed("move_right"), "lepas di luar tombol → kanan lepas")
	# 2. tahan lama kiri, jari bergeser keluar, lalu dilepas
	_touch(1, l, true)
	await _wait(30)
	_check(Input.is_action_pressed("move_left"), "tahan kiri → jalan")
	var d := InputEventScreenDrag.new()
	d.index = 1
	d.position = Vector2(300, 150) * (root.size.y / 360.0)
	Input.parse_input_event(d)
	await _wait(3)
	_touch(1, Vector2(300, 150), false)
	await _wait(5)
	_check(not Input.is_action_pressed("move_left"), "tahan lama lalu lepas → kiri lepas")
	# 3. tekanan yatim (tanpa jari) dilepas penjaga
	Input.action_press("move_right")
	await _wait(10)
	_check(not Input.is_action_pressed("move_right"), "tekanan tanpa jari dilepas otomatis")
	# 4. aplikasi kehilangan fokus saat ditahan
	_touch(2, r, true)
	await _wait(5)
	c._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	await _wait(5)
	_check(not Input.is_action_pressed("move_right"), "fokus hilang → semua lepas")
	_touch(2, r, false)
	var k = get_first_node_in_group("player")
	if k:
		_check(k.get("_touch_dir") == 0 or k.get("_touch_dir") == null, "Kuning tak menyimpan arah sentuh")
	print("HASIL ", "LULUS" if ok else "GAGAL")
	quit(0 if ok else 1)
