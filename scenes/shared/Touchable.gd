class_name Touchable
extends Area2D
## Titik yang bisa disentuh Kuning (tekan aksi sambil diam di dekatnya): koper terbuka, tempat barang, dsb.

signal touched(kuning: Node)

@export var radius: float = 16.0
@export var enabled: bool = true


func _ready() -> void:
	collision_layer = 4
	collision_mask = 0
	monitorable = true
	monitoring = false
	add_to_group("interactable")
	if get_node_or_null("Shape") == null:
		var cs := CollisionShape2D.new()
		cs.name = "Shape"
		var c := CircleShape2D.new()
		c.radius = radius
		cs.shape = c
		add_child(cs)


func interact(k: Node) -> void:
	if enabled:
		touched.emit(k)
