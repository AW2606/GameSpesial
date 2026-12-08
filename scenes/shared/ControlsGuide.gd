class_name ControlsGuide
extends CanvasLayer
## Panduan kontrol pertama (muncul saat Kuning pertama kali bisa digerakkan, di Pembuka).
## HP: gelembung kuning menunjuk tombol ◀ ▶ dan tombol lompat. PC: satu kartu kecil berisi tombol keyboard.
## Isi: jalan, dash (arah 2×), lompat, ketuk/tekan dua kali = lompat dua kali, tahan = lompat lebih tinggi.
## Menghilang sendiri setelah pemain mencoba melompat beberapa kali, atau saat tombol "Oke!" diketuk.
##   ControlsGuide.show_for(kuning)

const BG := Color("#FFF3B8")
const EDGE := Color("#F2B705")
const INK := Color("#6B4710")
const ACCENT := Color("#E5850B")
const MIN_TIME := 5.0
const MAX_TIME := 30.0

var _kuning: Node
var _root: Control
var _bubbles: Array[Control] = []
var _jumps := 0
var _t := 0.0
var _closing := false
var _touch := false
var _last_bottom := 0.0


static func show_for(kuning: Node) -> ControlsGuide:
	var g := ControlsGuide.new()
	g._kuning = kuning
	kuning.get_tree().current_scene.add_child(g)
	return g


static func cute_font(weight := 850) -> Font:
	var f := FontVariation.new()
	f.base_font = UiFonts.UI
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return f


func _ready() -> void:
	layer = 66
	add_to_group("screen_fit_skip")
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_touch = Controls.touch
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	if _kuning and _kuning.has_signal("jumped"):
		_kuning.jumped.connect(func(): _jumps += 1)
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		return
	await tree.process_frame
	if not is_inside_tree():
		return
	_build()
	AudioManager.chime(1318.5)


func _build() -> void:
	var vw := get_viewport().get_visible_rect().size.x
	if _touch:
		var l: Vector2 = Controls.button_pos("left")
		var r: Vector2 = Controls.button_pos("right")
		var j: Vector2 = Controls.button_pos("jump")
		var rm: float = Controls._button("left")["r"]
		var rj: float = Controls._button("jump")["r"]
		_bubble([["Jalan", true], ["tekan & tahan panah", false], ["ketuk 2× = dash, wuush!", false]],
				Vector2((l.x + r.x) / 2.0, l.y - rm - 10.0), 0.5, 0.0)
		_bubble([["Lompat!", true], ["ketuk 2× = lompat dua kali", false], ["tahan = lompat lebih tinggi", false]],
				Vector2(j.x, j.y - rj - 10.0), 1.0, 0.15, vw)
	else:
		_bubble([["Cara bermain", true], ["← →   jalan", false], ["← → 2×   dash", false], ["Spasi   lompat", false],
				["Spasi 2×   lompat dua kali", false], ["tahan Spasi   lompat lebih tinggi", false]],
				Vector2(vw - 12.0, 52.0), 1.0, 0.0, vw, false)
	if _touch:
		_ok_button(vw)


