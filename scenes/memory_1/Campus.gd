extends MemoryScene
## K1 · Kampus pagi (rancangan ulang): gerbang ITERA → jalan kampus → asrama TB2 dalam satu peta bersambung.
## Pemain MEMANDU Adwa: Adwa mengikuti Kuning, dan berhenti di tiap rintangan sampai Kuning membereskannya.
##   1.1  roda koper tersangkut di tepi jalan → dorong (tahan →)
##   1.2  kakak tingkat di balik gerbang (dialog)
##   papan arah terbalik → lompat & sundul papan dari bawah sampai menunjuk "TB2"
##   genangan → dorong papan kayu sampai jadi jembatan
##   pintu TB2 → selesai, masuk asrama
## Latar dilukis 2x (art/painted/k1, tools/paint_k1.py) dan dipakai dengan skala 0.5.

const ART := "res://art/painted/k1/"
const WHISPER_SCRIPT := preload("res://scenes/shared/MemoryWhisper.gd")
const GROUND_Y := 300.0
const KAKAK_X := 470.0
const SIGN_X := 1150.0
const PUDDLE_X := 1700.0
const DOOR_X := 2397.0

@onready var world: Node2D = $World
@onready var adwa: Figure = $World/Adwa
@onready var kakak: Figure = $World/Kakak

var suitcase: Pushable
var suitcase_hint: HintGlow
var sign_board: StaticBody2D
var sign_sprite: Sprite2D
var sign_hint: HintGlow
var plank: Pushable
var plank_hint: HintGlow
var door_hint: HintGlow
var _sign_state := 0
var _sign_cd := 0.0
var _think: Label
var _stage := ""
var _ripple_cd := 0.5


func _ready() -> void:
	_build_parallax()
	_build_world()
	_build_atmosphere()
	super._ready()
	if StoryRunner.is_past("memory_1", "1.1"):
		_after_suitcase()
		adwa.global_position.x = KAKAK_X - 34.0
	if StoryRunner.is_past("memory_1", "1.2c"):
		_solve_sign(false)
	if StoryRunner.is_past("memory_1", "1.2d"):
		_lay_plank(false)


# ---------------------------------------------------------------- bangun peta

func _tex(name: String) -> Texture2D:
	return Smooth.tex(ART + name + ".png")


