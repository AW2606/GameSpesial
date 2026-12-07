extends MemoryScene
## K2 · Meja belajar, malam (GDD 9.2 momen 2.2; novel Bab 3).
## Layar laptop Adwa penuh tulisan merah. Teman sekamar: "Sudah dicek titik komanya?"
## Kuning masuk ke layar (CodeStage). Setelah titik koma kembali, keduanya tertawa.

@onready var laptop: Sprite2D = $World/Laptop
@onready var glow: PointLight2D = $World/ScreenGlow
@onready var adwa: Figure = $World/Adwa
@onready var roommate: Figure = $World/Roommate
@onready var screen_zone: TriggerZone = $World/ScreenZone
@onready var screen_hint: HintGlow = $World/ScreenHint
@onready var note_spot: Node2D = $World/NoteSpot

var _entered := false


func _ready() -> void:
	super._ready()
	if StoryRunner.is_past("memory_2", "2.2c"):
		_set_green()
		kuning.global_position = Vector2(266, 266)


func _set_green() -> void:
	laptop.texture = preload("res://art/sprites/laptop_green.png")
	glow.color = Color(0.5, 1.0, 0.62)
	glow.energy = 0.45


func do_red_screen(_beat: Dictionary) -> void:
	# merah. merah. merah. — biarkan pemain melihatnya sebentar
	await wait(2.0)


func do_enter_screen(_beat: Dictionary) -> void:
	screen_hint.activate()
	await screen_zone.wait_enter()
	_entered = true
	screen_hint.deactivate()
	lock()
	kuning.emote("!")
	AudioManager.chime(1174.66)
	await camera.focus_on(laptop.global_position + Vector2(0, -2), 3.2, 1.6)
	unlock()


func do_laugh(_beat: Dictionary) -> void:
	_set_green()
	await wait(1.0)
	adwa.play("laugh")           # tertawa sampai perutku sakit
	await wait(0.5)
	roommate.play("laugh")       # teman sekamarku ikut tertawa tanpa tahu persis apa yang lucu
	kuning.emote("♪")
	await wait(3.0)
	adwa.play("sit")
	roommate.play("sit")
	_spawn_page()
	await wait(0.8)


func _spawn_page() -> void:
	if "n03" in GameState.notes_found:
		return
	var c := Collectible.new()
	c.kind = "note"
	c.id = "n03"
	c.position = note_spot.position
	note_spot.get_parent().add_child(c)


func debug_complete() -> void:
	if not _entered:
		kuning.global_position = screen_zone.global_position
