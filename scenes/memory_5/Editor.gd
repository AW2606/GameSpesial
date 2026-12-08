extends MemoryScene
## K5 · Teka-teki if-else (GDD 9.5 momen 5.2 dan 5.9; novel Bab 13).
## Kode ditampilkan persis (font monospace + pewarnaan sintaks). Setiap baris adalah pijakan.
## Bagian 1: `False` bisa disentuh, tapi nilainya kembali sendiri dan muncul emote "…". Belum waktunya.
## Bagian 2: `False` bisa diubah menjadi `True` (kilau kuning), lalu [Jalankan ▶] → "Aku akan bilang."

## Kode persis dari novel Bab 13 / GDD 9.5. Jangan diubah.
const CODE := [
	"perasaan = \"ada\"",
	"berani = False",
	"",
	"if perasaan == \"ada\" and berani:",
	"    print(\"Aku akan bilang.\")",
	"else:",
	"    print(\"Aku diam saja.\")",
]
const OUT_SILENT := "Aku diam saja."
const OUT_BRAVE := "Aku akan bilang."

const X0 := 80.0
const Y0 := 84.0
const LH := 24.0               ## jarak baris ≤ 24 px: lompatan Kuning ±28 px
const FS := 15
const BOOL_LINE := 1
const BOOL_COL := 9
const KEYWORDS := ["if", "else", "and"]
const COLORS := {
	"var": Color("#F7EEDC"), "kw": Color("#C9A7E8"), "str": Color("#A8D8A0"), "fn": Color("#9FD0F0"),
	"bool": Color("#E7A46E"), "op": Color("#B8B8D0"), "ws": Color("#3A3C66"),
}

@onready var code_root: Node2D = $World/Code
@onready var run_root: Node2D = $World/Run
@onready var run_zone: TriggerZone = $World/RunZone
@onready var run_hint: HintGlow = $World/RunHint
@onready var output_root: Node2D = $World/Output

## Baris kode ada di kiri atas: kertas tujuan ditaruh di kanan atas agar kode tidak tertutup.
var objective_side := "right"

var _font: Font
var _cw := 9.0
var _bool_label: Label
var _bool_rect := Rect2()
var _bool_area: Area2D
var _bool_hint: HintGlow
var _bands: Array[ColorRect] = []
var _run_panel: Panel
var _run_style: StyleBoxFlat
var _out_label: Label
var _cursor: ColorRect
var _mode := 0                 ## 1 = bagian 1 (diam), 2 = bagian 2 (berani)
var _run_enabled := false
var _ran := false
var _changed := false
var _bouncing := false
var _t := 0.0


func _ready() -> void:
	super._ready()
	_font = UiFonts.mono()
	_cw = _w("perasaan = ") / 11.0
	_build_code()
	_build_run_button()
	_build_output()
	run_zone.kuning_entered.connect(_try_run)


# ---------------------------------------------------------------- membangun editor

func _tokens(line: String) -> Array:
	var re := RegEx.new()
	re.compile("\"[^\"]*\"|[A-Za-z_]+|\\s+|[^\\sA-Za-z_\"]+")
	var out := []
	for m in re.search_all(line):
		var s := m.get_string()
		var kind := "op"
		if s.begins_with("\""):
			kind = "str"
		elif s.strip_edges() == "":
			kind = "ws"
		elif s in KEYWORDS:
			kind = "kw"
		elif s == "True" or s == "False":
			kind = "bool"
		elif s == "print":
			kind = "fn"
		elif s.is_valid_identifier():
			kind = "var"
		out.append([s, kind])
	return out


