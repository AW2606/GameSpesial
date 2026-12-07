extends MemoryScene
## K4 · Di dalam laptop yang dipinjam (GDD 9.4 momen 4.6). Montase ±15 detik:
## dokumen SOP diketik rapi baris demi baris (tanpa teks terbaca), suara ketikan lembut.
## Baris yang selesai menjadi pijakan kecil. Ikon laptop di HUD Adwa hilang.

const LINE_Y0 := 44.0
const LINE_GAP := 13.0
const LINES := 19
const X0 := 160.0
const X1 := 480.0

@onready var lines_root: Node2D = $World/Lines
@onready var cursor: ColorRect = $World/Cursor
@onready var page_spot: Node2D = $World/PageSpot

var _rng := RandomNumberGenerator.new()
var _fast := false
var _t := 0.0


func _ready() -> void:
	super._ready()
	_rng.seed = 4646
	cursor.position = Vector2(X0, LINE_Y0 - 6.0)


func _process(delta: float) -> void:
	_t += delta
	cursor.visible = fmod(_t, 1.0) < 0.6


func do_sop_montage(_beat: Dictionary) -> void:
	var hud := get_tree().get_first_node_in_group("laptop_hud")
	if hud and not GameState.get_flag("laptop_lent", false):
		hud.set_lent(true)
	await wait(1.2)
	var per_line := 14.0 / LINES
	for i in LINES:
		var y := LINE_Y0 + i * LINE_GAP
		var heading := i == 0 or i == 6 or i == 13
		var indent := 0.0 if heading else (12.0 if _rng.randf() < 0.3 else 0.0)
		var x := X0 + indent
		var end := X1 - (_rng.randf_range(0, 120) if not heading else 170.0)
		var line := Node2D.new()
		lines_root.add_child(line)
		while x < end:
			var w := _rng.randf_range(8, 26)
			w = minf(w, end - x)
			var r := ColorRect.new()
			r.color = Color("#2A2440") if heading else Color("#5C5A86")
			r.position = Vector2(x, y - (3.0 if heading else 2.0))
			r.size = Vector2(w, 3.0 if heading else 2.0)
			line.add_child(r)
			x += w + 4.0
			cursor.position = Vector2(x, y - 6.0)
			if not _fast:
				await wait(per_line / 6.0)
		# baris yang selesai menjadi pijakan
		var body := StaticBody2D.new()
		var cs := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(end - X0 - indent, 2)
		cs.shape = rect
		cs.one_way_collision = true
		cs.position = Vector2((X0 + indent + end) / 2.0, y - 2.0)
		body.add_child(cs)
		line.add_child(body)
	cursor.position = Vector2(X0, LINE_Y0 + LINES * LINE_GAP - 6.0)
	AudioManager.set_ambience("typing", null, 0.0, 2.0)
	await wait(1.0)
	kuning.emote("♪")
	if not "n09" in GameState.notes_found:
		var c := Collectible.new()
		c.kind = "note"
		c.id = "n09"
		c.position = page_spot.position
		$World.add_child(c)
	await wait(1.5)


func do_leave_laptop(_beat: Dictionary) -> void:
	await wait(1.5)


func debug_complete() -> void:
	_fast = true
