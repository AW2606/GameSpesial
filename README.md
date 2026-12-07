# Takdir yang Tak Menyapa — proyek Godot

Spesifikasi: `../GDD - Takdir yang Tak Menyapa (Game).md`. Status: **M6**: seluruh cerita (Pembuka, Kenangan 1–5, Penutup) dapat dimainkan dari awal sampai akhir, dengan audio lengkap dan mixing yang sudah diukur.

## Menjalankan
Buka folder ini di Godot 4.7 lalu tekan F5.
- Pertama kali: Pembuka "Setetes Tinta" → layar judul. Berikutnya langsung ke layar judul.
- **Mulai** → Kenangan 1 (Gerbang → Asrama → Hujan → Balkon). Setelah selesai, `warmth` = 0.2, lalu berlanjut ke Kenangan 2 (Kelas → Meja malam → teka-teki titik koma → Jalan setapak → Taman senja → Balkon). Setelah K2, `warmth` = 0.4, lalu Kenangan 3 (kalender → rumah → berkemas → gazebo → jalan kosong → kamar baru; `warmth` 0.55) Kenangan 4 (barisan hijau → lingkaran evaluasi → wawancara → pulang malam → rapat → geladi → di dalam laptop → hari-H → pulang; `warmth` 0.75), dan Kenangan 5 (meja malam → teka-teki if-else → mengunggah story → praktikum bertiga → grup kuning → balasan → kalender Desember dan buku → if-else bagian 2 → jalan setapak senja dan [Sapa] yang berhasil; `warmth` 1.0). Lalu Penutup: surat, kunang-kunang, toples koleksi, halaman krem, kredit, kembali ke layar judul.
- Setelah Penutup, layar judul menampilkan **Baca catatan** (galeri halaman catatan) dan **Jalan-jalan** (jalan setapak senja tanpa cerita; berjalan ke ujung kanan untuk kembali).
- Nama di kredit diatur di `config/game_config.gd` (`CREDIT_STORY`, `CREDIT_FOR`, `CREDIT_DATE`).
- Ruang uji senja M1: `--path . -- --testroom`. Satu scene bisa juga dibuka langsung di editor (F6); cerita mulai dari beat pertama scene itu.

| Kontrol | |
|---|---|
| ←/→ atau A/D | jalan |
| Spasi / E | lompat (tahan = lebih tinggi). Saat diam di dekat bunga: menyentuh bunga |
| ↑ / W / Enter / gamepad Y, atau klik/ketuk tombolnya | [Sapa] (tombol bergambar tangan, muncul saat papasan) |
| Esc / Tab | pengaturan (volume, kecepatan teks, layar penuh, kurangi gerak, ukuran teks) |
| Sentuh | tahan sisi kiri/kanan Kuning untuk berjalan, ketuk Kuning untuk melompat |

Tombol debug (matikan dengan `GameConfig.DEBUG = false`):
F8 (di scene cerita) selesaikan tujuan yang sedang aktif. Di ruang uji: F1 info · F2 naikkan `warmth` mengikuti tabel GDD 7.4 · F3 uji fokus kamera · F4 emote · F5 muat ulang dengan transisi halaman · F6 hapus simpanan.

Uji otomatis: `Godot_v4.7.2-stable_win64_console.exe --path . -- --autotest` menjalankan Pembuka → layar judul → seluruh K1–K4 (menekan [Sapa] sekali di jalan setapak, membiarkannya pudar di taman), menekan [Sapa] terang di akhir K5, lalu Penutup, dan mencetak `HASIL: LULUS/GAGAL`. Tambahkan `--from=memory_1:1.6` atau `--from=memory_5:5.1` untuk mulai dari beat tertentu, dan `--collect-all` untuk menganggap semua benda kuning sudah ditemukan (melihat grup kuning dan toples). Tambahkan `--always-on-top` sebelum `--` supaya tangkapan layar tidak berhenti saat jendela tertutup jendela lain. Tangkapan layar tiap beat disimpan ke `user://autotest/`. Catatan: uji ini menimpa simpanan permainan.

