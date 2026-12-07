"""Membangun file .tscn Kenangan 3 dan 4 (GDD 9.3, 9.4).

Jalankan dari folder proyek:  python tools/build_scenes_k3k4.py
Logika tiap adegan ada di .gd dengan nama yang sama (ditulis tangan). Script ini hanya menata node.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from scene_builder import Scene, Raw, V, VI, C, R, PSA, PV2, PCA  # noqa: E402

ROOT = os.path.join(os.path.dirname(__file__), "..")
SH = "res://scenes/shared/"
NPC = SH + "Npc.gd"

K3_MUSIC = ["res://audio/music/k3_piano.ogg", "res://audio/music/k3_pad.ogg"]
K4_MUSIC = ["res://audio/music/k4_piano.ogg", "res://audio/music/k4_melody.ogg", "res://audio/music/k4_pad.ogg"]


# ------------------------------------------------------------------ potongan umum

def new_scene(name, memory, music, layers, room=(0, 0, 640, 360), ambience=None, music_key=None):
    s = Scene(name, script=f"res://scenes/{memory}/{name}.gd", memory_id=memory,
              room=R(*room), music_key=music_key or ("k3" if memory == "memory_3" else "k4"),
              music_paths=PSA(music), music_layers=layers, ambience=ambience or {})
    return s


def sky(s, palette, modulate=(1, 1, 1)):
    s.node("ParallaxSky", instance=SH + "ParallaxSky.tscn", palette=palette)
    s.node("CanvasModulate", "CanvasModulate", color=C(*modulate))


def outdoor_layers(s, bright=1.0, near=True, clouds=True):
    def par(name, scale, tex, y, mod, times=3, auto=None):
        props = dict(scroll_scale=V(scale, 1), repeat_size=V(640, 0), repeat_times=times)
        if auto:
            props["autoscroll"] = V(auto, 0)
        s.node(name, "Parallax2D", **props)
        s.node("Sprite", "Sprite2D", parent=name, modulate=C(*mod), position=V(0, y), texture=s.tex(tex), centered=False)
    b = bright
    if clouds:
        par("Clouds", 0.05, "res://art/bg/clouds.png", 18, (1.7 * b, 1.7 * b, 1.8 * b, 0.55), auto=2)
    par("FarCity", 0.15, "res://art/bg/far_city.png", 94, (2.0 * b, 2.0 * b, 2.15 * b, 1))
    par("TreesFar", 0.3, "res://art/bg/trees_far.png", 134, (1.8 * b, 1.9 * b, 2.05 * b, 1))
    if near:
        par("TreesNear", 0.6, "res://art/bg/trees_near.png", 52, (1.6 * b, 1.7 * b, 1.85 * b, 1), times=4)


def world(s):
    s.node("World", "Node2D")


def ground(s, x0, x1, y=300, surface="asphalt", colors=None, top=(0.2, 0.2, 0.32), bottom=(0.07, 0.08, 0.16)):
    s.node("Ground", "StaticBody2D", parent="World", script=SH + "TerrainPolygon.gd",
           surface=PV2([(x0, y), (x1, y)]), bottom=380.0, top_color=C(*top), bottom_color=C(*bottom),
           path_colors=PCA(colors or [(0.9, 0.86, 0.84), (0.6, 0.55, 0.62), (0.23, 0.21, 0.34)]),
           path_surface=surface)


def floor_tile(s, x0=-20, x1=660):
    s.node("Floor", "StaticBody2D", parent="World", script=SH + "TerrainPolygon.gd",
           surface=PV2([(x0, 300), (x1, 300)]), bottom=380.0, top_color=C(0.22, 0.2, 0.36),
           bottom_color=C(0.09, 0.09, 0.19), path_colors=PCA([(0.55, 0.5, 0.66), (0.31, 0.29, 0.49)]), path_surface="tile")


def platform(s, name, pos, w, sprite=None, sprite_off=(0, 0), top_off=0, parent="World"):
    p = s.node(name, "StaticBody2D", parent=parent, position=V(*pos))
    if sprite:
        s.node("Sprite", "Sprite2D", parent=p, position=V(*sprite_off), texture=s.tex(sprite))
    s.node("Top", "CollisionShape2D", parent=p, position=V(0, top_off), shape=s.rect(w, 2), one_way_collision=True)
    return p


def sprite(s, name, pos, tex, parent="World", **kw):
    return s.node(name, "Sprite2D", parent=parent, position=V(*pos), texture=s.tex(tex), **kw)


def npc(s, name, pos, prefix, anims, speaker="", start="idle", facing=1, size=(22, 38), parent="World", **kw):
    props = dict(position=V(*pos), speaker_id=speaker, sprite_prefix=prefix, frame_size=VI(*size),
                 animations=PSA(anims), start_animation=start, facing=facing)
    props.update(kw)
    return s.node(name, "Node2D", parent=parent, script=NPC, **props)


def kuning(s, pos, surface="asphalt"):
    s.node("Kuning", parent="World", instance=SH + "Kuning.tscn", position=V(*pos), surface=surface)


def walls(s, left=-10, right=650):
    shp = s.rect(20, 900)
    s.node("WallL", "StaticBody2D", parent="World", position=V(left, 0))
    s.node("Shape", "CollisionShape2D", parent="World/WallL", shape=shp)
    s.node("WallR", "StaticBody2D", parent="World", position=V(right, 0))
    s.node("Shape", "CollisionShape2D", parent="World/WallR", shape=shp)


def zone(s, name, pos, size, parent="World"):
    z = s.node(name, "Area2D", parent=parent, position=V(*pos), script=SH + "TriggerZone.gd")
    s.node("Shape", "CollisionShape2D", parent=z, shape=s.rect(*size))
    return z


def hint(s, name, pos, radius=0.5, delay=20.0, parent="World"):
    return s.node(name, "Node2D", parent=parent, position=V(*pos), script=SH + "HintGlow.gd", radius=radius, delay=delay)


def collectible(s, name, pos, kind, cid, parent="World"):
    return s.node(name, "Area2D", parent=parent, position=V(*pos), script=SH + "Collectible.gd", kind=kind, id=cid)


def light(s, name, pos, color, energy, scale, parent="World"):
    if not hasattr(s, "_light_tex"):
        grad = s.subres("Gradient", offsets=__import__("scene_builder").Raw("PackedFloat32Array(0, 1)"),
                        colors=PCA([(1, 1, 1, 1), (1, 1, 1, 0)]))
        s._light_tex = s.subres("GradientTexture2D", gradient=grad, width=256, height=256, fill=1,
                                fill_from=V(0.5, 0.5), fill_to=V(1, 0.5))
    return s.node(name, "PointLight2D", parent=parent, position=V(*pos), color=C(*color), energy=energy,
                  texture=s._light_tex, texture_scale=scale)


def lamps(s, xs, parent="World"):
    s.node("Lamps", "Node2D", parent=parent)
    for i, x in enumerate(xs):
        s.node(f"Lamp{i + 1}", parent=f"{parent}/Lamps", instance=SH + "Lamp.tscn", position=V(x, 300))


def front_grass(s):
    s.node("FrontGrass", "Parallax2D", scroll_scale=V(1.3, 1), repeat_size=V(640, 0), repeat_times=4)
    s.node("Sprite", "Sprite2D", parent="FrontGrass", modulate=C(1, 1, 1, 0.9), position=V(0, 318),
           texture=s.tex("res://art/bg/grass_front.png"), centered=False)


def finish(s, sapa=False, laptop_hud=False):
    s.node("Camera", "Camera2D", position=V(320, 180), script=SH + "CameraRig.gd",
           target_path=Raw('NodePath("../World/Kuning")'))
    s.node("WorldGrade", instance=SH + "WorldGrade.tscn")
    s.node("StoryUI", "CanvasLayer", script=SH + "StoryUI.gd")
    if sapa:
        s.node("SapaButton", "CanvasLayer", script=SH + "SapaButton.gd")
    if laptop_hud:
        s.node("LaptopHud", "CanvasLayer", script=SH + "LaptopHud.gd")
    s.node("NotebookMenu", "CanvasLayer", script=SH + "NotebookMenu.gd")


def dorm_room(s, palette=1, modulate=(0.95, 0.93, 1.0)):
    """Kamar TB2 (siang) dengan pijakan: kasur, bangku, meja panjang, rak."""
    sky(s, palette, modulate)
    s.node("Walls", "Sprite2D", texture=s.tex("res://art/bg/dorm_bg.png"), centered=False,
           region_enabled=True, region_rect=R(1000, 0, 640, 360))
    world(s)
    floor_tile(s)
    platform(s, "Bed", (100, 287), 66, "res://art/sprites/bed.png", top_off=-6)
    s.node("Stool", "StaticBody2D", parent="World", script=SH + "TerrainPolygon.gd",
           surface=PV2([(178, 300), (178, 284), (198, 284), (198, 300)]), bottom=300.0,
           top_color=C(0.25, 0.21, 0.36), bottom_color=C(0.16, 0.14, 0.27), path_colors=PCA([(0.71, 0.54, 0.49)]))
    platform(s, "Desk", (340, 284), 258, "res://art/sprites/desk_long.png", top_off=-15)
    shelf = platform(s, "Shelf", (520, 246), 52)
    s.node("Board", "ColorRect", parent=shelf, offset_left=-26.0, offset_top=0.0, offset_right=26.0, offset_bottom=4.0,
           color=C(0.3, 0.28, 0.46))
    light(s, "RoomLight", (320, 140), (1, 0.95, 0.85), 0.35, 3.0)


# ------------------------------------------------------------------ K3

def calendar():
    s = new_scene("Calendar", "memory_3", K3_MUSIC, 2,
                  ambience={"birds": ["res://audio/ambience/birds.ogg", -20.0], "fan": ["res://audio/ambience/fan.ogg", -16.0]})
    dorm_room(s)
    sprite(s, "CalendarSprite", (600, 196), "res://art/sprites/calendar.png")
    sprite(s, "Laptop", (266, 262), "res://art/sprites/laptop_dark.png")
    sprite(s, "Cup", (400, 265), "res://art/sprites/cup.png")
    npc(s, "Adwa", (244, 300), "adwa", ["idle", "sit", "write"], speaker="adwa", start="write", size=(24, 40))
    npc(s, "Roommate", (130, 281), "npc_b", ["idle", "sit", "laugh"], speaker="teman_sekamar", start="sit")
    s.node("Notes", "Node2D", parent="World")
    kuning(s, (40, 298), "tile")
    walls(s)
    finish(s)
    return s


def home():
    s = new_scene("Home", "memory_3", K3_MUSIC, 2, ambience={"birds": ["res://audio/ambience/birds.ogg", -16.0]})
    sky(s, 0, (1.0, 0.94, 0.9))
    outdoor_layers(s, 0.9, near=False)
    world(s)
    sprite(s, "House", (0, 0), "res://art/bg/house_bg.png", centered=False)
    ground(s, -20, 660, colors=[(0.88, 0.72, 0.66), (0.55, 0.44, 0.52), (0.23, 0.21, 0.34)],
           top=(0.22, 0.2, 0.33))
    npc(s, "Ibu", (396, 300), "ibu", ["idle"], speaker="ibu", facing=-1)
    npc(s, "Adik", (408, 300), "adik", ["idle"], speaker="adik", facing=-1, size=(18, 30), visible=False)
    npc(s, "Adwa", (60, 300), "adwa", ["idle", "walk"], speaker="adwa", size=(24, 40), walk_speed=26.0)
    kuning(s, (30, 298))
    walls(s)
    front_grass(s)
    finish(s)
    return s


def packing():
    s = new_scene("Packing", "memory_3", K3_MUSIC, 2, ambience={"birds": ["res://audio/ambience/birds.ogg", -22.0]})
    dorm_room(s, 1, (0.92, 0.88, 0.95))
    s.node("BoxBack", "Sprite2D", parent="World", position=V(320, 285), texture=s.tex("res://art/sprites/box_back.png"))
    s.node("Items", "Node2D", parent="World")
    s.node("BoxFront", "Sprite2D", parent="World", position=V(320, 293), texture=s.tex("res://art/sprites/box_front.png"))
    npc(s, "Adwa", (250, 300), "adwa", ["idle", "down", "sit"], speaker="adwa", size=(24, 40))
    npc(s, "Roommate", (606, 300), "npc_b", ["idle", "walk"], speaker="teman_sekamar", facing=-1)
    kuning(s, (40, 298), "tile")
    walls(s)
    finish(s)
    return s


def gazebo():
    s = new_scene("Gazebo", "memory_3", K3_MUSIC, 2, ambience={"birds": ["res://audio/ambience/birds.ogg", -16.0], "wind": ["synth:wind", -12.0]})
    sky(s, 1, (1.0, 0.97, 0.95))
    outdoor_layers(s, 1.0)
    world(s)
    sprite(s, "GazeboSprite", (230, 188), "res://art/sprites/gazebo.png", centered=False)
    ground(s, -20, 660, surface="grass", colors=[(0.86, 0.82, 0.8), (0.55, 0.52, 0.62), (0.23, 0.21, 0.34)])
    platform(s, "Table", (320, 291), 64, "res://art/sprites/gazebo_table.png", top_off=-9)
    sprite(s, "Laptop", (304, 276), "res://art/sprites/laptop_dark.png")
    sprite(s, "Laptop2", (338, 276), "res://art/sprites/laptop_dark.png", flip_h=True)
    npc(s, "Adwa", (286, 300), "adwa", ["idle", "sit", "laptop", "laugh"], speaker="adwa", start="laptop", size=(24, 40))
    npc(s, "Novalino", (356, 300), "npc_c", ["idle", "sit"], speaker="novalino", start="sit", facing=-1)
    zone(s, "MeetZone", (250, 270), (60, 70))
    hint(s, "MeetHint", (300, 262), 0.7)
    zone(s, "Exit", (626, 270), (30, 80))
    hint(s, "ExitHint", (620, 280), 0.6, delay=4.0)
    s.node("PageSpot", "Node2D", parent="World", position=V(480, 286))
    kuning(s, (60, 298), "grass")
    walls(s)
    front_grass(s)
    finish(s)
    return s


def path_world(s, palette, modulate, bright, leaves=False, fireflies=False):
    """Jalan setapak TB2–TB4 (sama dengan K2), panjang 1400."""
    sky(s, palette, modulate)
    outdoor_layers(s, bright)
    if leaves:
        s.node("Leaves", "Node2D", script=SH + "FallingLeaves.gd", position=V(700, 40), area=V(1500, 10), count=34)
    world(s)
    s.node("Tree", "Sprite2D", parent="World", modulate=C(1.25 * bright, 1.25 * bright, 1.35 * bright),
           position=V(200, 134), texture=s.tex("res://art/sprites/tree_big.png"), centered=False)
    br = s.node("BranchR", "StaticBody2D", parent="World", position=V(280, 236))
    s.node("Shape", "CollisionShape2D", parent=br, shape=s.rect(38, 2), one_way_collision=True)
    bl = s.node("BranchL", "StaticBody2D", parent="World", position=V(240, 214))
    s.node("Shape", "CollisionShape2D", parent=bl, shape=s.rect(36, 2), one_way_collision=True)
    s.node("Ground", "StaticBody2D", parent="World", script=SH + "TerrainPolygon.gd",
           surface=PV2([(-40, 300), (600, 300), (700, 301), (1440, 300)]), bottom=380.0,
           top_color=C(0.2, 0.2, 0.32), bottom_color=C(0.07, 0.08, 0.16),
           path_colors=PCA([(0.9, 0.86, 0.84), (0.6, 0.55, 0.62), (0.23, 0.21, 0.34)]), path_surface="asphalt")
    s.node("LowWall", "StaticBody2D", parent="World", script=SH + "TerrainPolygon.gd",
           surface=PV2([(300, 300), (300, 262), (318, 262), (318, 300)]), bottom=300.0,
           top_color=C(0.3, 0.28, 0.42), bottom_color=C(0.18, 0.17, 0.3), path_colors=PCA([(0.86, 0.84, 0.9), (0.55, 0.52, 0.64)]))
    platform(s, "Bench", (344, 290), 46, "res://art/sprites/bench.png", top_off=-3)
    lamps(s, [460, 860, 1260])
    if fireflies:
        s.node("Fireflies", "Node2D", parent="World", script=SH + "Fireflies.gd", area=R(0, 170, 1400, 120), count=28)
    zone(s, "Exit", (1380, 260), (40, 80))
    hint(s, "ExitHint", (1370, 280), 0.6, delay=6.0)


def empty_path():
    s = new_scene("EmptyPath", "memory_3", K3_MUSIC, 2, room=(0, 0, 1400, 360),
                  ambience={"birds": ["res://audio/ambience/birds.ogg", -26.0], "wind": ["synth:wind", -8.0]})
    path_world(s, 0, (0.95, 0.9, 0.96), 1.05, leaves=True)
    npc(s, "Adwa", (120, 300), "adwa", ["idle", "walk", "down", "turn"], speaker="adwa", size=(24, 40), walk_speed=16.0)
    kuning(s, (70, 298))
    walls(s, -10, 1410)
    front_grass(s)
    finish(s, sapa=True)
    return s


def new_room():
    s = new_scene("NewRoom", "memory_3", K3_MUSIC, 2)
    sky(s, 3, (0.7, 0.68, 0.86))
    s.node("Outside", "Node2D")
    s.node("Tree", "Sprite2D", parent="Outside", modulate=C(1.1, 1.1, 1.2), position=V(360, 110),
           texture=s.tex("res://art/sprites/tree_big.png"), centered=False)
    s.node("Leaves", "Node2D", parent="Outside", script=SH + "FallingLeaves.gd", position=V(424, 186),
           area=V(110, 4), count=9, fall_speed=10.0)
    s.node("Walls", "Sprite2D", texture=s.tex("res://art/bg/new_room_bg.png"), centered=False)
    world(s)
    floor_tile(s)
    platform(s, "Bed", (110, 287), 66, "res://art/sprites/bed.png", top_off=-6)
    platform(s, "Chair", (380, 292), 10, "res://art/sprites/chair.png", top_off=0)
    platform(s, "Desk", (424, 286), 58, "res://art/sprites/desk_mid.png", top_off=-14)
    platform(s, "Sill", (422, 251), 72)
    sprite(s, "DeskLamp", (448, 264), "res://art/sprites/desk_lamp.png", flip_h=True)
    sprite(s, "Notebook", (412, 270), "res://art/sprites/notebook_small.png")
    light(s, "DeskLight", (444, 258), (1, 0.86, 0.6), 0.75, 1.0)
    light(s, "RoomLight", (320, 160), (0.8, 0.82, 1.0), 0.25, 3.0)
    collectible(s, "Flower", (436, 243), "item", "bunga_di_jendela")
    npc(s, "Adwa", (468, 300), "adwa", ["idle", "sit", "write"], speaker="adwa", start="write", facing=-1, size=(24, 40))
    s.node("PageSpot", "Node2D", parent="World", position=V(404, 262))
    kuning(s, (160, 298), "tile")
    walls(s)
    finish(s)
    return s


# ------------------------------------------------------------------ K4

def march():
    s = new_scene("March", "memory_4", K4_MUSIC, 2, room=(0, 0, 1800, 360),
                  ambience={"birds": ["res://audio/ambience/birds.ogg", -18.0], "wind": ["synth:wind", -14.0]})
    sky(s, 1, (1.0, 0.98, 0.96))
    outdoor_layers(s, 1.0)
    world(s)
    s.node("Ground", "StaticBody2D", parent="World", script=SH + "TerrainPolygon.gd",
           surface=PV2([(-40, 300), (1840, 300)]), bottom=380.0, top_color=C(0.2, 0.2, 0.32),
           bottom_color=C(0.07, 0.08, 0.16), path_colors=PCA([(0.9, 0.86, 0.84), (0.6, 0.55, 0.62), (0.23, 0.21, 0.34)]),
           path_surface="asphalt")
    lamps(s, [500, 1000, 1500])
    s.node("Line", "Node2D", parent="World")
    kuning(s, (200, 298))
    walls(s, -10, 1810)
    front_grass(s)
    finish(s)
    return s


def circle():
    s = new_scene("Circle", "memory_4", K4_MUSIC, 2, room=(-160, 0, 960, 360),
                  ambience={"birds": ["res://audio/ambience/birds.ogg", -26.0], "wind": ["synth:wind", -14.0]})
    sky(s, 0, (0.96, 0.92, 0.96))
    outdoor_layers(s, 1.0)
    world(s)
    s.node("Ground", "StaticBody2D", parent="World", script=SH + "TerrainPolygon.gd",
           surface=PV2([(-200, 300), (840, 300)]), bottom=380.0, top_color=C(0.2, 0.2, 0.32),
           bottom_color=C(0.07, 0.08, 0.16), path_colors=PCA([(0.86, 0.8, 0.8), (0.55, 0.5, 0.6), (0.23, 0.21, 0.34)]),
           path_surface="grass")
    # sisi seberang lingkaran (lebih jauh: lebih kecil, lebih gelap)
    s.node("FarSide", "Node2D", parent="World", position=V(0, -20), scale=V(0.82, 0.82), modulate=C(0.8, 0.8, 0.9))
    far = [("g1", 120), ("gh", 175), ("g2", 228), ("g3", 290), ("hasya", 345), ("gh", 400), ("g1", 455), ("g2", 515), ("gh", 570)]
    for i, (k, x) in enumerate(far):
        x2 = x / 0.82
        if k == "hasya":
            npc(s, "Hasya", (x2, 368), "hasya_g", ["idle"], speaker="hasya", facing=-1, size=(24, 40), parent="World/FarSide", aura=True)
        else:
            npc(s, f"F{i}", (x2, 368), k, ["idle"], facing=1 if x < 320 else -1, parent="World/FarSide")
    npc(s, "Leader", (320, 300), "g1", ["idle"], facing=-1)
    near = [("g2", 90, 1), ("gh", 150, 1), ("adwa", 212, 1), ("g3", 430, -1), ("gh", 490, -1), ("g1", 552, -1)]
    for i, (k, x, f) in enumerate(near):
        if k == "adwa":
            npc(s, "Adwa", (x, 300), "adwa_g", ["idle", "down"], speaker="adwa", facing=f, size=(24, 40))
        else:
            npc(s, f"N{i}", (x, 300), k, ["idle"], facing=f)
    kuning(s, (260, 298), "grass")
    walls(s, -170, 810)
    front_grass(s)
    finish(s, sapa=True)
    return s


def interview():
    s = new_scene("Interview", "memory_4", K4_MUSIC, 1,
                  ambience={"room": ["res://audio/ambience/classroom.ogg", -24.0]})
    sky(s, 1, (0.92, 0.9, 0.98))
    s.node("Walls", "Sprite2D", texture=s.tex("res://art/bg/classroom_bg.png"), centered=False)
    world(s)
    floor_tile(s)
    sprite(s, "ChairA", (282, 292), "res://art/sprites/chair.png")
    sprite(s, "ChairB", (360, 292), "res://art/sprites/chair.png", flip_h=True)
    npc(s, "Adwa", (286, 300), "adwa_g", ["idle", "sit", "write"], speaker="adwa", start="sit", size=(24, 40))
    npc(s, "Hasya", (356, 300), "hasya_g", ["idle", "sit"], speaker="hasya", start="sit", facing=-1, size=(24, 40), aura=True)
    for i, (k, x, f) in enumerate([("g1", 70, 1), ("gh", 96, -1), ("g2", 520, 1), ("g3", 548, -1), ("gh", 590, -1)]):
        npc(s, f"P{i}", (x, 300), k, ["idle"], facing=f, modulate=C(0.85, 0.85, 0.95))
    kuning(s, (200, 298), "tile")
    walls(s)
    finish(s)
    return s


def walk_home():
    s = new_scene("WalkHome", "memory_4", K4_MUSIC, 2, room=(0, 0, 1400, 360),
                  ambience={"crickets": ["synth:crickets", -6.0], "wind": ["synth:wind", -16.0]})
    path_world(s, 3, (0.66, 0.66, 0.84), 0.7, fireflies=True)
    npc(s, "Adwa", (120, 300), "adwa_g", ["idle", "walk"], speaker="adwa", size=(24, 40), walk_speed=20.0)
    kuning(s, (70, 298))
    walls(s, -10, 1410)
    front_grass(s)
    finish(s)
    return s


def meeting():
    s = new_scene("Meeting", "memory_4", K4_MUSIC, 2, ambience={"room": ["res://audio/ambience/classroom.ogg", -26.0]})
    sky(s, 3, (0.78, 0.76, 0.9))
    s.node("Walls", "Sprite2D", texture=s.tex("res://art/bg/meeting_bg.png"), centered=False)
    s.node("Fold", "Line2D", points=PV2([(320, 40), (320, 300)]), width=1.0, default_color=C(0.97, 0.93, 0.86, 0.28))
    world(s)
    floor_tile(s)
    platform(s, "DeskL", (160, 291), 58, "res://art/sprites/table_small.png", top_off=-9)
    platform(s, "DeskR", (480, 291), 58, "res://art/sprites/table_small.png", top_off=-9)
    for side, x in (("L", 160), ("R", 480)):
        sprite(s, f"Lamp{side}", (x, 222), "res://art/sprites/hang_lamp.png")
        light(s, f"Light{side}", (x, 248), (1, 0.86, 0.6), 0.0, 1.3)
        zone(s, f"LampZone{side}", (x, 240), (20, 16))
        hint(s, f"Hint{side}", (x, 240), 0.45)
    sprite(s, "NotesL", (150, 280), "res://art/sprites/notebook_small.png")
    sprite(s, "NotesR", (490, 280), "res://art/sprites/notebook_small.png")
    npc(s, "Adwa", (134, 300), "adwa", ["idle", "write", "sit"], speaker="adwa", start="write", size=(24, 40))
    npc(s, "Hasya", (506, 300), "hasya", ["idle", "write"], speaker="hasya", start="write", facing=-1, size=(24, 40),
        aura=True, anim_fps={"idle": 2.0, "write": 4.0})
    npc(s, "MemberL", (200, 300), "npc_c", ["idle", "sit"], start="sit", facing=-1)
    npc(s, "MemberR", (440, 300), "npc_a", ["idle", "sit"], start="sit")
    kuning(s, (300, 298), "tile")
    walls(s)
    finish(s, laptop_hud=True)
    return s


def hall(s, crowd_db):
    sky(s, 1, (0.9, 0.88, 0.98))
    s.node("Walls", "Sprite2D", texture=s.tex("res://art/bg/hall_bg.png"), centered=False)
    world(s)
    floor_tile(s, -20, 980)
    s.node("Stage", "StaticBody2D", parent="World", script=SH + "TerrainPolygon.gd",
           surface=PV2([(588, 300), (588, 282), (620, 282), (620, 262), (980, 262)]), bottom=300.0,
           top_color=C(0.26, 0.24, 0.42), bottom_color=C(0.16, 0.15, 0.3), path_colors=PCA([(0.71, 0.54, 0.49), (0.4, 0.38, 0.56)]))
    light(s, "HallLight", (480, 120), (1, 0.95, 0.86), 0.4, 5.0)


def rehearsal():
    s = new_scene("Rehearsal", "memory_4", K4_MUSIC, 2, room=(0, 0, 960, 360),
                  ambience={"crowd": ["res://audio/ambience/crowd.ogg", -24.0]})
    hall(s, -24.0)
    platform(s, "Banner", (790, 236), 176, "res://art/sprites/banner.png", sprite_off=(0, 13))
    collectible(s, "Ribbon", (868, 228), "item", "pita_kuning")
    platform(s, "Table", (350, 291), 58, "res://art/sprites/table_small.png", top_off=-9)
    sprite(s, "Laptop", (352, 276), "res://art/sprites/laptop_dark.png")
    light(s, "ScreenGlow", (352, 272), (0.75, 0.8, 1.0), 0.0, 0.45)
    zone(s, "ScreenZone", (352, 272), (18, 16))
    hint(s, "ScreenHint", (352, 270), 0.6)
    npc(s, "Adwa", (318, 300), "adwa", ["idle", "write", "phone", "down"], speaker="adwa", size=(24, 40))
    hint(s, "AdwaHint", (318, 280), 0.7, delay=0.5)
    npc(s, "Koorlap", (1010, 300), "npc_a", ["idle", "walk"], speaker="koorlap", facing=-1, walk_speed=40.0)
    npc(s, "Crew1", (120, 300), "npc_b", ["idle", "walk"], walk_speed=30.0)
    npc(s, "Crew2", (520, 300), "npc_c", ["idle", "walk"], facing=-1, walk_speed=26.0)
    npc(s, "Crew3", (760, 262), "npc_a", ["idle", "walk"], walk_speed=22.0)
    kuning(s, (200, 298), "tile")
    walls(s, -10, 970)
    finish(s, laptop_hud=True)
    return s


def laptop():
    s = new_scene("Laptop", "memory_4", K4_MUSIC, 1,
                  ambience={"typing": ["res://audio/ambience/typing.ogg", -14.0]})
    s.node("Bezel", "ColorRect", offset_right=640.0, offset_bottom=360.0, color=C(0.08, 0.09, 0.19))
    s.node("Page", "ColorRect", offset_left=140.0, offset_top=26.0, offset_right=500.0, offset_bottom=318.0,
           color=C(0.95, 0.93, 0.89))
    world(s)
    s.node("Lines", "Node2D", parent="World")
    s.node("Cursor", "ColorRect", parent="World", offset_right=2.0, offset_bottom=7.0, color=C(0.17, 0.15, 0.27))
    fl = s.node("Bottom", "StaticBody2D", parent="World", position=V(320, 318))
    s.node("Shape", "CollisionShape2D", parent=fl, shape=s.rect(400, 4))
    s.node("PageSpot", "Node2D", parent="World", position=V(420, 304))
    kuning(s, (320, 310), "tile")
    walls(s, 130, 510)
    finish(s, laptop_hud=True)
    return s


def event_day():
    s = new_scene("EventDay", "memory_4", K4_MUSIC, 3, room=(0, 0, 960, 360),
                  ambience={"crowd": ["res://audio/ambience/crowd.ogg", -20.0]})
    hall(s, -20.0)
    sprite(s, "Banner", (790, 128), "res://art/sprites/banner.png")
    s.node("Rows", "Node2D", parent="World")
    for i, x in enumerate(range(70, 520, 42)):
        sprite(s, f"C{i}", (x, 292), "res://art/sprites/chair.png", parent="World/Rows")
    seated = [(70, "npc_a"), (112, "npc_c"), (196, "npc_b"), (238, "npc_a"), (322, "npc_c"), (364, "npc_b"), (448, "npc_a")]
    for i, (x, k) in enumerate(seated):
        npc(s, f"S{i}", (x + 2, 300), k, ["idle", "sit"], start="sit", parent="World/Rows", modulate=C(0.85, 0.85, 0.95))
    platform(s, "BagChair", (490, 292), 10)
    sprite(s, "Bag", (494, 283), "res://art/sprites/tote_bag.png")
    collectible(s, "Keychain", (500, 272), "item", "gantungan_kunci_rajut_kuning")
    platform(s, "Table", (690, 291), 58, "res://art/sprites/table_small.png", top_off=-9)
    sprite(s, "Laptop", (560, 276), "res://art/sprites/laptop_closed.png", visible=False)
    light(s, "ScreenGlow", (692, 272), (0.75, 0.8, 1.0), 0.0, 0.5)
    npc(s, "Adwa", (660, 300), "adwa", ["idle", "phone", "walk"], speaker="adwa", start="phone", facing=-1, size=(24, 40))
    npc(s, "Friend", (-30, 300), "npc_b", ["idle", "walk"], speaker="teman", walk_speed=34.0)
    zone(s, "Exit", (24, 260), (30, 80))
    hint(s, "ExitHint", (30, 280), 0.6, delay=4.0)
    kuning(s, (692, 270), "tile")
    walls(s, -10, 970)
    finish(s, laptop_hud=True)
    return s


def main():
    print("Scene K3 …")
    for fn in (calendar, home, packing, gazebo, empty_path, new_room):
        sc = fn()
        sc.save(f"scenes/memory_3/{sc.root}.tscn", ROOT)
    print("Scene K4 …")
    for fn in (march, circle, interview, walk_home, meeting, rehearsal, laptop, event_day):
        sc = fn()
        sc.save(f"scenes/memory_4/{sc.root}.tscn", ROOT)


if __name__ == "__main__":
    main()
