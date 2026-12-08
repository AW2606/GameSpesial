extends MemoryScene
## K4 · Geladi resik dan laptop yang dipinjam (GDD 9.4 momen 4.6; novel Bab 11).
## Seseorang dari Koorlap bertanya; pemain menekan aksi di dekat Adwa → "Pakai punyaku saja."
## Lalu Kuning ikut masuk ke dalam laptop.

@onready var adwa: Figure = $World/Adwa
@onready var koorlap: Figure = $World/Koorlap
@onready var adwa_hint: HintGlow = $World/AdwaHint
@onready var screen_zone: TriggerZone = $World/ScreenZone
@onready var screen_hint: HintGlow = $World/ScreenHint
@onready var screen_glow: PointLight2D = $World/ScreenGlow
@onready var laptop: Sprite2D = $World/Laptop
@onready var crew := [$World/Crew1, $World/Crew2, $World/Crew3]

var _offered := false


func _ready() -> void:
	super._ready()
	for i in crew.size():
		_bustle(crew[i], i)
	if StoryRunner.is_past("memory_4", "4.6"):
		koorlap.global_position.x = 400.0


## Panitia lalu-lalang: semua orang berjalan cepat, semua orang membawa sesuatu.
func _bustle(n: Figure, i: int) -> void:
	var a := n.global_position.x
	var offs: Array[float] = [180.0, -160.0, 140.0]
	var b := a + offs[i]
	while is_inside_tree():
		await n.walk_to(b)
		if not is_inside_tree():
			return
		await wait(0.8 + i * 0.5)
		if not is_inside_tree():
			return
		await n.walk_to(a)
		if not is_inside_tree():
			return
		await wait(1.0 + i * 0.3)


func do_rehearsal(_beat: Dictionary) -> void:
	await wait(2.0)
	await koorlap.walk_to(400.0, 40.0)
	await wait(0.4)


func do_offer_laptop(_beat: Dictionary) -> void:
	adwa_hint.activate()
	objective("Beri isyarat pada Adwa", "Dekati Adwa, diam sebentar, lalu tekan {aksi}")
	while not _offered:
		if not await wait_frame():
			return
		if Input.is_action_just_pressed("action") and kuning.global_position.distance_to(adwa.global_position) < 70.0:
			_offered = true
	adwa_hint.deactivate()
	objective_done()
	kuning.emote("!")
	await adwa.nod()


func do_enter_laptop(_beat: Dictionary) -> void:
	# layar menyala; Kuning ikut masuk
	var tw := create_tween()
	tw.tween_property(screen_glow, "energy", 0.7, 0.8)
	screen_hint.activate()
	objective("Ikut masuk ke laptop Adwa", "Lompat ({lompat}) ke layar laptop yang menyala")
	await screen_zone.wait_enter()
	objective_done()
	screen_hint.deactivate()
	lock()
	AudioManager.chime(1174.66)
	await camera.focus_on(laptop.global_position + Vector2(0, -2), 3.2, 1.6)
	unlock()


func debug_complete() -> void:
	match StoryRunner.current_beat:
		"4.6b":
			_offered = true
		"4.6c":
			kuning.global_position = screen_zone.global_position
