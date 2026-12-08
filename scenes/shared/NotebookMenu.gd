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
		if get_tree():
			get_tree().root.size_changed.connect(_reposition_icon)


func _exit_tree() -> void:
	if get_tree() and get_tree().root.size_changed.is_connected(_reposition_icon):
		get_tree().root.size_changed.disconnect(_reposition_icon)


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
	_reposition_icon()
	_icon.modulate = Color(1, 1, 1, 0.75)
	_icon.focus_mode = Control.FOCUS_NONE
	_icon.pressed.connect(func(): open("kisah"))
	add_child(_icon)


func _reposition_icon() -> void:
	if is_instance_valid(_icon):
		_icon.position = Vector2(640.0 - 34.0 + ScreenFit.margin(), 6.0)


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
	tabs.add_theme_constant_override("separation", 10)
	v.add_child(tabs)
	for t in [["kisah", "Kisah"], ["catatan", "Catatan"], ["kuning", "Kuning"], ["musik", "Musik"], ["pengaturan", "Pengaturan"]]:
		var b := _flat_button(t[1])
		b.add_theme_font_size_override("font_size", 11)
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
	_tabs["musik"] = _make_scroll()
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


const POLAROID_META := {
	"prologue": {
		"tex": "res://art/ui/journal/doodle_kuning.png",
		"caption": "Setetes Tinta",
		"sticky": "Dari halaman kosong inilah Kuning lahir menemani Adwa."
	},
	"memory_1": {
		"tex": "res://art/painted/k1/ground.png",
		"region": Rect2(100, 120, 480, 320),
		"caption": "Gerbang ITERA · Pagi",
		"sticky": "Koper berat, anak tangga TB2, dan kopi yang menjadi teman."
	},
	"memory_2": {
		"tex": "res://art/sprites/laptop_green.png",
		"caption": "TB2–TB4 · Siang & Senja",
		"sticky": "Satu titik koma ketemu, lalu satu nama mulai sering tinggal."
	},
	"memory_3": {
		"tex": "res://art/painted/pal2/dorm_building.png",
		"region": Rect2(760, 280, 720, 480),
		"caption": "Kamar Baru",
		"sticky": "Jalan yang kosong membuat langkah kecil terasa lebih panjang."
	},
	"memory_4": {
		"tex": "res://art/painted/k1/tb4_balcony.png",
		"caption": "LDOP & Kepanitiaan",
		"sticky": "Dua sekretaris di dua sisi ruang; senyummu tertinggal di SOP."
	},
	"memory_5": {
		"tex": "res://art/painted/pal0/far_city.png",
		"region": Rect2(200, 180, 720, 460),
		"caption": "Bahasa Kode & Senja",
		"sticky": "\"Coba aja dulu\" — empat kata yang mengubah segalanya."
	},
	"epilogue": {
		"tex": "res://art/painted/items/bunga_kuning.png",
		"caption": "8 Desember · Untuk Hasya",
		"sticky": "Buku kecil dan semua hal kuning yang disimpan untukmu."
	},
}

const ITEM_NOTES := {
	"bunga_kuning": "Tumbuh kecil di dekat gerbang ITERA, menyala seperti tanda hari pertama.",
	"kaus_kaki_kuning": "Kaus kaki sebelah yang nyasar di rak sepatu lantai tiga TB2.",
	"pensil_kuning": "Pensil yang mencatat kata-kata kecil sebelum hilang diterbangkan waktu.",
	"layang_layang_kuning": "Terbang tinggi di atas GKU, seperti harapan yang belum berani diucap.",
	"selotip_kuning": "Mengikat kardus pindahan sambil menyimpan kenangan jalan setapak.",
	"bunga_di_jendela": "Melewatkan senja sendirian di jendela kamar baru.",
	"pita_kuning": "Terselip di antara berkas acara, pengingat hari-hari sibuk yang hangat.",
	"gantungan_kunci_rajut_kuning": "Menggantung tenang sepulang malam kepanitiaan.",
	"balon_kuning": "Ringan dan sedikit nekat, seperti keputusan berhenti bersembunyi.",
	"bintang_kertas_kuning": "Satu bintang lipat untuk hari yang akhirnya disapa.",
}

