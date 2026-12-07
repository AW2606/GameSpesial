class_name HintGlow
extends Node2D
## Petunjuk lembut (GDD 17): kalau tidak ada kemajuan selama `delay` detik, objek yang relevan berkilau.

@export var delay: float = 10.0
@export var radius: float = 0.5

var _active := false
var _idle := 0.0
var _glow: Sprite2D
var _t := 0.0


func _ready() -> void:
	_glow = Sprite2D.new()
	_glow.texture = preload("res://art/fx/glow.png")
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	_glow.scale = Vector2.ONE * radius
	_glow.modulate = Color(1, 0.86, 0.45, 0.0)
	add_child(_glow)


func activate() -> void:
	_active = true
	_idle = 0.0


func deactivate() -> void:
	_active = false


## Panggil saat pemain membuat kemajuan: hitungan diulang dan kilau memudar.
func progress() -> void:
	_idle = 0.0


func _process(delta: float) -> void:
	_t += delta
	var target := 0.0
	if _active:
		_idle += delta
		if _idle >= delay:
			target = 0.32 + 0.16 * sin(_t * 2.4)
	_glow.modulate.a = move_toward(_glow.modulate.a, target, delta * 0.6)
