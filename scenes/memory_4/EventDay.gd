extends MemoryScene
## K4 · Hari-H. Laptop kembali (GDD 9.4 momen 4.7; novel Bab 12).
## Seorang teman menyerahkan laptop; Kuning melompat keluar dari layarnya. Ikon laptop di HUD kembali.

@onready var adwa: Figure = $World/Adwa
@onready var friend: Figure = $World/Friend
@onready var laptop: Sprite2D = $World/Laptop
@onready var screen_glow: PointLight2D = $World/ScreenGlow
@onready var exit_zone: TriggerZone = $World/Exit
@onready var exit_hint: HintGlow = $World/ExitHint

const TABLE_TOP := Vector2(692, 278)

var _out := false


func _ready() -> void:
	super._ready()
	if StoryRunner.is_past("memory_4", "4.7"):
		_out = true
		laptop.visible = true
		laptop.texture = preload("res://art/sprites/laptop_dark.png")
		laptop.global_position = TABLE_TOP + Vector2(0, -2)
		friend.visible = false
		kuning.global_position = Vector2(640, 298)
	else:
		# Kuning masih di dalam laptop yang dipinjam
		kuning.visible = false
		kuning.control_enabled = false
		kuning.process_mode = Node.PROCESS_MODE_DISABLED
		camera.global_position = Vector2(560, 180)
		camera.target = null


func do_laptop_back(_beat: Dictionary) -> void:
	await wait(1.5)
	laptop.visible = true
	friend.walk_to(610.0, 34.0)
	while friend.global_position.x < 609.0:
		laptop.global_position = friend.global_position + Vector2(9, -18)
		if not await wait_frame():
			return
	laptop.global_position = friend.global_position + Vector2(9, -18)
	adwa.play("idle")
	await wait(0.4)


func do_jump_out(_beat: Dictionary) -> void:
	# diterima dengan kedua tangan, lalu dibuka di meja
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(laptop, "global_position", TABLE_TOP + Vector2(0, 2), 0.9)
	await tw.finished
	laptop.texture = preload("res://art/sprites/laptop_dark.png")
	laptop.global_position = TABLE_TOP + Vector2(0, -2)
	var tw2 := create_tween()
	tw2.tween_property(screen_glow, "energy", 0.8, 0.6)
	await wait(0.9)
	_pop_out()
	var tree := get_tree()
	if tree == null:
		return
	var hud := tree.get_first_node_in_group("laptop_hud")
	if hud:
		hud.set_lent(false)
	await wait(1.6)
	friend.walk_to(-40.0, 34.0)
	create_tween().tween_property(screen_glow, "energy", 0.0, 1.2)
	await wait(0.6)


func _pop_out() -> void:
	if _out:
		return
	_out = true
	kuning.process_mode = Node.PROCESS_MODE_INHERIT
	kuning.global_position = TABLE_TOP + Vector2(0, -10)
	kuning.visible = true
	kuning.control_enabled = true
	kuning.velocity = Vector2(-60, -170)
	camera.target = kuning
	AudioManager.pip()
	AudioManager.chime(1318.5)
	kuning.emote("!")


func do_leave_hall(_beat: Dictionary) -> void:
	_pop_out()
	exit_hint.activate()
	objective("Keluar dari aula", "Berjalan ke pintu keluar yang bersinar")
	await exit_zone.wait_enter()
	objective_done()
	exit_hint.deactivate()


func debug_complete() -> void:
	if StoryRunner.current_beat == "4.7c":
		kuning.global_position = exit_zone.global_position
