extends MemoryScene
## K5 · Final: jalan setapak saat senja (GDD 9.5 momen 5.10–5.12; novel Bab 16 dan 22).
## Dunia hampir sepenuhnya kuning. Hasya datang dari arah berlawanan, memeluk buku.
## Tema Hasya: 2 nada… lalu nada ketiga untuk pertama kalinya. [Sapa] muncul terang penuh (TRUE).
## Ditekan: Adwa mengangkat kepala, melambai kecil, berhenti. Hasya berhenti, mengangguk kecil.
## Hasya tidak membalas dengan kata-kata (B1). Tidak ada adegan lanjutan; keduanya melanjutkan langkah.

const MEET_ADWA := 690.0
const MEET_HASYA := 760.0
const HASYA_START := 1380.0
const MOTIF_DIST := 430.0
const SAPA_DIST := 150.0

@onready var adwa: Figure = $World/Adwa
@onready var hasya: Figure = $World/Hasya
@onready var sapa: SapaButton = $SapaButton

var _pressed := false
var _fast := false


func _ready() -> void:
	super._ready()
	sapa.pressed.connect(func(): _pressed = true)
	if GameState.warmth < 0.95:
		GameState.set_warmth(0.95, 4.0)       # hampir sepenuhnya kuning
	if StoryRunner.is_past("memory_5", "5.10"):
		adwa.global_position.x = MEET_ADWA
		hasya.global_position.x = MEET_HASYA
		kuning.global_position = Vector2(MEET_ADWA - 40.0, 298)
		camera.global_position = kuning.global_position
		camera.reset_smoothing()


func do_final_walk(_beat: Dictionary) -> void:
	AudioManager.set_music_layers(2)
	await wait(1.4)
	adwa.walk_to(MEET_ADWA, 20.0)
	await wait(2.0)
	hasya.global_position.x = HASYA_START
	hasya.walk_to(MEET_HASYA, 18.0)
	var motif := false
	var shown := false
	var echo_idx := 0
	var echoes := [
		[260.0, "Gerbang pertama di pagi yang dingin…"],
		[175.0, "Titik koma yang akhirnya ketemu…"],
		[95.0, "Hampir — yang kali ini tidak berhenti di tengah jalan."],
	]
	var ov := Fx.create_romance_overlay(self)
	while true:
		if not await wait_frame():
			return
		var d := hasya.global_position.x - adwa.global_position.x
		Fx.set_romance_intensity(ov, clampf(1.0 - absf(d) / 220.0, 0.0, 1.0))
		if echo_idx < echoes.size() and d < float(echoes[echo_idx][0]):
			_spawn_memory_echo(str(echoes[echo_idx][1]), Vector2((adwa.global_position.x + hasya.global_position.x) * 0.5, 198.0 - (echo_idx % 2) * 18.0))
			AudioManager.piano_note(AudioManager.HASYA_THEME[echo_idx % AudioManager.HASYA_THEME.size()], -15.0)
			echo_idx += 1
		if not motif and d < MOTIF_DIST:
			motif = true
			AudioManager.duck_music(-10.0, 2.0)
			await wait(0.8)
			if not is_inside_tree():
				return
			AudioManager.hasya_motif3()           # dua nada… lalu nada ketiga
		if not shown and d < SAPA_DIST:
			shown = true
			AudioManager.sapa_appear()
			sapa.make_true()
		var arrived := adwa.global_position.x >= MEET_ADWA - 0.5 and hasya.global_position.x <= MEET_HASYA + 0.5
		if arrived and shown:
			break
	adwa.play("down")              # menatap sepatu, seperti dulu
	hasya.play("idle")
	var wait_spark := 0.0
	while not _pressed:
		if not await wait_frame():
			return
		wait_spark += get_process_delta_time()
		if wait_spark >= 1.1:
			wait_spark = 0.0
			Fx.burst($World, adwa.global_position + Vector2(randf_range(-12.0, 18.0), -28.0), Color("#FFE28A"), 5)
	AudioManager.haptic(45)
	if kuning:
		kuning.emote("♪", 2.2)
	sapa.bloom()
	Fx.set_romance_intensity(ov, 0.0)
	if is_instance_valid(ov.get("layer")):
		(ov.get("layer") as Node).queue_free()


