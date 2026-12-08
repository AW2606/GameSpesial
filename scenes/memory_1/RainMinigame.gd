extends MemoryScene
## K1 · Hujan sore di luar asrama (GDD 9.1, momen 1.6).
## 12 tetes besar jatuh pelan; Kuning menangkapnya supaya buku catatan di bangku tidak basah.
## Tidak ada kondisi gagal. Setiap tetes yang tertangkap = satu nada piano (naik).

const DROP_COUNT := 12
const FALL_SPEED := Vector2(40.0, 56.0)
const BENCH_X := 320.0
const NOTES := [293.66, 329.63, 369.99, 440.00, 493.88, 587.33, 659.25, 739.99, 880.00, 987.77, 1174.66, 1318.51]

@onready var rain_fx: CPUParticles2D = $RainFx
@onready var drops_root: Node2D = $World/Drops
@onready var note_spot: Node2D = $World/NoteSpot

var _spawned := 0
var _resolved := 0
var _caught := 0
var _rng := RandomNumberGenerator.new()
var _finish_now := false
var _ripple_t := 0.25


func _ready() -> void:
	_build_atmosphere()
	super._ready()
	_rng.randomize()
	if StoryRunner.is_past("memory_1", "1.6"):
		rain_fx.emitting = false
		_spawn_page()


func do_catch_rain(beat: Dictionary) -> void:
	var total := int(beat.get("drops", DROP_COUNT))
	await wait(1.5)
	while _resolved < total and not _finish_now:
		if _spawned < total and drops_root.get_child_count() < 2:
			_spawn_drop()
			await wait(_rng.randf_range(1.3, 2.1))
			if not is_inside_tree():
				return
		else:
			if not await wait_frame():
				return
	if not is_inside_tree():
		return
	# hujan reda pelan-pelan
	var tw := create_tween()
	tw.tween_property(rain_fx, "modulate:a", 0.0, 3.0)
	AudioManager.set_ambience("rain", "res://audio/ambience/rain.ogg", -20.0, 3.0)
	await wait(2.0)
	if not is_inside_tree():
		return
	kuning.emote("♪")
	_spawn_page()
	# beri waktu memungut halaman di samping bangku (tidak wajib)
	var t := 0.0
	while t < 9.0 and not ("n02" in GameState.notes_found) and not _finish_now:
		if not await wait_frame():
			return
		t += get_process_delta_time()
	var tree := get_tree()
	if tree == null:
		return
	var ui := tree.get_first_node_in_group("story_ui")
	while is_instance_valid(ui) and ui.is_showing():
		if not await wait_frame():
			return
	await wait(1.0)


func _spawn_drop() -> void:
	_spawned += 1
	var d := Area2D.new()
	d.collision_layer = 0
	d.collision_mask = 2
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 5.0
	cs.shape = c
	d.add_child(cs)
	var glow := Sprite2D.new()
	glow.texture = preload("res://art/fx/glow.png")
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = mat
	glow.scale = Vector2(0.28, 0.28)
	glow.modulate = Color(0.75, 0.85, 1.0, 0.45)
	d.add_child(glow)
	var s := Sprite2D.new()
	s.texture = preload("res://art/fx/dot.png")
	s.scale = Vector2(0.9, 1.25)
	s.modulate = Color(0.82, 0.9, 1.0, 0.95)
	d.add_child(s)
	d.position = Vector2(BENCH_X + _rng.randf_range(-90.0, 90.0), -10.0)
	d.set_meta("speed", _rng.randf_range(FALL_SPEED.x, FALL_SPEED.y))
	d.set_meta("phase", _rng.randf() * TAU)
	d.body_entered.connect(_on_drop_touched.bind(d))
	drops_root.add_child(d)


func _physics_process(delta: float) -> void:
	_ripple_t -= delta
	if _ripple_t <= 0.0 and rain_fx.emitting:
		_ripple_t = 0.55
		Fx.ripple($World, Vector2(_rng.randf_range(70.0, 570.0), _rng.randf_range(302.0, 326.0)))
	for d in drops_root.get_children():
		if d.get_meta("done", false):
			continue
		var t: float = d.get_meta("phase") + delta * 2.0
		d.set_meta("phase", t)
		d.position.y += float(d.get_meta("speed")) * delta
		d.position.x += sin(t) * 6.0 * delta
		if d.position.y >= 298.0:
			_miss(d)


func _on_drop_touched(body: Node, d: Area2D) -> void:
	if not body.is_in_group("player") or d.get_meta("done", false):
		return
	d.set_meta("done", true)
	AudioManager.piano_note(NOTES[mini(_caught, NOTES.size() - 1)], -7.0)
	_caught += 1
	_resolved += 1
	Fx.burst($World, d.position, Color(1.0, 0.9, 0.55), 7)
	if _caught % 4 == 0:
		kuning.emote("♪")
	var tw := create_tween().set_parallel(true)
	tw.tween_property(d, "scale", Vector2(1.8, 1.8), 0.25)
	tw.tween_property(d, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(d.queue_free)


func _miss(d: Area2D) -> void:
	d.set_meta("done", true)
	_resolved += 1
	AudioManager.play_sfx(Synth.step("tile", 0), -20.0, 1.6)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(d, "scale", Vector2(1.6, 0.3), 0.15)
	tw.tween_property(d, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(d.queue_free)


func _spawn_page() -> void:
	if "n02" in GameState.notes_found:
		return
	var c := Collectible.new()
	c.kind = "note"
	c.id = "n02"
	c.position = note_spot.position
	note_spot.get_parent().add_child(c)


func _build_atmosphere() -> void:
	# Sorot cahaya hangat kecil di atas bangku & buku catatan yang terbuka
	Fx.sunbeam($World, Vector2(320, 178), 36.0, 128.0, 124.0, 0.0, Color("#FFE8AE"), 0.16)


func debug_complete() -> void:
	_finish_now = true
