class_name StoryUI
extends CanvasLayer
## Penyaji teks cerita (GDD 2, 7.7, 12):
##   note   → tulisan tangan Adwa di kertas buku catatan (Caveat)
##   dialog → balon ucapan kecil di atas pembicara (Kalam)
##   screen → teks tenang di tengah layar (Nunito)
## Huruf muncul satu per satu; ketuk sekali = tampil semua, ketuk lagi = lanjut.
## Tidak ada teks yang lanjut sendiri tanpa input, kecuali jeda yang memang disengaja.
## Tambahkan satu StoryUI ke setiap scene cerita; ia mendaftarkan handler ke StoryRunner.

const NOTE_WIDTH := 470.0
const BUBBLE_MAX := 210.0
const MIN_READ_GUARD := 0.35   ## abaikan ketukan sesaat setelah teks muncul
const PHONE_OVERLAY := preload("res://scenes/shared/PhoneCallOverlay.gd")

## Siapa memakai gaya balon apa. "phone" = suara dari telepon (warna lebih pucat, gumam samar).
const PHONE_SPEAKERS := ["ibu", "adik"]

## Nama di tab balon ucapan (teks UI baru, disetujui penulis) dan warnanya.
const SPEAKER_NAMES := {
	"adwa": "Adwa", "hasya": "Hasya", "ibu": "Ibu", "adik": "Adik",
	"kakak_tingkat": "Kakak tingkat", "teman_sekamar": "Teman sekamar", "teman": "Teman",
	"dosen": "Dosen", "koorlap": "Anak Koorlap", "novalino": "Novalino",
}
const SPEAKER_COLORS := {"adwa": Color("#C0703A"), "hasya": Color("#B4587A")}
const NAME_DEFAULT_COLOR := Color("#5E5A7E")

## Perkenalan tokoh saat pertama kali terlihat: coretan nama + panah, seperti anotasi di buku harian.
const INTRO_IDS := ["kuning", "adwa", "hasya"]
const DOODLES_NOTE := ["kuning", "star", "flower", "sparkle", ""]

var _advance_pressed := false
var _holding_lock := 0
var _note_root: Control
var _note_veil: ColorRect
var _note_page: JournalPage
var _note_label: Label
var _note_dot: Label
var _note_header: Label
var _note_count := 0
var _bubble_name: Label
var _place_root: Control
var _intro_cd := 1.5
var _annotations: Array = []    # [{node, root}]
var _goal_page: JournalPage
var _goal_label: Label
var _goal_box: Line2D
var _goal_text := ""
var _goal_hint: Label
## Petunjuk di bawah tujuan dilipat setelah beberapa detik (layar tidak ramai), dan muncul lagi
## bila tugasnya belum juga maju selama GOAL_STUCK detik (pemain mungkin bingung) atau petunjuknya berganti.
## Diam saja TIDAK membuka petunjuk; yang dihitung adalah lama tugas tidak ada kemajuan.
const GOAL_FOLD_AFTER := 9.0
const GOAL_STUCK := 12.0
var _stuck_t := 0.0     # detik sejak tugas/tahap dimulai atau sejak kemajuan terakhir
var _goal_stay := false # sudah dibuka karena macet: biarkan terbuka sampai tahap berikutnya
var _goal_folded := false
## Font bulat yang lucu (Nunito tebal) untuk teks narasi penghubung.
var _cute: Font = ControlsGuide.cute_font(700)
var _goal_t := 0.0
var _choosing := false
var _waiting_advance := 0
var _screen_label: Label
var _toast: PanelContainer
var _toast_icon: TextureRect
var _toast_label: Label
var _toast_tween: Tween
var _bubble: PanelContainer
var _bubble_label: Label
var _bubble_tail: Polygon2D
var _bubble_target: Node2D
var _bubble_offset := 0.0
var _phone_overlay: Node
var _conv_partner: Node2D
var _auto_read := false
var _backlog_open := false
var _last_text_len := 0
var _hud_row: HBoxContainer
var _auto_pill: PanelContainer
var _auto_lbl: Label
var _hist_pill: PanelContainer
var _backlog_root: Control
var _backlog_panel: PanelContainer
var _backlog_list: VBoxContainer


func _ready() -> void:
	layer = 70
	add_to_group("story_ui")
	add_to_group("screen_fit_skip")      # tata letaknya sendiri memakai lebar layar (_vw())
	if get_tree():
		get_tree().root.size_changed.connect(_on_viewport_resized)
	_build_note()
	_build_screen()
	_build_bubble()
	_build_toast()
	_build_story_pills()
	_build_backlog()
	_phone_overlay = PHONE_OVERLAY.new()
	_phone_overlay._vw_fn = _vw
	add_child(_phone_overlay)
	_show_place_tag.call_deferred()
	if GameState.objective != "":
		set_objective.call_deferred(GameState.objective, false, GameState.objective_hint)
	StoryRunner.register_handler("note", show_note)
	StoryRunner.register_handler("dialog", show_dialog)
	StoryRunner.register_handler("screen", show_screen)
	StoryRunner.register_handler("objective", func(b): set_objective(str(b.get("text", "")), true, str(b.get("hint", ""))))
	StoryRunner.register_handler("hint", func(b): set_hint(str(b.get("text", ""))))
	StoryRunner.register_handler("objective_done", func(_b): await complete_objective())
	StoryRunner.register_handler("bridge", show_bridge)
	StoryRunner.register_handler("toast", func(b): toast_text(str(b.get("text", ""))))
	StoryRunner.register_handler("caption", show_caption)
	GameState.collected.connect(_on_collected)
	Controls.mode_changed.connect(_on_controls_changed)


func _exit_tree() -> void:
	if get_tree() and get_tree().root.size_changed.is_connected(_on_viewport_resized):
		get_tree().root.size_changed.disconnect(_on_viewport_resized)
	if GameState.collected.is_connected(_on_collected):
		GameState.collected.disconnect(_on_collected)
	if Controls.mode_changed.is_connected(_on_controls_changed):
		Controls.mode_changed.disconnect(_on_controls_changed)
	while _holding_lock > 0:
		_unlock()


func _wait_frame() -> bool:
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		return false
	await tree.process_frame
	return is_inside_tree()


func _wait_time(seconds: float) -> bool:
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		return false
	await tree.create_timer(seconds).timeout
	return is_inside_tree()


## Sedang menampilkan teks yang menunggu ketukan.
## Lebar layar dalam koordinat UI (640 di 16:9, lebih lebar di HP).
func _vw() -> float:
	return get_viewport().get_visible_rect().size.x


func is_showing() -> bool:
	return _holding_lock > 0


func _lock() -> void:
	_holding_lock += 1
	GameState.lock_input()


func _unlock() -> void:
	if _holding_lock > 0:
		_holding_lock -= 1
		GameState.unlock_input()


func _unhandled_input(event: InputEvent) -> void:
	if _backlog_open:
		if event.is_action_pressed("menu"):
			_toggle_backlog(false)
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("advance") or (event is InputEventScreenTouch and event.pressed):
		_advance_pressed = true