const JUKEBOX_TRACKS := [
	{"id": "menu", "title": "Halaman Pertama", "sub": "Layar judul · senja yang tenang", "unlock": "prologue", "files": ["res://audio/music/menu.ogg"], "layers": 1},
	{"id": "k1", "title": "Embun di Gerbang", "sub": "Kenangan 1 · langkah awal di ITERA", "unlock": "memory_1", "files": ["res://audio/music/k1_piano.ogg", "res://audio/music/k1_melody.ogg", "res://audio/music/k1_pad.ogg"], "layers": 2},
	{"id": "k2", "title": "Hampir Menyapa", "sub": "Kenangan 2 · jalan setapak siang & senja", "unlock": "memory_2", "files": ["res://audio/music/k2_piano.ogg", "res://audio/music/k2_melody.ogg", "res://audio/music/k2_pad.ogg"], "layers": 3},
	{"id": "k3", "title": "Jejak yang Memudar", "sub": "Kenangan 3 · kamar baru & hujan rindu", "unlock": "memory_3", "files": ["res://audio/music/k3_piano.ogg", "res://audio/music/k3_pad.ogg"], "layers": 2},
	{"id": "k4", "title": "Langit yang Sama", "sub": "Kenangan 4 · LDOP & malam SOP", "unlock": "memory_4", "files": ["res://audio/music/k4_piano.ogg", "res://audio/music/k4_melody.ogg", "res://audio/music/k4_pad.ogg"], "layers": 3},
	{"id": "k5", "title": "Bahasa yang Jujur", "sub": "Kenangan 5 · pesan kuning & sapa", "unlock": "memory_5", "files": ["res://audio/music/k5_piano.ogg", "res://audio/music/k5_melody.ogg", "res://audio/music/k5_pad.ogg"], "layers": 3},
	{"id": "hasya_jukebox", "title": "Tema Hasya", "sub": "Kotak musik · melodi lengkap di senja", "unlock": "memory_5", "files": ["res://audio/music/hasya_theme.ogg"], "layers": 1},
	{"id": "credits", "title": "8 Desember", "sub": "Penutup · semua yang kuning untukmu", "unlock": "epilogue", "files": ["res://audio/music/credits.ogg"], "layers": 1},
]

var _item_detail_lbl: Label


func _polaroid_tex(meta: Dictionary) -> Texture2D:
	var path := str(meta.get("tex", ""))
	if path == "" or not ResourceLoader.exists(path):
		return null
	var base: Texture2D = load(path)
	if base == null:
		return null
	if meta.has("region"):
		var at := AtlasTexture.new()
		at.atlas = base
		at.region = meta["region"]
		return at
	return base


func _card_style(bg: Color = Color("#FFF9EE"), border: Color = Color("#D9CEB8")) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0.18, 0.14, 0.25, 0.12)
	sb.shadow_size = 3
	return sb


