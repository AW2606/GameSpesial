extends MemoryScene
## K1 · Balkon lantai tiga, malam pertama (GDD 9.1, momen 1.6b–1.9).
## Adwa menelepon Ibu. Kuning boleh naik ke pot lalu ke pagar balkon dan duduk menemaninya.
## Saat warmth naik ke 0.2, bunga-bunga di taman bawah mekar kuning.

## Animasi Adwa di balkon: K1 "phone" (menelepon Ibu), K2 "write" (menulis di buku catatan).
@export var adwa_anim: String = "phone"
## Jendela asrama di seberang ikut menguning (K2, warmth 0.40).
@export var window_lights: bool = false
## Halaman catatan yang bisa dipungut di balkon (kosong = tidak ada).
@export var page_id: String = ""
@export var page_pos: Vector2 = Vector2(470, 206)

@onready var adwa: Figure = $World/Adwa
@onready var lights_root: Node2D = $CityLights

var _rng := RandomNumberGenerator.new()
var _lights: Array[Sprite2D] = []


func _ready() -> void:
	super._ready()
	_rng.seed = 1412
	AudioManager.set_ambience("crickets", Synth.cricket_loop(), -6.0, 3.0)
	adwa.facing = 1
	adwa.play(adwa_anim)
	_make_city_lights()
	if window_lights:
		_make_windows()
	if page_id != "" and not (page_id in GameState.notes_found):
		var c := Collectible.new()
		c.kind = "note"
		c.id = page_id
		c.position = page_pos
		$World.add_child(c)


## Lampu-lampu asrama lain di seberang jalan setapak (novel Bab 5) — menyala kuning di warmth 0.40.
func _make_windows() -> void:
	var root: Node2D = get_node_or_null("DormAcross")
	if root == null:
		return
	for fy in 3:
		for i in 15:
			var y := YellowableNode.new()
			y.threshold = 0.4
			y.cold_color = Color("#3B3A68")
			y.warm_color = Color("#FFD86A")
			y.burst = false
			var r := ColorRect.new()
			r.name = "W"
			r.size = Vector2(16, 20)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			y.add_child(r)
			y.target_path = NodePath("W")
			y.position = Vector2(80 + i * 34, 60 + fy * 60)
			root.add_child(y)


func _make_city_lights() -> void:
	var dot := preload("res://art/fx/dot.png")
	for i in 34:
		var s := Sprite2D.new()
		s.texture = dot
		s.position = Vector2(_rng.randf_range(4.0, 636.0), _rng.randf_range(150.0, 205.0))
		var warm := _rng.randf() < 0.6
		s.modulate = Color(1.0, 0.85, 0.55, 0.8) if warm else Color(0.75, 0.82, 1.0, 0.7)
		s.scale = Vector2.ONE * _rng.randf_range(0.12, 0.2)
		s.set_meta("phase", _rng.randf() * TAU)
		s.set_meta("rate", _rng.randf_range(0.4, 1.3))
		lights_root.add_child(s)
		_lights.append(s)


func _process(delta: float) -> void:
	var calm := GameState.reduce_motion()
	for s in _lights:
		var p: float = s.get_meta("phase") + delta * float(s.get_meta("rate"))
		s.set_meta("phase", p)
		s.self_modulate.a = 1.0 if calm else 0.65 + 0.35 * sin(p)


func do_settle(_beat: Dictionary) -> void:
	await wait(2.5)


func do_close_memory(_beat: Dictionary) -> void:
	await wait(3.0)
	lock()
	if camera:
		await camera.focus_on(adwa.global_position + Vector2(20, -24), 1.15, 2.5)
	await wait(2.0)
	unlock()