## Ketukan layar / klik untuk "lanjut" ditangkap lebih awal (di _input), karena di beberapa scene ada
## elemen layar (mis. layar laptop) yang menelan ketukan sebelum sampai ke _unhandled_input.
## Saat pilihan pertanyaan tampil, ketukan dibiarkan sampai ke tombolnya.
func _input(event: InputEvent) -> void:
	if _backlog_open or _choosing or not (is_showing() or _waiting_advance > 0):
		return
	var tap: bool = (event is InputEventScreenTouch and event.pressed) 			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if tap:
		_advance_pressed = true


func _consume_advance() -> bool:
	var p := _advance_pressed
	_advance_pressed = false
	return p


## Tunggu ketukan "lanjut" (atau maju otomatis bila mode Auto aktif).
func wait_advance() -> void:
	_advance_pressed = false
	_waiting_advance += 1
	var auto_t := clampf(1.2 + _last_text_len * 0.035, 1.8, 4.2)
	while not _consume_advance():
		if _auto_read and not _backlog_open and not _choosing:
			auto_t -= get_process_delta_time()
			if auto_t <= 0.0:
				break
		if not await _wait_frame():
			break
	_waiting_advance = maxi(0, _waiting_advance - 1)


## Ketik teks huruf demi huruf; selesai ketika lengkap atau pemain mengetuk.
func _typewrite(label: Label, text: String, pencil_sfx: bool, voice_pitch: float = 0.0) -> void:
	label.text = text
	label.visible_characters = 0
	var cps := GameState.text_cps()
	var total := label.get_total_character_count()
	if cps <= 0.0:
		label.visible_characters = -1
		return
	var shown := 0.0
	var last := 0
	var guard := MIN_READ_GUARD
	_advance_pressed = false
	while shown < total:
		var dt := get_process_delta_time()
		guard -= dt
		if guard <= 0.0 and _consume_advance():
			break
		_advance_pressed = false if guard > 0.0 else _advance_pressed
		shown += cps * dt
		var n := int(shown)
		if n != last:
			if pencil_sfx and n / 3 != last / 3:
				AudioManager.pencil()
			elif not pencil_sfx and voice_pitch > 0.0 and n / 4 != last / 4:
				AudioManager.play_sfx(Synth.pip(voice_pitch), -22.0, 1.0)
			last = n
			label.visible_characters = n
		if not await _wait_frame():
			return
	if is_instance_valid(label):
		label.visible_characters = -1


# ---------------------------------------------------------------- catatan (tulisan tangan)

func _build_note() -> void:
	_note_root = Control.new()
	_note_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_note_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_root.visible = false
	add_child(_note_root)
	_note_veil = ColorRect.new()
	_note_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_note_veil.color = Color(0.06, 0.05, 0.12, 0.24)
	_note_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_root.add_child(_note_veil)
	_note_page = JournalPage.new()
	_note_root.add_child(_note_page)
	_note_header = Label.new()
	_note_header.add_theme_font_override("font", UiFonts.CHAT)
	_note_header.add_theme_color_override("font_color", Color(UiFonts.INK, 0.5))
	_note_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_note_page.content.add_child(_note_header)
	_note_label = Label.new()
	_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_label.add_theme_font_override("font", UiFonts.HAND)
	_note_label.add_theme_color_override("font_color", UiFonts.INK)
	_note_label.add_theme_constant_override("line_spacing", -3)
	_note_page.content.add_child(_note_label)
	_note_dot = Label.new()
	_note_dot.text = "›"
	_note_dot.add_theme_font_override("font", UiFonts.UI)
	_note_dot.add_theme_color_override("font_color", Color("#A86E86"))
	_note_page.content.add_child(_note_dot)


## Tampilkan satu catatan. beat: {text} atau {lines:[...]}.
func show_note(beat: Dictionary) -> void:
	var lines: Array = beat.get("lines", [beat.get("text", "")])
	_lock()
	for line in lines:
		if not is_inside_tree():
			break
		await _note_once(str(line))
	_unlock()


func _note_once(text: String) -> void:
	_note_count += 1
	_last_text_len = text.length()
	GameState.mark_note_text_shown(text)
	GameState.add_history("note", "catatan Adwa", text)
	var fs := UiFonts.size(21)
	_note_label.add_theme_font_size_override("font_size", fs)
	var width := minf(NOTE_WIDTH * (1.08 if UiFonts.scale() > 1.0 else 1.0), _vw() - 28.0)
	var left := 44.0
	var text_w := width - left - 46.0
	var line_h := UiFonts.HAND.get_height(fs) - 3.0
	var text_size := UiFonts.HAND.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, text_w, fs, -1, \
			TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND)
	var n_lines := maxi(1, int(round(text_size.y / UiFonts.HAND.get_height(fs))))
	var top := 26.0
	var h := top + n_lines * line_h + 20.0
	# keterangan tempat kecil di pojok kanan atas (seperti tanggal di buku harian)
	var place := _place_text()
	_note_header.text = "catatan Adwa" + ("  ·  " + place if place != "" else "")
	_note_header.add_theme_font_size_override("font_size", UiFonts.size(11))
	_note_header.position = Vector2(left, 5)
	_note_header.size = Vector2(width - left - 14.0, 16)
	_note_header.visible = true
	_note_page.setup(Vector2(width, h), {"seed": _note_count + text.length(), "line_spacing": line_h,
			"line_top": top + line_h - 4.0, "margin": left - 10.0, "tapes": 1 + (_note_count % 2),
			"doodle": DOODLES_NOTE[_note_count % DOODLES_NOTE.size()], "torn": true})
	_note_page.position = Vector2((_vw() - width) / 2.0, maxf(12.0, 360.0 - h - 16.0))
	_note_label.position = Vector2(left, top - 2.0)
	_note_label.size = Vector2(text_w, h - top)
	_note_dot.position = Vector2(width - 42.0, h - 24.0)
	_note_dot.visible = false
	_note_label.text = ""
	_note_root.visible = true
	_note_root.modulate.a = 0.0
	var rot := deg_to_rad(randf_range(-1.1, 1.1))
	AudioManager.piano_note(587.33, -24.0)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_note_root, "modulate:a", 1.0, 0.3)
	tw.tween_property(_note_page, "position:y", _note_page.position.y, 0.45).from(_note_page.position.y + 26.0)
	tw.tween_property(_note_page, "rotation", rot, 0.45).from(rot + 0.05)
	await tw.finished
	if not is_inside_tree():
		return
	await _typewrite(_note_label, text, true)
	if not is_inside_tree():
		return
	# napas sebentar sebelum boleh lanjut
	if not await _wait_time(0.5):
		return
	_note_dot.visible = true
	var blink := create_tween().set_loops()
	blink.tween_property(_note_dot, "modulate:a", 0.25, 0.6)
	blink.tween_property(_note_dot, "modulate:a", 1.0, 0.6)
	await wait_advance()
	blink.kill()
	if not is_inside_tree():
		return
	var out := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	out.tween_property(_note_root, "modulate:a", 0.0, 0.3)
	out.tween_property(_note_page, "position:y", _note_page.position.y + 14.0, 0.3)
	await out.finished
	if not is_inside_tree():
		return
	_note_root.visible = false


func _place_text() -> String:
	var tree := get_tree()
	if tree == null:
		return ""
	var cur := tree.current_scene
	if cur == null:
		return ""
	var mem := StoryRunner.current_memory
	if cur is MemoryScene:
		mem = (cur as MemoryScene).memory_id
	return StoryRunner.place_for(mem, cur.name)