## Mengatur rasa
Semua angka gerak dan kamera ada di `config/feel.tres` (GDD 6.2). Buka file itu di Inspector Godot, ubah nilainya, lalu jalankan ulang.

## Aset sementara
- Gambar (butuh Pillow): `python tools/gen_art.py`, lalu `gen_art_k1.py`, `gen_art_k2.py`, `gen_art_k3k4.py`, dan `gen_art_k5.py` (semua di `tools/`). PNG disimpan per lapisan di `art/`, jadi bisa diperhalus di Pixelorama atau Krita (GDD 15.3). File scene K3–K4 dibangun oleh `python tools/build_scenes_k3k4.py`, K5 dan Penutup oleh `python tools/build_scenes_k5.py`; logika tiap adegan ada di file .gd dengan nama yang sama.
- Bunyi pendek: disintesis saat game berjalan oleh `audio/synth/Synth.gd` (pip, pup, langkah, piano lembut, kotak musik, angin, jangkrik).
- Musik K1 (3 lapis: piano, melodi, pad), suasana (hujan, burung, kipas, ketikan), dan beberapa efek: `python tools/gen_audio.py` (butuh numpy, scipy, ffmpeg). Aset K2 saja: `python tools/gen_audio.py k2`. Aset K3–K4 saja: `python tools/gen_audio.py k34`. Aset K5 dan Penutup (musik K5, Tema Hasya utuh, piano kredit, getar ponsel): `python tools/gen_audio.py k5`. Tema menu: `python tools/gen_audio.py m6`. Tema Hasya (2 nada kotak musik) dimainkan dari `AudioManager.hasya_motif()`; 3 nada di K5.10 dari `hasya_motif3()`; melodi utuh di K5.11 dari `play_hasya_theme()`, dan versi piano di kredit.
- Font: Caveat, Kalam, dan Nunito (OFL) ada di `fonts/`. Sumber dan lisensinya dicatat di `CREDITS.md`. Kode if-else di K5 memakai font monospace milik sistem pemain (`UiFonts.mono()`: Consolas, Cascadia Mono, DejaVu Sans Mono, atau monospace bawaan), jadi tidak ada font tambahan yang dibundel.

## Audio dan mixing (M6)
- Setelah membuat ulang musik atau suasana latar, jalankan `python tools/loudness.py`. Alat ini mengukur campuran penuh stem tiap kenangan (LUFS terintegrasi, true peak), lalu menskalakan semua stem dengan gain yang sama ke target. Musik sekitar −17 LUFS di file (K3 −19, menu −19, Tema Hasya −16), suasana latar −24 LUFS, puncak di bawah −1,5 dBTP. `--check` hanya mengukur.
- Titik dasar bus ada di `BUS_BASE_DB` (`autoload/AudioManager.gd`). Pada volume bawaan, musik terdengar sekitar −18 LUFS dan latar biasa sekitar 12 dB di bawahnya. Limiter di bus Master mencegah clipping. Angka −14/−24 LUFS di GDD 8.3 sengaja diturunkan sedikit: piano lembut terdengar lebih tenang tanpa kompresi berat. Batasnya perlu dicoba di perangkat sungguhan.
- Suasana latar per adegan diatur di properti `ambience` scene (`nama: [sumber, dB]`). Sumbernya bisa berupa file, `synth:wind`, atau `synth:crickets`. Ada delapan loop: burung, angin, jangkrik, hujan, kipas, ketikan, kelas, keramaian.
- "Dunia menguning" (`AudioManager.warm_swell()`) memainkan desiran naik, lalu lonceng kecil.

## Pemeriksaan teks
`python tools/check_text.py <novel.txt>` mencocokkan semua teks cerita (data/story, notes.json, dan teks di skrip adegan) dengan naskah novel, lalu dengan GDD. Kutipan dialog boleh berbeda di tanda baca akhir (di novel diikuti "kataku", di game diakhiri titik). `-v` menampilkan teks yang hanya ada di GDD (teks UI A.3). `novel.txt` adalah teks dari `Takdir yang Tak Menyapa - Naskah Rapi.docx`.

