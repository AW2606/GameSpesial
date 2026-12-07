extends MemoryScene
## "Jalan-jalan" (GDD 9.6 langkah 7): jalan setapak senja tanpa cerita, untuk santai.
## Muncul di menu setelah Penutup. Berjalan sampai ujung kanan untuk kembali ke menu.

const MENU := "res://scenes/menu/MainMenu.tscn"

@onready var exit_zone: TriggerZone = $World/Exit
@onready var exit_hint: HintGlow = $World/ExitHint


func _ready() -> void:
	super._ready()
	exit_hint.delay = 40.0
	exit_hint.activate()
	await exit_zone.wait_enter()
	exit_hint.deactivate()
	SceneRouter.goto(MENU, 1.6)
