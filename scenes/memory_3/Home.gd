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
		h.radius = 0.8
		h.delay = 0.0
		$World.add_child(h)
		h.activate()
		t.touched.connect(func(_k): _light_corner(t, h, i))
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
