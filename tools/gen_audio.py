"""Musik dan suara suasana prosedural (GDD 8, 15.4). Komposisi orisinal.

Jalankan dari folder proyek:  python tools/gen_audio.py
Butuh numpy, scipy, dan ffmpeg (untuk Ogg Vorbis q5).
"""
import os
import subprocess
import wave

import numpy as np
from scipy.signal import fftconvolve, butter, lfilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
SR = 44100
rng = np.random.default_rng(2612)

NOTE_IDX = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}


def hz(name):
    n, o = name[:-1], int(name[-1])
    return 440.0 * 2 ** ((NOTE_IDX[n] + (o - 4) * 12 - 9) / 12)


# ------------------------------------------------------------------ instrumen

def felt_piano(freq, dur, vel=0.6):
    """Piano lembut: harmonik meluruh berbeda, attack 5 ms, sedikit inharmonik, lowpass."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    v = np.zeros(n)
    for h, (a, dec) in enumerate([(1.0, 1.6), (0.45, 2.6), (0.18, 4.0), (0.08, 6.0), (0.04, 8.0)], start=1):
        f = freq * h * (1 + 0.0004 * h * h)
        v += a * np.sin(2 * np.pi * f * t) * np.exp(-t * dec * (0.7 + freq / 900))
    env = np.minimum(t / 0.005, 1.0) * np.minimum((dur - t) / 0.12, 1.0)
    v *= env * vel
    # felt: hammer lembut = lowpass bergantung kecepatan
    b, a = butter(1, min(0.99, (1800 + 2600 * vel) / (SR / 2)))
    return lfilter(b, a, v)


def warm_pad(freqs, dur):
    n = int(dur * SR)
    t = np.arange(n) / SR
    v = np.zeros(n)
    for f in freqs:
        for det in (-0.6, 0.6):
            v += np.sin(2 * np.pi * (f + det) * t + rng.uniform(0, 6.28))
            v += 0.25 * np.sin(2 * np.pi * (f * 2 + det) * t)
    att, rel = 1.2, 1.4
    env = np.minimum(t / att, 1.0) * np.clip((dur - t) / rel, 0, 1)
    b, a = butter(2, 1200 / (SR / 2))
    return lfilter(b, a, v * env) / len(freqs) * 0.5


def reverb(x, seconds=1.8, mix=0.28):
    n = int(seconds * SR)
    t = np.arange(n) / SR
    ir = rng.normal(0, 1, n) * np.exp(-t * 3.2)
    b, a = butter(1, 3500 / (SR / 2))
    ir = lfilter(b, a, ir)
    ir /= np.sqrt(np.sum(ir ** 2))
    wet = fftconvolve(x, ir)
    out = np.zeros(len(wet))
    out[: len(x)] += x * (1 - mix)
    out += wet * mix
    return out


def loopify(buf, loop_len):
    """Ekor setelah titik loop dibungkus kembali ke awal, supaya loop mulus."""
    out = buf[:loop_len].copy()
    tail = buf[loop_len:]
    while len(tail):
        k = min(len(tail), loop_len)
        out[:k] += tail[:k]
        tail = tail[k:]
    return out


def place(buf, sig, start):
    s = int(start * SR)
    e = min(len(buf), s + len(sig))
    buf[s:e] += sig[: e - s]


def write(rel, x, peak=0.7, ogg=True):
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    m = np.max(np.abs(x)) or 1.0
    x = x / m * peak
    data = (x * 32767).astype(np.int16)
    wav_path = path.rsplit(".", 1)[0] + ".wav"
    with wave.open(wav_path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    if ogg:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "5", path], check=True)
        os.remove(wav_path)
    print("  ", rel, f"{len(x) / SR:.1f}s")


# ------------------------------------------------------------------ Kenangan 1: hangat dan penasaran

def memory_1():
    bpm = 84.0
    beat = 60.0 / bpm
    bar = beat * 4
    # 24 birama: A (8) – B (8) – A' (8)
    chords = {
        "D": ["D2", "A3", "D4", "F#4"], "A/C#": ["C#3", "A3", "C#4", "E4"], "Bm": ["B2", "F#3", "B3", "D4"],
        "G": ["G2", "D3", "G3", "B3"], "Em": ["E2", "B3", "E4", "G4"], "A": ["A2", "E3", "A3", "C#4"],
        "D/F#": ["F#2", "A3", "D4", "F#4"], "Asus": ["A2", "E3", "A3", "D4"], "Gmaj7": ["G2", "D3", "F#3", "B3"],
    }
    prog = ["D", "A/C#", "Bm", "G", "D", "G", "Em", "A",
            "G", "D/F#", "Em", "A", "Bm", "Gmaj7", "Em", "Asus",
            "D", "A/C#", "Bm", "G", "D", "G", "Em", "A"]
    total = bar * len(prog)
    tail = 3.0
    n = int((total + tail) * SR)
    piano = np.zeros(n)
    melody = np.zeros(n)
    pad = np.zeros(n)

    for i, ch in enumerate(prog):
        notes = chords[ch]
        t0 = i * bar
        # piano: bas di ketukan 1, nada akor jarang di 2½ dan 3½ — banyak ruang kosong
        place(piano, felt_piano(hz(notes[0]), 3.2, 0.55), t0)
        place(piano, felt_piano(hz(notes[2]), 2.0, 0.32), t0 + beat * 1.5)
        place(piano, felt_piano(hz(notes[3]), 2.0, 0.28), t0 + beat * 2.5)
        if i % 2 == 1:
            place(piano, felt_piano(hz(notes[1]), 1.6, 0.22), t0 + beat * 3.25)
        place(pad, warm_pad([hz(x) for x in notes[1:]], bar + 1.0), t0)

    # melodi: frasa pendek yang "bertanya" (naik, berhenti), lalu menjawab pelan
    # (birama, ketukan, nada, durasi dalam ketukan)
    mel = [
        (0, 1, "A4", 1), (0, 2, "B4", 1), (0, 3, "E5", 2),
        (2, 1, "D5", 1), (2, 2, "B4", 1.5), (3, 0, "B4", 2),
        (4, 1, "A4", 1), (4, 2, "D5", 1), (4, 3, "E5", 1), (5, 0, "F#5", 2), (5, 2, "E5", 1),
        (6, 1, "B4", 1), (6, 2, "D5", 1), (7, 0, "C#5", 3),
        (8, 1, "B4", 1), (8, 2, "D5", 1), (8, 3, "G5", 2), (9, 2, "F#5", 1), (9, 3, "E5", 1),
        (10, 0, "E5", 2), (10, 2, "D5", 1), (11, 0, "C#5", 3),
        (12, 1, "D5", 1), (12, 2, "F#5", 1), (13, 0, "B4", 2),
        (14, 1, "G4", 1), (14, 2, "B4", 1), (15, 0, "A4", 3),
        (16, 1, "A4", 1), (16, 2, "B4", 1), (16, 3, "E5", 2),
        (18, 1, "D5", 1), (18, 2, "B4", 1.5), (19, 0, "D5", 2),
        (20, 1, "E5", 1), (20, 2, "D5", 1), (21, 0, "B4", 2), (21, 2, "A4", 1),
        (22, 1, "B4", 1), (22, 2, "C#5", 1), (23, 0, "A4", 3),
    ]
    for b, bt, note, d in mel:
        place(melody, felt_piano(hz(note), max(1.4, d * beat + 1.0), 0.42), b * bar + bt * beat)

    L = int(total * SR)
    write("audio/music/k1_piano.ogg", loopify(reverb(piano), L), 0.62)
    write("audio/music/k1_melody.ogg", loopify(reverb(melody, mix=0.35), L), 0.5)
    write("audio/music/k1_pad.ogg", loopify(reverb(pad, mix=0.4), L), 0.32)


# ------------------------------------------------------------------ suasana latar

def lp(x, hz_, order=1):
    b, a = butter(order, hz_ / (SR / 2))
    return lfilter(b, a, x)


def hp(x, hz_, order=1):
    b, a = butter(order, hz_ / (SR / 2), btype="high")
    return lfilter(b, a, x)


def seamless(x, fade_s=1.0):
    f = int(fade_s * SR)
    body = x[:-f].copy()
    ramp = np.linspace(0, 1, f)
    body[:f] = body[:f] * ramp + x[-f:] * (1 - ramp)
    return body


def rain(seconds=10.0):
    n = int((seconds + 1) * SR)
    hiss = hp(lp(rng.normal(0, 1, n), 6000, 2), 400) * 0.35
    drops = np.zeros(n)
    for _ in range(int(seconds * 70)):
        s = rng.integers(0, n - 2000)
        L = rng.integers(200, 900)
        t = np.arange(L) / SR
        drops[s:s + L] += rng.normal(0, 1, L) * np.exp(-t * rng.uniform(60, 160)) * rng.uniform(0.1, 0.5)
    drops = hp(drops, 1200)
    return seamless(hiss + drops)


def birds(seconds=12.0):
    n = int((seconds + 1) * SR)
    x = lp(rng.normal(0, 1, n), 900) * 0.15   # udara pagi tipis
    t0 = 0.4
    while t0 < seconds:
        f0 = rng.uniform(2600, 4200)
        for k in range(rng.integers(2, 5)):
            L = int(rng.uniform(0.05, 0.12) * SR)
            t = np.arange(L) / SR
            sweep = f0 * (1 + rng.uniform(-0.25, 0.35) * t / t[-1])
            ph = 2 * np.pi * np.cumsum(sweep) / SR
            s = int((t0 + k * 0.13) * SR)
            if s + L < n:
                x[s:s + L] += np.sin(ph) * np.sin(np.pi * t / t[-1]) * 0.25
        t0 += rng.uniform(1.2, 3.5)
    return seamless(x)


def fan(seconds=8.0):
    n = int((seconds + 1) * SR)
    t = np.arange(n) / SR
    x = lp(rng.normal(0, 1, n), 500, 2) * (1 + 0.15 * np.sin(2 * np.pi * 6.0 * t))
    x += 0.05 * np.sin(2 * np.pi * 50 * t)
    return seamless(x)


def typing(seconds=10.0):
    n = int((seconds + 1) * SR)
    x = np.zeros(n)
    t0 = 0.2
    while t0 < seconds:
        burst = rng.integers(3, 12)
        for k in range(burst):
            L = 500
            t = np.arange(L) / SR
            s = int((t0 + k * rng.uniform(0.08, 0.16)) * SR)
            if s + L < n:
                x[s:s + L] += hp(rng.normal(0, 1, L), 1500) * np.exp(-t * 300) * rng.uniform(0.3, 0.6)
        t0 += burst * 0.12 + rng.uniform(0.6, 2.2)
    return seamless(x)


def phone_murmur(seconds=2.4, seed=0):
    """Suara di telepon yang samar: bukan kata-kata, hanya 'bentuk' bicara lewat bandpass."""
    g = np.random.default_rng(seed)
    n = int(seconds * SR)
    t = np.arange(n) / SR
    f0 = 210 + 30 * np.sin(2 * np.pi * 0.7 * t)
    src = np.sign(np.sin(2 * np.pi * np.cumsum(f0) / SR)) * 0.5 + g.normal(0, 0.15, n)
    syll = np.zeros(n)
    pos = 0.05
    while pos < seconds - 0.2:
        L = g.uniform(0.09, 0.22)
        s, e = int(pos * SR), int((pos + L) * SR)
        syll[s:e] = np.sin(np.linspace(0, np.pi, e - s)) * g.uniform(0.6, 1.0)
        pos += L + g.uniform(0.03, 0.12)
    v = hp(lp(src * syll, 2400, 2), 450, 2)
    return v * np.minimum(t / 0.05, 1) * np.minimum((seconds - t) / 0.1, 1)


def pencil(seconds=0.09):
    n = int(seconds * SR)
    t = np.arange(n) / SR
    return hp(lp(rng.normal(0, 1, n), 5000), 1800) * np.sin(np.pi * t / t[-1]) ** 2


def page_flip():
    n = int(0.45 * SR)
    t = np.arange(n) / SR
    env = np.exp(-((t - 0.16) / 0.09) ** 2)
    return hp(lp(rng.normal(0, 1, n), 4500), 600) * env


def swell():
    """Desiran naik + lonceng kecil (dunia menguning)."""
    n = int(3.0 * SR)
    t = np.arange(n) / SR
    noise = lp(rng.normal(0, 1, n), 1800) * (t / 3.0) ** 2 * np.minimum((3.0 - t) / 0.4, 1)
    bell = np.zeros(n)
    for i, f in enumerate([hz("D6"), hz("A6"), hz("F#6")]):
        s = int((1.6 + i * 0.18) * SR)
        L = n - s
        tt = np.arange(L) / SR
        bell[s:] += (np.sin(2 * np.pi * f * tt) + 0.3 * np.sin(2 * np.pi * f * 2.76 * tt)) * np.exp(-tt * 2.5) * 0.3
    return noise * 0.4 + bell


# ------------------------------------------------------------------ Kenangan 2: ringan dan sedikit jenaka

def pluck(freq, dur=0.6, vel=0.5):
    """Petikan pendek (staccato) untuk melodi K2: piano yang diredam cepat."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    v = np.zeros(n)
    for h, a in enumerate([1.0, 0.35, 0.12], start=1):
        v += a * np.sin(2 * np.pi * freq * h * t) * np.exp(-t * (7 + h * 3))
    v *= np.minimum(t / 0.004, 1.0) * vel
    return lp(v, 3200)


