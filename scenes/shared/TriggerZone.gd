class_name TriggerZone
extends Area2D
## Area sederhana yang memberi sinyal ketika Kuning masuk.

signal kuning_entered
signal kuning_exited

var inside := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_enter)
	body_exited.connect(_on_exit)


func _on_enter(b: Node) -> void:
	if b.is_in_group("player"):
		inside = true
		kuning_entered.emit()


func _on_exit(b: Node) -> void:
	if b.is_in_group("player"):
		inside = false
		kuning_exited.emit()


## Tunggu sampai Kuning masuk (langsung selesai kalau sudah di dalam).
func wait_enter() -> void:
	if inside:
		return
	await kuning_entered
