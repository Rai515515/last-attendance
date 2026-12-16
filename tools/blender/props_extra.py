#!/usr/bin/env python3
"""Production props for the LAST-ATTENDANCE expansion (Blender 5.2, headless).

    blender -b --factory-startup -P tools/blender/props_extra.py

Everything is authored original work (CC0) using the project's existing CC0 photo textures.
Outputs:
  assets/models/<id>.glb                 runtime
  assets/source/blender/props/<id>.blend editable source

Convention: metres, Z up in Blender, -Y facing, origin at the floor-contact centre unless noted.
After export, Godot sees Y up and +Z facing.
"""
import math
import os

import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TEX = os.path.join(ROOT, "assets", "textures")
OUT = os.path.join(ROOT, "assets", "models")
SRC = os.path.join(ROOT, "assets", "source", "blender", "props")
os.makedirs(OUT, exist_ok=True)
os.makedirs(SRC, exist_ok=True)


# ------------------------------------------------------------------ helpers

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def image_mat(name, tex, tint=(1, 1, 1, 1), rough=0.7, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = tint
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if tex:
        p = os.path.join(TEX, tex)
        if os.path.exists(p):
            node = nt.nodes.new("ShaderNodeTexImage")
            node.image = bpy.data.images.load(p, check_existing=True)
            node.location = (-320, 200)
            nt.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])
    return m


def flat_mat(name, color, rough=0.7, metal=0.0, emit=None, emit_str=0.0, alpha=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = color
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit is not None:
        b.inputs["Emission Color"].default_value = emit
        if "Emission Strength" in b.inputs:
            b.inputs["Emission Strength"].default_value = emit_str
    if alpha > 0.0:
        b.inputs["Alpha"].default_value = alpha
        m.blend_method = "BLEND"
    return m


def box(name, size, loc, mat, bevel=0.006, rot=(0, 0, 0), smooth=False):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(mat)
    if bevel > 0:
        md = o.modifiers.new("bev", "BEVEL")
        md.width = bevel
        md.segments = 2
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=md.name)
    for p in o.data.polygons:
        p.use_smooth = smooth
    return o


def cyl(name, radius, depth, loc, mat, rot=(0, 0, 0), verts=12, smooth=True):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth,
                                        location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(mat)
    for p in o.data.polygons:
        p.use_smooth = smooth
    return o


def sphere(name, radius, loc, mat, scale=(1, 1, 1), segs=12, rings=8):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=radius, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(mat)
    bpy.ops.object.shade_smooth()
    return o


def join(name):
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not objs:
        return None
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = name
    return obj


def tri_count():
    n = 0
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            o.data.calc_loop_triangles()
            n += len(o.data.loop_triangles)
    return n


def export(name, save_blend=True):
    join(name)
    if save_blend:
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC, name + ".blend"))
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True,
                              export_yup=True, export_image_format="JPEG")
    print(f"PROP {name}: {tri_count()} tris, {os.path.getsize(path) // 1024} KB")


# ------------------------------------------------------------------ assets

