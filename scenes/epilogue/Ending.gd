extends MemoryScene
## Penutup · toples, halaman krem, kredit (GDD 9.6 langkah 4–7).
## Semua benda kuning yang dikumpulkan pemain tampil di dalam toples kaca yang bercahaya.
## Kredit memakai konstanta di GameConfig (nama mengikuti keinginan penulis).

const MENU := "res://scenes/menu/MainMenu.tscn"
const DEDICATION_ENVELOPE := preload("res://scenes/shared/DedicationEnvelope.gd")

@onready var ui: StoryUI = $StoryUI
@onready var jar: Sprite2D = $World/Jar
@onready var glow: Sprite2D = $Glow
@onready var items_root: Node2D = $World/Items
@onready var shelf_line: ColorRect = $World/ShelfLine
@onready var cards: CanvasLayer = $Cards


func _ready() -> void:
	super._ready()
	kuning.control_enabled = true


func _caption(text: String, font: Font, fs: int, color: Color, y: float) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", UiFonts.size(fs))
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(640, 40)
	l.position = Vector2(0, y)
	l.modulate.a = 0.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards.add_child(l)
	return l


func _fade(node: CanvasItem, to: float, dur: float) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(node, "modulate:a", to, dur)
	await tw.finished


## Tunggu ketukan, tapi beri waktu baca minimal.
func _hold(min_time: float) -> void:
	await wait(min_time)
	await ui.wait_advance()


# ---------------------------------------------------------------- 4. toples

func do_jar(beat: Dictionary) -> void:
	lock()
	await wait(0.6)
	create_tween().tween_property(glow, "modulate:a", 0.5, 2.0)
	create_tween().tween_property(shelf_line, "color:a", 0.6, 2.0)
	await _fade(jar, 1.0, 1.6)
	# benda kuning jatuh pelan ke dalam toples, satu per satu
	var ids: Array = GameState.items_found
	var rng := RandomNumberGenerator.new()
	rng.seed = 128
	for k in ids.size():
		var sp := Sprite2D.new()
		sp.texture = load("res://art/sprites/items/%s.png" % ids[k])
		sp.scale = Vector2(2, 2)
		var col := k % 4
		var row := floori(k / 4.0)
		var target := Vector2(278.0 + col * 28.0 + rng.randf_range(-3, 3), 236.0 - row * 26.0)
		sp.position = Vector2(target.x, 118.0)
		sp.rotation = rng.randf_range(-0.3, 0.3)
		sp.modulate.a = 0.0
		items_root.add_child(sp)
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_property(sp, "position", target, 0.9)
		tw.tween_property(sp, "modulate:a", 1.0, 0.3)
		AudioManager.piano_note(AudioManager.random_pentatonic(5, 8), -12.0)
		await wait(0.45)
	await wait(0.8)
	var cap := _caption(str(beat.get("text", "")), UiFonts.HAND, 22, UiFonts.CREAM, 286)
	await _fade(cap, 1.0, 1.4)
	await _hold(2.0)
	await _fade(cap, 0.0, 1.0)
	unlock()


# ---------------------------------------------------------------- 5. halaman krem

func do_cream(beat: Dictionary) -> void:
	lock()
	var desk := TextureRect.new()
	desk.texture = ChapterCard.DESK
	desk.size = Vector2(640, 360)
	desk.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	desk.modulate.a = 0.0
	desk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards.add_child(desk)
	var page := JournalPage.new()
	page.setup(Vector2(520, 300), {"seed": 8, "doodle": "flower", "tapes": 2, "margin": 40.0,
			"line_top": 999.0, "torn": false})
	page.position = Vector2(60, 30)
	page.rotation_degrees = 0.8
	page.modulate.a = 0.0
	cards.add_child(page)
	await _fade(desk, 1.0, 1.2)
	await _fade(page, 1.0, 1.4)
	var l := _caption(str(beat.get("text", "")), UiFonts.HAND, 24, UiFonts.INK, 160)
	await _fade(l, 1.0, 1.6)
	await _hold(2.5)
	await _fade(l, 0.0, 1.2)
	unlock()


# ---------------------------------------------------------------- 6. kredit

func do_credits(_beat: Dictionary) -> void:
	lock()
	var night := ColorRect.new()
	night.color = GameConfig.C_SKY_DUSK
	night.size = Vector2(640, 360)
	night.modulate.a = 0.0
	night.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards.add_child(night)
	await _fade(night, 1.0, 2.0)
	var lines := [
		"Cerita & game: %s" % GameConfig.CREDIT_STORY,
		"Untuk: %s" % GameConfig.CREDIT_FOR,
		GameConfig.CREDIT_DATE,
	]
	var labels: Array[Label] = []
	for k in lines.size():
		var l := _caption(str(lines[k]), UiFonts.HAND if k < 2 else UiFonts.UI, 22 if k < 2 else 13,
				UiFonts.CREAM if k < 2 else GameConfig.C_PALE_YELLOW, 128.0 + k * 36.0)
		labels.append(l)
		await _fade(l, 1.0, 1.4)
		await wait(0.6)
	await _hold(4.0)
	for l in labels:
		_fade(l, 0.0, 1.6)
	await wait(1.8)
	unlock()


# ---------------------------------------------------------------- 7. kembali ke menu

func do_dedication(_beat: Dictionary) -> void:
	lock()
	AudioManager.piano_note(587.33, -10.0)
	var env := DEDICATION_ENVELOPE.new()
	cards.add_child(env)
	await env.present(ui)
	if is_instance_valid(env):
		env.queue_free()
	unlock()


func do_to_menu(_beat: Dictionary) -> void:
	GameState.set_flag("epilogue_done", true)
	GameState.save_game()
	AudioManager.stop_music(3.0)
	await wait(0.6)
	SceneRouter.goto(MENU, 1.6)
