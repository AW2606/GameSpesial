class_name LaptopHud
extends CanvasLayer
## Ikon laptop kecil di HUD Adwa (GDD 9.4 momen 4.6–4.7): hilang saat laptop dipinjam, kembali di hari-H.

var _icon: TextureRect


func _ready() -> void:
	layer = 60
	add_to_group("laptop_hud")
	add_to_group("screen_fit_skip")
	_icon = TextureRect.new()
	_icon.texture = preload("res://art/ui/laptop_icon.png")
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.position = Vector2(12, 14)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.modulate.a = 0.0 if GameState.get_flag("laptop_lent", false) else 0.8
	add_child(_icon)


func set_lent(lent: bool) -> void:
	GameState.set_flag("laptop_lent", lent)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	if lent:
		tw.tween_property(_icon, "scale", Vector2(1.2, 1.2), 0.2)
		tw.parallel().tween_property(_icon, "modulate:a", 0.0, 1.2)
	else:
		_icon.scale = Vector2(0.6, 0.6)
		tw.tween_property(_icon, "modulate:a", 0.8, 0.6)
		tw.parallel().tween_property(_icon, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK)
	await tw.finished