def door_leaf(green=False):
    reset()
    wood = flat_mat("door_paint", (0.30, 0.36, 0.27, 1) if green else (0.34, 0.22, 0.13, 1), rough=0.62)
    if not green:
        wood = image_mat("door_wood", "wood_dark.jpg", (0.9, 0.8, 0.7, 1), rough=0.55)
    steel = image_mat("door_steel", "steel.jpg", (0.7, 0.72, 0.75, 1), rough=0.35, metal=0.5)
    w, h, t = 1.08, 2.36, 0.055
    # stiles / rails
    box("stile_l", (0.10, t, h), (-w / 2 + 0.05, 0, h / 2), wood, 0.004)
    box("stile_r", (0.10, t, h), (w / 2 - 0.05, 0, h / 2), wood, 0.004)
    box("rail_top", (w - 0.18, t, 0.11), (0, 0, h - 0.07), wood, 0.004)
    box("rail_bot", (w - 0.18, t, 0.24), (0, 0, 0.14), wood, 0.004)
    box("rail_mid", (w - 0.18, t, 0.10), (0, 0, h * 0.52), wood, 0.004)
    # two inset panels each face (raised moulding)
    for face in (-1, 1):
        for i, (z0, z1) in enumerate(((0.30, h * 0.49), (h * 0.58, h - 0.14))):
            zc = (z0 + z1) / 2
            zh = z1 - z0
            box(f"panel_{i}_{face}", (w - 0.26, 0.012, zh - 0.05), (0, face * (t / 2 + 0.006), zc),
                wood, 0.006)
            for dz in (-1, 1):
                box(f"mould_{i}_{face}_{dz}", (w - 0.22, 0.014, 0.028),
                    (0, face * (t / 2 + 0.012), zc + dz * (zh / 2 - 0.02)), wood, 0.003)
    # kick plate + lever handles + hinges
    box("kick", (w - 0.2, 0.012, 0.16), (0, -t / 2 - 0.007, 0.16), steel, 0.003)
    for face in (-1, 1):
        cyl("rose", 0.028, 0.02, (w / 2 - 0.13, face * (t / 2 + 0.01), 1.02), steel,
            rot=(math.radians(90), 0, 0), verts=12)
        box("lever", (0.11, 0.022, 0.022), (w / 2 - 0.19, face * (t / 2 + 0.028), 1.02), steel, 0.004)
    for z in (0.30, 1.18, 2.06):
        box("hinge", (0.02, 0.035, 0.11), (-w / 2 - 0.005, 0, z), steel, 0.002)
    export("door_leaf_green" if green else "door_leaf")


def reception_desk():
    reset()
    wood = image_mat("desk_wood", "wood_dark.jpg", (0.75, 0.62, 0.5, 1), rough=0.45)
    top = flat_mat("desk_top", (0.10, 0.10, 0.11, 1), rough=0.28)
    steel = image_mat("desk_steel", "steel.jpg", (0.65, 0.68, 0.7, 1), rough=0.4, metal=0.4)
    paper = flat_mat("desk_paper", (0.86, 0.84, 0.76, 1), rough=0.9)
    dark = flat_mat("desk_dark", (0.05, 0.05, 0.055, 1), rough=0.5)
    screen = flat_mat("desk_screen", (0.02, 0.05, 0.07, 1), rough=0.15,
                      emit=(0.15, 0.35, 0.5, 1), emit_str=1.5)
    # main counter 2.8 x 0.9, 1.06 high, side return 1.4
    box("front", (2.8, 0.10, 0.92), (0, -0.4, 0.46), wood, 0.008)
    box("side_l", (0.10, 0.9, 0.92), (-1.35, 0, 0.46), wood, 0.008)
    box("side_r", (0.10, 0.9, 0.92), (1.35, 0, 0.46), wood, 0.008)
    box("worktop", (2.9, 1.0, 0.06), (0, 0, 1.03), top, 0.01)
    box("kick", (2.7, 0.06, 0.14), (0, -0.38, 0.07), dark, 0.004)
    # drawer fronts + handles
    for i in range(3):
        x = -0.9 + i * 0.9
        box(f"drawer_{i}", (0.78, 0.02, 0.24), (x, -0.46, 0.72), wood, 0.005)
        box(f"pull_{i}", (0.25, 0.03, 0.025), (x, -0.48, 0.72), steel, 0.003)
    # raised pigeonhole / hutch at the back
    box("hutch", (1.5, 0.26, 0.62), (0.55, 0.28, 1.38), wood, 0.006)
    for i in range(5):
        x = 0.55 - 0.6 + i * 0.3
        box(f"cell_{i}", (0.26, 0.02, 0.48), (x, 0.16, 1.38), dark, 0.002)
        box(f"shelf_{i}", (0.26, 0.2, 0.018), (x, 0.2, 1.2), wood, 0.002)
    # monitor + keyboard + ledger + pen cup
    box("monitor_base", (0.24, 0.16, 0.02), (-0.55, 0.1, 1.08), dark, 0.003)
    box("monitor_stem", (0.04, 0.04, 0.16), (-0.55, 0.1, 1.16), dark, 0.002)
    box("monitor", (0.56, 0.04, 0.34), (-0.55, 0.08, 1.36), dark, 0.006)
    box("screen", (0.50, 0.01, 0.28), (-0.55, 0.055, 1.36), screen, 0.002)
    box("keyboard", (0.42, 0.16, 0.025), (-0.55, -0.05, 1.075), dark, 0.003)
    box("ledger", (0.32, 0.24, 0.02), (0.55, -0.08, 1.07), paper, 0.002)
    box("pen_cup", (0.07, 0.07, 0.10), (-1.05, -0.05, 1.11), steel, 0.003)
    export("reception_desk")


