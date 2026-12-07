class_name KuningEyes
extends Node2D
## Wajah Kuning (rancangan ulang): dua mata besar berkilau, pipi merona, dan mulut mungil.
## Ekspresi: "normal" | "happy" (^ ^) | "surprised" (mata bulat, mulut o) | "sad" | "sleepy".
## Arah lirik lewat `look`, kedip otomatis. Ukuran mengikuti `r` (jari-jari badan, sama dengan KuningArt).

const EYE := Color("#2A1A2E")
const CHEEK := Color(1.0, 0.52, 0.5, 0.55)
const MOUTH := Color("#7A3A2A")

@export var r: float = 6.5:
	set(v):
		r = v
		queue_redraw()

var look := Vector2.ZERO:
	set(v):
		look = v
		queue_redraw()
var sleepy := false:
	set(v):
		sleepy = v
		queue_redraw()
var expression := "normal":
	set(v):
		expression = v
		queue_redraw()

var _blink := false
var _blink_timer := 3.0
var _rng := RandomNumberGenerator.new()
var _expr_timer := 0.0


func _ready() -> void:
	_rng.randomize()


## Ekspresi sementara, lalu kembali normal.
func flash(expr: String, hold: float = 1.2) -> void:
	expression = expr
	_expr_timer = hold


func _process(delta: float) -> void:
	if _expr_timer > 0.0:
		_expr_timer -= delta
		if _expr_timer <= 0.0:
			expression = "normal"
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		if _blink:
			_blink = false
			_blink_timer = _rng.randf_range(2.2, 4.5)
		else:
			_blink = true
			_blink_timer = 0.12
		queue_redraw()


func _arc(c: Vector2, rad: float, from: float, to: float, w: float, col: Color) -> void:
	draw_arc(c, rad, from, to, 10, col, w, true)


func _draw() -> void:
	var off := Vector2(clampf(look.x, -1, 1), clampf(look.y, -1, 1)) * r * 0.1
	var ex := r * 0.38
	var ey := r * 0.0
	var w := maxf(0.5, r * 0.11)
	var expr := "sleepy" if sleepy else expression
	# pipi
	for sx: float in [-1.0, 1.0]:
		var c := Vector2(sx * r * 0.64, r * 0.28) + off * 0.5
		var pts := PackedVector2Array()
		for i in 16:
			var t := TAU * i / 16.0
			pts.append(c + Vector2(cos(t) * r * 0.19, sin(t) * r * 0.11))
		draw_colored_polygon(pts, CHEEK)
	# mata
	for sx: float in [-1.0, 1.0]:
		var c := Vector2(sx * ex, ey) + off
		if expr == "happy":
			_arc(c + Vector2(0, r * 0.08), r * 0.17, PI * 1.1, PI * 1.9, w, EYE)
		elif expr == "sleepy" or _blink:
			_arc(c - Vector2(0, r * 0.1), r * 0.16, PI * 0.15, PI * 0.85, w, EYE)
		elif expr == "sad":
			_oval(c + Vector2(0, r * 0.03), Vector2(r * 0.15, r * 0.2))
			draw_line(c + Vector2(-sx * r * 0.2, -r * 0.33), c + Vector2(sx * r * 0.05, -r * 0.24), EYE, w * 0.8, true)
		else:
			var big := 1.18 if expr == "surprised" else 1.0
			_oval(c, Vector2(r * 0.18, r * 0.24) * big)
			# kilau mata: satu besar, satu kecil
			draw_circle(c + Vector2(-r * 0.05, -r * 0.08) * big, r * 0.065 * big, Color.WHITE)
			draw_circle(c + Vector2(r * 0.06, r * 0.08) * big, r * 0.032 * big, Color(1, 1, 1, 0.85))
	# mulut
	var m := Vector2(0, r * 0.26) + off * 0.6
	match expr:
		"surprised":
			_oval(m + Vector2(0, r * 0.02), Vector2(r * 0.08, r * 0.1), MOUTH)
		"sad":
			_arc(m + Vector2(0, r * 0.12), r * 0.1, PI * 1.2, PI * 1.8, w * 0.8, MOUTH)
		"sleepy":
			_arc(m + Vector2(0, -r * 0.02), r * 0.05, 0.3, PI - 0.3, w * 0.7, MOUTH)
		"happy":
			var pts := PackedVector2Array()
			for i in 9:
				var t := PI * i / 8.0
				pts.append(m + Vector2(-cos(t) * r * 0.14, sin(t) * r * 0.13 - r * 0.02))
			draw_colored_polygon(pts, MOUTH)
		_:
			# senyum kecil "w"
			_arc(m + Vector2(-r * 0.07, -r * 0.02), r * 0.07, 0.15, PI - 0.15, w * 0.8, MOUTH)
			_arc(m + Vector2(r * 0.07, -r * 0.02), r * 0.07, 0.15, PI - 0.15, w * 0.8, MOUTH)


func _oval(c: Vector2, rad: Vector2, col: Color = EYE) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var t := TAU * i / 20.0
		pts.append(c + Vector2(cos(t) * rad.x, sin(t) * rad.y))
	draw_colored_polygon(pts, col)
