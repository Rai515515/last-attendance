#!/usr/bin/env python3
"""Production character generator for LAST-ATTENDANCE (Blender 5.2, headless).

    blender -b --factory-startup -P tools/blender/characters.py

Each character is a single skinned mesh on a 17-bone humanoid armature, with deterministic
distance-based vertex weights (2-bone blend at joints) and exported actions. No root motion:
the gameplay host keeps full control of position/facing.

Outputs:
    assets/models/char_<id>.glb
    assets/source/blender/characters/char_<id>.blend

Original work, CC0. Uses only flat PBR materials (no external textures), so the GLBs stay small.
"""
import math
import os

import bpy
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "models")
SRC = os.path.join(ROOT, "assets", "source", "blender", "characters")
os.makedirs(OUT, exist_ok=True)
os.makedirs(SRC, exist_ok=True)

# ----------------------------------------------------------------------------- skeleton
# All bones are defined in metres, feet at Z=0, character faces -Y in Blender (+Z in Godot).
BONES = [
    # name, parent, head, tail
    ("root", None, (0, 0, 0.0), (0, 0, 0.10)),
    ("pelvis", "root", (0, 0, 0.98), (0, 0, 1.10)),
    ("spine", "pelvis", (0, 0, 1.10), (0, 0, 1.32)),
    ("chest", "spine", (0, 0, 1.32), (0, 0, 1.50)),
    ("neck", "chest", (0, 0, 1.50), (0, 0, 1.60)),
    ("head", "neck", (0, 0, 1.60), (0, 0, 1.84)),
    ("shoulder.L", "chest", (0.06, 0, 1.47), (0.21, 0, 1.47)),
    ("upperarm.L", "shoulder.L", (0.23, 0, 1.45), (0.25, 0, 1.18)),
    ("forearm.L", "upperarm.L", (0.25, 0, 1.18), (0.26, 0, 0.94)),
    ("hand.L", "forearm.L", (0.26, 0, 0.94), (0.26, 0, 0.82)),
    ("shoulder.R", "chest", (-0.06, 0, 1.47), (-0.21, 0, 1.47)),
    ("upperarm.R", "shoulder.R", (-0.23, 0, 1.45), (-0.25, 0, 1.18)),
    ("forearm.R", "upperarm.R", (-0.25, 0, 1.18), (-0.26, 0, 0.94)),
    ("hand.R", "forearm.R", (-0.26, 0, 0.94), (-0.26, 0, 0.82)),
    ("thigh.L", "pelvis", (0.10, 0, 0.97), (0.10, 0, 0.53)),
    ("shin.L", "thigh.L", (0.10, 0, 0.53), (0.10, 0, 0.11)),
    ("foot.L", "shin.L", (0.10, 0, 0.11), (0.10, -0.20, 0.05)),
    ("thigh.R", "pelvis", (-0.10, 0, 0.97), (-0.10, 0, 0.53)),
    ("shin.R", "thigh.R", (-0.10, 0, 0.53), (-0.10, 0, 0.11)),
    ("foot.R", "shin.R", (-0.10, 0, 0.11), (-0.10, -0.20, 0.05)),
]
BSEG = {b[0]: (Vector(b[2]), Vector(b[3])) for b in BONES}


# ----------------------------------------------------------------------------- materials
def mat(name, color, rough=0.75, metal=0.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m


# ----------------------------------------------------------------------------- primitives
def _finish(o, m, smooth):
    o.data.materials.append(m)
    for p in o.data.polygons:
        p.use_smooth = smooth
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def box(name, size, loc, m, bevel=0.006, rot=(0, 0, 0), smooth=False):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    _finish(o, m, smooth)
    if bevel > 0:
        md = o.modifiers.new("bev", "BEVEL")
        md.width = bevel
        md.segments = 2
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=md.name)
    return o


def sphere(name, radius, loc, m, scale=(1, 1, 1), segs=14, rings=10):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=radius, location=loc)
    o = bpy.context.active_object
    o.name = name
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    _finish(o, m, True)
    return o


