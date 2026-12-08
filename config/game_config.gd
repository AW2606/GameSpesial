class_name GameConfig
extends RefCounted
## Konstanta global (GDD Bagian 0.4, 4, 7.3, 9.6).

const CREATURE_NAME := "Kuning"

# Kredit — mengikuti keinginan penulis (GDD 9.6).
const CREDIT_STORY := "Adwa"
const CREDIT_FOR := "Hasya"
const CREDIT_DATE := "8 Desember 2026"

const DEDICATION_TITLE := "Untukmu, di balik layar ini"
const DEDICATION_LINES: Array[String] = [
	"Terima kasih sudah berjalan pelan bersama Kuning, menyusuri setiap kenangan dari gerbang pertama sampai senja di jalan setapak.",
	"Setiap hal kuning kecil yang kamu kumpulkan di sini adalah pengingat betapa detail-detail sederhana tentangmu selalu tinggal lebih lama.",
	"Tidak ada yang perlu buru-buru. Kamu boleh memutar ulang kenangan atau lagunya kapan saja kamu mau.",
	"Selamat ulang tahun, Hasya. Semoga langkahmu selalu ringan, hangat, dan dikelilingi hal-hal baik.",
]
const DEDICATION_SIGN := "— %s · %s"

const SAVE_PATH := "user://save.json"
const SETTINGS_PATH := "user://settings.json"
const SAVE_VERSION := 1

## Tombol debug (F1–F5) di ruang uji. Matikan sebelum diserahkan.
const DEBUG := true

# Palet (GDD 7.3)
const C_SKY_NIGHT := Color("#0B1330")
const C_SKY_DUSK := Color("#1D2B5A")
const C_PURPLE := Color("#4E4A7E")
const C_ROSE := Color("#A86E86")
const C_ORANGE := Color("#E7A46E")
const C_PALE_YELLOW := Color("#F7D58C")
const C_GROUND_TOP := Color("#1B1E3A")
const C_GROUND_BOTTOM := Color("#090C1C")
const C_PATH_A := Color("#F6D592")
const C_PATH_B := Color("#B58A7E")
const C_PATH_C := Color("#3A3556")
const C_SILHOUETTE := Color("#0A0D1F")
const C_CREAM := Color("#F7EEDC")
const C_GOLD := Color("#E9C46A")
const C_YELLOW := Color("#FFD23F")
const C_YELLOW_SHADOW := Color("#E9A800")
const C_YELLOW_LIGHT := Color("#FFF1A8")

# Skala pentatonik D mayor (D E F# A B), dipakai untuk "pip" dan nada-nada kecil.
const PENTATONIC_HZ := [293.66, 329.63, 369.99, 440.00, 493.88, 587.33, 659.25, 739.99, 880.00]

# Pengaturan default
const DEFAULT_SETTINGS := {
	"music_volume": 0.8,
	"sfx_volume": 0.8,
	"ambience_volume": 0.7,
	"text_speed": "normal",   # lambat | normal | cepat | instan
	"fullscreen": false,
	"reduce_motion": false,
	"text_size": "normal",    # normal | besar
	"control_scale": 1.0,     # ukuran tombol sentuh (0.7–1.6)
	"control_pos": {},        # posisi tombol sentuh yang digeser pemain: nama -> [x, y] ("jump": x dari tepi kanan)
}

const TEXT_SPEED_CPS := {"lambat": 20.0, "normal": 35.0, "cepat": 60.0, "instan": 0.0}
