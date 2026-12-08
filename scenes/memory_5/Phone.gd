extends MemoryScene
## K5 · Grup kuning (GDD 9.5 momen 5.5–5.7; novel Bab 16).
## Grup laporan praktikum yang membosankan. Kuning mendorong benda-benda kuning ke kolom chat satu per satu:
## gantungan kunci rajut kuning, bunga kuning, balon kuning (+ benda kuning koleksi pemain, bila ada).
## Lalu pesan Adwa. Ponsel ditelungkupkan. Jeda panjang. Ponsel bergetar; pemain membaliknya.
## Hasya: "Coba aja dulu, …" — jeda 3 detik, tanpa musik.

const MEM := "memory_5"
const BASE_ITEMS := ["gantungan_kunci_rajut_kuning", "bunga_kuning", "balon_kuning"]
const MAX_EXTRA := 0
## Isi grup yang membosankan (novel Bab 16, persis)
const HISTORY := ["Sudah sampai.", "#foto", "Foto dokumentasi sudah dikirim.", "Seperti apa bentuk bagian pendahuluanmu?"]
const ADWA_MSG := "Mau memberikan ini ke orang sebenarnya, namun ya sudahlah, tidak akan berhasil."
const HASYA_MSG := "Coba aja dulu, jangan langsung mengambil kesimpulan kalau belum dicoba."
const HASYA_NAME := "Hasya"

const PHONE := Rect2(196, 8, 248, 344)
const CHAT := Rect2(204, 44, 232, 272)
const START_X := 262.0
const SEND_X := 410.0
const BAR_Y := 318.0
const BUBBLE_W := 150.0

@onready var phone_ui: Node2D = $PhoneUI
@onready var objects: Node2D = $World/Objects
@onready var input_bar: StaticBody2D = $World/InputBar
@onready var phone_zone: TriggerZone = $World/PhoneZone
@onready var phone_hint: HintGlow = $World/PhoneHint

var _flip: Node2D
var _front: Node2D
var _back: Node2D
var _list: Control
var _bubbles: Array = []          ## [PanelContainer, kanan?]
var _current: Pushable
var _flip_request := false
var _waiting_flip := false
var _fast := false


func _ready() -> void:
	super._ready()
	_build_phone()
	for h in HISTORY:
		if h == "#foto":
			_add_photo()
		else:
			_add_text(h, false)
	var i := StoryRunner.beat_index(MEM, StoryRunner.current_beat)
	if i > StoryRunner.beat_index(MEM, "5.5"):
		for id in _queue():
			_add_image(id)
		_add_text(ADWA_MSG, true)
	if i > StoryRunner.beat_index(MEM, "5.6"):
		_add_hasya()
	_layout(true)


func _queue() -> Array:
	var q := BASE_ITEMS.duplicate()
	var extra := 0
	for id in GameState.items_found:
		if extra >= MAX_EXTRA:
			break
		if not id in q:
			q.append(id)
			extra += 1
	return q


# ---------------------------------------------------------------- ponsel