def canteen_counter():
    reset()
    steel = image_mat("cant_steel", "steel.jpg", (0.72, 0.75, 0.78, 1), rough=0.32, metal=0.55)
    tiles = image_mat("cant_tiles", "tiles_white.jpg", (0.8, 0.82, 0.8, 1), rough=0.35)
    dark = flat_mat("cant_dark", (0.08, 0.09, 0.09, 1), rough=0.5)
    glass = flat_mat("cant_glass", (0.55, 0.65, 0.7, 0.18), rough=0.05, alpha=0.18)
    board = flat_mat("cant_board", (0.05, 0.10, 0.07, 1), rough=0.75)
    tray = flat_mat("cant_tray", (0.28, 0.12, 0.12, 1), rough=0.45)
    # counter 3.6 x 0.8 x 1.0, tiled front, steel top, recessed base
    box("base", (3.6, 0.72, 0.14), (0, 0, 0.07), dark, 0.004)
    box("front", (3.6, 0.10, 0.86), (0, -0.36, 0.5), tiles, 0.005)
    box("back", (3.6, 0.06, 0.86), (0, 0.36, 0.5), dark, 0.003)
    box("top", (3.7, 0.9, 0.06), (0, 0, 0.96), steel, 0.008)
    # sneeze guard: 3 glass panels on steel posts
    for x in (-1.55, -0.5, 0.55, 1.6):
        cyl("post", 0.018, 0.62, (x, -0.12, 1.30), steel, verts=8)
    box("guard", (3.25, 0.02, 0.42), (0, -0.12, 1.46), glass, 0.0)
    # menu board on the back wall
    box("menu", (2.8, 0.06, 1.0), (0, 0.60, 1.85), board, 0.006)
    box("menu_frame", (2.9, 0.04, 1.1), (0, 0.64, 1.85), steel, 0.006)
    # stacked trays + serving spoon pot
    for i in range(4):
        box(f"tray_{i}", (0.48, 0.34, 0.035), (1.25, 0.02, 1.0 + i * 0.04), tray, 0.004)
    cyl("pot", 0.09, 0.18, (-1.2, 0.05, 1.08), steel, verts=10)
    export("canteen_counter")


def cctv_console():
    reset()
    desk = image_mat("cctv_desk", "wood_dark.jpg", (0.55, 0.5, 0.45, 1), rough=0.55)
    dark = flat_mat("cctv_dark", (0.055, 0.06, 0.065, 1), rough=0.5)
    steel = image_mat("cctv_steel", "steel.jpg", (0.6, 0.62, 0.65, 1), rough=0.4, metal=0.4)
    scr = flat_mat("cctv_screen", (0.03, 0.06, 0.08, 1), rough=0.18,
                   emit=(0.16, 0.32, 0.42, 1), emit_str=1.2)
    led = flat_mat("cctv_led", (0.1, 0.8, 0.4, 1), rough=0.2, emit=(0.1, 0.9, 0.4, 1), emit_str=2.5)
    # desk 2.6 x 0.8 x 0.76 with a cable tray
    box("top", (2.6, 0.8, 0.05), (0, 0, 0.76), desk, 0.006)
    for x in (-1.22, 1.22):
        box("leg", (0.06, 0.72, 0.74), (x, 0, 0.37), steel, 0.004)
    box("modesty", (2.4, 0.04, 0.62), (0, 0.38, 0.45), desk, 0.004)
    box("cable", (2.3, 0.12, 0.10), (0, 0.18, 0.52), dark, 0.004)
    # four CRT monitors in a bank
    for i, x in enumerate((-0.9, -0.3, 0.3, 0.9)):
        box(f"crt_{i}", (0.54, 0.42, 0.44), (x, -0.08, 1.02), dark, 0.012)
        box(f"crt_screen_{i}", (0.44, 0.015, 0.32), (x, -0.30, 1.05), scr, 0.002)
        box(f"crt_knob_{i}", (0.02, 0.01, 0.02), (x + 0.20, -0.30, 0.86), led, 0.001)
    # keyboard + mouse + radio
    box("keyboard", (0.44, 0.16, 0.02), (0, 0.12, 0.80), dark, 0.003)
    box("radio", (0.28, 0.18, 0.10), (1.0, 0.15, 0.85), dark, 0.006)
    cyl("knob", 0.025, 0.02, (1.0, 0.05, 0.90), led, rot=(math.radians(90), 0, 0), verts=10)
    export("cctv_console")


