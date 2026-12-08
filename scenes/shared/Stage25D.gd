class_name Stage25D
extends Node
## Panggung 2.5D Pixel Art untuk gaya @apixelart (Waneella / Kirokaze / KRM).
## Merender dunia 3D bertekstur pixel art (nearest-neighbor) di dalam SubViewport
## beresolusi rendah (tinggi 270 px, lebar mengikuti rasio layar) lalu menampilkannya
## di belakang UI/teks 2D dengan shader dithering Bayer & harmonisasi warna.
## Semua koordinat Z=0 sejajar 1:1 dengan dunia gameplay 2D (Kuning, Figure, balon ucapan).

const U := 0.025            ## 40 px dunia 2D = 1.0 meter 3D (360 px = 9.0 m)
const BASE_H := 360.0
const PIXEL_H := 540        ## resolusi render jernih (16:9 = 960x540, 20:9 = 1200x540) + MSAA 4X
const PIXEL_SHADER := preload("res://shaders/pixel_25d.gdshader")
const SHAFT_SHADER := preload("res://shaders/light_shaft_3d.gdshader")
const PUDDLE_SHADER := preload("res://shaders/wet_puddle_3d.gdshader")

@export var pitch_deg: float = -4.5
@export var fov_deg: float = 32.0

var layer: CanvasLayer
var display_rect: TextureRect
var display_mat: ShaderMaterial
var sub_vp: SubViewport
var root3d: Node3D
var env_node: WorldEnvironment
var env: Environment
var sun: DirectionalLight3D
var cam3d: Camera3D

var cam2d: Camera2D
var _tex_cache: Dictionary = {}
var _mat_cache: Dictionary = {}
var _sky_layers: Array[Dictionary] = []     # {node, z, y_px, parallax}
var _kuning_entry: Dictionary = {}
var _figures: Array[Dictionary] = []
var _bound_nodes: Array[Dictionary] = []
var _collectibles: Array[Dictionary] = []
var _rain_drops: Array[Dictionary] = []
var _pulse_lights: Array[Dictionary] = []
var _t := 0.0
var _last_vp_size := Vector2i.ZERO

var _quad_mesh: QuadMesh
var _particle_mesh: QuadMesh


func _ready() -> void:
	_build_rig()


func _build_rig() -> void:
	if layer:
		return
	_quad_mesh = QuadMesh.new()
	_quad_mesh.size = Vector2.ONE
	_particle_mesh = QuadMesh.new()
	_particle_mesh.size = Vector2(0.05, 0.05)

	sub_vp = SubViewport.new()
	sub_vp.name = "Viewport3D"
	sub_vp.own_world_3d = true
	sub_vp.msaa_3d = Viewport.MSAA_4X
	sub_vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sub_vp.size = Vector2i(960, PIXEL_H)
	add_child(sub_vp)

	root3d = Node3D.new()
	root3d.name = "World3D"
	sub_vp.add_child(root3d)

	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.88
	env.tonemap_white = 1.9
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.glow_enabled = true
	env_node = WorldEnvironment.new()
	env_node.environment = env
	root3d.add_child(env_node)

	sun = DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.28
	sun.shadow_blur = 2.6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 36.0
	root3d.add_child(sun)

	cam3d = Camera3D.new()
	cam3d.name = "Camera3D"
	cam3d.fov = fov_deg
	cam3d.keep_aspect = Camera3D.KEEP_HEIGHT
	cam3d.near = 0.2
	cam3d.far = 140.0
	cam3d.current = true
	root3d.add_child(cam3d)

	layer = CanvasLayer.new()
	layer.name = "Stage25DLayer"
	layer.layer = -10
	layer.add_to_group("screen_fit_skip")
	add_child(layer)

	display_rect = TextureRect.new()
	display_rect.name = "Stage25DDisplay"
	display_rect.set_meta("smooth", true)
	display_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	display_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display_rect.stretch_mode = TextureRect.STRETCH_SCALE
	display_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	display_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display_rect.texture = sub_vp.get_texture()
	display_mat = ShaderMaterial.new()
	display_mat.shader = PIXEL_SHADER
	display_rect.material = display_mat
	layer.add_child(display_rect)


