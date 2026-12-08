extends Node
## Menjalankan "beat" dari data cerita JSON (GDD 13.2).
##
## - Beat yang punya "scene" memindahkan pemain ke res://scenes/<memory>/<Scene>.tscn bila perlu.
## - Scene mendaftarkan handler untuk tipe beat yang ia tangani ("minigame", "event", ...).
##   Handler adalah Callable(beat) dan boleh berupa coroutine (pakai await).
## - StoryUI (ada di tiap scene cerita) mendaftarkan "note", "dialog", "screen".
## - Setelah satu kenangan selesai, alur lanjut ke kenangan berikutnya (ORDER).

signal beat_started(id: String)
signal beat_finished(id: String)
signal memory_finished(memory_id: String)

const STORY_DIR := "res://data/story/"
const ORDER := ["prologue", "memory_1", "memory_2", "memory_3", "memory_4", "memory_5", "epilogue"]
const MENU_SCENE := "res://scenes/menu/MainMenu.tscn"
## Setelah kenangan ini, alur berhenti (Pembuka berakhir di layar judul; pemain menekan Mulai).
const STOP_AFTER := ["prologue"]

var _handlers: Dictionary = {}       # tipe -> Callable
var _story_cache: Dictionary = {}
var notes: Array = []                # data/notes.json
var items: Array = []                # data/items.json
var places: Dictionary = {}          # data/places.json: "memory/Scene" -> keterangan tempat/waktu
var card: ChapterCard
var running := false
var current_memory := ""
var current_beat := ""
var _session := 0                    # naik setiap run baru / stop, membatalkan coroutine lama


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	notes = _load_json("res://data/notes.json").get("notes", [])
	items = _load_json("res://data/items.json").get("items", [])
	places = _load_json("res://data/places.json").get("places", {})
	card = ChapterCard.new()
	add_child(card)
	register_handler("wait", _h_wait)
	register_handler("warmth", _h_warmth)
	register_handler("scene_change", _h_scene_change)
	register_handler("music", _h_music)
	register_handler("collect_check", func(_b): pass)


func register_handler(type: String, handler: Callable) -> void:
	_handlers[type] = handler


func unregister_handler(type: String) -> void:
	_handlers.erase(type)


func get_story(memory_id: String) -> Dictionary:
	if not _story_cache.has(memory_id):
		_story_cache[memory_id] = _load_json(STORY_DIR + memory_id + ".json")
	return _story_cache[memory_id]


func get_note(id: String) -> Dictionary:
	for n in notes:
		if n.get("id") == id:
			return n
	return {}


func get_item(id: String) -> Dictionary:
	for it in items:
		if it.get("id") == id:
			return it
	return {}


## Keterangan tempat/waktu adegan (kosong bila tidak ada).
func place_for(memory_id: String, scene_name: String) -> String:
	return str(places.get(memory_id + "/" + scene_name, ""))


func has_beats(memory_id: String) -> bool:
	return not get_story(memory_id).get("beats", []).is_empty()


## Indeks beat di dalam kenangan (untuk scene yang perlu tahu "sudah sampai mana").
func beat_index(memory_id: String, beat_id: String) -> int:
	var beats: Array = get_story(memory_id).get("beats", [])
	for i in beats.size():
		if beats[i].get("id") == beat_id:
			return i
	return -1


## True kalau beat_id sudah dilewati (dipakai scene saat melanjutkan dari simpanan).
func is_past(memory_id: String, beat_id: String) -> bool:
	if current_memory != memory_id:
		return false
	return beat_index(memory_id, current_beat) > beat_index(memory_id, beat_id)


func scene_path(memory_id: String, scene_name: String) -> String:
	return "res://scenes/%s/%s.tscn" % [memory_id, scene_name]


## Jalankan satu kenangan lalu teruskan ke berikutnya. from_beat kosong = dari awal.
func play(memory_id: String, from_beat: String = "") -> void:
	_session += 1
	var my_session := _session
	var mem := memory_id
	var from := from_beat
	while mem != "":
		if not has_beats(mem):
			# kenangan berikutnya belum dibuat (milestone berikutnya): kembali ke menu
			GameState.checkpoint(mem, "")
			SceneRouter.goto(MENU_SCENE, 1.4)
			return
		await _run_memory(mem, from, my_session)
		if my_session != _session:
			return
		if mem in STOP_AFTER:
			break
		var idx := ORDER.find(mem)
		mem = ORDER[idx + 1] if idx >= 0 and idx + 1 < ORDER.size() else ""
		from = ""
	running = false