def locker_bank():
    reset()
    paint = image_mat("lock_paint", "steel.jpg", (0.28, 0.40, 0.33, 1), rough=0.45, metal=0.25)
    dark = flat_mat("lock_dark", (0.04, 0.045, 0.05, 1), rough=0.5)
    steel = flat_mat("lock_steel", (0.62, 0.64, 0.66, 1), rough=0.3, metal=0.6)
    # 2 columns x 3 rows; 0.9 wide, 0.45 deep, 1.9 high
    box("body", (0.9, 0.42, 1.86), (0, 0, 0.95), paint, 0.006)
    for c in (-1, 1):
        for r in range(3):
            x = c * 0.225
            z = 0.35 + r * 0.58
            box(f"door_{c}_{r}", (0.40, 0.02, 0.54), (x, -0.22, z), paint, 0.004)
            for v in range(3):
                box(f"vent_{c}_{r}_{v}", (0.24, 0.01, 0.012), (x, -0.232, z + 0.14 - v * 0.035), dark, 0.001)
            box(f"handle_{c}_{r}", (0.02, 0.03, 0.12), (x + c * 0.14, -0.235, z - 0.13), steel, 0.002)
            box(f"label_{c}_{r}", (0.10, 0.008, 0.04), (x, -0.232, z + 0.20), dark, 0.001)
    for x in (-0.42, 0.42):
        box("foot", (0.06, 0.06, 0.12), (x, 0.0, 0.06), dark, 0.002)
    export("locker_bank")


def vent_grille():
    reset()
    paint = flat_mat("vent_paint", (0.42, 0.45, 0.45, 1), rough=0.5, metal=0.2)
    dark = flat_mat("vent_dark", (0.02, 0.02, 0.022, 1), rough=0.8)
    box("frame", (0.62, 0.03, 0.36), (0, 0, 0), paint, 0.006)
    box("hole", (0.54, 0.01, 0.28), (0, -0.016, 0), dark, 0.0)
    for i in range(7):
        box(f"slat_{i}", (0.54, 0.012, 0.022), (0, -0.024, -0.13 + i * 0.043), paint, 0.002,
            rot=(math.radians(30), 0, 0))
    export("vent_grille")


def sign_plate():
    reset()
    steel = flat_mat("sign_steel", (0.55, 0.57, 0.58, 1), rough=0.32, metal=0.55)
    face = flat_mat("sign_face", (0.06, 0.07, 0.08, 1), rough=0.55)
    box("back", (0.62, 0.025, 0.30), (0, 0, 0), steel, 0.006)
    box("face", (0.54, 0.006, 0.22), (0, -0.014, 0), face, 0.002)
    export("sign_plate")


def exit_sign():
    reset()
    shell = flat_mat("exit_shell", (0.10, 0.11, 0.11, 1), rough=0.4, metal=0.2)
    glow = flat_mat("exit_glow", (0.05, 0.22, 0.10, 1), rough=0.25,
                    emit=(0.12, 0.95, 0.35, 1), emit_str=3.0)
    box("body", (0.40, 0.09, 0.20), (0, 0, 0), shell, 0.008)
    box("face", (0.34, 0.006, 0.14), (0, -0.046, 0), glow, 0.002)
    box("mount", (0.06, 0.10, 0.05), (0, 0.07, 0.10), shell, 0.002)
    export("exit_sign")


