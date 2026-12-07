extends Node
## Uji main sungguhan (tanpa debug_skip): bot menekan tombol seperti pemain (jalan, lompat, dorong, sentuh)
## lalu mencatat kapan tiap tujuan muncul dan tercentang. Gagal bila sebuah tujuan macet.
##   Godot --path . -- --playtest                          K1 saja
##   Godot --path . -- --playtest --all                    K1 → Penutup
##   Godot --path . -- --playtest --from=memory_3:3.0      mulai dari beat tertentu (sampai akhir kenangan itu)
##   tambah  --mobile   → bot memakai TOMBOL SENTUH di layar (menguji versi HP), bukan keyboard.

const STAGE_LIMIT := 150.0
const QUIET_LIMIT := 200.0
const TIME_LIMIT := 4000.0

var _t := 0.0
var _obj := ""
var _obj_t := 0.0
var _adv_cd := 0.0
var _act_cd := 0.0
var _jump_t := 0.0
var _stuck_t := 0.0
var _last_x := 0.0
var _results: Array = []
var _done := false
var _last_scene := ""
var _shots := 0
var _start_mem := ""
var _all := false
var _mobile := false
var _back := false        ## --back: tekan tombol Back HP berkala (uji menu tidak membekukan game)
var _back_next := 3.0
var _held := {}            ## aksi → sedang ditahan
var _sapa_cd := 0.0
var _shot_keys := {}
var _sent := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.time_scale = 2.0
	var d := "user://playtest/"
	DirAccess.make_dir_recursive_absolute(d)
	for f in DirAccess.get_files_at(d):
		DirAccess.remove_absolute(d + f)
	GameState.reset_game()
	GameState.set_flag("prologue_done", true)
	var args := OS.get_cmdline_user_args()
	_all = "--all" in args
	_mobile = "--mobile" in args
	_back = "--back" in args
	var mem := "memory_1"
	var from := "1.0"
	for a in args:
		if a.begins_with("--from="):
			var p := a.substr(7).split(":")
			mem = p[0]
			from = p[1] if p.size() > 1 else ""
	_start_mem = mem
	_log("mulai %s:%s  %s" % [mem, from, "(SENTUH / mobile)" if _mobile else "(keyboard)"])
	StoryRunner.play(mem, from)


func _log(msg: String) -> void:
	print("PLAYTEST [%6.1f] %s" % [_t, msg])


func _scene() -> Node:
	return get_tree().current_scene


# ---------------------------------------------------------------- input (keyboard atau tombol sentuh)

const TOUCH_INDEX := {"move_left": 1, "move_right": 2, "action": 3}


func _canvas_to_window(p: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * p


func _hold(action: String, on: bool) -> void:
	# game bisa melepas semua tombol saat adegan terkunci: samakan dengan keadaan sebenarnya
	var settled := Engine.get_process_frames() - int(_sent.get(action, 0)) < 3
	if bool(_held.get(action, false)) == on and (settled or Input.is_action_pressed(action) == on):
		return
	_sent[action] = Engine.get_process_frames()
	_held[action] = on
	if not _mobile:
		# lewat antrean input (seperti keyboard sungguhan), jadi "just_pressed" terbaca di semua tempat
		var ka := InputEventAction.new()
		ka.action = action
		ka.pressed = on
		Input.parse_input_event(ka)
		return
	# versi HP: sentuh tombol di layar (autoload Controls)
	var pos: Vector2 = Controls.button_pos({"move_left": "left", "move_right": "right", "action": "jump"}[action])
	var ev := InputEventScreenTouch.new()
	ev.index = int(TOUCH_INDEX[action])
	ev.position = _canvas_to_window(pos)
	ev.pressed = on
	Input.parse_input_event(ev)


func _release_all() -> void:
	_hold("move_left", false)
	_hold("move_right", false)


func _tap(action: String) -> void:
	if _mobile and action == "advance":
		_tap_at(Vector2(320, 180))
		return
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)


func _tap_at(canvas_pos: Vector2) -> void:
	for on in [true, false]:
		var ev := InputEventScreenTouch.new()
		ev.index = 7
		ev.position = _canvas_to_window(canvas_pos)
		ev.pressed = on
		Input.parse_input_event(ev)


