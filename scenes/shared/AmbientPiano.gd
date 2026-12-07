class_name AmbientPiano
extends Node
## Piano lembut generatif sementara: nada jarang dari akor D mayor yang tenang (GDD 8.1).
## Bukan Tema Hasya — melodi itu disimpan untuk momen-momennya sendiri.

@export var min_gap := 2.2
@export var max_gap := 4.8
@export var volume_db := -13.0

# Progresi D – Bm – G – A, tiap akor beberapa siklus
const CHORDS := [
	[146.83, 293.66, 369.99, 440.00, 587.33],
	[123.47, 246.94, 293.66, 369.99, 493.88],
	[98.00, 196.00, 293.66, 392.00, 493.88],
	[110.00, 220.00, 329.63, 440.00, 554.37],
]

var _chord := 0
var _count := 0
var _timer := 1.5
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = _rng.randf_range(min_gap, max_gap)
	var notes: Array = CHORDS[_chord]
	if _count == 0:
		AudioManager.piano_note(notes[0], volume_db - 2.0)   # bass di awal akor
	AudioManager.piano_note(notes[_rng.randi_range(1, notes.size() - 1)], volume_db)
	if _rng.randf() < 0.25:
		AudioManager.piano_note(notes[_rng.randi_range(2, notes.size() - 1)], volume_db - 5.0)
	_count += 1
	if _count >= 3:
		_count = 0
		_chord = (_chord + 1) % CHORDS.size()
