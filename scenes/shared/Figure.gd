class_name Figure
extends Node2D
## Tokoh siluet vektor (rancangan ulang): digambar, bukan sprite pixel, jadi halus di 1280x720
## dan bisa dianimasikan luwes (jalan, duduk, menunduk, melambai) tanpa lembar sprite.
## Tanpa wajah (B5, B7). API sama dengan Npc supaya skrip adegan tetap bisa memakainya:
## walk_to, play, play_once, nod, stop_walking, bubble_height, facing, speaker_id, arrived.
##
## kind: "adwa" | "hasya" | "man" | "woman" | "ibu" | "adik"
## Satuan gambar: titik (0,0) = di antara kedua kaki; tinggi tokoh = `height`.

signal arrived

@export var speaker_id: String = ""
@export_enum("adwa", "hasya", "man", "woman", "ibu", "adik") var kind: String = "man"
@export var height: float = 62.0
@export var facing: int = 1:
	set(v):
		facing = 1 if v >= 0 else -1
		queue_redraw()
@export var start_animation: String = "idle"
@export var walk_speed: float = 60.0
@export var walk_anim: String = "walk"
@export var idle_anim: String = "idle"
## Warna siluet dan cahaya tepi (disesuaikan dengan langit adegan).
@export var body_color: Color = Color("#1D1A30")
@export var rim_color: Color = Color("#F3B98A")
@export var rim_strength: float = 0.8
## Warna pakaian/aksen (mis. baju angkatan hijau di K4). Alfa 0 = tidak ada.
@export var accent: Color = Color(0, 0, 0, 0)
## Cahaya hangat halus di sekitar tokoh (Hasya).
@export var aura: bool = false
## Membawa: "" | "books" | "phone" | "laptop" | "suitcase" | "bag"
@export var holding: String = ""

## dipakai StoryUI untuk perkenalan nama (kompatibel dengan Npc)
var sprite_prefix: String:
	get:
		return kind

## kompatibel dengan Npc: adwa.sprite.speed_scale (laju animasi langkah)
var speed_scale := 1.0
var sprite: Figure:
	get:
		return self

var anim := "idle"
var _t := 0.0
var _walk_phase := 0.0
var _walking := false
var _once := 0.0          # 0..1 progres animasi sekali jalan (down, turn)
var _nod := 0.0
var _talk_t := 0.0
var _walk_tween: Tween
var _glow: Sprite2D

# ---- mengikuti (Adwa mengikuti Kuning di K1)
## Sedang mengikuti siapa (null = tidak).
var follow_target: Node2D
var follow_gap := 30.0
## Batas kanan: Adwa berhenti di sini sampai rintangan dibereskan.
var follow_max_x := INF
var _following_walk := false


func _ready() -> void:
	add_to_group("npc")
	add_to_group("figure")
	if speaker_id != "":
		add_to_group("speaker")
	if aura:
		_glow = Sprite2D.new()
		_glow.texture = preload("res://art/fx/glow.png")
		_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glow.material = mat
		_glow.scale = Vector2(0.9, 1.3) * height / 62.0
		_glow.position = Vector2(0, -height * 0.5)
		_glow.modulate = Color(1.0, 0.78, 0.6, 0.16)
		_glow.show_behind_parent = true
		_glow.visible = not get_meta("hide_2d_art", false)
		add_child(_glow)
	play(start_animation)


func set_hide_2d_art(v: bool) -> void:
	set_meta("hide_2d_art", v)
	if _glow:
		_glow.visible = not v
	queue_redraw()


func play(a: String) -> void:
	if a != anim:
		_once = 0.0
	anim = a
	_walking = a == "walk" or a == "walkphone" or a == "carry"
	if a == "walkphone" or a == "phone":
		holding = "phone" if holding == "" else holding
	queue_redraw()


func play_once(a: String) -> void:
	play(a)
	var tw := create_tween()
	tw.tween_property(self, "_once", 1.0, 0.6).from(0.0)
	await tw.finished


