class_name PhoneCallOverlay
extends CanvasLayer
## Antarmuka panggilan telepon interaktif (berdering → geser untuk jawab → panggilan aktif → tutup).
## Mendukung seret mouse/sentuhan pada bilah "Geser untuk jawab", ketuk ikon, serta tombol Spasi/Enter/E
## agar tetap ramah aksesibilitas dan lolos PlayTest otomatis tanpa kebuntuan.

signal answered

const CARD_SIZE := Vector2(146, 224)
const TRACK_W := 122.0
const KNOB_D := 24.0

var _vw_fn: Callable
var _root: Control
var _card: PanelContainer
var _avatar_glow: Panel
var _caller_lbl: Label
var _status_lbl: Label
var _track: Panel
var _track_hint: Label
var _knob: Panel
var _pill: PanelContainer
var _pill_dot: Panel
var _pill_lbl: Label
var _pill_bars: Array[ColorRect] = []

var _ringing := false
var _answered := false
var _active := false
var _dragging := false
var _drag_off_x := 0.0
var _knob_x := 2.0
var _call_elapsed := 0.0
var _ring_cd := 0.0
var _pulse_t := 0.0
var _ring_base_pos := Vector2.ZERO


func _ready() -> void:
	layer = 72
	add_to_group("phone_overlay")
	add_to_group("screen_fit_skip")
	if get_tree():
		get_tree().root.size_changed.connect(_reposition)
	_build_ui()


func _exit_tree() -> void:
	_ringing = false
	_active = false
	_dragging = false
	if get_tree() and get_tree().root.size_changed.is_connected(_reposition):
		get_tree().root.size_changed.disconnect(_reposition)
	if not _answered:
		_answered = true
		answered.emit()


func _reposition() -> void:
	var vw := _vw()
	var card_x := clampf(vw - CARD_SIZE.x - 22.0, 12.0, maxf(12.0, vw - CARD_SIZE.x - 22.0))
	var card_y := clampf(360.0 - CARD_SIZE.y - 16.0, 12.0, maxf(12.0, 360.0 - CARD_SIZE.y - 12.0))
	_ring_base_pos = Vector2(card_x, card_y)
	if is_instance_valid(_card) and _card.visible:
		_card.position = _ring_base_pos
	if is_instance_valid(_pill) and _pill.visible:
		_pill.reset_size()
		var pw := _pill.size.x
		var px := clampf(vw - pw - 22.0, 12.0, maxf(12.0, vw - pw - 22.0))
		_pill.position = Vector2(px, 44.0)


