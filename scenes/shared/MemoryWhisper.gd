class_name MemoryWhisper
extends Area2D
## Pengamatan lingkungan opsional ("Bisikan Kenangan") yang muncul lembut saat Kuning mendekat.
## Tidak pernah mengunci input atau menghalangi dialog StoryUI maupun PlayTest.

const DATA_PATH := "res://data/whispers.json"

@export var whisper_id: String = ""
@export var whisper_text: String = ""
@export var trigger_width: float = 52.0
@export var float_y: float = -118.0

var _inside := false
var _heard := false
var _panel: PanelContainer
var _label: Label
var _tween: Tween


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(trigger_width, 54.0)
	cs.shape = sh
	cs.position = Vector2(0.0, -24.0)
	add_child(cs)
	_load_text()
	_build_ui()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _load_text() -> void:
	if whisper_text != "" or whisper_id == "":
		return
	if not FileAccess.file_exists(DATA_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary and parsed.has(whisper_id):
		var entry = parsed[whisper_id]
		if entry is Dictionary:
			whisper_text = str(entry.get("text", ""))


func _build_ui() -> void:
	_panel = PanelContainer.new()
	_panel.visible = false
	_panel.modulate.a = 0.0
	_panel.z_index = 25
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.95, 0.89, 0.88)
	sb.border_color = Color(0.84, 0.72, 0.45, 0.75)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 3
	sb.content_margin_bottom = 4
	_panel.add_theme_stylebox_override("panel", sb)

	_label = Label.new()
	_label.text = whisper_text
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size = Vector2(148.0, 0.0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", UiFonts.HAND)
	_label.add_theme_font_size_override("font_size", 11)
	_label.add_theme_color_override("font_color", Color("#4B4263"))
	_panel.add_child(_label)
	add_child(_panel)
	_panel.position = Vector2(-81.0, float_y)


func _process(_delta: float) -> void:
	if not _inside:
		return
	var tree := get_tree()
	if tree == null:
		return
	var ui := tree.get_first_node_in_group("story_ui")
	if ui and ui.has_method("is_showing") and ui.is_showing():
		if _panel.visible and _panel.modulate.a > 0.05:
			_fade(false)
		return
	if not _panel.visible:
		_fade(true)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player") or whisper_text == "":
		return
	_inside = true
	if not _heard:
		_heard = true
		AudioManager.chime(659.25)
	_fade(true)


func _on_body_exited(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	_inside = false
	_fade(false)


func _fade(show_it: bool) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	if show_it:
		_panel.visible = true
		_tween.tween_property(_panel, "modulate:a", 1.0, 0.32)
		_tween.tween_property(_panel, "position:y", float_y - 4.0, 0.35).from(float_y + 2.0)
	else:
		_tween.tween_property(_panel, "modulate:a", 0.0, 0.25)
		_tween.chain().tween_callback(func(): _panel.visible = false)