## Polesan konteks & kertas (sebelum M7)

Supaya pemain tidak bingung dan halaman terasa seperti buku harian:

- **Kartu bab** (`scenes/shared/ChapterCard.gd`): setiap kenangan dibuka dengan halaman di atas meja kayu.
  Isinya urutan kenangan, judul, rentang bab, satu kalimat pembuka dari novel (persis, dicek
  `check_text.py`), dan keterangan waktu. Datanya ada di kunci `card` tiap `data/story/*.json`.
- **Kertas catatan** (`scenes/shared/JournalPage.gd`, `shaders/journal.gdshader`): kertas bergaris dengan margin,
  serat, tepi sobek, bayangan, selotip washi, coretan kecil, dan keterangan tempat di pojok kanan atas.
- **Keterangan tempat/waktu** (`data/places.json`): label kertas kecil di kiri atas saat masuk adegan.
- **Nama pembicara** di balon ucapan (`StoryUI.SPEAKER_NAMES`); suara telepon diberi "· telepon".
- **Perkenalan tokoh**: saat Kuning, Adwa, dan Hasya pertama kali terlihat, muncul coretan nama dengan panah
  (sekali per simpanan, bendera `intro_*`).
- **[Sapa]** kini bertuliskan "Sapa"; saat pertama kali muncul ada petunjuk "↑ / ketuk".
- **Teka-teki titik koma (K2)** menampilkan kode C yang bisa dibaca beserta pesan error dan keluarannya.
- Petunjuk berkilau muncul setelah 10 detik (sebelumnya 20).
- Aset dibuat oleh `tools/gen_art_journal.py` → `art/ui/journal/`.

Teks UI baru di luar GDD A.3 (nama pembicara, keterangan tempat, judul kartu) disetujui penulis.

## Rancangan ulang (Desember 2026, lihat REDESAIN.md)

**Gaya lukis halus.** Semua gambar pixel lama ditukar otomatis saat berjalan oleh autoload `Smooth`:
- `art/bg/<x>.png` → `art/painted/pal<N>/<x>.png` (N = palet langit scene: 0 senja · 1 pagi · 2 hujan · 3 malam),
- `art/<dir>/<x>.png` → `art/smooth/<dir>/<x>.png` (versi halus 4x). Skala node dibagi 4 otomatis.
- Tanah `TerrainPolygon` mengikuti palet scene (gradasi, tekstur kuas, tepi bercahaya, rumput).
- Tokoh: semua `Npc` diganti `Figure` (siluet vektor bercahaya tepi, tanpa wajah).

Membuat ulang aset (urut):
```
python tools/paint_k1.py          # latar Kampus K1
python tools/paint_props_k1.py    # properti K1
python tools/paint_dorm.py        # interior TB2 K1 + kamar TB2 K2–K3 (lihat old_rooms())
python tools/paint_items.py       # ikon benda kuning & halaman catatan
python tools/smooth_sprites.py    # versi halus semua sprite/latar lama
python tools/paint_palettes.py    # awan, kota, pohon, rumput, gedung per palet
python tools/repaint_bg.py        # latar dalam ruangan per palet
```
(Setelah `smooth_sprites.py`, jalankan lagi `paint_items.py` bagian ikon 48 px dan `paint_dorm.old_rooms()` bila perlu.)

**Gameplay baru.**
- Tujuan di pojok kiri atas (beat `objective` / `objective_done`), catatan penghubung antar-adegan (beat `bridge`),
  kabar kemampuan (beat `toast`).
- K1: peta bersambung gerbang → TB2 (`Campus`): dorong koper, sundul papan arah, papan kayu jadi jembatan.
  Asrama (`Dorm`): tangga bernada (nyalakan 8 anak tangga), tata barang dari koper (foto, buku, cangkir), geser kopi.
