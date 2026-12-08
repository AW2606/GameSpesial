extends Node
## Musik (stem adaptif + crossfade), suasana latar, dan kolam SFX (GDD 8).

const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"
const BUS_AMB := "Ambience"
## Titik dasar mixing: latar lebih pelan dari musik, SFX lembut tapi jelas (GDD 8.3 Mixing).
## Diukur dengan tools/loudness.py: campuran musik penuh -17 LUFS di file, latar -24 LUFS.
## Pada volume bawaan (musik 0.8, latar 0.7) musik sekitar -18 LUFS dan latar biasa (offset
## adegan sekitar -12 dB) sekitar -31 LUFS, jadi latar kira-kira 12 dB di bawah musik.
const BUS_BASE_DB := {"Music": 1.0, "SFX": 2.0, "Ambience": 8.0}
const SFX_POOL_SIZE := 12
const STEM_FADE := 2.0

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_next := 0
var _stems: Array[AudioStreamPlayer] = []
var _stem_tweens: Array = []
var _amb_layers: Dictionary = {}   # nama -> AudioStreamPlayer
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	for bus in [BUS_MUSIC, BUS_SFX, BUS_AMB]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus)
			AudioServer.set_bus_send(idx, "Master")
	# Limiter lembut di Master supaya tidak ada clipping (GDD 17).
	var master := AudioServer.get_bus_index("Master")
	if AudioServer.get_bus_effect_count(master) == 0:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -1.0
		AudioServer.add_bus_effect(master, lim)
	for i in SFX_POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = BUS_SFX
		add_child(p)
		_sfx_pool.append(p)
	GameState.settings_changed.connect(_on_settings_changed)
	_on_settings_changed(GameState.settings)


func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func _on_settings_changed(s: Dictionary) -> void:
	_set_bus(BUS_MUSIC, s.get("music_volume", 0.8))
	_set_bus(BUS_SFX, s.get("sfx_volume", 0.8))
	_set_bus(BUS_AMB, s.get("ambience_volume", 0.7))


func _set_bus(bus: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus)
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, linear <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.001)) + BUS_BASE_DB.get(bus, 0.0))


# ---------------------------------------------------------------- SFX

func play_sfx(stream: AudioStream, volume_db: float = 0.0, pitch: float = 1.0, bus: String = BUS_SFX) -> AudioStreamPlayer:
	if stream == null:
		return null
	var p := _sfx_pool[_sfx_next]
	_sfx_next = (_sfx_next + 1) % _sfx_pool.size()
	p.bus = bus
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch
	p.play()
	return p


func random_pentatonic(low: int = 2, high: int = 7) -> float:
	return GameConfig.PENTATONIC_HZ[_rng.randi_range(low, high)]


func pip() -> void:
	play_sfx(Synth.pip(random_pentatonic(3, 7)), -6.0)


func pup() -> void:
	play_sfx(Synth.pup(196.0), -4.0, _rng.randf_range(0.95, 1.05))


func step(surface: String = "grass") -> void:
	play_sfx(Synth.step(surface, _rng.randi_range(0, 2)), -14.0, _rng.randf_range(0.95, 1.05))


func chime(freq: float = 0.0) -> void:
	play_sfx(Synth.chime(freq if freq > 0.0 else random_pentatonic(5, 8) * 2.0), -8.0)


func piano_note(freq: float, volume_db: float = -8.0) -> void:
	play_sfx(Synth.piano(freq), volume_db, 1.0, BUS_MUSIC)


# ---------------------------------------------------------------- File

var _file_cache: Dictionary = {}

## Muat stream dari file (Ogg/WAV). loop=true untuk musik & suasana.
func stream(path: String, loop: bool = false) -> AudioStream:
	var key := path + ("#loop" if loop else "")
	if _file_cache.has(key):
		return _file_cache[key]
	var s: AudioStream = load(path)
	if s == null:
		push_warning("Audio tidak ditemukan: " + path)
		return null
	if loop:
		s = s.duplicate()
		if s is AudioStreamOggVorbis:
			s.loop = true
		elif s is AudioStreamWAV:
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * s.mix_rate)
	_file_cache[key] = s
	return s


