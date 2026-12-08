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
var _bloomed := false


func _ready() -> void:
	_build_atmosphere()
	super._ready()
	_rng.seed = 1412
	AudioManager.set_ambience("crickets", Synth.cricket_loop(), -6.0, 3.0)
	adwa.facing = 1
	adwa.play(adwa_anim)
	_make_city_lights()
	if window_lights:
		_make_windows()
	if page_id != "" and page_id != "n05" and not (page_id in GameState.notes_found):
		var c := Collectible.new()
		c.kind = "note"
		c.id = page_id
		c.position = page_pos
		$World.add_child(c)
	GameState.warmth_changed.connect(_on_warmth_changed)
	_on_warmth_changed(GameState.warmth)


## Lampu-lampu asrama lain di seberang jalan setapak (novel Bab 5) — menyala kuning di warmth 0.40.
func _make_windows() -> void:
	var across: Node2D = get_node_or_null("DormAcross")
	if across == null:
		return
	var holder := Node2D.new()
	holder.name = "WindowGlows"
	add_child(holder)
	move_child(holder, across.get_index() + 1)
	var rows := [160.0, 185.0, 210.0]
	for fy in rows.size():
		for i in 12:
			var y := YellowableNode.new()
			y.threshold = 0.4
			y.cold_color = Color(0.52, 0.58, 0.88, 0.12)
			y.warm_color = Color(1.0, 0.84, 0.42, 0.58)
			y.burst = false
			var glow := Sprite2D.new()
			glow.name = "W"
			glow.texture = preload("res://art/fx/glow.png")
			glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			var mat := CanvasItemMaterial.new()
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			glow.material = mat
			glow.scale = Vector2(0.24, 0.22)
			y.add_child(glow)
			y.target_path = NodePath("W")
			y.position = Vector2(362.0 + i * 22.0, rows[fy])
			holder.add_child(y)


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
	if page_id == "n05" and not ("n05" in GameState.notes_found):
		GameState.collect("note", "n05")
		GameState.mark_note_shown("n05")
	await wait(2.5)
	if not is_inside_tree():
		return
	lock()
	if camera:
		await camera.focus_on(adwa.global_position + Vector2(20, -24), 1.15, 2.5)
	await wait(2.0)
	unlock()


func _build_atmosphere() -> void:
	# Siluet Asrama TB4 cat air di seberang jalan setapak (Novel Bab 2; K2 memakai DormAcross)
	if get_node_or_null("DormAcross") == null:
		var tb4 := Sprite2D.new()
		tb4.name = "TB4Silhouette"
		tb4.texture = load("res://art/painted/k1/tb4_balcony.png")
		tb4.centered = false
		tb4.scale = Vector2(0.5, 0.5)
		tb4.position = Vector2(360, 48)
		tb4.modulate = Color(1.0, 1.0, 1.0, 0.92)
		var tf := get_node_or_null("TreesFar")
		add_child(tb4)
		if tf:
			move_child(tb4, tf.get_index())
	# Kunang-kunang malam pelan di taman bawah balkon (GDD 189)
	Fx.ambient_motes(self, Rect2(40, 180, 560, 150), "fireflies", 16)


func _on_warmth_changed(w: float) -> void:
	if not _bloomed and w >= 0.19:
		_bloomed = true
		var fl_root := get_node_or_null("GardenFlowers")
		if fl_root:
			for ch in fl_root.get_children():
				if ch is Node2D:
					Fx.burst(self, (ch as Node2D).global_position + Vector2(0, -6), Color("#FFE868"), 5)
