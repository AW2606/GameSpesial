class_name CatchSwarm
extends Node2D
## Kumpulan benda kecil yang melayang pelan di sebuah area; Kuning menyentuhnya satu per satu.
## Yang tertangkap terbang ke "target" (mis. buku catatan Adwa, atau berkumpul di sekitar Adwa sebagai cahaya).
## Dipakai: K2 kelas (simbol kode dari papan), K4 jalan pulang (kunang-kunang).

signal caught(index: int)
signal all_caught

@export var area: Rect2 = Rect2(100, 200, 400, 80)
@export var count: int = 6
@export_enum("glyph", "firefly") var kind: String = "glyph"
@export var glyphs: PackedStringArray = ["{ }", ";", "( )", "=", "+", "//"]
@export var color: Color = Color(1.0, 0.85, 0.35)
## Benda yang tertangkap mengitari target (true) atau menghilang ke target (false).
@export var orbit: bool = false
@export var notes: Array = [523.25, 587.33, 659.25, 783.99, 880.0, 1046.5, 1174.66, 1318.51]

var target: Node2D
var done := 0
var _items: Array[Node2D] = []
var _orbiters: Array[Node2D] = []
var _t := 0.0
var _running := false


func start(t: Node2D = null) -> void:
	target = t
	_running = true
	var rng := RandomNumberGenerator.new()
	rng.seed = int(area.position.x * 7 + count)
	for i in count:
		var n := Node2D.new()
		var home := Vector2(area.position.x + (i + 0.5) / count * area.size.x + rng.randf_range(-12, 12),
				area.position.y + rng.randf_range(0, area.size.y))
		n.position = home
		n.set_meta("home", home)
		n.set_meta("phase", rng.randf() * TAU)
		var glow := Sprite2D.new()
		glow.texture = preload("res://art/fx/glow.png")
		glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = mat
		glow.scale = Vector2.ONE * (0.35 if kind == "glyph" else 0.72)
		glow.modulate = Color(color, 0.55 if kind == "glyph" else 0.85)
		n.add_child(glow)
		n.set_meta("glow", glow)
		if kind == "glyph":
			var l := Label.new()
			l.text = glyphs[i % glyphs.size()]
			l.add_theme_font_override("font", UiFonts.UI)
			l.add_theme_font_size_override("font_size", 14)
			l.add_theme_color_override("font_color", Color("#3C3456"))
			l.add_theme_color_override("font_outline_color", Color("#FFF4D6"))
			l.add_theme_constant_override("outline_size", 5)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.size = Vector2(40, 20)
			l.position = Vector2(-20, -11)
			n.add_child(l)
		else:
			var ring := Line2D.new()
			var rpts := PackedVector2Array()
			for k in 17:
				var a := TAU * k / 16.0
				rpts.append(Vector2(cos(a) * 6.5, sin(a) * 6.5))
			ring.points = rpts
			ring.width = 1.1
			ring.default_color = Color(1.0, 0.92, 0.55, 0.75)
			ring.antialiased = true
			n.add_child(ring)
			var dot := Sprite2D.new()
			dot.texture = preload("res://art/fx/dot.png")
			dot.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			dot.scale = Vector2(0.85, 0.85)
			dot.modulate = Color(1.0, 0.98, 0.82)
			n.add_child(dot)
		var a := Area2D.new()
		a.collision_layer = 0
		a.collision_mask = 2
		var cs := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 11.0 if kind == "glyph" else 18.0
		cs.shape = c
		a.add_child(cs)
		n.add_child(a)
		var idx := i
		a.body_entered.connect(func(b: Node): _on_touch(b, idx))
		n.modulate.a = 0.0
		add_child(n)
		_items.append(n)
		var tw := n.create_tween()
		tw.tween_interval(i * 0.25)
		tw.tween_property(n, "modulate:a", 1.0, 0.6)


func _process(delta: float) -> void:
	_t += delta
	for n in _items:
		if not is_instance_valid(n) or n.get_meta("taken", false):
			continue
		var p: float = n.get_meta("phase")
		var home: Vector2 = n.get_meta("home")
		n.position = home + Vector2(sin(_t * 0.7 + p) * 14.0, sin(_t * 1.3 + p * 2.0) * 7.0)
		if kind == "firefly":
			var g := n.get_meta("glow", null) as Sprite2D
			if is_instance_valid(g):
				var s := 0.66 + 0.16 * sin(_t * 3.4 + p)
				g.scale = Vector2(s, s)
	for i in _orbiters.size():
		var o := _orbiters[i]
		if not is_instance_valid(o) or target == null:
			continue
		var a := _t * 1.2 + i * TAU / maxf(_orbiters.size(), 1)
		var goal := target.global_position + Vector2(cos(a) * 22.0, -34.0 + sin(a * 1.3) * 12.0)
		o.global_position = o.global_position.lerp(goal, 0.06)


func _on_touch(b: Node, i: int) -> void:
	if not b.is_in_group("player"):
		return
	_take(i)


func _take(i: int) -> void:
	var n := _items[i]
	if n.get_meta("taken", false):
		return
	n.set_meta("taken", true)
	AudioManager.piano_note(float(notes[mini(done, notes.size() - 1)]), -8.0)
	done += 1
	caught.emit(i)
	if orbit:
		_orbiters.append(n)
	elif target:
		var tw := n.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_property(n, "global_position", target.global_position + Vector2(0, -30), 0.7)
		tw.tween_property(n, "scale", Vector2(0.3, 0.3), 0.7)
		tw.chain().tween_property(n, "modulate:a", 0.0, 0.2)
		tw.chain().tween_callback(n.queue_free)
	else:
		var tw2 := n.create_tween()
		tw2.tween_property(n, "modulate:a", 0.0, 0.4)
	if done >= count:
		all_caught.emit()


func wait_all() -> void:
	if done >= count:
		return
	await all_caught


func debug_finish() -> void:
	for i in _items.size():
		_take(i)
