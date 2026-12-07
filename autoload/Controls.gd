extends CanvasLayer
## Kontrol untuk dua perangkat: keyboard (laptop/PC) dan layar sentuh (HP/tablet).
## - `touch` = true di HP/tablet, atau setelah pemain menyentuh layar; kembali false saat keyboard dipakai.
## - Di mode sentuh muncul tombol di layar: ◀ ▶ (kiri bawah) dan Lompat (kanan bawah).
##   Tombol menekan aksi input yang sama dengan keyboard (move_left / move_right / action),
##   jadi semua mekanik (mendorong, melompat, menyentuh) bekerja sama persis.
## - `fmt(text)` mengganti token petunjuk sesuai perangkat:
##     {lompat} {aksi} {gerak} {sapa} {klik} {Klik}
## Uji di PC:  Godot --path . -- --mobile   (mouse meniru sentuhan)

signal mode_changed(touch: bool)
signal layout_done

## Pemain bisa menggeser & membesar-kecilkan tombol (Pengaturan → Atur tombol sentuh).
## Disimpan di GameState.settings: "control_scale" dan "control_pos" (nama -> [x, y]; untuk "jump" x diukur dari tepi kanan).
## Tombol Back Android membuka/menutup menu buku (sama dengan ikon di pojok kanan atas).

const KEYS := {
	"lompat": "Spasi",
	"aksi": "E",
	"gerak": "← →",
	"sapa": "tekan ↑",
	"klik": "klik",
	"Klik": "Klik",
}
const TOUCH := {
	"lompat": "tombol lompat",
	"aksi": "tombol lompat sambil diam",
	"gerak": "tombol panah",
	"sapa": "ketuk tombolnya",
	"klik": "ketuk",
	"Klik": "Ketuk",
}

const R_MOVE := 36.0
const R_JUMP := 42.0
## Jarak kosong antar tepi tombol ◀ dan ▶ supaya jari tidak mengenai keduanya
const MOVE_GAP := 30.0
## Kelonggaran sentuhan di luar lingkaran tombol (satuan layar 360-tinggi; ±40 px di HP 1080p)
const TOUCH_SLACK := 13.0

var touch := false
var forced := false
var _buttons: Array[Dictionary] = []
var _held := {}          ## index sentuhan → nama tombol
var _pad: Control
var _shown := 0.0
var editing := false
var _edit_ui: Control
var _edit_slider: HSlider
var _drag := {}          ## index sentuhan → [nama tombol, selisih jari ke pusat]


func _ready() -> void:
	layer = 65
	process_mode = Node.PROCESS_MODE_ALWAYS
	forced = "--mobile" in OS.get_cmdline_user_args()
	touch = forced or OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	if forced:
		Input.emulate_touch_from_mouse = true
	_buttons = [
		{"name": "left", "action": "move_left", "pos": Vector2(46, 318), "r": R_MOVE, "base": R_MOVE},
		{"name": "right", "action": "move_right", "pos": Vector2(112, 318), "r": R_MOVE, "base": R_MOVE},
		{"name": "jump", "action": "action", "pos": Vector2(590, 310), "r": R_JUMP, "base": R_JUMP},
	]
	_pad = Control.new()
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pad.draw.connect(_draw_pad)
	_pad.modulate.a = 0.0
	add_child(_pad)


## Ganti token petunjuk sesuai perangkat yang sedang dipakai.
func fmt(text: String) -> String:
	var map: Dictionary = TOUCH if touch else KEYS
	for k in map.keys():
		text = text.replace("{" + str(k) + "}", str(map[k]))
	return text


func _set_touch(v: bool) -> void:
	if forced:
		v = true
	if v == touch:
		return
	touch = v
	if not touch:
		_release_all()
	mode_changed.emit(touch)


## Posisi tombol di layar (dipakai uji otomatis): "left" / "right" / "jump".
func button_pos(n: String) -> Vector2:
	for b in _buttons:
		if b["name"] == n:
			return b["pos"]
	return Vector2.ZERO


