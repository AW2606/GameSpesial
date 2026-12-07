extends Node
## Rancangan ulang: menukar gambar pixel lama ke versi halus secara otomatis, di semua scene.
## - res://art/bg/<x>.png  → res://art/painted/pal<N>/<x>.png  (lapisan lukis sesuai palet langit scene), atau
## - res://art/<dir>/<x>.png → res://art/smooth/<dir>/<x>.png   (versi halus 4x dari tools/smooth_sprites.py).
## Tekstur pengganti 4x lebih besar, jadi skala node dibagi 4 (anak-anaknya dikompensasi).

const K := 4.0
const MOBILE_SIZES := "res://art/mobile/sizes.json"

var _busy := false
## HP: pakai set setengah resolusi dari art/mobile (tools/make_mobile_art.py) supaya RAM tidak jebol.
## Laptop bisa mencobanya dengan argumen  -- --mobile-art
var mobile_art := false
var _sizes := {}
var _cache := {}


func _ready() -> void:
	mobile_art = OS.has_feature("mobile") or "--mobile-art" in OS.get_cmdline_user_args()
	if mobile_art and FileAccess.file_exists(MOBILE_SIZES):
		var d = JSON.parse_string(FileAccess.get_file_as_string(MOBILE_SIZES))
		if d is Dictionary:
			_sizes = d
	if _sizes.is_empty():
		mobile_art = false
	get_tree().node_added.connect(_on_node_added)


## Muat gambar lukis/halus. Di HP mengembalikan versi setengah resolusi yang "mengaku" berukuran asli,
## jadi skala, region dan posisi di scene tidak perlu diubah.
func tex(path: String) -> Texture2D:
	if mobile_art and _sizes.has(path):
		var mp := path.replace("res://art/", "res://art/mobile/")
		var wr: WeakRef = _cache.get(mp)
		if wr and wr.get_ref():
			return wr.get_ref()
		var img = load(mp)
		if img is Image:
			var t := ImageTexture.create_from_image(img)
			var sz: Array = _sizes[path]
			t.set_size_override(Vector2i(int(sz[0]), int(sz[1])))
			t.set_meta("src", path)
			_cache[mp] = weakref(t)
			return t
	return load(path)


## Ada gambar lukis/halus untuk jalur ini? (di HP, yang asli 4x tidak ikut di APK)
func has(path: String) -> bool:
	if mobile_art and _sizes.has(path):
		return true
	return ResourceLoader.exists(path)


static func src_path(t: Texture2D) -> String:
	if t == null:
		return ""
	if t.has_meta("src"):
		return str(t.get_meta("src"))
	return t.resource_path


func _on_node_added(n: Node) -> void:
	if n is Sprite2D:
		_sprite(n as Sprite2D)
		if not (n as Sprite2D).texture_changed.is_connected(_on_tex_changed):
			(n as Sprite2D).texture_changed.connect(_on_tex_changed.bind(n))
	elif n is TextureRect:
		_rect(n as TextureRect)


## Cari palet langit (ParallaxSky) milik scene tempat node ini berada.
func _palette(n: Node) -> int:
	var p: Node = n
	while p:
		var sky := p.get_node_or_null("ParallaxSky")
		if sky and "palette" in sky:
			return int(sky.get("palette"))
		p = p.get_parent()
	return -1


func _replacement(n: Node, cur: Texture2D) -> Dictionary:
	if cur == null:
		return {}
	var path := cur.resource_path
	if not path.begins_with("res://art/") or path.begins_with("res://art/smooth/") or path.begins_with("res://art/painted/"):
		return {}
	var file := path.get_file()
	if path.begins_with("res://art/bg/"):
		var pal := _palette(n)
		if pal >= 0:
			var pp := "res://art/painted/pal%d/%s" % [pal, file]
			if has(pp):
				return {"tex": tex(pp), "painted": true}
	var sp := path.replace("res://art/", "res://art/smooth/")
	if has(sp):
		return {"tex": tex(sp), "painted": false}
	return {}


func _sprite(s: Sprite2D) -> void:
	if _busy or s.has_meta("smooth"):
		return
	var r := _replacement(s, s.texture)
	if r.is_empty():
		return
	_busy = true
	s.texture = r["tex"]
	_busy = false
	s.set_meta("smooth", true)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.scale /= K
	s.offset *= K
	if s.region_enabled:
		s.region_rect = Rect2(s.region_rect.position * K, s.region_rect.size * K)
	if r["painted"]:
		# lapisan lukis sudah berwarna sendiri: hapus pencerah warna lama
		s.modulate = Color(1, 1, 1, s.modulate.a)
	for c in s.get_children():
		if c is Node2D:
			(c as Node2D).position *= K
			(c as Node2D).scale *= K
		elif c is Control:
			# mis. tulisan tangan di buku prolog: tanpa ini teksnya mengecil 4x dan bergeser
			(c as Control).position *= K
			(c as Control).scale *= K


func _on_tex_changed(s: Sprite2D) -> void:
	if _busy or not is_instance_valid(s):
		return
	if not s.has_meta("smooth"):
		_sprite(s)
		return
	var r := _replacement(s, s.texture)
	if not r.is_empty():
		_busy = true
		s.texture = r["tex"]
		_busy = false
		return
	var path := src_path(s.texture)
	if path.begins_with("res://art/smooth/") or path.begins_with("res://art/painted/pal"):
		return
	# tekstur baru tidak punya versi halus: kembalikan skala aslinya
	s.remove_meta("smooth")
	s.scale *= K
	s.offset /= K
	for c in s.get_children():
		if c is Node2D:
			(c as Node2D).position /= K
			(c as Node2D).scale /= K
		elif c is Control:
			(c as Control).position /= K
			(c as Control).scale /= K


func _rect(t: TextureRect) -> void:
	if t.has_meta("smooth"):
		return
	var r := _replacement(t, t.texture)
	if r.is_empty():
		return
	var sz := t.size
	if sz == Vector2.ZERO and t.texture:
		sz = t.texture.get_size()
	t.set_meta("smooth", true)
	t.texture = r["tex"]
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.custom_minimum_size = sz
	t.size = sz
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
