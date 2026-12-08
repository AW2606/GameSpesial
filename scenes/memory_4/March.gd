extends MemoryScene
## K4 · Rombongan angkatan berbaju hijau (GDD 9.4 momen 4.1; novel Bab 9).
## Kuning ikut di tengah barisan. Barisan melangkah dengan ritme tetap; kalau Kuning tertinggal,
## barisan melambat dan menunggu. Tidak bisa gagal.

const SPACING := 24.0
const SPEED := 48.0
const STEP_TIME := 0.42
const END_X := 1640.0
## dari depan ke belakang; "_" = tempat Kuning
const ORDER := ["g1", "gh", "g2", "g3", "gh", "adwa", "_", "g2", "gh", "g1", "gh", "g3"]

@onready var line_root: Node2D = $World/Line

var _members: Array[Figure] = []
var _offsets: Array[float] = []
var _gap_offset := 0.0
var _front := 360.0
var _speed := SPEED
var _step_t := 0.0
var _in_step_t := 0.0
var _walking := false
var _glow: Sprite2D
var _boost_t := 0.0


func _ready() -> void:
	super._ready()
	for i in ORDER.size():
		var off := -i * SPACING
		if ORDER[i] == "_":
			_gap_offset = off
			continue
		var n := Figure.new()
		n.height = 42.0
		n.walk_speed = 34.0
		n.body_color = Color(0.25, 0.22, 0.35, 1)
		n.rim_color = Color(1, 0.89, 0.74, 1)
		n.rim_strength = 1.0
		n.accent = Color(0.42, 0.68, 0.46, 1)   # baju angkatan hijau
		if ORDER[i] == "adwa":
			n.kind = "adwa"
			n.height = 44.0
			n.speaker_id = "adwa"
		else:
			n.kind = "woman" if ORDER[i] in ["g2", "gh"] else "man"
		line_root.add_child(n)
		n.global_position = Vector2(_front + off, 300)
		_members.append(n)
		_offsets.append(off)
	kuning.global_position = Vector2(_front + _gap_offset, 298)
	_glow = Sprite2D.new()
	_glow.texture = preload("res://art/fx/glow.png")
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	_glow.scale = Vector2(0.3, 0.3)
	_glow.modulate = Color(1, 0.86, 0.45, 0.0)
	$World.add_child(_glow)
	if StoryRunner.is_past("memory_4", "4.1"):
		_place(END_X)


func _place(front: float) -> void:
	_front = front
	for i in _members.size():
		_members[i].global_position.x = _front + _offsets[i]


func _process(delta: float) -> void:
	if not _walking:
		_glow.modulate.a = move_toward(_glow.modulate.a, 0.0, delta)
		return
	var gap_x := _front + _gap_offset
	var dx := kuning.global_position.x - gap_x
	var in_step := absf(dx) < 14.0
	# tertinggal → barisan melambat dan menunggu (tidak ada yang ditinggalkan)
	var spd_now := SPEED + (18.0 if _boost_t > 0.0 else 0.0)
	if _boost_t > 0.0:
		_boost_t = maxf(0.0, _boost_t - delta)
	var target_speed := spd_now
	if dx < -40.0:
		target_speed = lerpf(spd_now, 0.0, clampf((-dx - 40.0) / 50.0, 0.0, 1.0))
	_speed = move_toward(_speed, target_speed, delta * 40.0)
	_place(_front + _speed * delta)
	var anim := "walk" if _speed > 4.0 else "idle"
	for m in _members:
		m.facing = 1
		m.play(anim)
	# langkah serempak
	if _speed > 4.0:
		_step_t += delta
		if _step_t >= STEP_TIME:
			_step_t = 0.0
			AudioManager.step("asphalt")
	if in_step:
		_in_step_t += delta
		if _in_step_t > 5.0:
			_in_step_t = 0.0
			kuning.emote("♪")
	_glow.global_position = kuning.global_position + Vector2(0, -6)
	_glow.modulate.a = move_toward(_glow.modulate.a, 0.22 if in_step else 0.0, delta * 0.8)


func do_march(_beat: Dictionary) -> void:
	await wait(1.0)
	AudioManager.set_music_layers(3)
	_spawn_spirit_sparks()
	_walking = true
	while _front < END_X:
		if not await wait_frame():
			return
	_walking = false
	for m in _members:
		m.play("idle")
	await wait(1.0)


func _spawn_spirit_sparks() -> void:
	var cheers := [
		"Ayo, jangan sampai terpisah!",
		"Langkahnya kompak ya!",
		"Satu angkatan, satu barisan.",
	]
	for idx in 6:
		var sp := Area2D.new()
		sp.collision_layer = 0
		sp.collision_mask = 2
		sp.position = Vector2(540.0 + idx * 170.0, 272.0 - (idx % 2) * 14.0)
		var cs := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 16.0
		cs.shape = c
		sp.add_child(cs)
		var g := Sprite2D.new()
		g.texture = preload("res://art/fx/glow.png")
		g.scale = Vector2(0.45, 0.45)
		g.modulate = Color("#8CE69B", 0.78)
		sp.add_child(g)
		var d := Sprite2D.new()
		d.texture = preload("res://art/fx/dot.png")
		d.scale = Vector2(0.55, 0.55)
		d.modulate = Color("#FFF4B8")
		sp.add_child(d)
		$World.add_child(sp)
		var ch := str(cheers[idx % cheers.size()])
		sp.body_entered.connect(func(b: Node):
			if not b.is_in_group("player") or not is_instance_valid(sp):
				return
			_boost_t = 1.6
			AudioManager.chime(880.0 + idx * 55.0)
			Fx.burst($World, sp.position, Color("#A4F0A8"), 8)
			kuning.emote("♪", 1.1)
			var tree := get_tree()
			var ui := tree.get_first_node_in_group("story_ui") if tree else null
			if idx % 2 == 0 and ui and ui.has_method("is_showing") and not ui.is_showing() and ui.has_method("toast_text"):
				ui.toast_text(ch)
			sp.queue_free(), CONNECT_ONE_SHOT)


func debug_complete() -> void:
	_place(END_X - 30.0)
	kuning.global_position = Vector2(_front + _gap_offset, 298)