## Tombol di layar sedang tampil (Kuning tidak memakai sentuhan "ketuk di sisi kiri/kanan").
func pad_active() -> bool:
	return touch and _shown > 0.05


func _can_show() -> bool:
	if not touch:
		return false
	var tree := get_tree()
	var player := tree.get_first_node_in_group("player")
	if player == null:
		return false
	# Kuning belum muncul / belum bisa digerakkan (mis. awal Pembuka): tombol belum perlu tampil
	if (player is CanvasItem and not (player as CanvasItem).is_visible_in_tree()) or player.get("control_enabled") == false:
		return false
	if GameState.input_locked or SceneRouter.busy:
		return false
	var ui := tree.get_first_node_in_group("story_ui")
	if ui and ui.has_method("is_showing") and ui.is_showing():
		return false
	if StoryRunner.card and StoryRunner.card.showing:
		return false
	return true


## Ukuran & posisi tombol dari pengaturan. Bawaan: ◀ ▶ kiri bawah, lompat menempel tepi kanan.
func _layout() -> void:
	var vw := get_viewport().get_visible_rect().size.x
	var k := clampf(float(GameState.settings.get("control_scale", 1.0)), 0.6, 1.8)
	var custom: Dictionary = GameState.settings.get("control_pos", {}) if GameState.settings.get("control_pos") is Dictionary else {}
	var rm := R_MOVE * k
	var rj := R_JUMP * k
	var defaults := {
		"left": Vector2(19.0 + rm, 345.0 - rm),
		"right": Vector2(19.0 + rm * 3.0 + MOVE_GAP, 345.0 - rm),
		"jump": Vector2(vw - 18.0 - rj, 342.0 - rj),
	}
	for b in _buttons:
		var n := str(b["name"])
		var r := float(b["base"]) * k
		b["r"] = r
		var p: Vector2 = defaults[n]
		if custom.has(n) and custom[n] is Array and custom[n].size() == 2:
			p = Vector2(float(custom[n][0]), float(custom[n][1]))
			if n == "jump":
				p.x = vw - p.x
		b["pos"] = _clamp_pos(p, r, vw)
	_separate(custom, vw)


## Tombol tidak boleh saling menimpa (mis. setelah diperbesar): yang tidak sedang digeser didorong menjauh.
func _separate(custom: Dictionary, vw: float) -> void:
	for _pass in 4:
		for i in _buttons.size():
			for j in range(i + 1, _buttons.size()):
				var a: Dictionary = _buttons[i]
				var b: Dictionary = _buttons[j]
				var both_move := str(a["name"]) != "jump" and str(b["name"]) != "jump"
				var need := float(a["r"]) + float(b["r"]) + (MOVE_GAP if both_move else 8.0)
				var d: Vector2 = b["pos"] - a["pos"]
				if d.length() >= need:
					continue
				var dir := d.normalized() if d.length() > 0.01 else Vector2.RIGHT
				# geser tombol yang tidak sedang dipegang/diatur pemain
				var move_b := not _is_dragged(str(b["name"])) and (not custom.has(b["name"]) or custom.has(a["name"]) or _is_dragged(str(a["name"])))
				if move_b:
					b["pos"] = _clamp_pos(a["pos"] + dir * need, float(b["r"]), vw)
				else:
					a["pos"] = _clamp_pos(b["pos"] - dir * need, float(a["r"]), vw)


func _clamp_pos(p: Vector2, r: float, vw: float) -> Vector2:
	return Vector2(clampf(p.x, r + 2.0, vw - r - 2.0), clampf(p.y, r + 30.0, 358.0 - r))


func _process(delta: float) -> void:
	_layout()
	var want := 1.0 if (editing or _can_show()) else 0.0
	_shown = move_toward(_shown, want, delta * 4.0)
	_pad.modulate.a = _shown
	_pad.visible = _shown > 0.0
	if want == 0.0 and not _held.is_empty():
		_release_all()
	if touch:
		_watchdog()
	_pad.queue_redraw()