def memory_2():
    g = np.random.default_rng(3203)
    bpm = 96.0
    beat = 60.0 / bpm
    bar = beat * 4
    chords = {
        "D": ["D2", "A3", "D4", "F#4"], "Bm": ["B1", "F#3", "B3", "D4"], "G": ["G2", "D3", "G3", "B3"],
        "A": ["A2", "E3", "A3", "C#4"], "Em": ["E2", "B3", "E4", "G4"], "F#m": ["F#2", "C#3", "F#3", "A3"],
        "Gadd9": ["G2", "D3", "A3", "B3"], "Asus": ["A2", "E3", "A3", "D4"],
    }
    prog = ["D", "Bm", "G", "A", "D", "Bm", "Em", "Asus",
            "G", "D", "Em", "F#m", "G", "D", "Gadd9", "A"] * 2   # 32 birama ≈ 80 detik
    total = bar * len(prog)
    n = int((total + 3.0) * SR)
    piano = np.zeros(n)
    melody = np.zeros(n)
    pad = np.zeros(n)
    for i, ch in enumerate(prog):
        notes = chords[ch]
        t0 = i * bar
        # bas di 1, akor pendek di "dan"-nya ketukan 2 dan 4: langkah ringan
        place(piano, felt_piano(hz(notes[0]), 1.8, 0.5), t0)
        place(piano, felt_piano(hz(notes[0]) * 2, 1.0, 0.25), t0 + beat * 2)
        for off in (1.5, 3.5):
            for k in (2, 3):
                place(piano, felt_piano(hz(notes[k]), 0.5, 0.2), t0 + beat * off + g.uniform(0, 0.01))
        place(pad, warm_pad([hz(x) for x in notes[1:]], bar + 1.0), t0)
    # melodi petik: frasa pendek yang "melompat-lompat", lalu berhenti sejenak (ruang kosong)
    mel = [
        (0, 0.5, "F#5"), (0, 1, "A5"), (0, 2, "F#5"), (0, 2.5, "E5"), (1, 0, "D5"), (1, 2, "F#5"),
        (2, 0.5, "G5"), (2, 1, "B5"), (2, 2, "A5"), (3, 0, "E5"), (3, 1, "C#5"),
        (4, 0.5, "F#5"), (4, 1, "A5"), (4, 2, "B5"), (4, 3, "A5"), (5, 0, "F#5"), (5, 1.5, "D5"),
        (6, 0.5, "E5"), (6, 1, "G5"), (6, 2, "B5"), (7, 0, "A5"),
        (8, 0.5, "B5"), (8, 1, "D6"), (8, 2, "B5"), (9, 0, "A5"), (9, 1, "F#5"),
        (10, 0.5, "G5"), (10, 1, "E5"), (10, 2, "B4"), (11, 0, "C#5"), (11, 1, "A4"),
        (12, 0.5, "B4"), (12, 1, "D5"), (12, 2, "G5"), (13, 0, "F#5"), (13, 2, "A5"),
        (14, 0.5, "B5"), (14, 1, "A5"), (14, 2, "F#5"), (15, 0, "E5"),
    ]
    # putaran kedua lebih jarang: hanya frasa "pertanyaan", sisanya hening
    mel2 = [(b + 16, bt, nt) for b, bt, nt in mel if b in (0, 1, 2, 3, 8, 9, 10, 11)]
    for b, bt, note in mel + mel2:
        place(melody, pluck(hz(note), 0.7, 0.45), b * bar + bt * beat)
    L = int(total * SR)
    write("audio/music/k2_piano.ogg", loopify(reverb(piano), L), 0.6)
    write("audio/music/k2_melody.ogg", loopify(reverb(melody, mix=0.3), L), 0.45)
    write("audio/music/k2_pad.ogg", loopify(reverb(pad, mix=0.4), L), 0.3)


