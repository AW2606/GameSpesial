extends MemoryScene
## K2 · Teka-teki titik koma (GDD 9.2 momen 2.2).
## Layar laptop menjadi panggung kecil: setiap baris kode adalah pijakan. Semua baris merah.
## Satu titik koma kecil bersembunyi (bergeser pelan, mengintip). Setelah ditangkap dan dikembalikan
## ke ujung barisnya, semua baris berubah hijau. Tidak ada kondisi gagal.

const LINE_Y0 := 318.0
const LINE_GAP := 26.0
## Kode tugas pertama (dari bawah ke atas). Baris SLOT_LINE kehilangan titik komanya.
## Polesan sebelum M7: kode bisa dibaca supaya pemain tahu apa yang sedang diperbaiki.
const CODE := [
	[0, "}"],
	[1, "return 0;"],
	[1, "printf(\"selesai\\n\");"],
	[1, "}"],
	[2, "printf(\"%d\\n\", jumlah)"],
	[2, "jumlah = jumlah + i;"],
	[1, "for (int i = 1; i <= 3; i++) {"],
	[1, "int jumlah = 0;"],
	[0, "int main() {"],
]
const COMPILER_ERROR := "error: expected ';' before '}' token"
const RUN_RESULT := "1   3   6   selesai"
const SLOT_LINE := 4
## tempat persembunyian: [baris, x]
const SPOTS := [[2, 200.0], [6, 280.0], [7, 170.0], [5, 230.0], [8, 120.0]]
const FLEES_MAX := 3
const RED := Color(1.0, 0.42, 0.48)
const GREEN := Color(0.55, 1.0, 0.65)
const KEYWORDS := ["int", "for", "return"]
const C_KEY := Color("#C9A7E8")
const C_FN := Color("#9FD0F0")
const C_STR := Color("#F6D592")
const C_NUM := Color("#F4B183")
const C_TXT := Color("#F7EEDC")

@onready var lines_root: Node2D = $World/Lines
@onready var semi: Sprite2D = $World/Semicolon
@onready var semi_area: Area2D = $World/Semicolon/Catch
@onready var slot: Sprite2D = $World/Slot
@onready var slot_zone: Area2D = $World/Slot/Zone
@onready var hint: HintGlow = $World/Semicolon/Hint

## Baris kode ada di kiri atas: kertas tujuan pindah ke kanan atas supaya tidak menutupi baris 1.
var objective_side := "right"
var _status: Label
var _line_nodes: Array[Node2D] = []
var _line_end: Array[float] = []
var _rng := RandomNumberGenerator.new()
var _spot := 0
var _flees := 0
var _moving := false
var _caught := false
var _placed := false
var _t := 0.0
var _peek_t := 0.0


func _ready() -> void:
	super._ready()
	_rng.seed = 2222
	_build_lines()
	_place_semi(0)
	var sy := LINE_Y0 - SLOT_LINE * LINE_GAP
	slot.position = Vector2(_line_end[SLOT_LINE] + 4.0, sy + 6.0)   # tepat di ujung kode, sejajar huruf
	slot_zone.position = Vector2(2.0, -12.0)                          # area sentuh tetap di atas baris, tempat Kuning berdiri
	semi_area.body_entered.connect(_on_semi_touched)
	slot_zone.body_entered.connect(_on_slot_entered)


