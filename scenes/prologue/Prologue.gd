extends MemoryScene
## Pembuka "Setetes Tinta" (GDD 9.0).
## Layar gelap + hujan → meja belajar malam → pulpen menulis sendiri → setetes tinta kuning menjadi Kuning
## → pemain melompat di halaman → masuk ke gambar gerbang → layar judul.

@onready var black: ColorRect = $Overlay/Black
@onready var written: Label = $World/Notebook/Written
@onready var pen: Sprite2D = $World/Pen
@onready var drop: Sprite2D = $World/Drop
@onready var lamp_light: PointLight2D = $World/LampLight
@onready var lamp_glow: Sprite2D = $World/LampGlow
@onready var gate_glow: Sprite2D = $World/Notebook/GateGlow
@onready var gate_zone: TriggerZone = $World/GateZone
@onready var hint: HintGlow = $World/GateHint
@onready var story_ui: StoryUI = $StoryUI

const PEN_REST := Vector2(470, 190)

var _guide: ControlsGuide


func _ready() -> void:
	memory_id = "prologue"
	($Camera as CameraRig).fill_narrow_room = false   # buku harus terlihat utuh; meja dilebarkan di bawah
	super._ready()
	# layar HP lebih lebar dari 640: rentangkan meja supaya tidak terpotong di kiri-kanan
	var vw := get_viewport_rect().size.x
	var desk := $World/Desk as Sprite2D
	if vw > 640.0 and desk:
		desk.scale.x *= vw / 640.0
		desk.position.x -= (vw - 640.0) / 2.0
	StoryRunner.register_handler("note", _write_on_page)
	add_to_group("objective")
	black.visible = true
	black.color.a = 1.0
	written.text = ""
	kuning.visible = false
	kuning.control_enabled = false
	kuning.get_node("Visual/Eyes").visible = false
	drop.visible = false
	gate_glow.modulate.a = 0.0
	lamp_light.energy = 0.0
	lamp_glow.modulate.a = 0.0
	pen.position = PEN_REST
	written.add_theme_font_override("font", UiFonts.HAND)
	written.add_theme_color_override("font_color", Color("#2B3A6B"))
	AudioManager.set_ambience("rain", "res://audio/ambience/rain.ogg", -6.0, 3.0)


# 0.2 — hujan reda, meja muncul, lampu kecil menyala
func do_show_desk(_beat: Dictionary) -> void:
	AudioManager.set_ambience("rain", null, 0.0, 4.0)
	await wait(2.0)                                      # "lalu sunyi"
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(black, "color:a", 0.0, 2.5)
	await wait(1.2)
	# lampu menyala dengan sedikit kedip
	AudioManager.play_sfx(Synth.step("wood", 2), -16.0, 1.4)
	for e in [0.5, 0.15, 0.8, 0.9]:
		lamp_light.energy = e
		lamp_glow.modulate.a = e * 0.45
		await wait(0.08)
	await tw.finished
	black.visible = false
	AudioManager.piano_note(293.66, -12.0)
	await wait(1.2)


# 0.3 — pulpen menulis sendiri di halaman pertama
func _write_on_page(beat: Dictionary) -> void:
	lock()
	var text := str(beat.get("text", ""))
	written.text = text
	written.visible_characters = 0
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(pen, "position", _pen_pos(0), 0.9)
	await tw.finished
	if not is_inside_tree():
		return
	var total := written.get_total_character_count()
	var cps := minf(GameState.text_cps(), 16.0) if GameState.text_cps() > 0.0 else 999.0
	var shown := 0.0
	story_ui._advance_pressed = false
	while shown < total:
		shown += cps * get_process_delta_time()
		var n := mini(int(shown), total)
		if n != written.visible_characters:
			if n % 3 == 0:
				AudioManager.pencil()
			written.visible_characters = n
			pen.position = _pen_pos(n)
		if story_ui._consume_advance():
			break
		if not await wait_frame():
			return
	written.visible_characters = -1
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(pen, "position", Vector2(300, 150), 0.8)
	await back.finished
	if not is_inside_tree():
		return
	await wait(0.6)
	if not is_inside_tree():
		return
	await story_ui.wait_advance()
	if not is_inside_tree():
		return
	unlock()


