extends SceneTree
## Pratinjau cepat sebuah scene di beberapa titik.  godot --path . -s scenes/test/preview_scene.gd -- <res path> <x,y;x,y;...> <nama>
func _initialize() -> void:
	await process_frame
	root.get_node("StoryRunner").set("running", true)
	var args := OS.get_cmdline_user_args()
	var scn: Node2D = load(args[0]).instantiate()
	root.add_child(scn)
	await process_frame
	var k: Node2D = scn.get_node("World/Kuning")
	var out := "C:/Users/ADHITY~1/AppData/Local/Temp/claude/s/646413465163/scratchpad/"
	var i := 0
	for p in args[1].split(";"):
		var v := p.split(",")
		k.global_position = Vector2(float(v[0]), float(v[1]))
		if v.size() > 2:
			var cam: Node = scn.get_node("Camera")
			cam.call("set_room_limits", Rect2(float(v[2]), 0, 640, 360))
		for f in 60:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out + "%s_%d.png" % [args[2], i])
		i += 1
	quit()
