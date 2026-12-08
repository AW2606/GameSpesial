extends MemoryScene
## K2 · Jalan setapak TB2–TB4, siang yang terik (GDD 9.2 momen 2.3–2.6).
## Adwa berjalan sambil melihat ponsel. Tiga siluet datang dari arah berlawanan: kebetulan searah jalan (B6).
## [Sapa] pertama: ditekan → Adwa menunduk, "hampir."; tidak ditekan → tombol meredup sendiri.

const ADWA_SPEED := 28.0
const TRIO_SPEED := 24.0
const TRIO_START := 1180.0
const GLIMMER_DIST := 320.0
const READY_DIST := 115.0

@onready var adwa: Figure = $World/Adwa
@onready var hasya: Figure = $World/Hasya
@onready var friend_a: Figure = $World/FriendA
@onready var friend_b: Figure = $World/FriendB
@onready var meet_zone: TriggerZone = $World/MeetZone
@onready var exit_zone: TriggerZone = $World/Exit
@onready var exit_hint: HintGlow = $World/ExitHint
@onready var lock_bubble: Node2D = $World/Adwa/LockBubble
@onready var sapa: SapaButton = $SapaButton

var _pressed := false
var _phone_seen := false
var _fast := false
var _petals: CPUParticles2D


func _ready() -> void:
	super._ready()
	lock_bubble.visible = false
	sapa.pressed.connect(func(): _pressed = true)
	if StoryRunner.is_past("memory_2", "2.3"):
		adwa.global_position.x = 760.0
		kuning.global_position = Vector2(700, 298)
		_snap_camera()
	if StoryRunner.is_past("memory_2", "2.4"):
		_hide_trio()
	if StoryRunner.is_past("memory_2", "2.6"):
		adwa.global_position.x = 1150.0
		kuning.global_position = Vector2(1100, 298)
		_snap_camera()


func _snap_camera() -> void:
	camera.global_position = kuning.global_position
	camera.reset_smoothing()


func _hide_trio() -> void:
	for n in [hasya, friend_a, friend_b]:
		n.visible = false


func _trio_walk_to(x: float) -> void:
	# berjalan bersama: perempuan di antara dua temannya
	friend_a.walk_to(x, TRIO_SPEED)
	hasya.walk_to(x + 16.0, TRIO_SPEED)
	friend_b.walk_to(x + 32.0, TRIO_SPEED)


# ---------------------------------------------------------------- 2.3 berjalan bersama

func do_walk_together(_beat: Dictionary) -> void:
	await meet_zone.wait_enter()
	kuning.emote("♪")
	AudioManager.set_music_layers(2)
	_spawn_path_sparks.call_deferred()
	await wait(0.6)
	adwa.walk_to(1120.0, ADWA_SPEED)        # tidak ditunggu: Kuning berjalan di sampingnya


func _spawn_path_sparks() -> void:
	var thoughts := [
		"Pohon ketapang di pinggir jalan setapak bergoyang pelan.",
		"Bayangan di aspal memanjang oleh matahari siang.",
		"Angin membawa tawa mahasiswa dari arah gedung kuliah.",
		"Langkah Adwa sejenak terasa ringan.",
	]
	var xs := [260.0, 420.0, 580.0, 740.0]
	for idx in xs.size():
		var sp := Area2D.new()
		sp.collision_layer = 0
		sp.collision_mask = 2
		sp.position = Vector2(xs[idx], 272.0 - (idx % 2) * 14.0)
		var cs := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 15.0
		cs.shape = c
		sp.add_child(cs)
		var glow := Sprite2D.new()
		glow.texture = preload("res://art/fx/glow.png")
		glow.scale = Vector2(0.45, 0.45)
		glow.modulate = Color("#FFE388", 0.72)
		sp.add_child(glow)
		var dot := Sprite2D.new()
		dot.texture = preload("res://art/fx/dot.png")
		dot.scale = Vector2(0.55, 0.55)
		dot.modulate = Color("#FFF9DB")
		sp.add_child(dot)
		$World.call_deferred("add_child", sp)
		var note_txt := str(thoughts[idx])
		var hz := AudioManager.random_pentatonic(3, 8)
		sp.body_entered.connect(func(b: Node):
			if not b.is_in_group("player") or not is_instance_valid(sp):
				return
			AudioManager.chime(hz)
			Fx.burst($World, sp.position, Color("#FFE28A"), 8)
			if kuning:
				kuning.emote("♪", 1.0)
			var tree := get_tree()
			var ui := tree.get_first_node_in_group("story_ui") if tree else null
			if ui and ui.has_method("is_showing") and not ui.is_showing() and ui.has_method("toast_text"):
				ui.toast_text(note_txt)
			sp.queue_free(), CONNECT_ONE_SHOT)


# ---------------------------------------------------------------- 2.4 papasan & [Sapa] pertama

