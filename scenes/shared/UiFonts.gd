class_name UiFonts
extends RefCounted
## Font dan ukuran teks (GDD 7.7). Semua OFL, lihat CREDITS.md.

const HAND := preload("res://fonts/Caveat-Variable.ttf")      ## narasi tulisan tangan
const CHAT := preload("res://fonts/Kalam-Regular.ttf")        ## dialog, chat, label
const CHAT_BOLD := preload("res://fonts/Kalam-Bold.ttf")
const UI := preload("res://fonts/Nunito-Variable.ttf")        ## UI kecil

## Font monospace untuk kode (K5): diambil dari sistem pemain, tidak dibundel.
## Windows: Consolas/Cascadia Mono; Linux: DejaVu Sans Mono; Android/web: monospace bawaan.
static var _mono: SystemFont

static func mono() -> Font:
	if _mono == null:
		_mono = SystemFont.new()
		_mono.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "DejaVu Sans Mono", "Liberation Mono",
				"Menlo", "Courier New", "monospace"])
		_mono.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return _mono


const INK := Color("#2A2440")         ## tinta biru tua di kertas
const CREAM := Color("#F7EEDC")


## Pengali ukuran dari pengaturan "ukuran teks".
static func scale() -> float:
	return 1.2 if GameState.settings.get("text_size", "normal") == "besar" else 1.0


static func size(base: int) -> int:
	return int(round(base * scale()))