## Ringkasan kisah ala Scrapbook + Polaroid + Pilih Kenangan.
func _refresh_story() -> void:
	var inner: VBoxContainer = _tabs["kisah"].get_node("Inner")
	for c in inner.get_children():
		c.queue_free()
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/recap.json"))
	if not (data is Dictionary):
		return
	var cur_mem := StoryRunner.current_memory if StoryRunner.running else GameState.current_memory
	for i in StoryRunner.ORDER.size():
		var id: String = StoryRunner.ORDER[i]
		var unlocked: bool = GameState.is_memory_unlocked(id)
		var done: bool = GameState.get_flag(id + "_done", false)
		var is_cur: bool = id == cur_mem and not done
		var title_txt := ""
		var body_txt := ""
		for r in data.get("recap", []):
			if r.get("id") == id:
				title_txt = str(r.get("title", ""))
				body_txt = str(r.get("text", ""))
				break
		if not unlocked:
			var lock_card := PanelContainer.new()
			lock_card.add_theme_stylebox_override("panel", _card_style(Color("#EFE8DC", 0.55), Color("#D2C9B8", 0.6)))
			var ll := _label("Kenangan berikutnya — belum terbuka", ControlsGuide.cute_font(650), UiFonts.size(10), Color("#8B839F"))
			lock_card.add_child(ll)
			inner.add_child(lock_card)
			continue

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _card_style())
		inner.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		# Bingkai Polaroid di sebelah kiri
		var meta: Dictionary = POLAROID_META.get(id, {})
		var frame := PanelContainer.new()
		frame.custom_minimum_size = Vector2(92, 76)
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color("#FFFEFA")
		psb.border_color = Color("#DFD5C2")
		psb.set_border_width_all(1)
		psb.set_corner_radius_all(3)
		psb.content_margin_left = 4
		psb.content_margin_right = 4
		psb.content_margin_top = 5
		psb.content_margin_bottom = 4
		psb.shadow_color = Color(0.12, 0.1, 0.2, 0.16)
		psb.shadow_size = 3
		frame.add_theme_stylebox_override("panel", psb)
		var pvb := VBoxContainer.new()
		pvb.add_theme_constant_override("separation", 2)
		frame.add_child(pvb)
		var tape := ColorRect.new()
		tape.color = Color("#F6D468", 0.8) if i % 2 == 0 else Color("#E9B2C3", 0.8)
		tape.custom_minimum_size = Vector2(28, 3)
		tape.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pvb.add_child(tape)
		var tr := TextureRect.new()
		tr.texture = _polaroid_tex(meta)
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.custom_minimum_size = Vector2(82, 46)
		pvb.add_child(tr)
		var cap := _label(str(meta.get("caption", "")), UiFonts.HAND, UiFonts.size(10), Color("#5B4A78"))
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pvb.add_child(cap)
		hb.add_child(frame)

		# Info kenangan + tombol Mainkan di kanan
		var rv := VBoxContainer.new()
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rv.add_theme_constant_override("separation", 3)
		hb.add_child(rv)
		var top_row := HBoxContainer.new()
		rv.add_child(top_row)
		var badge := " · ✓ Selesai" if done else (" · ● Berlangsung" if is_cur else "")
		var t := _label(title_txt + badge, ControlsGuide.cute_font(850), UiFonts.size(12), Color("#C77C0E"))
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_row.add_child(t)
		var play_btn := _pill_button("Mainkan")
		var mem_id := id
		play_btn.pressed.connect(func(): _play_memory(mem_id))
		top_row.add_child(play_btn)

		var l := _label(body_txt, ControlsGuide.cute_font(650), UiFonts.size(10), Color("#5B4A78"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rv.add_child(l)
		var sticky := str(meta.get("sticky", ""))
		if sticky != "":
			var st_box := PanelContainer.new()
			st_box.add_theme_stylebox_override("panel", _card_style(Color("#FFF2B8", 0.7), Color("#E5C76B", 0.7)))
			var sl := _label("✎ " + sticky, UiFonts.HAND, UiFonts.size(12), Color("#5D4822"))
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			st_box.add_child(sl)
			rv.add_child(st_box)


func _pill_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", UiFonts.UI)
	b.add_theme_font_size_override("font_size", 10)
	b.add_theme_color_override("font_color", Color("#4B3B16"))
	b.add_theme_color_override("font_hover_color", Color("#2D2108"))
	b.add_theme_color_override("font_focus_color", Color("#2D2108"))
	b.add_theme_color_override("font_pressed_color", Color("#2D2108"))
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#FFE38B") if st == "normal" else Color("#FFD24C")
		sb.border_color = Color("#D6AA38")
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(10)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
		b.add_theme_stylebox_override(st, sb)
	return b


func _play_memory(memory_id: String) -> void:
	if SceneRouter.busy:
		return
	close()
	StoryRunner.stop()
	while GameState.input_locked:
		GameState.unlock_input()
	GameState.save_game()
	AudioManager.chime(1174.66)
	StoryRunner.play(memory_id)


func _refresh_music() -> void:
	var inner: VBoxContainer = _tabs["musik"].get_node("Inner")
	for c in inner.get_children():
		c.queue_free()
	var hdr := HBoxContainer.new()
	var active_name := AudioManager.music_key if AudioManager.music_key != "" else "—"
	var info := _label("Pemutar lagu kenangan · sedang diputar: " + active_name, ControlsGuide.cute_font(700), UiFonts.size(10), Color("#6A6488"))
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(info)
	var stop_btn := _pill_button("Hentikan")
	stop_btn.pressed.connect(func():
		AudioManager.stop_music(0.8)
		AudioManager.stop_hasya_theme(0.8)
		_refresh_music())
	hdr.add_child(stop_btn)
	inner.add_child(hdr)

	for tr_data in JUKEBOX_TRACKS:
		var unlocked: bool = GameState.is_memory_unlocked(str(tr_data["unlock"]))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _card_style(Color("#FFF9EE") if unlocked else Color("#EFE8DC", 0.55)))
		inner.add_child(card)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 1)
		row.add_child(vb)
		var title := str(tr_data["title"]) if unlocked else "Lagu belum terbuka"
		var sub := str(tr_data["sub"]) if unlocked else "Terbuka saat mencapai kenangan terkait"
		vb.add_child(_label("♪ " + title, ControlsGuide.cute_font(850), UiFonts.size(11), Color("#4A3F6E") if unlocked else Color("#8B839F")))
		vb.add_child(_label(sub, ControlsGuide.cute_font(600), UiFonts.size(10), Color("#6A6488")))
		if unlocked:
			var playing_now := AudioManager.music_key == str(tr_data["id"])
			var btn := _pill_button("❚❚ Diputar" if playing_now else "▶ Putar")
			var spec: Dictionary = tr_data
			btn.pressed.connect(func():
				AudioManager.stop_hasya_theme(0.3)
				AudioManager.play_music_files(str(spec["id"]), spec["files"], int(spec["layers"]))
				AudioManager.pip()
				_refresh_music())
			row.add_child(btn)


