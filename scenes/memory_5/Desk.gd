extends MemoryScene
## K5 · Meja belajar malam di kamar baru (GDD 9.5 momen 5.1, 5.3, 5.8; novel Bab 13 dan 19).
## 5.1 Adwa membuka laptop, Kuning masuk ke layar. 5.3 story diunggah, ponsel ditelungkupkan.
## 5.8 Kalender Desember (tanggal 8 dilingkari); halaman-halaman catatan terbang menjadi sebuah buku.

const MEM := "memory_5"

@onready var adwa: Figure = $World/Adwa
@onready var laptop: Sprite2D = $World/Laptop
@onready var screen_glow: PointLight2D = $World/ScreenGlow
@onready var screen_zone: TriggerZone = $World/ScreenZone
@onready var screen_hint: HintGlow = $World/ScreenHint
@onready var phone: ColorRect = $World/Phone
@onready var calendar: Sprite2D = $World/CalendarSprite
@onready var circle: Sprite2D = $World/CalendarSprite/Circle
@onready var notebook: Sprite2D = $World/Notebook
@onready var book: Sprite2D = $World/Book
@onready var desk_light: PointLight2D = $World/DeskLight
@onready var page_spot: Node2D = $World/PageSpot

var _shared := false
var _fast := false
var _overlay: CanvasLayer
var _share_btn: Button


func _ready() -> void:
	super._ready()
	var beat := StoryRunner.current_beat
	var i := StoryRunner.beat_index(MEM, beat)
	if i >= StoryRunner.beat_index(MEM, "5.1b"):
		_laptop_open(0.35)
		adwa.play("laptop")
	if beat == "5.3":
		# baru kembali dari layar: Kuning melompat keluar dari laptop
		kuning.global_position = laptop.global_position + Vector2(0, -12)
		kuning.velocity = Vector2(-70, -150)
		_snap_camera()
	if i >= StoryRunner.beat_index(MEM, "5.3b"):
		phone.color = Color(0.06, 0.06, 0.13)
	if i >= StoryRunner.beat_index(MEM, "5.8"):
		adwa.play("write")
		laptop.texture = preload("res://art/sprites/laptop_closed.png")
		screen_glow.energy = 0.0
	if i > StoryRunner.beat_index(MEM, "5.8"):
		notebook.visible = false
		book.visible = true


func _snap_camera() -> void:
	camera.global_position = kuning.global_position
	camera.reset_smoothing()


func _laptop_open(glow: float) -> void:
	laptop.texture = preload("res://art/sprites/laptop_dark.png")
	screen_glow.energy = glow


# ---------------------------------------------------------------- 5.1 membuka laptop

func do_open_laptop(_beat: Dictionary) -> void:
	await wait(1.6)
	AudioManager.pip()
	_laptop_open(0.0)
	create_tween().tween_property(screen_glow, "energy", 0.35, 0.8)
	await wait(0.6)
	adwa.play("laptop")
	await wait(1.4)


func do_enter_screen(_beat: Dictionary) -> void:
	if laptop.texture != preload("res://art/sprites/laptop_dark.png"):
		AudioManager.pip()
		_laptop_open(0.0)
	create_tween().tween_property(screen_glow, "energy", 0.75, 0.8)
	screen_hint.activate()
	objective("Masuk ke layar laptop Adwa", "Lompat ({lompat}) ke layar laptop yang menyala")
	await screen_zone.wait_enter()
	objective_done()
	screen_hint.deactivate()
	lock()
	AudioManager.chime(1174.66)
	await camera.focus_on(laptop.global_position + Vector2(0, -2), 3.2, 1.6)
	unlock()


# ---------------------------------------------------------------- 5.3 mengunggah story

