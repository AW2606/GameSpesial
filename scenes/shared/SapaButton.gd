class_name SapaButton
extends CanvasLayer
## Tombol [Sapa] (GDD 4, 10). Kapsul krem dengan ikon tangan melambai, muncul dari bawah layar.
## Tidak pernah menghukum: ditekan atau tidak, cerita tetap berjalan.
##
##   HIDDEN   tidak terlihat
##   GLIMMER  kapsul transparan 40%, berdenyut pelan (Hasya terlihat di kejauhan)
##   READY    kapsul krem penuh, tangan bergoyang (jarak dekat); bisa ditekan
##   ALMOST   ditekan → tangan turun, tombol mengecil, muncul tulisan "hampir."
##   FADE     memudar ke 0 dalam 1,5 detik (momen lewat tanpa ditekan)
##   EMPTY    muncul samar lalu langsung pudar (tidak ada yang disapa)
##   TRUE     berpendar kuning dengan partikel (akhir game)
##
## Input: tombol "sapa" (↑ / W / Enter / gamepad Y), klik, atau ketuk kapsulnya.

signal pressed
signal finished(result: String)   ## "almost" | "fade" | "true" | "empty"

enum State { HIDDEN, GLIMMER, READY, ALMOST, FADE, EMPTY, TRUE }

const SIZE := Vector2(76, 26)
const REST_Y := 360.0 - 22.0 - SIZE.y
const ALMOST_TEXT := "hampir."            ## GDD Lampiran A.3
const WORD := "Sapa"
const KEY_HINT := "{sapa} / {klik}"        ## petunjuk tombol (disesuaikan perangkat), hanya saat pertama kali muncul

var state: State = State.HIDDEN
## 0..1 — "semangat" tambahan dari Kuning (GDD 9.2 momen 2.7): tombol makin terang.
var boost := 0.0

var _root: Control
var _capsule: Panel
var _style: StyleBoxFlat
var _hand: TextureRect
var _hand_frames: Array[AtlasTexture] = []
var _halo: TextureRect
var _almost_label: Label
var _word: Label
var _key_hint: Label
var _hint_tween: Tween
var _t := 0.0
var _move_tween: Tween
var _alpha := 0.0
var _target_alpha := 0.0


func _ready() -> void:
	layer = 66
	add_to_group("sapa_button")
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_halo = TextureRect.new()
	_halo.texture = preload("res://art/fx/glow.png")
	_halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_halo.size = Vector2(110, 70)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_halo.material = add
	_halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_halo.modulate = Color(1, 0.86, 0.5, 0.0)
	_root.add_child(_halo)

	_capsule = Panel.new()
	_capsule.size = SIZE
	_capsule.pivot_offset = SIZE / 2.0
	_capsule.position = Vector2((640.0 - SIZE.x) / 2.0, 380.0)
	_style = StyleBoxFlat.new()
	_style.bg_color = UiFonts.CREAM
	_style.set_corner_radius_all(int(SIZE.y / 2.0))
	_style.shadow_color = Color(0.04, 0.05, 0.12, 0.35)
	_style.shadow_size = 3
	_style.shadow_offset = Vector2(0, 1)
	_capsule.add_theme_stylebox_override("panel", _style)
	_capsule.mouse_filter = Control.MOUSE_FILTER_STOP
	_capsule.gui_input.connect(_on_gui_input)
	_root.add_child(_capsule)

	var atlas: Texture2D = preload("res://art/ui/hand_wave.png")
	for i in 3:
		var at := AtlasTexture.new()
		at.atlas = atlas
		at.region = Rect2(i * 14, 0, 14, 14)
		_hand_frames.append(at)
	_hand = TextureRect.new()
	_hand.texture = _hand_frames[1]
	_hand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hand.size = Vector2(14, 14)
	_hand.pivot_offset = Vector2(7, 12)
	_hand.position = Vector2(11.0, (SIZE.y - 14.0) / 2.0)
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capsule.add_child(_hand)
	_word = Label.new()
	_word.text = WORD
	_word.add_theme_font_override("font", UiFonts.CHAT_BOLD)
	_word.add_theme_font_size_override("font_size", 13)
	_word.add_theme_color_override("font_color", UiFonts.INK)
	_word.position = Vector2(31, 2)
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capsule.add_child(_word)

	_key_hint = Label.new()
	_key_hint.text = "ketuk" if Controls.touch else Controls.fmt(KEY_HINT)
	_key_hint.add_theme_font_override("font", UiFonts.CHAT)
	_key_hint.add_theme_font_size_override("font_size", UiFonts.size(12))
	_key_hint.add_theme_color_override("font_color", UiFonts.CREAM)
	_key_hint.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.12, 0.85))
	_key_hint.add_theme_constant_override("outline_size", 4)
	_key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_key_hint.size = Vector2(160, 20)
	_key_hint.position = Vector2(240, REST_Y - 46.0)
	_key_hint.modulate.a = 0.0
	_key_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_key_hint)

	_almost_label = Label.new()
	_almost_label.text = ALMOST_TEXT
	_almost_label.add_theme_font_override("font", UiFonts.HAND)
	_almost_label.add_theme_font_size_override("font_size", UiFonts.size(20))
	_almost_label.add_theme_color_override("font_color", UiFonts.CREAM)
	_almost_label.add_theme_color_override("font_shadow_color", Color(0.04, 0.05, 0.12, 0.6))
	_almost_label.add_theme_constant_override("shadow_offset_y", 1)
	_almost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_almost_label.size = Vector2(160, 30)
	_almost_label.position = Vector2(240, REST_Y - 22.0)
	_almost_label.modulate.a = 0.0
	_almost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_almost_label)
	_root.modulate.a = 0.0


