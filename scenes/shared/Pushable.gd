class_name Pushable
extends AnimatableBody2D
## Benda yang bisa didorong Kuning (koper, cangkir, kardus). Kuning menekan ke arahnya → benda bergeser.
## "stuck_time": berapa lama harus ditekan dulu sebelum mulai bergerak (roda tersangkut).

signal push_started
signal reached_goal

@export var push_speed: float = 26.0
@export var stuck_time: float = 0.0
@export var goal_distance: float = 60.0
@export var direction: int = 1                  ## hanya bisa didorong ke arah ini
@export var wobble_node: NodePath               ## sprite yang bergoyang saat ditekan
@export var active: bool = true

var pushed := 0.0
var done := false
var _press := 0.0
var _started := false
var _start_x := 0.0
var _wobble: Node2D
var _t := 0.0
var _speed := 0.0
var _dust_t := 0.0


func _ready() -> void:
	sync_to_physics = false
	_start_x = position.x
	_wobble = get_node_or_null(wobble_node) if wobble_node else null
	add_to_group("objective")


func _physics_process(delta: float) -> void:
	_t += delta
	var pushing := active and not done and _kuning_pushing()
	if pushing:
		_press += delta
		if _press >= stuck_time:
			if not _started:
				_started = true
				push_started.emit()
			# mulai pelan lalu mantap (terasa ada beratnya), debu tipis di belakang
			_speed = lerpf(_speed, push_speed, 1.0 - exp(-delta * 6.0))
			position.x += _speed * direction * delta
			_dust_t -= delta
			if _dust_t <= 0.0:
				_dust_t = 0.28
				Fx.dust(get_parent(), global_position + Vector2(-direction * 10.0, -1.0), float(direction))
			pushed = absf(position.x - _start_x)
			if pushed >= goal_distance:
				done = true
				reached_goal.emit()
	else:
		_press = maxf(_press - delta * 2.0, 0.0)
		_speed = lerpf(_speed, 0.0, 1.0 - exp(-delta * 10.0))
	if _wobble:
		var w := 0.0
		if pushing and not _started:
			w = sin(_t * 40.0) * 0.06    # tersangkut: bergetar kecil
		elif pushing:
			w = sin(_t * 14.0) * 0.03
		_wobble.rotation = lerpf(_wobble.rotation, w, 0.4)


func _kuning_pushing() -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	for k in tree.get_nodes_in_group("player"):
		var body := k as CharacterBody2D
		if body == null or GameState.input_locked:
			continue
		var dir := signf(Input.get_axis("move_left", "move_right") + float(body.get("_touch_dir")))
		if dir != direction:
			continue
		for i in body.get_slide_collision_count():
			var c := body.get_slide_collision(i)
			if c.get_collider() == self and absf(c.get_normal().x) > 0.6:
				return true
	return false


## Untuk uji otomatis / debug: selesaikan langsung.
func debug_complete() -> void:
	if done:
		return
	position.x = _start_x + goal_distance * direction
	pushed = goal_distance
	done = true
	if not _started:
		push_started.emit()
	reached_goal.emit()
