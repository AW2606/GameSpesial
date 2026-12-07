extends Node
## Uji jalan otomatis (jalankan dengan argumen:  -- --autotest).
## Pembuka → layar judul → Mulai → Kenangan 1–5 → Penutup → kembali ke layar judul.
## [Sapa] ditekan di papasan pertama (uji ALMOST), dibiarkan di papasan kedua sambil Kuning menyemangati (uji FADE).
## Menekan "lanjut" setiap kali ada teks, menyelesaikan tujuan tiap scene lewat debug_skip(),
## menyimpan tangkapan layar setiap beat ke user://autotest/, lalu memeriksa simpanan.

const SKIP_AFTER := 7.0      ## detik menunggu sebelum menyelesaikan tujuan (biar tiap scene sempat terlihat)
const TIME_LIMIT := 2400.0

var _dir := "user://autotest/"
var _t := 0.0
var _last_beat := ""
var _beat_t := 0.0
var _last_scene := ""
var _scene_t := 0.0
var _adv_cd := 0.0
var _skip_cd := 0.0
var _menu_visits := 0
var _pressed_start := false
var _shot_queue: Array = []
var _finished := false
var _rain_moved := false
var _sapa_pressed := false
var _cheer_cd := 0.0
var _sapa_state := 0
var _from_memory := ""
var _sapa_final := false
var _preshot := false
var _preshot_card := false
var _note_shot := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(_dir)
	for f in DirAccess.get_files_at(_dir):
		DirAccess.remove_absolute(_dir + f)
	GameState.reset_game()
	# opsional:  -- --autotest --from=memory_1:1.3   (mulai dari beat tertentu)
	# opsional:  --collect-all   (anggap semua benda kuning sudah ditemukan; untuk melihat toples & grup kuning)
	var collect_all := "--collect-all" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="):
			if collect_all:
				for it in StoryRunner.items:
					GameState.items_found.append(it["id"])
			var p := a.substr(7).split(":")
			_from_memory = p[0]
			GameState.set_flag("prologue_done", true)
			GameState.save_game()
			_pressed_start = true
			_menu_visits = 1
			_log("mulai dari " + a.substr(7))
			StoryRunner.play(p[0], p[1] if p.size() > 1 else "")
			return
	GameState.save_game()
	_log("mulai dari Pembuka")
	StoryRunner.play("prologue")


func _log(msg: String) -> void:
	print("AUTOTEST [%6.1f] %s" % [_t, msg])


func _shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var path := _dir + "%03d_%s.png" % [int(_t), label.replace(".", "_")]
	img.save_png(path)


