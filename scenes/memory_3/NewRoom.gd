extends MemoryScene
## K3 · Malam di kamar baru (GDD 9.3 momen 3.6; novel Bab 7–8). Satu kamar, satu jendela, satu meja.
## Di luar jendela daun-daun gugur; saat warmth naik ke 0.55, daun-daun itu berwarna kuning keemasan.

@onready var adwa: Figure = $World/Adwa
@onready var page_spot: Node2D = $World/PageSpot


func do_night_desk(_beat: Dictionary) -> void:
	await wait(1.6)
	if not "n07" in GameState.notes_found:
		var c := Collectible.new()
		c.kind = "note"
		c.id = "n07"
		c.position = page_spot.position
		$World.add_child(c)
	await wait(1.2)


func do_close_memory(_beat: Dictionary) -> void:
	lock()
	await camera.focus_on(Vector2(422, 222), 1.4, 2.5)
	await wait(3.5)
	adwa.play("idle")
	await wait(1.5)
	unlock()
