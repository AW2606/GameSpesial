class_name CameraRig
extends Camera2D
## Kamera lembut (GDD 6.3): mengikuti dengan smoothing, melihat sedikit ke arah gerak,
## batas per ruangan, dan fokus naratif (tween posisi + zoom 1.0 → 1.15, sine in-out).
## Tidak ada guncangan layar.

@export var target_path: NodePath
@export var feel: FeelConfig = preload("res://config/feel.tres")
@export var vertical_offset := -24.0   ## Kuning sedikit di bawah tengah layar, langit lebih lapang
## Layar lebih lebar dari ruangan (HP 20:9): perbesar sedikit supaya ruangan memenuhi lebar layar,
## bukan menyisakan sisi kosong. Matikan untuk scene yang harus terlihat utuh (mis. buku prolog).
@export var fill_narrow_room := true

var base_zoom := 1.0

var target: Node2D
var _lookahead := 0.0
var _focusing := false
var _focus_tween: Tween


func _ready() -> void:
	if target_path:
		target = get_node_or_null(target_path)
	position_smoothing_enabled = true
	position_smoothing_speed = feel.camera_smoothing
	if target:
		global_position = _desired()
		reset_smoothing()


func _process(delta: float) -> void:
	if target == null or _focusing:
		return
	var vx := 0.0
	if "velocity" in target:
		vx = target.velocity.x
	var want := 0.0
	if absf(vx) > 8.0:
		want = signf(vx) * feel.camera_lookahead
	elif "facing" in target:
		want = _lookahead   # tetap; tidak memantul kembali saat berhenti sebentar
	_lookahead = move_toward(_lookahead, want, feel.camera_lookahead * feel.camera_lookahead_speed * delta)
	global_position = _desired()


func _desired() -> Vector2:
	return target.global_position + Vector2(_lookahead, vertical_offset)


func set_room_limits(rect: Rect2) -> void:
	# layar lebih lebar dari ruangan (HP 20:9): ruangan diletakkan di tengah, sisi kiri-kanan sama lebar
	var vw := get_viewport_rect().size.x if is_inside_tree() else 640.0
	base_zoom = 1.0
	if rect.size.x < vw - 0.5:
		if fill_narrow_room:
			base_zoom = vw / rect.size.x
		else:
			rect = rect.grow_individual((vw - rect.size.x) / 2.0, 0.0, (vw - rect.size.x) / 2.0, 0.0)
	if not _focusing:
		zoom = Vector2.ONE * base_zoom
	limit_left = int(rect.position.x)
	limit_top = int(rect.position.y)
	limit_right = int(rect.end.x)
	limit_bottom = int(rect.end.y)


## Fokus pelan ke satu titik untuk momen naratif.
func focus_on(point: Vector2, zoom_to: float = -1.0, duration: float = -1.0) -> void:
	if zoom_to < 0.0:
		zoom_to = feel.focus_zoom
	if duration < 0.0:
		duration = feel.focus_time
	zoom_to = maxf(zoom_to, base_zoom)   # jangan sampai sisi kosong di luar ruangan terlihat
	_focusing = true
	position_smoothing_enabled = false
	if _focus_tween:
		_focus_tween.kill()
	_focus_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_focus_tween.tween_property(self, "global_position", point, duration)
	_focus_tween.tween_property(self, "zoom", Vector2.ONE * zoom_to, duration)
	await _focus_tween.finished


## Kembali mengikuti Kuning.
func release_focus(duration: float = -1.0) -> void:
	if duration < 0.0:
		duration = feel.focus_time
	if _focus_tween:
		_focus_tween.kill()
	_focus_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if target:
		_focus_tween.tween_property(self, "global_position", _desired(), duration)
	_focus_tween.tween_property(self, "zoom", Vector2.ONE * base_zoom, duration)
	await _focus_tween.finished
	_focusing = false
	position_smoothing_enabled = true
	reset_smoothing()
