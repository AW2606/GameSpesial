extends CanvasLayer
## Transisi antar scene dengan "membalik halaman" kertas krem (GDD 13.1).

signal transition_started(path: String)
signal transition_finished(path: String)

const PAGE_SHADER := preload("res://shaders/page_turn.gdshader")
const DEFAULT_TIME := 0.9

var busy := false
var _rect: ColorRect
var _mat: ShaderMaterial


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = PAGE_SHADER
	_mat.set_shader_parameter("paper_color", GameConfig.C_CREAM)
	_mat.set_shader_parameter("progress", 0.0)
	_rect.material = _mat
	_rect.visible = false
	add_child(_rect)


## Pindah ke scene lain. Halaman menutup (kanan→kiri), scene diganti, halaman membuka.
func goto(path: String, duration: float = DEFAULT_TIME) -> void:
	if path == "":
		return
	while busy:
		await transition_finished
	busy = true
	transition_started.emit(path)
	GameState.lock_input()
	_rect.visible = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var reduce := GameState.reduce_motion()
	_mat.set_shader_parameter("fade_only", reduce)

	await _animate(0.0, 1.0, duration * 0.5)
	AudioManager.page_flip()
	var err := get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("SceneRouter: gagal memuat " + path)
	GameState.current_scene = path
	await get_tree().process_frame
	await get_tree().process_frame
	await _animate(1.0, 2.0, duration * 0.5)

	_rect.visible = false
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.set_shader_parameter("progress", 0.0)
	GameState.unlock_input()
	busy = false
	transition_finished.emit(path)


## Tutup halaman, jalankan fn (mis. memindahkan Kuning ke ruangan lain), buka lagi.
func cover(fn: Callable, duration: float = DEFAULT_TIME) -> void:
	while busy:
		await transition_finished
	busy = true
	GameState.lock_input()
	_rect.visible = true
	_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	_mat.set_shader_parameter("fade_only", GameState.reduce_motion())
	await _animate(0.0, 1.0, duration * 0.5)
	AudioManager.page_flip()
	await fn.call()
	await get_tree().process_frame
	await _animate(1.0, 2.0, duration * 0.5)
	_rect.visible = false
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameState.unlock_input()
	busy = false
	transition_finished.emit("")


func reload(duration: float = DEFAULT_TIME) -> void:
	var cur := get_tree().current_scene
	if cur:
		await goto(cur.scene_file_path, duration)


func _animate(from: float, to: float, dur: float) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(v): _mat.set_shader_parameter("progress", v), from, to, dur)
	await tw.finished
