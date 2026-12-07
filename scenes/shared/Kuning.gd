class_name Kuning
extends CharacterBody2D
## Karakter pemain (GDD 5.1, 6). Semua angka rasa berasal dari res://config/feel.tres.

signal jumped
signal landed(impact: float)
signal interacted(target: Node)

@export var feel: FeelConfig = preload("res://config/feel.tres")
@export var surface: String = "grass"   ## bunyi langkah: grass | asphalt | tile | wood
## Ukuran tampilan dan fisika (1 = ukuran lama; adegan rancangan ulang memakai 2).
## Kecepatan, gravitasi, dan lompatan ikut diskalakan supaya rasanya sama.
@export var size_scale: float = 1.0
## Lompat dua kali (kemampuan K2 ke atas). Dimatikan di panggung kode yang teka-tekinya bergantung pada tinggi lompatan.
@export var allow_double_jump: bool = true
## Dash: ketuk/tekan arah (kiri atau kanan) dua kali beruntun → Kuning melesat singkat ke arah itu.
@export var allow_dash: bool = true

const DASH_TAP_WINDOW := 0.3      ## jarak maksimal dua ketukan (detik)
const DASH_TIME := 0.17
const DASH_SPEED_MULT := 2.7      ## kali kecepatan jalan
const DASH_COOLDOWN := 0.45

@onready var visual: Node2D = $Visual
@onready var body: KuningArt = $Visual/Body
@onready var eyes: KuningEyes = $Visual/Eyes
@onready var glow: Sprite2D = $Visual/Glow
@onready var emote_label: Label = $Emote
@onready var trail: CPUParticles2D = $Trail
@onready var dust: CPUParticles2D = $Dust
@onready var interact_area: Area2D = $InteractArea

var facing := 1
var control_enabled := true

var _coyote := 0.0
var _buffer := 0.0
var _jump_held_cut := false
var _air_jumps := 0
var _last_tap_dir := 0
var _last_tap_t := -10.0
var _dash_t := 0.0
var _dash_cd := 0.0
var _dash_dir := 1
var _air_dash := true
var _ghost_t := 0.0
var _was_on_floor := true
var _impulse_scale := Vector2.ONE
var _scale_tween: Tween
var _bob_phase := 0.0
var _breath_t := 0.0
var _idle_time := 0.0
var _look_timer := 0.0
var _sitting := false
var _emote_tween: Tween
var _rng := RandomNumberGenerator.new()

# sentuhan (GDD 6.1)
var _touch_index := -1
var _touch_dir := 0.0
var _touch_jump_held := false


var _emote_icon: Sprite2D


func _ready() -> void:
	add_to_group("player")
	if size_scale != 1.0:
		_apply_size()
	_rng.randomize()
	emote_label.modulate.a = 0.0
	emote_label.add_theme_font_override("font", UiFonts.UI)
	# ♪ tidak ada di font naskah: pakai sprite kecil (aman juga di web)
	_emote_icon = Sprite2D.new()
	_emote_icon.texture = preload("res://art/ui/emote_note.png")
	_emote_icon.position = Vector2(20, 10)
	_emote_icon.visible = false
	emote_label.add_child(_emote_icon)
	trail.lifetime = feel.trail_lifetime
	GameState.settings_changed.connect(_on_settings_changed)
	_on_settings_changed(GameState.settings)


func _apply_size() -> void:
	var k := size_scale
	for path in ["Collision", "InteractArea/Shape"]:
		var cs: CollisionShape2D = get_node(path)
		var sh := cs.shape.duplicate() as CircleShape2D
		sh.radius *= k
		cs.shape = sh
		cs.position *= k
	emote_label.position *= k
	trail.position *= k
	trail.emission_sphere_radius *= k
	dust.emission_rect_extents *= k
	var light := get_node_or_null("Light") as PointLight2D
	if light:
		light.position *= k
		light.texture_scale *= k
	floor_snap_length *= k


func _on_settings_changed(s: Dictionary) -> void:
	trail.amount = 8 if s.get("reduce_motion", false) else 18


# ---------------------------------------------------------------- fisika

