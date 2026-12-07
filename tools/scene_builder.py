"""Penulis .tscn kecil untuk scene kenangan (dipakai build_scenes_k3k4.py).

Nilai Python diterjemahkan ke literal Godot:
  V(x, y) → Vector2, VI(x, y) → Vector2i, C(r, g, b, a) → Color, R(x, y, w, h) → Rect2,
  PSA([...]) → PackedStringArray, PV2([...]) → PackedVector2Array, PCA([...]) → PackedColorArray,
  Raw("...") → apa adanya, dict → Dictionary, bool/int/float/str seperti biasa.
"""
import os


class Raw(str):
    pass


def V(x, y):
    return Raw(f"Vector2({_n(x)}, {_n(y)})")


def VI(x, y):
    return Raw(f"Vector2i({int(x)}, {int(y)})")


def C(r, g, b, a=1.0):
    return Raw(f"Color({_n(r)}, {_n(g)}, {_n(b)}, {_n(a)})")


def R(x, y, w, h):
    return Raw(f"Rect2({_n(x)}, {_n(y)}, {_n(w)}, {_n(h)})")


def PSA(items):
    return Raw("PackedStringArray(" + ", ".join(_lit(i) for i in items) + ")")


def PV2(pts):
    return Raw("PackedVector2Array(" + ", ".join(f"{_n(x)}, {_n(y)}" for x, y in pts) + ")")


def PCA(cols):
    flat = []
    for c in cols:
        flat += list(c) + ([1.0] if len(c) == 3 else [])
    return Raw("PackedColorArray(" + ", ".join(_n(v) for v in flat) + ")")


def _n(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, int):
        return str(v)
    s = repr(float(v))
    return s[:-2] if s.endswith(".0") and False else s


def _lit(v):
    if isinstance(v, Raw):
        return str(v)
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return _n(v)
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"') + '"'
    if isinstance(v, dict):
        return "{" + ", ".join(f"{_lit(k)}: {_lit(x)}" for k, x in v.items()) + "}"
    if isinstance(v, (list, tuple)):
        return "[" + ", ".join(_lit(x) for x in v) + "]"
    raise TypeError(v)


class Scene:
    def __init__(self, root_name, root_type="Node2D", script=None, **props):
        self.ext = []          # (type, path, id)
        self.sub = []          # (type, id, props)
        self.nodes = []        # (header, props)
        self._ext_ids = {}
        self.root = root_name
        hdr = f'[node name="{root_name}" type="{root_type}"]'
        if script:
            props = {"script": self.res("Script", script), **props}
        self.nodes.append((hdr, props))

    def res(self, typ, path):
        key = (typ, path)
        if key not in self._ext_ids:
            rid = f"{len(self.ext) + 1}_r"
            self.ext.append((typ, path, rid))
            self._ext_ids[key] = rid
        return Raw(f'ExtResource("{self._ext_ids[key]}")')

    def tex(self, path):
        return self.res("Texture2D", path)

    def subres(self, typ, **props):
        sid = f"{typ}_{len(self.sub) + 1}"
        self.sub.append((typ, sid, props))
        return Raw(f'SubResource("{sid}")')

    def rect(self, w, h):
        return self.subres("RectangleShape2D", size=V(w, h))

    def circle(self, r):
        return self.subres("CircleShape2D", radius=float(r))

    def node(self, name, typ=None, parent=".", instance=None, script=None, **props):
        if instance:
            hdr = f'[node name="{name}" parent="{parent}" instance={self.res("PackedScene", instance)}]'
        else:
            hdr = f'[node name="{name}" type="{typ}" parent="{parent}"]'
        if script:
            props = {"script": self.res("Script", script), **props}
        self.nodes.append((hdr, props))
        return (name if parent == "." else f"{parent}/{name}")

    def save(self, rel_path, root_dir):
        lines = [f"[gd_scene load_steps={len(self.ext) + len(self.sub) + 1} format=3]", ""]
        for typ, path, rid in self.ext:
            lines.append(f'[ext_resource type="{typ}" path="{path}" id="{rid}"]')
        lines.append("")
        for typ, sid, props in self.sub:
            lines.append(f'[sub_resource type="{typ}" id="{sid}"]')
            for k, v in props.items():
                lines.append(f"{k} = {_lit(v)}")
            lines.append("")
        for hdr, props in self.nodes:
            lines.append(hdr)
            for k, v in props.items():
                lines.append(f"{k} = {_lit(v)}")
            lines.append("")
        path = os.path.join(root_dir, rel_path)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(lines))
        print("  ", rel_path)
