@tool
class_name TerrainPolygon
extends StaticBody2D
## Tanah berbentuk bebas: cukup isi titik-titik permukaan (kiri → kanan).
## Visual (gradasi tanah + tepi jalan setapak bercahaya senja) dan tabrakan dibuat dari titik yang sama.

@export var surface: PackedVector2Array = PackedVector2Array([Vector2(0, 0), Vector2(200, 0)]):
	set(v):
		surface = v
		_rebuild()
@export var bottom: float = 80.0:
	set(v):
		bottom = v
		_rebuild()
@export var top_color: Color = Color("#1B1E3A")
@export var bottom_color: Color = Color("#090C1C")
@export var draw_path_edge: bool = true
@export var path_colors: PackedColorArray = PackedColorArray([Color("#F6D592"), Color("#B58A7E"), Color("#3A3556")])
@export var path_surface: String = "grass"

## Rancangan ulang: warna tanah mengikuti palet langit scene (ParallaxSky), dengan tekstur kuas dan tepi bercahaya.
@export var painted: bool = true

const NOISE := preload("res://art/painted/ground_noise.png")
## palet → [atas, bawah, tepi terang, bayangan tepi]
const PALETTES := {
	0: [Color("#9C7896"), Color("#3E2E52"), Color("#FFD2A6"), Color("#5E4466")],
	1: [Color("#A497B8"), Color("#4E4668"), Color("#FFEBD6"), Color("#6E6488")],
	2: [Color("#7E8496"), Color("#363C50"), Color("#D8E0EC"), Color("#4E5468")],
	3: [Color("#4A4878"), Color("#1A1834"), Color("#9AA6E0"), Color("#2A2850")],
}

var _collision: CollisionPolygon2D
var _pal := -1


func _ready() -> void:
	if painted and not Engine.is_editor_hint():
		var p: Node = self
		while p:
			var sky := p.get_node_or_null("ParallaxSky")
			if sky and "palette" in sky:
				_pal = int(sky.get("palette"))
				break
			p = p.get_parent()
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_rebuild()


func _polygon() -> PackedVector2Array:
	var poly := PackedVector2Array(surface)
	if surface.size() < 2:
		return poly
	var low := bottom
	for p in surface:
		low = maxf(low, p.y + 8.0)
	poly.append(Vector2(surface[surface.size() - 1].x, low))
	poly.append(Vector2(surface[0].x, low))
	return poly


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _collision == null:
		_collision = get_node_or_null("AutoCollision")
		if _collision == null:
			_collision = CollisionPolygon2D.new()
			_collision.name = "AutoCollision"
			add_child(_collision)
	_collision.polygon = _polygon()
	queue_redraw()


func _draw() -> void:
	if get_meta("hide_2d_art", false):
		return
	var poly := _polygon()
	if poly.size() < 3:
		return
	var top := INF
	var low := -INF
	for p in poly:
		top = minf(top, p.y)
		low = maxf(low, p.y)
	var c_top := top_color
	var c_bot := bottom_color
	var pal: Array = PALETTES.get(_pal, [])
	if not pal.is_empty():
		c_top = pal[0]
		c_bot = pal[1]
	var colors := PackedColorArray()
	for p in poly:
		var t := clampf((p.y - top) / maxf(low - top, 1.0), 0.0, 1.0)
		colors.append(c_top.lerp(c_bot, pow(t, 0.7)))
	draw_polygon(poly, colors)
	if pal.is_empty():
		if draw_path_edge and path_colors.size() > 0:
			for i in path_colors.size():
				var shifted := PackedVector2Array()
				for p in surface:
					shifted.append(p + Vector2(0, 0.5 + i))
				draw_polyline(shifted, path_colors[i], 1.0)
		return
	# tekstur kuas (lembut, berulang)
	var uvs := PackedVector2Array()
	for p in poly:
		uvs.append(Vector2(p.x / 160.0, p.y / 60.0))
	draw_colored_polygon(poly, Color(1, 1, 1, 0.09), uvs, NOISE)
	if not draw_path_edge:
		return
	# tepi: bayangan lembut di bawah, garis terang di permukaan, pendar tipis di atasnya
	var edge: Color = pal[2]
	var shade: Color = pal[3]
	var below := PackedVector2Array()
	var glow := PackedVector2Array()
	for p in surface:
		below.append(p + Vector2(0, 3.0))
		glow.append(p + Vector2(0, -0.6))
	draw_polyline(below, Color(shade, 0.55), 3.0, true)
	draw_polyline(glow, Color(edge, 0.25), 3.0, true)
	draw_polyline(surface, Color(edge, 0.9), 1.2, true)
	# rumput kecil di jalan berumput
	if path_surface == "grass":
		var rng := RandomNumberGenerator.new()
		rng.seed = int(surface[0].x * 13.0 + surface.size())
		for i in surface.size() - 1:
			var a := surface[i]
			var b := surface[i + 1]
			var n := int(a.distance_to(b) / 5.0)
			for k in n:
				var q := a.lerp(b, (k + rng.randf()) / maxf(n, 1))
				var h := rng.randf_range(2.0, 5.0)
				var lean := rng.randf_range(-1.5, 1.5)
				draw_line(q + Vector2(0, 1), q + Vector2(lean, -h), Color(shade.lerp(edge, rng.randf_range(0.2, 0.6)), 0.8), 1.0, true)