def limb(name, top, bottom, r_top, r_bottom, m, verts=12):
    """Tapered cylinder from `top` (radius r_top) to `bottom` (radius r_bottom)."""
    a, b = Vector(top), Vector(bottom)
    d = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r_bottom, radius2=r_top,
                                    depth=d.length, location=(a + b) / 2.0)
    o = bpy.context.active_object
    o.name = name
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    _finish(o, m, True)
    return o


def dist_seg(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(1e-6, ab.dot(ab))))
    return (p - (a + ab * t)).length


def weight(obj, bones):
    """Deterministic skinning: inverse-distance^4 to the nearest two candidate bone segments."""
    groups = {}
    for b in bones:
        groups[b] = obj.vertex_groups.new(name=b)
    for v in obj.data.vertices:
        ds = sorted((dist_seg(v.co, *BSEG[b]), b) for b in bones)
        take = ds[:2] if len(ds) > 1 else ds[:1]
        ws = [1.0 / (d + 0.015) ** 4 for d, _ in take]
        total = sum(ws)
        for (d, b), w in zip(take, ws):
            groups[b].add([v.index], w / total, "REPLACE")


# ----------------------------------------------------------------------------- character
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_rig():
    arm = bpy.data.armatures.new("Rig")
    obj = bpy.data.objects.new("Rig", arm)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    made = {}
    for name, parent, head, tail in BONES:
        eb = arm.edit_bones.new(name)
        eb.head = head
        eb.tail = tail
        eb.use_deform = name != "root"
        made[name] = eb
    for name, parent, head, tail in BONES:
        if parent:
            made[name].parent = made[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def build_body(cfg):
    """Build one character mesh from primitives, weighted to the armature bones."""
    skin = mat("skin_" + cfg["id"], cfg.get("skin", (0.44, 0.32, 0.25)), 0.62)
    shirt = mat("shirt_" + cfg["id"], cfg["shirt"], 0.86)
    trous = mat("trousers_" + cfg["id"], cfg["trousers"], 0.9)
    shoe = mat("shoe_" + cfg["id"], (0.035, 0.033, 0.03), 0.55)
    dark = mat("dark_" + cfg["id"], (0.020, 0.020, 0.022), 0.6)
    metal = mat("metal_" + cfg["id"], (0.52, 0.48, 0.38), 0.35, 0.65)
    coat = mat("coat_" + cfg["id"], cfg.get("coat", (0.13, 0.14, 0.15)), 0.82)
    hair = mat("hair_" + cfg["id"], cfg.get("hair", (0.035, 0.03, 0.025)), 0.7)
    parts = []

    w = cfg.get("build", 1.0)
    # torso (lofted cone), chest and hips share one continuous surface
    t = limb("torso", (0, 0, 1.47), (0, 0, 0.96), 0.245 * w, 0.185 * w, shirt, verts=14)
    t.scale = (1.0, 0.64, 1.0)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    weight(t, ["pelvis", "spine", "chest"])
    parts.append(t)
    # pelvis shape
    p = sphere("pelvis", 0.17 * w, (0, 0, 1.0), trous, scale=(1.0, 0.78, 0.62))
    weight(p, ["pelvis"])
    parts.append(p)
    # belt
    belt = box("belt", (0.39 * w, 0.25 * w, 0.055), (0, 0, 1.045), dark, 0.008, smooth=True)
    weight(belt, ["pelvis"])
    parts.append(belt)
    buckle = box("buckle", (0.055, 0.02, 0.045), (0, -0.128 * w, 1.045), metal, 0.004)
    weight(buckle, ["pelvis"])
    parts.append(buckle)

    # neck
    nk = limb("neck", (0, 0, 1.62), (0, 0, 1.50), 0.055, 0.062, skin, verts=10)
    weight(nk, ["neck", "chest"])
    parts.append(nk)

    # head + face
    hd = sphere("head", 0.115, (0, 0, 1.71), skin, scale=(0.90, 0.94, 1.10))
    weight(hd, ["head"])
    parts.append(hd)
    jaw = box("jaw", (0.145, 0.115, 0.075), (0, -0.022, 1.655), skin, 0.012, smooth=True)
    weight(jaw, ["head"])
    parts.append(jaw)
    nose = box("nose", (0.032, 0.042, 0.055), (0, -0.107, 1.715), skin, 0.008, smooth=True)
    weight(nose, ["head"])
    parts.append(nose)
    for s in (-1, 1):
        eye = sphere("eye", 0.017, (s * 0.042, -0.092, 1.748), dark, scale=(1.0, 0.55, 0.8), segs=10, rings=6)
        weight(eye, ["head"])
        parts.append(eye)
        ear = sphere("ear", 0.028, (s * 0.102, 0.005, 1.715), skin, scale=(0.55, 0.9, 1.1), segs=8, rings=6)
        weight(ear, ["head"])
        parts.append(ear)
        brow = box("brow", (0.055, 0.018, 0.012), (s * 0.045, -0.098, 1.774), hair, 0.003, smooth=True)
        weight(brow, ["head"])
        parts.append(brow)
    mouth = box("mouth", (0.062, 0.012, 0.010), (0, -0.100, 1.672), dark, 0.003)
    weight(mouth, ["head"])
    parts.append(mouth)
    if not cfg.get("cap") and not cfg.get("bald"):
        cap_hair = sphere("hair", 0.118, (0, 0.012, 1.772), hair, scale=(0.94, 0.98, 0.55), segs=14, rings=8)
        weight(cap_hair, ["head"])
        parts.append(cap_hair)

    if cfg.get("cap"):
        brim = mat("cap_" + cfg["id"], cfg.get("cap_color", (0.055, 0.06, 0.055)), 0.72)
        crown = limb("cap_crown", (0, 0, 1.845), (0, 0, 1.765), 0.105, 0.125, brim, verts=14)
        weight(crown, ["head"])
        parts.append(crown)
        peak = box("cap_peak", (0.21, 0.15, 0.022), (0, -0.11, 1.772), brim, 0.008, smooth=True)
        weight(peak, ["head"])
        parts.append(peak)
        band = box("cap_band", (0.245, 0.245, 0.022), (0, 0, 1.772), dark, 0.004, smooth=True)
        weight(band, ["head"])
        parts.append(band)
    if cfg.get("tie"):
        tie_m = mat("tie_" + cfg["id"], cfg.get("tie_color", (0.10, 0.11, 0.13)), 0.55)
        collar = box("collar", (0.15, 0.10, 0.035), (0, -0.075, 1.505), shirt, 0.01, smooth=True)
        weight(collar, ["chest", "neck"])
        parts.append(collar)
        tie = box("tie", (0.042, 0.018, 0.26), (0, -0.135, 1.34), tie_m, 0.006, smooth=True)
        weight(tie, ["chest", "spine"])
        parts.append(tie)

    # shoulders / arms
    for s, side in ((1, "L"), (-1, "R")):
        sx = s * 0.225
        sh = sphere("shoulder." + side, 0.078 * w, (sx, 0, 1.455), shirt, scale=(1.05, 0.95, 0.9))
        weight(sh, ["shoulder." + side, "chest", "upperarm." + side])
        parts.append(sh)
        up = limb("upperarm." + side, (sx, 0, 1.44), (s * 0.245, 0, 1.19), 0.062 * w, 0.050 * w, shirt)
        weight(up, ["upperarm." + side, "shoulder." + side, "forearm." + side])
        parts.append(up)
        el = sphere("elbow." + side, 0.052, (s * 0.245, 0, 1.19), shirt, scale=(0.95, 1.0, 0.9))
        weight(el, ["upperarm." + side, "forearm." + side])
        parts.append(el)
        lo = limb("forearm." + side, (s * 0.245, 0, 1.19), (s * 0.258, 0, 0.955), 0.049, 0.038, shirt)
        weight(lo, ["forearm." + side, "upperarm." + side, "hand." + side])
        parts.append(lo)
        cuff = box("cuff." + side, (0.085, 0.085, 0.03), (s * 0.258, 0, 0.955), shirt, 0.004, smooth=True)
        weight(cuff, ["forearm." + side, "hand." + side])
        parts.append(cuff)
        hand = box("hand." + side, (0.075, 0.055, 0.12), (s * 0.258, -0.005, 0.885), skin, 0.02, smooth=True)
        weight(hand, ["hand." + side, "forearm." + side])
        parts.append(hand)

    # legs
    for s, side in ((1, "L"), (-1, "R")):
        x = s * 0.10
        hip = sphere("hip." + side, 0.095, (x, 0, 0.97), trous, scale=(1.0, 0.95, 0.9))
        weight(hip, ["thigh." + side, "pelvis"])
        parts.append(hip)
        th = limb("thigh." + side, (x, 0, 0.965), (x, 0, 0.535), 0.093, 0.070, trous)
        weight(th, ["thigh." + side, "shin." + side, "pelvis"])
        parts.append(th)
        kn = sphere("knee." + side, 0.069, (x, 0, 0.535), trous, scale=(0.95, 1.0, 0.92))
        weight(kn, ["thigh." + side, "shin." + side])
        parts.append(kn)
        sh = limb("shin." + side, (x, 0, 0.535), (x, 0, 0.12), 0.066, 0.047, trous)
        weight(sh, ["shin." + side, "thigh." + side, "foot." + side])
        parts.append(sh)
        shoe_l = box("shoe." + side, (0.098, 0.25, 0.075), (x, -0.045, 0.038), shoe, 0.02, smooth=True)
        weight(shoe_l, ["foot." + side, "shin." + side])
        parts.append(shoe_l)
        toe = box("toe." + side, (0.085, 0.07, 0.045), (x, -0.19, 0.032), shoe, 0.015, smooth=True)
        weight(toe, ["foot." + side])
        parts.append(toe)

    # long coat for the invigilator (a single shell, legs hidden under it)
    if cfg.get("coat_body"):
        c = limb("coat", (0, 0, 1.40), (0, 0, 0.58), 0.245, 0.285, coat, verts=16)
        c.scale = (1.0, 0.72, 1.0)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        weight(c, ["pelvis", "spine", "thigh.L", "thigh.R"])
        parts.append(c)
        lap_l = box("lapel.L", (0.075, 0.02, 0.22), (0.075, -0.148, 1.37), shirt, 0.004, smooth=True,
                    rot=(0, -0.12, 0))
        weight(lap_l, ["chest", "spine"])
        parts.append(lap_l)
        lap_r = box("lapel.R", (0.075, 0.02, 0.22), (-0.075, -0.148, 1.37), shirt, 0.004, smooth=True,
                    rot=(0, 0.12, 0))
        weight(lap_r, ["chest", "spine"])
        parts.append(lap_r)

    # police-style details
    if cfg.get("cap") or cfg.get("badge"):
        badge = box("badge", (0.045, 0.008, 0.055), (0.135 * w, -0.155, 1.40), metal, 0.003)
        weight(badge, ["chest"])
        parts.append(badge)
    for i in range(3):
        btn = box("button%d" % i, (0.018, 0.01, 0.018), (0, -0.155 * w, 1.44 - i * 0.13), metal, 0.002)
        weight(btn, ["chest", "spine"])
        parts.append(btn)
    if cfg.get("torch"):
        torch = box("torch", (0.045, 0.045, 0.17), (-0.17 * w, -0.12, 1.03), dark, 0.008, smooth=True)
        weight(torch, ["pelvis"])
        parts.append(torch)
    if cfg.get("clipboard"):
        board = box("clipboard", (0.24, 0.02, 0.32), (0.27, -0.18, 1.0), mat("paper_" + cfg["id"],
                    (0.78, 0.76, 0.68), 0.9), 0.004)
        weight(board, ["hand.L", "forearm.L"])
        parts.append(board)

    # join every part into one mesh (material slots merge, vertex groups merge by name)
    bpy.ops.object.select_all(action="DESELECT")
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    mesh = bpy.context.active_object
    mesh.name = "Body_" + cfg["id"]
    return mesh


# ----------------------------------------------------------------------------- actions
def clear_pose(arm):
    for pb in arm.pose.bones:
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = (0, 0, 0)
        pb.location = (0, 0, 0)


def key(arm, action, frame, pose):
    """pose: {bone: (rx, ry, rz)} in radians (local bone axes)."""
    if arm.animation_data.action is not action:
        arm.animation_data.action = action
    arm.animation_data.action = action
    for b, rot in pose.items():
        pb = arm.pose.bones[b]
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = rot
        pb.keyframe_insert("rotation_euler", frame=frame)


def key_loc(arm, action, frame, loc):
    arm.animation_data.action = action
    for b, l in loc.items():
        pb = arm.pose.bones[b]
        pb.location = l
        pb.keyframe_insert("location", frame=frame)


def make_actions(arm, cfg):
    arm.animation_data_create()
    arm.animation_data.action = None
    acts = {}

    def new(name):
        a = bpy.data.actions.new(name)
        a.use_fake_user = True
        acts[name] = a
        # key every bone at rest on frame 1 so no channel leaks between actions
        clear_pose(arm)
        arm.animation_data.action = a
        for pb in arm.pose.bones:
            pb.rotation_mode = "XYZ"
            pb.rotation_euler = (0, 0, 0)
            pb.keyframe_insert("rotation_euler", frame=1)
        return a

    # idle: breathing + tiny sway, 2 s loop
    a = new("idle")
    clear_pose(arm)
    for f, s in ((1, 0.0), (24, 1.0), (48, 0.0)):
        key(arm, a, f, {
            "spine": (0.012 * s, 0.008 * s, 0.010 * s),
            "chest": (-0.018 * s, 0.0, -0.006 * s),
            "head": (0.006 * s, 0.030 * s, 0.0),
            "upperarm.L": (0.02 * s, 0.0, 0.02 * s),
            "upperarm.R": (0.02 * s, 0.0, -0.02 * s),
        })
    # walk: 1 s loop, contact/pass/contact/pass
    a = new("walk")
    clear_pose(arm)
    frames = ((1, 1), (7, 0), (13, -1), (19, 0), (25, 1))
    for f, s in frames:
        key(arm, a, f, {
            "thigh.L": (0.46 * s, 0, 0),
            "shin.L": (-max(0.0, 0.55 * s) if s > 0 else -0.06, 0, 0),
            "foot.L": (-0.20 * s, 0, 0),
            "thigh.R": (-0.46 * s, 0, 0),
            "shin.R": (-max(0.0, -0.55 * s) if s < 0 else -0.06, 0, 0),
            "foot.R": (0.20 * s, 0, 0),
            "upperarm.L": (-0.34 * s, 0, 0.04),
            "upperarm.R": (0.34 * s, 0, -0.04),
            "forearm.L": (-0.15 - 0.10 * s, 0, 0),
            "forearm.R": (-0.15 + 0.10 * s, 0, 0),
            "spine": (0.02, 0.0, 0.035 * s),
            "pelvis": (0.0, 0.0, -0.025 * s),
            "head": (-0.02, -0.03 * s, 0),
        })
    # scan: slow head turn
    a = new("scan")
    clear_pose(arm)
    for f, y in ((1, 0.0), (22, 0.55), (48, -0.45), (70, 0.0)):
        key(arm, a, f, {"head": (0.02, y, 0.0), "neck": (0, y * 0.35, 0),
                        "chest": (0, y * 0.12, 0)})
    # sit: seated rest pose (guard behind the counter)
    a = new("sit")
    clear_pose(arm)
    key(arm, a, 1, {
        "thigh.L": (-1.42, 0, 0.06), "thigh.R": (-1.42, 0, -0.06),
        "shin.L": (1.34, 0, 0), "shin.R": (1.34, 0, 0),
        "foot.L": (0.10, 0, 0), "foot.R": (0.10, 0, 0),
        "spine": (0.08, 0, 0), "chest": (0.04, 0, 0),
        "upperarm.L": (-0.55, 0, 0.10), "upperarm.R": (-0.55, 0, -0.10),
        "forearm.L": (-0.95, 0, 0), "forearm.R": (-0.95, 0, 0),
    })
    key(arm, a, 24, {
        "thigh.L": (-1.42, 0, 0.06), "thigh.R": (-1.42, 0, -0.06),
        "shin.L": (1.34, 0, 0), "shin.R": (1.34, 0, 0),
        "foot.L": (0.10, 0, 0), "foot.R": (0.10, 0, 0),
        "spine": (0.10, 0, 0), "chest": (0.02, 0, 0),
        "upperarm.L": (-0.58, 0, 0.10), "upperarm.R": (-0.58, 0, -0.10),
        "forearm.L": (-0.90, 0, 0), "forearm.R": (-0.90, 0, 0),
    })
    # drop the pelvis so a seated figure's feet reach the floor (hip 0.97 -> 0.55)
    key_loc(arm, a, 1, {"pelvis": (0, -0.42, 0)})
    key_loc(arm, a, 24, {"pelvis": (0, -0.42, 0)})
    # write: right hand moves on the register (loop)
    a = new("write")
    clear_pose(arm)
    for f, x in ((1, 0.0), (12, 0.22), (24, -0.15), (36, 0.0)):
        key(arm, a, f, {
            "upperarm.R": (-0.70, 0, -0.10),
            "forearm.R": (-1.15 + x, 0, 0),
            "hand.R": (0.10 * x, 0, 0.2 * x),
            "spine": (0.10, 0, 0),
            "head": (0.30, 0, 0),
        })
    # hunched idle for the Mess Count
    a = new("hunch")
    clear_pose(arm)
    for f, s in ((1, 0.0), (20, 1.0), (40, 0.0)):
        key(arm, a, f, {
            "spine": (0.42 + 0.03 * s, 0, 0),
            "chest": (0.18, 0, 0),
            "neck": (-0.30, 0, 0),
            "head": (-0.16, 0.05 * s, 0),
            "upperarm.L": (0.25, 0, 0.10), "upperarm.R": (0.25, 0, -0.10),
            "forearm.L": (-0.45, 0, 0), "forearm.R": (-0.45, 0, 0),
        })
    # glitch/jerk for the Proxy-less entities: a single frozen wrongness (used by Kavin)
    a = new("still")
    clear_pose(arm)
    key(arm, a, 1, {"head": (0.02, 0.0, 0.0)})
    key(arm, a, 60, {"head": (0.02, 0.0, 0.0)})
    return acts


# ----------------------------------------------------------------------------- build/export
def build_char(cfg):
    reset()
    rig = make_rig()
    body = build_body(cfg)
    body.parent = rig
    md = body.modifiers.new("Armature", "ARMATURE")
    md.object = rig
    md.use_vertex_groups = True
    # armature at origin; body mesh at origin
    acts = make_actions(rig, cfg)
    rig.animation_data.action = bpy.data.actions.get(cfg.get("rest_action", "idle"))
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC, "char_" + cfg["id"] + ".blend"))
    static = cfg.get("static_pose", "")
    if static:
        # Bake the pose into the mesh and drop the armature: a background character must not cost
        # a skinned draw per frame on a phone.
        rig.animation_data.action = acts[static]
        bpy.context.scene.frame_set(1)
        bpy.context.view_layer.update()
        bpy.ops.object.select_all(action="DESELECT")
        body.select_set(True)
        bpy.context.view_layer.objects.active = body
        bpy.ops.object.modifier_apply(modifier="Armature")
        body.parent = None
        bpy.data.objects.remove(rig, do_unlink=True)
        bpy.ops.object.select_all(action="DESELECT")
        body.select_set(True)
        bpy.context.view_layer.objects.active = body
        path = os.path.join(OUT, "char_" + cfg["id"] + ".glb")
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True,
                                  export_yup=True, export_animations=False, export_skins=False)
    else:
        bpy.ops.object.select_all(action="DESELECT")
        body.select_set(True)
        rig.select_set(True)
        bpy.context.view_layer.objects.active = rig
        path = os.path.join(OUT, "char_" + cfg["id"] + ".glb")
        bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=False, export_yup=True,
                                  export_animations=True, export_animation_mode="ACTIONS",
                                  export_frame_range=False, export_anim_slide_to_zero=True,
                                  export_optimize_animation_size=True, export_skins=True)
    body.data.calc_loop_triangles()
    print("CHAR %-14s %5d tris  %2d bones  static=%s  %d KB" % (
        cfg["id"], len(body.data.loop_triangles), len(bpy.data.objects), bool(static),
        os.path.getsize(path) // 1024))


def main():
    chars = [
        dict(id="warden", build=1.10, shirt=(0.19, 0.21, 0.155), trousers=(0.10, 0.105, 0.095),
             cap=True, cap_color=(0.075, 0.08, 0.07), badge=True, torch=True,
             rest_action="walk", skin=(0.42, 0.30, 0.23), hair=(0.05, 0.04, 0.03)),
        dict(id="invigilator", build=0.86, shirt=(0.55, 0.55, 0.52), trousers=(0.08, 0.085, 0.09),
             coat=(0.11, 0.12, 0.13), coat_body=True, tie=True, tie_color=(0.06, 0.06, 0.07),
             rest_action="idle", skin=(0.47, 0.38, 0.32), hair=(0.03, 0.03, 0.03)),
        dict(id="guard", build=0.98, shirt=(0.42, 0.40, 0.28), trousers=(0.12, 0.12, 0.11),
             cap=True, cap_color=(0.09, 0.09, 0.08), badge=True, rest_action="sit", static_pose="sit",
             skin=(0.45, 0.33, 0.25), hair=(0.05, 0.04, 0.03)),
        dict(id="rollcaller", build=0.92, shirt=(0.52, 0.52, 0.49), trousers=(0.10, 0.11, 0.12),
             tie=True, tie_color=(0.09, 0.10, 0.12), clipboard=True, rest_action="still",
             static_pose="still", skin=(0.46, 0.35, 0.28), hair=(0.04, 0.04, 0.04)),
        dict(id="mess_count", build=1.02, shirt=(0.16, 0.17, 0.14), trousers=(0.09, 0.09, 0.085),
             rest_action="hunch", static_pose="hunch", skin=(0.40, 0.33, 0.27), bald=True),
        dict(id="kavin", build=0.90, shirt=(0.34, 0.38, 0.43), trousers=(0.13, 0.14, 0.16),
             rest_action="still", skin=(0.45, 0.36, 0.30), hair=(0.04, 0.035, 0.03)),
        dict(id="student_sit", build=0.88, shirt=(0.37, 0.33, 0.27), trousers=(0.12, 0.13, 0.14),
             rest_action="idle", static_pose="sit", skin=(0.46, 0.35, 0.28), hair=(0.05, 0.04, 0.03)),
        dict(id="student_stand", build=0.90, shirt=(0.34, 0.35, 0.33), trousers=(0.12, 0.13, 0.14),
             rest_action="still", static_pose="still", skin=(0.46, 0.35, 0.28), hair=(0.05, 0.04, 0.03)),
    ]
    for c in chars:
        build_char(c)


if __name__ == "__main__":
    main()
