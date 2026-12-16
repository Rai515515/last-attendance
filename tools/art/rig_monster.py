"""Rig + hand-key stepped animations for a cleaned T-pose monster.
blender -b --python tools/art/rig_monster.py -- <name> [skirt]
Reads art_source/cleaned/<name>.glb, writes assets/models/mon_<name>.glb and docs/art/anim/<name>_<clip>.png.
Model faces -Y, arms along X. ponytail: distance-band weights, not bone heat (Meshy meshes are non-manifold)."""
import bpy, math, sys, resource
from mathutils import Vector, Quaternion

name = sys.argv[sys.argv.index("--") + 1]
skirt = "skirt" in sys.argv
story = "story" in sys.argv              # replace a story character: extra clips, assets/models/char_<name>.glb
ROOT = __file__.rsplit("/tools/", 1)[0]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.edit.keyframe_new_interpolation_type = 'CONSTANT'
bpy.ops.import_scene.gltf(filepath=f"{ROOT}/art_source/cleaned/{name}.glb")
sc = bpy.context.scene
mesh = next(o for o in sc.objects if o.type == 'MESH')
bpy.context.view_layer.objects.active = mesh
mesh.select_set(True)
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
co = [v.co.copy() for v in mesh.data.vertices]
H = max(c.z for c in co)
W = max(abs(c.x) for c in co)

def med(vals):
    s = sorted(vals)
    return s[len(s) // 2]

arm_z = med([c.z for c in co if 0.35 * W < abs(c.x) < 0.6 * W and c.z > 0.55 * H])
hip_z, knee_z, ankle_z = 0.50 * H, 0.27 * H, 0.05 * H
sx, ex, wx = 0.11 * H, (0.11 * H + W * 0.80) / 2, W * 0.80
neck_z, head_z = arm_z + 0.035 * H, arm_z + 0.09 * H
leg_x = 0.055 * H

# --- armature
arm = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig"))
sc.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')

def bone(n, head, tail, parent=None):
    b = arm.data.edit_bones.new(n)
    b.head, b.tail = head, tail
    if parent:
        b.parent = arm.data.edit_bones[parent]

bone("hips", (0, 0, hip_z), (0, 0, 0.60 * H))
bone("spine", (0, 0, 0.60 * H), (0, 0, 0.70 * H), "hips")
bone("chest", (0, 0, 0.70 * H), (0, 0, neck_z), "spine")
bone("neck", (0, 0, neck_z), (0, 0, head_z), "chest")
bone("head", (0, 0, head_z), (0, 0, H), "neck")
for s, sg in (("l", 1), ("r", -1)):
    bone(f"upperarm_{s}", (sg * sx, 0, arm_z), (sg * ex, 0, arm_z), "chest")
    bone(f"forearm_{s}", (sg * ex, 0, arm_z), (sg * wx, 0, arm_z), f"upperarm_{s}")
    bone(f"hand_{s}", (sg * wx, 0, arm_z), (sg * W, 0, arm_z), f"forearm_{s}")
    bone(f"thigh_{s}", (sg * leg_x, 0, hip_z), (sg * leg_x, 0, knee_z), "hips")
    bone(f"shin_{s}", (sg * leg_x, 0, knee_z), (sg * leg_x, 0, ankle_z), f"thigh_{s}")
    bone(f"foot_{s}", (sg * leg_x, 0, ankle_z), (sg * leg_x, -0.07 * H, 0), f"shin_{s}")
bpy.ops.object.mode_set(mode='OBJECT')

# --- weights: 1D blends along the limb the vertex belongs to
def band(t, joints, names, soft):
    """names[i] owns [joints[i-1], joints[i]] (ascending), linear blend across each joint."""
    for i, j in enumerate(joints):
        if t < j - soft:
            return {names[i]: 1.0}
        if t < j + soft:
            k = (t - (j - soft)) / (2 * soft)
            return {names[i]: 1.0 - k, names[i + 1]: k}
    return {names[-1]: 1.0}

groups = {b.name: mesh.vertex_groups.new(name=b.name) for b in arm.data.bones}
for v in mesh.data.vertices:
    x, z = v.co.x, v.co.z
    ax, s = abs(x), "l" if x > 0 else "r"
    is_arm = ax > sx and z < arm_z + 0.08 * H and (z > arm_z - 0.09 * H if ax < ex else z > arm_z - 0.22 * H and ax > 0.24 * H or z > arm_z - 0.09 * H)
    if is_arm:
        w = band(ax, [sx + 0.02 * H, ex, wx], ["chest", f"upperarm_{s}", f"forearm_{s}", f"hand_{s}"], 0.03 * H)
    elif skirt and z >= neck_z - 0.02 * H:
        w = {"head": 1.0}                 # face stays rigid
    elif z >= hip_z:
        w = band(z, [0.60 * H, 0.70 * H, neck_z, head_z], ["hips", "spine", "chest", "neck", "head"], 0.025 * H)
    elif skirt:
        w = {"hips": 1.0}
    else:
        w = band(z, [ankle_z, knee_z, hip_z - 0.03 * H],
                 [f"foot_{s}", f"shin_{s}", f"thigh_{s}", "hips"], 0.025 * H)
    for n, k in w.items():
        if k > 0:
            groups[n].add([v.index], k, 'REPLACE')
mesh.parent = arm
mesh.modifiers.new("Armature", 'ARMATURE').object = arm

# --- animation. Angles in degrees, world axes; +lean/+bend = forward/back as noted.
sc.render.fps = 10
pb = arm.pose.bones
rest = {b.name: b.matrix_local.to_quaternion() for b in arm.data.bones}
AX, AY, AZ = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))