# ---------------------------------------------------------------- tujuan (pojok kiri atas)

## Tampilkan tujuan pemain sekarang: kertas kecil bertuliskan tangan dengan kotak centang.
## "hint" = baris kecil di bawahnya yang menjelaskan caranya (mis. "Dorong papan kayu ke genangan").
func set_objective(text: String, animate: bool = true, hint: String = "", folded: bool = false) -> void:
	if text != _goal_text or hint != GameState.objective_hint:
		_stuck_t = 0.0          # tugas atau tahap baru
		_goal_stay = false
	GameState.objective = text
	GameState.objective_hint = hint
	_goal_folded = folded
	_goal_t = 0.0
	if folded:
		hint = ""
	if _goal_page:
		_goal_page.queue_free()
		_goal_page = null
	_goal_hint = null
	_goal_text = text
	if text == "":
		return
	var fs := UiFonts.size(17)
	var hs := UiFonts.size(11)
	var tw := UiFonts.HAND.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var hint_text := ("➜ " + Controls.fmt(hint)) if hint != "" else ""
	var hint_w := 0.0
	var hint_h := 0.0
	if hint != "":
		var one := UiFonts.UI.get_string_size(hint_text, HORIZONTAL_ALIGNMENT_LEFT, -1, hs).x + 6.0
		hint_w = minf(one, 320.0)
		hint_h = UiFonts.UI.get_multiline_string_size(hint_text, HORIZONTAL_ALIGNMENT_LEFT, hint_w, hs).y
	var w := maxf(tw + 44.0, hint_w + 40.0)
	var h := 28.0 + (hint_h + 6.0 if hint != "" else 0.0)
	_goal_page = JournalPage.new()
	_goal_page.setup(Vector2(w, h), {"seed": text.length() + 3, "lines": false, "margin": 0.0,
			"tapes": 1, "torn": true})
	_goal_label = Label.new()
	_goal_label.text = text
	_goal_label.add_theme_font_override("font", UiFonts.HAND)
	_goal_label.add_theme_font_size_override("font_size", fs)
	_goal_label.add_theme_color_override("font_color", UiFonts.INK)
	_goal_label.position = Vector2(30, 1)
	_goal_page.content.add_child(_goal_label)
	if hint != "":
		_goal_hint = Label.new()
		_goal_hint.text = hint_text
		_goal_hint.add_theme_font_override("font", UiFonts.UI)
		_goal_hint.add_theme_font_size_override("font_size", hs)
		_goal_hint.add_theme_color_override("font_color", Color("#8A4E2E"))
		_goal_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_goal_hint.size = Vector2(hint_w + 4.0, hint_h)
		_goal_hint.position = Vector2(30, 25)
		_goal_page.content.add_child(_goal_hint)
	_goal_box = Line2D.new()
	_goal_box.width = 1.3
	_goal_box.default_color = Color(UiFonts.INK, 0.8)
	_goal_box.points = PackedVector2Array([Vector2(10, 9), Vector2(20, 8), Vector2(21, 19), Vector2(10, 20), Vector2(10, 9)])
	_goal_box.antialiased = true
	_goal_page.content.add_child(_goal_box)
	add_child(_goal_page)
	_goal_page.rotation_degrees = 1.2
	# layar yang isinya penting di kiri atas (mis. baris kode) meminta tujuan di kanan atas
	var right := _objective_on_right()
	var gx := (_vw() - w - 18.0) if right else 14.0
	_goal_page.position = Vector2(gx, 44.0 if right else 50.0)
	if animate:
		_goal_page.modulate.a = 0.0
		AudioManager.pencil()
		var tw2 := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw2.tween_property(_goal_page, "position:x", gx, 0.5).from(gx + (80.0 if right else -80.0))
		tw2.tween_property(_goal_page, "modulate:a", 1.0, 0.35)


func _objective_on_right() -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	var cur := tree.current_scene
	return cur != null and str(cur.get("objective_side")) == "right"


## Lipat / buka petunjuk tujuan: dilipat setelah GOAL_FOLD_AFTER detik selama pemain bergerak; dibuka lagi
## (dan dibiarkan terbuka) bila tugasnya tidak maju selama GOAL_STUCK detik.
func _update_goal_fold(delta: float) -> void:
	if _goal_page == null or GameState.objective == "" or GameState.objective_hint == "":
		return
	_goal_t += delta
	_stuck_t += delta
	if _goal_folded:
		if _stuck_t > GOAL_STUCK:
			_goal_stay = true
			set_objective(_goal_text, false, GameState.objective_hint)
			if _goal_page:
				var tw := create_tween().set_trans(Tween.TRANS_SINE)
				tw.tween_property(_goal_page, "rotation_degrees", 2.6, 0.15)
				tw.tween_property(_goal_page, "rotation_degrees", 1.2, 0.2)
				AudioManager.pencil()
		return
	if _goal_stay or _goal_t <= GOAL_FOLD_AFTER:
		return
	var tree := get_tree()
	if tree == null:
		return
	var k := tree.get_first_node_in_group("player")
	var moving := Input.is_action_pressed("move_left") or Input.is_action_pressed("move_right") 			or Input.is_action_pressed("action") or (k is CharacterBody2D and (k as CharacterBody2D).velocity.length() > 8.0)
	if moving:
		set_objective(_goal_text, false, GameState.objective_hint, true)


## Ada kemajuan pada tugas (dipanggil HintGlow.progress): hitungan "macet" diulang.
func task_progress() -> void:
	_stuck_t = 0.0


## Pemain berganti keyboard ↔ layar sentuh: tulis ulang petunjuk dengan nama tombol yang sesuai.
func _on_controls_changed(_touch: bool) -> void:
	if _goal_text != "" and GameState.objective != "":
		set_objective(_goal_text, false, GameState.objective_hint)


## Ganti petunjuk di bawah tujuan yang sedang aktif (mis. saat tahap tugas berganti). Kertasnya bergoyang
## sedikit supaya pemain melihat ada petunjuk baru.
func set_hint(hint: String) -> void:
	if _goal_text == "" or GameState.objective == "":
		return
	if hint == GameState.objective_hint:
		return
	set_objective(_goal_text, false, hint)
	if _goal_page:
		var p := _goal_page
		var tw := create_tween().set_trans(Tween.TRANS_SINE)
		tw.tween_property(p, "rotation_degrees", -1.5, 0.12)
		tw.tween_property(p, "rotation_degrees", 2.4, 0.16)
		tw.tween_property(p, "rotation_degrees", 1.2, 0.2)
		AudioManager.pencil()