func _sprite(name: String, pos: Vector2, parent: Node, centered := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex(name)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.scale = Vector2(0.5, 0.5)
	s.centered = centered
	s.position = pos
	parent.add_child(s)
	return s


func _build_parallax() -> void:
	var layers := [["sky", 0.0], ["clouds", 0.08], ["far", 0.22], ["mid", 0.5]]
	var i := 0
	for l: Array in layers:
		var p := Parallax2D.new()
		p.name = "P_" + str(l[0])
		p.scroll_scale = Vector2(float(l[1]), 1.0)
		if l[0] == "clouds":
			p.autoscroll = Vector2(-3.0, 0.0)
			p.repeat_size = Vector2(_tex("clouds").get_width() * 0.5, 0.0)
			p.repeat_times = 3
		add_child(p)
		move_child(p, i)
		var s := _sprite(str(l[0]), Vector2.ZERO, p)
		if l[0] == "sky":
			# langit diam di layar: lebarkan supaya menutupi layar HP yang lebih lebar dari 640
			var vw := get_viewport_rect().size.x
			s.scale.x = maxf(0.5, vw / maxf(1.0, s.texture.get_width()))
		i += 1
	var front := Parallax2D.new()
	front.name = "P_front"
	front.scroll_scale = Vector2(1.2, 1.0)
	add_child(front)
	move_child(front, world.get_index() + 1)
	_sprite("front", Vector2(0, 0), front)


func _static_box(pos: Vector2, size: Vector2, one_way := false, parent: Node = null) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.position = pos
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	cs.shape = r
	cs.one_way_collision = one_way
	b.add_child(cs)
	(parent if parent else world).add_child(b)
	return b


func _hint(parent: Node2D, pos: Vector2, radius: float) -> HintGlow:
	var h := HintGlow.new()
	h.position = pos
	h.radius = radius
	parent.add_child(h)
	return h


func _build_world() -> void:
	# tanah dilukis: lapisan dunia paling belakang
	var ground := _sprite("ground", Vector2.ZERO, world)
	world.move_child(ground, 0)
	_static_box(Vector2(1300, GROUND_Y + 30), Vector2(2800, 60))
	_static_box(Vector2(-10, 180), Vector2(20, 400))
	_static_box(Vector2(2610, 180), Vector2(20, 400))

	# koper (1.1)
	suitcase = Pushable.new()
	suitcase.name = "Suitcase"
	suitcase.position = Vector2(110, GROUND_Y)
	suitcase.push_speed = 18.0
	suitcase.stuck_time = 0.45
	suitcase.goal_distance = 14.0
	var ss := _sprite("suitcase", Vector2(0, -24), suitcase, true)
	ss.name = "Sprite"
	suitcase.wobble_node = NodePath("Sprite")
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(26, 34)
	cs.shape = r
	cs.position = Vector2(0, -17)
	suitcase.add_child(cs)
	world.add_child(suitcase)
	suitcase_hint = _hint(suitcase, Vector2(0, -22), 0.9)

	# bangku + dahan → halaman catatan (opsional)
	_sprite("bench", Vector2(830, GROUND_Y - 33), world)
	_static_box(Vector2(865, GROUND_Y - 21), Vector2(64, 4), true)
	_sprite("branch", Vector2(905, 236), world)
	_static_box(Vector2(945, 248), Vector2(66, 4), true)
	_collectible("note", "n01", Vector2(966, 226))

	# papan arah
	_sprite("sign_post", Vector2(SIGN_X - 10, GROUND_Y - 95), world)
	sign_board = _static_box(Vector2(SIGN_X, 236), Vector2(64, 18))
	sign_board.name = "SignBoard"
	sign_sprite = _sprite("sign_board_0", Vector2.ZERO, sign_board, true)
	sign_hint = _hint(sign_board, Vector2(0, 2), 1.0)

	# genangan + papan kayu
	var pud := _sprite("puddle", Vector2(PUDDLE_X - 75, GROUND_Y - 6), world)
	pud.name = "Puddle"
	plank = Pushable.new()
	plank.name = "Plank"
	plank.position = Vector2(1440, GROUND_Y)
	plank.push_speed = 34.0
	plank.goal_distance = 120.0
	var ps := _sprite("plank", Vector2(0, -6), plank, true)
	ps.name = "Sprite"
	plank.wobble_node = NodePath("Sprite")
	var pcs := CollisionShape2D.new()
	var pr := RectangleShape2D.new()
	pr.size = Vector2(108, 14)
	pcs.shape = pr
	pcs.position = Vector2(0, -7)
	plank.add_child(pcs)
	world.add_child(plank)
	plank_hint = _hint(plank, Vector2(-40, -8), 0.8)

	# petak bunga → bunga kuning (opsional)
	_sprite("flowerbed", Vector2(2150, GROUND_Y - 30), world)
	_static_box(Vector2(2195, GROUND_Y - 14), Vector2(88, 4), true)
	_collectible("item", "bunga_kuning", Vector2(2214, 236))

	door_hint = _hint(world, Vector2(DOOR_X, GROUND_Y - 24), 1.2)

	# Kuning & tokoh di atas properti
	for n in [kakak, adwa, kuning]:
		world.move_child(n, -1)

	_think = Label.new()
	_think.add_theme_font_override("font", UiFonts.HAND)
	_think.add_theme_font_size_override("font_size", 22)
	_think.add_theme_color_override("font_color", Color("#3C3456"))
	_think.add_theme_color_override("font_outline_color", Color("#FFF6E8"))
	_think.add_theme_constant_override("outline_size", 6)
	_think.position = Vector2(-6, -adwa.height - 34)
	_think.modulate.a = 0.0
	adwa.add_child(_think)


func _collectible(kind: String, id: String, pos: Vector2) -> void:
	var c := Collectible.new()
	c.kind = kind
	c.id = id
	c.position = pos
	world.add_child(c)


func _build_atmosphere() -> void:
	# Sinar pagi lembut di gerbang & lobi TB2, debu embun & daun gugur, serta bisikan kenangan
	Fx.sunbeam(world, Vector2(360, 0), 110.0, 240.0, GROUND_Y + 12.0, 75.0, Color("#FFE8B8"), 0.13)
	Fx.sunbeam(world, Vector2(2405, 40), 76.0, 150.0, GROUND_Y - 35.0, 35.0, Color("#FFE4AA"), 0.15)
	Fx.ambient_motes(world, Rect2(0, 40, 2600, 240), "dew", 42)
	Fx.ambient_motes(world, Rect2(120, 20, 2360, 160), "leaves", 18)

	for spec in [["gate_banner", 525.0, 60.0], ["embung_a", 760.0, 88.0]]:
		var mw: Area2D = WHISPER_SCRIPT.new()
		mw.whisper_id = str(spec[0])
		mw.trigger_width = float(spec[2])
		mw.position = Vector2(float(spec[1]), GROUND_Y)
		mw.float_y = -116.0
		world.add_child(mw)

	const WORLD_PROP := preload("res://scenes/shared/WorldProp.gd")
	var bench := WORLD_PROP.new()
	bench.prop_kind = "bench"
	bench.caption_text = "Air Embung A beriak pelan; angin pagi membawa bau rumput basah."
	bench.position = Vector2(980.0, GROUND_Y - 12.0)
	bench.float_y = -76.0
	world.add_child(bench)

	var board := WORLD_PROP.new()
	board.prop_kind = "board"
	board.caption_text = "Papan info ITERA: \"Selamat datang mahasiswa baru · GKU 1 ke kanan, TB2 lurus terus.\""
	board.position = Vector2(1780.0, GROUND_Y - 18.0)
	board.float_y = -82.0
	world.add_child(board)


## Adwa "berpikir": tanda kecil di atas kepala (tanpa kata baru).
func _adwa_think(text: String, hold := 1.6) -> void:
	_think.text = text
	var tw := create_tween()
	tw.tween_property(_think, "modulate:a", 1.0, 0.2)
	tw.tween_interval(hold)
	tw.tween_property(_think, "modulate:a", 0.0, 0.4)


func _process(delta: float) -> void:
	_sign_cd -= delta
	_ripple_cd -= delta
	if _ripple_cd <= 0.0:
		_ripple_cd = 1.65
		Fx.ripple(world, Vector2(randf_range(680.0, 845.0), GROUND_Y - 22.0))
		if not plank.done:
			Fx.ripple(world, Vector2(PUDDLE_X + randf_range(-34.0, 34.0), GROUND_Y + 2.0))
	if _stage == "sign" and _sign_cd <= 0.0 and kuning and kuning.velocity.y <= 0.0:
		for i in kuning.get_slide_collision_count():
			var c := kuning.get_slide_collision(i)
			if c.get_collider() == sign_board and c.get_normal().y > 0.5:
				_bump_sign()
				break


# ---------------------------------------------------------------- 1.1 koper

func do_push_suitcase(_beat: Dictionary) -> void:
	if suitcase.done:
		return
	_stage = "suitcase"
	adwa.facing = -1
	suitcase_hint.activate()
	suitcase.push_started.connect(func(): suitcase_hint.progress(), CONNECT_ONE_SHOT)
	await suitcase.reached_goal
	_stage = ""
	suitcase_hint.deactivate()
	AudioManager.step("asphalt")
	await wait(0.4)
	await adwa.nod()
	kuning.emote("♪")
	_after_suitcase()
	adwa.facing = 1
	AudioManager.set_music_layers(2)
	await adwa.walk_to(KAKAK_X - 34.0)


func _after_suitcase() -> void:
	suitcase.done = true
	suitcase.visible = false
	suitcase.process_mode = Node.PROCESS_MODE_DISABLED
	adwa.holding = "suitcase"
	adwa.queue_redraw()


# ---------------------------------------------------------------- jalan kampus

## Setelah sapaan kakak tingkat: Adwa mengikuti Kuning sampai papan arah.
func do_campus_walk(_beat: Dictionary) -> void:
	kakak.play("wave")
	await wait(0.6)
	kakak.play("idle")
	if _sign_state < 2:
		adwa.follow_max_x = SIGN_X - 46.0
	elif not plank.done:
		adwa.follow_max_x = PUDDLE_X - 100.0
	else:
		adwa.follow_max_x = DOOR_X - 10.0
	adwa.follow(kuning, 34.0)


## Papan arah terbalik: Adwa bingung. Sundul papan dari bawah sampai menunjuk TB2.
func do_signpost(_beat: Dictionary) -> void:
	if _sign_state >= 2:
		return
	adwa.follow(kuning, 34.0)
	adwa.follow_max_x = SIGN_X - 46.0
	_stage = "sign"
	task_hint("Papan arahnya terbalik! Lompat ({lompat}) di bawahnya dan sundul sampai menunjuk TB2")
	sign_hint.activate()
	_think_when_near(SIGN_X - 60.0, "?")
	while _sign_state < 2:
		if not await wait_frame():
			return
	_stage = ""
	sign_hint.deactivate()
	await wait(0.4)
	if not is_inside_tree():
		return
	await adwa.nod()
	if not is_inside_tree():
		return
	_adwa_think("!", 1.0)
	adwa.follow_max_x = PUDDLE_X - 100.0


## Begitu Adwa sampai di rintangan (dan rintangannya belum beres), tunjukkan kebingungannya.
func _think_when_near(x: float, mark: String) -> void:
	var st := _stage
	while _stage == st and is_inside_tree() and adwa.global_position.x < x:
		if not await wait_frame():
			return
	if _stage == st and is_inside_tree():
		_adwa_think(mark, 2.0)


func _bump_sign() -> void:
	_sign_cd = 0.45
	sign_hint.progress()
	AudioManager.pup()
	AudioManager.haptic(25)
	Fx.micro_shake(camera, 2.2, 0.16)
	_sign_state += 1
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(sign_sprite, "scale:x", 0.0, 0.1)
	tw.tween_callback(func(): sign_sprite.texture = _tex("sign_board_%d" % mini(_sign_state, 2)))
	tw.tween_property(sign_sprite, "scale:x", 0.5, 0.18)
	tw.parallel().tween_property(sign_sprite, "position:y", -4.0, 0.08)
	tw.tween_property(sign_sprite, "position:y", 0.0, 0.12)
	Fx.burst(world, Vector2(SIGN_X, 232.0), Color(1.0, 0.88, 0.48), 8)
	if _sign_state >= 2:
		AudioManager.chime(1046.5)
		kuning.emote("♪")


func _solve_sign(_animate: bool) -> void:
	_sign_state = 2
	sign_sprite.texture = _tex("sign_board_2")


## Genangan: Adwa tidak mau sepatunya basah. Dorong papan kayu sampai menutup genangan.
func do_puddle(_beat: Dictionary) -> void:
	if plank.done:
		return
	adwa.follow(kuning, 34.0)
	adwa.follow_max_x = PUDDLE_X - 100.0
	_stage = "puddle"
	task_hint("Dorong papan kayu ke genangan agar Adwa bisa lewat")
	_think_when_near(PUDDLE_X - 130.0, "...")
	plank_hint.activate()
	plank.push_started.connect(func(): plank_hint.progress(), CONNECT_ONE_SHOT)
	await plank.reached_goal
	_stage = ""
	plank_hint.deactivate()
	_lay_plank(true)
	await wait(0.7)
	await adwa.nod()
	adwa.follow_max_x = DOOR_X - 10.0


func _lay_plank(animate: bool) -> void:
	plank.done = true
	for c in plank.get_children():
		if c is CollisionShape2D:
			(c as CollisionShape2D).set_deferred("disabled", true)
	var target := Vector2(PUDDLE_X, GROUND_Y + 2)
	if animate:
		AudioManager.step("wood")
		var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(plank, "position", target, 0.6)
		await tw.finished
		Fx.splash(world, target + Vector2(-20, -2))
		Fx.splash(world, target + Vector2(22, -2))
		AudioManager.pup()
	else:
		plank.position = target


## Pintu TB2: Kuning menunggu di depan pintu, Adwa menyusul lalu masuk.
func do_reach_tb2(_beat: Dictionary) -> void:
	adwa.follow(kuning, 34.0)
	adwa.follow_max_x = DOOR_X - 10.0
	_stage = "door"
	task_hint("Berdiri di depan pintu TB2 dan tunggu Adwa menyusul")
	door_hint.activate()
	while not (kuning.global_position.x > DOOR_X - 40.0 and adwa.global_position.x > DOOR_X - 90.0):
		if not await wait_frame():
			return
	_stage = ""
	door_hint.deactivate()
	adwa.stop_follow()
	await adwa.walk_to(DOOR_X)
	var tw := create_tween()
	tw.tween_property(adwa, "modulate:a", 0.0, 0.5)
	await tw.finished


# ---------------------------------------------------------------- uji otomatis

func debug_complete() -> void:
	match _stage:
		"suitcase":
			suitcase.debug_complete()
		"sign":
			kuning.global_position = Vector2(SIGN_X - 20, GROUND_Y - 12)
			adwa.global_position.x = SIGN_X - 60.0
			while _sign_state < 2:
				_bump_sign()
		"puddle":
			plank.debug_complete()
		"door":
			kuning.global_position = Vector2(DOOR_X - 20, GROUND_Y - 12)
			adwa.global_position.x = DOOR_X - 60.0
		_:
			if kuning:
				kuning.global_position.x += 200.0
				adwa.global_position.x = kuning.global_position.x - 40.0