func set_prefix(prefix: String, a: String = "") -> void:
	# kompatibel dengan Npc: "adwa_g" / "hasya_g" = baju angkatan hijau (K4)
	accent = Color(0.42, 0.68, 0.46, 1) if prefix.ends_with("_g") else Color(0, 0, 0, 0)
	queue_redraw()
	if a != "":
		play(a)


func bubble_height() -> float:
	return height + 8.0


func nod() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_nod", 1.0, 0.15)
	tw.tween_property(self, "_nod", 0.0, 0.3)
	await tw.finished


## Dorongan gerak bicara ringan agar tokoh tampak hidup saat berdialog.
func speak_pulse(duration: float = 0.75) -> void:
	_talk_t = maxf(_talk_t, duration)


## Hadapkan tokoh ke arah tokoh lain (saling berhadapan saat mengobrol).
func face_target(other: Node2D) -> void:
	if other == null or not is_instance_valid(other):
		return
	var dx := other.global_position.x - global_position.x
	if absf(dx) > 4.0:
		facing = 1 if dx > 0.0 else -1


## Pengali kecepatan jalan tokoh di adegan cerita (1 = kecepatan lama yang terasa lambat).
const STORY_PACE := 1.4
var _tween_speed := 0.0


func walk_to(x: float, speed: float = -1.0) -> void:
	if speed <= 0.0:
		speed = walk_speed
	# adegan cerita: tokoh berjalan lebih cepat supaya pemain tidak lama menunggu
	speed *= STORY_PACE
	_tween_speed = speed
	var dist := absf(x - global_position.x)
	if dist < 0.5:
		return
	facing = 1 if x > global_position.x else -1
	play(walk_anim)
	if _walk_tween:
		_walk_tween.kill()
	var tw := create_tween()
	_walk_tween = tw
	tw.tween_property(self, "global_position:x", x, dist / speed)
	while tw.is_valid() and tw.is_running():
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if _walk_tween != tw or not is_inside_tree():
		return
	_walk_tween = null
	play(idle_anim)
	arrived.emit()


func stop_walking() -> void:
	if _walk_tween:
		_walk_tween.kill()
		_walk_tween = null
	play(idle_anim)


func follow(target: Node2D, gap: float = 30.0) -> void:
	follow_target = target
	follow_gap = gap


func stop_follow() -> void:
	follow_target = null
	if _following_walk:
		_following_walk = false
		play(idle_anim)


func _update_follow(delta: float) -> void:
	if follow_target == null or _walk_tween != null:
		return
	var tx := minf(follow_target.global_position.x - follow_gap, follow_max_x)
	var dx := tx - global_position.x
	if dx > 6.0 or (_following_walk and dx > 1.0):
		if not _following_walk:
			_following_walk = true
			facing = 1
			play(walk_anim)
		global_position.x += minf(dx, walk_speed * delta)
	elif _following_walk:
		_following_walk = false
		play(idle_anim)
	elif follow_target.global_position.x < global_position.x - 20.0:
		facing = -1
	else:
		facing = 1


func _process(delta: float) -> void:
	_update_follow(delta)
	_t += delta
	if _talk_t > 0.0:
		_talk_t = maxf(0.0, _talk_t - delta)
	if _glow and kind == "hasya" and not get_meta("hide_2d_art", false):
		_glow.modulate = Color(1.0, 0.80, 0.58, 0.16 + 0.07 * sin(_t * 2.1))
	if _walking:
		_walk_phase += delta * maxf(walk_speed, _tween_speed) * speed_scale / (height * 0.42)
	queue_redraw()


# ---------------------------------------------------------------- gambar