func _jump() -> void:
	if _jump_t > 0.0:
		return
	_hold("action", true)
	_jump_t = 0.32


## Diam lalu tekan aksi (menyentuh Touchable).
func _interact(k: CharacterBody2D) -> void:
	_release_all()
	if _act_cd <= 0.0 and absf(k.velocity.x) < 10.0 and k.is_on_floor():
		_act_cd = 0.6
		_jump()


## Jalan ke x; lompat bila targetnya lebih tinggi atau Kuning tersangkut.
func _go(k: CharacterBody2D, tx: float, ty: float = INF, tol: float = 5.0, hop: bool = true) -> bool:
	var dx := tx - k.global_position.x
	var want_r := dx > tol
	var want_l := dx < -tol
	_hold("move_right", want_r)
	_hold("move_left", want_l)
	var higher := ty != INF and ty < k.global_position.y - 8.0
	if higher and absf(dx) < 46.0 and k.is_on_floor():
		_jump()
	# lompatan kedua di udara (K2 ke atas) bila targetnya masih jauh di atas
	if higher and not k.is_on_floor() and k.velocity.y > -20.0 and ty < k.global_position.y - 18.0 \
			and k.has_method("can_double_jump") and k.can_double_jump() and _jump_t <= 0.0:
		_jump()
	if hop and absf(dx) > tol and k.is_on_floor() and absf(k.global_position.x - _last_x) < 0.05:
		_stuck_t += get_process_delta_time()
		if _stuck_t > 0.35:
			_stuck_t = 0.0
			_jump()
	else:
		_stuck_t = 0.0
	_last_x = k.global_position.x
	return absf(dx) <= tol and (ty == INF or absf(k.global_position.y - ty) < 8.0)


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	if _done:
		return
	if _back and _t >= _back_next:
		_back_next = _t + 2.3
		var m := get_tree().get_first_node_in_group("notebook_menu")
		var card_on: bool = StoryRunner.card != null and StoryRunner.card.showing
		get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
		_log("Back  kartu=%s  menu=%s  jeda=%s" % [card_on, m.is_open if m else "-", get_tree().paused])
		if m and m.is_open:
			# tutup lagi dengan Back berikutnya
			_back_next = _t + 0.6
	_t += delta
	_obj_t += delta
	_adv_cd -= delta
	_act_cd -= delta
	_sapa_cd -= delta
	if _jump_t > 0.0:
		_jump_t -= delta
		if _jump_t <= 0.0:
			_hold("action", false)
	if _t > TIME_LIMIT:
		_fail("batas waktu total")
		return

	if GameState.objective != _obj:
		if _obj != "":
			_results.append([GameState.current_memory, _obj, _obj_t])
			_log("✔ SELESAI  \"%s\"  (%.1f dtk)" % [_obj, _obj_t])
		_obj = GameState.objective
		_obj_t = 0.0
		if _obj != "":
			_log("▶ TUJUAN   \"%s\"  — petunjuk: %s" % [_obj, Controls.fmt(GameState.objective_hint)])
	elif (_obj != "" and _obj_t > STAGE_LIMIT) or _obj_t > QUIET_LIMIT:
		_fail("tujuan \"%s\" tidak selesai" % _obj)
		return

	var sc := _scene()
	if sc == null or SceneRouter.busy:
		return
	var sname := str(sc.name)
	if sname != _last_scene:
		_last_scene = sname
		_log("scene → " + sname)
	if GameState.current_memory == _start_mem:
		set_meta("seen", true)
	if has_meta("seen"):
		var left := GameState.current_memory != _start_mem
		if sname == "MainMenu" or (left and not _all):
			_finish()
			return

	# kartu bab / teks / adegan terkunci: ketuk untuk lanjut
	var ui := get_tree().get_first_node_in_group("story_ui")
	if (ui and ui.is_showing()) or GameState.input_locked or (StoryRunner.card and StoryRunner.card.showing):
		_release_all()
		if _adv_cd <= 0.0:
			_adv_cd = 0.6
			_tap("advance")
		return

	var k := sc.get_node_or_null("World/Kuning") as CharacterBody2D
	if k == null:
		_release_all()
		return
	if _sapa(sc, k, sname):
		return
	var stage := str(sc.get("_stage")) if "_stage" in sc else ""
	match sname:
		"Campus":
			_campus(sc, k, stage)
		"Dorm":
			_dorm(sc, k, stage)
		"RainMinigame":
			_rain(sc, k)
		"CodeStage":
			_codestage(sc, k)
		_:
			_generic(sc, k)
	var key := sname + "_" + (stage if stage != "" else _obj.left(12).replace(" ", "_"))
	if (stage != "" or _obj != "") and not _shot_keys.has(key):
		_shot_keys[key] = true
		get_tree().create_timer(1.5).timeout.connect(_shot.bind(key))


