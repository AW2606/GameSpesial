class_name JournalPage
extends Control
## Selembar halaman buku harian Adwa (polesan sebelum M7): kertas bergaris dengan margin,
## serat, tepi bawah sobek, bayangan, selotip washi di sudut atas, dan coretan kecil di sudut.
## Dipakai catatan narasi (StoryUI), kartu bab (ChapterCard), dan halaman krem Penutup.
##
##   var page := JournalPage.new()
##   add_child(page)
##   page.setup(Vector2(460, 90), {"seed": 3, "doodle": "kuning"})
##   page.content   ← taruh Label di sini; (0,0) = pojok kiri atas kertas

const SHADER := preload("res://shaders/journal.gdshader")
const GRAIN := preload("res://art/ui/journal/paper_grain.png")
const TAPES := [
	preload("res://art/ui/journal/tape_yellow.png"),
	preload("res://art/ui/journal/tape_pink.png"),
	preload("res://art/ui/journal/tape_mint.png"),
	preload("res://art/ui/journal/tape_blue.png"),
]
const DOODLES := {
	"kuning": preload("res://art/ui/journal/doodle_kuning.png"),
	"star": preload("res://art/ui/journal/doodle_star.png"),
	"flower": preload("res://art/ui/journal/doodle_flower.png"),
	"sparkle": preload("res://art/ui/journal/doodle_sparkle.png"),
	"swirl": preload("res://art/ui/journal/doodle_swirl.png"),
}
const PAD := 8.0

var paper_size := Vector2(460, 90)
## Wadah isi; koordinat (0,0) = pojok kiri atas kertas.
var content: Control
var _rect: ColorRect
var _deco: Control
var _mat: ShaderMaterial


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("grain", GRAIN)
	_mat.set_shader_parameter("pad", PAD)
	_rect.material = _mat
	add_child(_rect)
	content = Control.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	_deco = Control.new()
	_deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_deco)


## opts: seed (int), lines (bool), line_spacing, line_top, margin (px, 0 = tanpa),
##       torn (bool), tapes (0–2), doodle ("" | nama di DOODLES), color (Color)
func setup(psize: Vector2, opts: Dictionary = {}) -> void:
	paper_size = psize
	size = psize
	pivot_offset = psize / 2.0
	var s := int(opts.get("seed", 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = s * 7919 + 13
	_rect.position = Vector2(-PAD, -PAD)
	_rect.size = psize + Vector2(PAD * 2.0, PAD * 2.0)
	_mat.set_shader_parameter("size_px", _rect.size)
	_mat.set_shader_parameter("seed", float(s % 97))
	_mat.set_shader_parameter("line_spacing_px", float(opts.get("line_spacing", 21.0)))
	_mat.set_shader_parameter("line_top_px", float(opts.get("line_top", 30.0)))
	_mat.set_shader_parameter("margin_x", float(opts.get("margin", 30.0)))
	_mat.set_shader_parameter("torn_bottom", 1.0 if opts.get("torn", true) else 0.0)
	if opts.get("lines", true) == false:
		_mat.set_shader_parameter("line_color", Color(0, 0, 0, 0))
	if opts.has("color"):
		_mat.set_shader_parameter("paper_color", opts["color"])
	content.position = Vector2.ZERO
	content.size = psize
	for c in _deco.get_children():
		c.queue_free()
	# selotip washi di sudut atas
	var n := int(opts.get("tapes", 2))
	var first := rng.randi() % TAPES.size()
	for k in n:
		var tex: Texture2D = TAPES[(first + k * 2) % TAPES.size()]
		var tr := _sprite(tex, 0.5)
		var left := (k == 0) if n == 2 else rng.randf() < 0.5
		var ang := rng.randf_range(10.0, 20.0) * (-1.0 if left else 1.0)
		tr.rotation_degrees = ang
		tr.position = Vector2(-10.0 if left else psize.x - tr.size.x + 10.0, -8.0 + rng.randf_range(-1, 2))
		tr.pivot_offset = tr.size / 2.0
	# coretan kecil di sudut kanan bawah
	var d := str(opts.get("doodle", ""))
	if DOODLES.has(d):
		var tr := _sprite(DOODLES[d], 0.5)
		tr.position = Vector2(psize.x - tr.size.x - 6.0, psize.y - tr.size.y - 6.0)
		tr.rotation_degrees = rng.randf_range(-8.0, 8.0)
		tr.pivot_offset = tr.size / 2.0
		tr.modulate.a = 0.9


func _sprite(tex: Texture2D, sc: float) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.size = tex.get_size() * sc
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deco.add_child(tr)
	return tr