- K2: Kuning bisa **lompat dua kali** (mati di panggung kode). Kelas: tangkap simbol kode untuk buku Adwa.
- K3: rumah — sapa sudut-sudut rumah; jalan kosong — cahaya Kuning menerangi jejak yang memudar.
- K4: jalan pulang — kumpulkan kunang-kunang untuk menerangi langkah Adwa.
- Alat bantu: `scenes/shared/Touchable.gd` (titik sentuh), `CatchSwarm.gd` (benda melayang untuk ditangkap).
- Cek kompilasi cepat: `godot --headless --path . -s scenes/test/check_all.gd`.

## Versi HP (Android) & petunjuk tugas

- **Kontrol sentuh** (`autoload/Controls.gd`): di HP muncul tombol ◀ ▶ (kiri bawah) dan Lompat (kanan bawah).
  Tombolnya menekan aksi yang sama dengan keyboard, jadi semua mekanik sama persis. Lompat sambil diam = menyentuh benda.
  Mode berganti otomatis: sentuh layar → mode HP, tekan keyboard → mode laptop. Uji di PC: `-- --mobile`.
  Pemain bisa menggeser & membesar-kecilkan tombol: Pengaturan → *Tombol sentuh* (`control_scale`, `control_pos`).
  Tombol **Back** HP membuka/menutup menu buku (`application/config/quit_on_go_back=false`).
  Menu buku: *Lanjut* · *Halaman awal* (simpan, kembali ke menu utama) · *Keluar game* — dua yang terakhir minta ketuk dua kali.
  Sentuhan dibuat longgar (`TOUCH_SLACK`, tombol terdekat menang, jari boleh bergeser di tombol arah; lompat hanya saat jari menyentuh).
  Uji khusus bagian ini: `Godot --path . --resolution 1600x720 -s scenes/test/test_controls.gd -- --mobile`.
- **Petunjuk tugas**: setiap tujuan punya baris petunjuk (`"hint"` di JSON, atau `objective()` / `task_hint()` dari kode scene).
  Nama tombol ditulis sebagai token dan diganti sesuai perangkat: `{lompat}` `{aksi}` `{gerak}` `{sapa}` `{klik}` `{Klik}`
  (laptop: "Spasi", "E", "← →", "tekan ↑", "klik" · HP: "tombol lompat", "tombol panah", "ketuk tombolnya", "ketuk").
- **Ekspor**: `export_presets.cfg` berisi preset *Android* (APK, landscape, tanpa izin internet) dan *Windows*.
  ```
  Godot --headless --path . --export-debug "Android" build/TakdirYangTakMenyapa.apk
  Godot --headless --path . --export-release "Windows" build/TakdirYangTakMenyapa.exe
  ```
- **Layar penuh di semua rasio** (`autoload/ScreenFit.gd`, `window/stretch/aspect="expand"`): tinggi dunia tetap 360,
  lebarnya ikut layar (HP 20:9 → 800). UI 640 lama ditaruh di tengah, latar/tirai dilebarkan, tombol sentuh menempel tepi.
  Di HP status bar & bar navigasi disembunyikan (immersive). Lapisan yang mengatur tepinya sendiri masuk grup `screen_fit_skip`.
  Lapisan latar yang diulang (repeat) harus bisa disambung mulus (lihat `seamless_x` di `tools/paint_k1.py`).
- **Gambar versi HP** (`art/mobile`, `python tools/make_mobile_art.py`): gambar lukis/halus 4x dimuat mentah ~600 MB RAM →
  Android mematikan game. HP memakai salinan setengah resolusi yang dipasang `Smooth.tex()` dengan ukuran asli,
  jadi skala di scene tidak berubah. **Jalankan ulang skrip itu setiap kali gambar di `art/smooth` / `art/painted` berubah.**
  Preset Android tidak membawa set 4x; preset Windows tidak membawa `art/mobile`. Uji di PC: `-- --mobile-art`.
- **Audio buatan kode** (`audio/synth/Synth.gd`): data WAV diberi 64 frame cadangan di ujung. Tanpa itu mixer membaca
  sedikit melewati buffer dan di Android game force close (SIGSEGV di thread AudioTrack).