func _draw() -> void:
	if get_meta("hide_2d_art", false):
		return
	var H := height
	var f := float(facing)
	var dark := body_color
	var rim := Color(rim_color, rim_strength)
	var p := _pose(H)
	# cahaya tepi: gambar seluruh tubuh dalam warna tepi, lalu tubuh gelap sedikit bergeser
	var off := Vector2(-f * maxf(1.0, H * 0.028), maxf(0.3, H * 0.008))
	_draw_body(p, rim, Vector2.ZERO, H, f)
	_draw_body(p, dark, off, H, f)
	if accent.a > 0.0:
		_draw_accent(p, off, H, f)
	_draw_held(p, off, H, f)


## Pose: posisi sendi dalam satuan dunia.
func _pose(H: float) -> Dictionary:
	var s := sin(_walk_phase * TAU * 0.5)
	var c := cos(_walk_phase * TAU * 0.5)
	var breath := sin(_t * 2.2) * H * 0.006
	var bob := 0.0
	var swing := 0.0
	if _walking:
		bob = -absf(c) * H * 0.025
		swing = s
	var sit := anim == "sit" or anim == "laptop" or anim == "write"
	var hip_y := -H * 0.47 + bob
	if sit:
		hip_y = -H * 0.3
	var shoulder_y := -H * 0.78 + bob + breath
	var head_drop := 0.0
	if anim == "down" or anim == "phone" or anim == "walkphone" or anim == "write" or anim == "laptop":
		head_drop = H * 0.035 * (1.0 if anim != "down" else maxf(_once, 0.6))
	if anim == "look":
		head_drop = -H * 0.02
	head_drop += _nod * H * 0.03
	var talk_nod := sin(_t * 16.0) * H * 0.012 if _talk_t > 0.0 else 0.0
	head_drop += talk_nod
	var laugh := sin(_t * 14.0) * H * 0.008 if anim == "laugh" else 0.0
	return {"swing": swing, "hip": Vector2(0, hip_y), "shoulder": Vector2(0, shoulder_y + laugh),
			"head": Vector2(H * 0.02, shoulder_y - H * 0.11 + head_drop + laugh), "sit": sit,
			"bob": bob}


func _cap(a: Vector2, b: Vector2, w: float, col: Color, o: Vector2) -> void:
	draw_line(a + o, b + o, col, w, true)
	draw_circle(a + o, w * 0.5, col)
	draw_circle(b + o, w * 0.5, col)


func _poly(pts: PackedVector2Array, col: Color, o: Vector2, f: float) -> void:
	var q := PackedVector2Array()
	for v in pts:
		q.append(Vector2(v.x * f, v.y) + o)
	draw_colored_polygon(q, col)