func do_upload(_beat: Dictionary) -> void:
	await wait(1.2)
	adwa.play("phone")
	await wait(0.8)
	_build_share_overlay()
	objective("Unggah story Adwa", "{Klik} tombol Bagikan di ponsel")
	while not _shared:
		if not await wait_frame():
			return
		if Input.is_action_just_pressed("action") or Input.is_action_just_pressed("advance"):
			_shared = true
	objective_done()
	lock()
	_share_btn.disabled = true
	AudioManager.pip()
	# bilah unggah terisi; jantung berdetak lebih cepat
	var bar: ColorRect = _overlay.get_node("Phone/Bar")
	var tw := create_tween()
	tw.tween_property(bar, "size:x", 112.0, 1.4)
	for k in 3:
		await wait(0.42)
		AudioManager.play_sfx(Synth.pup(110.0), -6.0)
	await tw.finished
	await wait(0.4)
	# ponsel kembali ke meja, lalu ditelungkupkan
	var root: Control = _overlay.get_node("Phone")
	var out := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	out.tween_property(root, "scale", Vector2(0.06, 0.06), 0.7)
	out.tween_property(root, "position", Vector2(427, 268) - root.size * 0.03, 0.7)
	out.tween_property(root, "modulate:a", 0.0, 0.7)
	await out.finished
	_overlay.queue_free()
	adwa.play("laptop")
	var flip := create_tween()
	flip.tween_property(phone, "scale:y", 0.0, 0.15)
	flip.tween_callback(func(): phone.color = Color(0.06, 0.06, 0.13))
	flip.tween_property(phone, "scale:y", 1.0, 0.15)
	AudioManager.play_sfx(Synth.pup(160.0), -6.0)
	var tree := get_tree()
	var po := tree.get_first_node_in_group("phone_overlay") if tree else null
	if po and po.has_method("show_chat_banner"):
		po.call("show_chat_banner", "Story dibagikan", "Beberapa teman mulai melihat…")
	await wait(1.4)
	unlock()


func _build_share_overlay() -> void:
	_overlay = CanvasLayer.new()
	_overlay.layer = 40
	add_child(_overlay)
	var root := Control.new()
	root.name = "Phone"
	root.size = Vector2(150, 250)
	root.position = Vector2(245, 50)
	root.pivot_offset = Vector2.ZERO
	_overlay.add_child(root)
	var body := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#0E0F22")
	sb.set_corner_radius_all(14)
	sb.border_color = Color("#3A3556")
	sb.set_border_width_all(2)
	body.add_theme_stylebox_override("panel", sb)
	body.size = root.size
	root.add_child(body)
	# pratinjau story: layar editor kecil + keluarannya (tanpa teks tambahan)
	var screen := ColorRect.new()
	screen.color = Color("#14162E")
	screen.position = Vector2(10, 22)
	screen.size = Vector2(130, 170)
	root.add_child(screen)
	var cols := [Color("#F7EEDC"), Color("#C9A7E8"), Color("#A8D8A0"), Color("#9FD0F0"), Color("#E7A46E")]
	var widths := [[40, 10, 26], [34, 10, 30], [], [12, 34, 10, 26, 18, 30], [24, 60], [24], [24, 56]]
	for r in widths.size():
		var x := 18.0 + (12.0 if r == 4 or r == 6 else 0.0)
		var row: Array = widths[r]
		for k in row.size():
			var t := ColorRect.new()
			t.color = cols[(r + k) % cols.size()]
			t.position = Vector2(x, 34 + r * 14)
			t.size = Vector2(float(row[k]) * 0.8, 4)
			root.add_child(t)
			x += float(row[k]) * 0.8 + 4.0
	var out_bg := ColorRect.new()
	out_bg.color = Color("#0B0C1E")
	out_bg.position = Vector2(14, 146)
	out_bg.size = Vector2(122, 40)
	root.add_child(out_bg)
	var out_lbl := Label.new()
	out_lbl.text = "Aku diam saja."
	out_lbl.add_theme_font_override("font", UiFonts.mono())
	out_lbl.add_theme_font_size_override("font_size", 12)
	out_lbl.add_theme_color_override("font_color", Color("#F7EEDC"))
	out_lbl.position = Vector2(20, 156)
	root.add_child(out_lbl)
	# bilah unggah
	var track := ColorRect.new()
	track.color = Color("#2C2A52")
	track.position = Vector2(19, 202)
	track.size = Vector2(112, 3)
	root.add_child(track)
	var bar := ColorRect.new()
	bar.name = "Bar"
	bar.color = Color("#F7EEDC")
	bar.position = track.position
	bar.size = Vector2(0, 3)
	root.add_child(bar)
	# tombol bagikan: lingkaran krem dengan panah (tanpa teks)
	_share_btn = Button.new()
	_share_btn.flat = false
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = UiFonts.CREAM
	bsb.set_corner_radius_all(14)
	_share_btn.add_theme_stylebox_override("normal", bsb)
	var hsb := bsb.duplicate()
	hsb.bg_color = Color("#FFF1A8")
	_share_btn.add_theme_stylebox_override("hover", hsb)
	_share_btn.add_theme_stylebox_override("focus", hsb)
	_share_btn.add_theme_stylebox_override("pressed", hsb)
	_share_btn.size = Vector2(28, 28)
	_share_btn.position = Vector2(61, 214)
	_share_btn.pressed.connect(func(): _shared = true)
	root.add_child(_share_btn)
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(-6, -5), Vector2(7, 0), Vector2(-6, 5), Vector2(-3, 0)])
	arrow.color = UiFonts.INK
	arrow.position = Vector2(14, 14)
	_share_btn.add_child(arrow)
	root.modulate.a = 0.0
	root.scale = Vector2(0.9, 0.9)
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(root, "modulate:a", 1.0, 0.4)
	tw.tween_property(root, "scale", Vector2.ONE, 0.4)
	var pulse := create_tween().set_loops()
	pulse.tween_property(_share_btn, "modulate", Color(1.15, 1.1, 0.9), 0.7)
	pulse.tween_property(_share_btn, "modulate", Color.WHITE, 0.7)
	pulse.bind_node(_share_btn)


