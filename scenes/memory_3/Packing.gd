extends MemoryScene
## K3 · Pindahan, mini-game berkemas (GDD 9.3 momen 3.3; novel Bab 7).
## Kalender, lampu meja, cangkir, dan buku dimasukkan ke kardus: disentuh Kuning, atau diklik/diketuk.
## Setiap barang yang masuk memunculkan kilasan kecil kenangan (tanpa kata). Selotip kuning lalu muncul.

const BOX := Vector2(320, 286)
## id → [posisi, tekstur, kilasan]
const ITEMS := {
	"kalender": [Vector2(540, 228), "res://art/sprites/calendar.png", "sticky"],
	"lampu": [Vector2(446, 260), "res://art/sprites/desk_lamp.png", "lamp"],
	"cangkir": [Vector2(400, 265), "res://art/sprites/cup.png", "cup"],
	"buku": [Vector2(112, 276), "res://art/sprites/books.png", "page"],
}

@onready var items_root: Node2D = $World/Items
@onready var adwa: Figure = $World/Adwa
@onready var roommate: Figure = $World/Roommate

var _areas: Array[Area2D] = []
var _packed := 0
var _hint: HintGlow


func _ready() -> void:
	super._ready()
	_hint = HintGlow.new()
	_hint.radius = 0.5
	items_root.add_child(_hint)
	var past := StoryRunner.is_past("memory_3", "3.3")
	for id in ITEMS.keys():
		var data: Array = ITEMS[id]
		var a := Area2D.new()
		a.name = id
		a.collision_layer = 0
		a.collision_mask = 2
		a.input_pickable = true
		a.position = data[0]
		var sp := Sprite2D.new()
		sp.name = "Sprite"
		sp.texture = load(data[1])
		a.add_child(sp)
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = sp.texture.get_size() + Vector2(4, 4)
		cs.shape = r
		a.add_child(cs)
		items_root.add_child(a)
		a.body_entered.connect(_on_body.bind(a))
		a.input_event.connect(_on_input.bind(a))
		_areas.append(a)
		if past:
			a.visible = false
			a.set_meta("packed", true)
			_packed += 1
	if past:
		_spawn_tape()


func _on_body(b: Node, a: Area2D) -> void:
	if b.is_in_group("player"):
		_pack(a)


## Drag & drop versi sederhana: klik/ketuk barangnya, ia terbang ke kardus.
func _on_input(_vp: Node, ev: InputEvent, _idx: int, a: Area2D) -> void:
	if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
		_pack(a)


func _process(_delta: float) -> void:
	for a in _areas:
		if not a.get_meta("packed", false):
			_hint.global_position = a.global_position
			return


func _pack(a: Area2D) -> void:
	if a.get_meta("packed", false):
		return
	a.set_meta("packed", true)
	a.set_deferred("monitoring", false)
	a.input_pickable = false
	_hint.progress()
	AudioManager.pip()
	var from := a.global_position
	var target := BOX + Vector2((_packed - 1.5) * 6.0, 0)
	var mid := Vector2((from.x + target.x) / 2.0, minf(from.y, target.y) - 50.0)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(t: float): a.global_position = from.lerp(mid, t).lerp(mid.lerp(target, t), t), 0.0, 1.0, 0.9)
	tw.parallel().tween_property(a, "scale", Vector2(0.75, 0.75), 0.9)
	tw.tween_callback(func(): AudioManager.play_sfx(Synth.pup(150.0), -8.0))
	_flash(String(ITEMS[String(a.name)][2]))
	_packed += 1


## Kilasan kenangan: lingkaran samar di atas kardus berisi gambar kecil dari masa lalu.
func _flash(kind: String) -> void:
	await wait(0.9)
	var root := Node2D.new()
	root.position = BOX + Vector2(0, -62)
	root.modulate.a = 0.0
	$World.add_child(root)
	var halo := Sprite2D.new()
	halo.texture = preload("res://art/fx/glow.png")
	halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	halo.scale = Vector2(0.55, 0.55)
	halo.modulate = Color(0.97, 0.93, 0.86, 0.55)
	root.add_child(halo)
	var icon := Sprite2D.new()
	match kind:
		"sticky":
			icon.texture = preload("res://art/sprites/sticky_notes.png")
		"lamp":
			icon.texture = preload("res://art/sprites/desk_lamp.png")
			var g := Sprite2D.new()
			g.texture = preload("res://art/fx/glow.png")
			g.scale = Vector2(0.25, 0.25)
			g.modulate = Color(1, 0.85, 0.55, 0.6)
			g.position = Vector2(3, -2)
			root.add_child(g)
		"cup":
			icon.texture = preload("res://art/sprites/cup.png")
		_:
			icon.texture = preload("res://art/sprites/page.png")
	icon.modulate = Color(0.8, 0.74, 0.86)
	root.add_child(icon)
	AudioManager.piano_note(AudioManager.random_pentatonic(3, 6), -12.0)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(root, "modulate:a", 1.0, 0.6)
	tw.parallel().tween_property(root, "position:y", root.position.y - 8.0, 2.4)
	tw.tween_property(root, "modulate:a", 0.0, 1.0)
	tw.tween_callback(root.queue_free)


func _spawn_tape() -> void:
	if "selotip_kuning" in GameState.items_found:
		return
	var c := Collectible.new()
	c.kind = "item"
	c.id = "selotip_kuning"
	c.position = BOX + Vector2(14, -22)
	$World.add_child(c)


func do_pack_boxes(_beat: Dictionary) -> void:
	_hint.activate()
	while _packed < ITEMS.size():
		if not await wait_frame():
			return
	_hint.deactivate()
	await wait(2.6)
	_spawn_tape()
	# kamarnya jadi kosong sekali
	adwa.play("idle")
	await wait(1.2)


func do_part_ways(_beat: Dictionary) -> void:
	await wait(0.8)
	await roommate.nod()
	await wait(0.4)
	await adwa.nod()
	await wait(0.6)
	roommate.walk_to(720.0, 26.0)
	await wait(3.0)
	adwa.play_once("down")
	await wait(1.8)


func debug_complete() -> void:
	for a in _areas:
		_pack(a)
