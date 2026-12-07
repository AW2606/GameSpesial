extends YellowableNode
## Bunga kecil di pinggir jalan setapak. Bergoyang ditiup angin; kalau disentuh Kuning, bergoyang lebih kuat.

@onready var petals: Sprite2D = $Petals
@onready var stem: Sprite2D = $Stem

var _t := 0.0
var _poke := 0.0


func _ready() -> void:
	target_path = NodePath("Petals")
	super._ready()
	_t = randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	_poke = move_toward(_poke, 0.0, delta * 1.6)
	var sway := 0.0 if GameState.reduce_motion() else sin(_t * 1.3 + position.x * 0.05) * 0.06
	var wiggle := sin(_t * 22.0) * 0.35 * _poke
	stem.rotation = sway + wiggle * 0.6
	petals.rotation = sway * 1.4 + wiggle
	petals.position = Vector2(sin(stem.rotation) * 8.0, -9.0)


func interact(kuning: Node) -> void:
	_poke = 1.0
	if kuning.has_method("emote"):
		kuning.emote("♪")
	AudioManager.piano_note(AudioManager.random_pentatonic(3, 8), -10.0)
