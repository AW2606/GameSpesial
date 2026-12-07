extends MemoryScene
## K3 · Pulang liburan (GDD 9.3 momen 3.2; novel Bab 6). Otomatis dan singkat.
## Ibu menyambut di depan pintu; adik muncul dari balik punggungnya.

@onready var adwa: Figure = $World/Adwa
@onready var ibu: Figure = $World/Ibu
@onready var adik: Figure = $World/Adik


func _ready() -> void:
	super._ready()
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
		await get_tree().process_frame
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
	create_tween().tween_property(g, "modulate:a", 0.45, 0.8)


func do_arrive(_beat: Dictionary) -> void:
	await wait(0.8)
	await adwa.walk_to(356.0, 26.0)
	await wait(0.6)
	# Ibu menatap dari ujung kepala sampai ujung kaki
	await ibu.nod()
	await wait(0.5)
	adik.visible = true
	adik.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(adik, "modulate:a", 1.0, 0.6)
	tw.tween_property(adik, "global_position:x", 430.0, 0.9)
	await wait(0.4)


func do_go_inside(_beat: Dictionary) -> void:
	await wait(0.6)
	kuning.emote("♪")
	for n in [ibu, adik]:
		var tw := create_tween()
		tw.tween_property(n, "modulate:a", 0.0, 1.0)
	adwa.walk_to(404.0, 20.0)
	await wait(1.4)
	var tw2 := create_tween()
	tw2.tween_property(adwa, "modulate:a", 0.0, 1.0)
	await wait(1.6)


func debug_complete() -> void:
	if StoryRunner.current_beat == "3.2a":
		for t in _corner_nodes:
			t.interact(kuning)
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