func _build_lines() -> void:
	var font := UiFonts.mono()
	var fs := 13
	for i in CODE.size():
		var y := LINE_Y0 - i * LINE_GAP
		var x0: float = 64.0 + int(CODE[i][0]) * 26.0
		var code: String = CODE[i][1]
		var line := Node2D.new()
		line.position = Vector2(0, y)
		line.modulate = RED
		lines_root.add_child(line)
		# nomor baris kecil di talang kiri
		var num := Label.new()
		num.text = str(CODE.size() - i)
		num.add_theme_font_override("font", font)
		num.add_theme_font_size_override("font_size", 10)
		num.add_theme_color_override("font_color", Color("#6A6C99"))
		num.position = Vector2(30, 0)
		line.add_child(num)
		var rt := RichTextLabel.new()
		rt.bbcode_enabled = true
		rt.fit_content = true
		rt.scroll_active = false
		rt.autowrap_mode = TextServer.AUTOWRAP_OFF
		rt.add_theme_font_override("normal_font", font)
		rt.add_theme_font_size_override("normal_font_size", fs)
		rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rt.text = _highlight(code)
		rt.position = Vector2(x0, -1)
		rt.size = Vector2(400, 18)
		line.add_child(rt)
		var x: float = x0 + font.get_string_size(code, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		# garis bawah bergelombang merah (penanda error), terutama di baris yang salah
		var u := Line2D.new()
		u.width = 1.0
		u.default_color = Color(1, 0.4, 0.45, 0.9 if i == SLOT_LINE else 0.35)
		var pts := PackedVector2Array()
		var ux: float = x0
		var up := true
		while ux <= x:
			pts.append(Vector2(ux, 15.0 if up else 16.5))
			ux += 3.0
			up = not up
		u.points = pts
		u.name = "Squiggle"
		line.add_child(u)
		# pijakan: satu arah, bisa ditembus dari bawah
		var body := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(x - x0 + 6.0, 2)
		cs.shape = rect
		cs.one_way_collision = true
		cs.position = Vector2((x0 + x) / 2.0, 0)
		body.add_child(cs)
		line.add_child(body)
		_line_nodes.append(line)
		_line_end.append(x)
	# pesan error di bilah status bawah
	_status = Label.new()
	_status.text = COMPILER_ERROR
	_status.add_theme_font_override("font", font)
	_status.add_theme_font_size_override("font_size", 12)
	_status.add_theme_color_override("font_color", RED)
	_status.position = Vector2(-306, -9)
	$World/StatusBar.add_child(_status)


## Pewarnaan sintaks sederhana (kata kunci, fungsi, string, angka).
func _highlight(code: String) -> String:
	var out := ""
	var i := 0
	while i < code.length():
		var c := code[i]
		if c == "\"":
			var j := code.find("\"", i + 1)
			j = code.length() - 1 if j < 0 else j
			out += "[color=#%s]%s[/color]" % [C_STR.to_html(false), code.substr(i, j - i + 1)]
			i = j + 1
			continue
		if c.is_valid_identifier():
			var j := i
			while j < code.length() and (code[j].is_valid_identifier() or code[j].is_valid_int()):
				j += 1
			var word := code.substr(i, j - i)
			var col := C_TXT
			if word in KEYWORDS:
				col = C_KEY
			elif j < code.length() and code[j] == "(":
				col = C_FN
			out += "[color=#%s]%s[/color]" % [col.to_html(false), word]
			i = j
			continue
		if c.is_valid_int():
			out += "[color=#%s]%s[/color]" % [C_NUM.to_html(false), c]
		elif c == "[":
			out += "[lb]"
		else:
			out += "[color=#%s]%s[/color]" % [C_TXT.to_html(false), c]
		i += 1
	return out


func _spot_pos(i: int) -> Vector2:
	var s: Array = SPOTS[i % SPOTS.size()]
	var line: int = s[0]
	var x := minf(float(s[1]), _line_end[line] - 8.0)
	return Vector2(x, LINE_Y0 - line * LINE_GAP - 7.0)


func _place_semi(i: int) -> void:
	_spot = i
	semi.position = _spot_pos(i)


func _process(delta: float) -> void:
	_t += delta
	if _placed:
		return
	if _caught:
		var target := kuning.global_position + Vector2(0, -24)
		semi.global_position = semi.global_position.lerp(target, minf(delta * 10.0, 1.0))
		semi.frame = 1
		return
	# mengintip: sesekali mata muncul
	_peek_t -= delta
	if _peek_t <= 0.0:
		_peek_t = _rng.randf_range(0.8, 2.2)
		semi.frame = 1 if semi.frame == 0 else 0
	# bergeser pelan bila Kuning mendekat (maksimal 3 kali, lalu ia membiarkan dirinya ditemukan)
	if not _moving and _flees < FLEES_MAX and kuning.global_position.distance_to(semi.global_position) < 44.0:
		_flee()


func _flee() -> void:
	_moving = true
	_flees += 1
	semi.frame = 2
	AudioManager.play_sfx(Synth.pip(1318.5), -16.0, 1.3)
	var next := _spot_pos(_spot + 1)
	_spot += 1
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(semi, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func(): semi.position = next)
	tw.tween_property(semi, "modulate:a", 1.0, 0.6)
	await tw.finished
	semi.frame = 1
	hint.progress()
	_moving = false


func _on_semi_touched(body: Node) -> void:
	if _caught or _moving or not body.is_in_group("player"):
		return
	_catch()


func _catch() -> void:
	_caught = true
	hint.deactivate()
	AudioManager.pickup_note()
	kuning.emote("!")
	slot.visible = true


func _on_slot_entered(body: Node) -> void:
	if _caught and not _placed and body.is_in_group("player"):
		_place()


func _place() -> void:
	_placed = true
	AudioManager.haptic(30)
	Fx.micro_shake(camera, 1.8, 0.16)
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(semi, "global_position", slot.global_position + Vector2(0, -1), 0.35)
	semi.frame = 0
	slot.visible = false


func do_find_semicolon(_beat: Dictionary) -> void:
	hint.activate()
	while not _placed:
		if not await wait_frame():
			return
	await wait(0.5)
	# dua nada naik yang memuaskan, lalu semua baris menghijau satu per satu
	AudioManager.play_sfx(Synth.music_box(587.33), -6.0)
	await wait(0.18)
	AudioManager.play_sfx(Synth.music_box(880.0), -6.0)
	for i in _line_nodes.size():
		var line := _line_nodes[i]
		var tw := create_tween()
		tw.tween_property(line, "modulate", GREEN, 0.35)
		var sq := line.get_node_or_null("Squiggle")
		if sq:
			tw.parallel().tween_property(sq, "modulate:a", 0.0, 0.35)
		await wait(0.09)
	_status.text = RUN_RESULT
	_status.add_theme_color_override("font_color", GREEN)
	kuning.emote("♪")
	await wait(2.5)


func debug_complete() -> void:
	if not _caught:
		_catch()
	if not _placed:
		kuning.global_position = slot_zone.global_position
		_place()
