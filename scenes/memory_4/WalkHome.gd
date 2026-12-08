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
	await wait(0.8)
	# lampu jalan hangat & kunang-kunang di sepanjang jalan: Kuning mengumpulkannya untuk menerangi langkah Adwa
	for lx in [340.0, 620.0, 900.0, 1180.0]:
		var lg := Sprite2D.new()
		lg.texture = preload("res://art/fx/glow.png")
		var lmat := CanvasItemMaterial.new()
		lmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		lg.material = lmat
		lg.position = Vector2(lx, 200.0)
		lg.scale = Vector2(0.9, 0.9)
		lg.modulate = Color(1.0, 0.86, 0.45, 0.18)
		$World.add_child(lg)
		var lz := Area2D.new()
		lz.collision_layer = 0
		lz.collision_mask = 2
		lz.position = Vector2(lx, 278.0)
		var lcs := CollisionShape2D.new()
		var lc := CircleShape2D.new()
		lc.radius = 22.0
		lcs.shape = lc
		lz.add_child(lcs)
		$World.add_child(lz)
		lz.body_entered.connect(func(b: Node):
			if b.is_in_group("player") and is_instance_valid(lg):
				create_tween().tween_property(lg, "modulate:a", 0.55, 0.5)
				Fx.burst($World, Vector2(lx, 210.0), Color("#FFE28A"), 6)
				AudioManager.chime(987.77), CONNECT_ONE_SHOT)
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
		if not await wait_frame():
			return
		var dt := get_process_delta_time()
		# langkahku sering melambat tanpa alasan yang jelas (dipercepat agar nyaman diikuti)
		speed = maxf(28.0, 48.0 - (adwa.global_position.x - 120.0) / 1180.0 * 16.0 + sin(Time.get_ticks_msec() / 900.0) * 3.0)
		adwa.global_position.x += speed * dt
		adwa.sprite.speed_scale = speed / 26.0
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
	await wait(0.8)
	await adwa.walk_to(820.0, 28.0)
	await wait(0.6)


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