## Centang tujuan, coret, lalu kertasnya terlepas.
func complete_objective() -> void:
	GameState.objective = ""
	GameState.objective_hint = ""
	_goal_text = ""
	_celebrate_screen()
	if _goal_page == null:
		return
	var page := _goal_page
	_goal_page = null
	var tick := Line2D.new()
	tick.width = 2.2
	tick.default_color = Color("#C0703A")
	tick.antialiased = true
	page.content.add_child(tick)
	var strike := Line2D.new()
	strike.width = 1.6
	strike.default_color = Color(UiFonts.INK, 0.7)
	strike.antialiased = true
	page.content.add_child(strike)
	AudioManager.pencil()
	var pts := [Vector2(11, 13), Vector2(15, 18), Vector2(24, 4)]
	for i in range(1, 4):
		if not is_instance_valid(tick):
			return
		tick.points = PackedVector2Array(pts.slice(0, i))
		if not await _wait_time(0.07):
			return
	if not is_instance_valid(page) or not is_instance_valid(strike):
		return
	var w := page.paper_size.x - 36.0
	for i in 10:
		if not is_instance_valid(strike):
			return
		strike.points = PackedVector2Array([Vector2(28, 15), Vector2(28 + w * (i + 1) / 10.0, 14)])
		if not await _wait_time(0.025):
			return
	AudioManager.chime(1318.5)
	if not await _wait_time(0.8) or not is_instance_valid(page):
		return
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(page, "position:y", page.position.y + 20.0, 0.6)
	tw.tween_property(page, "rotation_degrees", -8.0, 0.6)
	tw.tween_property(page, "modulate:a", 0.0, 0.6)
	await tw.finished
	if is_instance_valid(page):
		page.queue_free()


## Kilau kecil di sekitar Kuning saat tugas selesai.
func _celebrate_screen() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var k := tree.get_first_node_in_group("player") as Node2D
	if k and k.get_parent():
		Fx.celebrate(k.get_parent(), k.global_position + Vector2(0, -18))


# ---------------------------------------------------------------- catatan penghubung (lompatan waktu/tempat)

## Layar kertas singkat di antara dua adegan: "Sore harinya, hujan turun tiba-tiba." Tanpa ketukan wajib:
## bertahan sebentar, bisa dipercepat dengan ketukan.
func show_bridge(beat: Dictionary) -> void:
	_lock()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var bg := TextureRect.new()
	bg.texture = ChapterCard.DESK
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var text := str(beat.get("text", ""))
	var sub := str(beat.get("sub", ""))
	_last_text_len = text.length() + sub.length()
	GameState.add_history("bridge", "Narasi", text + ("\n" + sub if sub != "" else ""))
	var fs := UiFonts.size(24)
	var tw := UiFonts.HAND.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	# kalimat konteks (opsional): apa yang terjadi di antara dua adegan
	var sub_fs := UiFonts.size(12)
	var page_w := minf(tw + 80.0, 560.0)
	var sub_h := 0.0
	if sub != "":
		page_w = 500.0
		sub_h = _cute.get_multiline_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, page_w - 70.0, sub_fs, -1, 				TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y + 14.0
	var page := JournalPage.new()
	page.setup(Vector2(page_w, 90.0 + sub_h), {"seed": text.length(), "lines": sub == "", "line_top": 58.0,
			"line_spacing": 26.0, "margin": 26.0, "tapes": 2, "doodle": "sparkle", "torn": true})
	page.position = Vector2((_vw() - page.paper_size.x) / 2.0, 135.0 - sub_h / 2.0)
	page.rotation_degrees = -1.0
	root.add_child(page)
	var l := Label.new()
	l.add_theme_font_override("font", UiFonts.HAND)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", UiFonts.INK)
	l.position = Vector2(40, 28)
	l.size = Vector2(page.paper_size.x - 60.0, 40)
	page.content.add_child(l)
	var sl: Label
	if sub != "":
		sl = Label.new()
		sl.text = sub
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.add_theme_font_override("font", _cute)
		sl.add_theme_font_size_override("font_size", sub_fs)
		sl.add_theme_color_override("font_color", Color("#5B4A78"))
		sl.add_theme_constant_override("line_spacing", 1)
		sl.position = Vector2(40, 70)
		sl.size = Vector2(page_w - 70.0, sub_h)
		sl.modulate.a = 0.0
		page.content.add_child(sl)
	root.modulate.a = 0.0
	var tw2 := create_tween()
	tw2.tween_property(root, "modulate:a", 1.0, 0.6)
	await tw2.finished
	if not is_inside_tree():
		_unlock()
		return
	AudioManager.page_flip()
	await _typewrite(l, text, true)
	if not is_inside_tree():
		_unlock()
		return
	var hold := float(beat.get("hold", 2.2))
	if sl:
		create_tween().tween_property(sl, "modulate:a", 1.0, 0.8)
		hold = maxf(hold, 2.5 + sub.length() * 0.045)   # waktu cukup untuk membaca
	var t := 0.0
	_advance_pressed = false
	while t < hold and not _consume_advance():
		t += get_process_delta_time()
		if not await _wait_frame():
			_unlock()
			return
	var out := create_tween()
	out.tween_property(root, "modulate:a", 0.0, 0.7)
	await out.finished
	if is_instance_valid(root):
		root.queue_free()
	_unlock()


# ---------------------------------------------------------------- keterangan tempat (label kertas)

func _show_place_tag() -> void:
	var text := _place_text()
	if text == "":
		return
	# tunggu kartu bab dan transisi halaman selesai
	if not await _wait_time(0.6):
		return
	while is_inside_tree() and (SceneRouter.busy or StoryRunner.card.showing):
		if not await _wait_frame():
			return
	if not is_inside_tree():
		return
	var fs := UiFonts.size(12)
	var tw_text := UiFonts.CHAT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var page := JournalPage.new()
	page.setup(Vector2(tw_text + 30.0, 24.0), {"seed": text.length(), "lines": false, "margin": 0.0,
			"tapes": 1, "torn": false})
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UiFonts.CHAT)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", UiFonts.INK)
	l.position = Vector2(16, 2)
	page.content.add_child(l)
	var pin := ColorRect.new()
	pin.color = Color("#E9A800")
	pin.size = Vector2(5, 5)
	pin.position = Vector2(6, 10)
	page.content.add_child(pin)
	_place_root = page
	add_child(page)
	page.rotation_degrees = -2.0
	page.position = Vector2(14, -40)
	page.modulate.a = 0.0
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(page, "position:y", 14.0, 0.6)
	tw.tween_property(page, "modulate:a", 1.0, 0.4)
	tw.chain().tween_interval(4.5)
	tw.chain().tween_property(page, "modulate:a", 0.0, 1.2)
	tw.chain().tween_callback(page.queue_free)


# ---------------------------------------------------------------- perkenalan tokoh (anotasi)

func _intro_name(id: String) -> String:
	if id == "kuning":
		return GameConfig.CREATURE_NAME
	return str(SPEAKER_NAMES.get(id, ""))


func _check_intros() -> void:
	if is_showing():
		return   # jangan ada label nama di atas jembatan / catatan / layar teks
	var tree := get_tree()
	if tree == null:
		return
	var cands: Array = []
	for n in tree.get_nodes_in_group("npc"):
		var sid := str(n.get("speaker_id"))
		if sid == "":
			var pre := str(n.get("sprite_prefix"))
			sid = "hasya" if pre.begins_with("hasya") else ("adwa" if pre.begins_with("adwa") else "")
		if sid in INTRO_IDS:
			cands.append([sid, n])
	for n in tree.get_nodes_in_group("player"):
		cands.append(["kuning", n])
	for c in cands:
		var id: String = c[0]
		var node: Node2D = c[1]
		if GameState.get_flag("intro_" + id) or not node.is_visible_in_tree():
			continue
		if node.modulate.a < 0.6 or (node.get_parent() is CanvasItem and node.get_parent().modulate.a < 0.6):
			continue
		var p := node.get_global_transform_with_canvas().origin
		if p.x < 70.0 or p.x > _vw() - 70.0 or p.y < 70.0 or p.y > 330.0:
			continue
		GameState.set_flag("intro_" + id)
		_annotate(node, _intro_name(id), id)
		return    # satu per satu