func _build_phone() -> void:
	_flip = Node2D.new()
	_flip.position = PHONE.get_center()
	phone_ui.add_child(_flip)
	var o := -PHONE.get_center()
	# depan
	_front = Node2D.new()
	_flip.add_child(_front)
	_front.add_child(_panel(Rect2(PHONE.position + o, PHONE.size), Color("#0E0F22"), 16, Color("#3A3556")))
	var screen := ColorRect.new()
	screen.color = Color("#DCD6E6")
	screen.position = Vector2(204, 18) + o
	screen.size = Vector2(232, 324)
	_front.add_child(screen)
	var header := ColorRect.new()
	header.color = Color("#4E4A7E")
	header.position = Vector2(204, 18) + o
	header.size = Vector2(232, 26)
	_front.add_child(header)
	for k in 3:
		var av := _panel(Rect2(Vector2(212 + k * 12, 24) + o, Vector2(14, 14)), [Color("#A86E86"), Color("#7A8EB0"), Color("#E7A46E")][k], 7)
		_front.add_child(av)
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = CHAT.position + o
	clip.size = CHAT.size
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.add_child(clip)
	_list = Control.new()
	_list.size = CHAT.size
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(_list)
	# kolom ketik + tombol kirim
	var bar := ColorRect.new()
	bar.color = Color("#F7EEDC")
	bar.position = Vector2(204, BAR_Y) + o
	bar.size = Vector2(232, 24)
	_front.add_child(bar)
	_front.add_child(_panel(Rect2(Vector2(212, BAR_Y + 5) + o, Vector2(180, 14)), Color("#FFFFFF"), 7))
	var send := _panel(Rect2(Vector2(SEND_X, BAR_Y + 3) + o, Vector2(18, 18)), Color("#4E4A7E"), 9)
	_front.add_child(send)
	var tri := Polygon2D.new()
	tri.polygon = PackedVector2Array([Vector2(-4, -4), Vector2(5, 0), Vector2(-4, 4), Vector2(-2, 0)])
	tri.color = UiFonts.CREAM
	tri.position = Vector2(9, 9)
	send.add_child(tri)
	# belakang (ponsel ditelungkupkan)
	_back = Node2D.new()
	_back.visible = false
	_flip.add_child(_back)
	_back.add_child(_panel(Rect2(PHONE.position + o, PHONE.size), Color("#1D1C38"), 16, Color("#3A3556")))
	_back.add_child(_panel(Rect2(Vector2(214, 22) + o, Vector2(34, 46)), Color("#141328"), 10))
	for k in 2:
		_back.add_child(_panel(Rect2(Vector2(222, 28 + k * 18) + o, Vector2(14, 14)), Color("#0A0A18"), 7, Color("#4E4A7E")))


func _panel(r: Rect2, color: Color, radius: int, border: Color = Color(0, 0, 0, 0)) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	if border.a > 0.0:
		sb.border_color = border
		sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	p.position = r.position
	p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _bubble_box(right: bool) -> PanelContainer:
	var b := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#D6CCF0") if right else Color("#FFFFFF")
	sb.set_corner_radius_all(7)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 3
	sb.content_margin_bottom = 4
	b.add_theme_stylebox_override("panel", sb)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _text_label(text: String, fs: int = 11) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", UiFonts.CHAT)
	l.add_theme_font_size_override("font_size", UiFonts.size(fs))
	l.add_theme_color_override("font_color", UiFonts.INK)
	l.add_theme_constant_override("line_spacing", -3)
	var tsize := UiFonts.CHAT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, BUBBLE_W, UiFonts.size(fs))
	l.custom_minimum_size = Vector2(minf(tsize.x + 2.0, BUBBLE_W), 0)
	l.text = text
	return l


func _push(b: Control, right: bool, animate: bool) -> void:
	_list.add_child(b)
	b.reset_size()
	_bubbles.append([b, right])
	if animate:
		b.modulate.a = 0.0
		create_tween().tween_property(b, "modulate:a", 1.0, 0.3)


func _add_text(text: String, right: bool, animate: bool = false) -> PanelContainer:
	var b := _bubble_box(right)
	b.add_child(_text_label(text))
	_push(b, right, animate)
	return b


func _add_photo(animate: bool = false) -> void:
	var b := _bubble_box(false)
	var img := ColorRect.new()
	img.custom_minimum_size = Vector2(70, 44)
	img.color = Color("#9A98B8")
	var floor_rect := ColorRect.new()
	floor_rect.color = Color("#7A7898")
	floor_rect.position = Vector2(0, 28)
	floor_rect.size = Vector2(70, 16)
	img.add_child(floor_rect)
	var thing := ColorRect.new()
	thing.color = Color("#5C5A86")
	thing.position = Vector2(26, 14)
	thing.size = Vector2(18, 20)
	img.add_child(thing)
	b.add_child(img)
	_push(b, false, animate)