def rot(n, frame, q):
    b = pb[n]
    b.rotation_mode = 'QUATERNION'
    b.rotation_quaternion = rest[n].inverted() @ q @ rest[n]
    b.keyframe_insert('rotation_quaternion', frame=frame)

def R(axis, deg):
    return Quaternion(axis, math.radians(deg))

def pose(f, lean=0, twist=0, head=(0, 0, 0), arms=((80, 0, 0), (80, 0, 0)), legs=((0, 0), (0, 0)), drop=0.0):
    """arms: (down, forward, elbow) per L,R. legs: (swing_forward, knee_bend) per L,R."""
    rot("hips", f, R(AZ, twist))
    b = pb["hips"]
    b.location = rest["hips"].inverted() @ Vector((0, 0, -drop * H))
    b.keyframe_insert('location', frame=f)
    rot("spine", f, R(AX, lean * 0.5))
    rot("chest", f, R(AX, lean * 0.5) @ R(AZ, -twist))
    rot("neck", f, R(AY, head[2] * 0.5) @ R(AX, head[0] * 0.4))
    rot("head", f, R(AY, head[2] * 0.5) @ R(AZ, head[1]) @ R(AX, head[0] * 0.6))
    for (s, sg), (down, fwd, elbow), (swing, knee) in zip((("l", 1), ("r", -1)), arms, legs):
        rot(f"upperarm_{s}", f, R(AX, -fwd) @ R(AY, sg * down))
        rot(f"forearm_{s}", f, R(AX, -elbow))
        rot(f"hand_{s}", f, R(AX, -elbow * 0.4))
        rot(f"thigh_{s}", f, R(AX, -swing))
        rot(f"shin_{s}", f, R(AX, knee))
        rot(f"foot_{s}", f, R(AX, 0))

def clip(cname, keys):
    act = bpy.data.actions.new(cname)
    act.use_fake_user = True
    arm.animation_data_create()
    arm.animation_data.action = act
    for f, kw in keys:
        pose(f, **kw)

