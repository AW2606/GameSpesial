class_name Npc
extends Node2D
## Siluet tokoh (Adwa, teman, kakak tingkat, ...). Tanpa wajah (GDD 5, B5, B7).
## Animasi dibangun dari strip PNG: res://art/sprites/<sprite_prefix>_<anim>.png

signal arrived

@export var speaker_id: String = ""                ## dipakai StoryUI untuk balon ucapan
@export var sprite_prefix: String = "npc_a"
@export var frame_size: Vector2i = Vector2i(22, 38)
@export var animations: PackedStringArray = ["idle", "walk"]
@export var anim_fps: Dictionary = {"idle": 2.0, "walk": 9.0, "down": 4.0, "phone": 1.5, "sit": 1.2, "write": 5.0, "turn": 6.0, "wave": 6.0, "laugh": 5.0, "look": 1.5, "walkphone": 8.0, "laptop": 3.0, "carry": 9.0}
@export var looping: PackedStringArray = ["idle", "walk", "phone", "sit", "write", "wave", "laugh", "look", "walkphone", "laptop"]
@export var start_animation: String = "idle"
@export var facing: int = 1:
	set(v):
		facing = 1 if v >= 0 else -1
		if sprite:
			sprite.flip_h = facing < 0
@export var walk_speed: float = 34.0
@export var walk_anim: String = "walk"     ## mis. "walkphone": berjalan sambil membaca ponsel
@export var idle_anim: String = "idle"     ## animasi setelah walk_to selesai
@export var rim_color: Color = Color(1, 1, 1, 1)   ## modulate ringan untuk menyesuaikan cahaya scene
## Cahaya hangat yang sangat halus di sekitar siluet (Hasya, GDD 5.3): penanda yang hanya "dilihat" Kuning.
@export var aura: bool = false

var sprite: AnimatedSprite2D
var _walk_tween: Tween


func _ready() -> void:
	add_to_group("npc")
	if speaker_id != "":
		add_to_group("speaker")
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = _build_frames()
	sprite.centered = true
	sprite.offset = Vector2(0, -frame_size.y / 2.0)
	sprite.modulate = rim_color
	add_child(sprite)
	if aura:
		var g := Sprite2D.new()
		g.texture = preload("res://art/fx/glow.png")
		g.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		g.material = mat
		g.scale = Vector2(0.55, 0.85)
		g.position = Vector2(0, -frame_size.y / 2.0)
		g.modulate = Color(1.0, 0.85, 0.5, 0.13)
		g.show_behind_parent = true
		add_child(g)
		move_child(g, 0)
	facing = facing
	play(start_animation)


func _build_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for anim in animations:
		var path := "res://art/sprites/%s_%s.png" % [sprite_prefix, anim]
		if not ResourceLoader.exists(path):
			continue
		var tex: Texture2D = load(path)
		sf.add_animation(anim)
		sf.set_animation_speed(anim, float(anim_fps.get(anim, 6.0)))
		sf.set_animation_loop(anim, anim in looping)
		var count := int(tex.get_width() / frame_size.x)
		for i in count:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(i * frame_size.x, 0, frame_size.x, frame_size.y)
			sf.add_frame(anim, at)
	return sf


## Ganti set sprite (mis. Adwa berbaju angkatan hijau di K4) tanpa membuat node baru.
func set_prefix(prefix: String, anim: String = "") -> void:
	sprite_prefix = prefix
	if sprite:
		sprite.sprite_frames = _build_frames()
		play(anim if anim != "" else start_animation)


func play(anim: String) -> void:
	if sprite and sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)


## Tinggi titik balon ucapan di atas kaki.
func bubble_height() -> float:
	return frame_size.y + 4.0


## Jalan ke x (dunia) dengan kecepatan tetap. Bisa di-await.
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
	# selesai juga bila dibatalkan (walk_to baru / stop_walking), supaya await tidak menggantung
	while tw.is_valid() and tw.is_running():
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if _walk_tween != tw or not is_inside_tree():
		return
	_walk_tween = null
	play(idle_anim)
	arrived.emit()


## Berhenti di tempat (membatalkan walk_to yang sedang berjalan).
func stop_walking() -> void:
	if _walk_tween:
		_walk_tween.kill()
		_walk_tween = null
	play(idle_anim)


## Anggukan / senyum kecil: badan sedikit memantul.
func nod() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(sprite, "scale", Vector2(1.0, 0.94), 0.12)
	tw.tween_property(sprite, "scale", Vector2.ONE, 0.25)
	await tw.finished


## Mainkan animasi sekali (mis. "down", "turn") lalu tahan di frame terakhir.
func play_once(anim: String) -> void:
	play(anim)
	if sprite.sprite_frames.has_animation(anim) and not sprite.sprite_frames.get_animation_loop(anim):
		await sprite.animation_finished
