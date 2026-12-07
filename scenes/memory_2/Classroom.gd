extends MemoryScene
## K2 · Kelas pertama di GKU 1, pagi (GDD 9.2 momen 2.1).
## Dosen masuk membawa laptop penuh stiker. Pensil kuning ada di atas lemari dekat meja dosen.

@onready var dosen: Figure = $World/Dosen
@onready var laptop: Sprite2D = $World/Laptop
@onready var door_zone: TriggerZone = $World/DoorZone
@onready var door_hint: HintGlow = $World/DoorHint

const DOSEN_STAND := 196.0


func _ready() -> void:
	super._ready()
	if StoryRunner.is_past("memory_2", "2.1"):
		dosen.global_position.x = DOSEN_STAND
		laptop.visible = true
	else:
		laptop.visible = false


func do_class_intro(_beat: Dictionary) -> void:
	lock()
	await wait(1.2)
	await dosen.walk_to(150.0)
	laptop.visible = true                 # laptop yang stikernya hampir menutupi seluruh permukaan
	AudioManager.step("wood")
	await wait(0.5)
	await dosen.walk_to(DOSEN_STAND)
	dosen.facing = 1                      # menatap kami sebentar
	await wait(1.0)
	unlock()


## Kuliah pertama: simbol-simbol kode melayang dari papan; Kuning menangkapnya untuk buku catatan Adwa.
var _swarm: CatchSwarm


func do_catch_notes(_beat: Dictionary) -> void:
	if StoryRunner.is_past("memory_2", "2.1c"):
		return
	_swarm = CatchSwarm.new()
	_swarm.area = Rect2(120, 206, 420, 46)
	_swarm.count = 6
	$World.add_child(_swarm)
	_swarm.start($World/Adwa)
	_swarm.caught.connect(func(_i): $World/Adwa.nod())
	await _swarm.wait_all()
	await wait(0.6)
	kuning.emote("♪")


func do_leave_class(_beat: Dictionary) -> void:
	door_hint.activate()
	await door_zone.wait_enter()
	door_hint.deactivate()
	kuning.emote("♪")
	await wait(0.4)


func debug_complete() -> void:
	if _swarm and _swarm.done < _swarm.count:
		_swarm.debug_finish()
		return
	kuning.global_position = door_zone.global_position
