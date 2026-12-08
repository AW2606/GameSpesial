class_name Collectible
extends Area2D
## Halaman catatan atau benda kuning (GDD 11). Tersimpan otomatis.

signal collected_by(kind: String, id: String)

@export_enum("note", "item") var kind: String = "item"
@export var id: String = ""
@export var bob: float = 1.5

var _t := 0.0
var _sprite: Sprite2D
var _glow: Sprite2D
var _taken := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2   # Kuning
	monitoring = true
	var list: Array = GameState.notes_found if kind == "note" else GameState.items_found
	if id in list:
		queue_free()
		return
	if get_node_or_null("Shape") == null:
		var cs := CollisionShape2D.new()
		cs.name = "Shape"
		var c := CircleShape2D.new()
		c.radius = 8.0
		cs.shape = c
		add_child(cs)
	_glow = Sprite2D.new()
	_glow.texture = preload("res://art/fx/glow.png")
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	_glow.scale = Vector2(0.45, 0.45)
	_glow.modulate = Color(1, 0.82, 0.25, 0.35) if kind == "item" else Color(0.97, 0.93, 0.86, 0.3)
	add_child(_glow)
	_sprite = Sprite2D.new()
	var hires := "res://art/painted/items/%s.png" % ("page" if kind == "note" else id)
	if ResourceLoader.exists(hires):
		_sprite.texture = load(hires)
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_sprite.scale = Vector2(0.42, 0.42)
		_glow.scale = Vector2(0.7, 0.7)
		if kind == "note":
			# halaman catatan harus menonjol dari latar lukis: lebih besar, cahaya jingga-merah muda, kilau berputar
			_sprite.scale = Vector2(0.5, 0.5)
			_glow.scale = Vector2(1.1, 1.1)
			_glow.modulate = Color(1.0, 0.55, 0.45, 0.6)
	else:
		_sprite.texture = load("res://art/sprites/page.png") if kind == "note" else load("res://art/sprites/items/%s.png" % id)
	add_child(_sprite)
	_t = randf() * 6.0
	body_entered.connect(_on_body)
	if get_meta("hide_2d_art", false):
		hide_2d_art()


func hide_2d_art() -> void:
	set_meta("hide_2d_art", true)
	if is_instance_valid(_sprite):
		_sprite.visible = false
	if is_instance_valid(_glow):
		_glow.visible = false
	queue_redraw()


func _process(delta: float) -> void:
	if _taken or _sprite == null:
		return
	_t += delta
	_sprite.position.y = round(sin(_t * 2.0) * bob)
	if kind == "note":
		_sprite.rotation = sin(_t * 1.3) * 0.12
	_glow.modulate.a = (0.5 if kind == "note" else 0.35) + (0.18 if kind == "note" else 0.08) * sin(_t * 2.6)
	queue_redraw()


func _draw() -> void:
	if _taken or kind != "note" or get_meta("hide_2d_art", false):
		return
	# kilau kecil yang mengitari halaman
	for i in 4:
		var a := _t * 1.4 + i * TAU / 4.0
		var p := Vector2(cos(a) * 17.0, sin(a) * 12.0 + (_sprite.position.y if _sprite else 0.0))
		var s := 2.2 + sin(_t * 5.0 + i) * 0.8
		var c := Color(1.0, 0.95, 0.6, 0.9)
		draw_line(p - Vector2(s * 1.6, 0), p + Vector2(s * 1.6, 0), c, 1.2, true)
		draw_line(p - Vector2(0, s * 1.6), p + Vector2(0, s * 1.6), c, 1.2, true)


func _on_body(body: Node) -> void:
	if _taken or not body.is_in_group("player"):
		return
	_taken = true
	if body.has_method("emote"):
		body.emote("!" if kind == "item" else "♪")
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(_sprite, "scale", Vector2(1.6, 1.6), 0.15)
	tw.chain().tween_property(_sprite, "scale", Vector2.ZERO, 0.25)
	tw.tween_property(_glow, "modulate:a", 0.0, 0.4)
	if kind == "item":
		AudioManager.pickup_item()
		GameState.collect(kind, id)
	else:
		AudioManager.pickup_note()
		GameState.collect(kind, id)
		var tree := get_tree()
		var ui := tree.get_first_node_in_group("story_ui") if tree else null
		var note := StoryRunner.get_note(id)
		if ui and not note.is_empty():
			if GameState.was_note_shown(id) or ui.is_showing():
				ui.toast_text("Halaman catatan tersimpan di buku")
			else:
				GameState.mark_note_shown(id)
				ui.show_note({"lines": note.get("lines", [])})
	collected_by.emit(kind, id)
	await tw.finished
	if is_instance_valid(self):
		queue_free()
