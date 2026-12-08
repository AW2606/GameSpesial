extends MemoryScene
## K3 · Malam di kamar baru (GDD 9.3 momen 3.6; novel Bab 7–8). Satu kamar, satu jendela, satu meja.
## Di luar jendela daun-daun gugur; saat warmth naik ke 0.55, daun-daun itu berwarna kuning keemasan.

@onready var adwa: Figure = $World/Adwa
@onready var page_spot: Node2D = $World/PageSpot

var _page_touched := false
var _page_hint: HintGlow


func _ready() -> void:
	super._ready()
	_page_hint = HintGlow.new()
	_page_hint.position = page_spot.position
	_page_hint.radius = 0.65
	$World.add_child(_page_hint)


func do_night_desk(_beat: Dictionary) -> void:
	await wait(1.0)
	if not is_inside_tree():
		return
	if not "n07" in GameState.notes_found:
		var c := Collectible.new()
		c.kind = "note"
		c.id = "n07"
		c.position = page_spot.position
		$World.add_child(c)
		_page_touched = false
		c.collected_by.connect(func(_k: String, _id: String): _page_touched = true)
		objective("Baca catatan Adwa di kamar baru", "Lompat ke atas meja melalui kursi untuk menyentuh halaman yang bersinar")
		_page_hint.activate()
		while not _page_touched:
			if not await wait_frame():
				return
		_page_hint.deactivate()
		var tree := get_tree()
		var ui := tree.get_first_node_in_group("story_ui") if tree else null
		while is_instance_valid(ui) and ui.is_showing():
			if not await wait_frame():
				return
		objective_done()
	await wait(0.8)


func do_close_memory(_beat: Dictionary) -> void:
	lock()
	await camera.focus_on(Vector2(422, 222), 1.4, 2.5)
	await wait(3.5)
	adwa.play("idle")
	await wait(1.5)
	unlock()


func debug_complete() -> void:
	if not _page_touched:
		kuning.global_position = page_spot.global_position
