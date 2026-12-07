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
	while true:
		await get_tree().process_frame
		var d := hasya.global_position.x - adwa.global_position.x
		if not motif and d < MOTIF_DIST:
			motif = true
			AudioManager.duck_music(-10.0, 2.0)
			await wait(0.8)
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
	while not _pressed:
		await get_tree().process_frame
	sapa.bloom()


func do_greet(_beat: Dictionary) -> void:
	lock()
	adwa.play("idle")              # mengangkat kepala
	await wait(0.6)
	adwa.play("wave")
	AudioManager.chime(1174.66)
	await wait(1.0)
	unlock()


func do_nod(_beat: Dictionary) -> void:
	lock()
	adwa.play("idle")
	await wait(0.6)
	await hasya.nod()
	await wait(0.2)
	# melodi utuh untuk pertama kalinya; langit berubah keemasan
	AudioManager.play_hasya_theme()
	AudioManager.warm_swell()
	GameState.set_warmth(1.0, 4.0)
	await camera.focus_on(Vector2((adwa.global_position.x + hasya.global_position.x) / 2.0, 250), 1.25, 3.0)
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
