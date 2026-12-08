extends Area2D
## Interaksi mikro opsional dengan benda sekitar ("lamp", "cup", "board", "bench").
## Tidak pernah mengunci input, tidak memakai Button / HintGlow (aman untuk PlayTest).

@export_enum("lamp", "cup", "board", "bench") var prop_kind: String = "board"
@export var caption_text: String = ""
@export var trigger_radius: float = 24.0
@export var float_y: float = -56.0
var target_light: PointLight2D

var _inside := false
var _player: Node2D
var _cool := 0.0
var _still_t := 0.0
var _lamp_on := false
var _base_energy := -1.0
var _prompt_lbl: Label
var _card: PanelContainer
var _card_lbl: Label
var _card_tween: Tween
var _hide_t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2   # Kuning
	monitoring = true
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = trigger_radius
	cs.shape = c
	add_child(cs)
	_build_ui()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _build_ui() -> void:
	_prompt_lbl = Label.new()
	_prompt_lbl.text = "✦" if prop_kind != "bench" else "· · ·"
	_prompt_lbl.add_theme_font_override("font", UiFonts.UI)
	_prompt_lbl.add_theme_font_size_override("font_size", 10)
	_prompt_lbl.add_theme_color_override("font_color", Color("#FFE594"))
	_prompt_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.14, 0.75))
	_prompt_lbl.add_theme_constant_override("outline_size", 3)
	_prompt_lbl.position = Vector2(-8.0, -34.0)
	_prompt_lbl.modulate.a = 0.0
	_prompt_lbl.z_index = 26
	add_child(_prompt_lbl)

	_card = PanelContainer.new()
	_card.visible = false
	_card.modulate.a = 0.0
	_card.z_index = 27
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.985, 0.955, 0.895, 0.94)
	sb.border_color = Color(0.82, 0.68, 0.44, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 5
	sb.shadow_color = Color(0.04, 0.04, 0.1, 0.25)
	sb.shadow_size = 3
	_card.add_theme_stylebox_override("panel", sb)

	_card_lbl = Label.new()
	_card_lbl.text = caption_text
	_card_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_lbl.custom_minimum_size = Vector2(154.0, 0.0)
	_card_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_lbl.add_theme_font_override("font", UiFonts.HAND)
	_card_lbl.add_theme_font_size_override("font_size", 11)
	_card_lbl.add_theme_color_override("font_color", Color("#3E3654"))
	_card.add_child(_card_lbl)
	_card.position = Vector2(-85.0, float_y)
	add_child(_card)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	_inside = true
	_player = body as Node2D
	_still_t = 0.0
	if prop_kind == "cup" and _cool <= 0.0:
		trigger()


func _on_body_exited(body: Node) -> void:
	if body == _player:
		_inside = false
		_player = null
		_still_t = 0.0


func _process(delta: float) -> void:
	if _cool > 0.0:
		_cool = maxf(0.0, _cool - delta)
	if _hide_t > 0.0:
		_hide_t -= delta
		if _hide_t <= 0.0:
			_fade_card(false)
	var tree := get_tree()
	var ui := tree.get_first_node_in_group("story_ui") if tree else null
	var ui_busy := ui != null and ui.has_method("is_showing") and bool(ui.is_showing())
	if ui_busy and _card.visible:
		_fade_card(false)
	var want_prompt := _inside and not ui_busy and not GameState.input_locked
	_prompt_lbl.modulate.a = lerpf(_prompt_lbl.modulate.a, 0.85 if want_prompt else 0.0, minf(delta * 10.0, 1.0))
	if want_prompt:
		_prompt_lbl.position.y = -34.0 + sin(Time.get_ticks_msec() * 0.006) * 2.0
		if prop_kind in ["lamp", "board", "cup"]:
			if Input.is_action_just_pressed("action") and _cool <= 0.0:
				trigger()
		elif prop_kind == "bench":
			var spd := 0.0
			if _player is CharacterBody2D:
				spd = (_player as CharacterBody2D).velocity.length()
			if spd < 8.0:
				_still_t += delta
				if _still_t >= 1.1 and _cool <= 0.0:
					trigger()
			else:
				_still_t = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not _inside or _cool > 0.0 or GameState.input_locked:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mp := get_global_mouse_position()
		if mp.distance_to(global_position) <= trigger_radius + 14.0:
			trigger()


func trigger() -> void:
	if not is_inside_tree():
		return
	_cool = 8.0 if prop_kind == "bench" else (4.0 if prop_kind == "cup" else 1.2)
	match prop_kind:
		"lamp":
			_lamp_on = not _lamp_on
			if is_instance_valid(target_light):
				if _base_energy < 0.0:
					_base_energy = target_light.energy
				var target_e := _base_energy + (0.45 if _lamp_on else 0.0)
				create_tween().tween_property(target_light, "energy", target_e, 0.25)
			AudioManager.play_sfx(Synth.step("wood", 2), -14.0, 1.35)
			AudioManager.haptic(20)
			Fx.burst(get_parent(), global_position + Vector2(0, -10), Color("#FFE594"), 6)
			if _player and _player.has_method("emote"):
				_player.call("emote", "!" if _lamp_on else "·", 1.1)
		"cup":
			Fx.steam_wisps(get_parent(), global_position + Vector2(0, -10))
			AudioManager.play_sfx(Synth.chime(987.77), -18.0)
			if _player and _player.has_method("emote"):
				_player.call("emote", "♪", 1.2)
		"board":
			AudioManager.page_flip()
			AudioManager.haptic(20)
		"bench":
			Fx.burst(get_parent(), global_position + Vector2(0, -12), Color("#FFEAB0"), 5)
			if _player and _player.has_method("emote"):
				_player.call("emote", "♪", 1.4)
	if caption_text != "":
		_card_lbl.text = caption_text
		_hide_t = 3.8
		_fade_card(true)


func _fade_card(show_it: bool) -> void:
	if not is_instance_valid(_card):
		return
	if _card_tween:
		_card_tween.kill()
	_card_tween = create_tween().set_trans(Tween.TRANS_SINE)
	if show_it:
		_card.visible = true
		_card_tween.tween_property(_card, "modulate:a", 1.0, 0.28)
	else:
		_card_tween.tween_property(_card, "modulate:a", 0.0, 0.25)
		_card_tween.tween_callback(func():
			if is_instance_valid(_card):
				_card.visible = false)
