extends SceneTree
## Uji singkat lipat petunjuk: dilipat saat bergerak, dibuka lagi bila tugas tidak maju 12 dtk (walau terus
## bergerak), tetap terbuka sesudahnya; tahap baru → petunjuk baru tampil.
##   Godot --path . --resolution 1600x720 -s scenes/test/test_hint_visible.gd   (mode keyboard: di mode HP penjaga tombol melepas tekanan tanpa jari)
var ok := true
var ui

func _check(cond: bool, what: String) -> void:
	print("UJI ", "✔ " if cond else "✘ ", what)
	if not cond:
		ok = false

func _move(sec: float) -> void:
	var t := 0.0
	while t < sec:
		Input.action_press("move_right")
		await process_frame
		t += root.get_process_delta_time()
	Input.action_release("move_right")

func _shown() -> bool:
	return ui._goal_hint != null and is_instance_valid(ui._goal_hint)

func _initialize() -> void:
	await process_frame
	Engine.time_scale = 4.0
	root.get_node("StoryRunner").set("running", true)
	var scn: Node = load("res://scenes/memory_1/Campus.tscn").instantiate()
	root.add_child(scn)
	for i in 30:
		await process_frame
	ui = get_first_node_in_group("story_ui")
	ui.set_objective("Antar Adwa ke asrama TB2", false, "Ikuti Adwa ke kanan menuju asrama TB2")
	await _move(10.0)
	_check(not _shown(), "bergerak 10 dtk → petunjuk dilipat")
	await _move(3.0)
	_check(_shown(), "tugas tidak maju 12+ dtk → petunjuk muncul lagi (walau terus bergerak)")
	await _move(12.0)
	_check(_shown(), "sesudah muncul karena macet → tetap terbuka")
	scn.task_hint("Papan arahnya terbalik! Lompat ({lompat}) di bawahnya dan sundul sampai menunjuk TB2")
	await _move(1.0)
	_check(_shown() and "sundul" in ui._goal_hint.text, "tahap baru → petunjuk papan arah tampil")
	await _move(10.0)
	_check(not _shown(), "tahap baru juga dilipat lagi saat bergerak")
	ui.task_progress()
	await _move(8.0)
	_check(not _shown(), "ada kemajuan → hitungan macet diulang (belum muncul)")
	await _move(5.0)
	_check(_shown(), "macet lagi 12 dtk → muncul")
	Engine.time_scale = 1.0
	print("HASIL ", "LULUS" if ok else "GAGAL")
	quit(0 if ok else 1)
