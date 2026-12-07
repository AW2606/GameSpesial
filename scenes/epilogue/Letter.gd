extends MemoryScene
## Penutup · "Untuk Hasya" (GDD 9.6 langkah 1–3; novel Bab 21).
## Langit keemasan, lalu meja belajar. Buku catatan tertutup; Kuning duduk di atas sampulnya.
## Surat terbuka, baris demi baris dalam tulisan tangan (baris-baris di epilogue.json, persis).
## Lalu kertas-kertas kecil terbang dan berubah menjadi kunang-kunang kuning. Kuning melambai.

const PAPER_SHADER := preload("res://shaders/paper.gdshader")

@onready var ui: StoryUI = $StoryUI
@onready var notebook: StaticBody2D = $World/NotebookTop

var _layer: CanvasLayer
var _paper: ColorRect
var _fast := false


func _ready() -> void:
	super._ready()
	kuning.sit_down()


func do_desk_cover(_beat: Dictionary) -> void:
	lock()
	# turun dari langit keemasan ke meja belajar
	camera.limit_top = -420
	camera.global_position = Vector2(400, -160)
	camera.reset_smoothing()
	await camera.focus_on(Vector2(400, -160), 1.0, 0.05)
	await wait(1.2)
	await camera.focus_on(Vector2(412, 236), 2.2, 5.0)
	kuning.sit_down()
	await wait(1.4)
	unlock()


func do_letter(beat: Dictionary) -> void:
	lock()
	_build_paper()
	var lines: Array = beat.get("lines", [])
	var box: VBoxContainer = _paper.get_node("Lines")
	for k in lines.size():
		var text := str(lines[k])
		var l := Label.new()
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(box.size.x, 0)
		l.add_theme_font_override("font", UiFonts.HAND)
		l.add_theme_font_size_override("font_size", UiFonts.size(17))
		l.add_theme_color_override("font_color", UiFonts.INK)
		l.add_theme_constant_override("line_spacing", -4)
		if k == lines.size() - 1:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT     # tanda tangan
		box.add_child(l)
		await ui._typewrite(l, text, true)
		await wait(0.25)
		await ui.wait_advance()
	await wait(0.4)
	var tw := create_tween()
	tw.tween_property(_paper, "modulate:a", 0.0, 1.4)
	await tw.finished
	_layer.queue_free()
	unlock()


func _build_paper() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 30
	add_child(_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.04, 0.1, 0.0)
	dim.size = Vector2(640, 360)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(dim)
	create_tween().tween_property(dim, "color:a", 0.45, 1.0)
	_paper = ColorRect.new()
	_paper.size = Vector2(440, 330)
	_paper.position = Vector2(100, 15)
	var mat := ShaderMaterial.new()
	mat.shader = PAPER_SHADER
	mat.set_shader_parameter("size_px", _paper.size)
	mat.set_shader_parameter("line_spacing_px", 19.0)
	_paper.material = mat
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_paper)
	var box := VBoxContainer.new()
	box.name = "Lines"
	box.position = Vector2(34, 16)
	box.size = Vector2(380, 300)
	box.add_theme_constant_override("separation", 2)
	_paper.add_child(box)
	_paper.modulate.a = 0.0
	_paper.pivot_offset = _paper.size / 2.0
	_paper.scale = Vector2(0.96, 0.96)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_paper, "modulate:a", 1.0, 0.8)
	tw.tween_property(_paper, "scale", Vector2.ONE, 0.8)
	AudioManager.page_flip()


## Kertas-kertas kecil terbang dari buku catatan, lalu menjadi kunang-kunang kuning.
func do_fireflies(_beat: Dictionary) -> void:
	lock()
	camera.focus_on(Vector2(412, 214), 1.6, 3.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 812
	var origin := notebook.global_position + Vector2(0, -2)
	for i in 22:
		_paper_to_firefly(origin + Vector2(rng.randf_range(-18, 18), 0), rng)
		if i % 3 == 0:
			AudioManager.page_flip()
		await wait(0.12)
	await wait(2.2)
	await kuning.wave()
	await wait(2.0)
	unlock()


func _paper_to_firefly(from: Vector2, rng: RandomNumberGenerator) -> void:
	var p := Sprite2D.new()
	p.texture = preload("res://art/fx/paper_bit.png")
	p.global_position = from
	p.rotation = rng.randf_range(-1.0, 1.0)
	$World.add_child(p)
	var up := from + Vector2(rng.randf_range(-120, 120), rng.randf_range(-130, -60))
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "global_position", up, rng.randf_range(1.6, 2.4))
	tw.parallel().tween_property(p, "rotation", p.rotation + rng.randf_range(-3.0, 3.0), 2.0)
	tw.tween_callback(func(): _become_firefly(p, rng.randf()))


func _become_firefly(p: Sprite2D, seed_f: float) -> void:
	var pos := p.global_position
	p.queue_free()
	var fly := Node2D.new()
	fly.global_position = pos
	$World.add_child(fly)
	var halo := Sprite2D.new()
	halo.texture = preload("res://art/fx/glow.png")
	halo.scale = Vector2(0.2, 0.2)
	halo.modulate = Color(1, 0.84, 0.3, 0.55)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.material = add
	fly.add_child(halo)
	var core := Sprite2D.new()
	core.texture = preload("res://art/fx/dot.png")
	core.scale = Vector2(0.45, 0.45)
	core.modulate = Color(1, 0.92, 0.55)
	fly.add_child(core)
	fly.scale = Vector2(0.2, 0.2)
	create_tween().tween_property(fly, "scale", Vector2.ONE, 0.5)
	# melayang pelan
	var tw := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	var a := pos + Vector2(10.0 * cos(seed_f * TAU), -8.0 - 6.0 * seed_f)
	var b := pos + Vector2(-8.0 * sin(seed_f * TAU), 6.0)
	tw.tween_property(fly, "global_position", a, 2.0 + seed_f)
	tw.tween_property(fly, "global_position", b, 2.4 + seed_f)
	tw.bind_node(fly)
	if not GameState.reduce_motion():
		var blink := create_tween().set_loops()
		blink.tween_property(halo, "modulate:a", 0.25, 0.9 + seed_f)
		blink.tween_property(halo, "modulate:a", 0.6, 0.9 + seed_f)
		blink.bind_node(halo)


func debug_complete() -> void:
	_fast = true
