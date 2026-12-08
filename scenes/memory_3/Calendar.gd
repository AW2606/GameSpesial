extends MemoryScene
## K3 · Kalender penuh lingkaran merah (GDD 9.3 momen 3.1; novel Bab 6).
## Mini-game ringan: lima catatan tempel beterbangan pelan di kamar. Kuning menyentuhnya,
## lalu catatan itu menempel di sekitar kalender. Tidak ada kondisi gagal.

const SPOTS := [Vector2(150, 290), Vector2(96, 266), Vector2(330, 254), Vector2(520, 232), Vector2(600, 290)]
const SLOTS := [Vector2(-24, -14), Vector2(22, -10), Vector2(-22, 10), Vector2(24, 14), Vector2(0, 24)]

@onready var calendar: Sprite2D = $World/CalendarSprite
@onready var notes_root: Node2D = $World/Notes
@onready var roommate: Figure = $World/Roommate
@onready var adwa: Figure = $World/Adwa

var _notes: Array[Area2D] = []
var _base: Array[Vector2] = []
var _stuck := 0
var _t := 0.0
var _hint: HintGlow
var _idle := 0.0


func _ready() -> void:
	super._ready()
	var atlas: Texture2D = preload("res://art/sprites/sticky_notes.png")
	for i in SPOTS.size():
		var a := Area2D.new()
		a.collision_layer = 0
		a.collision_mask = 2
		a.position = SPOTS[i]
		var cs := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 7.0
		cs.shape = c
		a.add_child(cs)
		var sp := Sprite2D.new()
		var at := AtlasTexture.new()
		at.atlas = atlas
		at.region = Rect2((i % 3) * 8, 0, 8, 8)
		sp.texture = at
		sp.name = "Sprite"
		a.add_child(sp)
		notes_root.add_child(a)
		a.body_entered.connect(_on_note_touched.bind(a))
		_notes.append(a)
		_base.append(SPOTS[i])
	_hint = HintGlow.new()
	_hint.radius = 0.4
	notes_root.add_child(_hint)
	if StoryRunner.is_past("memory_3", "3.1"):
		for i in _notes.size():
			_stick(_notes[i], i, true)


func _process(delta: float) -> void:
	_t += delta
	var calm := GameState.reduce_motion()
	for i in _notes.size():
		var n := _notes[i]
		if n.get_meta("stuck", false):
			continue
		# beterbangan pelan, seperti ditiup kipas angin
		if not calm:
			n.position = _base[i] + Vector2(sin(_t * 0.9 + i * 1.7) * 4.0, sin(_t * 1.6 + i) * 2.0)
			n.get_node("Sprite").rotation = sin(_t * 2.2 + i) * 0.25
	# petunjuk lembut ke catatan terdekat yang belum menempel
	var best: Area2D = null
	for n in _notes:
		if not n.get_meta("stuck", false) and (best == null or n.global_position.distance_to(kuning.global_position) < best.global_position.distance_to(kuning.global_position)):
			best = n
	if best:
		_hint.global_position = best.global_position


func _on_note_touched(body: Node, note: Area2D) -> void:
	if not body.is_in_group("player") or note.get_meta("stuck", false):
		return
	_stick(note, _notes.find(note), false)


func _stick(note: Area2D, i: int, instant: bool) -> void:
	note.set_meta("stuck", true)
	note.set_deferred("monitoring", false)
	_stuck += 1
	var slot: Vector2 = SLOTS[i]
	var target := calendar.global_position + slot
	var sp: Sprite2D = note.get_node("Sprite")
	var rots: Array[float] = [-0.18, 0.12, 0.2, -0.1, 0.05]
	var rot := rots[i]
	if instant:
		note.global_position = target
		sp.rotation = rot
		return
	_hint.progress()
	AudioManager.page_flip()
	AudioManager.pip()
	var from := note.global_position
	var mid := (from + target) / 2.0 + Vector2(0, -40)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(t: float): note.global_position = from.lerp(mid, t).lerp(mid.lerp(target, t), t), 0.0, 1.0, 0.8)
	tw.parallel().tween_property(sp, "rotation", rot, 0.8)
	tw.tween_callback(func(): AudioManager.piano_note(AudioManager.random_pentatonic(4, 8), -14.0))


func do_sticky_notes(_beat: Dictionary) -> void:
	_hint.activate()
	while _stuck < _notes.size():
		if not await wait_frame():
			return
	_hint.deactivate()
	await wait(0.9)
	kuning.emote("♪")
	# teman sekamar menoleh dari kasurnya: kamarku mulai terlihat seperti lokasi penyelidikan
	roommate.facing = 1
	await wait(1.0)


func debug_complete() -> void:
	for i in _notes.size():
		if not _notes[i].get_meta("stuck", false):
			_stick(_notes[i], i, false)