## Pengaman: aksi gerak/lompat yang masih "tertekan" tanpa jari di tombolnya dan tanpa tombol
## keyboard/gamepad yang ditekan dilepas otomatis (mencegah Kuning berjalan sendiri).
func _watchdog() -> void:
	if not Input.get_connected_joypads().is_empty():
		return
	for b in _buttons:
		var action := str(b["action"])
		if not Input.is_action_pressed(action) or str(b["name"]) in _held.values():
			continue
		var key_down := false
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey:
				var k := ev as InputEventKey
				if (k.physical_keycode != KEY_NONE and Input.is_physical_key_pressed(k.physical_keycode)) or (k.keycode != KEY_NONE and Input.is_key_pressed(k.keycode)):
					key_down = true
					break
		if not key_down:
			Input.action_release(action)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_on_back()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		# HP ditinggal (notifikasi ditarik, aplikasi lain): lepas semua tombol, jangan sampai jalan sendiri
		_release_all()


## Tombol Back HP: tutup pengatur tombol, atau buka/tutup menu buku seperti ikon di pojok kanan atas.
func _on_back() -> void:
	if editing:
		finish_edit()
		return
	if SceneRouter.busy:
		return
	var menu := get_tree().get_first_node_in_group("notebook_menu")
	if menu == null:
		return
	if menu.is_open:
		menu.close()
	elif menu.show_icon:
		menu.open("kisah")


func _input(event: InputEvent) -> void:
	if editing:
		_edit_input(event)
		return
	# perangkat yang terakhir dipakai menentukan mode
	if event is InputEventKey and event.keycode == KEY_BACK:
		if event.pressed and not event.echo:
			_on_back()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not forced:
		_set_touch(false)
		return
	if event is InputEventScreenTouch:
		if event.device != InputEvent.DEVICE_ID_EMULATION or forced:
			_set_touch(true)
	# jari diangkat selalu diproses, juga saat tombol sedang tersembunyi: tidak ada tombol yang tersangkut
	if event is InputEventScreenTouch and not event.pressed:
		if _held.has(event.index):
			_unpress(event.index)
			get_viewport().set_input_as_handled()
		return
	if not pad_active():
		return
	if event is InputEventScreenTouch:
		var p := _to_canvas(event.position)
		if event.pressed:
			if _held.has(event.index):
				_unpress(event.index)
			var b := _hit(p, TOUCH_SLACK)
			if b != "":
				_press(event.index, b)
				get_viewport().set_input_as_handled()
		elif _held.has(event.index):
			_unpress(event.index)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var p2 := _to_canvas(event.position)
		if _held.has(event.index):
			var cur := str(_held[event.index])
			if cur != "jump":
				# jari di tombol arah: arah mengikuti tombol terdekat; dilepas hanya bila jari pergi jauh
				var near := _nearest_move(p2)
				if near == "":
					_unpress(event.index)
				elif near != cur:
					_unpress(event.index)
					_press(event.index, near)
			get_viewport().set_input_as_handled()
		else:
			# jari digeser masuk ke tombol arah tanpa diangkat → langsung dihitung menekan
			var b3 := _hit(p2, 4.0)
			if b3 == "left" or b3 == "right":
				_press(event.index, b3)
				get_viewport().set_input_as_handled()


