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


# ---------------------------------------------------------------- efek atmosferik 2D (GDD 189)

static func ambient_motes(parent: Node, rect: Rect2, kind: String = "dew", amount: int = 24) -> CPUParticles2D:
	if parent == null:
		return null
	var p := CPUParticles2D.new()
	p.texture = GLOW if kind in ["dew", "fireflies"] else DOT
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	p.material = _add_mat()
	p.position = rect.get_center()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = rect.size * 0.5
	p.amount = maxi(4, amount / 2) if GameState.reduce_motion() else amount
	p.preprocess = 2.0
	p.z_index = 12
	var g := Gradient.new()
	match kind:
		"leaves":
			p.lifetime = 6.5
			p.direction = Vector2(0.45, 0.85)
			p.spread = 28.0
			p.initial_velocity_min = 8.0
			p.initial_velocity_max = 18.0
			p.gravity = Vector2(2.0, 2.5)
			p.angular_velocity_min = -40.0
			p.angular_velocity_max = 40.0
			p.scale_amount_min = 0.28
			p.scale_amount_max = 0.55
			g.offsets = PackedFloat32Array([0.0, 0.25, 0.8, 1.0])
			g.colors = PackedColorArray([
				Color(0.95, 0.85, 0.52, 0.0), Color(0.95, 0.85, 0.52, 0.55),
				Color(0.76, 0.84, 0.62, 0.48), Color(0.76, 0.84, 0.62, 0.0)
			])
		"dust":
			p.lifetime = 5.0
			p.direction = Vector2(0.15, -1.0)
			p.spread = 50.0
			p.initial_velocity_min = 2.0
			p.initial_velocity_max = 6.0
			p.gravity = Vector2(0.0, -0.5)
			p.scale_amount_min = 0.12
			p.scale_amount_max = 0.26
			g.offsets = PackedFloat32Array([0.0, 0.3, 0.75, 1.0])
			g.colors = PackedColorArray([
				Color(1.0, 0.92, 0.68, 0.0), Color(1.0, 0.92, 0.68, 0.42),
				Color(1.0, 0.92, 0.68, 0.35), Color(1.0, 0.92, 0.68, 0.0)
			])
		"fireflies":
			p.lifetime = 4.2
			p.direction = Vector2(0.0, -1.0)
			p.spread = 180.0
			p.initial_velocity_min = 3.0
			p.initial_velocity_max = 9.0
			p.gravity = Vector2(0.0, -1.2)
			p.scale_amount_min = 0.08
			p.scale_amount_max = 0.16
			g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
			g.colors = PackedColorArray([
				Color(1.0, 0.9, 0.45, 0.0), Color(1.0, 0.9, 0.45, 0.65),
				Color(1.0, 0.85, 0.38, 0.45), Color(1.0, 0.85, 0.38, 0.0)
			])
		_: # "dew"
			p.lifetime = 5.5
			p.direction = Vector2(0.35, 0.15)
			p.spread = 45.0
			p.initial_velocity_min = 4.0
			p.initial_velocity_max = 10.0
			p.gravity = Vector2(0.0, 1.2)
			p.scale_amount_min = 0.06
			p.scale_amount_max = 0.14
			g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
			g.colors = PackedColorArray([
				Color(1.0, 0.95, 0.72, 0.0), Color(1.0, 0.95, 0.72, 0.48),
				Color(1.0, 0.92, 0.68, 0.38), Color(1.0, 0.92, 0.68, 0.0)
			])
	p.color_ramp = g
	p.emitting = true
	parent.add_child(p)
	return p


static func sunbeam(parent: Node, top_center: Vector2, top_w: float, bottom_w: float, height: float, tilt_x: float,
		color: Color = Color(1.0, 0.94, 0.76), alpha: float = 0.14) -> Polygon2D:
	if parent == null:
		return null
	var poly := Polygon2D.new()
	poly.material = _add_mat()
	poly.z_index = 9
	poly.polygon = PackedVector2Array([
		top_center + Vector2(-top_w * 0.5, 0.0),
		top_center + Vector2(top_w * 0.5, 0.0),
		top_center + Vector2(tilt_x + bottom_w * 0.5, height),
		top_center + Vector2(tilt_x - bottom_w * 0.5, height),
	])
	poly.vertex_colors = PackedColorArray([
		Color(color, alpha),
		Color(color, alpha),
		Color(color, 0.0),
		Color(color, 0.0),
	])
	parent.add_child(poly)
	return poly