func _draw_body(p: Dictionary, col: Color, o: Vector2, H: float, f: float) -> void:
	var hip: Vector2 = p["hip"]
	var sh: Vector2 = p["shoulder"]
	var head: Vector2 = p["head"]
	var sw: float = p["swing"]
	var sit: bool = p["sit"]
	var leg_w := H * 0.075
	var long_skirt := kind == "hasya" or kind == "woman" or kind == "ibu"
	# --- kaki
	if sit:
		var knee := hip + Vector2(f * H * 0.2, 0)
		_cap(hip, knee, leg_w * 1.1, col, o)
		_cap(knee, knee + Vector2(0, H * 0.28), leg_w, col, o)
		_cap(knee + Vector2(-f * H * 0.04, H * 0.04), knee + Vector2(-f * H * 0.02, H * 0.3), leg_w, col, o)
	elif long_skirt:
		var hem := H * 0.04
		var sk := PackedVector2Array([
			Vector2(-H * 0.1, hip.y - H * 0.06), Vector2(H * 0.1, hip.y - H * 0.06),
			Vector2(H * 0.15 + sw * H * 0.03, -hem), Vector2(-H * 0.15 + sw * H * 0.03, -hem)])
		_poly(sk, col, o, 1.0)
		# kaki yang mengintip di bawah rok
		_cap(Vector2(sw * H * 0.08 * f, -hem), Vector2(sw * H * 0.1 * f + H * 0.03 * f, -H * 0.012), leg_w * 0.8, col, o)
		_cap(Vector2(-sw * H * 0.08 * f, -hem), Vector2(-sw * H * 0.1 * f + H * 0.03 * f, -H * 0.012), leg_w * 0.8, col, o)
	else:
		for k: float in [-1.0, 1.0]:
			var a := sw * k * 0.45 + (k * 0.07 if absf(sw) < 0.05 else 0.0)
			var foot := hip + Vector2(sin(a) * H * 0.47, cos(a) * H * 0.47)
			var knee := hip.lerp(foot, 0.5) + Vector2(f * maxf(0.0, -k * sw) * H * 0.05, 0)
			_cap(hip, knee, leg_w * 1.05, col, o)
			_cap(knee, foot, leg_w * 0.95, col, o)
			_cap(foot, foot + Vector2(f * H * 0.06, 0), leg_w * 0.8, col, o)
	# --- badan
	var tw := H * (0.12 if kind != "adik" else 0.1)
	var torso := PackedVector2Array()
	# bahu membulat → pinggang sedikit menyempit → pinggul
	for i in 9:
		var t := PI + PI * i / 8.0
		torso.append(Vector2(cos(t) * tw, sh.y + H * 0.06 + sin(t) * H * 0.06))
	torso.append(Vector2(tw * 0.92, lerpf(sh.y, hip.y, 0.55)))
	torso.append(Vector2(tw * 0.88, hip.y + H * 0.03))
	torso.append(Vector2(-tw * 0.88, hip.y + H * 0.03))
	torso.append(Vector2(-tw * 0.92, lerpf(sh.y, hip.y, 0.55)))
	_poly(torso, col, o, 1.0)
	# ransel Adwa
	if kind == "adwa" and holding != "suitcase":
		var bc := Vector2(-f * (tw + H * 0.045), lerpf(sh.y, hip.y, 0.42))
		var bp := PackedVector2Array()
		for i in 16:
			var t := TAU * i / 16.0
			var rx := H * 0.075
			var ry := H * 0.135
			bp.append(bc + Vector2(cos(t) * rx * (1.0 + 0.15 * signf(sin(t))), sin(t) * ry))
		_poly(bp, col, o, 1.0)
		draw_line(bc + o + Vector2(f * H * 0.06, -H * 0.12), Vector2(f * tw * 0.2, sh.y + H * 0.03) + o, col, H * 0.025, true)
	# --- lengan
	var arm_w := H * 0.05
	for k: float in [-1.0, 1.0]:
		var shoulder := sh + Vector2(k * f * tw * 0.55, H * 0.03)
		var hand: Vector2
		if anim == "wave" and k > 0:
			var wv := sin(_t * 9.0) * H * 0.06
			hand = shoulder + Vector2(f * H * 0.12 + wv, -H * 0.3)
		elif holding == "books" or holding == "phone" or anim == "phone" or anim == "walkphone" or anim == "write" or anim == "laptop":
			hand = shoulder + Vector2(f * H * 0.16, H * 0.18 - (H * 0.06 if holding == "phone" else 0.0))
		elif holding == "suitcase" and k > 0:
			hand = shoulder + Vector2(f * H * 0.05, H * 0.34)
		elif _talk_t > 0.0 and k > 0 and not _walking:
			var g := sin(_t * 12.0) * H * 0.05
			hand = shoulder + Vector2(f * H * 0.16, H * 0.14 + g)
		else:
			var a := -sw * k * 0.5
			hand = shoulder + Vector2(sin(a) * H * 0.34, cos(a) * H * 0.34)
		var elbow := shoulder.lerp(hand, 0.5) + Vector2(-f * H * 0.03, H * 0.01)
		_cap(shoulder, elbow, arm_w, col, o)
		_cap(elbow, hand, arm_w * 0.9, col, o)
	# --- leher & kepala
	var hr := H * 0.085
	var hc := Vector2(head.x * f, head.y)
	_cap(sh + Vector2(0, H * 0.02), hc + Vector2(0, hr * 0.6), H * 0.06, col, o)
	draw_circle(hc + o, hr, col)
	match kind:
		"adwa", "man", "adik":
			# rambut pendek sedikit mengembang
			draw_circle(hc + o + Vector2(-f * hr * 0.25, -hr * 0.35), hr * 0.82, col)
			draw_circle(hc + o + Vector2(f * hr * 0.3, -hr * 0.55), hr * 0.5, col)
		"hasya", "ibu":
			# hijab: kepala dibalut, kain jatuh menutup bahu dan dada
			var hj := PackedVector2Array()
			for i in 14:
				var t := PI + PI * i / 13.0
				hj.append(hc + Vector2(cos(t) * hr * 1.18, sin(t) * hr * 1.25))
			hj.append(hc + Vector2(hr * 1.25, hr * 0.6))
			hj.append(Vector2(tw * 1.35, sh.y + H * 0.17))
			hj.append(Vector2(f * tw * 0.6, sh.y + H * 0.24))
			hj.append(Vector2(-tw * 1.35, sh.y + H * 0.17))
			hj.append(hc + Vector2(-hr * 1.25, hr * 0.6))
			_poly(hj, col, o, 1.0)
		"woman":
			draw_circle(hc + o + Vector2(-f * hr * 0.5, hr * 0.2), hr * 0.8, col)


