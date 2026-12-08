extends MemoryScene
## K4 · Wawancara, duduk berhadapan (GDD 9.4 momen 4.3; novel Bab 9).
## Pemain memilih pertanyaan, bukan jawaban. Jawaban Hasya tidak ditampilkan sebagai teks:
## hanya balon bergelombang lembut, emote ♪, dan anggukan kecil. Semua pilihan berujung sama.

@onready var adwa: Figure = $World/Adwa
@onready var hasya: Figure = $World/Hasya
@onready var ui: StoryUI = $StoryUI


func do_sit_down(_beat: Dictionary) -> void:
	adwa.face_target(hasya)
	hasya.face_target(adwa)
	Fx.sunbeam($World, Vector2(321.0, 60.0), 96.0, 210.0, 240.0, 0.0, Color("#FFE8B8"), 0.14)
	Fx.ambient_motes($World, Rect2(180.0, 110.0, 280.0, 160.0), "dust", 18)
	await wait(1.4)
	lock()
	AudioManager.duck_music(-6.0, 2.0)
	AudioManager.hasya_motif()
	await camera.focus_on(Vector2(321, 262), 1.18, 2.0)
	await wait(1.0)
	unlock()


func do_questions(beat: Dictionary) -> void:
	var remaining: Array = beat.get("options", []).duplicate()
	while not remaining.is_empty():
		var idx: int = await ui.show_choices(remaining)
		remaining.remove_at(idx)
		adwa.play("write")
		await wait(0.5)
		_note_emote()
		await ui.show_wave("hasya")
		Fx.burst($World, (adwa.global_position + hasya.global_position) * 0.5 + Vector2(0, -34), Color("#FFD89E"), 7)
		await hasya.nod()
		adwa.play("sit")
		await wait(0.6)
	await wait(0.8)
	AudioManager.duck_music(0.0, 3.0)
	camera.release_focus(2.0)
	await wait(1.0)


## ♪ kecil di atas Hasya (senyum, tanpa wajah).
func _note_emote() -> void:
	var s := Sprite2D.new()
	s.texture = preload("res://art/ui/emote_note.png")
	s.position = hasya.position + Vector2(8, -48)
	s.modulate.a = 0.0
	$World.add_child(s)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(s, "modulate:a", 0.9, 0.4)
	tw.parallel().tween_property(s, "position:y", s.position.y - 8.0, 2.4)
	tw.tween_property(s, "modulate:a", 0.0, 0.6)
	tw.tween_callback(s.queue_free)