func setup(p_cam2d: Camera2D, preset: String, p_pitch_deg: float = -4.5) -> void:
	_build_rig()
	cam2d = p_cam2d
	pitch_deg = p_pitch_deg
	set_atmosphere(preset)
	_resize_viewport()
	_sync_camera()


func set_atmosphere(preset: String) -> void:
	_build_rig()
	match preset:
		"morning_campus":
			env.background_color = Color("#7FB4E2")
			env.ambient_light_color = Color("#EAE6F5")
			env.ambient_light_energy = 0.50
			env.fog_light_color = Color("#EADCCB")
			env.fog_depth_begin = 16.0
			env.fog_depth_end = 62.0
			env.fog_density = 0.14
			env.glow_intensity = 0.16
			env.glow_bloom = 0.03
			env.glow_hdr_threshold = 1.4
			sun.light_color = Color("#FFF0D0")
			sun.light_energy = 0.44
			sun.shadow_opacity = 0.24
			sun.rotation_degrees = Vector3(-30.0, 14.0, 0.0)
			display_mat.set_shader_parameter("shadow_tint", Vector3(0.98, 0.99, 1.03))
			display_mat.set_shader_parameter("highlight_tint", Vector3(1.01, 1.00, 0.96))
			display_mat.set_shader_parameter("warmth_lift", 0.02)
			display_mat.set_shader_parameter("vignette", 0.07)
		"afternoon_dorm":
			env.background_color = Color("#CAB8A9")
			env.ambient_light_color = Color("#E8D6C8")
			env.ambient_light_energy = 0.48
			env.fog_light_color = Color("#DFC9B8")
			env.fog_depth_begin = 10.0
			env.fog_depth_end = 36.0
			env.fog_density = 0.12
			env.glow_intensity = 0.22
			env.glow_bloom = 0.05
			env.glow_hdr_threshold = 1.25
			sun.light_color = Color("#FFE3B8")
			sun.light_energy = 0.36
			sun.shadow_opacity = 0.24
			sun.rotation_degrees = Vector3(-28.0, -18.0, 0.0)
			display_mat.set_shader_parameter("shadow_tint", Vector3(0.98, 0.98, 1.02))
			display_mat.set_shader_parameter("highlight_tint", Vector3(1.01, 1.00, 0.96))
			display_mat.set_shader_parameter("warmth_lift", 0.025)
			display_mat.set_shader_parameter("vignette", 0.08)
		"night_room":
			env.background_color = Color("#24294D")
			env.ambient_light_color = Color("#8888BE")
			env.ambient_light_energy = 0.60
			env.fog_light_color = Color("#313664")
			env.fog_depth_begin = 7.0
			env.fog_depth_end = 24.0
			env.fog_density = 0.16
			env.glow_intensity = 0.40
			env.glow_bloom = 0.10
			env.glow_hdr_threshold = 1.05
			sun.light_color = Color("#B0CAFF")
			sun.light_energy = 0.26
			sun.shadow_opacity = 0.22
			sun.rotation_degrees = Vector3(-24.0, 16.0, 0.0)
			display_mat.set_shader_parameter("shadow_tint", Vector3(0.96, 0.97, 1.04))
			display_mat.set_shader_parameter("highlight_tint", Vector3(1.03, 1.00, 0.95))
			display_mat.set_shader_parameter("warmth_lift", 0.035)
			display_mat.set_shader_parameter("vignette", 0.11)
		"rain_afternoon":
			env.background_color = Color("#344978")
			env.ambient_light_color = Color("#86A0D0")
			env.ambient_light_energy = 0.50
			env.fog_light_color = Color("#5A74A6")
			env.fog_depth_begin = 8.0
			env.fog_depth_end = 30.0
			env.fog_density = 0.30
			env.glow_intensity = 0.36
			env.glow_bloom = 0.09
			env.glow_hdr_threshold = 1.08
			sun.light_color = Color("#B4CFFA")
			sun.light_energy = 0.32
			sun.shadow_opacity = 0.22
			sun.rotation_degrees = Vector3(-40.0, 14.0, 0.0)
			display_mat.set_shader_parameter("shadow_tint", Vector3(0.95, 0.97, 1.05))
			display_mat.set_shader_parameter("highlight_tint", Vector3(1.02, 1.00, 0.95))
			display_mat.set_shader_parameter("warmth_lift", 0.03)
			display_mat.set_shader_parameter("vignette", 0.11)
		"night_balcony":
			env.background_color = Color("#161E42")
			env.ambient_light_color = Color("#7488C8")
			env.ambient_light_energy = 0.64
			env.fog_light_color = Color("#2C3D74")
			env.fog_depth_begin = 10.0
			env.fog_depth_end = 42.0
			env.fog_density = 0.24
			env.glow_intensity = 0.42
			env.glow_bloom = 0.12
			env.glow_hdr_threshold = 1.05
			sun.light_color = Color("#B8DDFF")
			sun.light_energy = 0.38
			sun.shadow_opacity = 0.20
			sun.rotation_degrees = Vector3(-20.0, -14.0, 0.0)
			display_mat.set_shader_parameter("shadow_tint", Vector3(0.96, 0.97, 1.05))
			display_mat.set_shader_parameter("highlight_tint", Vector3(1.03, 1.01, 0.95))
			display_mat.set_shader_parameter("warmth_lift", 0.035)
			display_mat.set_shader_parameter("vignette", 0.11)