- **Uji di emulator**: emulator PC berarsitektur x86_64, sedangkan APK hanya berisi ARM (berjalan lewat penerjemah).
  Untuk jejak crash yang jelas, ekspor sementara dengan `architectures/x86_64=true`, lalu `adb logcat -b crash`.

## Uji main sungguhan (bot)

`scenes/test/PlayTest.gd` memainkan game dengan input seperti pemain (jalan, lompat, dorong, sentuh, klik, [Sapa])
tanpa `debug_skip`, lalu mencatat setiap tujuan yang tercentang. Gagal bila ada tujuan yang macet.
```
Godot --path . -- --playtest                         # K1
Godot --path . -- --playtest --all                   # K1 sampai Penutup
Godot --path . -- --playtest --from=memory_3:3.0     # satu kenangan
Godot --path . -- --playtest --all --mobile          # sama, tapi lewat tombol sentuh di layar
```
Tangkapan layar tiap tugas: `%APPDATA%/Godot/app_userdata/Takdir yang Tak Menyapa/playtest/`.

## Struktur
Mengikuti GDD 13.1. Ada beberapa tambahan:
- `scenes/test/` untuk ruang uji dan uji otomatis
- `audio/synth/` untuk bunyi prosedural
- `tools/` untuk generator aset, `loudness.py`, dan `check_text.py`
- `shaders/page_turn.gdshader` untuk transisi halaman

Partikel memakai `CPUParticles2D`, bukan GPU, supaya aman di ekspor web dan renderer Compatibility.

## Lompat dua kali (sejak awal)
- `Kuning.can_double_jump()` kini hanya mengikuti `allow_double_jump` (bawaan `true`), jadi aktif sejak Pembuka/Kenangan 1. Layar puzzle Laptop (K4) dan Phone (K5) tetap mematikannya.
- Lompatan kedua memakai `_double_jump_fx()`: salto 360° ke arah hadap, badan "pop" memantul, mata tersenyum, kilau kuning, bunyi pip tinggi. Salto dilewati bila "kurangi gerakan" aktif.
- Uji singkat: `--path . --resolution 1280x720 -s scenes/test/test_double_jump.gd`.

## Panduan kontrol pertama + tombol lebih besar
- `scenes/shared/ControlsGuide.gd`: gelembung kuning (font Nunito tebal, wajah Kuning kecil) muncul saat Kuning pertama bisa digerakkan di Pembuka. HP: menunjuk tombol ◀ ▶ dan lompat; PC: kartu di kanan atas. Isi: jalan, lompat, 2× = lompat dua kali, tahan = lebih tinggi. Hilang setelah ±4 lompatan (min. 5 dtk), maks. 30 dtk, atau ketuk "Oke!".
- Tombol sentuh bawaan diperbesar (`R_MOVE` 32, `R_JUMP` 38) dan ◀ ▶ diberi celah `MOVE_GAP` 22.
- Uji singkat: `-s scenes/test/test_guide.gd [-- --mobile]`.

## Dash + sinar petunjuk lebih jelas
- Dash: tekan/ketuk arah yang sama 2× dalam 0,3 dtk (← → atau ◀ ▶) → Kuning melesat ±0,17 dtk (2,7× kecepatan jalan), sekali di udara, jeda 0,45 dtk. Efek: badan memanjang seperti mochi, mata ^^, bayangan kuning tertinggal, dua hati merah muda, bunyi "wus". Mati bersama lompat dua kali di Laptop/Phone. Tercantum di `ControlsGuide`.
- `HintGlow`: bila tujuan/petunjuk yang tampil menyebut "bersinar/bercahaya/cahaya/berkilau", kilau langsung muncul (tanpa jeda 10 dtk), lebih terang, plus kilau naik dan bintang mungil (`marker`).
- Uji singkat: `-s scenes/test/test_dash.gd`.