def street_lamp():
    reset()
    metal = flat_mat("lamp_metal", (0.16, 0.17, 0.18, 1), rough=0.45, metal=0.4)
    concrete = image_mat("lamp_concrete", "concrete.jpg", (0.6, 0.6, 0.58, 1), rough=0.8)
    glow = flat_mat("lamp_glow", (0.95, 0.85, 0.65, 1), rough=0.2,
                    emit=(1.0, 0.82, 0.5, 1), emit_str=4.0)
    box("base", (0.5, 0.5, 0.18), (0, 0, 0.09), concrete, 0.02)
    cyl("pole", 0.075, 4.2, (0, 0, 2.19), metal, verts=10)
    cyl("arm", 0.045, 1.15, (0.52, 0, 4.18), metal, rot=(0, math.radians(90), 0), verts=8)
    box("head", (0.62, 0.28, 0.14), (1.03, 0, 4.13), metal, 0.02)
    box("diffuser", (0.52, 0.22, 0.02), (1.03, 0, 4.05), glow, 0.004)
    export("street_lamp")


def compound_gate():
    reset()
    steel = flat_mat("gate_steel", (0.12, 0.13, 0.14, 1), rough=0.42, metal=0.55)
    rust = flat_mat("gate_rust", (0.24, 0.12, 0.07, 1), rough=0.8, metal=0.1)
    # two leaves, each 2.1 wide, 1.8 high, meeting in the middle
    for side in (-1, 1):
        x0 = side * 0.04
        box(f"frame_{side}", (0.08, 0.08, 1.8), (x0, 0, 0.9), steel, 0.004)
        box(f"frame_out_{side}", (0.08, 0.08, 1.8), (x0 + side * 2.0, 0, 0.9), steel, 0.004)
        for z in (0.15, 1.75):
            box(f"rail_{side}_{z}", (2.0, 0.07, 0.08), (x0 + side * 1.0, 0, z), steel, 0.004)
        for i in range(9):
            bx = x0 + side * (0.20 + i * 0.21)
            cyl(f"bar_{side}_{i}", 0.016, 1.62, (bx, 0, 0.94), steel, verts=6)
        # spear tips
        for i in range(9):
            bx = x0 + side * (0.20 + i * 0.21)
            bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=0.03, radius2=0.0, depth=0.14,
                                            location=(bx, 0, 1.83))
            tip = bpy.context.active_object
            tip.name = f"tip_{side}_{i}"
            tip.data.materials.append(steel)
    # chain + padlock at the meeting point
    for i in range(5):
        cyl(f"chain_{i}", 0.015, 0.05, (0.0, 0.0, 1.0 + i * 0.07), rust, verts=6)
    box("lock", (0.10, 0.06, 0.12), (0, 0.0, 1.28), rust, 0.006)
    export("compound_gate")


def bike_rack():
    reset()
    steel = flat_mat("rack_steel", (0.35, 0.37, 0.38, 1), rough=0.35, metal=0.6)
    box("rail", (1.8, 0.06, 0.06), (0, 0, 0.05), steel, 0.006)
    for i in range(4):
        x = -0.65 + i * 0.43
        cyl("post_l", 0.022, 0.75, (x - 0.12, 0, 0.40), steel, verts=8)
        cyl("post_r", 0.022, 0.75, (x + 0.12, 0, 0.40), steel, verts=8)
        cyl("top", 0.022, 0.30, (x, 0, 0.77), steel, rot=(0, math.radians(90), 0), verts=8)
    export("bike_rack")


