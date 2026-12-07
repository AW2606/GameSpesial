extends Node2D
## Ruang uji M1: jalan setapak senja berlapis untuk merasakan gerak Kuning.
## Tombol debug (GameConfig.DEBUG):
##   F1 info · F2 naikkan warmth (tabel GDD 7.4) · F3 uji fokus kamera · F4 emote
##   F5 muat ulang dengan transisi halaman · F6 hapus simpanan

const ROOM := Rect2(0, 0, 1600, 360)
const WARMTH_STEPS := [0.0, 0.2, 0.4, 0.55, 0.75, 1.0]
const EMOTES := ["!", "?", "♪", "…"]

@onready var kuning: Kuning = $World/Kuning
@onready var camera: CameraRig = $Camera
@onready var debug_label: Label = $UI/Debug
@onready var hint: Label = $UI/Hint
@onready var focus_point: Node2D = $World/Lamps/Lamp3

var _emote_i := 0
var _hint_gone := false


func _ready() -> void:
	camera.set_room_limits(ROOM)
	GameState.current_scene = scene_file_path
	AudioManager.set_ambience("wind", Synth.wind_loop(), -4.0, 3.0)
	AudioManager.set_ambience("crickets", Synth.cricket_loop(), -12.0, 4.0)
	debug_label.visible = false
	hint.modulate.a = 0.0
	create_tween().tween_property(hint, "modulate:a", 0.85, 1.5).set_delay(1.0)
	GameState.settings_changed.connect(_apply_motion)
	_apply_motion(GameState.settings)


func _apply_motion(s: Dictionary) -> void:
	# Kurangi gerak: lapisan latar ikut kamera (tanpa parallax), rumput depan disembunyikan.
	var reduce: bool = s.get("reduce_motion", false)
	for p in [$Clouds, $FarCity, $TreesFar, $TreesNear, $FrontGrass]:
		var par := p as Parallax2D
		if not par.has_meta("scale0"):
			par.set_meta("scale0", par.scroll_scale)
			par.set_meta("auto0", par.autoscroll)
		par.scroll_scale = Vector2.ONE if reduce else par.get_meta("scale0")
		par.autoscroll = Vector2.ZERO if reduce else par.get_meta("auto0")
	$FrontGrass.visible = not reduce


func _process(_delta: float) -> void:
	if not _hint_gone and absf(kuning.velocity.x) > 10.0:
		_hint_gone = true
		create_tween().tween_property(hint, "modulate:a", 0.0, 2.0).set_delay(2.5)
	if debug_label.visible:
		debug_label.text = "warmth %.2f   fps %d\nkuning (%d, %d)  v(%d, %d)  lantai %s\nalmost %d   simpanan: %s" % [
			GameState.warmth, Engine.get_frames_per_second(),
			kuning.global_position.x, kuning.global_position.y,
			kuning.velocity.x, kuning.velocity.y, kuning.is_on_floor(),
			GameState.almost_count, ProjectSettings.globalize_path(GameConfig.SAVE_PATH)]


func _unhandled_input(event: InputEvent) -> void:
	if not GameConfig.DEBUG or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_F1:
			debug_label.visible = not debug_label.visible
		KEY_F2:
			var next := WARMTH_STEPS[0]
			for w in WARMTH_STEPS:
				if w > GameState.warmth + 0.01:
					next = w
					break
			GameState.set_warmth(next)
			await get_tree().create_timer(1.6).timeout
			GameState.save_game()
		KEY_F3:
			await camera.focus_on(focus_point.global_position + Vector2(0, -40))
			await get_tree().create_timer(1.5).timeout
			await camera.release_focus()
		KEY_F4:
			kuning.emote(EMOTES[_emote_i])
			_emote_i = (_emote_i + 1) % EMOTES.size()
		KEY_F5:
			GameState.save_game()
			SceneRouter.reload()
		KEY_F6:
			GameState.reset_game()
