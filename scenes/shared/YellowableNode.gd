class_name YellowableNode
extends Node2D
## Objek yang ikut menguning ketika warmth melewati ambangnya (GDD 7.4).
## Transisi 1,5 detik dengan sedikit partikel. Turun kembali (misal saat debug) tanpa partikel.

@export_range(0.0, 1.0, 0.01) var threshold: float = 0.2
@export var cold_color: Color = Color("#8C8FB8")
@export var warm_color: Color = Color("#FFD23F")
@export var target_path: NodePath          ## node yang diwarnai (kosong = node ini)
@export var light_path: NodePath           ## opsional: PointLight2D/Sprite yang menyala saat kuning
@export var light_energy_cold: float = 0.0
@export var light_energy_warm: float = 0.9
@export var transition_time: float = 1.5
@export var burst: bool = true

static var _last_chime_ms := 0

var amount: float = 0.0   # 0 = dingin, 1 = kuning
var _target: CanvasItem
var _light: Node
var _tween: Tween
var _is_warm := false


func _ready() -> void:
	_target = get_node_or_null(target_path) if target_path else self
	_light = get_node_or_null(light_path) if light_path else null
	_is_warm = GameState.warmth >= threshold
	_set_amount(1.0 if _is_warm else 0.0)
	GameState.warmth_changed.connect(_on_warmth_changed)


func _on_warmth_changed(w: float) -> void:
	var now_warm := w >= threshold
	if now_warm == _is_warm:
		return
	_is_warm = now_warm
	if _tween:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# sedikit jeda acak supaya objek tidak menguning serempak seperti saklar
	_tween.tween_interval(randf_range(0.0, 0.6))
	_tween.tween_method(_set_amount, amount, 1.0 if now_warm else 0.0, transition_time)
	if now_warm:
		_tween.parallel().tween_callback(_on_turn_warm)


func _set_amount(v: float) -> void:
	amount = v
	if _target:
		_target.modulate = cold_color.lerp(warm_color, v)
	if _light:
		var e := lerpf(light_energy_cold, light_energy_warm, v)
		if _light is Light2D:
			_light.energy = e
			_light.visible = e > 0.01
		elif _light is CanvasItem:
			_light.modulate.a = e
	_on_amount_changed(v)


## Untuk subclass.
func _on_amount_changed(_v: float) -> void:
	pass


func _on_turn_warm() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_chime_ms > 220:
		_last_chime_ms = now
		AudioManager.chime()
	if burst and not GameState.reduce_motion():
		_spawn_burst()


func _spawn_burst() -> void:
	var p := CPUParticles2D.new()
	p.texture = preload("res://art/fx/dot.png")
	p.one_shot = true
	p.explosiveness = 0.7
	p.amount = 8
	p.lifetime = 1.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 4.0
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.gravity = Vector2(0, -6)
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 16.0
	p.scale_amount_min = 0.2
	p.scale_amount_max = 0.4
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.945, 0.659, 0.7))
	g.set_color(1, Color(1, 0.824, 0.247, 0.0))
	p.color_ramp = g
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	p.position = (_target as Node2D).position if _target is Node2D and _target != self else Vector2.ZERO
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
