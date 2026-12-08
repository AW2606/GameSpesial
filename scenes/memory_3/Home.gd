extends MemoryScene
## K3 · Pulang liburan (GDD 9.3 momen 3.2; novel Bab 6). Otomatis dan singkat.
## Ibu menyambut di depan pintu; adik muncul dari balik punggungnya.

@onready var adwa: Figure = $World/Adwa
@onready var ibu: Figure = $World/Ibu
@onready var adik: Figure = $World/Adik

const CORNER_TEXTS := [
	"Pagar rumah yang catnya masih sama seperti terakhir kali berangkat.",
	"Pot melati Ibu di tepi teras — bunganya mekar lagi.",
	"Lampu teras yang selalu dinyalakan Ibu setiap kali menunggu kepulangan.",
]

var _door_zone: TriggerZone
var _door_hint: HintGlow
var _waiting_door := false


func _ready() -> void:
	super._ready()
	var fc := get_node_or_null("FarCity/Sprite") as Sprite2D
	if fc:
		fc.texture = preload("res://art/painted/k3/rumah_gadang_far.png")
		fc.scale = Vector2(0.25, 0.25)
		fc.modulate = Color(1.0, 1.0, 1.0, 0.96)
		fc.set_meta("smooth", true)
	Fx.sunbeam($World, Vector2(404, 195), 34.0, 74.0, 110.0, 0.0, Color("#FFE29C"), 0.16)
	Fx.ambient_motes($World, Rect2(30, 175, 580, 125), "fireflies", 14)
	_door_zone = TriggerZone.new()
	_door_zone.position = Vector2(404, 282)
	var dcs := CollisionShape2D.new()
	var dr := RectangleShape2D.new()
	dr.size = Vector2(36, 48)
	dcs.shape = dr
	_door_zone.add_child(dcs)
	$World.add_child(_door_zone)
	_door_hint = HintGlow.new()
	_door_hint.position = Vector2(404, 282)
	_door_hint.radius = 0.85
	$World.add_child(_door_hint)
	if StoryRunner.is_past("memory_3", "3.2"):
		adwa.global_position.x = 356.0
		adik.visible = true
		adik.global_position.x = 430.0


## Sebelum Adwa sampai: Kuning menyapa sudut-sudut rumah yang dirindukan (pagar, pot bunga, lampu teras).
const CORNERS := [Vector2(110, 290), Vector2(356, 290), Vector2(590, 290)]
var _corners_done := 0
var _corner_nodes: Array[Touchable] = []


func do_home_corners(_beat: Dictionary) -> void:
	if StoryRunner.is_past("memory_3", "3.2a"):
		return
	for i in CORNERS.size():
		var t := Touchable.new()
		t.position = CORNERS[i]
		t.radius = 20.0
		$World.add_child(t)
		var h := HintGlow.new()
		h.position = CORNERS[i] + Vector2(0, -6)
		h.radius = 1.05
		h.delay = 0.0
		h.marker = false   # sudut punya penanda sendiri (_CornerMark)
		$World.add_child(h)
		h.activate()
		var m := _CornerMark.new()
		m.position = CORNERS[i]
		m.phase = i * 0.9
		$World.add_child(m)
		t.touched.connect(func(_k):
			if t.enabled:
				m.fade()
			_light_corner(t, h, i))
		_corner_nodes.append(t)
	while _corners_done < CORNERS.size():
		if not await wait_frame():
			return
	await wait(0.5)
	kuning.emote("♪")


func _light_corner(t: Touchable, h: HintGlow, i: int) -> void:
	if not t.enabled:
		return
	t.enabled = false
	h.deactivate()
	_corners_done += 1
	AudioManager.piano_note([392.0, 493.88, 587.33][i], -8.0)
	var g := Sprite2D.new()
	g.texture = preload("res://art/fx/glow.png")
	g.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = mat
	g.position = t.position + Vector2(0, -10)
	g.modulate = Color(1.0, 0.8, 0.45, 0.0)
	g.scale = Vector2(0.9, 0.9)
	$World.add_child(g)
	create_tween().tween_property(g, "modulate:a", 0.62, 0.8)
	Fx.burst($World, t.position + Vector2(0, -14), Color("#FFE28A"), 10)
	var tree := get_tree()
	var ui := tree.get_first_node_in_group("story_ui") if tree else null
	if ui and ui.has_method("is_showing") and not ui.is_showing() and ui.has_method("toast_text"):
		ui.toast_text(CORNER_TEXTS[i % CORNER_TEXTS.size()])


