extends SceneTree
## Uji singkat dash (arah 2× beruntun) + sinar petunjuk yang disebut tujuan.
##   Godot --path . --resolution 1280x720 -s scenes/test/test_dash.gd
const OUT := "C:/Users/ADHITY~1/AppData/Local/Temp/claude/s/646413465163/scratchpad/dash_%s.png"


func _wait(n := 1) -> void:
	for i in n:
		await physics_frame


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT % n)


func _tap(a: String, hold := 3) -> void:
	Input.action_press(a)
	await _wait(hold)
	Input.action_release(a)


func _initialize() -> void:
	await process_frame
	root.get_node("StoryRunner").set("running", true)
	var scn: Node = load("res://scenes/memory_1/Campus.tscn").instantiate()
	root.add_child(scn)
	current_scene = scn
	await _wait(60)
	var k = get_first_node_in_group("player")
	var x0: float = k.global_position.x
	await _tap("move_right")
	await _wait(10)
	var walk: float = k.global_position.x - x0
	x0 = k.global_position.x
	await _wait(30)
	var x1: float = k.global_position.x
	await _tap("move_right", 2)
	await _wait(2)
	await _tap("move_right", 2)
	await _wait(4)
	await _shot("dash")
	await _wait(10)
	print("UJI geser ketuk biasa: ", snappedf(walk, 0.1), "  dash: ", snappedf(k.global_position.x - x1, 0.1))
	# sinar pintu kelas
	var cls: Node = load("res://scenes/memory_2/Classroom.tscn").instantiate()
	scn.queue_free()
	root.add_child(cls)
	current_scene = cls
	await _wait(30)
	root.get_node("GameState").objective = "Keluar dari kelas"
	root.get_node("GameState").objective_hint = "Berjalan ke pintu kelas yang bersinar"
	cls.door_hint.activate()
	await _wait(120)
	await _shot("door")
	quit()