func _to_canvas(screen_pos: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * screen_pos if false else \
			(get_final_transform().affine_inverse() * screen_pos)


## Tombol terdekat dalam jangkauan (lingkaran + kelonggaran). Sentuhan agak meleset tetap masuk,
## dan bila dua tombol sama-sama terjangkau, yang dipilih yang paling dekat.
func _hit(p: Vector2, extra: float = 8.0) -> String:
	var best := ""
	var best_d := INF
	for b in _buttons:
		var d := p.distance_to(b["pos"]) - float(b["r"])
		if d <= extra and d < best_d:
			best_d = d
			best = str(b["name"])
	return best


## Untuk jari yang sedang menahan tombol arah: ◀ atau ▶ yang terdekat, "" bila jari sudah jauh.
func _nearest_move(p: Vector2) -> String:
	var l := _button("left")
	var r := _button("right")
	var dl := p.distance_to(l["pos"])
	var dr := p.distance_to(r["pos"])
	var keep := float(l["r"]) * 2.6 + 10.0
	if minf(dl, dr) > keep:
		return ""
	return "left" if dl <= dr else "right"


func _action_of(n: String) -> String:
	for b in _buttons:
		if b["name"] == n:
			return str(b["action"])
	return ""


func _press(index: int, n: String) -> void:
	var already := n in _held.values()
	_held[index] = n
	if not already:
		Input.action_press(_action_of(n))


func _unpress(index: int) -> void:
	var n := str(_held[index])
	_held.erase(index)
	if not (n in _held.values()):
		Input.action_release(_action_of(n))


func _release_all() -> void:
	for i in _held.keys():
		Input.action_release(_action_of(str(_held[i])))
	_held.clear()


func _draw_pad() -> void:
	for b in _buttons:
		var pos: Vector2 = b["pos"]
		var r: float = b["r"]
		var k := r / float(b["base"])
		var down := str(b["name"]) in _held.values() or (editing and _is_dragged(str(b["name"])))
		var fill := Color(1.0, 0.97, 0.88, 0.34 if down else 0.2)
		_pad.draw_circle(pos + Vector2(0, 2), r, Color(0.1, 0.08, 0.2, 0.18))
		_pad.draw_circle(pos, r, fill)
		_pad.draw_arc(pos, r, 0.0, TAU, 48, Color(1.0, 0.97, 0.88, 0.7), 2.0, true)
		var ic := Color(1.0, 0.98, 0.9, 0.92)
		match str(b["name"]):
			"left":
				_pad.draw_colored_polygon(PackedVector2Array([pos + Vector2(-9, 0) * k, pos + Vector2(6, -10) * k, pos + Vector2(6, 10) * k]), ic)
			"right":
				_pad.draw_colored_polygon(PackedVector2Array([pos + Vector2(9, 0) * k, pos + Vector2(-6, -10) * k, pos + Vector2(-6, 10) * k]), ic)
			"jump":
				_pad.draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -13) * k, pos + Vector2(11, 1) * k, pos + Vector2(-11, 1) * k]), ic)
				_pad.draw_rect(Rect2(pos + Vector2(-4, 1) * k, Vector2(8, 10) * k), ic)
		if editing:
			# tanda bisa digeser
			_pad.draw_arc(pos, r + 4.0, 0.0, TAU, 48, Color(1.0, 0.85, 0.4, 0.9), 1.5, true)


# ---------------------------------------------------------------- atur tombol (dari Pengaturan)

## Tampilkan tombol di atas layar redup; pemain menggeser tombol dengan jari dan mengatur ukurannya.
func edit_layout() -> void:
	if editing:
		return
	editing = true
	_release_all()
	_drag.clear()
	_build_edit_ui()
	_edit_ui.visible = true
	_edit_slider.set_value_no_signal(float(GameState.settings.get("control_scale", 1.0)))
	_layout()


func finish_edit() -> void:
	if not editing:
		return
	editing = false
	_drag.clear()
	if _edit_ui:
		_edit_ui.visible = false
	GameState.save_settings()
	layout_done.emit()


func reset_layout() -> void:
	GameState.settings["control_pos"] = {}
	GameState.set_setting("control_scale", 1.0)
	if _edit_slider:
		_edit_slider.set_value_no_signal(1.0)
	_layout()


func _is_dragged(n: String) -> bool:
	for d in _drag.values():
		if d[0] == n:
			return true
	return false


