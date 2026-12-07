extends MemoryScene
## K4 · Lingkaran evaluasi (GDD 9.4 momen 4.2; novel Bab 9).
## Kamera lebar. Siluet Hasya di seberang lingkaran. Tema Hasya, 2 nada. [Sapa] hanya berkilau samar
## (ia jauh di seberang, bukan momen papasan), lalu memudar.

@onready var sapa: SapaButton = $SapaButton
@onready var adwa: Figure = $World/Adwa


const CX := 320.0
const FAR_X := [132.0, 178.0, 224.0, 270.0, 368.0, 414.0, 460.0, 506.0, 548.0]   # F0..F3, Hasya, F5..F8
const NEAR := {"N0": 104.0, "N1": 164.0, "Adwa": 222.0, "Leader": 320.0, "N3": 416.0, "N4": 478.0, "N5": 538.0}


func _ready() -> void:
	_arrange_circle()
	super._ready()


## Susun angkatan sebagai lingkaran sungguhan: hamparan rumput oval sebagai pijakan,
## barisan seberang berdiri di tepi jauh oval (lebih kecil = lebih jauh), barisan depan di tepi dekat.
func _arrange_circle() -> void:
	var world := $World
	var lawn := Polygon2D.new()
	var rim := Polygon2D.new()
	var pts := PackedVector2Array()
	var pts_rim := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		pts.append(Vector2(CX + 262.0 * cos(a), 292.0 + 11.0 * sin(a)))
		pts_rim.append(Vector2(CX + 270.0 * cos(a), 292.5 + 13.0 * sin(a)))
	rim.polygon = pts_rim
	rim.color = Color(0.13, 0.13, 0.22, 0.55)
	lawn.polygon = pts
	lawn.color = Color(0.36, 0.42, 0.40, 0.55)
	world.add_child(rim)
	world.add_child(lawn)
	var ground := world.get_node_or_null("Ground")
	var after: int = ground.get_index() + 1 if ground else 0
	world.move_child(rim, after)
	world.move_child(lawn, after + 1)
	var far := world.get_node("FarSide") as Node2D
	far.position = Vector2.ZERO
	far.scale = Vector2.ONE
	var i := 0
	for f in far.get_children():
		if not (f is Node2D) or i >= FAR_X.size():
			continue
		var x: float = FAR_X[i]
		var d := clampf((x - CX) / 240.0, -1.0, 1.0)
		(f as Node2D).position = Vector2(x, 283.0 + 6.0 * d * d)
		var s := 0.72 + 0.1 * d * d
		(f as Node2D).scale = Vector2(s, s)
		i += 1
	for n in NEAR:
		var fig := world.get_node_or_null(n) as Node2D
		if fig:
			var d := clampf((float(NEAR[n]) - CX) / 240.0, -1.0, 1.0)
			fig.position = Vector2(float(NEAR[n]), 300.0 - 2.0 * d * d)
			fig.scale = Vector2.ONE * (1.0 - 0.06 * d * d)


func do_evaluation(_beat: Dictionary) -> void:
	await wait(1.6)
	lock()
	await camera.focus_on(Vector2(320, 200), 1.0, 2.4)   # kamera lebar: seluruh lingkaran dalam satu bingkai
	await wait(1.0)
	AudioManager.duck_music(-8.0, 2.0)
	await wait(0.6)
	AudioManager.hasya_motif()
	sapa.glimmer()
	await wait(3.0)
	unlock()


func do_circle_end(_beat: Dictionary) -> void:
	await sapa.fade()
	AudioManager.duck_music(0.0, 3.0)
	camera.release_focus(2.4)
	await wait(2.0)