func do_arrive(_beat: Dictionary) -> void:
	await wait(0.8)
	if camera:
		camera.focus_on(Vector2(385, 265), 1.12, 1.8)
	await adwa.walk_to(356.0, 28.0)
	adwa.face_target(ibu)
	ibu.face_target(adwa)
	await wait(0.5)
	# Ibu menatap dari ujung kepala sampai ujung kaki
	await ibu.nod()
	await wait(0.5)
	adik.visible = true
	adik.modulate.a = 0.0
	adik.face_target(adwa)
	Fx.burst($World, adik.global_position + Vector2(0, -18), Color("#FFE49C"), 8)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(adik, "modulate:a", 1.0, 0.6)
	tw.tween_property(adik, "global_position:x", 430.0, 0.9)
	await wait(0.5)


func do_go_inside(_beat: Dictionary) -> void:
	await wait(0.4)
	kuning.emote("♪")
	for n in [ibu, adik]:
		var tw := create_tween()
		tw.tween_property(n, "modulate:a", 0.0, 0.9)
	await adwa.walk_to(388.0, 22.0)
	adwa.face_target(kuning)
	_waiting_door = true
	objective("Masuk ke rumah bersama Adwa", "Berjalan ke pintu rumah yang hangat")
	_door_hint.activate()
	await _door_zone.wait_enter()
	_waiting_door = false
	_door_hint.deactivate()
	objective_done()
	lock()
	var tw2 := create_tween().set_parallel(true)
	tw2.tween_property(adwa, "modulate:a", 0.0, 0.9)
	tw2.tween_property(kuning, "modulate:a", 0.0, 0.9)
	# Jendela rumah menyala lebih hangat saat malam pulang kampung
	for wx in [300.0, 524.0]:
		var wg := Sprite2D.new()
		wg.texture = preload("res://art/fx/glow.png")
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		wg.material = mat
		wg.position = Vector2(wx, 155.0)
		wg.scale = Vector2(0.85, 0.85)
		wg.modulate = Color(1.0, 0.85, 0.45, 0.0)
		$World.add_child(wg)
		create_tween().tween_property(wg, "modulate:a", 0.55, 1.0)
	var tree := get_tree()
	var ui := tree.get_first_node_in_group("story_ui") if tree else null
	if ui and ui.has_method("show_caption"):
		ui.show_caption({"text": "Malam itu penuh cerita kuliah, tawa Adik, dan masakan Ibu yang paling dirindukan.", "hold": 2.4, "wait": true})
		await wait(2.8)
	else:
		await wait(1.8)
	if camera:
		camera.release_focus(1.2)
	unlock()


func debug_complete() -> void:
	if StoryRunner.current_beat == "3.2a":
		for t in _corner_nodes:
			t.interact(kuning)
		return
	if _waiting_door:
		kuning.global_position = _door_zone.global_position
		return
	if adwa.global_position.x < 350.0:
		adwa.global_position.x = 350.0


## Penanda sudut yang lebih jelas tapi tetap lembut: riak cahaya di tanah, kilau kecil naik,
## dan bintang mungil yang mengangguk di atasnya. Memudar saat sudut sudah disapa.
class _CornerMark extends Node2D:
	const C := Color(1.0, 0.8, 0.3)
	var phase := 0.0
	var _t := 0.0
	var _a := 0.0
	var _target := 1.0

	func _ready() -> void:
		z_index = 2

	func fade() -> void:
		_target = 0.0

	func _process(delta: float) -> void:
		_t += delta
		_a = move_toward(_a, _target, delta * 1.2)
		if _a <= 0.0 and _target == 0.0:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var t := _t + phase
		# riak di tanah: dua elips mengembang lalu memudar
		for k in 2:
			var u := fmod(t / 1.8 + k * 0.5, 1.0)
			var rx := 8.0 + 22.0 * u
			var col := Color(C, _a * 0.75 * (1.0 - u))
			draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.32))
			draw_arc(Vector2.ZERO, rx, 0.0, TAU, 40, col, 2.0 / 0.32 * 0.5, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# kilau kecil naik pelan
		for k in 4:
			var v := fmod(t * 0.45 + k * 0.25, 1.0)
			var x := sin(k * 2.1 + t * 1.3) * 9.0
			var p := Vector2(x, -4.0 - v * 34.0)
			draw_circle(p, 1.3, Color(C, _a * 0.7 * sin(v * PI)))
		# bintang mungil yang mengangguk
		var sy := -40.0 + sin(t * 2.6) * 2.5
		var r := 4.2 + 0.6 * sin(t * 2.6)
		var pts := PackedVector2Array()
		for k in 8:
			var ang := k * PI / 4.0 - PI / 2.0
			var rr := r if k % 2 == 0 else r * 0.38
			pts.append(Vector2(0, sy) + Vector2(cos(ang), sin(ang)) * rr)
		draw_circle(Vector2(0, sy), r * 1.6, Color(C, _a * 0.18))
		draw_colored_polygon(pts, Color(1.0, 0.86, 0.35, _a * 0.9))
