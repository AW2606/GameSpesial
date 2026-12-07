class_name Fireflies
extends YellowableNode
## Kunang-kunang malam (GDD 7.6). Pucat kebiruan, lalu kuning saat warmth ≥ 0.75 (GDD 7.4, Kenangan 4).

@export var area: Rect2 = Rect2(0, 180, 640, 110)
@export var count: int = 12

var _flies: Array[Node2D] = []
var _seeds: Array[Vector3] = []
var _t := 0.0
var _root: Node2D


func _init() -> void:
	threshold = 0.75


func _ready() -> void:
	_root = Node2D.new()
	_root.name = "Flies"
	add_child(_root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7070 + int(area.position.x)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in count:
		var f := Node2D.new()
		f.position = Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		_root.add_child(f)
		var halo := Sprite2D.new()
		halo.texture = preload("res://art/fx/glow.png")
		halo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		halo.material = mat
		halo.scale = Vector2.ONE * rng.randf_range(0.16, 0.24)
		halo.modulate.a = 0.55
		f.add_child(halo)
		var core := Sprite2D.new()
		core.texture = preload("res://art/fx/dot.png")
		core.material = mat
		core.scale = Vector2.ONE * 0.45
		f.add_child(core)
		_flies.append(f)
		_seeds.append(Vector3(rng.randf_range(0, 6.28), rng.randf_range(0.2, 0.5), rng.randf_range(0.8, 2.2)))
	target_path = NodePath("Flies")
	cold_color = Color(0.72, 0.8, 1.0, 0.8)
	warm_color = Color(1.0, 0.84, 0.3, 1.0)
	burst = false
	super._ready()


func _process(delta: float) -> void:
	_t += delta
	var calm := GameState.reduce_motion()
	for i in _flies.size():
		var f := _flies[i]
		var sd := _seeds[i]
		if not calm:
			f.position += Vector2(sin(_t * sd.y + sd.x) * 4.0, cos(_t * sd.y * 1.3 + sd.x) * 2.5) * delta
		f.modulate.a = 0.35 + 0.65 * maxf(0.0, sin(_t * sd.z + sd.x))