func _refresh() -> void:
	_refresh_story()
	_refresh_music()
	# Catatan: halaman yang sudah ditemukan, tampil sebagai kartu jurnal rapi
	var inner: VBoxContainer = _tabs["catatan"].get_node("Inner")
	for c in inner.get_children():
		c.queue_free()
	inner.add_child(_label("%d / %d halaman catatan ditemukan" % [GameState.notes_found.size(), StoryRunner.notes.size()],
			ControlsGuide.cute_font(750), UiFonts.size(10), Color("#7D6B8E")))
	for idx in StoryRunner.notes.size():
		var n: Dictionary = StoryRunner.notes[idx]
		if not n.get("id") in GameState.notes_found:
			continue
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _card_style())
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 2)
		card.add_child(cv)
		cv.add_child(_label("Halaman %02d" % (idx + 1), ControlsGuide.cute_font(750), UiFonts.size(10), Color("#A86E86")))
		var l := _label("\n".join(n.get("lines", [])), UiFonts.HAND, UiFonts.size(16))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(376, 0)
		cv.add_child(l)
		inner.add_child(card)

	# Kuning: toples kecil berisi benda kuning yang sudah ditemukan + refleksi saat diklik
	var inner2: VBoxContainer = _tabs["kuning"].get_node("Inner")
	for c in inner2.get_children():
		c.queue_free()
	inner2.add_child(_label("%d / %d benda kuning tersimpan di toples · ketuk benda untuk melihat ceritanya" % [GameState.items_found.size(), StoryRunner.items.size()],
			ControlsGuide.cute_font(700), UiFonts.size(10), Color("#8B691E")))
	var pbar_bg := ColorRect.new()
	pbar_bg.color = Color("#E7DEC8")
	pbar_bg.custom_minimum_size = Vector2(380, 5)
	inner2.add_child(pbar_bg)
	var pbar_fill := ColorRect.new()
	pbar_fill.color = Color("#F2BD38")
	var ratio := float(GameState.items_found.size()) / maxf(1.0, float(StoryRunner.items.size()))
	pbar_fill.size = Vector2(380.0 * ratio, 5.0)
	pbar_bg.add_child(pbar_fill)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	inner2.add_child(grid)
	for it in StoryRunner.items:
		var item_id := str(it.get("id", ""))
		var found: bool = item_id in GameState.items_found
		var cell := VBoxContainer.new()
		cell.custom_minimum_size = Vector2(72, 54)
		cell.alignment = BoxContainer.ALIGNMENT_CENTER
		var slot := PanelContainer.new()
		var ssb := StyleBoxFlat.new()
		ssb.bg_color = Color(1, 0.95, 0.8, 0.85) if found else Color(0.86, 0.84, 0.9, 0.35)
		if found:
			ssb.border_color = Color("#E4BA4E")
			ssb.set_border_width_all(1)
		ssb.set_corner_radius_all(6)
		slot.add_theme_stylebox_override("panel", ssb)
		slot.custom_minimum_size = Vector2(34, 34)
		slot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if found:
			var tr := TextureRect.new()
			var hires := "res://art/painted/items/%s.png" % item_id
			if ResourceLoader.exists(hires):
				tr.texture = load(hires)
				tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			else:
				tr.texture = load("res://art/sprites/items/%s.png" % item_id)
				tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.custom_minimum_size = Vector2(26, 26)
			slot.add_child(tr)
			slot.gui_input.connect(func(ev: InputEvent):
				if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
					AudioManager.chime(1046.5)
					if is_instance_valid(_item_detail_lbl):
						_item_detail_lbl.text = "%s — %s" % [str(it.get("label", item_id)), str(ITEM_NOTES.get(item_id, ""))])
		cell.add_child(slot)
		var l := _label(str(it.get("label")) if found else "", UiFonts.CHAT, 10)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(72, 0)
		cell.add_child(l)
		grid.add_child(cell)

	var detail_card := PanelContainer.new()
	detail_card.add_theme_stylebox_override("panel", _card_style(Color("#FFF5D6", 0.8), Color("#E5C76B", 0.75)))
	_item_detail_lbl = _label("Ketuk salah satu benda kuning di atas untuk membaca catatannya." if not GameState.items_found.is_empty() else "Belum ada benda kuning yang masuk ke toples.",
			UiFonts.HAND, UiFonts.size(13), Color("#5D4822"))
	_item_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_card.add_child(_item_detail_lbl)
	inner2.add_child(detail_card)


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
	var tree := get_tree()
	if tree:
		tree.create_timer(3.0, true).timeout.connect(func():
			if is_instance_valid(self) and _armed == b:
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