func _vw() -> float:
	if _vw_fn.is_valid():
		return float(_vw_fn.call())
	var r := get_viewport()
	return r.get_visible_rect().size.x if r else 640.0


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# --- Kartu Ponsel Panggilan Masuk (pojok kanan bawah)
	_card = PanelContainer.new()
	_card.custom_minimum_size = CARD_SIZE
	_card.size = CARD_SIZE
	_card.visible = false
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color("#1A1932")
	csb.border_color = Color("#635D94")
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(18)
	csb.shadow_color = Color(0.03, 0.03, 0.08, 0.55)
	csb.shadow_size = 8
	csb.shadow_offset = Vector2(0, 3)
	csb.content_margin_left = 10
	csb.content_margin_right = 10
	csb.content_margin_top = 10
	csb.content_margin_bottom = 12
	_card.add_theme_stylebox_override("panel", csb)
	_root.add_child(_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(vb)

	# Poni atas kecil ponsel
	var notch := Panel.new()
	notch.custom_minimum_size = Vector2(38, 4)
	notch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var nsb := StyleBoxFlat.new()
	nsb.bg_color = Color("#343258")
	nsb.set_corner_radius_all(2)
	notch.add_theme_stylebox_override("panel", nsb)
	notch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(notch)

	# Avatar berdenyut
	var av_wrap := Control.new()
	av_wrap.custom_minimum_size = Vector2(64, 64)
	av_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	av_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(av_wrap)

	_avatar_glow = Panel.new()
	_avatar_glow.position = Vector2(6, 6)
	_avatar_glow.size = Vector2(52, 52)
	_avatar_glow.pivot_offset = Vector2(26, 26)
	var agsb := StyleBoxFlat.new()
	agsb.bg_color = Color(0.95, 0.82, 0.45, 0.25)
	agsb.set_corner_radius_all(26)
	_avatar_glow.add_theme_stylebox_override("panel", agsb)
	_avatar_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av_wrap.add_child(_avatar_glow)

	var av := Panel.new()
	av.position = Vector2(12, 12)
	av.size = Vector2(40, 40)
	var avsb := StyleBoxFlat.new()
	avsb.bg_color = Color("#F5DF9D")
	avsb.border_color = Color("#FFF6E4")
	avsb.set_border_width_all(2)
	avsb.set_corner_radius_all(20)
	av.add_theme_stylebox_override("panel", avsb)
	av.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av_wrap.add_child(av)

	var av_ico := Label.new()
	av_ico.text = "☎"
	av_ico.set_anchors_preset(Control.PRESET_FULL_RECT)
	av_ico.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	av_ico.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	av_ico.add_theme_font_size_override("font_size", 19)
	av_ico.add_theme_color_override("font_color", Color("#3C3456"))
	av_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av.add_child(av_ico)

	_caller_lbl = Label.new()
	_caller_lbl.text = "Ibu"
	_caller_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caller_lbl.add_theme_font_override("font", UiFonts.CHAT_BOLD)
	_caller_lbl.add_theme_font_size_override("font_size", UiFonts.size(16))
	_caller_lbl.add_theme_color_override("font_color", UiFonts.CREAM)
	_caller_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_caller_lbl)

	_status_lbl = Label.new()
	_status_lbl.text = "Panggilan masuk..."
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_override("font", UiFonts.UI)
	_status_lbl.add_theme_font_size_override("font_size", UiFonts.size(11))
	_status_lbl.add_theme_color_override("font_color", Color("#C9C2E6"))
	_status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_status_lbl)

	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 6)
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(sp)

	# Bilah "Geser untuk jawab"
	_track = Panel.new()
	_track.custom_minimum_size = Vector2(TRACK_W, 28)
	_track.size = Vector2(TRACK_W, 28)
	_track.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color("#2B2A4C")
	tsb.border_color = Color("#58A87A")
	tsb.set_border_width_all(1)
	tsb.set_corner_radius_all(14)
	_track.add_theme_stylebox_override("panel", tsb)
	_track.mouse_filter = Control.MOUSE_FILTER_STOP
	_track.gui_input.connect(_on_track_input)
	vb.add_child(_track)

	_track_hint = Label.new()
	_track_hint.text = "Geser jawab →"
	_track_hint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_track_hint.offset_left = 24.0
	_track_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_track_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_track_hint.add_theme_font_override("font", UiFonts.UI)
	_track_hint.add_theme_font_size_override("font_size", 10)
	_track_hint.add_theme_color_override("font_color", Color("#B9E3C6"))
	_track_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.add_child(_track_hint)

	_knob = Panel.new()
	_knob.position = Vector2(2, 2)
	_knob.size = Vector2(KNOB_D, KNOB_D)
	var ksb := StyleBoxFlat.new()
	ksb.bg_color = Color("#58B87E")
	ksb.border_color = Color("#E8FFE9")
	ksb.set_border_width_all(1)
	ksb.set_corner_radius_all(12)
	_knob.add_theme_stylebox_override("panel", ksb)
	_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.add_child(_knob)

	var kico := Label.new()
	kico.text = "☎"
	kico.set_anchors_preset(Control.PRESET_FULL_RECT)
	kico.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kico.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kico.add_theme_font_size_override("font_size", 12)
	kico.add_theme_color_override("font_color", Color("#10291A"))
	kico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_knob.add_child(kico)

	# --- Kapsul status panggilan aktif (pojok kanan atas di bawah ikon buku)
	_pill = PanelContainer.new()
	_pill.visible = false
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.11, 0.11, 0.22, 0.90)
	psb.border_color = Color("#58B87E")
	psb.set_border_width_all(1)
	psb.set_corner_radius_all(11)
	psb.content_margin_left = 9
	psb.content_margin_right = 9
	psb.content_margin_top = 4
	psb.content_margin_bottom = 4
	_pill.add_theme_stylebox_override("panel", psb)
	_root.add_child(_pill)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_pill.add_child(hb)

	_pill_dot = Panel.new()
	_pill_dot.custom_minimum_size = Vector2(7, 7)
	_pill_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color("#6BE092")
	dsb.set_corner_radius_all(4)
	_pill_dot.add_theme_stylebox_override("panel", dsb)
	hb.add_child(_pill_dot)

	_pill_lbl = Label.new()
	_pill_lbl.text = "Ibu · 00:00"
	_pill_lbl.add_theme_font_override("font", UiFonts.CHAT_BOLD)
	_pill_lbl.add_theme_font_size_override("font_size", 11)
	_pill_lbl.add_theme_color_override("font_color", UiFonts.CREAM)
	hb.add_child(_pill_lbl)

	var wave := HBoxContainer.new()
	wave.add_theme_constant_override("separation", 2)
	wave.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(wave)
	for i in 3:
		var bar := ColorRect.new()
		bar.color = Color("#FFE08A")
		bar.custom_minimum_size = Vector2(2, 8)
		wave.add_child(bar)
		_pill_bars.append(bar)