func sfx_file(path: String, volume_db: float = 0.0, pitch_jitter: float = 0.0) -> AudioStreamPlayer:
	var pitch := 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
	return play_sfx(stream(path), volume_db, pitch)


func pencil() -> void:
	sfx_file("res://audio/sfx/pencil_%d.ogg" % _rng.randi_range(0, 2), -18.0, 0.08)


func page_flip() -> void:
	sfx_file("res://audio/sfx/page_flip.ogg", -6.0, 0.05)


## Dunia menguning (GDD 8.3): desiran naik, lalu lonceng kecil di puncaknya.
func warm_swell() -> void:
	sfx_file("res://audio/sfx/warm_swell.ogg", -6.0)
	get_tree().create_timer(1.3).timeout.connect(func(): play_sfx(Synth.chime(1760.0), -14.0))


func phone_murmur() -> void:
	sfx_file("res://audio/sfx/phone_murmur_%d.ogg" % _rng.randi_range(0, 2), -10.0, 0.04)


func phone_ring() -> void:
	play_sfx(Synth.ringtone(), -8.0, 1.0, BUS_SFX)
	vibrate()


func call_answer() -> void:
	play_sfx(Synth.call_click(true), -6.0, 1.0, BUS_SFX)


func call_hangup() -> void:
	play_sfx(Synth.call_click(false), -8.0, 1.0, BUS_SFX)


## Ting kristal + desir kecil (ambil benda kuning).
func pickup_item() -> void:
	chime(1174.66)
	sfx_file("res://audio/sfx/page_flip.ogg", -16.0, 0.2)


## Kertas dibalik + denting sesuai skala (ambil halaman catatan).
func pickup_note() -> void:
	page_flip()
	piano_note(random_pentatonic(5, 8), -10.0)


# ---------------------------------------------------------------- Tema Hasya & [Sapa] (GDD 8.1, 8.3, 10)

## Tema Hasya: setiap kali ia muncul hanya 2 nada pertama, samar, lewat kotak musik (D mayor, tempo 72).
const HASYA_THEME := [369.99, 440.0, 587.33, 554.37, 493.88, 440.0, 369.99, 0.0,
		392.0, 440.0, 493.88, 440.0, 369.99, 329.63, 293.66]

func hasya_motif(volume_db: float = -12.0) -> void:
	play_sfx(Synth.music_box(HASYA_THEME[0]), volume_db, 1.0, BUS_MUSIC)
	await get_tree().create_timer(60.0 / 72.0).timeout
	play_sfx(Synth.music_box(HASYA_THEME[1]), volume_db - 2.0, 1.0, BUS_MUSIC)


## [Sapa] muncul: napas pelan + nada kotak musik pertama.
func sapa_appear() -> void:
	sfx_file("res://audio/sfx/breath.ogg", -12.0)
	play_sfx(Synth.music_box(HASYA_THEME[0]), -14.0, 1.0, BUS_MUSIC)


## [Sapa] gagal ("hampir"): nada yang tidak diselesaikan dan langkah yang berhenti.
func sapa_almost() -> void:
	sfx_file("res://audio/sfx/almost.ogg", -8.0)


## K5.10: dua nada… lalu nada ketiga, untuk pertama kalinya.
func hasya_motif3(volume_db: float = -11.0) -> void:
	for i in 3:
		play_sfx(Synth.music_box(HASYA_THEME[i]), volume_db - (2.0 if i == 1 else 0.0), 1.0, BUS_MUSIC)
		await get_tree().create_timer(60.0 / 72.0 * (1.0 if i < 1 else 1.6)).timeout


## K5.11: [Sapa] berhasil. Akor hangat + Tema Hasya utuh, lalu diulang piano dan pad (satu kali, tidak loop).
var _theme_player: AudioStreamPlayer

func play_hasya_theme(volume_db: float = -3.0) -> void:
	stop_music(1.2)
	_theme_player = play_sfx(stream("res://audio/music/hasya_theme.ogg"), volume_db, 1.0, BUS_MUSIC)


func stop_hasya_theme(fade: float = 3.0) -> void:
	if is_instance_valid(_theme_player) and _theme_player.playing:
		var p := _theme_player
		var tw := create_tween()
		tw.tween_property(p, "volume_db", -60.0, fade)
		tw.tween_callback(p.stop)


