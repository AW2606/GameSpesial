extends MemoryScene
## K4 · Rombongan angkatan berbaju hijau (GDD 9.4 momen 4.1; novel Bab 9).
## Kuning ikut di tengah barisan. Barisan melangkah dengan ritme tetap; kalau Kuning tertinggal,
## barisan melambat dan menunggu. Tidak bisa gagal.

const SPACING := 24.0
const SPEED := 30.0
const STEP_TIME := 0.5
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
	var target_speed := SPEED
	if dx < -40.0:
		target_speed = lerpf(SPEED, 0.0, clampf((-dx - 40.0) / 50.0, 0.0, 1.0))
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
	await wait(1.5)
	AudioManager.set_music_layers(3)
	_walking = true
	while _front < END_X:
		await get_tree().process_frame
	_walking = false
	for m in _members:
		m.play("idle")
	await wait(1.2)


func debug_complete() -> void:
	_place(END_X - 30.0)
	kuning.global_position = Vector2(_front + _gap_offset, 298)
