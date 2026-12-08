extends MemoryScene
## K4 · Rapat IGTTPB: "dua sekretaris di dua sisi ruangan" (GDD 9.4 momen 4.5; novel Bab 10).
## Layar terbelah: kiri Adwa mencatat, kanan Hasya mencatat. Kuning melompat bolak-balik
## menyalakan lampu kecil di atas kedua meja.

@onready var lights := {"L": $World/LightL, "R": $World/LightR}
@onready var zones := {"L": $World/LampZoneL, "R": $World/LampZoneR}
@onready var hints := {"L": $World/HintL, "R": $World/HintR}

var _lit := {"L": false, "R": false}


func _ready() -> void:
	super._ready()
	for side in ["L", "R"]:
		var z: TriggerZone = zones[side]
		z.kuning_entered.connect(_light.bind(side))
	if StoryRunner.is_past("memory_4", "4.5"):
		for side in ["L", "R"]:
			_lit[side] = true
			var lt := lights[side] as PointLight2D
			lt.energy = 1.45
			lt.texture_scale = 2.2


func _light(side: String) -> void:
	if _lit[side]:
		return
	_lit[side] = true
	(hints[side] as HintGlow).deactivate()
	AudioManager.chime(1046.5 if side == "L" else 1318.5)
	AudioManager.haptic(25)
	var lx := 160.0 if side == "L" else 480.0
	var lt := lights[side] as PointLight2D
	lt.texture_scale = 2.2
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(lt, "energy", 1.45, 0.7)
	# Kerucut cahaya hangat + pendar bohlam + partikel debu di atas meja
	Fx.sunbeam($World, Vector2(lx, 226.0), 24.0, 156.0, 94.0, 0.0, Color("#FFE294"), 0.30)
	var bulb := Sprite2D.new()
	bulb.texture = preload("res://art/fx/glow.png")
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	bulb.material = mat
	bulb.position = Vector2(lx, 232.0)
	bulb.scale = Vector2(0.75, 0.75)
	bulb.modulate = Color(1.0, 0.88, 0.52, 0.0)
	$World.add_child(bulb)
	create_tween().tween_property(bulb, "modulate:a", 0.72, 0.55)
	Fx.ambient_motes($World, Rect2(lx - 65.0, 215.0, 130.0, 82.0), "dust", 10)
	Fx.burst($World, Vector2(lx, 234.0), Color("#FFE28A"), 12)
	kuning.emote("!")


func do_two_lamps(_beat: Dictionary) -> void:
	for side in ["L", "R"]:
		if not _lit[side]:
			(hints[side] as HintGlow).activate()
	while not (_lit["L"] and _lit["R"]):
		if not await wait_frame():
			return
	await wait(1.0)
	kuning.emote("♪")
	await wait(1.2)


func debug_complete() -> void:
	for side in ["L", "R"]:
		_light(side)
