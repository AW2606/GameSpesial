extends MemoryScene
## K3 · Jalan setapak yang kosong (GDD 9.3 momen 3.5; novel Bab 7–8).
## Jalan yang sama, tanpa siapa pun. [Sapa] muncul samar lalu memudar (EMPTY). Musik tinggal satu nada.

const EMPTY_AT := 720.0

@onready var adwa: Figure = $World/Adwa
@onready var exit_zone: TriggerZone = $World/Exit
@onready var exit_hint: HintGlow = $World/ExitHint
@onready var sapa: SapaButton = $SapaButton

var _fast := false


## Kemampuan K3: cahaya Kuning menerangi jejak-jejak papasan lama yang sudah memudar.
var _traces: Array[Node2D] = []


func _ready() -> void:
	super._ready()
	for i in 9:
		var x := 180.0 + i * 120.0
		var n := Node2D.new()
		n.position = Vector2(x, 300)
		for k in 2:
			var fp := Polygon2D.new()
			var pts := PackedVector2Array()
			for a in 10:
				var ang := a * TAU / 10.0
				pts.append(Vector2(cos(ang) * 3.2, sin(ang) * 1.3))
			fp.polygon = pts
			fp.position = Vector2(k * 9.0 - 4.0, -1.5 - k * 0.5)
			fp.color = Color(1.0, 0.86, 0.5)
			n.add_child(fp)
		n.modulate.a = 0.0
		$World.add_child(n)
		_traces.append(n)


func _process(_delta: float) -> void:
	if kuning == null:
		return
	for n in _traces:
		var d := absf(n.global_position.x - kuning.global_position.x)
		var target := clampf(1.0 - (d - 20.0) / 60.0, 0.0, 1.0) * 0.85
		n.modulate.a = lerpf(n.modulate.a, maxf(target, n.modulate.a * 0.995), 0.08)


func do_walk_empty(_beat: Dictionary) -> void:
	await wait(1.2)
	adwa.walk_to(1320.0, 16.0)
	# di tengah jalan: tidak ada siapa-siapa
	while adwa.global_position.x < EMPTY_AT and not _fast:
		await get_tree().process_frame
	AudioManager.set_music_layers(1)          # tinggal satu nada
	adwa.stop_walking()
	await wait(0.8)
	adwa.play_once("turn")                     # setiap sosok, setiap kelompok tiga orang…
	await wait(1.2)
	await sapa.empty()                         # tidak ada.
	await wait(0.8)
	adwa.play("idle")
	await wait(0.8)
	adwa.walk_to(1320.0, 16.0)
	exit_hint.activate()
	await exit_zone.wait_enter()
	exit_hint.deactivate()


func debug_complete() -> void:
	if adwa.global_position.x < EMPTY_AT:
		adwa.global_position.x = EMPTY_AT - 2.0
		adwa.walk_to(1320.0, 16.0)
	else:
		kuning.global_position = exit_zone.global_position
