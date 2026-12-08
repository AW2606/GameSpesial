extends MemoryScene
## K2 · Taman depan asrama, langit jingga (GDD 9.2 momen 2.7).
## Adwa duduk di bangku dengan laptop. Hasya berjalan sendirian memeluk buku, sesekali menengadah.
## [Sapa] kedua: Kuning bisa menyemangati dengan melompat di dekat Adwa → tombol makin terang.
## Tetap "hampir." Huruf-huruf acak muncul di layar laptop Adwa.

const START_X := 650.0
const LOOK_X := 486.0
const READY_DIST := 125.0
const CHEER_DIST := 60.0

@onready var adwa: Figure = $World/Adwa
@onready var hasya: Figure = $World/Hasya
@onready var laptop: Sprite2D = $World/Laptop
@onready var sapa: SapaButton = $SapaButton

var _pressed := false
var _letters := false


func _ready() -> void:
	super._ready()
	sapa.pressed.connect(func(): _pressed = true)
	kuning.jumped.connect(_on_kuning_jumped)
	const WORLD_PROP := preload("res://scenes/shared/WorldProp.gd")
	var bench := WORLD_PROP.new()
	bench.prop_kind = "bench"
	bench.caption_text = "Bangku taman senja — tempat paling sering dipakai berpura-pura sibuk."
	bench.position = Vector2(210.0, 296.0)
	bench.float_y = -76.0
	$World.add_child(bench)
	hasya.global_position.x = START_X + 40.0
	if StoryRunner.is_past("memory_2", "2.7"):
		hasya.visible = false
		_close_laptop()


func _on_kuning_jumped() -> void:
	if absf(kuning.global_position.x - adwa.global_position.x) < CHEER_DIST:
		sapa.cheer(0.25)


func do_papasan_senja(_beat: Dictionary) -> void:
	await wait(2.5)
	AudioManager.duck_music(-8.0, 2.5)
	hasya.global_position.x = START_X
	sapa.glimmer()
	await wait(0.6)
	AudioManager.hasya_motif()
	_pressed = false
	# langkahnya perlahan; berhenti sebentar menengadah menatap langit jingga
	await hasya.walk_to(LOOK_X, 15.0)
	hasya.play("look")
	Fx.sunbeam($World, Vector2(hasya.global_position.x, 40.0), 46.0, 118.0, 260.0, 0.0, Color("#FFDCA0"), 0.16)
	Fx.hasya_petals($World, Rect2(hasya.global_position.x - 110.0, 110.0, 240.0, 140.0), 14)
	Fx.heartbeat_vignette(self)
	await wait(2.4)
	hasya.walk_to(-60.0, 15.0)
	var resolved := false
	var ov := Fx.create_romance_overlay(self)
	while true:
		if not await wait_frame():
			return
		var d := hasya.global_position.x - adwa.global_position.x
		Fx.set_romance_intensity(ov, clampf(1.0 - absf(d) / 220.0, 0.0, 1.0))
		if not resolved:
			if absf(d) < READY_DIST and sapa.state == SapaButton.State.GLIMMER:
				sapa.make_ready()
				_type_letters()
				if kuning:
					kuning.emote("!", 1.2)
					if kuning.is_on_floor():
						kuning.velocity.y = -110.0
			if _pressed and sapa.is_ready_state():
				resolved = true
				if kuning:
					kuning.emote("…", 1.8)
				await sapa.almost()
			elif d < -READY_DIST:
				resolved = true
				await sapa.fade()
		if resolved and hasya.global_position.x < 40.0:
			break
	Fx.set_romance_intensity(ov, 0.0)
	if is_instance_valid(ov.get("layer")):
		(ov.get("layer") as Node).queue_free()
	# menutup laptop, dan baru sadar layarnya penuh huruf-huruf yang tidak berarti apa-apa
	await wait(1.2)
	adwa.play("sit")
	await wait(1.0)
	_close_laptop()
	AudioManager.duck_music(0.0, 3.0)
	await wait(1.5)


## Jemari Adwa mengetik huruf-huruf acak; ia pura-pura sibuk.
func _type_letters() -> void:
	if _letters:
		return
	_letters = true
	laptop.texture = preload("res://art/sprites/laptop_letters.png")
	AudioManager.set_ambience("typing", "res://audio/ambience/typing.ogg", -18.0, 1.0)
	_spawn_nervous_letters()


func _spawn_nervous_letters() -> void:
	for i in 5:
		if not _letters or not is_inside_tree():
			return
		var l := Label.new()
		l.text = ["a", "s", "k", "j", "l"][i]
		l.add_theme_font_override("font", UiFonts.CHAT)
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_color_override("font_color", Color("#FFF0B8"))
		l.position = laptop.position + Vector2(randf_range(-10.0, 10.0), -10.0)
		$World.add_child(l)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(l, "position:y", l.position.y - 26.0, 1.1)
		tw.tween_property(l, "modulate:a", 0.0, 1.1)
		tw.chain().tween_callback(l.queue_free)
		await wait(0.32)


func _close_laptop() -> void:
	laptop.texture = preload("res://art/sprites/laptop_closed.png")
	laptop.position.y = 285.0
	AudioManager.set_ambience("typing", null, 0.0, 1.0)


func debug_complete() -> void:
	# percepat: Hasya langsung berada sedikit di depan Adwa (masih mendekat)
	if StoryRunner.current_beat == "2.7" and hasya.global_position.x > adwa.global_position.x + 70.0:
		hasya.global_position.x = adwa.global_position.x + 70.0
		hasya.walk_to(-60.0, 15.0)
