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
	particles.scale_amount_min = 0.8
	particles.scale_amount_max = 1.3
	add_child(particles)
	target_path = NodePath("Leaves")
	cold_color = Color("#7C6E98")
	warm_color = Color("#F2C14E")
	burst = false
	super._ready()