func _annotate(node: Node2D, text: String, id: String) -> void:
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UiFonts.HAND)
	l.add_theme_font_size_override("font_size", UiFonts.size(22))
	var col: Color = SPEAKER_COLORS.get(id, GameConfig.C_PALE_YELLOW)
	if id == "kuning":
		col = GameConfig.C_YELLOW
	l.add_theme_color_override("font_color", col.lightened(0.35))
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.1, 0.9))
	l.add_theme_constant_override("outline_size", 5)
	root.add_child(l)
	var arrow := Line2D.new()
	arrow.width = 1.5
	arrow.default_color = col.lightened(0.35)
	arrow.antialiased = true
	root.add_child(arrow)
	add_child(root)
	var sz := UiFonts.HAND.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFonts.size(22))
	var h := float(node.call("bubble_height")) if node.has_method("bubble_height") else 30.0
	_annotations.append({"node": node, "root": root, "label": l, "arrow": arrow, "size": sz, "h": h})
	root.modulate.a = 0.0
	AudioManager.pencil()
	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 1.0, 0.5)
	tw.tween_interval(4.5)
	tw.tween_property(root, "modulate:a", 0.0, 1.0)
	tw.tween_callback(func(): _drop_annotation(root))


func _drop_annotation(root: Control) -> void:
	for a in _annotations.duplicate():
		if a["root"] == root:
			_annotations.erase(a)
	root.queue_free()


func _update_annotations() -> void:
	for a in _annotations:
		var node: Node2D = a["node"]
		if not is_instance_valid(node):
			continue
		var hide := is_showing()
		(a["label"] as Label).visible = not hide
		(a["arrow"] as Line2D).visible = not hide
		var p := node.get_global_transform_with_canvas().origin
		var tip := p - Vector2(0, float(a["h"]) + 4.0)
		var sz: Vector2 = a["size"]
		var right := p.x < _vw() * 0.65
		var lp := tip + Vector2(22.0 if right else -22.0 - sz.x, -34.0 - sz.y * 0.5)
		lp.x = clampf(lp.x, 10.0, maxf(10.0, _vw() - sz.x - 10.0))
		lp.y = maxf(lp.y, 4.0)
		(a["label"] as Label).position = lp.round()
		var start := Vector2(lp.x + (2.0 if right else sz.x - 2.0), lp.y + sz.y * 0.75)
		var mid := (start + tip) / 2.0 + Vector2(-8.0 if right else 8.0, 4.0)
		var pts := PackedVector2Array()
		for i in 9:
			var t := i / 8.0
			pts.append(start.lerp(mid, t).lerp(mid.lerp(tip, t), t))
		var dir := (tip - pts[7]).normalized()
		var side := Vector2(-dir.y, dir.x)
		pts.append(tip - dir * 5.0 + side * 3.5)
		pts.append(tip)
		pts.append(tip - dir * 5.0 - side * 3.5)
		(a["arrow"] as Line2D).points = pts


# ---------------------------------------------------------------- dialog (balon ucapan)

func _build_bubble() -> void:
	_bubble = PanelContainer.new()
	_bubble.visible = false
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", -3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_child(vb)
	_bubble_name = Label.new()
	_bubble_name.add_theme_font_override("font", UiFonts.CHAT_BOLD)
	_bubble_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_bubble_name)
	_bubble_label = Label.new()
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_label.add_theme_font_override("font", UiFonts.CHAT)
	_bubble_label.add_theme_color_override("font_color", UiFonts.INK)
	_bubble_label.add_theme_constant_override("line_spacing", -2)
	vb.add_child(_bubble_label)
	add_child(_bubble)
	_bubble_tail = Polygon2D.new()
	_bubble_tail.polygon = PackedVector2Array([Vector2(-4, 0), Vector2(4, 0), Vector2(0, 6)])
	_bubble_tail.visible = false
	add_child(_bubble_tail)


func _bubble_style(phone: bool, speaker: String = "") -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#E3DDEA") if phone else UiFonts.CREAM
	var accent: Color = SPEAKER_COLORS.get(speaker, Color(0.55, 0.5, 0.68))
	sb.border_color = Color(accent, 0.45)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(7)
	sb.content_margin_left = 9
	sb.content_margin_right = 9
	sb.content_margin_top = 4
	sb.content_margin_bottom = 5
	sb.shadow_color = Color(0.04, 0.05, 0.12, 0.35)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 1)
	_bubble.add_theme_stylebox_override("panel", sb)
	_bubble_tail.color = sb.bg_color


func _set_bubble_name(speaker: String, phone: bool) -> void:
	var nm := str(SPEAKER_NAMES.get(speaker, ""))
	if phone and nm != "":
		nm += " · telepon"
	_bubble_name.text = nm
	_bubble_name.visible = nm != ""
	_bubble_name.add_theme_font_size_override("font_size", UiFonts.size(10))
	_bubble_name.add_theme_color_override("font_color", SPEAKER_COLORS.get(speaker, NAME_DEFAULT_COLOR))


func _find_speaker(id: String) -> Node2D:
	var tree := get_tree()
	if tree == null:
		return null
	for n in tree.get_nodes_in_group("speaker"):
		if n.get("speaker_id") == id:
			return n
	return null


## beat: {speaker, lines:[str]} atau {lines:[{speaker, text}]}
func show_dialog(beat: Dictionary) -> void:
	_lock()
	var default_speaker := str(beat.get("speaker", ""))
	var raw_lines: Array = beat.get("lines", [])
	# Kenali partner dialog agar tokoh saling berhadapan saat berbicara
	_conv_partner = null
	var caller_id := ""
	var is_phone := str(beat.get("style", "")) == "phone"
	for entry in raw_lines:
		var sp := str(entry.get("speaker", default_speaker)) if typeof(entry) == TYPE_DICTIONARY else default_speaker
		if sp != "" and sp != "adwa":
			if caller_id == "":
				caller_id = sp
			if _conv_partner == null:
				var pnode := _find_speaker(sp)
				if pnode:
					_conv_partner = pnode
			if sp in PHONE_SPEAKERS and _find_speaker(sp) == null:
				is_phone = true
	if is_phone and _phone_overlay:
		var caller_name := str(SPEAKER_NAMES.get(caller_id, "Telepon"))
		await _phone_overlay.prompt_incoming(caller_name)
		if not is_inside_tree():
			_conv_partner = null
			_unlock()
			return
	for entry in raw_lines:
		if not is_inside_tree():
			_conv_partner = null
			_unlock()
			return
		var speaker := default_speaker
		var text := ""
		if typeof(entry) == TYPE_DICTIONARY:
			speaker = str(entry.get("speaker", default_speaker))
			text = str(entry.get("text", ""))
		else:
			text = str(entry)
		await _bubble_once(speaker, text)
		if not await _wait_time(0.15):
			_conv_partner = null
			_unlock()
			return
	if is_phone and _phone_overlay and is_inside_tree():
		await _phone_overlay.end_call()
	_conv_partner = null
	_unlock()


