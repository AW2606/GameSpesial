class_name ChapterCard
extends CanvasLayer
## Kartu pembuka tiap kenangan (polesan sebelum M7): halaman buku harian di atas meja kayu.
## Berisi urutan kenangan, judul (GDD), rentang bab, satu kalimat pembuka dari novel (persis),
## dan keterangan waktu/tempat. Dibuat oleh StoryRunner; tampil di atas transisi halaman.
##
## Alur: present(card, title) menunggu ketukan → release() setelah scene pertama siap.

const DESK := preload("res://art/ui/journal/desk.png")
const ROSE := Color("#A86E86")
const PAGE := Vector2(340, 300)

var showing := false
var _bg: TextureRect
var _page: JournalPage
var _hint: Label
var _advance := false


func _ready() -> void:
	layer = 101
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("chapter_card")
	_bg = TextureRect.new()
	_bg.texture = DESK
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.visible = false
	add_child(_bg)


func _unhandled_input(event: InputEvent) -> void:
	if not showing:
		return
	if event.is_action_pressed("advance") or (event is InputEventScreenTouch and event.pressed) \
			or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		_advance = true
		get_viewport().set_input_as_handled()


func _label(text: String, font: Font, fs: int, color: Color, width: float) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", UiFonts.size(fs))
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.modulate.a = 0.0
	return l


## card: {heading, chapters, quote, when, seed}
func present(card: Dictionary, title: String) -> void:
	showing = true
	GameState.lock_input()
	if _page:
		_page.queue_free()
	_bg.visible = true
	_bg.modulate.a = 0.0
	_page = JournalPage.new()
	add_child(_page)
	var psize := PAGE * (1.06 if UiFonts.scale() > 1.0 else 1.0)
	_page.setup(psize, {"seed": int(card.get("seed", 1)), "doodle": "kuning", "tapes": 2,
			"line_top": 999.0, "margin": 0.0, "torn": true})
	_page.position = Vector2((640.0 - psize.x) / 2.0, (360.0 - psize.y) / 2.0)
	_page.rotation_degrees = -1.2
	_page.modulate.a = 0.0

	var w := psize.x - 56.0
	var box := VBoxContainer.new()
	box.position = Vector2(28, 22)
	box.size = Vector2(w, psize.y - 64.0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.content.add_child(box)
	var parts: Array[Control] = []
	parts.append(_label(str(card.get("heading", "")), UiFonts.CHAT_BOLD, 13, ROSE, w))
	parts.append(_label(title, UiFonts.HAND, 32 if title.length() < 18 else 29, UiFonts.INK, w))
	parts.append(_label(str(card.get("chapters", "")), UiFonts.UI, 11, Color(UiFonts.INK, 0.6), w))
	var swirl := TextureRect.new()
	swirl.texture = JournalPage.DOODLES["swirl"]
	swirl.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	swirl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	swirl.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	swirl.custom_minimum_size = Vector2(w, 14)
	swirl.modulate.a = 0.0
	parts.append(swirl)
	parts.append(_label("“%s”" % str(card.get("quote", "")), UiFonts.HAND, 19, Color(UiFonts.INK, 0.88), w))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(w, 4)
	parts.append(spacer)
	parts.append(_label(str(card.get("when", "")), UiFonts.CHAT, 12, Color(UiFonts.INK, 0.62), w))
	for p in parts:
		box.add_child(p)

	_hint = _label("›", UiFonts.UI, 16, ROSE, 12)
	_hint.position = Vector2(psize.x - 24.0, psize.y - 30.0)
	_page.content.add_child(_hint)

	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bg, "modulate:a", 1.0, 0.9)
	await tw.finished
	if not is_inside_tree():
		GameState.unlock_input()
		return
	AudioManager.page_flip()
	var tw2 := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw2.tween_property(_page, "modulate:a", 1.0, 0.4)
	tw2.tween_property(_page, "position:y", _page.position.y, 0.6).from(_page.position.y + 40.0)
	tw2.tween_property(_page, "rotation_degrees", -1.2, 0.6).from(4.0)
	await tw2.finished
	if not is_inside_tree():
		GameState.unlock_input()
		return
	for p in parts:
		if p == parts[1]:
			AudioManager.pencil()
		var f := create_tween()
		f.tween_property(p, "modulate:a", 1.0, 0.45)
		var t1 := get_tree()
		if t1 == null or not is_inside_tree():
			GameState.unlock_input()
			return
		await t1.create_timer(0.22).timeout
		if not is_inside_tree():
			GameState.unlock_input()
			return
	var t2 := get_tree()
	if t2 == null or not is_inside_tree():
		GameState.unlock_input()
		return
	await t2.create_timer(0.9).timeout
	if not is_inside_tree():
		GameState.unlock_input()
		return
	_hint.modulate.a = 1.0
	var blink := create_tween().set_loops()
	blink.tween_property(_hint, "modulate:a", 0.25, 0.6)
	blink.tween_property(_hint, "modulate:a", 1.0, 0.6)
	_advance = false
	while not _advance:
		var t3 := get_tree()
		if t3 == null or not is_inside_tree():
			blink.kill()
			GameState.unlock_input()
			return
		await t3.process_frame
		if not is_inside_tree():
			blink.kill()
			GameState.unlock_input()
			return
	blink.kill()
	_hint.modulate.a = 0.0
	AudioManager.pip()
	# halaman diangkat; meja tetap menutup layar sampai scene pertama siap
	var out := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	out.tween_property(_page, "position:y", _page.position.y - 30.0, 0.5)
	out.tween_property(_page, "modulate:a", 0.0, 0.5)
	await out.finished
	GameState.unlock_input()


## Pudarkan meja (dipanggil setelah scene pertama kenangan dimuat).
func release() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_bg, "modulate:a", 0.0, 1.0)
	await tw.finished
	_bg.visible = false
	if _page:
		_page.queue_free()
		_page = null
	showing = false