# ---------------------------------------------------------------- koordinat & pemuat tekstur

static func to_3d(p2d: Vector2, z: float = 0.0) -> Vector3:
	return Vector3(p2d.x * U, (BASE_H - p2d.y) * U, z)


func load_tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path]
	var tex: Texture2D = null
	var abs_path := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img and not img.is_empty():
			img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
	if tex == null and ResourceLoader.exists(path):
		var res := load(path)
		if res is Texture2D:
			tex = res
	if tex:
		_tex_cache[path] = tex
	else:
		push_warning("Stage25D: gagal memuat tekstur " + path)
	return tex


func make_material(tex_path: String, opts: Dictionary = {}) -> StandardMaterial3D:
	var key := "%s|%s|%s|%s|%s" % [
		tex_path,
		str(opts.get("emissive_path", "")),
		str(opts.get("uv_scale", Vector3.ONE)),
		str(opts.get("triplanar", false)),
		str(opts.get("unshaded", false)),
	]
	if _mat_cache.has(key) and not opts.get("unique", false):
		return _mat_cache[key]
	var mat := StandardMaterial3D.new()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.albedo_texture = load_tex(tex_path)
	mat.albedo_color = opts.get("albedo_color", Color.WHITE)
	mat.roughness = float(opts.get("roughness", 0.85))
	mat.metallic = float(opts.get("metallic", 0.0))
	if opts.get("unshaded", false):
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if opts.get("transparent", false):
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.5
	if opts.get("double_sided", false):
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.uv1_scale = opts.get("uv_scale", Vector3.ONE)
	if opts.get("triplanar", false):
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = bool(opts.get("world_triplanar", false))
	var em_path := str(opts.get("emissive_path", ""))
	if em_path != "":
		var em_tex := load_tex(em_path)
		if em_tex:
			mat.emission_enabled = true
			mat.emission_texture = em_tex
			mat.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			mat.emission_energy_multiplier = float(opts.get("emission_energy", 1.8))
	elif opts.has("emission_color"):
		mat.emission_enabled = true
		mat.emission = opts["emission_color"]
		mat.emission_energy_multiplier = float(opts.get("emission_energy", 1.2))
	if not opts.get("unique", false):
		_mat_cache[key] = mat
	return mat


# ---------------------------------------------------------------- pembangun bentuk 3D

