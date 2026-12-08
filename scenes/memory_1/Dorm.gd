extends MemoryScene
## K1 · Asrama TB2 (rancangan ulang, momen 1.3–1.5). Latar: tools/paint_dorm.py.
## Bagian A (x 0–1400, sore): lobi → tangga bernada → lorong lantai tiga. Setiap anak tangga yang dipijak menyala
##   dan berbunyi satu nada; nyalakan kedelapannya untuk sampai ke lantai tiga dengan melodi utuh.
## Bagian B (x 1600–2240, malam): kamar Adwa. Menata barang dari koper (foto → rak, buku → meja, cangkir → meja),
##   teman sekamar datang, lalu kopi dingin digeser ke mejanya.

const ART := "res://art/painted/k1/"
const WHISPER_SCRIPT := preload("res://scenes/shared/MemoryWhisper.gd")
const ROOM_A := Rect2(0, 0, 1400, 360)
const ROOM_B := Rect2(1600, 0, 640, 360)
const LOBBY_Y := 320.0
const STAIR_X0 := 300.0
const STAIR_W := 34.0
const STAIR_H := 12.0
const STAIRS := 8
const CORR_X0 := STAIR_X0 + STAIR_W * STAIRS
const CORR_Y := LOBBY_Y - STAIR_H * STAIRS
const RACK_X := 780.0
const ADWA_DOOR_X := 1320.0
const B_FLOOR := 300.0
const DESK_Y := 236.0
const BED_X0 := 1676.0
const BED_X1 := 1820.0
const BED_Y := 254.0
const SHELF_Y := 206.0
## D mayor naik: D4 E4 F#4 G4 A4 B4 C#5 D5
const STAIR_NOTES := [293.66, 329.63, 369.99, 392.00, 440.00, 493.88, 554.37, 587.33]
## barang dari koper → tempatnya (urutan dikeluarkan)
const ITEMS := [
	{"tex": "photo_frame", "slot": Vector2(1752, 206), "scale": 0.42},
	{"tex": "notebook", "slot": Vector2(1890, 236), "scale": 0.42},
	{"tex": "mug", "slot": Vector2(1962, 236), "scale": 0.42},
]

@onready var world: Node2D = $World
@onready var adwa: Figure = $World/Adwa
@onready var roommate: Figure = $World/Roommate

var cup: Pushable
var cup_hint: HintGlow
var top_zone: TriggerZone
var door_zone: TriggerZone
var door_hint: HintGlow
var stair_hint: HintGlow
var suitcase_touch: Touchable
const ITEM_HINTS := [
	"Bawa bingkai foto ke rak yang bersinar: naik ke koper, lompat ke kasur, lalu ke rak",
	"Bawa buku catatan ke meja yang bersinar: naik lewat kursi",
	"Bawa cangkir ke meja, di samping buku catatan",
]
var suitcase_hint: HintGlow
var _bg_b: Sprite2D
var _step_lit: Array[bool] = []
var _step_glow: Array[Polygon2D] = []
var _stairs_done := false
var _in_room := false
var _carry: Sprite2D
var _carry_index := -1
var _placed := 0
var _slots: Array[Touchable] = []
var _slot_marks: Array[Node2D] = []
var _placed_sprites: Array[Sprite2D] = []
var _stage := ""
var _cup_steam: CPUParticles2D


func _ready() -> void:
	_build()
	_build_atmosphere()
	super._ready()
	kuning.landed.connect(_on_kuning_landed)
	if StoryRunner.is_past("memory_1", "1.3"):
		_stairs_done = true
		for i in STAIRS:
			_light_step(i, false)
	if StoryRunner.is_past("memory_1", "1.3b"):
		_go_to_room()
		if StoryRunner.is_past("memory_1", "1.3c"):
			_finish_arranging(false)
		if StoryRunner.is_past("memory_1", "1.3d"):
			_roommate_at_desk()