func _process(delta: float) -> void:
	if _finished:
		return
	_t += delta
	_beat_t += delta
	_scene_t += delta
	_adv_cd -= delta
	_skip_cd -= delta
	if _t > TIME_LIMIT:
		_log("GAGAL: batas waktu, beat=%s scene=%s" % [GameState.current_beat, _scene_name()])
		_finish()
		return

	# Godot tidak menggambar saat jendela diminimalkan: pulihkan supaya tangkapan layar tetap jalan
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MINIMIZED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		_log("jendela dipulihkan dari minimize")
	for q in _shot_queue.duplicate():
		if _t >= q[0]:
			_shot_queue.erase(q)
			_shot(q[1])

	var scene := get_tree().current_scene
	var sname := _scene_name()
	if sname != _last_scene:
		_last_scene = sname
		_scene_t = 0.0
		_log("scene → " + sname)
		_shot_queue.append([_t + 2.2, "scene_" + sname])
		if sname == "MainMenu":
			_menu_visits += 1
			if _pressed_start:
				_shot_queue.append([_t + 4.0, "menu_akhir"])
				get_tree().create_timer(4.5).timeout.connect(_finish)

	var beat := "%s:%s" % [GameState.current_memory, GameState.current_beat]
	if beat != _last_beat:
		_last_beat = beat
		_beat_t = 0.0
		_preshot = false
		_log("beat %s  warmth=%.2f" % [beat, GameState.warmth])
		_shot_queue.append([_t + 1.4, "beat_" + GameState.current_beat])

	# kartu bab (di atas menu atau adegan terakhir): ketuk untuk lanjut
	if StoryRunner.card.showing and not SceneRouter.busy:
		if not _preshot_card:
			_preshot_card = true
			_adv_cd = 4.5
			_shot_queue.append([_t + 4.0, "kartu_" + GameState.current_memory])
		elif _adv_cd <= 0.0:
			_adv_cd = 2.5
			_tap("advance")
		return
	_preshot_card = false

	if scene == null or SceneRouter.busy:
		return

	if sname == "MainMenu":
		if not _pressed_start and _scene_t > 4.0:
			_pressed_start = true
			_log("tekan Mulai")
			scene.call("_on_start")
		return

	var ui := get_tree().get_first_node_in_group("story_ui")
	# teks tampil (atau adegan terkunci yang menunggu ketukan, mis. tulisan pulpen di Pembuka)
	if ui and ui.get("_note_root") and ui._note_root.visible and _note_shot != _last_beat:
		_note_shot = _last_beat
		_adv_cd = maxf(_adv_cd, 2.4)
		_shot_queue.append([_t + 2.0, "catatan_" + GameState.current_beat])
	if (ui and ui.is_showing()) or GameState.input_locked:
		if _adv_cd <= 0.0:
			_adv_cd = 0.8
			var ev := InputEventAction.new()
			ev.action = "advance"
			ev.pressed = true
			Input.parse_input_event(ev)
			var up := InputEventAction.new()
			up.action = "advance"
			up.pressed = false
			Input.parse_input_event(up)
		return

	# [Sapa]
	var sapa := get_tree().get_first_node_in_group("sapa_button")
	if sapa and sapa.state != _sapa_state:
		_sapa_state = sapa.state
		_shot_queue.append([_t + 0.9, "%s_sapa%d" % [sname, _sapa_state]])
	# K5.10: [Sapa] terang penuh (TRUE) — kali ini ditekan
	if sapa and sname == "FinalPath" and sapa.state == SapaButton.State.TRUE and not _sapa_final:
		_sapa_final = true
		_log("tekan [Sapa] (TRUE)")
		_tap("sapa")
	if sapa and sapa.is_ready_state():
		if sname == "Path" and not _sapa_pressed:
			_sapa_pressed = true
			_log("tekan [Sapa]")
			_tap("sapa")
		elif sname == "Garden":
			_cheer_cd -= delta
			var k2 := scene.get_node_or_null("World/Kuning")
			var adwa := scene.get_node_or_null("World/Adwa")
			if k2 and adwa and _cheer_cd <= 0.0:
				_cheer_cd = 0.7
				if absf(k2.global_position.x - adwa.global_position.x) > 40.0:
					k2.global_position.x = adwa.global_position.x - 24.0
				_tap("action")
				_log("  semangat: boost=%.2f" % sapa.boost)

	# hujan: gerakkan Kuning bolak-balik sebentar supaya ada tetes yang tertangkap
	if sname == "RainMinigame":
		var k := scene.get_node_or_null("World/Kuning")
		if k and _beat_t < SKIP_AFTER + 6.0:
			var drops: Node = scene.get_node("World/Drops")
			var tx := 320.0
			for d in drops.get_children():
				tx = d.global_position.x
				break
			Input.action_release("move_left")
			Input.action_release("move_right")
			if absf(tx - k.global_position.x) > 6.0:
				Input.action_press("move_right" if tx > k.global_position.x else "move_left")
			_rain_moved = true
			if _beat_t < SKIP_AFTER + 6.0:
				return
		elif _rain_moved:
			_rain_moved = false
			Input.action_release("move_left")
			Input.action_release("move_right")

	if GameState.input_locked:
		return
	# satu tangkapan layar tepat sebelum tujuan diselesaikan (menunjukkan keadaan tengah adegan)
	if not _preshot and _beat_t > SKIP_AFTER - 0.5:
		_preshot = true
		_shot_queue.append([_t, "pre_" + GameState.current_beat])
	if _beat_t > SKIP_AFTER and _skip_cd <= 0.0 and scene.has_method("debug_skip"):
		_skip_cd = 3.0
		_log("debug_skip di " + sname + (" (sapa=%d)" % sapa.state if sapa else ""))
		scene.call("debug_skip")


func _tap(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	get_tree().create_timer(0.12).timeout.connect(func():
		var up := InputEventAction.new()
		up.action = action
		up.pressed = false
		Input.parse_input_event(up))


func _scene_name() -> String:
	var s := get_tree().current_scene
	return s.name if s else ""


func _finish() -> void:
	if _finished:
		return
	_finished = true
	Input.action_release("move_left")
	Input.action_release("move_right")
	var expect := 0.2
	for m in [["memory_2", 0.4], ["memory_3", 0.55], ["memory_4", 0.75], ["memory_5", 1.0]]:
		if GameState.get_flag(m[0] + "_done"):
			expect = m[1]
	_log("warmth=%.2f (harus %.2f)  almost_count=%d" % [GameState.warmth, expect, GameState.almost_count])
	_log("flags=%s" % str(GameState.flags))
	_log("notes=%s items=%s" % [str(GameState.notes_found), str(GameState.items_found)])
	_log("save=" + FileAccess.get_file_as_string(GameConfig.SAVE_PATH).replace("\n", " "))
	var must := (_from_memory if _from_memory != "" else "memory_1") + "_done"
	var ok: bool = absf(GameState.warmth - expect) < 0.01 and GameState.get_flag(must) and _menu_visits >= 2
	if GameState.get_flag("memory_5_done"):
		ok = ok and GameState.get_flag("epilogue_done")
	_log("HASIL: " + ("LULUS" if ok else "GAGAL"))
	await get_tree().create_timer(0.5).timeout
	get_tree().quit()