func _bubble_once(speaker: String, text: String) -> void:
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		return
	_last_text_len = text.length()
	var hist_name := str(SPEAKER_NAMES.get(speaker, speaker if speaker != "" else "Narasi"))
	GameState.add_history("dialog", hist_name, text)
	var target := _find_speaker(speaker)
	# Ibu/adik lewat telepon hanya bila mereka tidak ada di adegan (K1); di rumah (K3) balon biasa.
	var phone := speaker in PHONE_SPEAKERS and target == null
	if phone:
		target = _find_speaker("adwa")   # suara telepon terdengar dari ponsel Adwa
	elif target:
		# Saling berhadapan antara pembicara dan lawan bicara + gestur bicara + Kuning ikut menoleh
		var listener: Node2D = _conv_partner if speaker == "adwa" else _find_speaker("adwa")
		if listener and listener != target:
			if target.has_method("face_target"):
				target.call("face_target", listener)
			if listener.has_method("face_target"):
				listener.call("face_target", target)
		if target.has_method("speak_pulse"):
			target.call("speak_pulse", clampf(text.length() * 0.045, 0.55, 1.8))
		var kun := tree.get_first_node_in_group("player")
		if kun and kun is Node2D and "facing" in kun:
			var kdx := target.global_position.x - (kun as Node2D).global_position.x
			if absf(kdx) > 6.0:
				kun.set("facing", 1 if kdx > 0.0 else -1)
	_bubble_target = target
	_bubble_style(phone, speaker)
	_set_bubble_name(speaker, phone)
	var fs := UiFonts.size(13)
	_bubble_label.add_theme_font_size_override("font_size", fs)
	var maxw := BUBBLE_MAX * UiFonts.scale()
	var tsize := UiFonts.CHAT.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, maxw, fs)
	var nsize := UiFonts.CHAT_BOLD.get_string_size(_bubble_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiFonts.size(10))
	_bubble_label.custom_minimum_size = Vector2(minf(maxf(tsize.x, nsize.x) + 2.0, maxw), 0)
	_bubble_label.text = text
	_bubble_label.visible_characters = 0
	_bubble.reset_size()
	_bubble_offset = 46.0 if not phone else 40.0
	if target and target.has_method("bubble_height"):
		_bubble_offset = target.bubble_height()
	_bubble.visible = true
	_bubble_tail.visible = true
	_bubble.modulate.a = 0.0
	_bubble_tail.modulate.a = 0.0
	_place_bubble()
	_bubble.pivot_offset = _bubble.size * 0.5
	_bubble.scale = Vector2(0.92, 0.92)
	if phone:
		AudioManager.phone_murmur()
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bubble, "modulate:a", 1.0, 0.2)
	tw.tween_property(_bubble, "scale", Vector2.ONE, 0.22)
	tw.tween_property(_bubble_tail, "modulate:a", 1.0, 0.2)
	var vpitch := 440.0 if speaker in ["ibu", "hasya", "adik"] else (330.0 if speaker == "adwa" else 370.0)
	await _typewrite(_bubble_label, text, false, 0.0 if phone else vpitch)
	if not await _wait_time(0.25):
		return
	await wait_advance()
	if not is_inside_tree():
		return
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(_bubble, "modulate:a", 0.0, 0.18)
	tw2.tween_property(_bubble_tail, "modulate:a", 0.0, 0.18)
	await tw2.finished
	if not is_inside_tree():
		return
	_bubble.visible = false
	_bubble_tail.visible = false
	_bubble_target = null


func _process(delta: float) -> void:
	_update_goal_fold(delta)
	_follow_caption(delta)
	if is_instance_valid(_hud_row):
		_hud_row.visible = is_showing() and not _choosing and not _backlog_open
		if _hud_row.visible:
			_hud_row.reset_size()
			_hud_row.position = Vector2(_vw() - _hud_row.size.x - 46.0, 8.0)
	if _bubble.visible:
		_place_bubble()
	if not _annotations.is_empty():
		_update_annotations()
	_intro_cd -= delta
	if _intro_cd <= 0.0:
		_intro_cd = 0.4
		if not SceneRouter.busy and not StoryRunner.card.showing:
			_check_intros()


func _place_bubble() -> void:
	var anchor := Vector2(_vw() / 2.0, 150)
	if is_instance_valid(_bubble_target):
		anchor = _bubble_target.get_global_transform_with_canvas().origin - Vector2(0, _bubble_offset)
	_bubble.reset_size()
	var sz := _bubble.size
	var pos := Vector2(anchor.x - sz.x / 2.0, anchor.y - sz.y - 6.0)
	pos.x = clampf(pos.x, 10.0, maxf(10.0, _vw() - sz.x - 10.0))
	pos.y = clampf(pos.y, 8.0, maxf(8.0, 352.0 - sz.y))
	_bubble.position = pos.round()
	_bubble_tail.position = Vector2(clampf(anchor.x, pos.x + 8.0, pos.x + sz.x - 8.0), pos.y + sz.y - 0.5).round()


# ---------------------------------------------------------------- jawaban tanpa kata (K4.3)

## Balon berisi gelombang lembut, bukan teks (GDD 9.4 momen 4.3: jawaban Hasya tidak ditampilkan).
func show_wave(speaker: String) -> void:
	_lock()
	var target := _find_speaker(speaker)
	_bubble_target = target
	_bubble_style(false)
	_set_bubble_name(speaker, false)
	_bubble_label.text = ""
	_bubble_label.custom_minimum_size = Vector2(46, 12)
	_bubble_offset = target.bubble_height() if target and target.has_method("bubble_height") else 46.0
	var wave := Line2D.new()
	wave.width = 1.0
	wave.default_color = UiFonts.INK
	wave.antialiased = true
	_bubble_label.add_child(wave)
	_bubble.visible = true
	_bubble_tail.visible = true
	_bubble.modulate.a = 0.0
	_bubble_tail.modulate.a = 0.0
	_place_bubble()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_bubble, "modulate:a", 1.0, 0.25)
	tw.tween_property(_bubble_tail, "modulate:a", 1.0, 0.25)
	var t := 0.0
	var guard := 1.2
	_advance_pressed = false
	while true:
		var dt := get_process_delta_time()
		t += dt
		guard -= dt
		var pts := PackedVector2Array()
		var amp := 2.6 * (0.6 + 0.4 * sin(t * 1.7))
		for i in 23:
			var x := 2.0 + i * 2.0
			pts.append(Vector2(x, 6.0 + sin(x * 0.42 - t * 4.0) * amp * sin(PI * i / 22.0)))
		wave.points = pts
		if guard <= 0.0 and _consume_advance():
			break
		if guard > 0.0:
			_advance_pressed = false
		if not await _wait_frame():
			if is_instance_valid(wave):
				wave.queue_free()
			_unlock()
			return
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(_bubble, "modulate:a", 0.0, 0.2)
	tw2.tween_property(_bubble_tail, "modulate:a", 0.0, 0.2)
	await tw2.finished
	if is_instance_valid(wave):
		wave.queue_free()
	if not is_inside_tree():
		_unlock()
		return
	_bubble_label.custom_minimum_size = Vector2.ZERO
	_bubble.visible = false
	_bubble_tail.visible = false
	_bubble_target = null
	_unlock()