A = lambda d, f=0, e=0: (d, f, e)
clip("idle", [
    (1, dict(lean=6, arms=(A(80, 4, 8), A(78, 2, 4)))),
    (9, dict(lean=8, head=(4, 0, 6), arms=(A(79, 6, 10), A(79, 0, 4)))),
    (14, dict(lean=6, head=(-6, 25, -28), arms=(A(80, 4, 8), A(78, 2, 20)))),   # sudden head snap
    (16, dict(lean=6, head=(2, -4, 4), arms=(A(80, 4, 8), A(78, 2, 4)))),
    (24, dict(lean=6, arms=(A(80, 4, 8), A(78, 2, 4)))),
])
walk_keys = []
for i, t in enumerate(range(0, 9)):
    p = math.sin(t / 8 * math.tau)
    q = math.cos(t / 8 * math.tau)
    walk_keys.append((1 + t * 2, dict(
        lean=14, twist=8 * p, head=(-10, 0, 14 if t in (3, 4) else -6), drop=0.012 * abs(q),
        arms=(A(74, -18 * p, 14), A(70, 18 * p, 30)),
        legs=((28 * p, 38 * max(0, q)), (-28 * p, 38 * max(0, -q))))))
clip("walk", walk_keys)
run_keys = []
for t in range(0, 9):
    p = math.sin(t / 8 * math.tau)
    q = math.cos(t / 8 * math.tau)
    run_keys.append((1 + t, dict(
        lean=32, twist=12 * p, head=(-28, 0, 18 * q), drop=0.03 * abs(q),
        arms=(A(72, 70 + 22 * p, 20), A(68, 70 - 22 * p, 34)),       # claws reaching for you
        legs=((48 * p, 80 * max(0, q) + 8), (-48 * p, 80 * max(0, -q) + 8)))))
clip("run", run_keys)
clip("lunge", [
    (1, dict(lean=4, head=(10, 0, 0), arms=(A(80), A(80)))),
    (2, dict(lean=26, head=(-22, 8, 20), arms=(A(70, 65, 30), A(70, 65, 30)), legs=((30, 20), (-20, 40)), drop=0.02)),
    (4, dict(lean=38, head=(-36, -10, -30), arms=(A(68, 92, 8), A(74, 84, 36)), legs=((35, 25), (-22, 45)), drop=0.04)),
    (5, dict(lean=36, head=(-34, 12, 24), arms=(A(74, 86, 30), A(68, 94, 10)), legs=((35, 25), (-22, 45)), drop=0.04)),
    (6, dict(lean=38, head=(-36, -12, -22), arms=(A(68, 92, 8), A(74, 84, 36)), legs=((35, 25), (-22, 45)), drop=0.04)),
    (7, dict(lean=38, head=(-36, 8, 16), arms=(A(70, 90, 20), A(70, 90, 20)), legs=((35, 25), (-22, 45)), drop=0.04)),
])

if skirt:                       # her face is the scare: a second lunge, chin up, arms low enough to see it
    bpy.data.actions.remove(bpy.data.actions["lunge"])
    clip("lunge", [(f, dict(lean=6, head=(-6, 0, r), arms=(A(a, 80, 24), A(a + 4, 80, 12))))
                   for f, h, t, r, a in ((1, 0, 0, 0, 80), (2, -18, 6, 14, 70), (4, -22, -8, -18, 66),
                                         (5, -20, 8, 14, 70), (6, -22, -8, -16, 66), (7, -20, 4, 10, 68))])

