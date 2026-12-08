class_name MemoryScene
extends Node2D
## Dasar untuk setiap scene kenangan.
## - Beat bertipe "event"/"minigame" diteruskan ke method do_<nama>(beat) di scene ini.
## - Mengatur musik, suasana latar, dan batas kamera.
## - Kalau scene dibuka langsung (F6 di editor), cerita dimulai dari beat pertama scene ini.

@export var memory_id: String = "memory_1"
@export var room: Rect2 = Rect2(0, 0, 640, 360)
@export var music_key: String = ""
@export var music_paths: PackedStringArray = []
@export var music_layers: int = 1
## nama → [path, volume_db]
@export var ambience: Dictionary = {}
## Butir cahaya halus yang melayang di udara (AmbientMotes). Mati otomatis di panggung kode/ponsel.
@export var ambient_motes: bool = true

@onready var kuning: Kuning = get_node_or_null("World/Kuning")
@onready var camera: CameraRig = get_node_or_null("Camera")


func _ready() -> void:
	StoryRunner.register_handler("event", _dispatch)
	StoryRunner.register_handler("minigame", _dispatch)
	StoryRunner.register_handler("sapa", _dispatch)
	if camera:
		# layar laptop/ponsel & adegan penutup tersusun seperti antarmuka: jangan diperbesar (bisa terpotong)
		if str(name) in ["CodeStage", "Editor", "Laptop", "Phone", "Letter", "Ending"]:
			camera.fill_narrow_room = false
		camera.set_room_limits(room)
		if ambient_motes and not (str(name) in ["CodeStage", "Editor", "Laptop", "Phone"]):
			var sky := find_child("ParallaxSky", true, false)
			var pal := int(sky.get("palette")) if sky else 1
			var motes := AmbientMotes.new()
			camera.add_child(motes)
			motes.setup(pal)
	AudioManager.duck_music(0.0, 1.0)
	if music_key != "":
		AudioManager.play_music_files(music_key, Array(music_paths), music_layers)
	var keep := []
	for k in ambience.keys():
		var a: Array = ambience[k]
		AudioManager.set_ambience(k, a[0], float(a[1]) if a.size() > 1 else 0.0, 2.5)
		keep.append(k)
	AudioManager.clear_ambience(2.5, keep)
	if not StoryRunner.running and not SceneRouter.busy:
		call_deferred("_standalone")


func _standalone() -> void:
	# Dibuka langsung dari editor: mulai dari beat pertama yang memakai scene ini.
	if StoryRunner.running:
		return
	for b in StoryRunner.get_story(memory_id).get("beats", []):
		if b.get("scene", "") == name:
			StoryRunner.play(memory_id, b.get("id"))
			return


func _dispatch(beat: Dictionary) -> void:
	var m := "do_" + str(beat.get("do", ""))
	if has_method(m):
		await call(m, beat)
	else:
		push_warning("%s: tidak ada %s()" % [name, m])


## Tujuan yang muncul dari kode scene (tepat saat tugasnya aktif), lengkap dengan petunjuknya.
func objective(text: String, hint_text: String = "") -> void:
	var tree := get_tree()
	if tree == null:
		return
	var ui := tree.get_first_node_in_group("story_ui")
	if ui and ui.has_method("set_objective"):
		ui.set_objective(text, true, hint_text)


func objective_done() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var ui := tree.get_first_node_in_group("story_ui")
	if ui and ui.has_method("complete_objective") and GameState.objective != "":
		ui.complete_objective()


## Ganti baris petunjuk di bawah tujuan (tahap tugas berganti).
func task_hint(text: String) -> void:
	var tree := get_tree()
	if tree == null:
		return
	var ui := tree.get_first_node_in_group("story_ui")
	if ui and ui.has_method("set_hint"):
		ui.set_hint(text)


## Kunci gerak Kuning selama adegan otomatis.
func lock() -> void:
	GameState.lock_input()


func unlock() -> void:
	GameState.unlock_input()


func wait(seconds: float) -> void:
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		return
	await tree.create_timer(seconds).timeout


func wait_frame() -> bool:
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		return false
	await tree.process_frame
	return is_inside_tree()


func wait_physics_frame() -> bool:
	var tree := get_tree()
	if tree == null or not is_inside_tree():
		return false
	await tree.physics_frame
	return is_inside_tree()


func _unhandled_input(event: InputEvent) -> void:
	if GameConfig.DEBUG and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
		debug_skip()


## F8 (debug) / uji otomatis: selesaikan tujuan yang sedang aktif di scene ini.
func debug_skip() -> void:
	if has_method("debug_complete"):
		call("debug_complete")
	else:
		var tree := get_tree()
		if tree:
			tree.call_group("objective", "debug_complete")
