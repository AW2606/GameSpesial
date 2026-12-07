class_name Fx
extends RefCounted
## Efek kecil sekali-pakai (partikel lembut). Semua fungsi statis; partikel menghapus dirinya sendiri.
##   Fx.burst(parent, pos, warna, jumlah)  – percik cahaya kecil (anak tangga, benda terpasang)
##   Fx.celebrate(parent, pos)              – ledakan bintang lembut saat tugas selesai
##   Fx.dust(parent, pos, arah)             – debu tipis saat mendorong / mendarat
##   Fx.splash(parent, pos)                 – cipratan + riak air (genangan)
##   Fx.ripple(parent, pos)                 – riak saja

const DOT := preload("res://art/fx/dot.png")
const GLOW := preload("res://art/fx/glow.png")


static func _add_mat() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


static func _particles(parent: Node, pos: Vector2, amount: int, life: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = DOT
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	p.one_shot = true
	p.emitting = false
	p.amount = maxi(amount, 1)
	p.lifetime = life
	p.explosiveness = 0.9
	p.position = pos
	p.z_index = 20
	parent.add_child(p)
	# hapus sendiri setelah selesai
	p.finished.connect(p.queue_free)
	return p


static func _fade_ramp(c: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(c, 1.0))
	g.set_color(1, Color(c, 0.0))
	return g


static func burst(parent: Node, pos: Vector2, color: Color = Color(1, 0.88, 0.5), amount: int = 8) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := _particles(parent, pos, amount, 0.7)
	p.material = _add_mat()
	p.direction = Vector2.UP
	p.spread = 70.0
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 55.0
	p.gravity = Vector2(0, 60)
	p.damping_min = 20.0
	p.damping_max = 40.0
	p.scale_amount_min = 0.12
	p.scale_amount_max = 0.28
	p.color_ramp = _fade_ramp(color)
	p.emitting = true
	_flash(parent, pos, color, 0.35, 0.35)


static func celebrate(parent: Node, pos: Vector2) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var cols := [Color(1, 0.86, 0.4), Color(1, 0.7, 0.75), Color(0.75, 0.85, 1)]
	for c in cols:
		var p := _particles(parent, pos, 10, 1.1)
		p.material = _add_mat()
		p.direction = Vector2.UP
		p.spread = 180.0
		p.initial_velocity_min = 40.0
		p.initial_velocity_max = 95.0
		p.gravity = Vector2(0, 40)
		p.damping_min = 50.0
		p.damping_max = 80.0
		p.angular_velocity_min = -180.0
		p.angular_velocity_max = 180.0
		p.scale_amount_min = 0.12
		p.scale_amount_max = 0.32
		p.color_ramp = _fade_ramp(c)
		p.emitting = true
	_flash(parent, pos, Color(1, 0.9, 0.6), 0.9, 0.6)
	AudioManager.piano_note(1046.5, -14.0)


static func dust(parent: Node, pos: Vector2, dir: float = 0.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := _particles(parent, pos, 5, 0.6)
	p.direction = Vector2(-signf(dir) if dir != 0.0 else 0.0, -0.6)
	p.spread = 45.0 if dir != 0.0 else 80.0
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 26.0
	p.gravity = Vector2(0, -8)
	p.damping_min = 15.0
	p.damping_max = 25.0
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.5
	p.color_ramp = _fade_ramp(Color(0.92, 0.86, 0.78, 0.5))
	p.emitting = true


static func splash(parent: Node, pos: Vector2) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := _particles(parent, pos, 14, 0.75)
	p.direction = Vector2.UP
	p.spread = 55.0
	p.initial_velocity_min = 45.0
	p.initial_velocity_max = 95.0
	p.gravity = Vector2(0, 260)
	p.scale_amount_min = 0.1
	p.scale_amount_max = 0.22
	p.color_ramp = _fade_ramp(Color(0.8, 0.9, 1.0, 0.9))
	p.emitting = true
	ripple(parent, pos)
	ripple(parent, pos + Vector2(14, 1), 0.25)


static func ripple(parent: Node, pos: Vector2, delay: float = 0.0) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var r := Line2D.new()
	var pts := PackedVector2Array()
	for i in 25:
		var a := TAU * i / 24.0
		pts.append(Vector2(cos(a) * 10.0, sin(a) * 2.6))
	r.points = pts
	r.width = 1.0
	r.default_color = Color(0.9, 0.95, 1.0, 0.0)
	r.position = pos
	r.antialiased = true
	r.z_index = 5
	parent.add_child(r)
	var tw := r.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(r, "default_color:a", 0.8, 0.05)
	tw.set_parallel(true)
	tw.tween_property(r, "scale", Vector2(3.2, 3.2), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "default_color:a", 0.0, 0.9)
	tw.chain().tween_callback(r.queue_free)


static func _flash(parent: Node, pos: Vector2, color: Color, size: float, time: float) -> void:
	var s := Sprite2D.new()
	s.texture = GLOW
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.material = _add_mat()
	s.position = pos
	s.modulate = Color(color, 0.0)
	s.scale = Vector2.ONE * size * 0.5
	s.z_index = 19
	parent.add_child(s)
	var tw := s.create_tween().set_parallel(true)
	tw.tween_property(s, "modulate:a", 0.8, time * 0.25)
	tw.tween_property(s, "scale", Vector2.ONE * size, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(s, "modulate:a", 0.0, time * 0.75)
	tw.chain().tween_callback(s.queue_free)