## Gelembung kuning. anchor = titik ujung ekor (menunjuk tombol); ax = posisi ekor di lebar gelembung (0..1).
func _bubble(lines: Array, anchor: Vector2, ax: float, delay: float, vw := 640.0, tail := true) -> void:
	var ok_inside := not tail
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(holder)
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = BG
	sb.border_color = EDGE
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 7
	sb.shadow_color = Color(0.45, 0.3, 0.0, 0.25)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 2)
	panel.add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -2)
	panel.add_child(box)
	for ln in lines:
		var lab := Label.new()
		lab.text = str(ln[0])
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.add_theme_font_override("font", cute_font(900 if ln[1] else 750))
		lab.add_theme_font_size_override("font_size", 17 if ln[1] else 12)
		lab.add_theme_color_override("font_color", ACCENT if ln[1] else INK)
		if ln[1]:
			lab.add_theme_color_override("font_outline_color", Color.WHITE)
			lab.add_theme_constant_override("outline_size", 4)
		box.add_child(lab)
	if ok_inside:
		var ok := _make_ok()
		ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(ok)
	holder.modulate.a = 0.0
	holder.add_child(panel)
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		return
	await tree.process_frame          # ukuran teks baru pasti setelah satu frame
	if not is_inside_tree() or not is_instance_valid(panel) or not is_instance_valid(holder):
		return
	panel.reset_size()
	var size := panel.size
	var x := clampf(anchor.x - size.x * ax, 6.0, vw - size.x - 6.0)
	var top := anchor.y - 12.0 - size.y if tail else anchor.y
	_last_bottom = top + size.y
	holder.position = Vector2(x, top)
	if tail:
		var tip := anchor - holder.position
		var bx := clampf(tip.x, 16.0, size.x - 16.0)
		var tri := Polygon2D.new()
		tri.polygon = PackedVector2Array([Vector2(bx - 9, size.y - 3), Vector2(bx + 9, size.y - 3), tip])
		tri.color = EDGE
		holder.add_child(tri)
		var tri2 := Polygon2D.new()
		tri2.polygon = PackedVector2Array([Vector2(bx - 5.5, size.y - 4), Vector2(bx + 5.5, size.y - 4), tip + Vector2(0, -5)])
		tri2.color = BG
		holder.add_child(tri2)
	# wajah Kuning kecil di sudut gelembung
	var face := _Face.new()
	face.position = Vector2(size.x - 4, 2)
	holder.add_child(face)
	# muncul memantul
	holder.pivot_offset = Vector2(clampf(anchor.x - x, 0, size.x), size.y)
	holder.scale = Vector2(0.2, 0.2)
	holder.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(holder, "scale", Vector2.ONE, 0.6).set_delay(delay).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(holder, "modulate:a", 1.0, 0.2).set_delay(delay)
	holder.set_meta("base_y", holder.position.y)
	holder.set_meta("phase", delay * 7.0)
	_bubbles.append(holder)


func _ok_button(vw: float) -> void:
	var b := _make_ok()
	_root.add_child(b)
	b.size = b.get_combined_minimum_size()
	b.position = Vector2(vw / 2.0 - b.size.x / 2.0, 44.0)
	b.modulate.a = 0.0
	create_tween().tween_property(b, "modulate:a", 1.0, 0.3).set_delay(0.6)


func _make_ok() -> Button:
	var b := Button.new()
	b.text = "Oke!"
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", cute_font(900))
	b.add_theme_font_size_override("font_size", 14)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = EDGE if st != "pressed" else ACCENT
		sb.set_corner_radius_all(12)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 3
		sb.content_margin_bottom = 4
		b.add_theme_stylebox_override(st, sb)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color.WHITE)
	b.pressed.connect(close)
	return b


func _process(delta: float) -> void:
	_t += delta
	for h in _bubbles:
		if is_instance_valid(h):
			h.position.y = float(h.get_meta("base_y")) + sin(_t * 2.6 + float(h.get_meta("phase"))) * 1.6
	if _closing:
		return
	if (_t > MIN_TIME and _jumps >= 4) or _t > MAX_TIME:
		close()


func close() -> void:
	if _closing:
		return
	_closing = true
	AudioManager.pip()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_root, "modulate:a", 0.0, 0.35)
	tw.tween_property(_root, "position:y", 8.0, 0.35)
	tw.chain().tween_callback(queue_free)


## Wajah Kuning mungil (lingkaran kuning, mata senyum) yang mengintip dari sudut gelembung.
class _Face extends Node2D:
	func _draw() -> void:
		draw_circle(Vector2.ZERO, 9.0, Color("#F2B705"))
		draw_circle(Vector2.ZERO, 7.8, Color("#FFD93D"))
		for sx in [-3.0, 3.0]:
			draw_arc(Vector2(sx, 0.5), 1.8, PI, TAU, 8, Color("#5A3A08"), 1.3, true)
		draw_circle(Vector2(-5.2, 2.8), 1.3, Color(1, 0.55, 0.55, 0.7))
		draw_circle(Vector2(5.2, 2.8), 1.3, Color(1, 0.55, 0.55, 0.7))