## Getar ponsel pelan (notifikasi chat, GDD 8.3).
func vibrate() -> void:
	sfx_file("res://audio/sfx/vibrate.ogg", -8.0)
	haptic(65)


func haptic(ms: int = 35) -> void:
	if not GameState.reduce_motion():
		Input.vibrate_handheld(ms)


## Kode berhasil: dua nada naik yang memuaskan. Kode tanpa error tapi "diam": satu bip rendah.
func code_ok() -> void:
	play_sfx(Synth.music_box(587.33), -6.0)
	await get_tree().create_timer(0.18).timeout
	play_sfx(Synth.music_box(880.0), -6.0)


func code_low() -> void:
	play_sfx(Synth.pip(196.0), -14.0, 0.8)


# ---------------------------------------------------------------- Musik (stem)

var music_key := ""
var _active_layers := 1
var _duck_db := 0.0

## Musik meredup (mis. saat Hasya lewat). 0 = normal.
func duck_music(db: float, fade: float = 1.5) -> void:
	_duck_db = db
	_apply_layers(fade)

## Mainkan musik berlapis dari daftar path. Kalau key sama sedang berputar, hanya atur lapisan.
func play_music_files(key: String, paths: Array, active: int = 1) -> void:
	if key == music_key and not _stems.is_empty():
		set_music_layers(active)
		return
	var streams := []
	for p in paths:
		streams.append(stream(p, true))
	play_music(streams, active)
	music_key = key


## stems: AudioStream per lapisan; active: berapa lapisan yang langsung terdengar.
func play_music(stems: Array, active: int = 1) -> void:
	stop_music(1.0)
	for i in stems.size():
		var p := _make_player(BUS_MUSIC)
		p.stream = stems[i]
		p.volume_db = -60.0
		p.play()
		_stems.append(p)
		_stem_tweens.append(null)
	set_music_layers(active)


func set_music_layers(active: int) -> void:
	_active_layers = active
	_apply_layers(STEM_FADE)


func _apply_layers(fade: float) -> void:
	for i in _stems.size():
		var target := _duck_db if i < _active_layers else -60.0
		if _stem_tweens[i]:
			_stem_tweens[i].kill()
		var tw := create_tween()
		tw.tween_property(_stems[i], "volume_db", target, fade)
		_stem_tweens[i] = tw


func stop_music(fade: float = STEM_FADE) -> void:
	music_key = ""
	_duck_db = 0.0
	for i in _stems.size():
		var p := _stems[i]
		if _stem_tweens[i]:
			_stem_tweens[i].kill()
		if fade <= 0.0:
			p.queue_free()
		else:
			var tw := create_tween()
			tw.tween_property(p, "volume_db", -60.0, fade)
			tw.tween_callback(p.queue_free)
	_stems.clear()
	_stem_tweens.clear()


# ---------------------------------------------------------------- Suasana latar

var _amb_tweens: Dictionary = {}

## Satu lapisan suasana bernama (mis. "wind", "rain"). Bisa beberapa sekaligus.
## stream boleh AudioStream, path (String), atau "synth:wind" / "synth:crickets". null = pudarkan.
func set_ambience(layer_name: String, s: Variant, volume_db: float = 0.0, fade: float = 2.0) -> void:
	if s is String and s == "synth:wind":
		s = Synth.wind_loop()
	elif s is String and s == "synth:crickets":
		s = Synth.cricket_loop()
	elif s is String:
		s = stream(s, true)
	var p: AudioStreamPlayer = _amb_layers.get(layer_name)
	if p == null:
		p = _make_player(BUS_AMB)
		_amb_layers[layer_name] = p
	if _amb_tweens.get(layer_name):
		_amb_tweens[layer_name].kill()
	var tw := create_tween()
	_amb_tweens[layer_name] = tw
	if s == null:
		tw.tween_property(p, "volume_db", -60.0, fade)
		tw.tween_callback(p.stop)
		return
	if p.stream != s or not p.playing:
		p.stream = s
		p.volume_db = -60.0
		p.play()
	tw.tween_property(p, "volume_db", volume_db, fade)


func clear_ambience(fade: float = 2.0, keep: Array = []) -> void:
	for k in _amb_layers.keys():
		if not k in keep:
			set_ambience(k, null, 0.0, fade)