# ---------------------------------------------------------------- bangun

func _tex(n: String) -> Texture2D:
	return Smooth.tex(ART + n + ".png")


func _sprite(n: String, pos: Vector2, parent: Node, centered := false, sc := 0.5) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(n)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.scale = Vector2(sc, sc)
	s.centered = centered
	s.position = pos
	parent.add_child(s)
	return s


func _poly_body(points: PackedVector2Array) -> StaticBody2D:
	var b := StaticBody2D.new()
	var cp := CollisionPolygon2D.new()
	cp.polygon = points
	b.add_child(cp)
	world.add_child(b)
	return b


func _box(center: Vector2, size: Vector2, one_way := false) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.position = center
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.one_way_collision = one_way
	b.add_child(cs)
	world.add_child(b)
	return b


func _zone(center: Vector2, size: Vector2) -> TriggerZone:
	var z := TriggerZone.new()
	z.position = center
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	z.add_child(cs)
	world.add_child(z)
	return z


func _hint(parent: Node2D, pos: Vector2, radius: float) -> HintGlow:
	var h := HintGlow.new()
	h.position = pos
	h.radius = radius
	parent.add_child(h)
	return h


func _build() -> void:
	var bg_a := _sprite("dorm_a", Vector2.ZERO, world)
	world.move_child(bg_a, 0)
	_bg_b = _sprite("dorm_b", Vector2(ROOM_B.position.x, 0), world)
	world.move_child(_bg_b, 1)

	# --- Bagian A: lantai lobi + tangga + lorong (satu poligon padat)
	var pts := PackedVector2Array([Vector2(-20, LOBBY_Y), Vector2(STAIR_X0, LOBBY_Y)])
	for i in STAIRS:
		var x := STAIR_X0 + i * STAIR_W
		var y := LOBBY_Y - STAIR_H * (i + 1)
		pts.append(Vector2(x, y))
		pts.append(Vector2(x + STAIR_W, y))
	pts.append(Vector2(1420, CORR_Y))
	pts.append(Vector2(1420, 400))
	pts.append(Vector2(-20, 400))
	_poly_body(pts)
	_box(Vector2(-10, 180), Vector2(20, 400))
	_box(Vector2(1410, 180), Vector2(20, 400))
	_box(Vector2(RACK_X, CORR_Y - 13), Vector2(70, 26))        # rak sepatu

	for i in STAIRS:
		var x := STAIR_X0 + i * STAIR_W
		var y := LOBBY_Y - STAIR_H * (i + 1)
		var g := Polygon2D.new()
		g.polygon = PackedVector2Array([Vector2(x + 1, y), Vector2(x + STAIR_W - 1, y), Vector2(x + STAIR_W - 3, y + 3), Vector2(x + 3, y + 3)])
		g.color = Color(1.0, 0.85, 0.4)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		g.material = mat
		g.modulate.a = 0.0
		world.add_child(g)
		_step_glow.append(g)
		_step_lit.append(false)
	stair_hint = _hint(world, Vector2(STAIR_X0 + STAIR_W * 0.5, LOBBY_Y - STAIR_H - 4), 0.9)
	top_zone = _zone(Vector2(CORR_X0 + 40, CORR_Y - 20), Vector2(40, 40))
	door_zone = _zone(Vector2(ADWA_DOOR_X, CORR_Y - 30), Vector2(40, 60))
	door_hint = _hint(world, Vector2(ADWA_DOOR_X + 10, CORR_Y - 30), 1.2)
	var socks := Collectible.new()
	socks.id = "kaus_kaki_kuning"
	socks.position = Vector2(845, 138)
	world.add_child(socks)

	# --- Bagian B: kamar
	_box(Vector2(1920, B_FLOOR + 30), Vector2(700, 60))
	_box(Vector2(1590, 180), Vector2(20, 400))
	_box(Vector2(2250, 180), Vector2(20, 400))
	_box(Vector2((BED_X0 + BED_X1) / 2.0, BED_Y - 4), Vector2(BED_X1 - BED_X0, 8), true)   # kasur
	_box(Vector2(1750, SHELF_Y + 2), Vector2(100, 4), true)                                 # rak dinding
	_box(Vector2(2037, DESK_Y + 2), Vector2(355, 4), true)                                  # meja panjang
	_box(Vector2(1905, 270), Vector2(34, 4), true)                                          # kursi Adwa
	var sc := _sprite("suitcase_open", Vector2(1842, B_FLOOR - 33), world, false)
	sc.name = "SuitcaseOpen"
	_box(Vector2(1874, B_FLOOR - 9), Vector2(60, 18))
	suitcase_touch = Touchable.new()
	suitcase_touch.position = Vector2(1874, B_FLOOR - 30)
	suitcase_touch.radius = 22.0
	world.add_child(suitcase_touch)
	suitcase_touch.touched.connect(_on_suitcase_touched)
	suitcase_hint = _hint(world, Vector2(1874, B_FLOOR - 24), 1.0)
	for i in ITEMS.size():
		var it: Dictionary = ITEMS[i]
		var t := Touchable.new()
		t.position = it["slot"] + Vector2(0, -12)
		t.radius = 18.0
		t.enabled = false
		world.add_child(t)
		var idx := i
		t.touched.connect(func(_k): _on_slot_touched(idx))
		_slots.append(t)
		var mark := _sprite(str(it["tex"]), it["slot"], world, true, float(it["scale"]))
		mark.offset = Vector2(0, -mark.texture.get_height() * 0.5)
		mark.modulate = Color(1, 1, 1, 0.0)
		_slot_marks.append(mark)

	cup = Pushable.new()
	cup.name = "Cup"
	cup.position = Vector2(1962, DESK_Y)
	cup.push_speed = 22.0
	cup.goal_distance = 108.0
	cup.active = false
	var cs := _sprite("mug", Vector2(0, -9), cup, true, 0.42)
	cs.name = "Sprite"
	cup.wobble_node = NodePath("Sprite")
	var shp := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(14, 16)
	shp.shape = r
	shp.position = Vector2(0, -8)
	cup.add_child(shp)
	cup.visible = false
	cup.process_mode = Node.PROCESS_MODE_DISABLED
	world.add_child(cup)
	cup_hint = _hint(cup, Vector2(0, -8), 0.7)

	for n in [roommate, adwa, kuning]:
		world.move_child(n, -1)
	roommate.visible = false

	const WORLD_PROP := preload("res://scenes/shared/WorldProp.gd")
	var board := WORLD_PROP.new()
	board.prop_kind = "board"
	board.caption_text = "Papan TB2: jadwal piket lorong 3 & daftar nama penghuni baru."
	board.position = Vector2(220.0, LOBBY_Y - 40.0)
	board.float_y = -76.0
	world.add_child(board)

	var cup_prop := WORLD_PROP.new()
	cup_prop.prop_kind = "cup"
	cup_prop.caption_text = "Cangkir kopi yang belum sempat diminum hingga dingin."
	cup_prop.position = Vector2(1962.0, DESK_Y - 8.0)
	cup_prop.float_y = -62.0
	world.add_child(cup_prop)

	var lamp_prop := WORLD_PROP.new()
	lamp_prop.prop_kind = "lamp"
	lamp_prop.caption_text = "Lampu meja kecil — teman begadang Adwa malam ini."
	lamp_prop.position = Vector2(2015.0, DESK_Y - 10.0)
	lamp_prop.float_y = -64.0
	world.add_child(lamp_prop)


