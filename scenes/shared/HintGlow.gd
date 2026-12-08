class_name HintGlow
extends Node2D
## Petunjuk lembut (GDD 17): kalau tidak ada kemajuan selama `delay` detik, objek yang relevan berkilau.
## Bila tujuan yang sedang tampil menyebut sesuatu yang "bersinar"/"bercahaya", kilau langsung muncul
## (tanpa menunggu) dan lebih jelas: cahaya lebih terang, kilau kecil naik, bintang mungil di atasnya.

@export var delay: float = 10.0
@export var radius: float = 0.5
## Tampilkan bintang + kilau naik saat tujuan menyebut sinar (dimatikan bila scene punya penanda sendiri).
@export var marker: bool = true

const C := Color(1.0, 0.8, 0.3)
const SHINE_WORDS := ["bersinar", "bercahaya", "cahaya", "berkilau"]

var _active := false
var _idle := 0.0
var _glow: Sprite2D
var _t := 0.0
var _mark := 0.0


func _ready() -> void:
	_glow = Sprite2D.new()
	_glow.texture = preload("res://art/fx/glow.png")
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	_glow.scale = Vector2.ONE * radius
	_glow.modulate = Color(1, 0.86, 0.45, 0.0)
	add_child(_glow)


func activate() -> void:
	_active = true
	_idle = 0.0


func deactivate() -> void:
	_active = false


## Panggil saat pemain membuat kemajuan: hitungan diulang dan kilau memudar.
func progress() -> void:
	_idle = 0.0
	var tree := get_tree()
	if tree == null:
		return
	var ui := tree.get_first_node_in_group("story_ui")
	if ui and ui.has_method("task_progress"):
		ui.task_progress()


## Tujuan yang tampil sekarang menyebut sinar → petunjuk harus langsung terlihat.
static func objective_mentions_shine() -> bool:
	var s := (str(GameState.objective) + " " + str(GameState.objective_hint)).to_lower()
	for w in SHINE_WORDS:
		if w in s:
			return true
	return false


func _process(delta: float) -> void:
	_t += delta
	var target := 0.0
	var mark_target := 0.0
	if _active:
		_idle += delta
		var shine := objective_mentions_shine()
		if shine or _idle >= delay:
			target = 0.42 + 0.18 * sin(_t * 2.4)
		if shine:
			target = 0.6 + 0.2 * sin(_t * 2.4)
			_glow.scale = Vector2.ONE * maxf(radius, 0.75) * (1.0 + 0.06 * sin(_t * 2.4))
			mark_target = 1.0 if marker else 0.0
		else:
			_glow.scale = Vector2.ONE * radius
	_glow.modulate.a = move_toward(_glow.modulate.a, target, delta * 0.9)
	_mark = move_toward(_mark, mark_target, delta * 1.5)
	if _mark > 0.0 or mark_target > 0.0:
		queue_redraw()


func _draw() -> void:
	if _mark <= 0.0:
		return
	# kilau kecil naik pelan di sekitar sumber cahaya
	for k in 5:
		var v := fmod(_t * 0.45 + k * 0.2, 1.0)
		var x := sin(k * 2.1 + _t * 1.3) * 12.0
		draw_circle(Vector2(x, 10.0 - v * 40.0), 1.4, Color(C, _mark * 0.75 * sin(v * PI)))
	# bintang mungil yang mengangguk di atasnya
	var sy := -38.0 + sin(_t * 2.6) * 2.5
	var r := 4.5 + 0.6 * sin(_t * 2.6)
	var pts := PackedVector2Array()
	for k in 8:
		var ang := k * PI / 4.0 - PI / 2.0
		var rr := r if k % 2 == 0 else r * 0.38
		pts.append(Vector2(0, sy) + Vector2(cos(ang), sin(ang)) * rr)
	draw_circle(Vector2(0, sy), r * 1.7, Color(C, _mark * 0.2))
	draw_colored_polygon(pts, Color(1.0, 0.86, 0.35, _mark * 0.92))
