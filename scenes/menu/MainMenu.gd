extends Node2D
## Layar judul (GDD 9.0 langkah 6, 12): senja hidup, Kuning memantul di atas pilihan menu.

@onready var buttons: VBoxContainer = $UI/Buttons
@onready var btn_start: Button = $UI/Buttons/Mulai
@onready var btn_continue: Button = $UI/Buttons/Lanjutkan
@onready var btn_settings: Button = $UI/Buttons/Pengaturan
@onready var title: Label = $UI/Title
@onready var hopper: Node2D = $UI/Hopper
@onready var menu: NotebookMenu = $NotebookMenu

const STROLL := "res://scenes/epilogue/Stroll.tscn"

var _target: Button
var _hop_t := 0.0
var _x := 0.0
var _leaving := false


func _ready() -> void:
	_fit_wide()
	AudioManager.play_music_files("menu", ["res://audio/music/menu.ogg"], 1)
	AudioManager.set_ambience("wind", Synth.wind_loop(), -8.0, 3.0)
	AudioManager.clear_ambience(2.0, ["wind"])
	title.add_theme_font_override("font", UiFonts.HAND)
	var all: Array[Button] = [btn_start, btn_continue, btn_settings]
	# setelah Penutup (GDD 9.6 langkah 7): "Baca catatan" dan "Jalan-jalan"
	var finished: bool = GameState.get_flag("epilogue_done")
	if finished:
		var read := _extra_button("Baca catatan")
		read.pressed.connect(func(): menu.open("catatan"))
		var stroll := _extra_button("Jalan-jalan")
		stroll.pressed.connect(_on_stroll)
		all.append(read)
		all.append(stroll)
	for b in all:
		b.add_theme_font_override("font", UiFonts.UI)
		b.add_theme_font_size_override("font_size", 14)
		b.focus_entered.connect(_on_focus.bind(b))
		b.mouse_entered.connect(_on_hover.bind(b))
	btn_continue.disabled = finished or not (GameState.can_continue() and StoryRunner.has_beats(GameState.current_memory))
	btn_continue.visible = not btn_continue.disabled
	btn_start.pressed.connect(_on_start)
	btn_continue.pressed.connect(_on_continue)
	btn_settings.pressed.connect(func(): menu.open("pengaturan"))
	menu.closed.connect(func(): btn_settings.grab_focus())
	# judul dan menu muncul pelan
	title.modulate.a = 0.0
	buttons.modulate.a = 0.0
	hopper.modulate.a = 0.0
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(title, "modulate:a", 1.0, 2.0).set_delay(0.6)
	tw.tween_property(buttons, "modulate:a", 1.0, 1.2)
	tw.tween_property(hopper, "modulate:a", 1.0, 0.8)
	await tw.finished
	(btn_continue if not btn_continue.disabled else btn_start).grab_focus()


func _extra_button(text: String) -> Button:
	var b: Button = btn_settings.duplicate()
	b.name = text.replace(" ", "")
	b.text = text
	buttons.add_child(b)
	buttons.move_child(b, btn_settings.get_index())
	return b


func _on_stroll() -> void:
	if _leaving:
		return
	_leaving = true
	AudioManager.chime(1174.66)
	SceneRouter.goto(STROLL, 1.2)


func _on_hover(b: Button) -> void:
	if not b.disabled:
		b.grab_focus()


func _on_focus(b: Button) -> void:
	if _target != b and _target != null:
		AudioManager.pip()
	_target = b


func _process(delta: float) -> void:
	if _target == null:
		return
	# Kuning melompat kecil terus-menerus di atas kata pilihan
	var r := _target.get_global_rect()
	var goal_x := r.position.x + r.size.x / 2.0
	_x = lerpf(_x if _x != 0.0 else goal_x, goal_x, minf(delta * 8.0, 1.0))
	_hop_t += delta
	var period := 0.9
	var p := fmod(_hop_t, period) / period
	var h := 4.0 * p * (1.0 - p)                       # parabola 0..1..0
	var y := r.position.y - 2.0 - h * 9.0
	hopper.position = Vector2(_x, y)
	var body: Node2D = hopper.get_node("Body")
	if p < 0.12:
		var s := 1.0 - (0.12 - p) / 0.12 * 0.25     # gepeng sesaat setelah mendarat
		body.scale = Vector2(2.0 - s, s)
	else:
		body.scale = Vector2(0.96, 1.05)


func _on_start() -> void:
	if _leaving:
		return
	_leaving = true
	AudioManager.chime(1174.66)
	GameState.reset_game(true)
	StoryRunner.play("memory_1")


func _on_continue() -> void:
	if _leaving:
		return
	_leaving = true
	AudioManager.chime(1174.66)
	StoryRunner.play(GameState.current_memory, GameState.current_beat)


## Menu tidak punya kamera: di layar HP yang lebih lebar dari 640, tanah dipanjangkan sampai tepi kanan
## dan semua lapisan berulang diulang cukup banyak (tidak ada bagian kosong di kanan).
func _fit_wide() -> void:
	var vw := get_viewport_rect().size.x
	for c in get_children():
		if c is Parallax2D and (c as Parallax2D).repeat_size.x > 0.0:
			(c as Parallax2D).repeat_times = maxi((c as Parallax2D).repeat_times, 3)
	var ground := get_node_or_null("Ground") as TerrainPolygon
	if ground and ground.surface.size() >= 2:
		var pts := PackedVector2Array(ground.surface)
		var last := pts[pts.size() - 1]
		if last.x < vw + 20.0:
			pts.append(Vector2(vw + 40.0, last.y))
			ground.surface = pts