## Ujung pulpen mengikuti huruf terakhir yang ditulis (perkiraan per baris).
func _pen_pos(chars: int) -> Vector2:
	var font: Font = UiFonts.HAND
	var fs := written.get_theme_font_size("font_size")
	var text := written.text.substr(0, chars)
	var line_w := written.size.x
	var x := 0.0
	var line := 0
	for word in text.split(" "):
		var w := font.get_string_size(word + " ", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if x + w > line_w and x > 0.0:
			line += 1
			x = 0.0
		x += w
	var origin := written.get_global_transform().origin
	var y := (line + 0.8) * font.get_height(fs)
	return origin + Vector2(minf(x, line_w), y) + Vector2(1, -22)


# 0.4 — setetes tinta kuning jatuh, membulat, membuka mata
func do_ink_drop_birth(_beat: Dictionary) -> void:
	lock()
	var land := Vector2(246, 250)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(pen, "position", Vector2(land.x, 150), 1.2)
	await tw.finished
	await wait(0.5)
	drop.visible = true
	drop.position = Vector2(land.x, 196)
	drop.scale = Vector2(0.4, 0.55)
	var fall := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(drop, "position:y", land.y - 2.0, 0.55)
	await fall.finished
	drop.visible = false
	AudioManager.pup()
	# tinta melebar, bergetar, lalu membulat
	kuning.global_position = land
	kuning.visible = true
	var v: Node2D = kuning.get_node("Visual")
	v.scale = Vector2(1.8, 0.25)
	kuning.set_process(false)
	var shape := create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	shape.tween_property(v, "scale", Vector2(0.8, 1.15), 0.7)
	shape.tween_property(v, "scale", Vector2(1.05, 0.95), 0.35).set_trans(Tween.TRANS_SINE)
	shape.tween_property(v, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_SINE)
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(pen, "position", PEN_REST, 1.4)
	await shape.finished
	await wait(0.9)
	var eyes: Node2D = kuning.get_node("Visual/Eyes")
	eyes.visible = true
	eyes.sleepy = true
	await wait(0.5)
	eyes.sleepy = false
	AudioManager.pip()
	await wait(0.4)
	kuning.set_process(true)
	kuning.control_enabled = true
	unlock()
	_guide = ControlsGuide.show_for(kuning)   # panduan kontrol pertama: jalan, lompat, 2×, tahan


# 0.5 — bermain sebentar, lalu gambar gerbang berkilau dan Kuning masuk ke dalamnya
func do_enter_page(_beat: Dictionary) -> void:
	await wait(3.5)
	var tw := create_tween().set_loops()
	tw.tween_property(gate_glow, "modulate:a", 0.55, 1.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(gate_glow, "modulate:a", 0.25, 1.4).set_trans(Tween.TRANS_SINE)
	AudioManager.chime(1174.66)
	hint.activate()
	objective("Masuk ke halaman yang bercahaya", "Berjalan ({gerak}) ke gerbang cahaya")
	await gate_zone.wait_enter()
	objective_done()
	hint.deactivate()
	if is_instance_valid(_guide):
		_guide.close()
	lock()
	kuning.emote("!")
	AudioManager.chime(1479.98)
	await wait(0.6)
	tw.kill()
	var t2 := create_tween()
	t2.tween_property(gate_glow, "modulate:a", 1.0, 0.8)
	camera.focus_on(gate_zone.global_position + Vector2(0, -24), 2.6, 2.0)
	var v: Node2D = kuning.get_node("Visual")
	var shrink := create_tween().set_trans(Tween.TRANS_SINE)
	shrink.tween_property(v, "scale", Vector2(0.2, 0.2), 1.6).set_delay(0.4)
	await wait(1.6)
	unlock()


func debug_complete() -> void:
	if kuning.control_enabled:
		kuning.global_position = gate_zone.global_position