func _max_knob_x() -> float:
	return TRACK_W - KNOB_D - 2.0


func _process(delta: float) -> void:
	_pulse_t += delta
	if _ringing and not _answered:
		_ring_cd -= delta
		if _ring_cd <= 0.0:
			_ring_cd = 2.4
			AudioManager.phone_ring()
		var calm := GameState.reduce_motion()
		var s := 1.0 + (0.0 if calm else 0.14 * sin(_pulse_t * 5.0))
		_avatar_glow.scale = Vector2(s, s)
		if not calm and absf(sin(_pulse_t * 3.0)) > 0.72:
			_card.position = _ring_base_pos + Vector2(sin(_pulse_t * 48.0) * 1.4, 0.0)
		else:
			_card.position = _ring_base_pos
	if _active:
		_call_elapsed += delta
		var secs := int(_call_elapsed)
		var cname := _caller_lbl.text
		_pill_lbl.text = "%s · %02d:%02d" % [cname, secs / 60, secs % 60]
		_pill_dot.modulate.a = 0.55 + 0.45 * sin(_pulse_t * 4.5)
		for i in _pill_bars.size():
			_pill_bars[i].custom_minimum_size.y = 4.0 + 7.0 * absf(sin(_pulse_t * 6.0 + i * 1.1))


func _input(event: InputEvent) -> void:
	if not _ringing or _answered:
		return
	if event.is_action_pressed("advance") or event.is_action_pressed("action"):
		get_viewport().set_input_as_handled()
		_trigger_slide_answer()
	elif _dragging and (event is InputEventMouseMotion or event is InputEventScreenDrag):
		var local_x := _track.get_local_mouse_position().x - _drag_off_x
		_knob_x = clampf(local_x, 2.0, _max_knob_x())
		_knob.position.x = _knob_x
		if _knob_x >= _max_knob_x() * 0.70:
			_dragging = false
			_complete_answer()
	elif _dragging and ((event is InputEventMouseButton and not event.pressed) or (event is InputEventScreenTouch and not event.pressed)):
		_dragging = false
		if _knob_x >= _max_knob_x() * 0.70:
			_complete_answer()
		else:
			var tw := create_tween().set_trans(Tween.TRANS_SINE)
			tw.tween_property(self, "_knob_x", 2.0, 0.18)
			tw.parallel().tween_property(_knob, "position:x", 2.0, 0.18)


func _on_track_input(event: InputEvent) -> void:
	if not _ringing or _answered:
		return
	var press: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
		or (event is InputEventScreenTouch and event.pressed)
	if press:
		var lx := _track.get_local_mouse_position().x
		if lx <= _knob.position.x + KNOB_D + 8.0:
			_dragging = true
			_drag_off_x = lx - _knob.position.x
		else:
			# Ketuk di sisi kanan bilah → langsung luncurkan penggeser
			_trigger_slide_answer()


func _trigger_slide_answer() -> void:
	if _answered:
		return
	_dragging = false
	var target := _max_knob_x()
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_knob, "position:x", target, 0.24)
	tw.tween_callback(_complete_answer)


func _complete_answer() -> void:
	if _answered:
		return
	_answered = true
	_ringing = false
	_knob.position.x = _max_knob_x()
	AudioManager.call_answer()
	answered.emit()