# ---------------------------------------------------------------- pilihan pertanyaan (K4.3)

## Tampilkan pilihan (teks dari GDD) di bawah layar; kembalikan indeks yang dipilih.
## Klik/ketuk, atau ←/→ lalu Spasi/Enter. Semua pilihan berujung sama (tidak ada pilihan yang salah).
func show_choices(options: Array) -> int:
	_lock()
	_choosing = true
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.position = Vector2(0, 300)
	row.size = Vector2(_vw(), 30)
	add_child(row)
	var chosen := [-1]
	var buttons: Array[Button] = []
	for i in options.size():
		var b := Button.new()
		b.text = str(options[i])
		b.add_theme_font_override("font", UiFonts.CHAT)
		b.add_theme_font_size_override("font_size", UiFonts.size(13))
		b.add_theme_color_override("font_color", UiFonts.INK)
		b.add_theme_color_override("font_hover_color", UiFonts.INK)
		b.add_theme_color_override("font_focus_color", UiFonts.INK)
		b.add_theme_color_override("font_pressed_color", UiFonts.INK)
		b.custom_minimum_size = Vector2(0, 26)
		for st in ["normal", "hover", "pressed", "focus"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = UiFonts.CREAM if st != "hover" and st != "focus" else Color("#FFF6E4")
			sb.set_corner_radius_all(8)
			sb.content_margin_left = 12
			sb.content_margin_right = 12
			sb.shadow_color = Color(0.04, 0.05, 0.12, 0.35)
			sb.shadow_size = 3
			if st == "focus":
				sb.border_color = Color("#E9C46A")
				sb.set_border_width_all(1)
			b.add_theme_stylebox_override(st, sb)
		var idx := i
		b.pressed.connect(func(): chosen[0] = idx)
		row.add_child(b)
		buttons.append(b)
	row.modulate.a = 0.0
	create_tween().tween_property(row, "modulate:a", 1.0, 0.4)
	if not await _wait_frame():
		if is_instance_valid(row):
			row.queue_free()
		_choosing = false
		_unlock()
		return 0
	buttons[0].grab_focus()
	var guard := 0.5
	_advance_pressed = false
	while chosen[0] < 0:
		guard -= get_process_delta_time()
		if guard <= 0.0 and _consume_advance():
			for i in buttons.size():
				if buttons[i].has_focus():
					chosen[0] = i
			if chosen[0] < 0:
				chosen[0] = 0
		elif guard > 0.0:
			_advance_pressed = false
		if not await _wait_frame():
			if is_instance_valid(row):
				row.queue_free()
			_choosing = false
			_unlock()
			return 0
	AudioManager.pip()
	var out := create_tween()
	out.tween_property(row, "modulate:a", 0.0, 0.3)
	await out.finished
	if is_instance_valid(row):
		row.queue_free()
	_choosing = false
	_unlock()
	return chosen[0]


# ---------------------------------------------------------------- teks layar (UI)

func _build_screen() -> void:
	_screen_label = Label.new()
	_screen_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_screen_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_screen_label.add_theme_font_override("font", UiFonts.UI)
	_screen_label.add_theme_color_override("font_color", UiFonts.CREAM)
	_screen_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_label.visible = false
	add_child(_screen_label)


## beat: {text, hold?}. Muncul pelan, bertahan sampai diketuk (atau hold detik), lalu pudar.
func show_screen(beat: Dictionary) -> void:
	_lock()
	_screen_label.add_theme_font_size_override("font_size", UiFonts.size(int(beat.get("size", 13))))
	_screen_label.add_theme_font_override("font", UiFonts.HAND if beat.get("style", "") == "hand" else UiFonts.UI)
	_screen_label.text = str(beat.get("text", ""))
	_screen_label.visible = true
	_screen_label.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(_screen_label, "modulate:a", 0.9, 1.6).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if not is_inside_tree():
		_unlock()
		return
	var hold := float(beat.get("hold", 3.5))
	var t := 0.0
	_advance_pressed = false
	while t < hold and not _consume_advance():
		t += get_process_delta_time()
		if not await _wait_frame():
			_unlock()
			return
	var tw2 := create_tween()
	tw2.tween_property(_screen_label, "modulate:a", 0.0, 1.4).set_trans(Tween.TRANS_SINE)
	await tw2.finished
	if is_instance_valid(_screen_label):
		_screen_label.visible = false
	_unlock()


# ---------------------------------------------------------------- notifikasi koleksi

func _build_toast() -> void:
	_toast = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.969, 0.933, 0.863, 0.94)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 8
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	_toast.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	_toast_icon = TextureRect.new()
	_toast_icon.custom_minimum_size = Vector2(12, 12)
	_toast_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_toast_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	h.add_child(_toast_icon)
	_toast_label = Label.new()
	_toast_label.add_theme_font_override("font", UiFonts.CHAT)
	_toast_label.add_theme_color_override("font_color", UiFonts.INK)
	h.add_child(_toast_label)
	_toast.add_child(h)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	add_child(_toast)


func _on_collected(kind: String, id: String) -> void:
	if kind != "item":
		return
	var it := StoryRunner.get_item(id)
	_toast_label.text = str(it.get("label", id))
	_toast_label.add_theme_font_size_override("font_size", UiFonts.size(12))
	var hires := "res://art/painted/items/%s.png" % id
	if ResourceLoader.exists(hires):
		_toast_icon.texture = load(hires)
		_toast_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_toast_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_toast_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_toast_icon.custom_minimum_size = Vector2(18, 18)
	else:
		_toast_icon.texture = load("res://art/sprites/items/%s.png" % id)
	_pop_toast()


## Kabar singkat di atas layar (mis. kemampuan baru Kuning).
func toast_text(text: String, icon: Texture2D = null) -> void:
	_toast_label.text = text
	_toast_label.add_theme_font_size_override("font_size", UiFonts.size(12))
	_toast_icon.texture = icon if icon else preload("res://art/ui/journal/doodle_kuning.png")
	_toast_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_toast_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_toast_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_toast_icon.custom_minimum_size = Vector2(18, 18)
	_pop_toast()


func _pop_toast() -> void:
	_toast.reset_size()
	_toast.visible = true
	_toast.position = Vector2((_vw() - _toast.size.x) / 2.0, -24.0)
	_toast.modulate.a = 0.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_toast_tween.set_parallel(true)
	_toast_tween.tween_property(_toast, "position:y", 12.0, 0.45)
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.45)
	_toast_tween.chain().tween_interval(2.4)
	_toast_tween.chain().tween_property(_toast, "modulate:a", 0.0, 0.8)
	_toast_tween.chain().tween_callback(func(): _toast.visible = false)


# ---------------------------------------------------------------- keterangan cerita (narator)

## Keterangan singkat di atas layar: menjelaskan apa yang sedang terjadi tanpa menghentikan permainan.
## beat: {text, hold?, wait?}. Tidak mengunci input; "wait": true menunggu sampai keterangan selesai.
## Keterangan narasi selalu diletakkan CAPTION_GAP di bawah kertas tujuan (yang tingginya berubah saat
## petunjuknya dilipat/dibuka), supaya dua kartu tidak saling mepet.
const CAPTION_GAP := 16.0
const CAPTION_MIN_Y := 64.0
var _caption: Control