if story:                      # the clip names the story scripts ask for
    stand = dict(lean=5, arms=(A(80, 3, 6), A(80, 3, 6)))
    look = lambda t, **kw: dict(stand, head=(0, t, 0), **kw)
    clip("still", [(1, stand), (10, stand)])
    clip("scan", [(1, look(0)), (8, look(35)), (18, look(35)), (28, look(-35)), (38, look(-35)), (46, look(0))])
    clip("call", [(1, stand), (4, dict(lean=2, head=(-8, 0, 0), arms=(A(80, 3, 6), A(70, 75, 50)))),
                  (14, dict(lean=2, head=(-8, 0, 10), arms=(A(80, 3, 6), A(70, 75, 50)))), (18, stand)])
    clip("accuse", [(1, stand), (3, dict(lean=12, head=(-6, 0, 0), arms=(A(80, 3, 6), A(72, 92, 0)))),
                    (16, dict(lean=12, head=(-6, 0, 18), arms=(A(80, 3, 6), A(72, 92, 0)))), (20, stand)])
    clip("catch", [(1, stand), (3, dict(lean=26, head=(-20, 0, 15), arms=(A(70, 80, 25), A(70, 80, 25)))),
                   (14, dict(lean=30, head=(-24, 0, -15), arms=(A(72, 88, 15), A(72, 88, 15))))])
    clip("chop", [(1, dict(lean=18, head=(12, 0, 0), arms=(A(72, 35, 70), A(70, 70, 80)))),
                  (5, dict(lean=22, head=(14, 0, 0), arms=(A(72, 35, 70), A(72, 38, 40)))),
                  (8, dict(lean=18, head=(12, 0, 0), arms=(A(72, 35, 70), A(70, 70, 80))))])
    clip("search", [(1, dict(lean=16, head=(0, 40, 12), arms=(A(75, 30, 30), A(75, 10, 15)))),
                    (9, dict(lean=18, head=(0, -40, -12), arms=(A(75, 10, 15), A(75, 30, 30)))),
                    (18, dict(lean=16, head=(0, 40, 12), arms=(A(75, 30, 30), A(75, 10, 15))))])
    clip("hunch", [(1, dict(lean=30, head=(20, 0, 0), arms=(A(78, 30, 20), A(78, 30, 20)))),
                   (12, dict(lean=33, head=(22, 0, 4), arms=(A(78, 32, 22), A(78, 30, 20))))])
    seated = dict(drop=0.22, legs=((88, 88), (88, 88)))
    clip("sit", [(1, dict(seated, lean=4, arms=(A(72, 30, 45), A(72, 30, 45)))),
                 (12, dict(seated, lean=6, head=(4, 8, 0), arms=(A(72, 30, 45), A(72, 30, 45))))])
    clip("write", [(1, dict(seated, lean=18, head=(22, 0, 0), arms=(A(72, 45, 60), A(72, 45, 60)))),
                   (4, dict(seated, lean=18, head=(22, 4, 0), arms=(A(72, 45, 60), A(68, 48, 70))))])

# --- preview: one mid-frame per clip, 3/4 view
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
sc.collection.objects.link(cam)
cam.data.type = 'ORTHO'
cam.data.ortho_scale = H * 1.25
d = Vector((math.sin(math.radians(35)), -math.cos(math.radians(35)), 0))
cam.location = d * 6 + Vector((0, 0, H * 0.52))
cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
sc.camera = cam
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", 'SUN'))
sun.data.energy = 3.5
sun.rotation_euler = (math.radians(50), 0, math.radians(20))
sc.collection.objects.link(sun)
sc.world = bpy.data.worlds.new("w")
sc.world.color = (0.18, 0.18, 0.19)
sc.render.engine = 'CYCLES'
sc.cycles.samples = 8
sc.render.resolution_x = sc.render.resolution_y = 360
for cname, f in ((("idle", 14), ("walk", 5), ("accuse", 4), ("sit", 1)) if story else (("idle", 14), ("walk", 5), ("run", 3), ("lunge", 4))):
    arm.animation_data.action = bpy.data.actions[cname]
    arm.animation_data.action_slot = bpy.data.actions[cname].slots[0]
    sc.frame_set(f)
    sc.render.filepath = f"{ROOT}/docs/art/anim/{name}_{cname}.png"
    bpy.ops.render.render(write_still=True)

arm.animation_data.action = None
for o in (cam, sun):
    bpy.data.objects.remove(o)
bpy.ops.export_scene.gltf(filepath=f"{ROOT}/assets/models/{'char' if story else 'mon'}_{name}.glb", export_format='GLB',
                          export_animation_mode='ACTIONS', export_force_sampling=False, export_yup=True)
print(f"RESULT {name} bones {len(arm.data.bones)} arm_z {arm_z:.2f} H {H:.2f} W {W:.2f} peak_ram {resource.getrusage(resource.RUSAGE_SELF).ru_maxrss // 1024}MB")