func _process(_delta: float) -> void:
	if _carry and kuning:
		_carry.global_position = _carry.global_position.lerp(kuning.global_position + Vector2(0, -30), 0.35)
	if _cup_steam and cup:
		_cup_steam.position = cup.global_position + Vector2(0, -16)
		_cup_steam.emitting = cup.visible and _in_room


# ---------------------------------------------------------------- 1.3 tangga bernada

func _on_kuning_landed(_impact: float) -> void:
	_check_step(true)


## Anak tangga tempat Kuning berdiri (dipanggil tiap frame fisika juga, jadi berjalan/meluncur pun terhitung).
func _check_step(play_sound: bool) -> void:
	if _stairs_done or kuning == null or not kuning.is_on_floor():
		return
	var p := kuning.global_position
	if p.x < STAIR_X0 - 4.0 or p.x >= CORR_X0:
		return
	var i := clampi(int((p.x - STAIR_X0) / STAIR_W), 0, STAIRS - 1)
	var top := LOBBY_Y - STAIR_H * (i + 1)
	if p.y < top - 10.0 or p.y > top + 10.0:
		return
	if not _step_lit[i]:
		AudioManager.piano_note(STAIR_NOTES[i], -9.0)
		AudioManager.play_sfx(Synth.step("wood", i % 3), -16.0, 0.8 + i * 0.03)
		_light_step(i, true)
		stair_hint.progress()
		Fx.burst(world, Vector2(STAIR_X0 + (i + 0.5) * STAIR_W, top), Color(1.0, 0.85, 0.45), 6)
	elif play_sound:
		AudioManager.piano_note(STAIR_NOTES[i], -12.0)