func stop() -> void:
	_session += 1
	running = false


func _run_memory(memory_id: String, from_beat: String, session: int) -> void:
	var story := get_story(memory_id)
	var beats: Array = story.get("beats", [])
	var start := 0
	if from_beat != "":
		start = maxi(beat_index(memory_id, from_beat), 0)
	running = true
	current_memory = memory_id
	# kartu bab: hanya saat kenangan dimulai dari awal
	if start == 0 and story.has("card") and not beats.is_empty():
		await card.present(story["card"], str(story.get("title", "")))
		if session != _session:
			card.release()
			return
		var first_scene := str(beats[0].get("scene", ""))
		var cur := get_tree().current_scene
		if first_scene != "" and (cur == null or cur.name != first_scene):
			SceneRouter.transition_finished.connect(func(_p): card.release(), CONNECT_ONE_SHOT)
		else:
			card.release()
	for i in range(start, beats.size()):
		if session != _session:
			return
		await run_beat(memory_id, beats[i], session)
	if session != _session:
		return
	running = false
	var w = story.get("warmth_on_complete")
	if w != null and GameState.warmth < float(w) - 0.001:
		GameState.set_warmth(float(w))
	GameState.set_flag(memory_id + "_done")
	var idx := ORDER.find(memory_id)
	if memory_id == "prologue":
		GameState.save_game()
	elif idx >= 0 and idx + 1 < ORDER.size():
		GameState.checkpoint(ORDER[idx + 1], "")
	memory_finished.emit(memory_id)


func run_beat(memory_id: String, beat: Dictionary, session: int = _session) -> void:
	# beat bersyarat (GDD 10): hanya muncul bila pemain sudah menekan [Sapa] sekian kali
	if beat.has("if_almost_min") and GameState.almost_count < int(beat["if_almost_min"]):
		return
	if beat.has("if_note_missing") and str(beat["if_note_missing"]) in GameState.notes_found:
		return
	var id := str(beat.get("id", ""))
	var type := str(beat.get("type", ""))
	if id != "":
		current_beat = id
		GameState.checkpoint(memory_id, id)
	# pindah scene bila beat menuntut scene lain
	var scene_name := str(beat.get("scene", ""))
	if scene_name != "":
		var cur := get_tree().current_scene
		if cur == null or cur.name != scene_name:
			await SceneRouter.goto(scene_path(memory_id, scene_name))
			await get_tree().process_frame
	if session != _session:
		return
	beat_started.emit(id)
	var handler: Callable = _handlers.get(type, Callable())
	if handler.is_valid():
		await handler.call(beat)
	else:
		push_warning("StoryRunner: belum ada handler untuk tipe '%s' (beat %s)" % [type, id])
	if session != _session:
		return
	var pause := float(beat.get("pause_after", 0.0))
	if pause > 0.0:
		await get_tree().create_timer(pause).timeout
	var after = beat.get("after")
	if typeof(after) == TYPE_DICTIONARY:
		await run_beat(memory_id, after, session)
	beat_finished.emit(id)


# ---------------------------------------------------------------- handler bawaan

func _h_wait(beat: Dictionary) -> void:
	await get_tree().create_timer(float(beat.get("seconds", 1.0))).timeout


func _h_warmth(beat: Dictionary) -> void:
	var dur := float(beat.get("duration", 1.5))
	AudioManager.warm_swell()
	GameState.set_warmth(float(beat.get("value", GameState.warmth)), dur)
	await get_tree().create_timer(dur + 1.0).timeout


func _h_scene_change(beat: Dictionary) -> void:
	await SceneRouter.goto(str(beat.get("path", "")), float(beat.get("duration", SceneRouter.DEFAULT_TIME)))


func _h_music(beat: Dictionary) -> void:
	if beat.has("layers"):
		AudioManager.set_music_layers(int(beat["layers"]))
	if beat.get("stop", false):
		AudioManager.stop_music(float(beat.get("fade", 2.0)))


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("Data tidak ditemukan: " + path)
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("JSON tidak valid: " + path)
		return {}
	return parsed