func _draw_accent(p: Dictionary, o: Vector2, H: float, _f: float) -> void:
	var sh: Vector2 = p["shoulder"]
	var hip: Vector2 = p["hip"]
	var tw := H * 0.12
	var shirt := PackedVector2Array([
		Vector2(-tw, sh.y + H * 0.04), Vector2(tw, sh.y + H * 0.04),
		Vector2(tw * 0.84, hip.y), Vector2(-tw * 0.84, hip.y)])
	_poly(shirt, Color(accent, 0.55), o, 1.0)


func _draw_held(p: Dictionary, o: Vector2, H: float, f: float) -> void:
	var sh: Vector2 = p["shoulder"]
	var hand := sh + Vector2(f * H * 0.2, H * 0.16)
	match holding:
		"books":
			var r := Rect2(hand + o + Vector2(-H * 0.05, -H * 0.08), Vector2(H * 0.1, H * 0.13))
			draw_rect(r, body_color.lightened(0.12))
			draw_rect(r, Color(rim_color, 0.5), false, maxf(0.5, H * 0.01))
		"phone":
			var r2 := Rect2(hand + o + Vector2(-H * 0.02, -H * 0.1), Vector2(H * 0.05, H * 0.08))
			draw_rect(r2, Color("#BFD8FF"))
			var g := Color(0.75, 0.85, 1.0, 0.18)
			draw_circle(r2.get_center(), H * 0.1, g)
		"laptop":
			var r3 := Rect2(hand + o + Vector2(-H * 0.02, -H * 0.13), Vector2(H * 0.16, H * 0.11))
			draw_rect(r3, body_color.lightened(0.15))
			draw_rect(r3.grow(-H * 0.01), Color("#BFD8FF", 0.85))
		"suitcase":
			var base := Vector2(f * H * 0.22, 0) + o
			draw_rect(Rect2(base + Vector2(-H * 0.09, -H * 0.3), Vector2(H * 0.18, H * 0.27)), Color("#3B3654"))
			draw_rect(Rect2(base + Vector2(-H * 0.09, -H * 0.3), Vector2(H * 0.18, H * 0.27)), Color(rim_color, 0.45), false, maxf(0.5, H * 0.012))
			draw_line(base + Vector2(0, -H * 0.3), base + Vector2(-f * H * 0.05, -H * 0.44), Color("#3B3654"), H * 0.02, true)
			draw_circle(base + Vector2(-H * 0.06, -H * 0.02), H * 0.02, Color("#3B3654"))
			draw_circle(base + Vector2(H * 0.06, -H * 0.02), H * 0.02, Color("#3B3654"))
