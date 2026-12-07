extends SceneTree
## Pratinjau Kuning: berbagai ekspresi pada ukuran besar. Jalankan: godot --path . -s scenes/test/preview_kuning.gd
func _initialize() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#3A3A6A")
	bg.size = Vector2(640, 360)
	root.add_child(bg)
	var exprs := ["normal", "happy", "surprised", "sad", "sleepy"]
	for i in exprs.size():
		var holder := Node2D.new()
		holder.position = Vector2(70 + i * 120, 150)
		holder.scale = Vector2(4, 4)
		root.add_child(holder)
		var body := KuningArt.new()
		holder.add_child(body)
		var face := KuningEyes.new()
		face.expression = exprs[i]
		holder.add_child(face)
	for i in 4:
		var h2 := Node2D.new()
		h2.position = Vector2(200 + i * 70, 300)
		h2.scale = Vector2(2, 2)
		root.add_child(h2)
		var b2 := KuningArt.new()
		b2.step_phase = i * 0.25
		b2.tuft_sway = -0.8 + i * 0.5
		h2.add_child(b2)
		var f2 := KuningEyes.new()
		f2.look = Vector2(1 - i, 0)
		h2.add_child(f2)
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("C:/Users/ADHITY~1/AppData/Local/Temp/claude/s/646413465163/scratchpad/kuning_preview.png")
	quit()
