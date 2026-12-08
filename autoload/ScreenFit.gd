extends Node
## Layar penuh di semua rasio (16:9 laptop, 19.5:9 / 20:9 HP).
## Proyek memakai stretch aspect "expand": tinggi dunia tetap 360, lebarnya ikut layar (mis. 800 di HP 20:9).
## Semua tata letak lama dirancang untuk lebar 640, jadi di sini:
##  - CanvasLayer (UI) digeser ke tengah: offset.x = margin = (lebar - 640) / 2.
##    Lapisan yang mengatur tepinya sendiri diberi grup "screen_fit_skip" (StoryUI, Controls, NotebookMenu, WorldGrade, LaptopHud).
##  - Control yang menutupi lebar 640 penuh (latar, tirai, teks rata tengah) dilebarkan menutupi seluruh layar.
##  - Kamera: ruangan yang lebih sempit dari layar ditaruh di tengah (lihat CameraRig.set_room_limits).
## Di laptop 16:9 margin = 0, jadi tidak ada yang berubah.

const BASE_W := 640.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_on_node_added)
	get_tree().root.size_changed.connect(_refit_all)
	if OS.has_feature("mobile"):
		# HP: sembunyikan status bar & bar navigasi (immersive), layar penuh dari tepi ke tepi.
		# Dipanggil ulang setelah activity Android siap; panggilan terlalu awal bisa diabaikan.
		_immersive()
		await get_tree().process_frame
		_immersive()
		await get_tree().create_timer(1.0).timeout
		_immersive()
		# status bar Android bisa muncul lagi (usapan tepi layar, notifikasi): pasang ulang
		# setiap pindah adegan, saat layar sedang tertutup transisi.
		var router := get_tree().root.get_node_or_null("SceneRouter")
		if router and router.has_signal("transition_started"):
			router.transition_started.connect(func(_p):
				await get_tree().create_timer(0.45).timeout
				_immersive())


func _immersive() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _notification(what: int) -> void:
	# kembali dari aplikasi lain: Android bisa memunculkan lagi status bar
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and OS.has_feature("mobile"):
		_immersive()


static func view_w(n: Node) -> float:
	if n == null or not n.is_inside_tree():
		return BASE_W
	return n.get_viewport().get_visible_rect().size.x


func margin() -> float:
	return maxf(0.0, (get_viewport().get_visible_rect().size.x - BASE_W) / 2.0)


func _on_node_added(n: Node) -> void:
	if n is CanvasLayer or n is Control:
		_fit.call_deferred(n)
	elif n is Parallax2D:
		# lapisan berulang (awan, kota, pohon, rumput) harus cukup diulang untuk layar lebar
		var px := n as Parallax2D
		if px.repeat_size.x > 0.0 and px.repeat_times < 3:
			px.repeat_times = 3


func _refit_all() -> void:
	var sc := get_tree().current_scene
	if sc:
		_fit_tree(sc)


func _fit_tree(n: Node) -> void:
	_fit(n)
	for c in n.get_children():
		_fit_tree(c)


func _skipped(layer: CanvasLayer) -> bool:
	return layer.is_in_group("screen_fit_skip") or layer == get_tree().root.get_node_or_null("Controls")


func _layer_of(n: Node) -> CanvasLayer:
	var p := n.get_parent()
	while p:
		if p is CanvasLayer:
			return p
		p = p.get_parent()
	return null


func _fit(n: Node) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree():
		return
	var m := margin()
	if n is CanvasLayer:
		var l := n as CanvasLayer
		if not _skipped(l) and l.follow_viewport_enabled == false:
			l.offset.x = m
		return
	var c := n as Control
	if c == null:
		return
	var layer := _layer_of(c)
	if layer and _skipped(layer):
		return
	# hanya Control "akar", atau anak langsung dari wadah transparan selebar layar
	var par := c.get_parent() as Control
	if par and not (par.anchor_left == 0.0 and par.anchor_right == 1.0):
		return
	var in_layer := layer != null
	if c.anchor_left == 0.0 and c.anchor_right == 1.0:
		# terjangkar selebar layar: di lapisan yang digeser, geser balik supaya tetap menutup 0..lebar
		# latar/tirai tanpa anak: geser balik. Wadah berisi tata letak 640: biarkan (isinya ikut ke tengah).
		if in_layer and _is_backdrop(c):
			if not c.has_meta("sf_base_left"):
				c.set_meta("sf_base_left", c.offset_left)
				c.set_meta("sf_base_right", c.offset_right)
			c.offset_left = float(c.get_meta("sf_base_left")) - m
			c.offset_right = float(c.get_meta("sf_base_right")) - m
		return
	if c.anchor_left != c.anchor_right:
		return
	if not c.has_meta("sf_base_pos_x"):
		var r := Rect2(c.position, c.size)
		if r.position.x <= 0.5 and r.end.x >= BASE_W - 0.5 and r.size.x <= BASE_W + 40.0:
			c.set_meta("sf_base_pos_x", c.position.x)
			c.set_meta("sf_base_size_x", c.size.x)
	if c.has_meta("sf_base_pos_x"):
		c.position.x = float(c.get_meta("sf_base_pos_x")) - m
		c.size.x = float(c.get_meta("sf_base_size_x")) + m * 2.0


## Control yang mengatur isinya sendiri relatif ke lebar layar (latar, label rata tengah, container) → geser balik.
## Hanya Control polos berisi anak yang diposisikan manual (tata letak 640) yang dibiarkan ikut ke tengah.
func _is_backdrop(c: Control) -> bool:
	if c.get_class() != "Control":
		return true
	for k in c.get_children():
		if k is CanvasItem:
			return false
	return true