func _caption_y() -> float:
	var tree := get_tree()
	var cur := tree.current_scene if tree else null
	if cur != null and str(cur.name) in ["CodeStage", "Editor"]:
		if _caption and is_instance_valid(_caption):
			return 350.0 - _caption.size.y
		return 304.0
	var y := CAPTION_MIN_Y
	if _goal_page and is_instance_valid(_goal_page) and _goal_page.visible:
		y = maxf(y, _goal_page.position.y + _goal_page.size.y + CAPTION_GAP)
	return y


func _follow_caption(delta: float) -> void:
	if _caption == null or not is_instance_valid(_caption):
		_caption = null
		return
	_caption.position.y = move_toward(_caption.position.y, _caption_y(), delta * 160.0)


func show_caption(beat: Dictionary) -> void:
	var text := str(beat.get("text", ""))
	if text == "":
		return
	var fs := UiFonts.size(11)
	var w := minf(400.0, _cute.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 40.0)
	var th := _cute.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w - 32.0, fs, -1, 			TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y
	var page := JournalPage.new()
	page.setup(Vector2(w, th + 18.0), {
		"seed": text.length() * 3, "lines": false, "margin": 0.0,
		"tapes": 0, "torn": false, "color": Color(0.97, 0.94, 0.87, 0.78),
	})
	_caption = page
	page.position = Vector2((_vw() - w) / 2.0, _caption_y())   # di bawah kertas tujuan / bawah layar kode
	page.rotation_degrees = 0.0
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", _cute)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", Color("#5B4A78"))
	l.position = Vector2(16, 8)
	l.size = Vector2(w - 32.0, th)
	page.content.add_child(l)
	page.modulate.a = 0.0
	var hold := float(beat.get("hold", 3.0 + text.length() * 0.05))
	var tw := create_tween()
	tw.tween_property(page, "modulate:a", 0.78, 0.6)
	tw.tween_interval(hold)
	tw.tween_property(page, "modulate:a", 0.0, 0.8)
	tw.tween_callback(page.queue_free)
	if beat.get("wait", false):
		await tw.finished


# ---------------------------------------------------------------- riwayat (backlog) & auto-read

func _make_story_pill(text: String, on_tap: Callable) -> Array:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.11, 0.22, 0.78)
	sb.border_color = Color("#E9C46A", 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 2
	sb.content_margin_bottom = 3
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", UiFonts.UI)
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", Color("#F7EEDC"))
	p.add_child(l)
	p.gui_input.connect(func(ev: InputEvent):
		var pressed: bool = (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) \
			or (ev is InputEventScreenTouch and ev.pressed)
		if pressed:
			get_viewport().set_input_as_handled()
			on_tap.call())
	return [p, l]


func _build_story_pills() -> void:
	_hud_row = HBoxContainer.new()
	_hud_row.add_theme_constant_override("separation", 6)
	_hud_row.visible = false
	var hp := _make_story_pill("Riwayat", func(): _toggle_backlog(true))
	_hist_pill = hp[0]
	_hud_row.add_child(_hist_pill)
	var ap := _make_story_pill("Auto: Off", func(): _toggle_auto_read())
	_auto_pill = ap[0]
	_auto_lbl = ap[1]
	_hud_row.add_child(_auto_pill)
	add_child(_hud_row)


func _toggle_auto_read() -> void:
	_auto_read = not _auto_read
	AudioManager.pip()
	if is_instance_valid(_auto_lbl):
		_auto_lbl.text = "Auto: On" if _auto_read else "Auto: Off"
		_auto_lbl.add_theme_color_override("font_color", Color("#3B2B0A") if _auto_read else Color("#F7EEDC"))
	if is_instance_valid(_auto_pill):
		var sb := (_auto_pill.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.bg_color = Color("#F5CF6E", 0.94) if _auto_read else Color(0.12, 0.11, 0.22, 0.78)
		_auto_pill.add_theme_stylebox_override("panel", sb)


func _build_backlog() -> void:
	_backlog_root = Control.new()
	_backlog_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backlog_root.visible = false
	_backlog_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backlog_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.05, 0.12, 0.68)
	dim.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT):
			_toggle_backlog(false))
	_backlog_root.add_child(dim)

	_backlog_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiFonts.CREAM
	sb.border_color = Color("#D6C3A0")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_backlog_panel.add_theme_stylebox_override("panel", sb)
	var pw := minf(448.0, _vw() - 28.0)
	_backlog_panel.position = Vector2((_vw() - pw) / 2.0, 30)
	_backlog_panel.size = Vector2(pw, 300)
	_backlog_root.add_child(_backlog_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_backlog_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title := Label.new()
	title.text = "Riwayat Cerita"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", UiFonts.HAND)
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#A86E86"))
	hdr.add_child(title)
	var close_pill := _make_story_pill("Tutup", func(): _toggle_backlog(false))[0] as PanelContainer
	hdr.add_child(close_pill)

	var sep := ColorRect.new()
	sep.color = Color("#D6C3A0")
	sep.custom_minimum_size = Vector2(0, 1)
	vb.add_child(sep)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(sc)
	_backlog_list = VBoxContainer.new()
	_backlog_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_backlog_list.add_theme_constant_override("separation", 6)
	sc.add_child(_backlog_list)


func _on_viewport_resized() -> void:
	if is_instance_valid(_backlog_panel):
		var pw := minf(448.0, _vw() - 28.0)
		_backlog_panel.size.x = pw
		_backlog_panel.position.x = (_vw() - pw) / 2.0


func _toggle_backlog(open_it: bool) -> void:
	_backlog_open = open_it
	if open_it:
		move_child(_backlog_root, -1)
		_on_viewport_resized()
		for c in _backlog_list.get_children():
			c.queue_free()
		if GameState.dialog_history.is_empty():
			var empty_l := Label.new()
			empty_l.text = "Belum ada percakapan atau catatan di sesi ini."
			empty_l.add_theme_font_override("font", UiFonts.CHAT)
			empty_l.add_theme_font_size_override("font_size", 12)
			empty_l.add_theme_color_override("font_color", Color("#6B5F88"))
			_backlog_list.add_child(empty_l)
		else:
			for h in GameState.dialog_history:
				var row := VBoxContainer.new()
				row.add_theme_constant_override("separation", 1)
				var sp := Label.new()
				sp.text = str(h.get("speaker", ""))
				sp.add_theme_font_override("font", UiFonts.CHAT_BOLD)
				sp.add_theme_font_size_override("font_size", 10)
				sp.add_theme_color_override("font_color", Color("#B4587A") if h.get("kind", "") == "dialog" else Color("#C0703A"))
				row.add_child(sp)
				var tx := Label.new()
				tx.text = str(h.get("text", ""))
				tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				tx.custom_minimum_size = Vector2(400, 0)
				tx.add_theme_font_override("font", UiFonts.HAND if h.get("kind", "") == "note" else UiFonts.CHAT)
				tx.add_theme_font_size_override("font_size", 16 if h.get("kind", "") == "note" else 12)
				tx.add_theme_color_override("font_color", UiFonts.INK)
				row.add_child(tx)
				_backlog_list.add_child(row)
	_backlog_root.visible = open_it
	AudioManager.page_flip()
