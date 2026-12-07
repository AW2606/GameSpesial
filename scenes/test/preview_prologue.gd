extends SceneTree
## Pratinjau buku prolog tanpa tirai hitam.  -- <nama> [--mobile-art]
func _initialize() -> void:
	await process_frame
	root.get_node("StoryRunner").set("running", true)
	var scn: Node = load("res://scenes/prologue/Prologue.tscn").instantiate()
	root.add_child(scn)
	for f in 120:
		await process_frame
		var b := scn.get_node_or_null("Overlay/Black")
		if b: b.visible = false
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("C:/Users/ADHITY~1/AppData/Local/Temp/claude/s/646413465163/scratchpad/%s.png" % OS.get_cmdline_user_args()[0])
	quit()
