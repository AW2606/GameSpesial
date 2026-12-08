extends Node
## Titik awal: Pembuka saat pertama kali, selanjutnya layar judul.
## Argumen uji:  -- --testroom   (ruang uji M1)   ·   -- --autotest   (uji jalan otomatis K1)


func _ready() -> void:
	var tree := get_tree()
	if tree == null:
		return
	await tree.process_frame
	if not is_inside_tree():
		return
	tree = get_tree()
	if tree == null:
		return
	var args := OS.get_cmdline_user_args()
	if "--autotest" in args:
		var t: Node = load("res://scenes/test/AutoTest.gd").new()
		t.name = "AutoTest"
		tree.root.add_child(t)
		return
	if "--playtest" in args:
		var pt: Node = load("res://scenes/test/PlayTest.gd").new()
		pt.name = "PlayTest"
		tree.root.add_child(pt)
		return
	if "--testroom" in args:
		SceneRouter.goto("res://scenes/test/TestRoom.tscn", 1.2)
	elif not GameState.get_flag("prologue_done"):
		StoryRunner.play("prologue")
	else:
		SceneRouter.goto(StoryRunner.MENU_SCENE, 1.4)