func do_papasan_siang(_beat: Dictionary) -> void:
	friend_a.global_position.x = TRIO_START
	hasya.global_position.x = TRIO_START + 16.0
	friend_b.global_position.x = TRIO_START + 32.0
	_trio_walk_to(-80.0)
	_pressed = false
	var glimmered := false
	var ov := Fx.create_romance_overlay(self)
	while true:
		if not await wait_frame():
			return
		var d := hasya.global_position.x - adwa.global_position.x
		Fx.set_romance_intensity(ov, clampf(1.0 - absf(d) / 220.0, 0.0, 1.0))
		if not glimmered and d < GLIMMER_DIST:
			glimmered = true
			AudioManager.duck_music(-9.0, 2.0)       # musik meredup
			await wait(0.8)
			if not is_inside_tree():
				return
			AudioManager.hasya_motif()               # lalu 2 nada Tema Hasya
			sapa.glimmer()
			Fx.heartbeat_vignette(self)
			_petals = Fx.hasya_petals($World, Rect2(adwa.global_position.x - 40.0, 120.0, 320.0, 140.0), 18)
		if glimmered and absf(d) < READY_DIST and sapa.state == SapaButton.State.GLIMMER:
			sapa.make_ready()
			if kuning:
				kuning.emote("!", 1.2)
				if kuning.is_on_floor():
					kuning.velocity.y = -110.0
		if _pressed and sapa.is_ready_state():
			adwa.stop_walking()
			adwa.play_once("down")                  # menatap sepatu
			if kuning:
				kuning.emote("…", 1.8)
			await sapa.almost()
			break
		if d < -40.0:                                # mereka sudah lewat
			if sapa.state != SapaButton.State.HIDDEN:
				await sapa.fade()
			break
	if not is_inside_tree():
		return
	Fx.set_romance_intensity(ov, 0.0)
	if is_instance_valid(ov.get("layer")):
		(ov.get("layer") as Node).queue_free()
	# biarkan mereka menjauh sebentar sebelum menulis
	while hasya.global_position.x > adwa.global_position.x - 70.0:
		if not await wait_frame():
			return
	adwa.stop_walking()
	adwa.play("phone")
	await wait(0.6)


# ---------------------------------------------------------------- 2.5 menoleh ke belakang

func do_look_back(_beat: Dictionary) -> void:
	lock()
	adwa.stop_walking()
	adwa.play_once("turn")
	await wait(0.6)
	# kamera melambat; ujung hijab bergerak pelan ditiup angin (animasi jalan Hasya)
	var mid := (adwa.global_position + hasya.global_position) / 2.0 + Vector2(0, -26)
	Fx.ambient_motes($World, Rect2(mid.x - 140.0, 180.0, 280.0, 120.0), "dew", 16)
	await camera.focus_on(mid, 1.12, 3.2)
	await wait(1.6)
	unlock()


# ---------------------------------------------------------------- 2.6 layar kunci

func do_lock_screen(_beat: Dictionary) -> void:
	camera.release_focus(2.0)
	AudioManager.duck_music(0.0, 3.0)
	_spawn_page(Vector2(adwa.global_position.x - 50.0, 282.0))
	adwa.play("phone")
	await wait(1.0)
	adwa.walk_to(1300.0, 26.0)
	var near := 0.0
	var t := 0.0
	while not _phone_seen:
		if not await wait_frame():
			return
		var dt := get_process_delta_time()
		t += dt
		var dx := absf(kuning.global_position.x - adwa.global_position.x)
		near = near + dt if dx < 30.0 and absf(kuning.global_position.y - adwa.global_position.y) < 40.0 else 0.0
		if near > 0.5 or t > 16.0 or _fast:
			_phone_seen = true
	lock()
	lock_bubble.visible = true
	lock_bubble.scale = Vector2(0.2, 0.2)
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lock_bubble, "scale", Vector2.ONE, 0.35)
	await wait(0.9)
	kuning.emote("?", 1.6)
	await wait(2.2)
	var tw2 := create_tween()
	tw2.tween_property(lock_bubble, "scale", Vector2(0.2, 0.2), 0.2)
	await tw2.finished
	lock_bubble.visible = false
	unlock()


func do_leave_path(_beat: Dictionary) -> void:
	adwa.walk_to(1440.0, 16.0)
	exit_hint.activate()
	await exit_zone.wait_enter()
	exit_hint.deactivate()


func _spawn_page(pos: Vector2) -> void:
	if "n04" in GameState.notes_found:
		return
	var c := Collectible.new()
	c.kind = "note"
	c.id = "n04"
	c.position = pos
	$World.add_child(c)


func debug_complete() -> void:
	match StoryRunner.current_beat:
		"2.3":
			kuning.global_position = meet_zone.global_position
		"2.4":
			# percepat rombongan supaya segera berpapasan
			var base := minf(friend_a.global_position.x, adwa.global_position.x + READY_DIST - 10.0)
			friend_a.global_position.x = base
			hasya.global_position.x = base + 16.0
			friend_b.global_position.x = base + 32.0
			_trio_walk_to(-80.0)
		"2.6":
			_fast = true
		"2.6b":
			kuning.global_position = exit_zone.global_position
