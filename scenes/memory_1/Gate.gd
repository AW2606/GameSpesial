extends MemoryScene
## K1 · Gerbang di pagi hari (GDD 9.1, momen 1.1–1.2).

@onready var adwa: Npc = $World/Adwa
@onready var kakak: Npc = $World/Kakak
@onready var suitcase: Pushable = $World/Suitcase
@onready var suitcase_hint: HintGlow = $World/Suitcase/Hint
@onready var exit_zone: TriggerZone = $World/Exit
@onready var exit_hint: HintGlow = $World/ExitHint

const ADWA_STOP := 560.0


func _ready() -> void:
	super._ready()
	if StoryRunner.is_past("memory_1", "1.1"):
		_place_after_push()


func _place_after_push() -> void:
	suitcase.done = true
	adwa.global_position.x = ADWA_STOP
	suitcase.global_position.x = ADWA_STOP - 22.0
	AudioManager.set_music_layers(2)


# 1.1 — roda koper tersangkut; Kuning mendorong (tahan →) sampai koper mulai bergulir
func do_push_suitcase(_beat: Dictionary) -> void:
	if suitcase.done:
		return
	adwa.play("idle")
	suitcase_hint.activate()
	suitcase.push_started.connect(func(): suitcase_hint.progress(), CONNECT_ONE_SHOT)
	await suitcase.reached_goal
	suitcase_hint.deactivate()
	AudioManager.step("asphalt")
	await wait(0.3)
	adwa.facing = -1                     # menoleh ke koper
	await wait(0.5)
	await adwa.nod()                     # senyum kecil
	kuning.emote("♪")
	adwa.facing = 1
	AudioManager.set_music_layers(2)
	_walk_with_suitcase(ADWA_STOP)       # tidak ditunggu: catatan muncul sambil berjalan


func _walk_with_suitcase(x: float) -> void:
	var dist := x - adwa.global_position.x
	var dur := absf(dist) / adwa.walk_speed
	var tw := create_tween()
	tw.tween_property(suitcase, "global_position:x", suitcase.global_position.x + dist, dur)
	await adwa.walk_to(x)


# setelah 1.2 — Adwa melewati gerbang; Kuning menyusul ke kanan
func do_walk_to_dorm(_beat: Dictionary) -> void:
	kakak.play("wave")
	await wait(0.8)
	kakak.play("idle")
	_walk_with_suitcase(900.0)
	exit_hint.activate()
	await exit_zone.wait_enter()
	exit_hint.deactivate()


func debug_complete() -> void:
	if not suitcase.done:
		suitcase.debug_complete()
	elif kuning:
		kuning.global_position = exit_zone.global_position
