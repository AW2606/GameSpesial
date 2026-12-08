extends Node
## Keadaan permainan: warmth, flag, koleksi, almost_count, simpan/muat, pengaturan.
## Tidak ada koneksi jaringan (B3). Semua tersimpan lokal di user:// (IndexedDB di web).

signal warmth_changed(value: float)
signal settings_changed(settings: Dictionary)
signal collected(kind: String, id: String)

var warmth: float = 0.0
var flags: Dictionary = {}
var notes_found: Array = []      # id halaman catatan
var notes_shown: Array = []      # id halaman catatan yang sudah pernah ditampilkan teksnya di sesi/simpanan
var items_found: Array = []      # id benda kuning
var dialog_history: Array = []   # riwayat dialog/catatan untuk backlog
var almost_count: int = 0
var current_memory: String = ""
var current_beat: String = ""
var current_scene: String = ""
## Tujuan pemain yang sedang aktif (ditulis di pojok buku catatan).
var objective: String = ""
## Petunjuk singkat cara menyelesaikan tujuan (baris kecil di bawahnya).
var objective_hint: String = ""

var settings: Dictionary = GameConfig.DEFAULT_SETTINGS.duplicate(true)

## True saat transisi/momen naratif: Kuning berhenti membaca input gerak.
## Pakai lock_input()/unlock_input() (berhitung, aman bila bertumpuk).
var input_locked: bool:
	get:
		return _lock_count > 0
var _lock_count := 0

var _warmth_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	load_game()


# ---------------------------------------------------------------- warmth

func set_warmth(value: float, duration: float = 1.5) -> void:
	value = clampf(value, 0.0, 1.0)
	if _warmth_tween:
		_warmth_tween.kill()
	if duration <= 0.0:
		_apply_warmth(value)
		return
	_warmth_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_warmth_tween.tween_method(_apply_warmth, warmth, value, duration)


func _apply_warmth(v: float) -> void:
	warmth = v
	warmth_changed.emit(v)


func lock_input() -> void:
	_lock_count += 1


func unlock_input() -> void:
	_lock_count = maxi(_lock_count - 1, 0)


# ---------------------------------------------------------------- koleksi & flag

func collect(kind: String, id: String) -> void:
	var list: Array = notes_found if kind == "note" else items_found
	if id in list:
		return
	list.append(id)
	collected.emit(kind, id)
	save_game()


func set_flag(key: String, value: Variant = true) -> void:
	flags[key] = value


func get_flag(key: String, default: Variant = false) -> Variant:
	return flags.get(key, default)


func register_almost() -> void:
	almost_count += 1


func mark_note_shown(id: String) -> void:
	if id != "" and not (id in notes_shown):
		notes_shown.append(id)


func was_note_shown(id: String) -> bool:
	return id != "" and (id in notes_shown)


func mark_note_text_shown(text: String) -> void:
	var norm := text.strip_edges()
	if norm.length() < 12:
		return
	for n in StoryRunner.notes:
		var joined := "\n".join(n.get("lines", [])).strip_edges()
		if joined == "" or norm == "":
			continue
		if norm in joined or joined in norm:
			mark_note_shown(str(n.get("id", "")))


func add_history(kind: String, speaker: String, text: String) -> void:
	var clean := text.strip_edges()
	if clean == "":
		return
	if not dialog_history.is_empty():
		var last: Dictionary = dialog_history[dialog_history.size() - 1]
		if str(last.get("kind", "")) == kind and str(last.get("speaker", "")) == speaker and str(last.get("text", "")) == clean:
			return
	dialog_history.append({"kind": kind, "speaker": speaker, "text": clean})
	if dialog_history.size() > 40:
		dialog_history.pop_front()


