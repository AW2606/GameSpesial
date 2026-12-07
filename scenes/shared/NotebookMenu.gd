class_name NotebookMenu
extends CanvasLayer
## Buku catatan / jeda (GDD 12): Catatan · Kuning · Pengaturan · Lanjut.
## Ikon buku kecil di pojok untuk layar sentuh (GDD 6.1).

signal closed

@export var show_icon := true

var is_open := false
var _root: Control
var _content: Control
var _tabs: Dictionary = {}
var _tab_buttons: Dictionary = {}
var _current := "kisah"
var _icon: TextureButton
var _ink := UiFonts.INK


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("notebook_menu")   # tombol Back HP membuka menu ini (Controls._on_back)
	_build()
	_root.visible = false
	if show_icon:
		_build_icon()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu") and not SceneRouter.busy:
		if is_open:
			close()
		elif show_icon:
			open("kisah")
		get_viewport().set_input_as_handled()


func open(tab: String = "kisah") -> void:
	if is_open:
		return
	is_open = true
	_reset_confirm()
	# sudah di halaman awal: tombol "Halaman awal" tidak perlu
	var cur := get_tree().current_scene
	_home_btn.visible = cur == null or cur.scene_file_path != StoryRunner.MENU_SCENE
	_refresh()
	_select(tab)
	_root.visible = true
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.2)
	get_tree().paused = true
	AudioManager.page_flip()
	if _icon:
		_icon.visible = false


func close() -> void:
	if not is_open:
		return
	is_open = false
	_root.visible = false
	get_tree().paused = false
	AudioManager.page_flip()
	if _icon:
		_icon.visible = true
	closed.emit()


func _build_icon() -> void:
	_icon = TextureButton.new()
	_icon.texture_normal = preload("res://art/ui/book_icon.png")
	_icon.ignore_texture_size = true
	_icon.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.size = Vector2(26, 24)      # 52 px di layar 2x: nyaman disentuh
	# pojok kanan atas layar (lapisan ini digeser ScreenFit ke tengah, jadi tambahkan margin-nya)
	_icon.position = Vector2(640 - 32 + ScreenFit.margin(), 6)
	_icon.modulate = Color(1, 1, 1, 0.75)
	_icon.focus_mode = Control.FOCUS_NONE
	_icon.pressed.connect(func(): open("kisah"))
	add_child(_icon)


func _label(text: String, font: Font, fs: int, color: Color = _ink) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", color)
	return l


func _flat_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.add_theme_font_override("font", UiFonts.UI)
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", Color("#6A6488"))
	b.add_theme_color_override("font_hover_color", _ink)
	b.add_theme_color_override("font_pressed_color", _ink)
	b.add_theme_color_override("font_focus_color", _ink)
	b.custom_minimum_size = Vector2(0, 24)      # 48 px di layar 2x (GDD 17)
	return b


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.05, 0.12, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var paper := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiFonts.CREAM
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 8
	paper.add_theme_stylebox_override("panel", sb)
	paper.position = Vector2(100, 28)
	paper.size = Vector2(440, 304)
	_root.add_child(paper)

	var theme := Theme.new()
	theme.default_font = UiFonts.UI
	theme.default_font_size = 11
	for cls in ["Label", "CheckBox", "Button", "OptionButton"]:
		theme.set_color("font_color", cls, _ink)
		theme.set_color("font_focus_color", cls, _ink)
		theme.set_color("font_hover_color", cls, Color("#4E4A7E"))
		theme.set_color("font_pressed_color", cls, _ink)
	paper.theme = theme

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	paper.add_child(v)

	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 18)
	v.add_child(tabs)
	for t in [["kisah", "Kisah"], ["catatan", "Catatan"], ["kuning", "Kuning"], ["pengaturan", "Pengaturan"]]:
		var b := _flat_button(t[1])
		var key: String = t[0]
		b.pressed.connect(func(): _select(key))
		tabs.add_child(b)
		_tab_buttons[key] = b

	var sep := ColorRect.new()
	sep.color = Color("#C9D2E4")
	sep.custom_minimum_size = Vector2(0, 1)
	v.add_child(sep)

	_content = Control.new()
	_content.custom_minimum_size = Vector2(408, 222)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_content)

	_tabs["kisah"] = _make_scroll()
	_tabs["catatan"] = _make_scroll()
	_tabs["kuning"] = _make_scroll()
	_tabs["pengaturan"] = _build_settings()
	for k in _tabs:
		_content.add_child(_tabs[k])

	# baris bawah: Lanjut · Halaman awal · Keluar
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 26)
	v.add_child(bottom)
	var resume := _flat_button("Lanjut")
	resume.pressed.connect(close)
	bottom.add_child(resume)
	_home_btn = _flat_button("Halaman awal")
	_home_btn.pressed.connect(func(): _confirm(_home_btn, "Halaman awal", _go_home))
	bottom.add_child(_home_btn)
	_quit_btn = _flat_button("Keluar game")
	_quit_btn.pressed.connect(func(): _confirm(_quit_btn, "Keluar game", _quit_game))
	bottom.add_child(_quit_btn)


