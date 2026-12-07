# Rancangan Ulang — Takdir yang Tak Menyapa

Disusun 5 Desember 2026 setelah uji main M6. Keputusan penulis:
gaya **ilustrasi lukis halus**, gameplay **gabungan jelajah + teka-teki perasaan**, **rombak total tanpa tenggat**.

## Masalah yang mau diselesaikan

| Masalah | Penyebab di versi sekarang |
|---|---|
| Terasa seperti menonton | Pemain hanya berjalan ke kanan; hampir semua momen berjalan otomatis. |
| Tidak tahu harus apa | Tidak ada tujuan tertulis; pijakan dan rahasia tidak terbaca (mis. tembok rendah di jalan setapak). |
| Terlalu "nge-pixel" | Semua gambar 640x360 pixel art, diperbesar 2x. |
| Transisi patah | Satu kenangan dipecah 4–9 adegan terpisah yang tiba-tiba berganti. |
| Teks keluar kertas | Kartu bab berukuran tetap; teks panjang tidak muat. |

## Prinsip

1. **Pemain selalu punya tugas.** Setiap saat ada satu tujuan di pojok buku catatan ("Antar Adwa ke TB2"),
   dan setiap momen inti adalah sesuatu yang *dikerjakan*, bukan ditonton.
2. **Perasaan menjadi mekanik** (ala Florence): canggung = kepingan yang sulit disusun; menahan napas =
   menahan tombol; rindu = mencari sesuatu yang sudah tidak ada.
3. **Satu kenangan = satu tempat yang tersambung** (ala A Short Hike): kampus, asrama, dan jalan setapak
   adalah satu peta yang dijelajahi dengan berjalan. Pergantian hari ditandai langit yang berubah, bukan potongan.
4. **Kuning makin bisa banyak hal** di tiap kenangan, jadi ada rasa maju (ala Gris).
5. **Teks cerita tetap kutipan persis novel.** Teks baru hanya untuk tujuan, tempat, dan nama.

## Gaya visual

- Resolusi penuh **1280x720**, filter halus (bukan pixel). Latar berlapis (parallax 4–6 lapis) dengan gradasi
  lembut, tekstur kuas, kabut, cahaya hangat, dan partikel (daun, debu cahaya, hujan).
- **Palet per kenangan:** K1 pagi pastel biru-jingga · K2 siang keemasan lalu senja · K3 kelabu-biru dingin ·
  K4 hijau segar dan lampu acara · K5 malam ungu yang perlahan menjadi emas.
- **Tokoh lebih besar** (±130 px), siluet halus dengan cahaya tepi. Adwa: ransel, aksen jingga.
  Hasya: siluet berhijab tanpa wajah (B5), cahaya tepi merah muda lembut. Tokoh lain: siluet biru-kelabu.
- **Kuning:** tetesan tinta bulat yang lentur (memipih saat mendarat, memanjang saat melompat), mata titik, jejak tinta kecil.
- **Pembuatan:** latar dilukis lewat skrip (lapisan gradasi, sapuan kuas, kabut) lalu dirapikan di **Krita**
  (filter, blur, tekstur), dengan tekstur CC0 bila perlu (Poly Haven, ambientCG). Semua sumber dicatat di CREDITS.md.

## Sistem baru

- **Tujuan** di pojok kiri atas, tulisan tangan kecil yang dicoret saat selesai.
- **Kemampuan Kuning** bertambah:
  K1 lompat + dorong · K2 **lompat dua kali** (cipratan tinta) · K3 **cahaya** (menerangi tempat gelap, memunculkan jejak) ·
  K4 **membawa** benda · K5 **mengubah kode** (menyentuh nilai `True/False` dan baris program).
- **Koleksi per kenangan:** 3 halaman catatan yang hilang + 2 benda kuning, disembunyikan dengan petunjuk visual jelas
  (kilau, jejak tinta, jalur pijakan yang terbaca).
- **Peta buku catatan:** halaman sketsa area dengan tanda tujuan dan koleksi yang sudah/ belum ditemukan.
- **Transisi bersambung:** jalan kaki antar-tempat dalam satu peta. Bila waktu melompat, halaman dibalik dan muncul
  catatan singkat penghubung ("Malamnya, di balkon lantai tiga.").

## Per kenangan