func do_leave_desk(_beat: Dictionary) -> void:
	_spawn_page("n10", page_spot.position)
	var t := 0.0
	while t < 9.0 and not "n10" in GameState.notes_found and not _fast:
		t += get_process_delta_time()
		if not await wait_frame():
			return
	await wait(0.8)
	create_tween().tween_property(desk_light, "energy", 0.3, 1.6)
	await wait(1.6)


# ---------------------------------------------------------------- 5.8 Desember

func do_december(_beat: Dictionary) -> void:
	await wait(1.0)
	lock()
	await camera.focus_on(calendar.global_position, 2.4, 2.2)
	# lingkaran di tanggal 8 berdenyut pelan
	AudioManager.pencil()
	var tw := create_tween().set_loops(2)
	tw.tween_property(circle, "scale", Vector2(1.25, 1.25), 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(circle, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)
	await wait(2.4)
	await camera.focus_on(Vector2(430, 252), 1.7, 1.8)
	await _book_montage()
	await wait(1.0)
	await camera.release_focus(2.0)
	unlock()
	_spawn_page("n12", page_spot.position)


## Halaman-halaman yang sudah dikumpulkan terbang dan tersusun menjadi sebuah buku.
func _book_montage() -> void:
	var count := clampi(GameState.notes_found.size(), 6, 12)
	var target := book.global_position
	book.visible = true
	book.modulate.a = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1208
	for i in count:
		var p := Sprite2D.new()
		p.texture = preload("res://art/sprites/page.png")
		var ang := rng.randf_range(PI * 1.05, PI * 1.95)
		p.global_position = target + Vector2(cos(ang), sin(ang)) * rng.randf_range(90, 140)
		p.rotation = rng.randf_range(-0.6, 0.6)
		$World.add_child(p)
		var from := p.global_position
		var mid := (from + target) / 2.0 + Vector2(0, -50)
		var ftw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		ftw.tween_method(func(t: float): p.global_position = from.lerp(mid, t).lerp(mid.lerp(target, t), t), 0.0, 1.0, 1.0)
		ftw.parallel().tween_property(p, "rotation", 0.0, 1.0)
		ftw.tween_callback(func(): _page_landed(p))
		await wait(0.24)
	await wait(1.2)
	notebook.visible = false
	create_tween().tween_property(book, "modulate:a", 1.0, 0.4)
	AudioManager.chime(1174.66)
	kuning.emote("♪")


func _page_landed(p: Sprite2D) -> void:
	p.queue_free()
	AudioManager.page_flip()
	if book.modulate.a < 1.0:
		book.modulate.a = minf(book.modulate.a + 0.15, 0.9)
	var bump := create_tween()
	bump.tween_property(book, "scale", Vector2(1.15, 1.15), 0.08)
	bump.tween_property(book, "scale", Vector2.ONE, 0.16)


func _spawn_page(id: String, pos: Vector2) -> void:
	if id in GameState.notes_found:
		return
	var c := Collectible.new()
	c.kind = "note"
	c.id = id
	c.position = pos
	$World.add_child(c)


func debug_complete() -> void:
	match StoryRunner.current_beat:
		"5.1b", "5.8b":
			kuning.global_position = screen_zone.global_position
		"5.3":
			_shared = true
		"5.3b":
			_fast = true
