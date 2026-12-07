extends SceneTree
## Pratinjau peta Campus K1 di beberapa posisi kamera.  godot --path . -s scenes/test/preview_campus.gd
func _initialize() -> void:
	await process_frame
	root.get_node("StoryRunner").set("running", true)
	var scn: Node2D = load("res://scenes/memory_1/Campus.tscn").instantiate()
	root.add_child(scn)
	await process_frame
	var k: Node2D = scn.get_node("World/Kuning")
	var a: Node2D = scn.get_node("World/Adwa")
	var out := "C:/Users/ADHITY~1/AppData/Local/Temp/claude/s/646413465163/scratchpad/"
	var i := 0
	for x: float in [900.0, 1600.0, 2300.0]:
		k.global_position = Vector2(x, 280)
		a.global_position.x = x - 40.0
		for f in 90:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out + "campus_%d.png" % i)
		i += 1
	quit()
