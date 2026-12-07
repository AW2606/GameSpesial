class_name KuningArt
extends Node2D
## Badan Kuning digambar vektor (rancangan ulang, lihat REDESAIN.md): tetesan tinta kuning yang empuk
## seperti mochi, dengan jumbai tinta melengkung di kepala, kilau di kiri atas, bayangan lembut di bawah,
## dan dua kaki mungil yang bergantian saat berjalan. Wajah digambar KuningEyes (anak node "Eyes").
## Satuan: piksel dunia; `r` = jari-jari badan. Tampak halus di 1280x720 karena digambar, bukan tekstur.

const FILL := Color("#FFD23F")
const LIGHT := Color("#FFF3B0")
const SHADE := Color("#F4AE1A")
const LINE := Color("#C9821C")
const FOOT := Color("#F0A619")

@export var r: float = 6.5:
	set(v):
		r = v
		queue_redraw()

## 0..1 fase langkah (diisi Kuning saat berjalan); -1 = berdiri diam.
var step_phase := -1.0:
	set(v):
		step_phase = v
		queue_redraw()
## Kemiringan jumbai (bergoyang mengikuti gerak).
var tuft_sway := 0.0:
	set(v):
		tuft_sway = v
		queue_redraw()


func _body_points(n: int = 40) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var t := TAU * i / n
		var x := sin(t) * r * 1.08
		var y := -cos(t) * r
		# bawah sedikit rata (duduk mantap), atas sedikit meruncing ke kanan (bekas tetesan)
		if y > 0.0:
			y *= 0.86
		else:
			y *= 1.0 + 0.08 * maxf(0.0, -cos(t))
		pts.append(Vector2(x, y))
	return pts


func _draw() -> void:
	# bayangan di tanah
	_ellipse(Vector2(0, r * 0.9), Vector2(r * 0.95, r * 0.22), Color(0.04, 0.03, 0.1, 0.22))
	# kaki mungil
	var lift_l := 0.0
	var lift_r := 0.0
	if step_phase >= 0.0:
		lift_l = maxf(0.0, sin(step_phase * TAU)) * r * 0.18
		lift_r = maxf(0.0, -sin(step_phase * TAU)) * r * 0.18
	_ellipse(Vector2(-r * 0.42, r * 0.8 - lift_l), Vector2(r * 0.26, r * 0.17), FOOT)
	_ellipse(Vector2(r * 0.42, r * 0.8 - lift_r), Vector2(r * 0.26, r * 0.17), FOOT)
	# jumbai tinta: ujung tetesan yang meruncing dan melengkung (bekas tetes dari pulpen)
	var spine := PackedVector2Array()
	var base := Vector2(r * 0.05, -r * 0.82)
	for i in 12:
		var t := i / 11.0
		var ang := -PI * 0.5 + t * (1.5 + tuft_sway * 0.5)
		var rad := r * (0.0 + 0.55 * t)
		spine.append(base + Vector2(0, -r * 0.45 * t) + Vector2(cos(ang), sin(ang)) * rad * 0.6)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in spine.size():
		var t := i / float(spine.size() - 1)
		var d := (spine[mini(i + 1, spine.size() - 1)] - spine[maxi(i - 1, 0)]).normalized()
		var n := Vector2(-d.y, d.x)
		var wdt := r * lerpf(0.34, 0.06, pow(t, 0.8))
		left.append(spine[i] + n * wdt)
		right.append(spine[i] - n * wdt)
	right.reverse()
	var tuft := left + right
	draw_colored_polygon(tuft, FILL)
	var tl := tuft.duplicate()
	tl.append(tuft[0])
	draw_polyline(left, LINE, maxf(0.5, r * 0.08), true)
	draw_polyline(right, LINE, maxf(0.5, r * 0.08), true)
	draw_circle(spine[spine.size() - 1], r * 0.07, FILL)
	# badan: warna bayangan dulu, lalu isi terang yang digeser ke atas (sisa = bulan sabit bayangan)
	var body := _body_points()
	draw_colored_polygon(body, SHADE)
	var lit := PackedVector2Array()
	for p in body:
		lit.append(p * 0.97 + Vector2(-r * 0.06, -r * 0.2))
	for poly in Geometry2D.intersect_polygons(body, lit):
		draw_colored_polygon(poly, FILL)
	# kilau kiri atas
	_ellipse(Vector2(-r * 0.42, -r * 0.5), Vector2(r * 0.3, r * 0.2), Color(LIGHT, 0.9), -0.5)
	draw_circle(Vector2(-r * 0.12, -r * 0.72), r * 0.07, Color(1, 1, 1, 0.85))
	# garis tepi halus
	var outline := body.duplicate()
	outline.append(body[0])
	draw_polyline(outline, LINE, maxf(0.6, r * 0.09), true)


func _ellipse(c: Vector2, rad: Vector2, col: Color, rot: float = 0.0) -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		pts.append(c + Vector2(cos(t) * rad.x, sin(t) * rad.y).rotated(rot))
	draw_colored_polygon(pts, col)
