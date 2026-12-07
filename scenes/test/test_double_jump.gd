extends SceneTree
## Uji singkat lompat dua kali (aktif sejak Kenangan 1) + animasi salto.
##   Godot --path . --resolution 1280x720 -s scenes/test/test_double_jump.gd
const OUT := "C:/Users/ADHITY~1/AppData/Local/Temp/claude/s/646413465163/scratchpad/dj_%s.png"


func _wait(n := 1) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	await process_frame
	root.get_node("StoryRunner").set("current_memory", "memory_1")
	root.get_node("StoryRunner").set("running", true)
	var scn: Node = load("res://scenes/memory_1/Campus.tscn").instantiate()
	root.add_child(scn)
	await _wait(60)
	var k = get_first_node_in_group("kuning")
	if k == null:
		k = scn.find_child("Kuning", true, false)
	k.control_enabled = true
	print("UJI can_double_jump di memory_1: ", k.can_double_jump())
	Input.action_press("action"); await _wait(2); Input.action_release("action")
	await _wait(14)
	var y1: float = k.global_position.y
	Input.action_press("action"); await _wait(2); Input.action_release("action")
	await _wait(8)
	var rot: float = k.body.rotation
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT % "spin")
	await _wait(20)
	print("UJI y saat lompat kedua: ", y1, " -> ", k.global_position.y, "  rotasi tengah salto: ", snappedf(rot, 0.01))
	await _wait(40)
	print("UJI rotasi kembali 0: ", is_zero_approx(k.body.rotation))
	var lap = load("res://scenes/memory_4/Laptop.tscn").instantiate()
	var lk = lap.find_child("Kuning", true, false)
	print("UJI Laptop tetap mati: ", lk == null or lk.allow_double_jump == false)
	quit()