## Tampilkan kartu panggilan masuk & tunggu pemain menjawab (geser bilah / ketuk / Spasi).
func prompt_incoming(caller_name: String) -> void:
	_caller_lbl.text = caller_name
	_status_lbl.text = "Panggilan masuk..."
	_knob_x = 2.0
	_knob.position.x = 2.0
	_answered = false
	_active = false
	_dragging = false
	_ring_base_pos = Vector2(
		clampf(_vw() - CARD_SIZE.x - 22.0, 12.0, maxf(12.0, _vw() - CARD_SIZE.x - 22.0)),
		clampf(360.0 - CARD_SIZE.y - 16.0, 12.0, maxf(12.0, 360.0 - CARD_SIZE.y - 12.0))
	)
	_card.position = _ring_base_pos + Vector2(0, 34)
	_card.modulate.a = 0.0
	_card.visible = true
	_ringing = true
	_ring_cd = 0.15
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_card, "position", _ring_base_pos, 0.42)
	tw.tween_property(_card, "modulate:a", 1.0, 0.30)
	await tw.finished
	if not is_inside_tree():
		return
	if not _answered:
		await answered
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		return
	_status_lbl.text = "Menghubungkan..."
	await tree.create_timer(0.28).timeout
	if not is_inside_tree():
		return
	var out := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	out.tween_property(_card, "modulate:a", 0.0, 0.22)
	out.tween_property(_card, "position:y", _ring_base_pos.y + 18.0, 0.22)
	await out.finished
	if not is_inside_tree():
		return
	_card.visible = false
	_show_active_pill(caller_name)


func _show_active_pill(caller_name: String) -> void:
	_call_elapsed = 0.0
	_active = true
	_pill_lbl.text = "%s · 00:00" % caller_name
	_pill.reset_size()
	var pw := _pill.size.x
	_pill.position = Vector2(clampf(_vw() - pw - 22.0, 12.0, maxf(12.0, _vw() - pw - 22.0)), 44.0)
	_pill.modulate.a = 0.0
	_pill.visible = true
	var tw := create_tween()
	tw.tween_property(_pill, "modulate:a", 1.0, 0.25)


## Tutup panggilan aktif setelah dialog selesai.
func end_call() -> void:
	_ringing = false
	_active = false
	var tree := get_tree()
	if tree == null or not is_inside_tree() or not _pill.visible:
		return
	AudioManager.call_hangup()
	_pill_lbl.text = "Panggilan berakhir"
	_pill_dot.modulate.a = 0.4
	await tree.create_timer(0.55).timeout
	if not is_inside_tree():
		return
	var tw := create_tween()
	tw.tween_property(_pill, "modulate:a", 0.0, 0.25)
	await tw.finished
	if not is_inside_tree():
		return
	_pill.visible = false


## Notifikasi chat non-blocking di pojok kanan atas layar.
func show_chat_banner(sender: String, preview: String) -> void:
	if not is_inside_tree() or not is_instance_valid(_root):
		return
	AudioManager.vibrate()
	AudioManager.pip()
	var banner := PanelContainer.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1B1A34", 0.96)
	sb.border_color = Color("#E9C46A", 0.78)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(11)
	sb.content_margin_left = 10
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0.03, 0.03, 0.08, 0.45)
	sb.shadow_size = 6
	banner.add_theme_stylebox_override("panel", sb)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_child(hb)

	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(7, 7)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color("#5CD989")
	dsb.set_corner_radius_all(4)
	dot.add_theme_stylebox_override("panel", dsb)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(dot)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(vb)

	var s_lbl := Label.new()
	s_lbl.text = sender
	s_lbl.add_theme_font_override("font", UiFonts.CHAT_BOLD)
	s_lbl.add_theme_font_size_override("font_size", UiFonts.size(10))
	s_lbl.add_theme_color_override("font_color", Color("#F5CF6E"))
	vb.add_child(s_lbl)

	var p_lbl := Label.new()
	p_lbl.text = preview
	p_lbl.add_theme_font_override("font", UiFonts.CHAT)
	p_lbl.add_theme_font_size_override("font_size", UiFonts.size(11))
	p_lbl.add_theme_color_override("font_color", Color("#F7EEDC"))
	vb.add_child(p_lbl)

	_root.add_child(banner)
	banner.reset_size()
	var bw := maxf(banner.size.x, 160.0)
	var x := clampf(_vw() - bw - 22.0, 12.0, maxf(12.0, _vw() - bw - 22.0))
	banner.position = Vector2(x, -42.0)
	banner.modulate.a = 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "position:y", 14.0, 0.36)
	tw.tween_property(banner, "modulate:a", 1.0, 0.25)
	await tw.finished
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		if is_instance_valid(banner):
			banner.queue_free()
		return
	await tree.create_timer(2.6).timeout
	if not is_inside_tree() or not is_instance_valid(banner):
		if is_instance_valid(banner):
			banner.queue_free()
		return
	var out := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	out.tween_property(banner, "position:y", -36.0, 0.32)
	out.tween_property(banner, "modulate:a", 0.0, 0.28)
	await out.finished
	if is_instance_valid(banner):
		banner.queue_free()