def breath():
    """Napas pelan (SFX [Sapa] muncul): noise lembut naik-turun."""
    n = int(1.6 * SR)
    t = np.arange(n) / SR
    env = np.sin(np.pi * np.clip(t / 1.5, 0, 1)) ** 2
    x = hp(lp(np.random.default_rng(41).normal(0, 1, n), 1400, 2), 250) * env
    return x


def almost():
    """Nada yang tidak diselesaikan, lalu satu langkah yang berhenti (GDD 8.3)."""
    n = int(2.4 * SR)
    x = np.zeros(n)
    place(x, felt_piano(hz("F#4"), 1.6, 0.4), 0.0)
    place(x, felt_piano(hz("A4"), 1.6, 0.38), 0.42)
    cut = felt_piano(hz("D5"), 0.2, 0.3)          # nada ketiga dimulai tapi langsung tertahan
    cut *= np.linspace(1, 0, len(cut)) ** 2
    place(x, cut, 0.95)
    L = int(0.07 * SR)
    t = np.arange(L) / SR
    step = lp(np.random.default_rng(7).normal(0, 1, L), 900) * np.exp(-t * 70) * 0.5
    place(x, step, 1.35)
    return reverb(x, 1.4, 0.3)


def classroom(seconds=10.0):
    """Dengung ruang kelas: AC rendah + gumam jauh yang samar."""
    g = np.random.default_rng(55)
    n = int((seconds + 1) * SR)
    t = np.arange(n) / SR
    x = lp(g.normal(0, 1, n), 300, 2) * 0.8 + 0.03 * np.sin(2 * np.pi * 100 * t)
    mur = np.zeros(n)
    for k in range(4):
        m = phone_murmur(seconds + 1, seed=20 + k)
        mur += np.roll(m, int(k * 0.7 * SR))[:n] if len(m) >= n else np.pad(m, (0, n - len(m)))
    x += lp(mur, 900) * 0.12
    return seamless(x)


