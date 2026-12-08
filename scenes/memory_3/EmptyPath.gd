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
	const WORLD_PROP := preload("res://scenes/shared/WorldProp.gd")
	var bench := WORLD_PROP.new()
	bench.prop_kind = "bench"
	bench.caption_text = "Angin malam di jalan setapak yang tak lagi dilewati setiap pagi."
	bench.position = Vector2(420.0, 296.0)
	bench.float_y = -76.0
	$World.add_child(bench)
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
	var echoes := [
		"Di bawah pohon ini kemarin ia melintas…",
		"Langkahnya selalu sedikit lebih cepat dariku…",
		"Jalan yang sama, tapi sunyinya berbeda.",
	]
	for idx in _traces.size():
		var n := _traces[idx]
		var d := absf(n.global_position.x - kuning.global_position.x)
		var lit := bool(n.get_meta("lit", false))
		var target := 0.9 if lit else clampf(1.0 - (d - 20.0) / 60.0, 0.0, 1.0) * 0.85
		n.modulate.a = lerpf(n.modulate.a, maxf(target, n.modulate.a * 0.995), 0.08)
		if not lit and d < 24.0:
			n.set_meta("lit", true)
			AudioManager.piano_note(AudioManager.random_pentatonic(3, 8), -14.0)
			Fx.burst($World, n.global_position + Vector2(0, -4), Color(1.0, 0.88, 0.52), 5)
			if idx % 3 == 1:
				kuning.emote("…", 1.2)
				var tree := get_tree()
				var ui := tree.get_first_node_in_group("story_ui") if tree else null
				if ui and ui.has_method("is_showing") and not ui.is_showing() and ui.has_method("toast_text"):
					ui.toast_text(echoes[idx / 3 % echoes.size()])


func do_walk_empty(_beat: Dictionary) -> void:
	await wait(1.0)
	if not is_inside_tree():
		return
	adwa.walk_to(1320.0, 28.0)
	# di tengah jalan: tidak ada siapa-siapa
	while adwa.global_position.x < EMPTY_AT and not _fast:
		if not await wait_frame():
			return
	AudioManager.set_music_layers(1)          # tinggal satu nada
	adwa.stop_walking()
	await wait(0.8)
	if not is_inside_tree():
		return
	adwa.play_once("turn")                     # setiap sosok, setiap kelompok tiga orang…
	# Bayangan kenangan samar Hasya yang selalu dinantikan Adwa di tikungan ini, lalu pudar
	var mirage := Figure.new()
	mirage.kind = "hasya"
	mirage.holding = "books"
	mirage.facing = -1
	mirage.height = adwa.height
	mirage.body_color = Color("#FFE49E")
	mirage.rim_color = Color("#FFF4D2")
	mirage.modulate = Color(1.0, 0.94, 0.78, 0.0)
	mirage.position = Vector2(adwa.global_position.x + 112.0, 300.0)
	$World.add_child(mirage)
	AudioManager.hasya_motif(-18.0)
	var mtw := create_tween().set_trans(Tween.TRANS_SINE)
	mtw.tween_property(mirage, "modulate:a", 0.34, 0.8)
	await wait(0.9)
	if not is_inside_tree():
		return
	await sapa.empty()                         # tidak ada.
	if not is_inside_tree():
		return
	Fx.burst($World, mirage.position + Vector2(0, -32), Color(1.0, 0.88, 0.58), 10)
	var mout := create_tween()
	mout.tween_property(mirage, "modulate:a", 0.0, 0.7)
	mout.tween_callback(mirage.queue_free)
	await wait(0.6)
	if not is_inside_tree():
		return
	adwa.play("idle")
	await wait(0.6)
	adwa.walk_to(1320.0, 28.0)
	exit_hint.activate()
	await exit_zone.wait_enter()
	exit_hint.deactivate()


func debug_complete() -> void:
	if adwa.global_position.x < EMPTY_AT:
		adwa.global_position.x = EMPTY_AT - 2.0
		adwa.walk_to(1320.0, 28.0)
	else:
		kuning.global_position = exit_zone.global_position
