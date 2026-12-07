extends MemoryScene
## K3 · Gazebo kampus: tawaran kamar (GDD 9.3 momen 3.4; novel Bab 7). Otomatis setelah Kuning mendekat.

@onready var adwa: Figure = $World/Adwa
@onready var nov: Figure = $World/Novalino
@onready var meet_zone: TriggerZone = $World/MeetZone
@onready var meet_hint: HintGlow = $World/MeetHint
@onready var exit_zone: TriggerZone = $World/Exit
@onready var exit_hint: HintGlow = $World/ExitHint
@onready var page_spot: Node2D = $World/PageSpot


func _ready() -> void:
	super._ready()
	if StoryRunner.is_past("memory_3", "3.4"):
		kuning.global_position = Vector2(400, 298)


func do_offer(_beat: Dictionary) -> void:
	meet_hint.activate()
	await meet_zone.wait_enter()
	meet_hint.deactivate()
	lock()
	await camera.focus_on(Vector2(320, 250), 1.1, 1.6)
	await wait(0.8)
	unlock()


func do_leave_gazebo(_beat: Dictionary) -> void:
	# bahuku turun dari ketinggian yang tidak kusadari
	adwa.play("laugh")
	await wait(1.4)
	adwa.play("laptop")
	camera.release_focus(1.6)
	if not "n06" in GameState.notes_found:
		var c := Collectible.new()
		c.kind = "note"
		c.id = "n06"
		c.position = page_spot.position
		$World.add_child(c)
	exit_hint.activate()
	objective("Tinggalkan gazebo", "Berjalan ke jalan keluar yang bersinar")
	await exit_zone.wait_enter()
	objective_done()
	exit_hint.deactivate()


func debug_complete() -> void:
	match StoryRunner.current_beat:
		"3.4":
			kuning.global_position = meet_zone.global_position
		"3.4b":
			kuning.global_position = exit_zone.global_position
