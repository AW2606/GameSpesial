extends SceneTree
## Pratinjau tokoh vektor. godot --path . -s scenes/test/preview_figures.gd
func _initialize() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#E9B48A")
	bg.size = Vector2(640, 360)
	root.add_child(bg)
	var ground := ColorRect.new()
	ground.color = Color("#5A4A6A")
	ground.position = Vector2(0, 250)
	ground.size = Vector2(640, 110)
	root.add_child(ground)
	var defs := [["adwa", "idle", ""], ["adwa", "walk", ""], ["hasya", "walk", "books"], ["hasya", "idle", "books"],
		["man", "walk", ""], ["ibu", "idle", ""], ["adik", "walk", ""], ["adwa", "sit", "laptop"], ["adwa", "walkphone", ""], ["adwa", "idle", "suitcase"]]
	var figs := []
	for i in defs.size():
		var f := Figure.new()
		f.kind = defs[i][0]
		f.start_animation = defs[i][1]
		f.holding = defs[i][2]
		f.height = 62.0 if f.kind != "adik" else 46.0
		f.position = Vector2(40 + i * 62, 250)
		if f.kind == "hasya":
			f.rim_color = Color("#F5A9C0")
			f.aura = true
		root.add_child(f)
		figs.append(f)
	for k in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("C:/Users/ADHITY~1/AppData/Local/Temp/claude/s/646413465163/scratchpad/figures_preview.png")
	quit()