func _spawn_memory_echo(text: String, pos: Vector2) -> void:
	var l := Label.new()
	l.text = "“%s”" % text
	l.add_theme_font_override("font", UiFonts.HAND)
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color("#FFF3D0"))
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.1, 0.22, 0.72))
	l.add_theme_constant_override("outline_size", 3)
	l.position = pos - Vector2(120.0, 0.0)
	l.size = Vector2(240.0, 24.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.modulate.a = 0.0
	$World.add_child(l)
	var tw := l.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	tw.tween_property(l, "modulate:a", 0.78, 0.7)
	tw.tween_property(l, "position:y", pos.y - 24.0, 3.6)
	tw.chain().tween_property(l, "modulate:a", 0.0, 0.9)
	tw.chain().tween_callback(l.queue_free)


func do_greet(_beat: Dictionary) -> void:
	lock()
	adwa.face_target(hasya)
	hasya.face_target(adwa)
	adwa.play("idle")              # mengangkat kepala
	await wait(0.6)
	adwa.play("wave")
	var mid := Vector2((adwa.global_position.x + hasya.global_position.x) * 0.5, 294.0)
	Fx.ripple($World, mid)
	Fx.heartbeat_vignette(self, 2.4)
	Fx.hasya_petals($World, Rect2(adwa.global_position.x - 100.0, 80.0, 320.0, 200.0), 28)
	AudioManager.chime(1174.66)
	await wait(1.0)
	unlock()


func do_nod(_beat: Dictionary) -> void:
	lock()
	adwa.play("idle")
	await wait(0.6)
	await hasya.nod()
	hasya.play("wave")
	await wait(0.2)
	# melodi utuh untuk pertama kalinya; langit berubah keemasan
	AudioManager.play_hasya_theme()
	AudioManager.warm_swell()
	GameState.set_warmth(1.0, 4.0)
	Fx.heartbeat_vignette(self, 3.0)
	var center := Vector2((adwa.global_position.x + hasya.global_position.x) / 2.0, 250)
	Fx.ripple($World, Vector2(center.x, 294.0))
	Fx.celebrate($World, center + Vector2(0, -14))
	Fx.ambient_motes($World, Rect2(adwa.global_position.x - 160.0, 60.0, 360.0, 220.0), "fireflies", 26)
	await camera.focus_on(center, 1.25, 3.0)
	await wait(1.6)
	kuning.emote("♪", 2.0)
	await wait(3.0)
	unlock()


func do_part_ways(_beat: Dictionary) -> void:
	lock()
	# tidak ada adegan lanjutan: keduanya melanjutkan langkah masing-masing dengan tenang
	hasya.walk_to(-80.0, 18.0)
	await wait(0.8)
	adwa.walk_to(1460.0, 20.0)
	await wait(3.0)
	# kamera naik ke langit
	camera.limit_top = -420
	await camera.focus_on(Vector2(camera.global_position.x + 40.0, -110.0), 1.0, 6.0)
	await wait(1.5)
	unlock()


func do_close_memory(_beat: Dictionary) -> void:
	lock()
	await wait(2.0)
	AudioManager.stop_hasya_theme(4.0)
	await wait(2.5)
	unlock()


func debug_complete() -> void:
	if StoryRunner.current_beat == "5.10":
		adwa.stop_walking()
		hasya.stop_walking()
		adwa.global_position.x = MEET_ADWA - 40.0
		hasya.global_position.x = MEET_HASYA + 40.0
		adwa.walk_to(MEET_ADWA, 20.0)
		hasya.walk_to(MEET_HASYA, 18.0)