def dumpster():
    reset()
    body = flat_mat("bin_body", (0.10, 0.22, 0.13, 1), rough=0.55, metal=0.15)
    dark = flat_mat("bin_dark", (0.03, 0.035, 0.03, 1), rough=0.7)
    steel = flat_mat("bin_steel", (0.4, 0.42, 0.42, 1), rough=0.4, metal=0.4)
    box("body", (1.5, 0.9, 1.0), (0, 0, 0.62), body, 0.02)
    box("lid", (1.52, 0.92, 0.10), (0, 0, 1.16), dark, 0.02)
    box("lip", (1.52, 0.06, 0.10), (0, -0.46, 1.10), steel, 0.005)
    for x in (-0.55, 0.55):
        cyl("wheel", 0.10, 0.08, (x, 0.38, 0.10), dark, rot=(0, math.radians(90), 0), verts=10)
        box("handle", (0.06, 0.18, 0.06), (x, -0.48, 1.08), steel, 0.004)
    export("dumpster")


def night_tree():
    reset()
    bark = flat_mat("tree_bark", (0.07, 0.06, 0.05, 1), rough=0.9)
    leaf = flat_mat("tree_leaf", (0.025, 0.045, 0.03, 1), rough=0.95)
    cyl("trunk", 0.14, 3.2, (0, 0, 1.6), bark, verts=8)
    for i, (x, y, z, ang) in enumerate(((0.5, 0, 2.7, 35), (-0.45, 0.1, 2.9, -38),
                                        (0.1, 0.4, 3.0, 20), (-0.15, -0.4, 2.6, -20))):
        cyl(f"branch_{i}", 0.055, 1.5, (x / 2, y / 2, z), bark,
            rot=(0, math.radians(ang), math.radians(y * 40)), verts=6)
    for i, (x, y, z, s) in enumerate(((0.2, 0.0, 3.9, 1.0), (-0.8, 0.1, 3.6, 0.8),
                                      (1.0, -0.1, 3.5, 0.85), (0.2, 0.6, 3.4, 0.7))):
        sphere(f"canopy_{i}", 0.9 * s, (x, y, z), leaf, scale=(1.3, 1.1, 0.85), segs=8, rings=6)
    export("night_tree")


def fluorescent_batten():
    reset()
    shell = flat_mat("batt_shell", (0.55, 0.57, 0.58, 1), rough=0.4, metal=0.3)
    glow = flat_mat("tube_glow", (1.0, 0.98, 0.92, 1), rough=0.2,
                    emit=(1.0, 0.98, 0.9, 1), emit_str=3.0)
    # 1.25 m long, 0.16 wide, 0.10 deep; length along X (Godot X), diffuser faces down
    box("housing", (1.25, 0.16, 0.07), (0, 0, 0.05), shell, 0.008)
    box("diffuser", (1.16, 0.13, 0.02), (0, 0, 0.005), glow, 0.003)
    for x in (-0.60, 0.60):
        box("endcap", (0.05, 0.17, 0.10), (x, 0, 0.05), shell, 0.006)
        cyl("rod", 0.008, 0.22, (x, 0, 0.19), shell, verts=6)
    export("fluorescent_batten")


def fire_hose():
    reset()
    red = flat_mat("hose_red", (0.42, 0.05, 0.04, 1), rough=0.45)
    glass = flat_mat("hose_glass", (0.5, 0.55, 0.55, 0.2), rough=0.1, alpha=0.2)
    steel = flat_mat("hose_steel", (0.55, 0.57, 0.58, 1), rough=0.35, metal=0.5)
    box("box", (0.62, 0.20, 0.78), (0, 0, 0), red, 0.01)
    box("glass", (0.52, 0.01, 0.62), (0, -0.106, 0), glass, 0.0)
    box("handle", (0.04, 0.03, 0.14), (0.24, -0.112, 0), steel, 0.002)
    box("label", (0.30, 0.006, 0.10), (0, -0.108, 0.25), steel, 0.002)
    export("fire_hose")


def main():
    door_leaf(False)
    door_leaf(True)
    reception_desk()
    canteen_counter()
    cctv_console()
    locker_bank()
    vent_grille()
    sign_plate()
    exit_sign()
    street_lamp()
    compound_gate()
    bike_rack()
    dumpster()
    night_tree()
    fluorescent_batten()
    fire_hose()


if __name__ == "__main__":
    main()