## Lapisan cerita penghubung (narasi baru, bukan kutipan novel)
- Disetujui penulis 2026-12-07: boleh menulis kalimat penghubung baru agar alur jelas bagi pemain baru. Kutipan novel tetap tidak diubah.
- `bridge` kini punya `"sub"`: kalimat konteks di bawah judul waktu/tempat (StoryUI.show_bridge).
- Tipe beat baru `caption`: keterangan narator singkat di bawah kertas tujuan, tidak mengunci permainan (StoryUI.show_caption).
- Tiap kenangan dibuka dengan jembatan pengantar (`*.0i`/`*.1i`), Pembuka punya dua layar perkenalan (Adwa, buku catatan) dan keterangan lahirnya Kuning.
- Catatan menampilkan "catatan Adwa · tempat" supaya jelas siapa yang menulis.
- Menu buku punya tab **Kisah** (bawaan saat dibuka): ringkasan per kenangan dari `data/recap.json`.
- Notifikasi lama "Kuning kini bisa melompat dua kali" dihapus.
- Uji singkat: `-s scenes/test/test_story_layer.gd -- --mobile`.

## Tempo & kerapian (revisi 2026-12-08)
- `Figure`/`Npc.walk_to`: kecepatan dikali `STORY_PACE` 1,4 (semula 1,0 terlalu lambat, 1,8 terasa terburu-buru); WalkHome 30→16 px/dtk.
- Kertas tujuan: petunjuk dilipat setelah 9 dtk bergerak, muncul lagi bila pemain diam 5 dtk. Scene bisa meminta `objective_side = "right"` (Editor) supaya baris kode tidak tertutup.
- Teks narasi (sub jembatan, keterangan, tab Kisah) memakai Nunito tebal (`ControlsGuide.cute_font`); keterangan tanpa selotip/garis.
- Label nama tokoh disembunyikan saat jembatan/catatan/layar teks tampil.
- Android: mode layar penuh dipasang ulang setiap pindah adegan (status bar sempat muncul lagi).

## Tombol sentuh tidak macet lagi + lebih besar (2026-12-08)
- Penyebab "jalan sendiri": sentuhan yang tercatat Kuning saat tombol layar sedang tersembunyi tidak pernah dilepas setelah tombol muncul. Kini Kuning mengabaikan sentuhan bebas saat tombol layar aktif dan membuang arah lama.
- `Controls.gd`: lepasan jari selalu diproses (walau tombol sedang disembunyikan), semua tombol dilepas saat aplikasi kehilangan fokus/dijeda, dan penjaga (`_watchdog`) melepas aksi yang masih tertekan tanpa jari/tombol fisik.
- Ukuran bawaan: gerak `R_MOVE` 36, lompat `R_JUMP` 42; jarak tepi ◀ ▶ `MOVE_GAP` 30.
- Uji: `scenes/test/test_stuck.gd -- --mobile` (+ `test_controls.gd`).

## Petunjuk tugas muncul lagi saat tugas macet (2026-12-08)
- Kertas tujuan tetap melipat petunjuknya setelah 9 detik pemain bergerak (layar tidak ramai).
- Dulu petunjuk baru terbuka bila pemain DIAM 5 detik, sehingga pemain yang sibuk mencoba (mis. menyundul papan arah TB2) tidak pernah melihatnya. Kini petunjuk terbuka bila tugas/tahapnya tidak maju selama `GOAL_STUCK` = 12 detik, walau pemain terus bergerak, lalu tetap terbuka sampai tahap berikutnya.
- Kemajuan dihitung dari `HintGlow.progress()` (→ `StoryUI.task_progress()`); tahap baru (`task_hint`) langsung menampilkan petunjuknya dan mengulang hitungan.
- Semua tujuan di `data/story/*.json` punya `hint`.
- Uji: `scenes/test/test_hint_visible.gd` (mode keyboard).

## Kartu tidak mepet (2026-12-08)
- `CodeStage.gd`: `objective_side = "right"` → kertas tujuan di kanan atas, tidak menutupi baris 1 kode.
- `StoryUI.show_caption`: keterangan narasi diletakkan `CAPTION_GAP` (16) di bawah tepi bawah kertas tujuan dan mengikuti tingginya saat petunjuk dilipat/dibuka (`_follow_caption`).
- Uji: `scenes/test/test_cards.gd -- --mobile` (kelas) dan `-- --mobile --kode` (CodeStage).