func _make_scroll() -> ScrollContainer:
	var s := ScrollContainer.new()
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var inner := VBoxContainer.new()
	inner.name = "Inner"
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 8)
	s.add_child(inner)
	return s


func _select(tab: String) -> void:
	_current = tab
	for k in _tabs:
		_tabs[k].visible = k == tab
		var b: Button = _tab_buttons[k]
		b.add_theme_color_override("font_color", _ink if k == tab else Color("#8A84A8"))
	if _tab_buttons.has(tab):
		_tab_buttons[tab].grab_focus()


## Ringkasan kisah sejauh ini (data/recap.json): kenangan yang sudah selesai + yang sedang dimainkan.
func _refresh_story() -> void:
	var inner: VBoxContainer = _tabs["kisah"].get_node("Inner")
	for c in inner.get_children():
		c.queue_free()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/recap.json"))
	if not (data is Dictionary):
		return
	var cur := StoryRunner.ORDER.find(StoryRunner.current_memory)
	for i in StoryRunner.ORDER.size():
		var id: String = StoryRunner.ORDER[i]
		var done: bool = GameState.get_flag(id + "_done", false)
		if not done and i != cur and id != "prologue":
			continue
		for r in data.get("recap", []):
			if r.get("id") != id:
				continue
			var t := _label(str(r.get("title", "")) + ("" if done or id == "prologue" else "  · sedang berlangsung"), ControlsGuide.cute_font(850), UiFonts.size(13), Color("#C77C0E"))
			inner.add_child(t)
			var l := _label(str(r.get("text", "")), ControlsGuide.cute_font(650), UiFonts.size(11), Color("#5B4A78"))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(396, 0)
			inner.add_child(l)


func _refresh() -> void:
	_refresh_story()
	# Catatan: halaman yang sudah ditemukan, sesuai urutan di buku
	var inner: VBoxContainer = _tabs["catatan"].get_node("Inner")
	for c in inner.get_children():
		c.queue_free()
	for n in StoryRunner.notes:
		if not n.get("id") in GameState.notes_found:
			continue
		var l := _label("\n".join(n.get("lines", [])), UiFonts.HAND, UiFonts.size(17))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(396, 0)
		inner.add_child(l)

	# Kuning: toples kecil berisi benda kuning yang sudah ditemukan
	var inner2: VBoxContainer = _tabs["kuning"].get_node("Inner")
	for c in inner2.get_children():
		c.queue_free()
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	inner2.add_child(grid)
	for it in StoryRunner.items:
		var found: bool = it.get("id") in GameState.items_found
		var cell := VBoxContainer.new()
		cell.custom_minimum_size = Vector2(72, 54)
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		var slot := PanelContainer.new()
		var ssb := StyleBoxFlat.new()
		ssb.bg_color = Color(1, 0.95, 0.8, 0.6) if found else Color(0.86, 0.84, 0.9, 0.35)
		ssb.set_corner_radius_all(6)
		slot.add_theme_stylebox_override("panel", ssb)
		slot.custom_minimum_size = Vector2(32, 32)
		slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if found:
			var tr := TextureRect.new()
			tr.texture = load("res://art/sprites/items/%s.png" % it.get("id"))
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.custom_minimum_size = Vector2(24, 24)
			slot.add_child(tr)
		cell.add_child(slot)
		var l := _label(str(it.get("label")) if found else "", UiFonts.CHAT, 10)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(72, 0)
		cell.add_child(l)
		grid.add_child(cell)


# ---------------------------------------------------------------- pengaturan

func _build_settings() -> Control:
	var s := ScrollContainer.new()
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 5)
	s.add_child(v)
	_slider_row(v, "Musik", "music_volume")
	_slider_row(v, "Efek suara", "sfx_volume")
	_slider_row(v, "Suasana", "ambience_volume")
	_option_row(v, "Kecepatan teks", "text_speed", ["lambat", "normal", "cepat", "instan"])
	_option_row(v, "Ukuran teks", "text_size", ["normal", "besar"])
	if not OS.has_feature("mobile"):
		_check_row(v, "Layar penuh", "fullscreen")   # HP selalu layar penuh
	_check_row(v, "Kurangi gerak", "reduce_motion")
	if Controls.touch or OS.has_feature("mobile"):
		_controls_rows(v)
	return s