func _physics_process(_delta: float) -> void:
	_check_step(false)
	_check_arrange()


## Menata kamar tanpa tombol: menyentuh koper = mengambil barang, berdiri di tempat yang bersinar = memasangnya.
## (Tombol E tetap bisa dipakai lewat Touchable.)
func _check_arrange() -> void:
	if _stage != "arrange" or kuning == null:
		return
	var kp := kuning.global_position
	if _carry == null:
		if absf(kp.x - suitcase_touch.global_position.x) < 46.0 and kp.y > B_FLOOR - 50.0:
			_on_suitcase_touched(kuning)
	elif _carry_index >= 0:
		var sp: Vector2 = ITEMS[_carry_index]["slot"]
		if absf(kp.x - sp.x) < 26.0 and absf(kp.y - sp.y) < 14.0 and kuning.is_on_floor():
			_on_slot_touched(_carry_index)


## Sudah sampai lorong lantai tiga?
func _at_top() -> bool:
	return kuning.global_position.x > CORR_X0 + 6.0 and kuning.global_position.y < CORR_Y + 4.0


func _light_step(i: int, animate: bool) -> void:
	_step_lit[i] = true
	var g := _step_glow[i]
	if animate:
		var tw := create_tween()
		tw.tween_property(g, "modulate:a", 1.0, 0.08)
		tw.tween_property(g, "modulate:a", 0.55, 0.5)
	else:
		g.modulate.a = 0.55


func _all_lit() -> bool:
	return not (false in _step_lit)


func do_musical_stairs(_beat: Dictionary) -> void:
	if _stairs_done:
		return
	_stage = "stairs"
	stair_hint.activate()
	while not _at_top():
		if not await wait_physics_frame():
			return
	_stage = ""
	stair_hint.deactivate()
	_stairs_done = true
	Fx.celebrate(world, kuning.global_position + Vector2(0, -16))
	# melodi utuh dimainkan sekali lagi (anak tangga yang terlewat ikut menyala)
	for i in STAIRS:
		AudioManager.piano_note(STAIR_NOTES[i], -11.0)
		var g := _step_glow[i]
		var tw := create_tween()
		tw.tween_property(g, "modulate:a", 1.0, 0.06)
		tw.tween_property(g, "modulate:a", 0.55, 0.4)
		_light_step(i, true)
		await wait(0.12)
	kuning.emote("♪")


# ---------------------------------------------------------------- menuju kamar (malam)

