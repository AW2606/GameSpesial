extends MemoryScene
## K2 · Meja belajar, malam (GDD 9.2 momen 2.2; novel Bab 3).
## Layar laptop Adwa penuh tulisan merah. Teman sekamar: "Sudah dicek titik komanya?"
## Kuning masuk ke layar (CodeStage). Setelah titik koma kembali, keduanya tertawa.

@onready var laptop: Sprite2D = $World/Laptop
@onready var glow: PointLight2D = $World/ScreenGlow
@onready var adwa: Figure = $World/Adwa
@onready var roommate: Figure = $World/Roommate
@onready var screen_zone: TriggerZone = $World/ScreenZone
@onready var screen_hint: HintGlow = $World/ScreenHint
@onready var note_spot: Node2D = $World/NoteSpot

var _entered := false
var _page_touched := false
var _page_hint: HintGlow


func _ready() -> void:
	super._ready()
	_page_hint = HintGlow.new()
	_page_hint.position = note_spot.position
	_page_hint.radius = 0.65
	note_spot.get_parent().add_child(_page_hint)
	const WORLD_PROP := preload("res://scenes/shared/WorldProp.gd")
	var lamp_prop := WORLD_PROP.new()
	lamp_prop.prop_kind = "lamp"
	lamp_prop.target_light = get_node_or_null("World/DeskLight") as PointLight2D
	lamp_prop.caption_text = "Lampu meja tetap menyala sampai titik komanya ketemu."
	lamp_prop.position = ($World/DeskLamp as Node2D).position
	lamp_prop.float_y = -58.0
	$World.add_child(lamp_prop)
	var cup_prop := WORLD_PROP.new()
	cup_prop.prop_kind = "cup"
	cup_prop.caption_text = "Kopi begadang yang mulai menghangat di samping laptop."
	cup_prop.position = ($World/Cup as Node2D).position
	cup_prop.float_y = -58.0
	$World.add_child(cup_prop)
	if StoryRunner.is_past("memory_2", "2.2c"):
		_set_green()
		kuning.global_position = Vector2(266, 266)


func _set_green() -> void:
	laptop.texture = preload("res://art/sprites/laptop_green.png")
	glow.color = Color(0.5, 1.0, 0.62)
	glow.energy = 0.45


func do_red_screen(_beat: Dictionary) -> void:
	# merah. merah. merah. — biarkan pemain melihatnya sebentar
	await wait(2.0)


func do_enter_screen(_beat: Dictionary) -> void:
	screen_hint.activate()
	await screen_zone.wait_enter()
	_entered = true
	screen_hint.deactivate()
	lock()
	kuning.emote("!")
	AudioManager.chime(1174.66)
	await camera.focus_on(laptop.global_position + Vector2(0, -2), 3.2, 1.6)
	unlock()


func do_laugh(_beat: Dictionary) -> void:
	_set_green()
	await wait(1.0)
	if not is_inside_tree():
		return
	adwa.play("laugh")           # tertawa sampai perutku sakit
	await wait(0.5)
	if not is_inside_tree():
		return
	roommate.play("laugh")       # teman sekamarku ikut tertawa tanpa tahu persis apa yang lucu
	kuning.emote("♪")
	await wait(3.0)
	if not is_inside_tree():
		return
	adwa.play("sit")
	roommate.play("sit")
	var page := _spawn_page()
	var tree := get_tree()
	var ui := tree.get_first_node_in_group("story_ui") if tree else null
	if page != null:
		_page_touched = false
		page.collected_by.connect(func(_k: String, _id: String): _page_touched = true)
		objective("Baca halaman catatan di meja", "Berjalan ke kanan untuk menyentuh halaman catatan yang bersinar")
		_page_hint.activate()
		while not _page_touched:
			if not await wait_frame():
				return
		_page_hint.deactivate()
		while is_instance_valid(ui) and ui.is_showing():
			if not await wait_frame():
				return
		objective_done()
		await wait(0.8)
	else:
		await wait(0.8)
		if is_instance_valid(ui) and ui.has_method("show_note"):
			var note := StoryRunner.get_note("n03")
			if not note.is_empty():
				await ui.show_note({"lines": note.get("lines", [])})


func _spawn_page() -> Collectible:
	if "n03" in GameState.notes_found:
		return null
	var c := Collectible.new()
	c.kind = "note"
	c.id = "n03"
	c.position = note_spot.position
	note_spot.get_parent().add_child(c)
	return c


func debug_complete() -> void:
	if not _entered:
		kuning.global_position = screen_zone.global_position
	elif not _page_touched:
		kuning.global_position = note_spot.global_position
