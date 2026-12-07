"""Daftar periksa GDD 17 "Semua teks cerita cocok persis dengan novel".

Mengumpulkan semua teks cerita dari data/story/*.json, data/notes.json, dan string
bertanda kutip di skrip adegan yang dikenal, lalu memastikan tiap teks muncul persis
(setelah tanda kutip dan spasi diseragamkan) di naskah novel atau di GDD.

    python tools/check_text.py <novel.txt>

novel.txt adalah teks naskah .docx (misalnya hasil ekstraksi python-docx).
Teks UI baru di GDD A.3 dianggap sah karena memang ada di GDD.
"""
import glob
import json
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(__file__), "..")
GDD = os.path.join(ROOT, "..", "GDD - Takdir yang Tak Menyapa (Game).md")

TEXT_KEYS = {"text", "lines", "line", "caption", "message", "messages", "title", "label", "quote"}
SKIP_KEYS = {"id", "scene", "type", "do", "speaker", "sender", "item", "icon", "path", "next"}

# String di skrip yang memang teks cerita (dicek juga), bukan label UI dari A.3.
SCRIPT_TEXT = re.compile(r'(?:const\s+\w*(?:MSG|TEXT|LINE|OUTPUT|HIST)\w*\s*:?=\s*|\.text\s*=\s*)"([^"]{6,})"')


def norm(s):
    s = s.replace("“", '"').replace("”", '"').replace("‘", "'").replace("’", "'")
    s = s.replace("…", "...").replace("—", "-").replace("–", "-")
    s = s.replace("*", "")
    return re.sub(r"\s+", " ", s).strip()


def loose(p, novel):
    """Kutipan dialog: di novel diikuti tag ("...dulu," jawabku), di game diakhiri titik.
    Potongan narasi yang diawali "..." juga dicek tanpa elipsisnya. Tiap kalimat dicek sendiri."""
    p = p.lstrip(". ").strip()
    sentences = [x for x in re.split(r"(?<=[.!?])\s+", p) if x]
    for x in sentences:
        core = x.rstrip(".,!?").strip()
        if len(core) < 3 or core not in novel:
            return False
    return True


UI_TYPES = {"objective", "bridge", "toast"}   # teks UI baru (tujuan, catatan penghubung) — disetujui penulis


def walk(node, path, out):
    if isinstance(node, dict) and node.get("type") in UI_TYPES:
        return
    if isinstance(node, dict):
        for k, v in node.items():
            if k in SKIP_KEYS:
                continue
            if k in TEXT_KEYS and isinstance(v, str):
                out.append((path + "." + k, v))
            elif k in TEXT_KEYS and isinstance(v, list) and all(isinstance(x, str) for x in v):
                for i, x in enumerate(v):
                    out.append((f"{path}.{k}[{i}]", x))
            else:
                walk(v, f"{path}.{k}", out)
    elif isinstance(node, list):
        for i, v in enumerate(node):
            tag = v.get("id") if isinstance(v, dict) and "id" in v else i
            walk(v, f"{path}[{tag}]", out)


def pieces(text):
    """Teks yang dipotong pemain (/ atau baris baru) dicek per bagian."""
    for part in re.split(r"\s*/\s*|\n+", text):
        part = part.strip()
        if len(part) >= 3:
            yield part


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(2)
    novel = norm(open(sys.argv[1], encoding="utf-8").read())
    gdd = norm(open(GDD, encoding="utf-8").read())
    found = []
    for f in sorted(glob.glob(os.path.join(ROOT, "data", "story", "*.json"))) + [os.path.join(ROOT, "data", "notes.json")]:
        walk(json.load(open(f, encoding="utf-8")), os.path.basename(f), found)
    for f in sorted(glob.glob(os.path.join(ROOT, "scenes", "**", "*.gd"), recursive=True)):
        if os.sep + "test" + os.sep in f or "/test/" in f:
            continue
        for m in SCRIPT_TEXT.finditer(open(f, encoding="utf-8").read()):
            found.append((os.path.relpath(f, ROOT) + " (skrip)", m.group(1)))
    bad = 0
    gdd_only = 0
    for where, text in found:
        for part in pieces(text):
            p = norm(part)
            if p in novel or loose(p, novel):
                continue
            if p in gdd:
                gdd_only += 1
                if "-v" in sys.argv:
                    print(f"HANYA GDD    {where}: {part}")
                continue
            bad += 1
            print(f"TIDAK COCOK  {where}: {part}")
    print(f"{len(found)} teks dicek; {gdd_only} bagian hanya ada di GDD; {bad} tidak cocok.")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