func _process(delta: float) -> void:
	_t += delta
	var calm := GameState.reduce_motion()
	match state:
		State.GLIMMER:
			_target_alpha = 0.4 + (0.0 if calm else 0.08 * sin(_t * 2.2))
		State.READY:
			_target_alpha = 1.0
			boost = maxf(boost - delta * 0.08, 0.0)
		_:
			pass
	if state in [State.GLIMMER, State.READY]:
		_alpha = move_toward(_alpha, _target_alpha, delta * 1.2)
		_root.modulate.a = _alpha
	# tangan melambai pelan saat siap
	if (state == State.READY or state == State.TRUE) and not calm:
		var f := int(_t * 4.0) % 4
		_hand.texture = _hand_frames[[0, 1, 2, 1][f]]
	elif state != State.ALMOST:
		_hand.texture = _hand_frames[1]
	# kecerahan & halo mengikuti boost
	var glow := 0.0
	if state == State.READY:
		glow = 0.12 + boost * 0.4
		var s := 1.0 + boost * 0.12 + (0.0 if calm else 0.02 * sin(_t * 3.0))
		_capsule.scale = Vector2(s, s)
		_style.bg_color = UiFonts.CREAM.lerp(Color("#FFF1A8"), boost * 0.7)
	elif state == State.TRUE:
		glow = 0.55 + (0.0 if calm else 0.1 * sin(_t * 2.0))
	_halo.modulate.a = move_toward(_halo.modulate.a, glow, delta * 1.5)
	_halo.position = _capsule.position + SIZE / 2.0 - _halo.size / 2.0


func _unhandled_input(event: InputEvent) -> void:
	if (state == State.READY or state == State.TRUE) and event.is_action_pressed("sapa"):
		get_viewport().set_input_as_handled()
		_press()


func _on_gui_input(event: InputEvent) -> void:
	var tap: bool = (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) \
			or (event is InputEventScreenTouch and event.pressed)
	if tap and (state == State.READY or state == State.TRUE):
		_capsule.accept_event()
		_press()


func _press() -> void:
	pressed.emit()


func _slide_to(y: float, dur: float) -> void:
	if _move_tween:
		_move_tween.kill()
	_move_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_move_tween.tween_property(_capsule, "position:y", y, dur)


# ---------------------------------------------------------------- status

func glimmer() -> void:
	if state == State.GLIMMER:
		return
	state = State.GLIMMER
	_style.bg_color = UiFonts.CREAM
	_capsule.scale = Vector2.ONE
	_hand.rotation = 0.0
	_slide_to(REST_Y + 6.0, 1.2)


func make_ready() -> void:
	if state == State.READY:
		return
	var was_hidden := state == State.HIDDEN
	state = State.READY
	_hand.rotation = 0.0
	_slide_to(REST_Y, 0.8 if was_hidden else 0.5)
	AudioManager.sapa_appear()
	# pertama kali: beri tahu cara menekannya
	if not GameState.get_flag("sapa_hint_seen"):
		GameState.set_flag("sapa_hint_seen")
		_hint_tween = create_tween()
		_hint_tween.tween_property(_key_hint, "modulate:a", 1.0, 0.6).set_delay(0.5)
		_hint_tween.tween_interval(3.5)
		_hint_tween.tween_property(_key_hint, "modulate:a", 0.0, 0.8)