func _build_code() -> void:
	for i in CODE.size():
		var line: String = CODE[i]
		var y := Y0 + i * LH
		# nomor baris di talang kiri
		var num := _label(str(i + 1), Color("#4E4A7E"))
		num.position = Vector2(36, y)
		code_root.add_child(num)
		# pita sorot (menyala saat baris dijalankan)
		var band := ColorRect.new()
		band.color = Color(0.97, 0.93, 0.86, 0.0)
		band.position = Vector2(64, y - 1)
		band.size = Vector2(520, LH - 2)
		code_root.add_child(band)
		_bands.append(band)
		var col := 0
		for tok in _tokens(line):
			var text: String = tok[0]
			var kind: String = tok[1]
			var x := X0 + _w(line.substr(0, col))
			if kind == "ws":
				# spasi indentasi: titik samar ala editor
				if col == 0:
					for k in text.length():
						var d := ColorRect.new()
						d.color = COLORS["ws"]
						d.size = Vector2(2, 2)
						d.position = Vector2(X0 + _w(" ".repeat(k)) + _cw / 2.0 - 1.0, y + 9)
						code_root.add_child(d)
			else:
				var lbl := _label(text, COLORS[kind])
				lbl.position = Vector2(x, y)
				code_root.add_child(lbl)
				if i == BOOL_LINE and col == BOOL_COL:
					_bool_label = lbl
					_bool_rect = Rect2(x - 3, y - 2, _w(text) + 6, LH)
			col += text.length()
		# pijakan satu arah di atas huruf baris ini (baris kosong: penanda indentasi pendek)
		var w := maxf(_w(line), 40.0) + 8.0
		if line == "":
			for k in 4:
				var d := ColorRect.new()
				d.color = COLORS["ws"]
				d.size = Vector2(2, 2)
				d.position = Vector2(X0 + k * _cw + _cw / 2.0 - 1.0, y + 9)
				code_root.add_child(d)
		var body := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(w, 2)
		cs.shape = rect
		cs.one_way_collision = true
		cs.position = Vector2(X0 - 4.0 + w / 2.0, y + 2.0)
		body.add_child(cs)
		code_root.add_child(body)
	# area sentuh untuk nilai `False`
	_bool_area = Area2D.new()
	_bool_area.collision_layer = 0
	_bool_area.collision_mask = 2
	var bcs := CollisionShape2D.new()
	var brect := RectangleShape2D.new()
	brect.size = Vector2(_bool_rect.size.x, 30)
	bcs.shape = brect
	_bool_area.position = _bool_rect.get_center() + Vector2(0, -6)
	_bool_area.add_child(bcs)
	code_root.add_child(_bool_area)
	_bool_area.body_entered.connect(_on_bool_body)
	_bool_label.pivot_offset = Vector2(_bool_rect.size.x / 2.0 - 3.0, 9)
	_bool_hint = HintGlow.new()
	_bool_hint.radius = 0.5
	_bool_hint.delay = 4.0
	_bool_hint.position = _bool_rect.get_center()
	code_root.add_child(_bool_hint)


## Lebar teks sebenarnya dalam font kode (jangan mengandalkan lebar satu huruf).
func _w(text: String) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FS).x


func _label(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _font)
	l.add_theme_font_size_override("font_size", FS)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_run_button() -> void:
	_run_panel = Panel.new()
	_run_style = StyleBoxFlat.new()
	_run_style.bg_color = Color("#3E6A55")
	_run_style.set_corner_radius_all(5)
	_run_style.border_color = Color("#8FC7A4")
	_run_style.set_border_width_all(1)
	_run_panel.add_theme_stylebox_override("panel", _run_style)
	_run_panel.size = Vector2(78, 24)      # 48 px+ di layar 2x
	_run_panel.position = Vector2(-39, -10)
	_run_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	run_root.add_child(_run_panel)
	var l := Label.new()
	l.text = "Jalankan"
	l.add_theme_font_override("font", UiFonts.UI)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", UiFonts.CREAM)
	l.position = Vector2(8, 3)
	_run_panel.add_child(l)
	var tri := Polygon2D.new()
	tri.polygon = PackedVector2Array([Vector2(0, 0), Vector2(7, 4), Vector2(0, 8)])
	tri.color = UiFonts.CREAM
	tri.position = Vector2(62, 8)
	_run_panel.add_child(tri)


func _build_output() -> void:
	var prompt := _label(">", Color("#6A6488"))
	output_root.add_child(prompt)
	_out_label = _label("", UiFonts.CREAM)
	_out_label.position = Vector2(_cw * 2.0, 0)
	output_root.add_child(_out_label)
	_cursor = ColorRect.new()
	_cursor.color = UiFonts.CREAM
	_cursor.size = Vector2(_cw * 0.6, 14)
	_cursor.position = Vector2(_cw * 2.0, 3)
	output_root.add_child(_cursor)


func _process(delta: float) -> void:
	_t += delta
	_cursor.visible = fmod(_t, 1.0) < 0.6
	var pulse := 1.0 if not _run_enabled else 1.0 + 0.08 * sin(_t * 3.0)
	run_root.modulate = Color(pulse, pulse, pulse, 1.0 if _run_enabled else 0.45)
	if _run_enabled and run_zone.inside and Input.is_action_just_pressed("action"):
		_try_run()


func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	var tap: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if not tap:
		return
	var p := get_global_mouse_position()
	if _bool_rect.grow(4).has_point(p):
		_touch_bool()
	elif Rect2(run_root.global_position + _run_panel.position, _run_panel.size).grow(6).has_point(p):
		_try_run()


