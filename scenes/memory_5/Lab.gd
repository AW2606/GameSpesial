extends MemoryScene
## K5 · Praktikum, meja bertiga (GDD 9.5 momen 5.4; novel Bab 16).
## Mereka berdua sudah di sana. Adwa datang, mengangguk; ia membalas dengan anggukan kecil.
## Kuning duduk di meja. Adwa terus menatap layar, karena ia berusaha tidak melihat.

@onready var adwa: Figure = $World/Adwa
@onready var hasya: Figure = $World/Hasya
@onready var friend: Figure = $World/Friend
@onready var table_zone: TriggerZone = $World/TableZone
@onready var table_hint: HintGlow = $World/TableHint
@onready var exit_zone: TriggerZone = $World/Exit
@onready var exit_hint: HintGlow = $World/ExitHint

const SEAT_X := 252.0


func _ready() -> void:
	super._ready()
	if StoryRunner.is_past("memory_5", "5.4"):
		_seat_adwa()


func _seat_adwa() -> void:
	adwa.stop_walking()
	adwa.global_position.x = SEAT_X
	adwa.facing = 1
	adwa.play("laptop")


func do_sit_table(_beat: Dictionary) -> void:
	await wait(0.8)
	# kali ini aku bukan yang pertama tiba
	await adwa.walk_to(SEAT_X, 34.0)
	adwa.facing = 1
	adwa.play("sit")
	await wait(0.5)
	await adwa.nod()
	await wait(0.4)
	await hasya.nod()
	await wait(0.6)
	adwa.play("laptop")
	table_hint.activate()
	await table_zone.wait_enter()
	table_hint.deactivate()
	lock()
	await wait(0.3)
	kuning.sit_down()
	await camera.focus_on(Vector2(340, 254), 1.6, 2.2)
	await wait(1.6)
	unlock()


func do_leave_lab(_beat: Dictionary) -> void:
	camera.release_focus(2.0)
	await wait(1.0)
	exit_hint.activate()
	objective("Keluar dari lab", "Berjalan ke pintu yang bersinar")
	await exit_zone.wait_enter()
	objective_done()
	exit_hint.deactivate()


func debug_complete() -> void:
	match StoryRunner.current_beat:
		"5.4":
			_seat_adwa()
			kuning.global_position = table_zone.global_position
		"5.4b":
			kuning.global_position = exit_zone.global_position