func add_box(center2d: Vector2, size_px: Vector2, depth_m: float, z_center: float, tex_path: String, opts: Dictionary = {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size_px.x * U, size_px.y * U, depth_m)
	mi.mesh = bm
	mi.position = to_3d(center2d, z_center)
	mi.material_override = make_material(tex_path, opts)
	mi.cast_shadow = opts.get("cast_shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	root3d.add_child(mi)
	return mi


func add_quad(center2d: Vector2, size_px: Vector2, z: float, tex_path: String, opts: Dictionary = {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(size_px.x * U, size_px.y * U)
	mi.mesh = qm
	mi.position = to_3d(center2d, z)
	mi.material_override = make_material(tex_path, opts)
	mi.cast_shadow = opts.get("cast_shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	root3d.add_child(mi)
	return mi


func add_sprite(pos2d: Vector2, z: float, tex_path: String, opts: Dictionary = {}) -> Sprite3D:
	var s := Sprite3D.new()
	var tex := load_tex(tex_path)
	s.texture = tex
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.shaded = bool(opts.get("shaded", true))
	s.double_sided = bool(opts.get("double_sided", true))
	s.alpha_cut = opts.get("alpha_cut", SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS)
	s.cast_shadow = opts.get("cast_shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	var sc := float(opts.get("scale", 1.0))
	s.pixel_size = U * sc
	s.centered = bool(opts.get("centered", true))
	if opts.has("offset"):
		s.offset = opts["offset"]
	elif opts.get("bottom_pivot", false) and tex:
		s.centered = true
		s.offset = Vector2(0.0, tex.get_height() * 0.5)
	s.modulate = opts.get("modulate", Color.WHITE)
	s.position = to_3d(pos2d, z)
	root3d.add_child(s)
	return s


func add_colored_box(center2d: Vector2, size_px: Vector2, depth_m: float, z_center: float, color: Color, opts: Dictionary = {}) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size_px.x * U, size_px.y * U, depth_m)
	mi.mesh = bm
	mi.position = to_3d(center2d, z_center)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = float(opts.get("roughness", 0.78))
	if opts.get("unshaded", false):
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if opts.has("emission_color"):
		mat.emission_enabled = true
		mat.emission = opts["emission_color"]
		mat.emission_energy_multiplier = float(opts.get("emission_energy", 1.0))
	mi.material_override = mat
	mi.cast_shadow = opts.get("cast_shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	root3d.add_child(mi)
	return mi


func add_hip_roof(center2d: Vector2, width_px: float, height_px: float, depth_m: float, z_center: float, tex_path: String) -> Node3D:
	var holder := Node3D.new()
	holder.position = to_3d(center2d, z_center)
	root3d.add_child(holder)
	var pm := PrismMesh.new()
	pm.left_to_right = 0.5
	pm.size = Vector3(width_px * U, height_px * U, depth_m)
	var roof := MeshInstance3D.new()
	roof.mesh = pm
	roof.material_override = make_material(tex_path, {"uv_scale": Vector3(6.0, 2.0, 1.0), "triplanar": true})
	holder.add_child(roof)
	var eave := MeshInstance3D.new()
	var eb := BoxMesh.new()
	eb.size = Vector3((width_px + 20.0) * U, 8.0 * U, depth_m + 0.35)
	eave.mesh = eb
	eave.position = Vector3(0.0, -height_px * U * 0.5 + 0.08, 0.0)
	var emat := StandardMaterial3D.new()
	emat.albedo_color = Color("#FAF6EE")
	eave.material_override = emat
	holder.add_child(eave)
	return holder


func add_water_rect(center2d: Vector2, size_px: Vector2, z_center: float, base_col: Color, glint_col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(size_px.x * U, size_px.y * U)
	mi.mesh = qm
	var mat := ShaderMaterial.new()
	mat.shader = PUDDLE_SHADER
	mat.set_shader_parameter("base_color", base_col)
	mat.set_shader_parameter("glint_color", glint_col)
	mat.set_shader_parameter("is_oval", false)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = to_3d(center2d, z_center)
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	root3d.add_child(mi)
	return mi


func add_sky_plane(tex_path: String, z_dist: float, y_center_px: float, width_px: float, height_px: float, parallax: float = 0.96) -> MeshInstance3D:
	var opts := {"unshaded": true, "cast_shadow": GeometryInstance3D.SHADOW_CASTING_SETTING_OFF}
	# Pastikan bidang langit cukup lebar/tinggi menutup seluruh frustum kamera pada jarak z_dist
	var span_w := maxf(width_px, 2400.0)
	var span_h := maxf(height_px, 1350.0)
	var mi := add_quad(Vector2(320.0, y_center_px), Vector2(span_w, span_h), z_dist, tex_path, opts)
	_sky_layers.append({"node": mi, "z": z_dist, "y_px": y_center_px, "parallax": parallax})
	return mi


## Tambah kotak 3D dengan muka depan Quad (UV 1:1 utuh, tidak terpotong atlas 3x2 BoxMesh).
func add_panel_box(center2d: Vector2, size_px: Vector2, depth_m: float, z_center: float, tex_path: String, opts: Dictionary = {}) -> MeshInstance3D:
	var back_opts := {
		"albedo_color": opts.get("frame_color", Color("#26243C")),
		"cast_shadow": opts.get("cast_shadow", GeometryInstance3D.SHADOW_CASTING_SETTING_ON),
	}
	var box := add_box(center2d, size_px, depth_m, z_center, tex_path, back_opts)
	var q_opts := opts.duplicate()
	q_opts["cast_shadow"] = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_quad(center2d, size_px, z_center + depth_m * 0.5 + 0.006, tex_path, q_opts)
	return box


func add_light_shaft(pos2d: Vector2, z: float, width_m: float, height_m: float, angle_deg: float, color: Color, intensity: float = 0.35) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(width_m, height_m)
	mi.mesh = qm
	var mat := ShaderMaterial.new()
	mat.shader = SHAFT_SHADER
	mat.set_shader_parameter("shaft_color", color)
	mat.set_shader_parameter("intensity", intensity)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = to_3d(pos2d, z)
	mi.rotation_degrees = Vector3(0.0, 0.0, angle_deg)
	root3d.add_child(mi)
	return mi


func add_puddle(pos2d: Vector2, size_px: Vector2, z: float = 0.05) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(size_px.x * U, size_px.y * U)
	mi.mesh = qm
	var mat := ShaderMaterial.new()
	mat.shader = PUDDLE_SHADER
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = to_3d(pos2d, z) + Vector3(0.0, 0.015, 0.0)
	mi.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	root3d.add_child(mi)
	return mi


func add_omni(pos2d: Vector2, z: float, color: Color, energy: float, range_m: float, pulse: float = 0.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.omni_attenuation = 1.35
	l.shadow_enabled = false
	l.position = to_3d(pos2d, z)
	root3d.add_child(l)
	if pulse > 0.0:
		_pulse_lights.append({"light": l, "base": energy, "amp": pulse, "phase": randf() * TAU, "speed": randf_range(1.6, 2.8)})
	return l


func add_particles(pos2d: Vector2, z: float, extents: Vector3, amount: int, color: Color, opts: Dictionary = {}) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.position = to_3d(pos2d, z)
	p.amount = amount
	p.lifetime = float(opts.get("lifetime", 4.0))
	p.preprocess = float(opts.get("preprocess", 2.0))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = extents
	p.direction = opts.get("direction", Vector3(0.2, 0.4, 0.0))
	p.spread = float(opts.get("spread", 35.0))
	p.gravity = opts.get("gravity", Vector3.ZERO)
	p.initial_velocity_min = float(opts.get("vel_min", 0.08))
	p.initial_velocity_max = float(opts.get("vel_max", 0.25))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED if opts.get("billboard", true) else BaseMaterial3D.BILLBOARD_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var qm := QuadMesh.new()
	qm.size = opts.get("quad_size", Vector2(0.04, 0.04))
	qm.material = mat
	p.mesh = qm
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root3d.add_child(p)
	return p


# ---------------------------------------------------------------- binding karakter & objek 2D

func bind_kuning(k: Kuning) -> void:
	if k == null:
		return
	for n_name in ["Visual", "Light", "Trail", "Dust"]:
		var nd := k.get_node_or_null(n_name)
		if nd:
			nd.visible = false
	var s := Sprite3D.new()
	s.name = "Kuning3D"
	s.texture = load_tex("res://art/cozy3d/chars/kuning_sheet.png")
	s.hframes = 6
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.shaded = false
	s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.modulate = Color(1.04, 1.02, 0.96, 1.0)
	s.pixel_size = U * 0.24 * k.size_scale
	s.centered = true
	s.offset = Vector2(0.0, 54.0)
	root3d.add_child(s)

	var l := OmniLight3D.new()
	l.name = "KuningLight3D"
	l.light_color = Color("#FFD452")
	l.light_energy = 1.45
	l.omni_range = 3.8
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	root3d.add_child(l)

	var tr := CPUParticles3D.new()
	tr.amount = 14
	tr.lifetime = 0.55
	tr.local_coords = false
	tr.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	tr.emission_sphere_radius = 0.1
	tr.direction = Vector3(0.0, 1.0, 0.0)
	tr.spread = 65.0
	tr.gravity = Vector3(0.0, 0.3, 0.0)
	tr.initial_velocity_min = 0.1
	tr.initial_velocity_max = 0.28
	var tmat := StandardMaterial3D.new()
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tmat.albedo_color = Color(1.0, 0.88, 0.35, 0.8)
	tmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var qm := QuadMesh.new()
	qm.size = Vector2(0.055, 0.055)
	qm.material = tmat
	tr.mesh = qm
	tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root3d.add_child(tr)

	_kuning_entry = {"k": k, "sprite": s, "light": l, "trail": tr}


func bind_figure(fig: Figure, sheet_path: String, hframes: int, target_height_px: float, z: float = -0.18) -> Sprite3D:
	if fig == null:
		return null
	fig.set_hide_2d_art(true)
	var s := Sprite3D.new()
	s.name = fig.name + "3D"
	s.texture = load_tex(sheet_path)
	s.hframes = hframes
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.shaded = true
	s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	s.pixel_size = U * (target_height_px / 215.0)
	s.centered = true
	s.offset = Vector2(0.0, 128.0)
	root3d.add_child(s)
	_figures.append({"fig": fig, "sprite": s, "z": z, "hframes": hframes})
	return s


func bind_node(src: Node2D, target3d: Node3D, z: float = 0.0, offset2d: Vector2 = Vector2.ZERO, sync_rot: bool = false, sync_vis: bool = true) -> void:
	_bound_nodes.append({
		"src": src, "target": target3d, "z": z,
		"offset": offset2d, "sync_rot": sync_rot, "sync_vis": sync_vis,
	})


func bind_collectible(c: Collectible, tex_path: String, z: float = 0.0, light_color: Color = Color(1.0, 0.85, 0.35)) -> void:
	if c == null or not is_instance_valid(c):
		return
	c.hide_2d_art()
	var holder := Node3D.new()
	root3d.add_child(holder)
	var s := Sprite3D.new()
	s.texture = load_tex(tex_path)
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.shaded = false
	s.double_sided = true
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.pixel_size = U * 0.28
	s.modulate = Color(1.05, 1.03, 0.96)
	holder.add_child(s)
	var l := OmniLight3D.new()
	l.light_color = light_color
	l.light_energy = 0.95
	l.omni_range = 2.4
	l.shadow_enabled = false
	holder.add_child(l)
	_collectibles.append({"src": c, "holder": holder, "sprite": s, "light": l, "z": z, "phase": randf() * TAU})


func register_rain_drop(drop2d: Node2D, z: float = 0.0) -> void:
	var s := add_sprite(drop2d.position, z, "res://art/cozy3d/k1/raindrop_crystal.png", {
		"shaded": false, "cast_shadow": GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "scale": 0.26
	})
	var l := add_omni(drop2d.position, z + 0.18, Color("#8CE6FF"), 0.7, 1.6)
	_rain_drops.append({"src": drop2d, "sprite": s, "light": l, "z": z})


# ---------------------------------------------------------------- loop sinkronisasi

func _process(delta: float) -> void:
	_t += delta
	_resize_viewport()
	_sync_camera()
	_sync_kuning()
	_sync_figures()
	_sync_nodes()
	_sync_collectibles()
	_sync_rain_drops()
	_sync_lights()


func _resize_viewport() -> void:
	if not is_inside_tree():
		return
	var vs := get_viewport().get_visible_rect().size
	if vs.y <= 0.0:
		return
	var aspect := vs.x / vs.y
	var target_w := maxi(320, int(round(PIXEL_H * aspect)))
	var want := Vector2i(target_w, PIXEL_H)
	if want != _last_vp_size:
		_last_vp_size = want
		sub_vp.size = want


func _sync_camera() -> void:
	if cam3d == null:
		return
	var center2d := Vector2(320.0, 180.0)
	var zoom_y := 1.0
	if cam2d and is_instance_valid(cam2d):
		center2d = cam2d.get_screen_center_position()
		zoom_y = maxf(cam2d.zoom.y, 0.25)
	var h_half := (BASE_H * 0.5 * U) / zoom_y
	var dist := h_half / tan(deg_to_rad(fov_deg * 0.5))
	var pitch := deg_to_rad(pitch_deg)
	var center3d := to_3d(center2d, 0.0)
	cam3d.position = center3d + Vector3(0.0, -sin(pitch) * dist, cos(pitch) * dist)
	cam3d.rotation = Vector3(pitch, 0.0, 0.0)

	for sl in _sky_layers:
		var mi: MeshInstance3D = sl["node"]
		if is_instance_valid(mi):
			var p: float = sl["parallax"]
			mi.position.x = cam3d.position.x * p
			mi.position.y = (BASE_H - float(sl["y_px"])) * U + (cam3d.position.y - 4.5) * 0.45


func _sync_kuning() -> void:
	if _kuning_entry.is_empty():
		return
	var k_raw = _kuning_entry["k"]
	if not is_instance_valid(k_raw):
		return
	var k: Kuning = k_raw
	var s: Sprite3D = _kuning_entry["sprite"]
	var l: OmniLight3D = _kuning_entry["light"]
	var tr: CPUParticles3D = _kuning_entry["trail"]

	var p3 := to_3d(k.global_position, 0.0)
	s.position = p3
	s.visible = k.visible
	s.flip_h = k.facing < 0

	var imp := Vector2.ONE
	if "_impulse_scale" in k:
		imp = k._impulse_scale
	s.scale = Vector3(imp.x, imp.y, 1.0)

	var frame := 0
	if not k.is_on_floor():
		frame = 4
	elif ("_sitting" in k and k._sitting) or (k.eyes and k.eyes.expression == "happy"):
		frame = 5
	elif absf(k.velocity.x) > 8.0:
		frame = 2 if int(_t * 8.0) % 2 == 0 else 3
	else:
		frame = 0 if int(_t * 2.2) % 2 == 0 else 1
	s.frame = frame

	l.position = p3 + Vector3(0.0, 0.32 * k.size_scale, 0.35)
	l.light_energy = 0.65 + 0.08 * sin(_t * 2.1)
	l.visible = k.visible

	tr.position = p3 + Vector3(0.0, 0.24 * k.size_scale, -0.05)
	tr.emitting = k.visible and (absf(k.velocity.x) > 18.0 or not k.is_on_floor())


func _sync_figures() -> void:
	for e in _figures:
		var fig_raw = e["fig"]
		var s_raw = e["sprite"]
		if not is_instance_valid(fig_raw) or not is_instance_valid(s_raw):
			continue
		var fig: Figure = fig_raw
		var s: Sprite3D = s_raw
		s.position = to_3d(fig.global_position, float(e["z"]))
		s.visible = fig.visible
		s.modulate.a = fig.modulate.a
		s.flip_h = fig.facing < 0
		var hf: int = e["hframes"]
		var fr := 0
		if hf == 5: # Adwa
			if fig.anim in ["phone", "write"]:
				fr = 4
			elif fig.holding == "suitcase":
				fr = 3 if (fig._walking and int(_t * 7.0) % 2 == 0) else (3 if fig._walking else 0)
			elif fig._walking:
				fr = 1 if sin(fig._walk_phase * PI) >= 0.0 else 2
		elif hf == 2: # Kakak
			fr = 1 if fig.anim == "wave" else 0
		elif hf == 3: # Roommate
			if fig.anim in ["sit", "laptop"]:
				fr = 2
			elif fig._walking:
				fr = 1 if int(_t * 6.5) % 2 == 0 else 0
		s.frame = clampi(fr, 0, hf - 1)


func _sync_nodes() -> void:
	for b in _bound_nodes:
		var src_raw = b["src"]
		var tgt_raw = b["target"]
		if not is_instance_valid(src_raw) or not is_instance_valid(tgt_raw):
			continue
		var src: Node2D = src_raw
		var tgt: Node3D = tgt_raw
		tgt.position = to_3d(src.global_position + b["offset"], float(b["z"]))
		if b["sync_vis"]:
			tgt.visible = src.visible
		if b["sync_rot"]:
			tgt.rotation.z = -src.rotation


func _sync_collectibles() -> void:
	for i in range(_collectibles.size() - 1, -1, -1):
		var c_entry := _collectibles[i]
		var src_raw = c_entry["src"]
		var holder_raw = c_entry["holder"]
		if not is_instance_valid(src_raw) or (src_raw as Node).is_queued_for_deletion():
			if is_instance_valid(holder_raw):
				(holder_raw as Node).queue_free()
			_collectibles.remove_at(i)
			continue
		var src: Collectible = src_raw
		var holder: Node3D = holder_raw
		var bob := sin(_t * 2.6 + float(c_entry["phase"])) * 0.08
		holder.position = to_3d(src.global_position, float(c_entry["z"])) + Vector3(0.0, bob, 0.0)
		var l: OmniLight3D = c_entry["light"]
		l.light_energy = 0.85 + 0.25 * sin(_t * 3.2 + float(c_entry["phase"]))


func _sync_rain_drops() -> void:
	for i in range(_rain_drops.size() - 1, -1, -1):
		var r := _rain_drops[i]
		var src_raw = r["src"]
		var s_raw = r["sprite"]
		var l_raw = r["light"]
		if not is_instance_valid(src_raw) or (src_raw as Node).is_queued_for_deletion():
			if is_instance_valid(s_raw):
				(s_raw as Node).queue_free()
			if is_instance_valid(l_raw):
				(l_raw as Node).queue_free()
			_rain_drops.remove_at(i)
			continue
		var src: Node2D = src_raw
		var s: Sprite3D = s_raw
		var l: OmniLight3D = l_raw
		var p3 := to_3d(src.global_position, float(r["z"]))
		s.position = p3
		s.scale = Vector3(src.scale.x, src.scale.y, 1.0)
		s.modulate.a = src.modulate.a
		l.position = p3 + Vector3(0.0, 0.0, 0.18)
		l.light_energy = 0.7 * src.modulate.a


func _sync_lights() -> void:
	for pl in _pulse_lights:
		var l_raw = pl["light"]
		if is_instance_valid(l_raw):
			(l_raw as OmniLight3D).light_energy = float(pl["base"]) + float(pl["amp"]) * sin(_t * float(pl["speed"]) + float(pl["phase"]))
