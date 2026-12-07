extends MemoryScene
## K4 · Pulang malam (GDD 9.4 momen 4.4; novel Bab 9) dan, setelah hari-H, pulang sekali lagi (4.8–4.10).
## Langkah Adwa melambat sendiri. Kunang-kunang dan bintang menguning saat warmth naik ke 0.75.

@onready var adwa: Figure = $World/Adwa
@onready var exit_zone: TriggerZone = $World/Exit
@onready var exit_hint: HintGlow = $World/ExitHint

var _evening := false


func _ready() -> void:
	super._ready()
	var mem := "memory_4"
	_evening = StoryRunner.beat_index(mem, StoryRunner.current_beat) >= StoryRunner.beat_index(mem, "4.8")
	if _evening:
		adwa.set_prefix("adwa", "idle")          # sudah bukan baju angkatan: hari-H acara
		adwa.global_position.x = 520.0
		kuning.global_position = Vector2(470, 298)
		camera.global_position = kuning.global_position
		camera.reset_smoothing()


var _swarm: CatchSwarm


func do_walk_slow(_beat: Dictionary) -> void:
	await wait(1.0)
	# kunang-kunang di sepanjang jalan: Kuning mengumpulkannya untuk menerangi langkah Adwa
	_swarm = CatchSwarm.new()
	_swarm.kind = "firefly"
	_swarm.orbit = true
	_swarm.count = 8
	_swarm.area = Rect2(220, 220, 1000, 50)
	_swarm.color = Color(1.0, 0.9, 0.45)
	$World.add_child(_swarm)
	_swarm.start(adwa)
	var spawned := false
	var speed := 30.0
	adwa.play("walk")
	while adwa.global_position.x < 1300.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		# langkahku sering melambat tanpa alasan yang jelas
		speed = maxf(16.0, 30.0 - (adwa.global_position.x - 120.0) / 1180.0 * 13.0 + sin(Time.get_ticks_msec() / 900.0) * 3.0)
		adwa.global_position.x += speed * dt
		adwa.sprite.speed_scale = speed / 22.0
		if not spawned and adwa.global_position.x > 560.0:
			spawned = true
			_spawn_page()
	adwa.sprite.speed_scale = 1.0
	adwa.play("idle")
	await _swarm.wait_all()
	exit_hint.activate()
	await exit_zone.wait_enter()
	exit_hint.deactivate()


func _spawn_page() -> void:
	if "n08" in GameState.notes_found:
		return
	var c := Collectible.new()
	c.kind = "note"
	c.id = "n08"
	c.position = Vector2(adwa.global_position.x + 130.0, 286.0)
	$World.add_child(c)


func do_evening_home(_beat: Dictionary) -> void:
	await wait(1.0)
	await adwa.walk_to(820.0, 14.0)
	await wait(0.8)


func do_close_memory(_beat: Dictionary) -> void:
	lock()
	# kamera naik ke langit: bintang-bintang sudah kuning
	await camera.focus_on(Vector2(adwa.global_position.x, 150), 1.0, 3.0)
	await wait(3.5)
	unlock()


func debug_complete() -> void:
	match StoryRunner.current_beat:
		"4.4":
			if _swarm and _swarm.done < _swarm.count:
				_swarm.debug_finish()
			if adwa.global_position.x < 1200.0:
				adwa.global_position.x = 1200.0
			else:
				kuning.global_position = exit_zone.global_position