func _physics_process(delta: float) -> void:
	var can_control := control_enabled and not GameState.input_locked
	var dir := 0.0
	if can_control:
		dir = clampf(Input.get_axis("move_left", "move_right") + _touch_dir, -1.0, 1.0)
		if Input.is_action_just_pressed("action"):
			_on_action_pressed()
		_check_dash_tap()

	# horizontal: percepatan / perlambatan lembut
	var k := size_scale
	var target := dir * feel.move_speed * k
	var rate := (feel.acceleration if absf(dir) > 0.01 else feel.deceleration) * k
	if absf(dir) > 0.01 and signf(dir) != signf(velocity.x) and absf(velocity.x) > 1.0:
		rate = (feel.acceleration + feel.deceleration) * k   # berbalik arah terasa sigap
	if not is_on_floor():
		rate *= feel.air_control
	velocity.x = move_toward(velocity.x, target, rate * delta)
	if absf(dir) > 0.01:
		facing = 1 if dir > 0 else -1

	# dash: kecepatan tetap ke satu arah, melayang sebentar di udara
	_dash_cd -= delta
	if _dash_t > 0.0:
		_dash_t -= delta
		velocity.x = _dash_dir * feel.move_speed * k * DASH_SPEED_MULT
		velocity.y = minf(velocity.y, 0.0) if not is_on_floor() else velocity.y
		_ghost_t -= delta
		if _ghost_t <= 0.0:
			_ghost_t = 0.035
			_spawn_ghost()
		if _dash_t <= 0.0:
			velocity.x = _dash_dir * feel.move_speed * k
			_kick_scale(Vector2(0.9, 1.1), 0.25)

	# vertikal
	var g := 0.0 if (_dash_t > 0.0 and not is_on_floor()) else feel.gravity * k * (feel.fall_gravity_mult if velocity.y > 0.0 else 1.0)
	velocity.y = minf(velocity.y + g * delta, feel.max_fall_speed * k)

	if is_on_floor():
		_coyote = feel.coyote_time
	else:
		_coyote -= delta
	_buffer -= delta

	if is_on_floor():
		_air_jumps = 1 if can_double_jump() else 0
		_air_dash = true
	if _buffer > 0.0 and _coyote > 0.0:
		_do_jump()
	elif _buffer > 0.0 and _air_jumps > 0 and not is_on_floor():
		_air_jumps -= 1
		_do_jump()
		_ink_splash()
		_double_jump_fx()

	# lepas tombol lebih awal = lompatan pendek
	var holding := (can_control and Input.is_action_pressed("action")) or _touch_jump_held
	if _jump_held_cut and velocity.y < 0.0 and not holding:
		velocity.y *= feel.jump_cut_mult
		_jump_held_cut = false
	if velocity.y >= 0.0:
		_jump_held_cut = false

	var fall_speed := velocity.y
	move_and_slide()

	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor:
		_on_land(fall_speed)
	_was_on_floor = on_floor


func _on_action_pressed() -> void:
	_wake()
	# Aksi kontekstual: menyentuh hanya saat Kuning diam di dekat objek; saat bergerak selalu melompat.
	var still := absf(velocity.x) < 15.0 and absf(Input.get_axis("move_left", "move_right") + _touch_dir) < 0.01
	var target := _find_interactable() if still else null
	if target and is_on_floor():
		var receiver: Node = target if target.has_method("interact") else target.get_parent()
		interacted.emit(receiver)
		if receiver.has_method("interact"):
			receiver.interact(self)
		return
	_buffer = feel.input_buffer_time


func _do_jump() -> void:
	velocity.y = feel.jump_velocity * size_scale
	_buffer = 0.0
	_coyote = 0.0
	_jump_held_cut = true
	_wake()
	_kick_scale(feel.stretch_on_jump, feel.stretch_return_time)
	eyes.flash("happy", 0.35)
	AudioManager.pip()
	jumped.emit()


func can_dash() -> bool:
	return allow_dash and allow_double_jump


## Dua kali tekan arah yang sama dengan cepat → dash (keyboard ← → maupun tombol sentuh ◀ ▶).
func _check_dash_tap() -> void:
	var tap := 0
	if Input.is_action_just_pressed("move_left"):
		tap = -1
	elif Input.is_action_just_pressed("move_right"):
		tap = 1
	if tap == 0:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if tap == _last_tap_dir and now - _last_tap_t <= DASH_TAP_WINDOW and can_dash() 			and _dash_cd <= 0.0 and (is_on_floor() or _air_dash):
		_start_dash(tap)
		_last_tap_dir = 0
	else:
		_last_tap_dir = tap
		_last_tap_t = now


signal dashed

