extends Control
## Surat dedikasi interaktif di akhir penutup / menu utama (Hadiah untuk Hasya).
## Berisi amplop krem dengan segel lilin kuning yang bisa diketuk/diklik/tekan Spasi untuk dibuka.

var _opened := false
var _advance := false
var _can_open := false
var _seal: PanelContainer
var _env_panel: Control
var _flap: Polygon2D
var _prompt: Label
var _letter_page: JournalPage


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("advance") or event.is_action_pressed("action"):
		if not _opened and _can_open:
			_open_envelope()
		elif _opened:
			_advance = true
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventScreenTouch and event.pressed) \
		or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if not tap:
		return
	if not _opened and _can_open:
		_open_envelope()
	elif _opened:
		_advance = true


func _open_envelope() -> void:
	if _opened:
		return
	_opened = true


func present(_ui: Node = null) -> void:
	_opened = false
	_advance = false
	_can_open = false
	modulate.a = 0.0

	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.06, 0.14, 0.86)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	# taburan bintang kuning kecil di latar
	var rng := RandomNumberGenerator.new()
	rng.seed = 812
	for i in 36:
		var dot := ColorRect.new()
		dot.size = Vector2(2, 2)
		dot.position = Vector2(rng.randf_range(-120.0, 760.0), rng.randf_range(18.0, 342.0))
		dot.color = Color(1.0, 0.9, 0.58, rng.randf_range(0.18, 0.55))
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.add_child(dot)

	# --- Amplop krem 280x172
	_env_panel = Control.new()
	_env_panel.size = Vector2(280.0, 172.0)
	_env_panel.position = Vector2(180.0, 96.0)
	_env_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_env_panel)

	var body := Panel.new()
	body.size = _env_panel.size
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color("#F5ECD8")
	bsb.border_color = Color("#D6C3A0")
	bsb.set_border_width_all(2)
	bsb.set_corner_radius_all(8)
	bsb.shadow_color = Color(0.02, 0.02, 0.06, 0.55)
	bsb.shadow_size = 12
	bsb.shadow_offset = Vector2(0, 5)
	body.add_theme_stylebox_override("panel", bsb)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_env_panel.add_child(body)

	# garis lipatan bawah halus
	var fold := Line2D.new()
	fold.points = PackedVector2Array([Vector2(6, 166), Vector2(140, 86), Vector2(274, 166)])
	fold.width = 1.4
	fold.default_color = Color("#DECDB0")
	fold.antialiased = true
	_env_panel.add_child(fold)

	# tutup atas amplop (flap)
	_flap = Polygon2D.new()
	_flap.polygon = PackedVector2Array([Vector2(4, 4), Vector2(276, 4), Vector2(140, 102)])
	_flap.color = Color("#EDE0C7")
	_flap.position = Vector2.ZERO
	_env_panel.add_child(_flap)

	var to_lbl := Label.new()
	to_lbl.text = "Untuk " + GameConfig.CREDIT_FOR
	to_lbl.add_theme_font_override("font", UiFonts.HAND)
	to_lbl.add_theme_font_size_override("font_size", UiFonts.size(18))
	to_lbl.add_theme_color_override("font_color", Color("#6A5878"))
	to_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	to_lbl.position = Vector2(20, 126)
	to_lbl.size = Vector2(240, 28)
	_env_panel.add_child(to_lbl)

	# Segel lilin kuning keemasan
	_seal = PanelContainer.new()
	_seal.custom_minimum_size = Vector2(44, 44)
	_seal.size = Vector2(44, 44)
	_seal.position = Vector2(118, 76)
	_seal.pivot_offset = Vector2(22, 22)
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color("#F5C443")
	ssb.border_color = Color("#FFF4C8")
	ssb.set_border_width_all(2)
	ssb.set_corner_radius_all(22)
	ssb.shadow_color = Color(0.45, 0.3, 0.0, 0.35)
	ssb.shadow_size = 5
	_seal.add_theme_stylebox_override("panel", ssb)
	var slbl := Label.new()
	slbl.text = "✦"
	slbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	slbl.add_theme_font_override("font", UiFonts.UI)
	slbl.add_theme_font_size_override("font_size", 18)
	slbl.add_theme_color_override("font_color", Color("#4B3510"))
	_seal.add_child(slbl)
	_seal.gui_input.connect(func(ev: InputEvent):
		if _can_open and ((ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed)):
			_open_envelope())
	_env_panel.add_child(_seal)

	_prompt = Label.new()
	_prompt.text = "Ketuk segel kuning atau tekan Spasi untuk membuka"
	_prompt.add_theme_font_override("font", UiFonts.UI)
	_prompt.add_theme_font_size_override("font_size", UiFonts.size(11))
	_prompt.add_theme_color_override("font_color", Color("#F7EEDC", 0.85))
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.position = Vector2(40, 290)
	_prompt.size = Vector2(560, 24)
	add_child(_prompt)

	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "modulate:a", 1.0, 0.8)
	tw.tween_property(_env_panel, "position:y", 92.0, 0.9).from(116.0)
	await tw.finished
	if not is_inside_tree():
		return

	var t_guard := get_tree()
	if t_guard == null:
		return
	await t_guard.create_timer(0.55).timeout
	if not is_inside_tree():
		return
	_can_open = true

	var pulse := create_tween().set_loops()
	pulse.tween_property(_seal, "scale", Vector2(1.08, 1.08), 0.7).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_seal, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_SINE)

	while not _opened:
		var tr := get_tree()
		if tr == null or not is_inside_tree():
			pulse.kill()
			return
		await tr.process_frame
		if not is_inside_tree():
			pulse.kill()
			return
	pulse.kill()

	AudioManager.page_flip()
	AudioManager.chime(1174.66)
	AudioManager.haptic(40)
	Fx.burst(_env_panel, Vector2(140, 96), Color("#FFE27A"), 14)

	# animasi buka amplop & surat meluncur keluar
	var open_tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	open_tw.tween_property(_seal, "modulate:a", 0.0, 0.28)
	open_tw.tween_property(_prompt, "modulate:a", 0.0, 0.25)
	open_tw.tween_property(_flap, "scale:y", -0.65, 0.45)
	open_tw.tween_property(_env_panel, "modulate:a", 0.25, 0.65).set_delay(0.25)
	await open_tw.finished
	if not is_inside_tree():
		return

	_build_letter_page()
	var ltw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	ltw.tween_property(_letter_page, "modulate:a", 1.0, 0.45)
	ltw.tween_property(_letter_page, "position:y", 38.0, 0.65).from(124.0)
	ltw.tween_property(_letter_page, "rotation_degrees", -0.6, 0.65).from(2.4)
	await ltw.finished
	if not is_inside_tree():
		return

	_prompt.text = "Ketuk layar atau tekan Spasi untuk menutup"
	create_tween().tween_property(_prompt, "modulate:a", 0.8, 0.6)
	_prompt.position = Vector2(40, 326)

	var tr2 := get_tree()
	if tr2 == null:
		return
	await tr2.create_timer(1.4).timeout
	if not is_inside_tree():
		return
	_advance = false
	while not _advance:
		var tr3 := get_tree()
		if tr3 == null or not is_inside_tree():
			return
		await tr3.process_frame
		if not is_inside_tree():
			return

	AudioManager.pip()
	var out := create_tween()
	out.tween_property(self, "modulate:a", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	await out.finished


func _build_letter_page() -> void:
	_letter_page = JournalPage.new()
	_letter_page.setup(Vector2(476.0, 274.0), {
		"seed": 1208,
		"line_spacing": 22.0,
		"line_top": 52.0,
		"margin": 34.0,
		"tapes": 2,
		"doodle": "flower",
		"torn": false,
	})
	_letter_page.position = Vector2(82.0, 38.0)
	_letter_page.modulate.a = 0.0
	add_child(_letter_page)

	var vb := VBoxContainer.new()
	vb.position = Vector2(44.0, 16.0)
	vb.size = Vector2(402.0, 244.0)
	vb.add_theme_constant_override("separation", 6)
	_letter_page.content.add_child(vb)

	var title_lbl := Label.new()
	title_lbl.text = GameConfig.DEDICATION_TITLE
	title_lbl.add_theme_font_override("font", UiFonts.HAND)
	title_lbl.add_theme_font_size_override("font_size", UiFonts.size(21))
	title_lbl.add_theme_color_override("font_color", Color("#9E5372"))
	vb.add_child(title_lbl)

	for ln in GameConfig.DEDICATION_LINES:
		var l := Label.new()
		l.text = ln
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_override("font", UiFonts.HAND)
		l.add_theme_font_size_override("font_size", UiFonts.size(16))
		l.add_theme_color_override("font_color", UiFonts.INK)
		l.add_theme_constant_override("line_spacing", -2)
		vb.add_child(l)

	var sign_lbl := Label.new()
	sign_lbl.text = GameConfig.DEDICATION_SIGN % [GameConfig.CREDIT_STORY, GameConfig.CREDIT_DATE]
	sign_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sign_lbl.add_theme_font_override("font", UiFonts.HAND)
	sign_lbl.add_theme_font_size_override("font_size", UiFonts.size(16))
	sign_lbl.add_theme_color_override("font_color", Color("#B56D34"))
	vb.add_child(sign_lbl)

	var stats := Label.new()
	var n_cnt := GameState.notes_found.size()
	var i_cnt := GameState.items_found.size()
	var full := "  ·  ★ Semua tersimpan" if (n_cnt >= 12 and i_cnt >= 10) else ""
	stats.text = "Catatan: %d/12  ·  Benda kuning: %d/10%s" % [n_cnt, i_cnt, full]
	stats.add_theme_font_override("font", UiFonts.CHAT)
	stats.add_theme_font_size_override("font_size", UiFonts.size(10))
	stats.add_theme_color_override("font_color", Color("#6B5F88"))
	vb.add_child(stats)
