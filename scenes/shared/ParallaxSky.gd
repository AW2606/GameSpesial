extends CanvasLayer
## Langit gradasi (shader) + bintang, di belakang semua lapisan (GDD 7.5 lapisan 1, faktor 0.0).

## 0 senja · 1 pagi · 2 sore hujan · 3 malam
@export_enum("senja", "pagi", "hujan", "malam") var palette: int = 0:
	set(v):
		palette = v
		if _mat:
			_mat.set_shader_parameter("palette", v)
@export var horizon: float = 0.8

@onready var rect: ColorRect = $Sky
var _mat: ShaderMaterial


func _ready() -> void:
	layer = -100
	_mat = rect.material
	_mat.set_shader_parameter("palette", palette)
	_mat.set_shader_parameter("horizon", horizon)
	GameState.warmth_changed.connect(_on_warmth)
	GameState.settings_changed.connect(func(s): _mat.set_shader_parameter("reduce_motion", 1.0 if s.get("reduce_motion", false) else 0.0))
	_on_warmth(GameState.warmth)
	_mat.set_shader_parameter("reduce_motion", 1.0 if GameState.reduce_motion() else 0.0)


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam:
		_mat.set_shader_parameter("scroll_x", cam.get_screen_center_position().x * 0.00002)


func _on_warmth(w: float) -> void:
	_mat.set_shader_parameter("warmth", w)
