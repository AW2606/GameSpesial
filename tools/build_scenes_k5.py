"""Membangun file .tscn Kenangan 5 dan Penutup (GDD 9.5, 9.6).

Jalankan dari folder proyek:  python tools/build_scenes_k5.py
Logika tiap adegan ada di .gd dengan nama yang sama (ditulis tangan). Script ini hanya menata node.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from scene_builder import V, C, PV2, PCA  # noqa: E402
from build_scenes_k3k4 import (  # noqa: E402
    ROOT, SH, new_scene, sky, world, floor_tile, platform, sprite, npc, kuning, walls, zone, hint,
    collectible, light, finish, path_world, front_grass)

K5_MUSIC = ["res://audio/music/k5_piano.ogg", "res://audio/music/k5_melody.ogg", "res://audio/music/k5_pad.ogg"]


def k5(name, layers, **kw):
    return new_scene(name, "memory_5", K5_MUSIC, layers, music_key="k5", **kw)


def ep(name, layers, music, key, **kw):
    return new_scene(name, "epilogue", music, layers, music_key=key, **kw)


def room_at_night(s, palette=3, modulate=(0.7, 0.68, 0.86)):
    """Kamar di rumah Novalino (sama dengan K3.6), malam: meja, jendela, lampu meja."""
    sky(s, palette, modulate)
    s.node("Outside", "Node2D")
    s.node("Tree", "Sprite2D", parent="Outside", modulate=C(1.1, 1.1, 1.2), position=V(360, 110),
           texture=s.tex("res://art/sprites/tree_big.png"), centered=False)
    s.node("Leaves", "Node2D", parent="Outside", script=SH + "FallingLeaves.gd", position=V(424, 186),
           area=V(110, 4), count=7, fall_speed=10.0)
    s.node("Walls", "Sprite2D", texture=s.tex("res://art/bg/new_room_bg.png"), centered=False)
    world(s)
    floor_tile(s)
    platform(s, "Bed", (110, 287), 66, "res://art/sprites/bed.png", top_off=-6)
    platform(s, "Chair", (380, 292), 10, "res://art/sprites/chair.png", top_off=0)
    platform(s, "Desk", (424, 286), 58, "res://art/sprites/desk_mid.png", top_off=-14)
    platform(s, "Sill", (422, 251), 72)
    sprite(s, "DeskLamp", (448, 264), "res://art/sprites/desk_lamp.png", flip_h=True)
    light(s, "DeskLight", (444, 258), (1, 0.86, 0.6), 0.75, 1.0)
    light(s, "RoomLight", (320, 160), (0.8, 0.82, 1.0), 0.25, 3.0)


# ------------------------------------------------------------------ K5

def desk():
    s = k5("Desk", 1, ambience={"crickets": ["synth:crickets", -14.0]})
    room_at_night(s)
    shelf = platform(s, "Shelf", (500, 232), 40)
    s.node("Board", "ColorRect", parent=shelf, offset_left=-20.0, offset_top=0.0, offset_right=20.0, offset_bottom=3.0,
           color=C(0.3, 0.28, 0.46))
    cal = sprite(s, "CalendarSprite", (548, 200), "res://art/sprites/calendar_dec.png")
    sprite(s, "Circle", (-9.5, -1), "res://art/sprites/calendar_circle.png", parent=cal)
    collectible(s, "Star", (506, 222), "item", "bintang_kertas_kuning")
    sprite(s, "Notebook", (440, 270), "res://art/sprites/notebook_small.png")
    sprite(s, "Book", (436, 263), "res://art/sprites/book_bound.png", visible=False)
    sprite(s, "Laptop", (408, 265), "res://art/sprites/laptop_closed.png")
    light(s, "ScreenGlow", (408, 260), (0.75, 0.8, 1.0), 0.0, 0.5)
    zone(s, "ScreenZone", (408, 262), (18, 14))
    hint(s, "ScreenHint", (408, 260), 0.6)
    s.node("Phone", "ColorRect", parent="World", offset_left=424.0, offset_top=268.0, offset_right=431.0,
           offset_bottom=271.0, color=C(0.1, 0.1, 0.2))
    npc(s, "Adwa", (468, 300), "adwa", ["idle", "sit", "write", "laptop", "phone"], speaker="adwa", start="sit",
        facing=-1, size=(24, 40))
    s.node("PageSpot", "Node2D", parent="World", position=V(330, 288))
    kuning(s, (160, 298), "tile")
    walls(s)
    finish(s)
    return s


def editor():
    s = k5("Editor", 1, ambience={"fan": ["res://audio/ambience/fan.ogg", -24.0]})
    s.node("Bezel", "ColorRect", offset_right=640.0, offset_bottom=360.0, color=C(0.078, 0.086, 0.18))
    s.node("Toolbar", "ColorRect", offset_right=640.0, offset_bottom=26.0, color=C(0.114, 0.125, 0.26))
    for i, col in enumerate([(0.66, 0.43, 0.53), (0.91, 0.64, 0.43), (0.55, 0.7, 0.55)]):
        s.node(f"Dot{i}", "ColorRect", parent="Toolbar", offset_left=12.0 + i * 10, offset_top=10.0,
               offset_right=18.0 + i * 10, offset_bottom=16.0, color=C(*col))
    s.node("Tab", "ColorRect", offset_left=56.0, offset_top=6.0, offset_right=150.0, offset_bottom=26.0,
           color=C(0.078, 0.086, 0.18))
    s.node("Gutter", "ColorRect", offset_top=26.0, offset_right=62.0, offset_bottom=248.0, color=C(0.067, 0.075, 0.16))
    s.node("OutputPanel", "ColorRect", offset_left=40.0, offset_top=256.0, offset_right=600.0, offset_bottom=342.0,
           color=C(0.05, 0.055, 0.13))
    s.node("OutputEdge", "ColorRect", offset_left=40.0, offset_top=252.0, offset_right=600.0, offset_bottom=256.0,
           color=C(0.2, 0.2, 0.36))
    world(s)
    s.node("Code", "Node2D", parent="World")
    fl = s.node("Floor", "StaticBody2D", parent="World", position=V(320, 256))
    s.node("Shape", "CollisionShape2D", parent=fl, shape=s.rect(560, 8))
    s.node("Run", "Node2D", parent="World", position=V(548, 240))
    zone(s, "RunZone", (548, 238), (56, 26))
    hint(s, "RunHint", (548, 238), 0.7, delay=8.0)
    s.node("Output", "Node2D", parent="World", position=V(56, 270))
    kuning(s, (110, 250), "tile")
    walls(s, 30, 610)
    finish(s)
    return s


def lab():
    s = k5("Lab", 2, ambience={"room": ["res://audio/ambience/classroom.ogg", -24.0]})
    sky(s, 1, (0.92, 0.9, 0.98))
    s.node("Walls", "Sprite2D", texture=s.tex("res://art/bg/classroom_bg.png"), centered=False)
    world(s)
    floor_tile(s)
    sprite(s, "ChairA", (250, 292), "res://art/sprites/chair.png")
    sprite(s, "ChairB", (398, 292), "res://art/sprites/chair.png", flip_h=True)
    sprite(s, "ChairC", (428, 292), "res://art/sprites/chair.png", flip_h=True)
    npc(s, "Friend", (398, 300), "npc_h", ["idle", "sit", "write"], speaker="teman", start="write", facing=-1)
    npc(s, "Hasya", (430, 300), "hasya", ["idle", "write"], speaker="hasya", start="write", facing=-1, size=(24, 40),
        aura=True, anim_fps={"idle": 2.0, "write": 4.0})
    platform(s, "Table", (336, 275), 180, "res://art/sprites/lab_table.png", sprite_off=(0, 15))
    sprite(s, "LaptopA", (282, 267), "res://art/sprites/laptop_dark.png")
    light(s, "GlowA", (282, 262), (0.75, 0.8, 1.0), 0.45, 0.4)
    sprite(s, "LaptopB", (380, 267), "res://art/sprites/laptop_dark.png", flip_h=True)
    sprite(s, "Notes", (412, 273), "res://art/sprites/notebook_small.png")
    npc(s, "Adwa", (-30, 300), "adwa", ["idle", "walk", "sit", "laptop"], speaker="adwa", size=(24, 40), walk_speed=34.0)
    zone(s, "TableZone", (336, 266), (60, 16))
    hint(s, "TableHint", (336, 268), 0.6, delay=6.0)
    collectible(s, "Balloon", (456, 252), "item", "balon_kuning")
    zone(s, "Exit", (624, 260), (30, 80))
    hint(s, "ExitHint", (616, 280), 0.6, delay=4.0)
    kuning(s, (60, 298), "tile")
    walls(s)
    finish(s)
    return s


def phone():
    s = k5("Phone", 1, ambience={"fan": ["res://audio/ambience/fan.ogg", -20.0], "crickets": ["synth:crickets", -16.0]})
    s.node("Night", "ColorRect", offset_right=640.0, offset_bottom=360.0, color=C(0.07, 0.07, 0.16))
    s.node("DeskTop", "ColorRect", offset_top=340.0, offset_right=640.0, offset_bottom=360.0, color=C(0.17, 0.16, 0.32))
    s.node("DeskEdge", "ColorRect", offset_top=340.0, offset_right=640.0, offset_bottom=341.0, color=C(0.71, 0.54, 0.49))
    s.node("PhoneUI", "Node2D")             # diisi Phone.gd: badan ponsel, layar, gelembung chat
    world(s)
    light(s, "Lamp", (560, 300), (1, 0.86, 0.6), 0.45, 2.2)
    df = s.node("DeskFloor", "StaticBody2D", parent="World", position=V(320, 344))
    s.node("Shape", "CollisionShape2D", parent=df, shape=s.rect(640, 8))
    bar = s.node("InputBar", "StaticBody2D", parent="World", position=V(320, 322))
    s.node("Shape", "CollisionShape2D", parent=bar, shape=s.rect(228, 8), one_way_collision=True)
    s.node("Objects", "Node2D", parent="World")
    zone(s, "SendZone", (420, 306), (22, 26))
    zone(s, "PhoneZone", (320, 320), (300, 60))
    hint(s, "PhoneHint", (320, 200), 1.4, delay=5.0)
    kuning(s, (236, 316), "tile")
    walls(s)
    finish(s)
    return s


def final_path():
    s = k5("FinalPath", 2, room=(0, 0, 1400, 360), ambience={"birds": ["res://audio/ambience/birds.ogg", -26.0], "wind": ["synth:wind", -10.0]})
    path_world(s, 0, (1.0, 0.95, 0.92), 1.0, leaves=True, fireflies=True)
    npc(s, "Adwa", (130, 300), "adwa", ["idle", "walk", "down", "wave"], speaker="adwa", size=(24, 40), walk_speed=20.0)
    npc(s, "Hasya", (1520, 300), "hasya", ["idle", "walk"], speaker="hasya", facing=-1, size=(24, 40), aura=True,
        walk_speed=18.0)
    kuning(s, (84, 298))
    walls(s, -10, 1410)
    front_grass(s)
    finish(s, sapa=True)
    return s


# ------------------------------------------------------------------ Penutup

def letter():
    s = ep("Letter", 1, K5_MUSIC, "k5")
    room_at_night(s, palette=0, modulate=(0.92, 0.84, 0.78))
    nb = platform(s, "NotebookTop", (412, 263), 44)
    sprite(s, "Sprite", (0, 4.5), "res://art/sprites/notebook_closed.png", parent=nb)
    kuning(s, (412, 255), "wood")
    walls(s)
    finish(s)
    return s


def ending():
    s = ep("Ending", 1, ["res://audio/music/credits.ogg"], "credits")
    s.node("Back", "ColorRect", offset_right=640.0, offset_bottom=360.0, color=C(0.1, 0.08, 0.16))
    s.node("Glow", "Sprite2D", position=V(320, 176), scale=V(4.2, 4.2), modulate=C(1, 0.82, 0.4, 0.0),
           texture=s.tex("res://art/fx/glow.png"))
    world(s)
    s.node("Jar", "Sprite2D", parent="World", position=V(320, 176), scale=V(2, 2), texture=s.tex("res://art/sprites/jar.png"),
           modulate=C(1, 1, 1, 0))
    s.node("Items", "Node2D", parent="World")
    fl = s.node("Shelf", "StaticBody2D", parent="World", position=V(320, 264))
    s.node("Shape", "CollisionShape2D", parent=fl, shape=s.rect(640, 8))
    s.node("ShelfLine", "ColorRect", parent="World", offset_left=120.0, offset_top=260.0, offset_right=520.0,
           offset_bottom=262.0, color=C(0.91, 0.77, 0.42, 0.0))
    kuning(s, (410, 258), "wood")
    walls(s, 100, 540)
    s.node("Cam", "Camera2D", position=V(320, 180))   # kamera tetap (bukan CameraRig)
    s.node("WorldGrade", instance=SH + "WorldGrade.tscn")
    s.node("StoryUI", "CanvasLayer", script=SH + "StoryUI.gd")
    s.node("Cards", "CanvasLayer", layer=50)
    s.node("NotebookMenu", "CanvasLayer", script=SH + "NotebookMenu.gd", show_icon=False)
    return s


def stroll():
    s = ep("Stroll", 3, K5_MUSIC, "k5", room=(0, 0, 1400, 360),
           ambience={"birds": ["res://audio/ambience/birds.ogg", -24.0], "wind": ["synth:wind", -10.0]})
    path_world(s, 0, (1.0, 0.95, 0.92), 1.0, leaves=True, fireflies=True)
    kuning(s, (120, 298))
    walls(s, -10, 1410)
    front_grass(s)
    finish(s)
    return s


def main():
    os.makedirs(os.path.join(ROOT, "scenes/memory_5"), exist_ok=True)
    os.makedirs(os.path.join(ROOT, "scenes/epilogue"), exist_ok=True)
    print("Scene K5 …")
    for fn in (desk, editor, lab, phone, final_path):
        sc = fn()
        sc.save(f"scenes/memory_5/{sc.root}.tscn", ROOT)
    print("Scene Penutup …")
    for fn in (letter, ending, stroll):
        sc = fn()
        sc.save(f"scenes/epilogue/{sc.root}.tscn", ROOT)


if __name__ == "__main__":
    main()