# ---------------------------------------------------------------- interaksi

func _on_bool_body(b: Node) -> void:
	if b.is_in_group("player"):
		_touch_bool()


func _touch_bool() -> void:
	if _mode == 1:
		_bounce_back()
	elif _mode == 2 and not _changed:
		_change_to_true()


## Bagian 1: nilainya berubah sebentar, lalu kembali sendiri. Belum waktunya.
func _bounce_back() -> void:
	if _bouncing:
		return
	_bouncing = true
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_bool_label, "scale:y", 0.0, 0.12)
	tw.tween_callback(func(): _bool_label.text = "True")
	tw.tween_property(_bool_label, "scale:y", 1.0, 0.12)
	tw.tween_interval(0.35)
	tw.tween_property(_bool_label, "scale:y", 0.0, 0.12)
	tw.tween_callback(func(): _bool_label.text = "False")
	tw.tween_property(_bool_label, "scale:y", 1.0, 0.12)
	AudioManager.pip()
	await tw.finished
	AudioManager.code_low()
	kuning.emote("…", 1.4)
	await wait(1.4)
	_bouncing = false


## Bagian 2: kali ini nilainya benar-benar berubah, dengan kilau kuning.
func _change_to_true() -> void:
	_changed = true
	_bool_hint.deactivate()
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(_bool_label, "scale:y", 0.0, 0.14)
	tw.tween_callback(func():
		_bool_label.text = "True"
		_bool_label.add_theme_color_override("font_color", Color("#FFE27A")))
	tw.tween_property(_bool_label, "scale:y", 1.0, 0.16)
	AudioManager.chime(1318.5)
	_sparkle(_bool_rect.get_center())
	kuning.emote("!")
	await tw.finished
	_run_enabled = true
	run_hint.activate()


func _sparkle(at: Vector2) -> void:
	if GameState.reduce_motion():
		return
	var p := CPUParticles2D.new()
	p.texture = preload("res://art/fx/dot.png")
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 18
	p.lifetime = 1.1
	p.spread = 180.0
	p.initial_velocity_min = 16.0
	p.initial_velocity_max = 44.0
	p.gravity = Vector2(0, 20)
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.5
	p.color = Color(1, 0.84, 0.25, 0.75)
	p.position = at
	code_root.add_child(p)
	p.emitting = true
	var tree := get_tree()
	if tree:
		tree.create_timer(2.0).timeout.connect(func():
			if is_instance_valid(p):
				p.queue_free())


func _try_run() -> void:
	if not _run_enabled or _ran:
		return
	_ran = true
	_run_enabled = false
	run_hint.deactivate()
	var tw := create_tween()
	tw.tween_property(_run_panel, "position:y", -6.0, 0.06)
	tw.tween_property(_run_panel, "position:y", -8.0, 0.1)
	AudioManager.pip()


## Sorot baris yang dijalankan satu per satu, lalu ketik keluarannya.
func _execute(brave: bool) -> void:
	var path := [0, 1, 3, 4] if brave else [0, 1, 3, 5, 6]
	for i in path:
		var band := _bands[i]
		var tw := create_tween()
		tw.tween_property(band, "color:a", 0.12, 0.12)
		tw.tween_interval(0.22)
		tw.tween_property(band, "color:a", 0.0, 0.4)
		await wait(0.26)
	await wait(0.3)
	var text := OUT_BRAVE if brave else OUT_SILENT
	for n in text.length() + 1:
		_out_label.text = text.substr(0, n)
		_cursor.position.x = _cw * 2.0 + _w(text.substr(0, n)) + 1.0
		if n % 3 == 0:
			AudioManager.pencil()
		await wait(0.045)
	if brave:
		AudioManager.code_ok()
	else:
		AudioManager.code_low()


# ---------------------------------------------------------------- beat

func do_run_silent(_beat: Dictionary) -> void:
	_mode = 1
	_run_enabled = true
	run_hint.activate()
	while not _ran:
		if not await wait_frame():
			return
	await _execute(false)
	await wait(1.0)
	kuning.emote("…", 1.8)
	await wait(2.6)


func do_run_brave(_beat: Dictionary) -> void:
	_mode = 2
	_run_enabled = false
	_bool_hint.activate()
	while not _ran:
		if not await wait_frame():
			return
	await _execute(true)
	await wait(1.0)
	kuning.emote("♪")
	await wait(3.0)


func debug_complete() -> void:
	if _mode == 2 and not _changed:
		_change_to_true()
		return
	_run_enabled = true
	_try_run()