static func steam_wisps(parent: Node, pos: Vector2) -> CPUParticles2D:
	if parent == null:
		return null
	var p := CPUParticles2D.new()
	p.texture = GLOW
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	p.position = pos
	p.amount = 6
	p.lifetime = 2.0
	p.preprocess = 0.8
	p.direction = Vector2(0.1, -1.0)
	p.spread = 22.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 12.0
	p.gravity = Vector2(2.0, -3.0)
	p.scale_amount_min = 0.06
	p.scale_amount_max = 0.12
	p.z_index = 14
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.96, 0.9, 0.0), Color(1.0, 0.96, 0.9, 0.32), Color(1.0, 0.96, 0.9, 0.0)])
	p.color_ramp = g
	p.emitting = true
	parent.add_child(p)
	return p


static func hasya_petals(parent: Node, rect: Rect2, amount: int = 18) -> CPUParticles2D:
	if parent == null:
		return null
	var p := CPUParticles2D.new()
	p.texture = preload("res://art/fx/leaf.png")
	p.position = rect.get_center()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = rect.size * 0.5
	p.amount = maxi(4, amount / 2) if GameState.reduce_motion() else amount
	p.lifetime = 4.6
	p.preprocess = 0.6
	p.direction = Vector2(-0.55, 0.45)
	p.spread = 35.0
	p.initial_velocity_min = 12.0
	p.initial_velocity_max = 24.0
	p.gravity = Vector2(-4.0, 6.0)
	p.angular_velocity_min = -55.0
	p.angular_velocity_max = 55.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.25
	p.z_index = 14
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.75, 1.0])
	g.colors = PackedColorArray([
		Color(1.0, 0.86, 0.62, 0.0), Color(1.0, 0.86, 0.62, 0.65),
		Color(0.98, 0.74, 0.78, 0.55), Color(0.98, 0.74, 0.78, 0.0)
	])
	p.color_ramp = g
	p.emitting = true
	parent.add_child(p)
	return p


static func heartbeat_vignette(scene: Node, _duration: float = 2.6) -> void:
	if scene == null or not scene.is_inside_tree() or GameState.reduce_motion():
		return
	var cl := CanvasLayer.new()
	cl.layer = 58
	cl.add_to_group("screen_fit_skip")
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(0.98, 0.76, 0.68, 0.0)
	cl.add_child(rect)
	scene.add_child(cl)
	var tw := cl.create_tween()
	tw.tween_property(rect, "color:a", 0.11, 0.16).set_trans(Tween.TRANS_SINE)
	tw.tween_property(rect, "color:a", 0.03, 0.18).set_trans(Tween.TRANS_SINE)
	tw.tween_property(rect, "color:a", 0.14, 0.15).set_trans(Tween.TRANS_SINE)
	tw.tween_property(rect, "color:a", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(cl.queue_free)


static func micro_shake(cam: Camera2D, strength: float = 2.0, duration: float = 0.2) -> void:
	if cam == null or not cam.is_inside_tree() or GameState.reduce_motion():
		return
	var step := duration / 4.0
	var tw := cam.create_tween()
	tw.tween_property(cam, "offset", Vector2(-strength, strength * 0.6), step)
	tw.tween_property(cam, "offset", Vector2(strength * 0.8, -strength * 0.5), step)
	tw.tween_property(cam, "offset", Vector2(-strength * 0.4, strength * 0.3), step)
	tw.tween_property(cam, "offset", Vector2.ZERO, step)


static func create_romance_overlay(scene: Node) -> Dictionary:
	if scene == null or not scene.is_inside_tree():
		return {}
	var cl := CanvasLayer.new()
	cl.layer = 57
	cl.add_to_group("screen_fit_skip")
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(0.98, 0.78, 0.68, 0.0)
	cl.add_child(rect)
	var top := ColorRect.new()
	top.color = Color(0.05, 0.05, 0.11, 0.85)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 0.0
	top.offset_bottom = 0.0
	cl.add_child(top)
	var bot := ColorRect.new()
	bot.color = Color(0.05, 0.05, 0.11, 0.85)
	bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_top = 0.0
	bot.offset_bottom = 0.0
	cl.add_child(bot)
	scene.add_child(cl)
	return {"layer": cl, "vignette": rect, "top_bar": top, "bot_bar": bot}


static func set_romance_intensity(ov: Dictionary, t: float) -> void:
	if ov.is_empty():
		return
	var rect := ov.get("vignette") as ColorRect
	var top := ov.get("top_bar") as ColorRect
	var bot := ov.get("bot_bar") as ColorRect
	var v := clampf(t, 0.0, 1.0)
	if is_instance_valid(rect):
		rect.color.a = v * 0.14
	if not GameState.reduce_motion():
		var h := v * 14.0
		if is_instance_valid(top):
			top.offset_bottom = lerpf(top.offset_bottom, h, 0.12)
		if is_instance_valid(bot):
			bot.offset_top = -lerpf(-bot.offset_top, h, 0.12)
