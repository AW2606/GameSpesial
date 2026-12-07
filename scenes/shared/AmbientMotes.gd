class_name AmbientMotes
extends CPUParticles2D
## Butir cahaya/debu halus yang melayang pelan di udara (seperti debu di sinar matahari atau serbuk di senja).
## Dipasang otomatis oleh MemoryScene sebagai anak kamera; partikel tinggal di dunia (local_coords = false),
## jadi saat kamera bergerak butirnya terasa punya kedalaman.

const PALETTE_COLORS := {
	0: Color(1.0, 0.82, 0.62, 0.55),   # senja: serbuk keemasan
	1: Color(1.0, 0.96, 0.86, 0.45),   # pagi: debu cahaya
	2: Color(0.82, 0.88, 1.0, 0.35),   # hujan: titik air halus
	3: Color(1.0, 0.92, 0.6, 0.6),     # malam: kunang-kunang kecil
}


func setup(palette: int) -> void:
	texture = preload("res://art/fx/glow.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m
	local_coords = false
	amount = 26 if palette != 3 else 18
	lifetime = 9.0
	preprocess = 9.0
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = Vector2(360, 200)
	direction = Vector2(0.4, -1.0)
	spread = 60.0
	gravity = Vector2(0, -1.5)
	initial_velocity_min = 2.0
	initial_velocity_max = 7.0
	angular_velocity_min = 0.0
	angular_velocity_max = 0.0
	scale_amount_min = 0.025
	scale_amount_max = 0.07 if palette != 3 else 0.09
	var c: Color = PALETTE_COLORS.get(palette, PALETTE_COLORS[1])
	var g := Gradient.new()
	g.set_color(0, Color(c, 0.0))
	g.set_color(1, Color(c, 0.0))
	g.add_point(0.25, c)
	g.add_point(0.75, Color(c, c.a * 0.8))
	color_ramp = g
	# goyang lembut ke samping
	orbit_velocity_min = -0.004
	orbit_velocity_max = 0.004
	hue_variation_min = -0.03
	hue_variation_max = 0.03
	z_index = 30
	emitting = true