func _add_image(id: String, animate: bool = false) -> void:
	var b := _bubble_box(true)
	var tr := TextureRect.new()
	tr.texture = load("res://art/sprites/items/%s.png" % id)
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.custom_minimum_size = Vector2(36, 36)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	b.add_child(tr)
	_push(b, true, animate)


func _add_hasya(animate: bool = false) -> void:
	var b := _bubble_box(false)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	var name_lbl := Label.new()
	name_lbl.text = HASYA_NAME
	name_lbl.add_theme_font_override("font", UiFonts.UI)
	name_lbl.add_theme_font_size_override("font_size", UiFonts.size(10))
	name_lbl.add_theme_color_override("font_color", Color("#A86E86"))
	v.add_child(name_lbl)
	v.add_child(_text_label(HASYA_MSG))
	b.add_child(v)
	_push(b, false, animate)


func _add_typing() -> PanelContainer:
	var b := _bubble_box(true)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	for k in 3:
		var d := ColorRect.new()
		d.custom_minimum_size = Vector2(4, 4)
		d.color = Color("#6A6488")
		h.add_child(d)
		var tw := create_tween().set_loops()
		tw.tween_interval(k * 0.15)
		tw.tween_property(d, "modulate:a", 0.2, 0.3)
		tw.tween_property(d, "modulate:a", 1.0, 0.3)
		tw.bind_node(d)
	b.add_child(h)
	_push(b, true, true)
	return b


## Gelembung disusun dari bawah ke atas; yang lama bergeser naik pelan (seperti layar chat).
func _layout(instant: bool = false) -> void:
	var y := CHAT.size.y - 6.0
	for k in range(_bubbles.size() - 1, -1, -1):
		var b: Control = _bubbles[k][0]
		var right: bool = _bubbles[k][1]
		var sz := b.get_combined_minimum_size()
		b.size = sz
		y -= sz.y
		var x := CHAT.size.x - 8.0 - sz.x if right else 8.0
		b.position.x = x
		b.position.y = y if instant else lerpf(b.position.y if b.position.y != 0.0 else y, y, 0.18)
		y -= 6.0


func _process(_delta: float) -> void:
	_layout()


func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if _waiting_flip and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if PHONE.has_point(get_global_mouse_position()):
			_flip_request = true


func _flip_to(front: bool) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_flip, "scale:x", 0.0, 0.25)
	tw.tween_callback(func():
		_front.visible = front
		_back.visible = not front)
	tw.tween_property(_flip, "scale:x", 1.0, 0.25)
	AudioManager.play_sfx(Synth.pup(150.0), -6.0)
	await tw.finished


func _shake() -> void:
	Fx.micro_shake(camera, 2.6, 0.22)
	var base := _flip.position
	var tw := create_tween()
	for k in 10:
		tw.tween_property(_flip, "position", base + Vector2(2.0 if k % 2 == 0 else -2.0, 0), 0.04)
	tw.tween_property(_flip, "position", base, 0.04)
	await tw.finished


func _bar_enabled(on: bool) -> void:
	input_bar.get_node("Shape").set_deferred("disabled", not on)


# ---------------------------------------------------------------- 5.5 grup kuning

func _spawn(id: String) -> Pushable:
	var p := Pushable.new()
	p.direction = 1
	p.push_speed = 34.0
	p.stuck_time = 0.0
	p.goal_distance = SEND_X - START_X
	p.position = Vector2(START_X, BAR_Y - 9.0)
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(16, 18)
	cs.shape = r
	p.add_child(cs)
	var sp := Sprite2D.new()
	sp.name = "Sprite"
	sp.texture = load("res://art/sprites/items/%s.png" % id)
	sp.scale = Vector2(1.5, 1.5)
	p.add_child(sp)
	objects.add_child(p)
	p.scale = Vector2(0.2, 0.2)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(p, "scale", Vector2.ONE, 0.35)
	AudioManager.pip()
	return p