def main_k2():
    print("Musik K2 …")
    memory_2()
    print("SFX K2 …")
    write("audio/sfx/breath.ogg", breath(), 0.35)
    write("audio/sfx/almost.ogg", almost(), 0.5)
    write("audio/ambience/classroom.ogg", classroom(), 0.35)
    print("Selesai.")


def memory_3():
    """K3: sunyi, nyaris hanya satu nada (GDD 8.1). Lapis 1 = satu nada piano, lapis 2 = pad tipis."""
    g = np.random.default_rng(3303)
    bpm = 60.0
    beat = 60.0 / bpm
    bar = beat * 4
    bars = 16                     # 64 detik
    total = bar * bars
    n = int((total + 4.0) * SR)
    piano = np.zeros(n)
    pad = np.zeros(n)
    # satu nada A4 yang kembali setiap dua birama; sesekali tetangganya, seperti ingatan yang lewat
    for b in range(0, bars, 2):
        t0 = b * bar + g.uniform(0, 0.03)
        place(piano, felt_piano(hz("A4"), 3.5, 0.32), t0)
        if b in (4, 12):
            place(piano, felt_piano(hz("F#4"), 2.8, 0.16), t0 + beat * 2.5)
        if b == 8:
            place(piano, felt_piano(hz("D5"), 2.8, 0.14), t0 + beat * 3)
        if b % 4 == 0:
            place(piano, felt_piano(hz("D2"), 4.0, 0.18), t0)
    for b in range(0, bars, 4):
        notes = ["D3", "A3", "E4"] if (b // 4) % 2 == 0 else ["B2", "F#3", "D4"]
        place(pad, warm_pad([hz(x) for x in notes], bar * 4 + 1.5), b * bar)
    L = int(total * SR)
    write("audio/music/k3_piano.ogg", loopify(reverb(piano, seconds=2.6, mix=0.4), L), 0.5)
    write("audio/music/k3_pad.ogg", loopify(reverb(pad, mix=0.45), L), 0.22)


def memory_4():
    """K4: lebih penuh, terasa kebersamaan (GDD 8.1). Pad hangat mulai ikut (K4–5)."""
    g = np.random.default_rng(3404)
    bpm = 84.0
    beat = 60.0 / bpm
    bar = beat * 4
    chords = {
        "D": ["D2", "A3", "D4", "F#4"], "A/C#": ["C#2", "A3", "C#4", "E4"], "Bm": ["B1", "F#3", "B3", "D4"],
        "G": ["G1", "D3", "G3", "B3"], "Em": ["E2", "B3", "E4", "G4"], "Asus": ["A1", "E3", "A3", "D4"],
        "A": ["A1", "E3", "A3", "C#4"], "Gmaj7": ["G1", "D3", "F#3", "B3"],
    }
    prog = ["D", "A/C#", "Bm", "G", "D", "A/C#", "Em", "Asus",
            "G", "D", "Em", "Bm", "Gmaj7", "D", "Em", "A",
            "D", "A/C#", "Bm", "G", "Em", "Asus", "D", "A"]   # 24 birama ≈ 69 detik
    total = bar * len(prog)
    n = int((total + 4.0) * SR)
    piano = np.zeros(n)
    melody = np.zeros(n)
    pad = np.zeros(n)
    for i, ch in enumerate(prog):
        notes = chords[ch]
        t0 = i * bar
        place(piano, felt_piano(hz(notes[0]), 2.6, 0.42), t0)
        # arpeggio delapanan yang mengalir: beberapa tangan bekerja bersama
        order = [1, 2, 3, 2, 1, 2, 3, 2]
        for k, idx in enumerate(order):
            place(piano, felt_piano(hz(notes[idx]), 0.9, 0.17 + (0.04 if k % 4 == 0 else 0.0)),
                  t0 + k * beat / 2 + g.uniform(0, 0.012))
        place(pad, warm_pad([hz(x) for x in notes[1:]], bar + 1.2), t0)
    mel = [
        (0, 0, "F#5", 1.6), (0, 2, "E5", 0.8), (0, 3, "D5", 0.8), (1, 0, "E5", 2.4),
        (2, 0, "D5", 1.0), (2, 1, "F#5", 1.0), (2, 2, "B5", 1.6), (3, 0, "A5", 2.8),
        (4, 0, "F#5", 1.6), (4, 2, "A5", 0.8), (4, 3, "B5", 0.8), (5, 0, "A5", 2.0), (5, 2.5, "E5", 1.0),
        (6, 0, "G5", 1.2), (6, 1.5, "F#5", 0.8), (6, 2, "E5", 1.2), (7, 0, "D5", 3.0),
        (8, 0, "B4", 1.0), (8, 1, "D5", 1.0), (8, 2, "G5", 1.6), (9, 0, "F#5", 2.4),
        (10, 0, "E5", 1.0), (10, 1, "G5", 1.0), (10, 2, "B5", 1.4), (11, 0, "A5", 1.0), (11, 1, "F#5", 2.0),
        (12, 0, "D5", 1.0), (12, 1, "F#5", 1.0), (12, 2, "A5", 1.4), (13, 0, "A5", 1.6), (13, 2, "F#5", 1.4),
        (14, 0, "G5", 1.0), (14, 1, "B5", 1.0), (14, 2, "A5", 1.0), (15, 0, "E5", 3.2),
    ]
    mel2 = [(b + 16, bt, nt, d) for b, bt, nt, d in mel if b < 8 and b not in (3, 7)]
    for b, bt, note, d in mel + mel2:
        place(melody, felt_piano(hz(note), d + 1.0, 0.34), b * bar + bt * beat)
    L = int(total * SR)
    write("audio/music/k4_piano.ogg", loopify(reverb(piano), L), 0.55)
    write("audio/music/k4_melody.ogg", loopify(reverb(melody, mix=0.32), L), 0.45)
    write("audio/music/k4_pad.ogg", loopify(reverb(pad, mix=0.42), L), 0.32)


def crowd(seconds=12.0, seed=44):
    """Keramaian acara, dibuat samar (GDD 8.2): gumaman banyak orang tanpa kata."""
    g = np.random.default_rng(seed)
    n = int(seconds * SR)
    x = np.zeros(n)
    t = np.arange(n) / SR
    for v in range(14):
        noise = g.standard_normal(n)
        f0 = g.uniform(300, 900)
        voice = lp(hp(noise, f0 * 0.6, 2), f0 * 1.6, 2)
        # suku kata: amplop acak 3–6 Hz yang kadang diam
        rate = g.uniform(3.0, 6.0)
        env = np.clip(np.sin(2 * np.pi * rate * t + g.uniform(0, 6)) * 0.7 + 0.3, 0, 1)
        gate = (np.sin(2 * np.pi * g.uniform(0.08, 0.2) * t + g.uniform(0, 6)) > -0.2).astype(float)
        gate = lp(gate, 3.0)
        x += voice * env * gate * g.uniform(0.4, 1.0)
    x = lp(x, 1800, 2)
    return seamless(x / (np.max(np.abs(x)) + 1e-9), 1.5)


def main_k34():
    print("Musik K3 …")
    memory_3()
    print("Musik K4 …")
    memory_4()
    print("Suasana K4 …")
    write("audio/ambience/crowd.ogg", crowd(), 0.3)
    print("Selesai.")


# ------------------------------------------------------------------ K5 dan Penutup

# Tema Hasya (GDD 8.1): D mayor, tempo 72, 4 birama. (nada, ketukan) — None = diam.
HASYA_THEME = [("F#4", 1), ("A4", 1), ("D5", 1), ("C#5", 1),
               ("B4", 1), ("A4", 1), ("F#4", 1), (None, 1),
               ("G4", 1), ("A4", 1), ("B4", 1), ("A4", 1),
               ("F#4", 1), ("E4", 1), ("D4", 2)]


def music_box(freq, dur=2.4, vel=0.5):
    """Kotak musik: sisir logam, harmonik tinggi meluruh cepat."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    v = np.zeros(n)
    for h, (a, dec) in enumerate([(1.0, 2.2), (0.35, 4.0), (0.22, 7.0), (0.08, 11.0)], start=1):
        f = freq * (h if h < 3 else h * 1.48)
        v += a * np.sin(2 * np.pi * f * t) * np.exp(-t * dec)
    env = np.minimum(t / 0.002, 1.0) * np.minimum((dur - t) / 0.2, 1.0)
    return v * env * vel


def memory_5():
    """K5: tenang, lalu mekar (GDD 8.1). Lapis 1 piano jarang, 2 melodi, 3 pad hangat."""
    g = np.random.default_rng(3505)
    bpm = 72.0
    beat = 60.0 / bpm
    bar = beat * 4
    chords = {
        "D": ["D2", "A3", "D4", "F#4"], "Dmaj7": ["D2", "A3", "C#4", "F#4"], "Bm": ["B1", "F#3", "B3", "D4"],
        "G": ["G1", "D3", "G3", "B3"], "Gmaj7": ["G1", "D3", "F#3", "B3"], "Em7": ["E2", "B3", "D4", "G4"],
        "Asus": ["A1", "E3", "A3", "D4"], "A": ["A1", "E3", "A3", "C#4"], "F#m": ["F#1", "C#3", "A3", "C#4"],
    }
    prog = ["Dmaj7", "Gmaj7", "Dmaj7", "Asus",
            "Bm", "Gmaj7", "Em7", "A",
            "D", "F#m", "G", "Asus",
            "Bm", "G", "Em7", "Asus", "D", "A"]      # 18 birama = 60 detik
    total = bar * len(prog)
    n = int((total + 4.0) * SR)
    piano = np.zeros(n)
    melody = np.zeros(n)
    pad = np.zeros(n)
    for i, ch in enumerate(prog):
        notes = chords[ch]
        t0 = i * bar
        place(piano, felt_piano(hz(notes[0]), 3.2, 0.36), t0)
        # mekar pelan: setengah pertama hanya dua nada per birama, lalu arpeggio
        order = [2, 3] if i < 8 else [1, 2, 3, 2]
        step = beat * (2 if i < 8 else 1)
        for k, idx in enumerate(order):
            place(piano, felt_piano(hz(notes[idx]), 1.6, 0.16), t0 + beat * 0.5 + k * step + g.uniform(0, 0.015))
        place(pad, warm_pad([hz(x) for x in notes[1:]], bar + 1.4), t0)
    mel = [
        (0, 1, "A4", 1.5), (0, 3, "D5", 1.0), (1, 0, "B4", 3.0),
        (2, 1, "A4", 1.0), (2, 2, "F#4", 1.0), (2, 3, "A4", 1.0), (3, 0, "E5", 3.5),
        (4, 0, "D5", 1.5), (4, 2, "C#5", 1.0), (4, 3, "B4", 1.0), (5, 0, "D5", 3.0),
        (6, 0, "B4", 1.0), (6, 1, "D5", 1.0), (6, 2, "G5", 2.0), (7, 0, "E5", 3.5),
        (8, 0, "F#5", 2.0), (8, 2, "E5", 1.0), (8, 3, "D5", 1.0), (9, 0, "C#5", 3.0),
        (10, 0, "B4", 1.0), (10, 1, "D5", 1.0), (10, 2, "G5", 1.5), (11, 0, "A5", 3.5),
        (12, 0, "F#5", 1.5), (12, 2, "D5", 1.0), (13, 0, "B4", 1.5), (13, 2, "D5", 1.5),
        (14, 0, "E5", 1.0), (14, 1, "F#5", 1.0), (14, 2, "G5", 1.5), (15, 0, "E5", 3.0), (16, 0, "D5", 4.0),
    ]
    for b, bt, note, d in mel:
        place(melody, felt_piano(hz(note), d + 1.2, 0.3), b * bar + bt * beat)
    L = int(total * SR)
    write("audio/music/k5_piano.ogg", loopify(reverb(piano, seconds=2.2, mix=0.34), L), 0.5)
    write("audio/music/k5_melody.ogg", loopify(reverb(melody, mix=0.34), L), 0.42)
    write("audio/music/k5_pad.ogg", loopify(reverb(pad, mix=0.44), L), 0.32)


def _theme_line(buf, start, beat, voice, octave_up=False, vel=0.5):
    t = start
    for note, beats in HASYA_THEME:
        if note:
            name = note if not octave_up else note[:-1] + str(int(note[-1]) + 1)
            place(buf, voice(hz(name), beats * beat + 1.6, vel), t)
        t += beats * beat
    return t


def hasya_theme_full():
    """[Sapa] berhasil (GDD 5.11, 8.1): melodi utuh lewat kotak musik, lalu diulang piano dan pad."""
    beat = 60.0 / 72.0
    bar = beat * 4
    n = int((bar * 8 + 6.0) * SR)
    x = np.zeros(n)
    # akor hangat pembuka (GDD 8.3: "Akor utuh yang hangat")
    place(x, warm_pad([hz(f) for f in ("D3", "A3", "D4", "F#4", "A4")], bar * 1.2) * 0.9, 0.0)
    _theme_line(x, 0.0, beat, lambda f, d, v: music_box(f, d, v), vel=0.55)   # oktaf sama dengan 2 nada di game
    t = bar * 4
    _theme_line(x, t, beat, lambda f, d, v: felt_piano(f, d, v), vel=0.42)
    for i, ch in enumerate([("D2", "A3", "F#4"), ("G1", "D3", "B3"), ("G1", "D3", "B3"), ("A1", "E3", "C#4")]):
        place(x, felt_piano(hz(ch[0]), bar + 1.5, 0.3), t + i * bar)
        place(x, warm_pad([hz(f) for f in ch[1:]], bar + 1.6) * 1.3, t + i * bar)
    place(x, warm_pad([hz(f) for f in ("D3", "A3", "D4", "F#4")], bar * 1.6) * 1.2, t + bar * 4)
    write("audio/music/hasya_theme.ogg", reverb(x, seconds=2.6, mix=0.36), 0.6)


def credits_theme():
    """Kredit (GDD 9.6 langkah 6): piano Tema Hasya versi panjang, sekitar 80 detik."""
    beat = 60.0 / 66.0
    bar = beat * 4
    rounds = 5
    n = int((bar * 4 * rounds + 8.0) * SR)
    x = np.zeros(n)
    chords = [("D2", "A3", "D4", "F#4"), ("B1", "F#3", "B3", "D4"), ("G1", "D3", "G3", "B3"), ("A1", "E3", "A3", "C#4")]
    for r in range(rounds):
        t0 = r * bar * 4
        for i, ch in enumerate(chords):
            place(x, felt_piano(hz(ch[0]), bar + 1.8, 0.3), t0 + i * bar)
            for k, nt in enumerate(ch[1:]):
                place(x, felt_piano(hz(nt), 2.2, 0.12), t0 + i * bar + beat * (1 + k))
        if r in (1, 2, 4):
            _theme_line(x, t0, beat, lambda f, d, v: felt_piano(f, d, v), octave_up=(r == 2), vel=0.38)
        if r == 3:
            _theme_line(x, t0, beat, lambda f, d, v: music_box(f, d, v), octave_up=True, vel=0.32)
    write("audio/music/credits.ogg", reverb(x, seconds=2.8, mix=0.38), 0.55)


def vibrate():
    """Getar ponsel pelan (GDD 8.3): dua dengung pendek di atas meja."""
    dur = 1.2
    n = int(dur * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for s0 in (0.0, 0.55):
        seg = (t >= s0) & (t < s0 + 0.38)
        env = np.clip(np.sin(np.pi * np.clip((t - s0) / 0.38, 0, 1)), 0, 1) * seg
        buzz = np.sign(np.sin(2 * np.pi * 150 * t)) * 0.6 + np.sin(2 * np.pi * 300 * t) * 0.4
        x += buzz * env
    return lp(x, 900, 2)


def main_k5():
    print("Musik K5 …")
    memory_5()
    print("Tema Hasya utuh + kredit …")
    hasya_theme_full()
    credits_theme()
    print("SFX K5 …")
    write("audio/sfx/vibrate.ogg", vibrate(), 0.4)
    print("Selesai.")


# ------------------------------------------------------------------ M6: tema menu

def menu_theme():
    """Tema menu (GDD 14.4): piano sangat jarang di atas pad tipis, D mayor, tempo 60.
    Bukan Tema Hasya: melodi itu hanya utuh di K5.11 dan kredit."""
    g = np.random.default_rng(606)
    beat = 1.0
    bar = beat * 4
    chords = [("D2", "A3", "D4", "F#4", "A4"), ("B1", "F#3", "B3", "D4", "F#4"),
              ("G1", "D3", "G3", "B3", "D4"), ("A1", "E3", "A3", "C#4", "E4")]
    prog = [0, 2, 0, 3, 1, 2, 0, 3, 0, 2, 1, 3, 2, 3, 0, 0]       # 16 birama = 64 detik
    total = bar * len(prog)
    n = int((total + 5.0) * SR)
    piano = np.zeros(n)
    pad = np.zeros(n)
    for i, ci in enumerate(prog):
        ch = chords[ci]
        t0 = i * bar
        place(piano, felt_piano(hz(ch[0]), 3.6, 0.26), t0)
        # dua sampai tiga nada jarang per birama, banyak ruang kosong
        picks = g.choice(range(1, len(ch)), size=g.integers(2, 4), replace=False)
        for k, idx in enumerate(sorted(picks)):
            place(piano, felt_piano(hz(ch[idx]), 2.4, 0.13 + 0.03 * g.random()), t0 + beat * (1 + k * 1.1) + g.uniform(0, 0.04))
        place(pad, warm_pad([hz(x) for x in ch[1:4]], bar + 1.4), t0)
    mix = reverb(piano, seconds=2.6, mix=0.4) * 1.0
    padr = reverb(pad, mix=0.45)
    out = np.zeros(max(len(mix), len(padr)))
    out[:len(mix)] += mix
    out[:len(padr)] += padr * 0.35
    write("audio/music/menu.ogg", loopify(out, int(total * SR)), 0.5)


def main_m6():
    print("Tema menu …")
    menu_theme()
    print("Selesai.")


def main():
    print("Musik …")
    memory_1()
    print("Suasana & SFX …")
    write("audio/ambience/rain.ogg", rain(), 0.5)
    write("audio/ambience/birds.ogg", birds(), 0.4)
    write("audio/ambience/fan.ogg", fan(), 0.4)
    write("audio/ambience/typing.ogg", typing(), 0.35)
    for i in range(3):
        write(f"audio/sfx/phone_murmur_{i}.ogg", phone_murmur(1.6 + i * 0.4, seed=i), 0.5)
    for i in range(3):
        write(f"audio/sfx/pencil_{i}.ogg", pencil(0.07 + 0.02 * i), 0.35)
    write("audio/sfx/page_flip.ogg", page_flip(), 0.5)
    write("audio/sfx/warm_swell.ogg", swell(), 0.55)
    print("Selesai.")


if __name__ == "__main__":
    import sys
    # python tools/gen_audio.py k2   → hanya aset Kenangan 2 (aset K1 tidak berubah)
    # python tools/gen_audio.py k34  → hanya aset Kenangan 3 dan 4
    # python tools/gen_audio.py k5   → hanya aset Kenangan 5 dan Penutup
    # python tools/gen_audio.py m6   → tema menu
    args = sys.argv[1:]
    if "k2" in args:
        main_k2()
    elif "k34" in args:
        main_k34()
    elif "k5" in args:
        main_k5()
    elif "m6" in args:
        main_m6()
    else:
        main()
