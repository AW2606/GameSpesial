"""Normalisasi loudness (GDD 8.3 Mixing, GDD 17 Audio). Butuh ffmpeg.

- Musik: semua stem satu kenangan diukur bersama (campuran penuh), lalu diskalakan
  dengan gain yang sama supaya campuran penuhnya mencapai target. Keseimbangan antar
  stem tidak berubah.
- Suasana latar: tiap loop dinormalkan sendiri. Volume per adegan diatur di scene.
- Puncak sejati dijaga di bawah -1 dBTP (kalau target terlalu keras, gain dikurangi).

Aman dijalankan berulang: selalu mengukur ulang dulu. Jalankan setelah gen_audio.py.
    python tools/loudness.py          # ukur dan normalkan
    python tools/loudness.py --check  # hanya ukur
"""
import os
import re
import subprocess
import sys

ROOT = os.path.join(os.path.dirname(__file__), "..")

# Target LUFS terintegrasi file (sebelum bus). Lihat BUS_BASE_DB di AudioManager.gd.
MUSIC = {
    "k1": (["k1_piano", "k1_melody", "k1_pad"], -17.0),
    "k2": (["k2_piano", "k2_melody", "k2_pad"], -17.0),
    "k3": (["k3_piano", "k3_pad"], -19.0),          # sunyi, nyaris satu nada
    "k4": (["k4_piano", "k4_melody", "k4_pad"], -16.5),
    "k5": (["k5_piano", "k5_melody", "k5_pad"], -17.0),
    "menu": (["menu"], -19.0),
    "credits": (["credits"], -17.0),
    "hasya_theme": (["hasya_theme"], -16.0),        # satu-satunya saat melodi utuh
}
AMBIENCE_TARGET = -24.0
AMBIENCE = ["birds", "classroom", "crowd", "fan", "rain", "typing"]
PEAK_CEIL = -1.5


def measure(paths):
    """LUFS terintegrasi dan true peak campuran (jumlah, tanpa pembagian) dari beberapa file."""
    args = ["ffmpeg", "-hide_banner", "-nostats"]
    for p in paths:
        args += ["-i", p]
    if len(paths) > 1:
        chain = "".join(f"[{i}:a]" for i in range(len(paths)))
        filt = f"{chain}amix=inputs={len(paths)}:normalize=0:duration=longest,ebur128=peak=true"
    else:
        filt = "ebur128=peak=true"
    args += ["-filter_complex", filt, "-f", "null", "-"]
    out = subprocess.run(args, capture_output=True, text=True, encoding="utf-8", errors="replace").stderr
    summary = out[out.rfind("Summary:"):]
    i = float(re.search(r"I:\s+(-?[\d.]+|-inf) LUFS", summary).group(1))
    pk = re.search(r"Peak:\s+(-?[\d.]+|-inf) dBFS", summary)
    return i, float(pk.group(1)) if pk else -99.0


def apply_gain(path, gain_db):
    tmp = path + ".tmp.ogg"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-af", f"volume={gain_db:.2f}dB",
                    "-c:a", "libvorbis", "-q:a", "5", tmp], check=True)
    os.replace(tmp, path)


def main(check_only):
    worst = []
    for key, (stems, target) in MUSIC.items():
        paths = [os.path.join(ROOT, "audio", "music", s + ".ogg") for s in stems]
        lufs, peak = measure(paths)
        gain = target - lufs
        gain = min(gain, PEAK_CEIL - peak)
        print(f"musik {key:12s} {lufs:6.1f} LUFS  puncak {peak:5.1f} dBTP  gain {gain:+5.1f} dB")
        if not check_only and abs(gain) > 0.3:
            for p in paths:
                apply_gain(p, gain)
        worst.append(peak + (gain if not check_only else 0.0))
    for name in AMBIENCE:
        p = os.path.join(ROOT, "audio", "ambience", name + ".ogg")
        lufs, peak = measure([p])
        gain = min(AMBIENCE_TARGET - lufs, PEAK_CEIL - peak)
        print(f"latar {name:13s} {lufs:6.1f} LUFS  puncak {peak:5.1f} dBTP  gain {gain:+5.1f} dB")
        if not check_only and abs(gain) > 0.3:
            apply_gain(p, gain)
    print(f"puncak tertinggi setelah gain: {max(worst):.1f} dBTP")


if __name__ == "__main__":
    main("--check" in sys.argv)
