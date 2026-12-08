class_name Synth
extends RefCounted
## Sintesis audio prosedural sederhana (GDD 15.4). Aset sementara sampai ada rekaman/komposisi asli.
## Semua bunyi dibuat sekali lalu disimpan di cache.

const RATE := 22050

static var _cache: Dictionary = {}


## Frame cadangan di ujung data. Mixer Godot (interpolasi saat resampling) membaca sedikit melewati
## frame terakhir. Di Android, buffer besar (loop angin/jangkrik > 256 KB) diletakkan tepat sebelum
## halaman penjaga, jadi bacaan itu membuat game force close (SIGSEGV di thread AudioTrack).
const TAIL_PAD := 64


static func _wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var n := samples.size()
	var bytes := PackedByteArray()
	bytes.resize((n + TAIL_PAD) * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	for k in TAIL_PAD:
		# loop: lanjutkan dengan awal loop supaya sambungan tetap mulus; selain itu: senyap
		var v := samples[k % n] if loop and n > 0 else 0.0
		bytes.encode_s16((n + k) * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w


static func _cached(key: String, maker: Callable) -> AudioStreamWAV:
	if not _cache.has(key):
		_cache[key] = maker.call()
	return _cache[key]


## "pip": sinus pendek dengan sedikit luncuran nada naik. Untuk lompat & interaksi Kuning.
static func pip(freq: float) -> AudioStreamWAV:
	return _cached("pip%d" % int(freq), func():
		var dur := 0.16
		var n := int(dur * RATE)
		var s := PackedFloat32Array(); s.resize(n)
		var phase := 0.0
		for i in n:
			var t := float(i) / RATE
			var f := freq * (1.0 + 0.18 * (1.0 - exp(-t * 40.0)))
			phase += TAU * f / RATE
			var env := minf(t / 0.004, 1.0) * exp(-t * 26.0)
			s[i] = (sin(phase) + 0.18 * sin(phase * 2.0)) * env * 0.42
		return _wav(s))


## "pup": mendarat lembut, nada turun.
static func pup(freq: float = 220.0) -> AudioStreamWAV:
	return _cached("pup%d" % int(freq), func():
		var dur := 0.14
		var n := int(dur * RATE)
		var s := PackedFloat32Array(); s.resize(n)
		var phase := 0.0
		var lp := 0.0
		for i in n:
			var t := float(i) / RATE
			var f := freq * (1.0 - 0.35 * minf(t / 0.1, 1.0))
			phase += TAU * f / RATE
			var env := minf(t / 0.003, 1.0) * exp(-t * 32.0)
			var v := sin(phase) * env
			lp += (v - lp) * 0.35
			s[i] = lp * 0.55
		return _wav(s))


## Piano lembut (felt): beberapa harmonik, attack 5 ms, decay panjang, lowpass.
static func piano(freq: float, dur: float = 2.2) -> AudioStreamWAV:
	return _cached("piano%d_%d" % [int(freq * 10), int(dur * 10)], func():
		var n := int(dur * RATE)
		var s := PackedFloat32Array(); s.resize(n)
		var lp := 0.0
		var amps := [1.0, 0.42, 0.16, 0.07]
		var decays := [2.2, 3.4, 5.0, 7.0]
		for i in n:
			var t := float(i) / RATE
			var v := 0.0
			for h in amps.size():
				v += amps[h] * sin(TAU * freq * (h + 1) * t * (1.0 + 0.0007 * h)) * exp(-t * decays[h])
			var env := minf(t / 0.005, 1.0) * minf((dur - t) / 0.08, 1.0)
			lp += (v * env - lp) * 0.22
			s[i] = lp * 0.32
		return _wav(s))


## Kotak musik: sinus tinggi + parsial inharmonik, decay cepat.
static func music_box(freq: float) -> AudioStreamWAV:
	return _cached("mbox%d" % int(freq), func():
		var dur := 1.4
		var n := int(dur * RATE)
		var s := PackedFloat32Array(); s.resize(n)
		for i in n:
			var t := float(i) / RATE
			var v := sin(TAU * freq * t) * exp(-t * 3.2) + 0.25 * sin(TAU * freq * 2.76 * t) * exp(-t * 9.0)
			s[i] = v * minf(t / 0.002, 1.0) * 0.3
		return _wav(s))


## Langkah: semburan noise dengan bandpass sederhana (beda per permukaan).
static func step(surface: String = "grass", variant: int = 0) -> AudioStreamWAV:
	return _cached("step_%s_%d" % [surface, variant], func():
		var params := {"grass": [0.10, 0.08, 0.05], "asphalt": [0.22, 0.12, 0.035], "tile": [0.35, 0.2, 0.03], "wood": [0.16, 0.1, 0.045]}
		var p: Array = params.get(surface, params["grass"])
		var dur: float = p[2] + 0.03
		var n := int(dur * RATE)
		var s := PackedFloat32Array(); s.resize(n)
		var rng := RandomNumberGenerator.new(); rng.seed = hash(surface) + variant * 7919
		var lp := 0.0
		var lp2 := 0.0
		for i in n:
			var t := float(i) / RATE
			var x := rng.randf_range(-1.0, 1.0)
			lp += (x - lp) * p[0]
			lp2 += (lp - lp2) * p[1]
			var env := minf(t / 0.002, 1.0) * exp(-t / p[2] * 3.0)
			s[i] = (lp - lp2) * env * 1.6
		return _wav(s))


## Denting kristal kecil ("ting") untuk benda kuning dan dunia menguning.
static func chime(freq: float = 1318.5) -> AudioStreamWAV:
	return _cached("chime%d" % int(freq), func():
		var dur := 1.6
		var n := int(dur * RATE)
		var s := PackedFloat32Array(); s.resize(n)
		for i in n:
			var t := float(i) / RATE
			var v := sin(TAU * freq * t) * exp(-t * 2.4) \
				+ 0.35 * sin(TAU * freq * 2.01 * t) * exp(-t * 4.0) \
				+ 0.15 * sin(TAU * freq * 3.98 * t) * exp(-t * 7.0)
			s[i] = v * minf(t / 0.002, 1.0) * 0.22
		return _wav(s))


## Angin di pepohonan: noise kecoklatan dengan hembusan pelan. Loop mulus (crossfade ujung).
static func wind_loop(seconds: float = 8.0) -> AudioStreamWAV:
	return _cached("wind", func():
		var n := int(seconds * RATE)
		var fade := int(1.0 * RATE)
		var total := n + fade
		var raw := PackedFloat32Array(); raw.resize(total)
		var rng := RandomNumberGenerator.new(); rng.seed = 2612
		var lp := 0.0
		var lp2 := 0.0
		for i in total:
			var t := float(i) / RATE
			lp += (rng.randf_range(-1.0, 1.0) - lp) * 0.06
			lp2 += (lp - lp2) * 0.02
			var gust := 0.55 + 0.3 * sin(TAU * t / seconds) + 0.15 * sin(TAU * t * 3.0 / seconds + 1.3)
			raw[i] = (lp * 0.6 + lp2 * 2.2) * gust * 0.5
		var s := PackedFloat32Array(); s.resize(n)
		for i in n:
			s[i] = raw[i]
		for i in fade:
			var a := float(i) / fade
			s[i] = raw[i] * a + raw[n + i] * (1.0 - a)
		return _wav(s, true))


## Jangkrik malam: denyut tipis bernada tinggi, jarang. Loop.
static func cricket_loop(seconds: float = 6.0) -> AudioStreamWAV:
	return _cached("cricket", func():
		var n := int(seconds * RATE)
		var s := PackedFloat32Array(); s.resize(n)
		var rng := RandomNumberGenerator.new(); rng.seed = 812
		var chirps := []
		var t0 := 0.3
		while t0 < seconds - 0.5:
			chirps.append(t0)
			t0 += rng.randf_range(0.6, 1.4)
		for c in chirps:
			var start := int(c * RATE)
			for k in 3:
				var off := start + int(k * 0.055 * RATE)
				for j in int(0.035 * RATE):
					var idx := off + j
					if idx >= n:
						break
					var t := float(j) / RATE
					s[idx] += sin(TAU * 4400.0 * t) * sin(PI * t / 0.035) * 0.05
		return _wav(s, true))


## Nada dering ponsel hangat (arpeggio marimba D mayor).
static func ringtone() -> AudioStreamWAV:
	return _cached("ringtone", func():
		var dur := 1.35
		var n := int(dur * RATE)
		var s := PackedFloat32Array(); s.resize(n)
		var notes := [[0.0, 587.33], [0.16, 739.99], [0.32, 880.0], [0.48, 1174.66], [0.74, 880.0], [0.90, 1174.66]]
		for pair in notes:
			var t0 := float(pair[0])
			var f := float(pair[1])
			var start := int(t0 * RATE)
			var len_n := mini(n - start, int(0.28 * RATE))
			for j in len_n:
				var t := float(j) / RATE
				var env := minf(t / 0.004, 1.0) * exp(-t * 11.0)
				var v := (sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.0 * t) * exp(-t * 16.0)) * env * 0.34
				s[start + j] += v
		return _wav(s))


## Bip lembut saat panggilan dijawab atau ditutup.
static func call_click(answer: bool = true) -> AudioStreamWAV:
	return _cached("call_" + ("ans" if answer else "end"), func():
		var dur := 0.28
		var n := int(dur * RATE)
		var s := PackedFloat32Array(); s.resize(n)
		var freqs := [523.25, 783.99] if answer else [523.25, 349.23]
		for k in 2:
			var start := int(k * 0.10 * RATE)
			var len_n := mini(n - start, int(0.14 * RATE))
			var f := float(freqs[k])
			for j in len_n:
				var t := float(j) / RATE
				var env := minf(t / 0.003, 1.0) * exp(-t * 20.0)
				s[start + j] += sin(TAU * f * t) * env * 0.32
		return _wav(s))