func do_enter_room(_beat: Dictionary) -> void:
	if _in_room:
		return
	adwa.facing = -1
	_stage = "door"
	door_hint.activate()
	await door_zone.wait_enter()
	_stage = ""
	door_hint.deactivate()
	lock()
	var tw := create_tween()
	tw.tween_property(adwa, "modulate:a", 0.0, 0.4)
	var ui := get_node_or_null("StoryUI")
	var tree := get_tree()
	if tree:
		tree.create_timer(0.9).timeout.connect(_go_to_room)
	if ui and ui.has_method("show_bridge"):
		await ui.show_bridge({"text": "Malam harinya, di kamar."})
	else:
		await wait(1.0)
	unlock()


func _go_to_room() -> void:
	if _in_room or not is_inside_tree():
		return
	_in_room = true
	room = ROOM_B
	camera.set_room_limits(ROOM_B)
	kuning.global_position = Vector2(1660, 286)
	kuning.velocity = Vector2.ZERO
	camera.global_position = kuning.global_position
	camera.reset_smoothing()
	adwa.modulate.a = 1.0
	adwa.holding = ""
	adwa.global_position = Vector2(2010, B_FLOOR)
	adwa.facing = -1
	adwa.play("idle")
	AudioManager.set_ambience("birds", null, 0.0, 2.0)
	AudioManager.set_ambience("fan", "res://audio/ambience/fan.ogg", -10.0, 3.0)


# ---------------------------------------------------------------- menata kamar

func do_arrange_room(_beat: Dictionary) -> void:
	if _placed >= ITEMS.size():
		return
	_stage = "arrange"
	suitcase_hint.activate()
	while _placed < ITEMS.size():
		if not await wait_frame():
			return
	_stage = ""
	suitcase_hint.deactivate()
	await wait(0.4)
	await adwa.nod()
	kuning.emote("♪")


func _on_suitcase_touched(_k: Node) -> void:
	if _carry or _placed >= ITEMS.size():
		return
	_carry_index = _placed
	var it: Dictionary = ITEMS[_carry_index]
	_carry = _sprite(str(it["tex"]), kuning.global_position + Vector2(0, -20), world, true, float(it["scale"]))
	AudioManager.pickup_item()
	suitcase_hint.deactivate()
	task_hint(ITEM_HINTS[_carry_index])
	_slots[_carry_index].enabled = true
	var mark := _slot_marks[_carry_index]
	mark.modulate = Color(1, 0.9, 0.6, 0.0)
	var tw := create_tween().set_loops(0)
	tw.bind_node(mark)
	tw.tween_property(mark, "modulate:a", 0.45, 0.6)
	tw.tween_property(mark, "modulate:a", 0.15, 0.6)
	mark.set_meta("tween", tw)


func _on_slot_touched(i: int) -> void:
	if _carry == null or i != _carry_index:
		kuning.emote("?")
		return
	var mark := _slot_marks[i]
	var tw0: Tween = mark.get_meta("tween") if mark.has_meta("tween") else null
	if tw0:
		tw0.kill()
	mark.modulate = Color(1, 1, 1, 0)
	_slots[i].enabled = false
	var s := _carry
	_carry = null
	var target: Vector2 = mark.global_position + mark.offset * mark.scale
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "global_position", target, 0.35)
	_placed_sprites.append(s)
	AudioManager.chime(659.25 + i * 130.0)
	_placed += 1
	Fx.burst(world, target + Vector2(0, -6), Color(1.0, 0.88, 0.55), 8)
	if _placed < ITEMS.size():
		suitcase_hint.activate()
		task_hint("Bagus! Sentuh koper lagi untuk mengambil barang berikutnya")


func _finish_arranging(_animate: bool) -> void:
	_placed = ITEMS.size()
	for i in ITEMS.size():
		if i < _placed_sprites.size():
			continue
		var mark := _slot_marks[i]
		mark.modulate = Color.WHITE
	suitcase_hint.deactivate()