func is_memory_unlocked(memory_id: String) -> bool:
	if get_flag("epilogue_done") or memory_id == "prologue":
		return true
	if memory_id == "memory_1" and get_flag("prologue_done"):
		return true
	if get_flag(memory_id + "_done"):
		return true
	if memory_id == current_memory or memory_id == StoryRunner.current_memory:
		return true
	var idx := StoryRunner.ORDER.find(memory_id)
	if idx > 0:
		var prev_id: String = StoryRunner.ORDER[idx - 1]
		if get_flag(prev_id + "_done"):
			return true
	return false


# ---------------------------------------------------------------- simpan / muat

func has_save() -> bool:
	return FileAccess.file_exists(GameConfig.SAVE_PATH)


func save_game() -> void:
	var data := {
		"version": GameConfig.SAVE_VERSION,
		"warmth": snappedf(warmth, 0.001),
		"flags": flags,
		"notes_found": notes_found,
		"items_found": items_found,
		"almost_count": almost_count,
		"current_memory": current_memory,
		"current_beat": current_beat,
		"current_scene": current_scene,
		"objective": objective,
		"objective_hint": objective_hint,
	}
	_write_json(GameConfig.SAVE_PATH, data)


func load_game() -> bool:
	var data = _read_json(GameConfig.SAVE_PATH)
	if typeof(data) != TYPE_DICTIONARY:
		return false
	warmth = float(data.get("warmth", 0.0))
	flags = data.get("flags", {})
	notes_found = data.get("notes_found", [])
	items_found = data.get("items_found", [])
	almost_count = int(data.get("almost_count", 0))
	current_memory = str(data.get("current_memory", ""))
	current_beat = str(data.get("current_beat", ""))
	current_scene = str(data.get("current_scene", ""))
	objective = str(data.get("objective", ""))
	objective_hint = str(data.get("objective_hint", ""))
	warmth_changed.emit(warmth)
	return true


## Mulai baru. keep_prologue: penanda Pembuka sudah ditonton tetap disimpan.
func reset_game(keep_prologue: bool = false) -> void:
	var seen: bool = flags.get("prologue_done", false)
	warmth = 0.0
	flags = {}
	if keep_prologue and seen:
		flags["prologue_done"] = true
	notes_found = []
	notes_shown = []
	items_found = []
	dialog_history.clear()
	almost_count = 0
	current_memory = ""
	current_beat = ""
	current_scene = ""
	objective = ""
	objective_hint = ""
	if keep_prologue:
		save_game()
	elif has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GameConfig.SAVE_PATH))
	warmth_changed.emit(warmth)


## Ada kemajuan yang bisa dilanjutkan (bukan sekadar selesai menonton Pembuka).
func can_continue() -> bool:
	return has_save() and current_memory != "" and current_memory != "prologue"


## Dipanggil StoryRunner di awal setiap momen (GDD 12: simpan otomatis).
func checkpoint(memory_id: String, beat_id: String) -> void:
	current_memory = memory_id
	current_beat = beat_id
	save_game()


# ---------------------------------------------------------------- pengaturan

func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	apply_settings()
	save_settings()


func apply_settings() -> void:
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if settings.get("fullscreen", false) else DisplayServer.WINDOW_MODE_WINDOWED
	# HP selalu layar penuh (immersive, diatur ScreenFit); jangan dikembalikan ke mode jendela
	if OS.get_name() != "Web" and not OS.has_feature("mobile") and DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	settings_changed.emit(settings)


func save_settings() -> void:
	_write_json(GameConfig.SETTINGS_PATH, settings)


func load_settings() -> void:
	var data = _read_json(GameConfig.SETTINGS_PATH)
	if typeof(data) == TYPE_DICTIONARY:
		for k in data.keys():
			if settings.has(k):
				settings[k] = data[k]
	call_deferred("apply_settings")


func reduce_motion() -> bool:
	return bool(settings.get("reduce_motion", false))


func text_cps() -> float:
	return GameConfig.TEXT_SPEED_CPS.get(settings.get("text_speed", "normal"), 35.0)


# ---------------------------------------------------------------- util

func _write_json(path: String, data: Variant) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_warning("Tidak bisa menulis %s (%s)" % [path, FileAccess.get_open_error()])
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	return parsed
