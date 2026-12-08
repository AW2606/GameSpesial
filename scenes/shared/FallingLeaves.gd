class_name FallingLeaves
extends YellowableNode
## Daun gugur pelan (GDD 7.6). Warnanya ikut menguning saat warmth ≥ 0.55 (GDD 7.4, Kenangan 3).

@export var area: Vector2 = Vector2(640, 10)      ## lebar area munculnya daun (di atas)
@export var count: int = 14
@export var fall_speed: float = 14.0

var particles: CPUParticles2D


func _init() -> void:
	threshold = 0.55


func _ready() -> void:
	particles = CPUParticles2D.new()
	particles.name = "Leaves"
	particles.texture = preload("res://art/fx/leaf.png")
	particles.amount = count if not GameState.reduce_motion() else maxi(count / 3, 2)
	particles.lifetime = 14.0
	particles.preprocess = 14.0
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = area / 2.0
	particles.direction = Vector2(0.4, 1)
	particles.spread = 25.0
	particles.gravity = Vector2(3, 0)
	particles.initial_velocity_min = fall_speed * 0.7
	particles.initial_velocity_max = fall_speed * 1.2
	particles.angular_velocity_min = -60.0
	particles.angular_velocity_max = 60.0
	particles.angle_min = 0.0
	particles.angle_max = 360.0
	particles.scale_amount_min = 0.65
	particles.scale_amount_max = 1.05
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.18, 0.82, 1.0])
	ramp.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 0.68),
		Color(1.0, 1.0, 1.0, 0.62), Color(1.0, 1.0, 1.0, 0.0)
	])
	particles.color_ramp = ramp
	add_child(particles)
	target_path = NodePath("Leaves")
	cold_color = Color("#C4B6D8")
	warm_color = Color("#F5CF6E")
	burst = false
	super._ready()