func _build_atmosphere() -> void:
	# Sinar sore lembut di lobi & lorong lantai 3 + debu cahaya hangat + cahaya kamar malam
	Fx.sunbeam(world, Vector2(60, 200), 68.0, 128.0, 124.0, 46.0, Color("#FFE4AC"), 0.16)
	for wx in [674.0, 864.0, 1054.0]:
		Fx.sunbeam(world, Vector2(wx, 64), 72.0, 130.0, 160.0, 52.0, Color("#FFE6B4"), 0.14)
	Fx.ambient_motes(world, Rect2(80, 40, 1280, 240), "dust", 28)
	Fx.sunbeam(world, Vector2(2015, 72), 130.0, 190.0, 170.0, 30.0, Color("#A8C4FF"), 0.10)
	Fx.ambient_motes(world, Rect2(1620, 40, 580, 220), "dust", 16)
	_cup_steam = Fx.steam_wisps(world, cup.position + Vector2(0, -16))
	_cup_steam.emitting = false

	# Bisikan Kenangan di lobi TB2, depan kamar 3.12, dan meja belajar malam (di atas tokoh/properti)
	for spec in [
		["tb2_lobby", Vector2(185, LOBBY_Y), 74.0, -142.0],
		["door_312", Vector2(1285, CORR_Y), 68.0, -108.0],
		["night_desk", Vector2(1975, B_FLOOR), 90.0, -112.0],
	]:
		var mw: Area2D = WHISPER_SCRIPT.new()
		mw.whisper_id = str(spec[0])
		mw.position = spec[1]
		mw.trigger_width = float(spec[2])
		mw.float_y = float(spec[3])
		world.add_child(mw)


# ---------------------------------------------------------------- teman sekamar datang

func do_roommate_arrives(_beat: Dictionary) -> void:
	if roommate.visible:
		return
	lock()
	AudioManager.step("tile")
	roommate.visible = true
	roommate.global_position = Vector2(1640, B_FLOOR)
	await roommate.walk_to(2150.0)
	roommate.facing = -1
	await wait(0.4)
	unlock()


func _roommate_at_desk() -> void:
	roommate.visible = true
	roommate.global_position = Vector2(2150, B_FLOOR)
	roommate.facing = -1
	roommate.play("sit")
	AudioManager.set_ambience("typing", "res://audio/ambience/typing.ogg", -14.0, 3.0)


# ---------------------------------------------------------------- 1.5 kopi dingin

func do_push_cup(_beat: Dictionary) -> void:
	_roommate_at_desk()
	roommate.facing = 1
	adwa.play("idle")
	# cangkir yang tadi ditata kini menjadi kopi dingin yang bisa didorong
	if _placed_sprites.size() >= 3:
		_placed_sprites[2].visible = false
	_slot_marks[2].visible = false
	cup.visible = true
	cup.process_mode = Node.PROCESS_MODE_INHERIT
	cup.active = true
	_stage = "cup"
	cup_hint.activate()
	cup.push_started.connect(func(): cup_hint.progress(), CONNECT_ONE_SHOT)
	if not cup.done:
		await cup.reached_goal
	_stage = ""
	cup_hint.deactivate()
	AudioManager.chime(880.0)
	roommate.facing = -1
	await wait(0.4)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(cup, "position", cup.position + Vector2(14, -4), 0.5)
	await tw.finished
	await wait(0.3)


# ---------------------------------------------------------------- uji otomatis

func debug_complete() -> void:
	match _stage:
		"stairs":
			for i in STAIRS:
				if not _step_lit[i]:
					_light_step(i, false)
			kuning.global_position = top_zone.global_position
		"door":
			kuning.global_position = door_zone.global_position
		"arrange":
			if _carry:
				_on_slot_touched(_carry_index)
			while _placed < ITEMS.size():
				_on_suitcase_touched(kuning)
				_on_slot_touched(_carry_index)
		"cup":
			cup.debug_complete()