func do_yellow_group(_beat: Dictionary) -> void:
	await wait(1.2)
	for id in _queue():
		# tunggu sampai Kuning tidak berdiri di tempat benda berikutnya muncul
		while absf(kuning.global_position.x - START_X) < 22.0 and kuning.global_position.y < BAR_Y + 4.0:
			if not await wait_frame():
				return
		_current = _spawn(id)
		await _current.reached_goal
		var p := _current
		_current = null
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_property(p, "position", Vector2(SEND_X - 8.0, BAR_Y - 40.0), 0.3)
		tw.tween_property(p, "scale", Vector2(0.4, 0.4), 0.3)
		tw.tween_property(p, "modulate:a", 0.0, 0.3)
		await tw.finished
		p.queue_free()
		_add_image(id, true)
		AudioManager.play_sfx(Synth.pip(1046.5), -12.0)
		await wait(0.6)
	# lalu pesan Adwa
	await wait(0.8)
	var typing := _add_typing()
	await wait(1.6)
	_bubbles.pop_back()
	typing.queue_free()
	_add_text(ADWA_MSG, true, true)
	AudioManager.play_sfx(Synth.pip(1046.5), -12.0)
	await wait(2.4)


# ---------------------------------------------------------------- 5.6 balasan

func do_reply(_beat: Dictionary) -> void:
	lock()
	AudioManager.stop_music(2.5)                 # semua musik berhenti
	await wait(1.0)
	# ponsel ditelungkupkan; Kuning turun ke meja
	_bar_enabled(false)
	kuning.velocity = Vector2(-120.0 if kuning.global_position.x < 320.0 else 120.0, -160.0)
	await _flip_to(false)
	unlock()
	await wait(3.2 if not _fast else 0.5)        # jeda panjang
	AudioManager.vibrate()
	await _shake()
	await wait(0.5)
	AudioManager.vibrate()
	await _shake()
	_waiting_flip = true
	phone_hint.activate()
	objective("Balik ponselnya", "Berdiri di atas ponsel yang bergetar, lalu tekan {aksi}")
	while not _flip_request:
		if not await wait_frame():
			return
		if phone_zone.inside and Input.is_action_just_pressed("action"):
			_flip_request = true
	_waiting_flip = false
	objective_done()
	phone_hint.deactivate()
	lock()
	await _flip_to(true)
	_bar_enabled(true)
	await wait(0.6)
	_add_hasya(true)
	var tr_p := get_tree()
	var po := tr_p.get_first_node_in_group("phone_overlay") if tr_p else null
	if po and po.has_method("show_chat_banner"):
		po.call("show_chat_banner", "Hasya", HASYA_MSG)
	Fx.burst(phone_ui, PHONE.get_center() + Vector2(0, 48), Color("#FFE28A"), 12)
	Fx.heartbeat_vignette(self, 2.2)
	await wait(3.0)                              # jeda 3 detik, tanpa musik
	unlock()


# ---------------------------------------------------------------- 5.7 kesadaran

func do_realize(_beat: Dictionary) -> void:
	await wait(1.0)
	kuning.emote("…", 1.8)
	if not "n11" in GameState.notes_found:
		var c := Collectible.new()
		c.kind = "note"
		c.id = "n11"
		c.position = Vector2(540, 326)
		$World.add_child(c)
		var t := 0.0
		while t < 8.0 and not "n11" in GameState.notes_found and not _fast:
			t += get_process_delta_time()
			if not await wait_frame():
				return
	await wait(0.8)


func debug_complete() -> void:
	match StoryRunner.current_beat:
		"5.5":
			if _current:
				_current.debug_complete()
		"5.6":
			_fast = true
			_flip_request = true
		"5.7":
			_fast = true