func _shot(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("user://playtest/")
	_shots += 1
	img.save_png("user://playtest/%02d_%s.png" % [_shots, label.validate_filename()])


# ---------------------------------------------------------------- [Sapa]

## Tekan [Sapa] saat siap. Di Taman (K2.7) semangati dulu dengan melompat di dekat Adwa.
func _sapa(sc: Node, k: CharacterBody2D, sname: String) -> bool:
	var sapa := get_tree().get_first_node_in_group("sapa_button")
	if sapa == null:
		return false
	var ready: bool = sapa.state == SapaButton.State.READY or sapa.state == SapaButton.State.TRUE
	if not ready:
		return false
	var adwa := sc.get_node_or_null("World/Adwa") as Node2D
	if sname == "Garden" and adwa and float(sapa.get("boost")) < 0.9:
		if _go(k, adwa.global_position.x - 22.0, INF, 10.0) and k.is_on_floor():
			_jump()
		return true
	if _sapa_cd <= 0.0:
		_sapa_cd = 1.0
		_log("  tekan [Sapa] (%s)" % sname)
		if _mobile:
			var cap: Control = sapa.get("_capsule")
			_tap_at(cap.get_global_rect().get_center())
		else:
			_tap("sapa")
	_release_all()
	return true


# ---------------------------------------------------------------- umum: ikuti kilau petunjuk / benda sentuh

func _generic(sc: Node, k: CharacterBody2D) -> void:
	# 1) benda yang harus disentuh (kawanan simbol/kunang-kunang, catatan tempel, barang pindahan)
	var tgt := _nearest(k, _touch_targets(sc))
	if tgt != Vector2.INF:
		_go(k, tgt.x, tgt.y, 3.0)
		return
	# 2) benda yang harus didorong
	for p in _all_of(sc, "Pushable"):
		var pu := p as Pushable
		if pu.active and not pu.done and pu.is_visible_in_tree():
			var side := pu.global_position.x - pu.direction * 26.0
			var on_level := absf(k.global_position.y - pu.global_position.y) < 10.0
			if not on_level or signf(pu.global_position.x - k.global_position.x) != float(pu.direction):
				_go(k, side, pu.global_position.y, 4.0)
			else:
				_go(k, pu.global_position.x + pu.direction * 400.0, INF, 4.0, false)
			return
	# 3) kilau petunjuk yang aktif (pintu, layar laptop, meja, lampu, tombol Jalankan, False…)
	var hints: Array[Vector2] = []
	for h in _all_of(sc, "HintGlow"):
		if bool(h.get("_active")) and (h as Node2D).is_visible_in_tree():
			hints.append((h as Node2D).global_position)
	var hp := _nearest(k, hints)
	if hp != Vector2.INF:
		if _go(k, hp.x, hp.y, 6.0) or (absf(hp.x - k.global_position.x) < 8.0 and hp.y >= k.global_position.y - 12.0):
			_interact(k)
		return
	# 4) tombol di layar (mis. [Bagikan] di ponsel): klik / ketuk
	for b in _all_of_type(sc, "Button"):
		var btn := b as Button
		if btn.is_visible_in_tree() and not btn.disabled:
			_release_all()
			if _act_cd <= 0.0:
				_act_cd = 1.0
				_log("  %s tombol \"%s\"" % ["ketuk" if _mobile else "klik", btn.text])
				_click_at(btn.get_global_rect().get_center())
			return
	# 5) tidak ada apa-apa: berjalan di dekat Adwa (jalan bersama / barisan)
	var adwa := sc.get_node_or_null("World/Adwa") as Node2D
	if adwa and _obj != "":
		_go(k, adwa.global_position.x + 26.0, INF, 12.0)
	elif _obj != "":
		_go(k, k.global_position.x + 200.0, INF, 4.0)   # terus ke kanan
	else:
		_release_all()


func _touch_targets(sc: Node) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for sw in _all_of(sc, "CatchSwarm"):
		for c in sw.get_children():
			if c is Node2D and not c.get_meta("taken", false) and (c as Node2D).modulate.a > 0.5:
				out.append((c as Node2D).global_position)
	if "_notes" in sc:
		for n in sc.get("_notes"):
			if is_instance_valid(n) and not (n as Node).get_meta("stuck", false):
				out.append((n as Node2D).global_position)
	if "_areas" in sc and str(sc.name) == "Packing":
		for a in sc.get("_areas"):
			if not (a as Node).get_meta("packed", false):
				out.append((a as Node2D).global_position)
	return out


func _nearest(k: Node2D, pts: Array[Vector2]) -> Vector2:
	var best := Vector2.INF
	var bd := INF
	for p in pts:
		var d := absf(p.x - k.global_position.x) + absf(p.y - k.global_position.y) * 0.5
		if d < bd:
			bd = d
			best = p
	return best


func _all_of_type(root: Node, cls: String) -> Array[Node]:
	var out: Array[Node] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.is_class(cls):
			out.append(n)
		stack.append_array(n.get_children())
	return out


func _click_at(canvas_pos: Vector2) -> void:
	if _mobile:
		_tap_at(canvas_pos)
		return
	var wp := _canvas_to_window(canvas_pos)
	var mv := InputEventMouseMotion.new()
	mv.position = wp
	Input.parse_input_event(mv)
	for on in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = wp
		ev.pressed = on
		Input.parse_input_event(ev)


func _all_of(root: Node, cls: String) -> Array[Node]:
	var out: Array[Node] = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		var scr := n.get_script() as Script
		if scr and scr.get_global_name() == cls:
			out.append(n)
		stack.append_array(n.get_children())
	return out


# ---------------------------------------------------------------- khusus K1

func _campus(sc: Node, k: CharacterBody2D, stage: String) -> void:
	match stage:
		"suitcase", "puddle":
			_go(k, 99999.0, INF, 5.0, false)
		"sign":
			var b: Node2D = sc.get("sign_board")
			if _go(k, b.global_position.x, INF, 8.0) and k.is_on_floor():
				_jump()
		"door":
			_go(k, 2397.0 - 20.0)
		_:
			_release_all()


func _dorm(sc: Node, k: CharacterBody2D, stage: String) -> void:
	match stage:
		"stairs":
			_go(k, 572.0 + 60.0, 224.0)
		"door":
			_go(k, 1320.0)
		"arrange":
			var carry: Variant = sc.get("_carry")
			if carry == null:
				if k.global_position.y < 270.0:
					_go(k, 1836.0, INF, 4.0, false)     # turun dulu dari rak/meja
				else:
					_go(k, 1874.0)
			else:
				var idx: int = sc.get("_carry_index")
				var slot: Vector2 = [Vector2(1752, 206), Vector2(1890, 236), Vector2(1962, 236)][idx]
				_climb_to(k, slot)
		"cup":
			var cup: Node2D = sc.get("cup")
			var on_desk := absf(k.global_position.y - 236.0) < 6.0
			if k.global_position.y < 230.0:
				_go(k, cup.global_position.x - 30.0, INF, 4.0, false)     # turun dari atas cangkir
			elif not on_desk or k.global_position.x > cup.global_position.x:
				_climb_to(k, Vector2(cup.global_position.x - 24.0, 236.0))
			else:
				_go(k, 99999.0, INF, 5.0, false)
		_:
			_release_all()


## Naik ke rak (lewat koper lalu kasur) atau meja (lewat kursi) di kamar Adwa.
func _climb_to(k: CharacterBody2D, target: Vector2) -> void:
	var ky := k.global_position.y
	if target.y <= 210.0 and ky > 286.0:
		_go(k, 1874.0, 282.0)
	elif target.y <= 210.0 and ky > 250.0:
		_go(k, 1790.0, 246.0)
	elif target.y > 210.0 and target.y < 240.0 and ky > 272.0:
		_go(k, 1905.0, 270.0)
	else:
		_go(k, target.x, target.y, 6.0)


func _rain(sc: Node, k: CharacterBody2D) -> void:
	var drops: Node = sc.get_node("World/Drops")
	var tx := k.global_position.x
	var close := false
	for d in drops.get_children():
		tx = (d as Node2D).global_position.x
		close = (d as Node2D).global_position.y > k.global_position.y - 90.0
		break
	_go(k, tx, INF, 4.0)
	if close and absf(tx - k.global_position.x) < 14.0:
		_jump()


# ---------------------------------------------------------------- K2 titik koma

func _codestage(sc: Node, k: CharacterBody2D) -> void:
	if bool(sc.get("_placed")):
		_release_all()
		return
	var target: Node2D = sc.get("slot") if bool(sc.get("_caught")) else sc.get("semi")
	# baris kode = pijakan satu arah: [x0, x1, y]
	var code: Array = sc.get("CODE")
	var ends: Array = sc.get("_line_end")
	var rows: Array = []
	for i in code.size():
		rows.append([64.0 + int(code[i][0]) * 26.0, float(ends[i]), 318.0 - i * 26.0])
	_climb_rows(k, target.global_position + Vector2(0, 7), rows)


## Memanjat/menuruni deretan pijakan satu arah menuju titik p.
func _climb_rows(k: CharacterBody2D, p: Vector2, rows: Array) -> void:
	var ky := k.global_position.y
	var cur := -1
	for i in rows.size():
		if absf(ky - float(rows[i][2])) < 5.0:
			cur = i
	var tgt := 0
	var best := INF
	for i in rows.size():
		var d := absf(p.y - float(rows[i][2]))
		if d < best:
			best = d
			tgt = i
	if not k.is_on_floor():
		_go(k, p.x, p.y, 3.0, false)
		return
	if cur == tgt:
		_go(k, p.x, INF, 3.0)
	elif tgt > cur:
		var nxt := cur + 1
		var r: Array = rows[nxt]
		var x := clampf(p.x, float(r[0]) + 6.0, float(r[1]) - 6.0)
		if cur >= 0:
			var rc: Array = rows[cur]
			x = clampf(x, float(rc[0]) + 2.0, float(rc[1]) - 2.0)
		if absf(k.global_position.x - x) < 6.0:
			_release_all()
			_jump()
		else:
			_go(k, x, INF, 4.0, false)
	else:
		# turun: berjalan keluar dari ujung baris yang lebih dekat ke target
		var rc2: Array = rows[cur]
		var out_x := float(rc2[1]) + 14.0 if p.x > (float(rc2[0]) + float(rc2[1])) / 2.0 else float(rc2[0]) - 14.0
		_go(k, out_x, INF, 2.0, false)


# ---------------------------------------------------------------- hasil

func _fail(why: String) -> void:
	var sc := _scene()
	var k := sc.get_node_or_null("World/Kuning") as Node2D if sc else null
	_log("GAGAL: %s  beat=%s ui=%s locked=%s scene=%s stage=%s kuning=%s" % [why, GameState.current_beat, str(get_tree().get_first_node_in_group("story_ui").is_showing()) if get_tree().get_first_node_in_group("story_ui") else "-", GameState.input_locked, sc.name if sc else "-",
			str(sc.get("_stage")) if sc and "_stage" in sc else "-", str(k.global_position) if k else "-"])
	_shot("GAGAL")
	_done = true
	_release_all()
	get_tree().create_timer(1.0).timeout.connect(func(): get_tree().quit(1))


func _finish() -> void:
	_done = true
	_release_all()
	_log("SELESAI: %d tujuan tercentang" % _results.size())
	for r in _results:
		_log("   ✔ %-9s %-50s %.1f dtk" % [r[0], r[1], r[2]])
	get_tree().create_timer(1.0).timeout.connect(func(): get_tree().quit(0))
