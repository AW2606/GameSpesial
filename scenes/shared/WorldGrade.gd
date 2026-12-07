extends CanvasLayer
## Lapisan color grading layar penuh (GDD 7.4). Letakkan di atas dunia, di bawah UI.

@onready var rect: ColorRect = $Grade


func _ready() -> void:
	layer = 50
	add_to_group("screen_fit_skip")
	GameState.warmth_changed.connect(_on_warmth)
	_on_warmth(GameState.warmth)


func _on_warmth(w: float) -> void:
	(rect.material as ShaderMaterial).set_shader_parameter("warmth", w)
