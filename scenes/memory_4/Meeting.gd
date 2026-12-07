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
			(lights[side] as PointLight2D).energy = 0.8


func _light(side: String) -> void:
	if _lit[side]:
		return
	_lit[side] = true
	(hints[side] as HintGlow).deactivate()
	AudioManager.chime(1046.5 if side == "L" else 1318.5)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(lights[side], "energy", 0.8, 0.8)
	kuning.emote("!")


func do_two_lamps(_beat: Dictionary) -> void:
	for side in ["L", "R"]:
		if not _lit[side]:
			(hints[side] as HintGlow).activate()
	while not (_lit["L"] and _lit["R"]):
		await get_tree().process_frame
	await wait(1.0)
	kuning.emote("♪")
	await wait(1.2)


func debug_complete() -> void:
	for side in ["L", "R"]:
		_light(side)