func _start_dash(dir: int) -> void:
	_dash_dir = dir
	facing = dir
	_dash_t = DASH_TIME
	_dash_cd = DASH_COOLDOWN
	_ghost_t = 0.0
	if not is_on_floor():
		_air_dash = false
		velocity.y = minf(velocity.y, 0.0) * 0.3
	_wake()
	# lucu: badan memanjang seperti mochi ditarik, mata tersenyum, debu kecil, bunyi "wus" bernada naik
	_kick_scale(Vector2(1.45, 0.72), 0.3)
	eyes.flash("happy", 0.5)
	AudioManager.play_sfx(Synth.pip(880.0), -10.0, 1.5)
	if is_on_floor():
		Fx.dust(get_parent(), global_position, float(-dir))
	_puff_hearts(dir)
	dashed.emit()


## Bayangan kuning lembut yang tertinggal di belakang saat dash.
func _spawn_ghost() -> void:
	var gh := _DashGhost.new()
	gh.radius = body.r * absf(body.global_transform.get_scale().x)
	gh.global_position = body.global_position
	get_parent().add_child(gh)


## Dua hati mungil meletup di belakang Kuning.
func _puff_hearts(dir: int) -> void:
	for i in 2:
		var h := _DashHeart.new()
		h.global_position = global_position + Vector2(-dir * (6.0 + i * 5.0), -10.0 - i * 4.0) * size_scale
		h.scale = Vector2.ONE * size_scale * (0.9 - i * 0.2)
		get_parent().add_child(h)
		var tw := h.create_tween().set_parallel(true)
		tw.tween_property(h, "global_position", h.global_position + Vector2(-dir * 6.0, -12.0) * size_scale, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(h, "modulate:a", 0.0, 0.6).set_delay(0.15 + i * 0.05)
		tw.chain().tween_callback(h.queue_free)


class _DashGhost extends Node2D:
	var radius := 6.5
	var _a := 0.5
	func _process(delta: float) -> void:
		_a -= delta * 2.2
		scale = Vector2.ONE * (0.75 + _a * 0.5)
		if _a <= 0.0:
			queue_free()
		queue_redraw()
	func _draw() -> void:
		draw_circle(Vector2.ZERO, radius, Color(1.0, 0.85, 0.3, maxf(_a, 0.0)))
		draw_circle(Vector2(-radius * 0.3, -radius * 0.3), radius * 0.35, Color(1.0, 0.97, 0.75, maxf(_a, 0.0) * 0.8))


class _DashHeart extends Node2D:
	func _draw() -> void:
		var c := Color(1.0, 0.55, 0.62, 0.95)
		draw_circle(Vector2(-1.6, -0.8), 1.9, c)
		draw_circle(Vector2(1.6, -0.8), 1.9, c)
		draw_colored_polygon(PackedVector2Array([Vector2(-3.4, -0.2), Vector2(3.4, -0.2), Vector2(0, 3.6)]), c)


## Lompat dua kali: aktif sejak awal (barang di tempat tinggi jadi mudah diambil).
## Hanya dimatikan di layar yang puzzle-nya bergantung padanya (allow_double_jump = false).
func can_double_jump() -> bool:
	return allow_double_jump


var _flip_tween: Tween

## Lompatan kedua yang lucu: salto kecil ke arah hadap, badan "pop" memantul, mata tersenyum,
## kilau kuning dan bunyi pip bernada tinggi.
func _double_jump_fx() -> void:
	_kick_scale(Vector2(1.32, 0.72), 0.34)
	eyes.flash("happy", 0.6)
	AudioManager.play_sfx(Synth.pip(1174.66), -9.0)
	Fx.burst(get_parent(), global_position + Vector2(0, -8) * size_scale, Color(1.0, 0.9, 0.5), 6)
	if GameState.reduce_motion():
		return
	if _flip_tween:
		_flip_tween.kill()
	body.rotation = 0.0
	eyes.rotation = 0.0
	var turn := TAU * float(facing)
	_flip_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_flip_tween.tween_property(body, "rotation", turn, 0.42)
	_flip_tween.tween_property(eyes, "rotation", turn, 0.42)
	_flip_tween.chain().tween_callback(func():
		body.rotation = 0.0
		eyes.rotation = 0.0)


## Cipratan tinta kecil saat lompat kedua.
func _ink_splash() -> void:
	dust.amount = 8
	dust.restart()
	for i in 5:
		var d := Sprite2D.new()
		d.texture = preload("res://art/fx/dot.png")
		d.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		d.modulate = Color(1.0, 0.82, 0.25, 0.9)
		d.scale = Vector2.ONE * randf_range(0.25, 0.45) * size_scale
		d.global_position = global_position + Vector2(0, -3)
		get_parent().add_child(d)
		var dir := Vector2(randf_range(-1.0, 1.0), randf_range(0.3, 1.0)).normalized()
		var tw := d.create_tween().set_parallel(true)
		tw.tween_property(d, "global_position", d.global_position + dir * randf_range(8.0, 16.0) * size_scale, 0.35)
		tw.tween_property(d, "modulate:a", 0.0, 0.35)
		tw.chain().tween_callback(d.queue_free)


func _on_land(fall_speed: float) -> void:
	var impact := clampf(fall_speed / (220.0 * size_scale), 0.25, 1.0)
	var sq := Vector2.ONE.lerp(feel.squash_on_land, impact)
	_kick_scale(sq, feel.squash_return_time)
	if fall_speed > 60.0 * size_scale:
		AudioManager.pup()
		dust.amount = int(lerpf(3, 8, impact))
		dust.restart()
	landed.emit(impact)


func _kick_scale(s: Vector2, return_time: float) -> void:
	if _scale_tween:
		_scale_tween.kill()
	_impulse_scale = s
	_scale_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_scale_tween.tween_property(self, "_impulse_scale", Vector2.ONE, return_time)


func _find_interactable() -> Node:
	for a in interact_area.get_overlapping_areas():
		if a.is_in_group("interactable"):
			return a
	return null


# ---------------------------------------------------------------- tampilan

func _process(delta: float) -> void:
	var speed := absf(velocity.x)
	var on_floor := is_on_floor()
	var moving := speed > 4.0 * size_scale or not on_floor

	# diam: napas, melirik, duduk
	if moving or _has_input():
		_wake()
	else:
		_idle_time += delta
	_breath_t += delta
	var breath := 1.0
	if not moving:
		breath = 1.0 + feel.breath_scale * (0.5 - 0.5 * cos(TAU * _breath_t / feel.breath_period))

	if _idle_time > feel.idle_sit_after and not _sitting:
		_sit()
	elif _idle_time > feel.idle_look_after and not _sitting:
		_look_timer -= delta
		if _look_timer <= 0.0:
			_look_timer = _rng.randf_range(0.9, 1.8)
			eyes.look = Vector2(_rng.randi_range(-1, 1), _rng.randi_range(-1, 0))
	elif _idle_time <= feel.idle_look_after:
		eyes.look = Vector2(facing if speed > 4.0 else 0, 1 if velocity.y > 80.0 else (-1 if velocity.y < -60.0 else 0))

	# memantul kecil saat berjalan (bob) + langkah
	var bob := 0.0
	if on_floor and speed > 4.0:
		var prev := _bob_phase
		_bob_phase += TAU * speed / size_scale * feel.bob_freq_per_speed * delta
		bob = -absf(sin(_bob_phase)) * feel.bob_amplitude * clampf(speed / (feel.move_speed * size_scale), 0.4, 1.0)
		if int(prev / PI) != int(_bob_phase / PI):
			AudioManager.step(surface)
		body.step_phase = fmod(_bob_phase / TAU * 0.5, 1.0)
	else:
		_bob_phase = 0.0
		body.step_phase = -1.0
	body.tuft_sway = lerpf(body.tuft_sway, clampf(-velocity.x / (feel.move_speed * size_scale), -1.0, 1.0) * 0.8 + clampf(velocity.y / 300.0, -0.5, 0.5), minf(delta * 8.0, 1.0))

	# regangan halus di udara mengikuti kecepatan vertikal
	var air := Vector2.ONE
	if not on_floor:
		var k := clampf(absf(velocity.y) / (260.0 * size_scale), 0.0, 1.0) * 0.08
		air = Vector2(1.0 - k, 1.0 + k)

	var sit_scale := Vector2(1.1, 0.86) if _sitting else Vector2.ONE
	var s := _impulse_scale * air * sit_scale
	s.y *= breath
	s.x /= sqrt(breath)
	visual.scale = s * size_scale
	visual.position.y = bob * size_scale

	trail.emitting = moving and speed > 20.0 * size_scale or (not on_floor and absf(velocity.y) > 40.0 * size_scale)
	glow.modulate.a = 0.32 + 0.05 * sin(_breath_t * 1.7)


func _has_input() -> bool:
	return absf(Input.get_axis("move_left", "move_right")) > 0.01 or Input.is_action_pressed("action") or _touch_index != -1


func _wake() -> void:
	_idle_time = 0.0
	if _sitting:
		_sitting = false
		eyes.sleepy = false
		_kick_scale(Vector2(0.92, 1.1), 0.18)


func _sit() -> void:
	_sitting = true
	eyes.look = Vector2.ZERO
	eyes.sleepy = true
	emote("…", 2.0)


## Duduk sekarang juga (mis. di meja praktikum K5.4). Bangun lagi begitu pemain bergerak.
func sit_down() -> void:
	_idle_time = feel.idle_sit_after + 0.01
	if not _sitting:
		_sit()


## Melambai kecil (Penutup 3): badan memantul dan tangan kecil bergoyang di atas kepala.
func wave(times: int = 3) -> void:
	_wake()
	var atlas: Texture2D = preload("res://art/ui/hand_wave.png")
	var hand := Sprite2D.new()
	hand.texture = atlas
	hand.region_enabled = true
	hand.region_rect = Rect2(14, 0, 14, 14)
	hand.position = Vector2(12, -26)
	hand.modulate = Color(1, 0.95, 0.7, 0.0)
	add_child(hand)
	var tw := create_tween()
	tw.tween_property(hand, "modulate:a", 1.0, 0.25)
	for i in times * 2:
		tw.tween_callback(func(): hand.region_rect = Rect2(28 if hand.region_rect.position.x < 20.0 else 0, 0, 14, 14))
		tw.tween_callback(func(): _kick_scale(Vector2(0.94, 1.08), 0.2))
		tw.tween_interval(0.28)
	tw.tween_property(hand, "modulate:a", 0.0, 0.4)
	tw.tween_callback(hand.queue_free)
	await tw.finished


## Emote kecil di atas kepala: "!", "?", "♪", "…" (GDD 5.1).
func emote(text: String, hold: float = 1.2) -> void:
	if _emote_tween:
		_emote_tween.kill()
	_emote_icon.visible = text == "♪"
	emote_label.text = "" if text == "♪" else text
	match text:
		"!": eyes.flash("surprised", hold + 0.3)
		"♪": eyes.flash("happy", hold + 0.3)
		"?": eyes.flash("surprised", 0.6)
	var k := size_scale
	emote_label.position = Vector2(-20, -30) * Vector2(1, k) + Vector2(0, -6.0 * (k - 1.0))
	emote_label.modulate.a = 0.0
	emote_label.scale = Vector2(0.6, 0.6)
	_emote_tween = create_tween()
	_emote_tween.set_parallel(true)
	_emote_tween.tween_property(emote_label, "modulate:a", 1.0, 0.18)
	_emote_tween.tween_property(emote_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_emote_tween.tween_property(emote_label, "position:y", emote_label.position.y - 3.0, 0.25)
	_emote_tween.chain().tween_interval(hold)
	_emote_tween.chain().tween_property(emote_label, "modulate:a", 0.0, 0.4)


# ---------------------------------------------------------------- sentuhan

func _clear_touch() -> void:
	_touch_index = -1
	_touch_dir = 0.0
	_touch_jump_held = false


func _unhandled_input(event: InputEvent) -> void:
	# Mode tombol di layar (HP): gerak hanya lewat tombol (autoload/Controls.gd). Sentuhan bebas di layar
	# TIDAK boleh menggerakkan Kuning: dulu sentuhan saat tombol sedang tersembunyi sesaat tercatat sebagai
	# "jalan ke arah jari", lalu lepasnya jari tidak terbaca → Kuning berjalan sendiri.
	if Controls.touch or Controls.pad_active():
		if _touch_index != -1:
			_clear_touch()
		return
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			var me := get_global_transform_with_canvas().origin + Vector2(0, -8)
			if event.position.distance_to(me) < 28.0:
				_touch_jump_held = true
				_buffer = feel.input_buffer_time
				_wake()
			else:
				_touch_dir = signf(event.position.x - me.x)
		elif not event.pressed and event.index == _touch_index:
			_clear_touch()
	elif event is InputEventScreenDrag and event.index == _touch_index and not _touch_jump_held:
		var me2 := get_global_transform_with_canvas().origin
		if absf(event.position.x - me2.x) > 10.0:
			_touch_dir = signf(event.position.x - me2.x)