## Tombol sentuh: ukuran, posisi (digeser langsung di layar), kembalikan semula.
var _scale_slider: HSlider

func _controls_rows(v: VBoxContainer) -> void:
	var title := Label.new()
	title.text = "Tombol sentuh"
	title.add_theme_font_override("font", UiFonts.HAND)
	title.add_theme_font_size_override("font_size", 15)
	v.add_child(title)
	var h := _row(v, "Ukuran tombol")
	_scale_slider = HSlider.new()
	_scale_slider.min_value = 0.7
	_scale_slider.max_value = 1.6
	_scale_slider.step = 0.05
	_scale_slider.value = float(GameState.settings.get("control_scale", 1.0))
	_scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scale_slider.custom_minimum_size = Vector2(0, 24)
	_scale_slider.value_changed.connect(func(val): GameState.set_setting("control_scale", val))
	h.add_child(_scale_slider)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var move := _flat_button("Atur posisi tombol")
	move.pressed.connect(_edit_controls)
	row.add_child(move)
	var reset := _flat_button("Kembalikan semula")
	reset.pressed.connect(func():
		Controls.reset_layout()
		_scale_slider.set_value_no_signal(1.0)
		AudioManager.pip())
	row.add_child(reset)
	v.add_child(row)


func _edit_controls() -> void:
	_root.visible = false
	Controls.edit_layout()
	await Controls.layout_done
	if _scale_slider:
		_scale_slider.set_value_no_signal(float(GameState.settings.get("control_scale", 1.0)))
	if is_open:
		_root.visible = true


func _row(parent: Control, label: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(120, 0)
	h.add_child(l)
	parent.add_child(h)
	return h


func _slider_row(parent: Control, label: String, key: String) -> void:
	var h := _row(parent, label)
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = float(GameState.settings.get(key, 0.8))
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size = Vector2(0, 24)
	s.value_changed.connect(func(val): GameState.set_setting(key, val))
	s.drag_ended.connect(func(_c): AudioManager.pip())
	h.add_child(s)


func _option_row(parent: Control, label: String, key: String, options: Array) -> void:
	var h := _row(parent, label)
	var o := OptionButton.new()
	for opt in options:
		o.add_item(opt)
	o.selected = maxi(options.find(GameState.settings.get(key, options[0])), 0)
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.custom_minimum_size = Vector2(0, 24)
	o.item_selected.connect(func(i): GameState.set_setting(key, options[i]))
	h.add_child(o)


func _check_row(parent: Control, label: String, key: String) -> void:
	var c := CheckBox.new()
	c.text = label
	c.custom_minimum_size = Vector2(0, 24)
	c.button_pressed = bool(GameState.settings.get(key, false))
	c.toggled.connect(func(on): GameState.set_setting(key, on))
	parent.add_child(c)


# ---------------------------------------------------------------- halaman awal & keluar

var _home_btn: Button
var _quit_btn: Button
var _armed: Button = null


## Ketuk sekali → "Yakin? Ketuk lagi"; ketuk lagi dalam 3 detik → jalankan. Mencegah terpencet tak sengaja.
func _confirm(b: Button, label: String, action: Callable) -> void:
	if _armed == b:
		_reset_confirm()
		action.call()
		return
	_reset_confirm()
	_armed = b
	b.text = "Yakin? Ketuk lagi"
	b.add_theme_color_override("font_color", Color("#B0484E"))
	AudioManager.pip()
	get_tree().create_timer(3.0, true).timeout.connect(func():
		if _armed == b:
			_reset_confirm())


func _reset_confirm() -> void:
	_armed = null
	if _home_btn:
		_home_btn.text = "Halaman awal"
		_home_btn.add_theme_color_override("font_color", Color("#6A6488"))
	if _quit_btn:
		_quit_btn.text = "Keluar game"
		_quit_btn.add_theme_color_override("font_color", Color("#6A6488"))


## Kembali ke halaman awal (Mulai / Lanjutkan / ...). Kemajuan disimpan di titik terakhir.
func _go_home() -> void:
	if SceneRouter.busy:
		return
	close()
	StoryRunner.stop()
	while GameState.input_locked:
		GameState.unlock_input()
	GameState.save_game()
	SceneRouter.goto(StoryRunner.MENU_SCENE, 1.0)


## Keluar dari game (menyimpan dulu).
func _quit_game() -> void:
	GameState.save_game()
	get_tree().paused = false
	get_tree().quit()