### K1 · Embun di Langkah Pertama — peta: gerbang → jalan kampus → asrama TB2
- **Mengantar Adwa** (jelajah): Adwa mengikuti Kuning. Pemain mencari jalan ke TB2 lewat papan petunjuk, menyingkirkan
  hambatan kecil (koper tersangkut, genangan), sambil menemukan halaman catatan pertama.
- **Tangga bernada** (ritme): setiap anak tangga satu nada; naik mengikuti pola nada memunculkan melodi.
- **Menata kamar** (teka-teki, ala Unpacking): barang dari koper ditaruh di tempatnya; barang yang ditata menceritakan Adwa
  (foto keluarga, buku catatan, cangkir). Selesai → teman sekamar datang.
- **Kopi dingin** (fisika kecil): mendorong cangkir ke sisi meja teman sekamar.
- **Hujan sore** (aksi): melindungi buku catatan di bangku dengan memantulkan tetes memakai daun.
- **Telepon Ibu** (teka-teki percakapan): balasan Adwa disusun dari kepingan; makin rindu, kepingan makin mudah menyatu.

### K2 · Hampir — peta: GKU 1 → asrama → jalan setapak TB2–TB4 → taman
- **Kuliah pertama**: menangkap kata kunci yang melayang dari dosen ke buku catatan Adwa.
- **Kode merah** (platform di dalam layar): tiga bug kecil, yang terakhir titik koma yang bersembunyi.
- **Papasan siang** (menahan napas): tahan tombol supaya Adwa tetap tenang selama ia lewat; [Sapa] muncul di puncak debar.
- **Taman senja**: menyemangati Adwa dengan mengumpulkan cahaya kecil; [Sapa] makin terang, lalu "hampir."

### K3 · Rindu yang Belajar Diam — peta: kamar TB2 → rumah → kamar TB2 → gazebo → jalan kosong
- **Kalender**: mengurutkan catatan tempel ke tanggal tenggatnya.
- **Pulang**: mencari adik yang bersembunyi di rumah; menemukan sudut-sudut rumah yang dirindukan.
- **Berkemas** (teka-teki muat): barang harus pas di kardus; tiap barang memunculkan kilasan kenangan.
- **Jalan kosong** (cahaya): menerangi jejak-jejak papasan lama yang memudar; tidak ada siapa pun di ujungnya.
- **Kamar baru**: menata kamar kedua, lebih sedikit barang.

### K4 · Di Bawah Langit yang Sama — peta: lapangan LDOP → ruang rapat → aula IGTTPB → jalan pulang
- **Baris-berbaris** (ritme): melangkah tepat ketukan bersama barisan hijau.
- **Wawancara** (teka-teki percakapan): memilih pertanyaan; kepingan jawaban Hasya tampil sebagai bentuk, bukan teks.
- **Dua sekretaris** (cepat-tepat): menyalakan lampu di dua meja bergantian sesuai giliran bicara.
- **Laptop dipinjam** (platform): baris SOP terketik menjadi pijakan saat Kuning berlari.
- **Jalan pulang**: mengumpulkan kunang-kunang untuk menerangi jalan; langkah Adwa melambat sendiri.

### K5 · Bahasa yang Bisa Disangkal — peta: kamar baru → lab praktikum → layar ponsel → jalan setapak senja
- **if-else** (logika): menyusun dan mengubah kode persis novel; `False` belum bisa diubah — belum waktunya.
- **Praktikum** (fokus): jaga pandangan Adwa tetap di layar, sementara Kuning menyiapkan alat praktikum.
- **Grup kuning**: mendorong benda kuning ke kolom chat; balasan datang.
- **Desember**: melingkari tanggal 8 di kalender, halaman-halaman terbang menjadi buku.
- **if-else kedua**: kini `True` bisa diubah. Lalu jalan setapak senja dan [Sapa] yang akhirnya berhasil.

### Penutup — tetap seperti sekarang (surat, toples, kredit), memakai gaya visual baru.

## Urutan pengerjaan (tiap fase ditunjukkan dulu)

1. **Fondasi:** resolusi 1280x720 halus, Kuning dan tokoh baru, sistem tujuan, kemampuan, koleksi, peta, transisi.
2. **K1 lengkap** sebagai contoh utuh (visual + gameplay). Diuji main dan direvisi bersama sebelum lanjut.
3. K2 → K3 → K4 → K5 → Penutup, satu per satu.
4. Uji, ekspor, dan serah (M7).