func _edit_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and (event.keycode == KEY_BACK or event.keycode == KEY_ESCAPE):
		finish_edit()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		var p := _to_canvas(event.position)
		if event.pressed:
			var n := _hit(p, 10.0)
			if n != "":
				_drag[event.index] = [n, _button(n)["pos"] - p]
				get_viewport().set_input_as_handled()
		elif _drag.has(event.index):
			_save_position(str(_drag[event.index][0]))
			_drag.erase(event.index)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _drag.has(event.index):
		var d: Array = _drag[event.index]
		var b := _button(str(d[0]))
		var vw := get_viewport().get_visible_rect().size.x
		var p := _clamp_pos(_to_canvas(event.position) + d[1], float(b["r"]), vw)
		_store(str(d[0]), p, vw)
		_layout()
		get_viewport().set_input_as_handled()


func _button(n: String) -> Dictionary:
	for b in _buttons:
		if b["name"] == n:
			return b
	return {}


## Simpan hanya tombol yang digeser pemain; yang lain tetap mengikuti tata letak bawaan.
func _store(n: String, p: Vector2, vw: float) -> void:
	var cur = GameState.settings.get("control_pos", {})
	var out: Dictionary = cur.duplicate() if cur is Dictionary else {}
	out[n] = [vw - p.x if n == "jump" else p.x, p.y]
	GameState.settings["control_pos"] = out


func _save_position(n: String) -> void:
	var b := _button(n)
	if not b.is_empty():
		_store(n, b["pos"], get_viewport().get_visible_rect().size.x)
	GameState.save_settings()


func _build_edit_ui() -> void:
	if _edit_ui:
		return
	_edit_ui = Control.new()
	_edit_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edit_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_edit_ui)
	move_child(_edit_ui, 0)   # di bawah gambar tombol
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.05, 0.12, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edit_ui.add_child(dim)

	var theme := Theme.new()
	theme.default_font = UiFonts.UI
	theme.default_font_size = 12
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiFonts.CREAM
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	var sb_down := sb.duplicate()
	sb_down.bg_color = UiFonts.CREAM.darkened(0.12)
	for st in ["normal", "hover", "focus"]:
		theme.set_stylebox(st, "Button", sb)
	theme.set_stylebox("pressed", "Button", sb_down)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		theme.set_color(c, "Button", UiFonts.INK)
	theme.set_color("font_color", "Label", Color(1.0, 0.97, 0.9))

	var box := VBoxContainer.new()
	box.theme = theme
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(300, 0)
	box.position = Vector2(-150, -70)
	_edit_ui.add_child(box)

	var title := Label.new()
	title.text = "Atur tombol sentuh"
	title.add_theme_font_override("font", UiFonts.HAND)
	title.add_theme_font_size_override("font_size", 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var hint := Label.new()
	hint.text = "Geser tombol dengan jari ke tempat yang nyaman."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var small := Label.new()
	small.text = "Kecil"
	row.add_child(small)
	_edit_slider = HSlider.new()
	_edit_slider.min_value = 0.7
	_edit_slider.max_value = 1.6
	_edit_slider.step = 0.05
	_edit_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit_slider.custom_minimum_size = Vector2(0, 28)
	_edit_slider.value_changed.connect(func(v): GameState.settings["control_scale"] = v; _layout())
	row.add_child(_edit_slider)
	var big := Label.new()
	big.text = "Besar"
	row.add_child(big)
	box.add_child(row)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 16)
	var reset := Button.new()
	reset.text = "Atur ulang"
	reset.custom_minimum_size = Vector2(110, 30)
	reset.pressed.connect(reset_layout)
	btns.add_child(reset)
	var done := Button.new()
	done.text = "Selesai"
	done.custom_minimum_size = Vector2(110, 30)
	done.pressed.connect(finish_edit)
	btns.add_child(done)
	box.add_child(btns)