## Kuning menyemangati (melompat di dekat Adwa).
func cheer(amount: float = 0.25) -> void:
	if state == State.READY:
		boost = clampf(boost + amount, 0.0, 1.0)


## Ditekan di K2/K3: tangan turun, tombol mengecil, "hampir." muncul. Bisa di-await.
func almost() -> void:
	state = State.ALMOST
	if _hint_tween:
		_hint_tween.kill()
	_key_hint.modulate.a = 0.0
	GameState.register_almost()
	AudioManager.sapa_almost()
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_hand, "rotation", deg_to_rad(28.0), 0.6)
	tw.tween_property(_hand, "position:y", _hand.position.y + 3.0, 0.6)
	tw.tween_property(_capsule, "scale", Vector2(0.78, 0.78), 0.9)
	tw.tween_property(_root, "modulate:a", 0.75, 0.9)
	tw.tween_property(_almost_label, "modulate:a", 1.0, 1.0).set_delay(0.5)
	tw.tween_property(_almost_label, "position:y", REST_Y - 27.0, 1.6).from(REST_Y - 22.0).set_delay(0.5)
	await tw.finished
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		return
	await tree.create_timer(2.2).timeout
	if not is_inside_tree():
		return
	var out := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	out.tween_property(_root, "modulate:a", 0.0, 1.5)
	out.tween_property(_almost_label, "modulate:a", 0.0, 1.5)
	await out.finished
	if not is_inside_tree():
		return
	_reset_hidden()
	finished.emit("almost")


## Momen lewat tanpa ditekan: memudar dalam 1,5 detik.
func fade() -> void:
	if state == State.HIDDEN:
		return
	state = State.FADE
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_root, "modulate:a", 0.0, 1.5)
	tw.tween_property(_capsule, "position:y", REST_Y + 8.0, 1.5)
	await tw.finished
	_reset_hidden()
	finished.emit("fade")


## Muncul samar, lalu langsung pudar (tidak ada siapa pun di jalan).
func empty() -> void:
	state = State.EMPTY
	_capsule.position.y = REST_Y + 6.0
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_root, "modulate:a", 0.3, 1.2)
	tw.tween_interval(0.6)
	tw.tween_property(_root, "modulate:a", 0.0, 1.5)
	await tw.finished
	_reset_hidden()
	finished.emit("empty")


## Akhirnya berhasil (K5): berpendar kuning dengan partikel.
func make_true() -> void:
	state = State.TRUE
	_style.bg_color = Color("#FFD23F")
	_root.modulate.a = 1.0
	_slide_to(REST_Y, 0.6)
	if not GameState.reduce_motion():
		var p := CPUParticles2D.new()
		p.texture = preload("res://art/fx/dot.png")
		p.amount = 14
		p.lifetime = 1.4
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = SIZE / 2.0
		p.direction = Vector2(0, -1)
		p.spread = 50.0
		p.gravity = Vector2(0, -8)
		p.initial_velocity_min = 6.0
		p.initial_velocity_max = 16.0
		p.scale_amount_min = 0.2
		p.scale_amount_max = 0.4
		p.color = Color(1, 0.9, 0.5, 0.7)
		p.position = SIZE / 2.0
		_capsule.add_child(p)
	finished.emit("true")


## Setelah ditekan dalam status TRUE: mekar sebentar lalu menghilang dengan lembut.
func bloom() -> void:
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_capsule, "scale", Vector2(1.3, 1.3), 1.4)
	tw.tween_property(_root, "modulate:a", 0.0, 1.6).set_delay(0.4)
	await tw.finished
	for c in _capsule.get_children():
		if c is CPUParticles2D:
			c.queue_free()
	_reset_hidden()


func hide_now() -> void:
	_reset_hidden()


func _reset_hidden() -> void:
	state = State.HIDDEN
	boost = 0.0
	_alpha = 0.0
	_root.modulate.a = 0.0
	_capsule.scale = Vector2.ONE
	_capsule.position.y = 380.0
	_hand.rotation = 0.0
	_hand.position.y = (SIZE.y - 14.0) / 2.0
	_style.bg_color = UiFonts.CREAM
	_almost_label.modulate.a = 0.0
	_key_hint.modulate.a = 0.0


func is_ready_state() -> bool:
	return state == State.READY
