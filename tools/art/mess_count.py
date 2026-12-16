"""The Mess Count: stooped, blind canteen cook. Stained banian, checked lungi, cleaver and ladle.
   blender -b --factory-startup -P tools/art/mess_count.py
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Matrix, Vector
from mathutils.noise import noise
import human as h

SRC = os.path.join(h.ROOT, "assets", "source", "blender", "characters")
h.reset()
co, body, groups, bones, W, NRM = h.load_character(
    [("macrodetails/universal-male-old-averagemuscle-maxweight", 0.6),
     ("macrodetails/universal-male-old-averagemuscle-averageweight", 0.4)],
    scale=1.14, stretch={"upperarm": 1.10, "lowerarm": 1.16, "hand": 1.12})

WAIST = bones["pelvis"]["head"].z + 0.10
HEM = bones["foot_l"]["head"].z + 0.20
NECK = bones["neck"]["head"]


def dom(i):
    ws = W.get(i)
    return max(ws, key=ws.get).split("_")[0] if ws else ""


def vest_v(i):
    p, d = co[i], dom(i)
    if d not in ("pelvis", "spine", "clavicle", "breast", "upperarm") or p.z < WAIST - 0.05:
        return False
    if d == "upperarm" or (abs(p.x) > 0.17 and p.z > NECK.z - 0.19):   # deep arm holes
        return False
    scoop = NECK.z - (0.11 if p.y < NECK.y else 0.07)
    return not (abs(p.x) < 0.075 and p.z > scoop)


def skin_v(i):
    p, d = co[i], dom(i)
    if d in ("upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky", "head", "neck",
             "clavicle", "foot", "ball"):
        return True
    if d == "calf":
        return p.z < HEM + 0.08
    return d in ("spine", "breast") and p.z > NECK.z - 0.24


skin_m = h.material("skin", (0.16, 0.092, 0.062), 0.55, noise=[(7, (0.07, 0.04, 0.03), 0.85),
                    (30, (0.24, 0.16, 0.11), 0.4), (3, (0.05, 0.035, 0.03), 0.6)], bump=0.008, bump_scale=55,
                    attr=("mk", (0.05, 0.042, 0.038)))
vest_m = h.material("banian", (0.50, 0.47, 0.40), 0.9, noise=[(4.5, (0.20, 0.12, 0.035), 0.95),
                    (9, (0.13, 0.015, 0.01), 0.85), (22, (0.10, 0.07, 0.03), 0.6)], bump=0.010, bump_scale=30)
lungi_m = h.material("lungi", (0.035, 0.075, 0.085), 0.9, stripes=(0.060, (0.16, 0.14, 0.09)),
                     noise=[(3, (0.035, 0.022, 0.012), 0.9), (10, (0.09, 0.012, 0.008), 0.6)],
                     bump=0.014, bump_scale=12, attr=("mk", (0.20, 0.17, 0.10)))
steel_m = h.material("steel", (0.30, 0.30, 0.29), 0.32, noise=[(14, (0.12, 0.05, 0.02), 0.9),
                     (8, (0.10, 0.008, 0.005), 0.8)], bump=0.002, bump_scale=90)
wood_m = h.material("wood", (0.09, 0.045, 0.02), 0.7, noise=[(30, (0.03, 0.015, 0.008), 0.9)])
hair_m = h.material("hair", (0.14, 0.135, 0.13), 0.85, noise=[(70, (0.02, 0.02, 0.02), 0.9)],
                    bump=0.01, bump_scale=110)
towel_m = h.material("towel", (0.30, 0.07, 0.05), 0.95, stripes=(0.035, (0.40, 0.36, 0.28)),
                     noise=[(6, (0.06, 0.02, 0.015), 0.9)], bump=0.008, bump_scale=60)

every = lambda fn: (lambda f: all(fn(i) for i in f))
vest = h.shell("banian", co, body, W, every(vest_v), lambda i: 0.013, vest_m, NRM)
h.relax_edges(vest, 14)
h.smooth(vest, 0.55, 18)
skin = h.shell("skin", co, body, W, every(skin_v), lambda i: 0.0, skin_m, NRM)
_eyes = [sum((co[i] for i in groups[g]), Vector()) / len(groups[g]) for g in ("joint-l-eye", "joint-r-eye")]
h.mask_attr(skin, lambda p: max(0.0, 1.0 - min((p - e).length for e in _eyes) / 0.045))   # dead sockets

# ---------------------------------------------------------------- lungi: a tube hung from the waist
SEG, RINGS = 28, 13
leg = [co[i] for i in groups["body"] if HEM - 0.04 < co[i].z < WAIST + 0.04
       and dom(i) in ("pelvis", "spine", "thigh", "calf")]
cy = bones["pelvis"]["head"].y
verts, ws, fs = [], [], []
prev = [0.0] * SEG
for r in range(RINGS):
    t = r / (RINGS - 1)
    z = WAIST + 0.02 + (HEM - WAIST - 0.02) * t
    for k in range(SEG):
        a = k / SEG * math.tau
        d = Vector((math.cos(a), math.sin(a), 0))
        ext = max([(q - Vector((0, cy, q.z))).dot(d) for q in leg
                   if abs(q.z - z) < 0.05 and (q - Vector((0, cy, q.z))).normalized().dot(d) > 0.93] or [0.0])
        rad = max(ext + 0.022, prev[k] - 0.004)                      # cloth never tucks back in
        prev[k] = rad
        fold = 1.0 + (0.05 * math.sin(a * 9 + 1.3) + 0.05 * noise(Vector((a * 2, z * 3, 0)))) * t
        verts.append(Vector((0, cy, z)) + d * rad * fold)
        side = max(0.0, min(1.0, 0.5 + d.x * 0.85))
        leg_w = min(1.0, t * 1.5)
        calf = max(0.0, (t - 0.62) / 0.38)
        w = {"pelvis": 1.0 - leg_w}
        for s, amt in (("l", side), ("r", 1.0 - side)):
            w["thigh_" + s] = leg_w * amt * (1.0 - 0.6 * calf)
            w["calf_" + s] = leg_w * amt * 0.6 * calf
        ws.append(w)
for r in range(RINGS - 1):
    for k in range(SEG):
        a, b = r * SEG + k, r * SEG + (k + 1) % SEG
        fs.append([a, a + SEG, b + SEG, b])
lungi = h.new_object("lungi", verts, fs, ws)
lungi.data.materials.append(lungi_m)
h.mask_attr(lungi, lambda p: 1.0 if (p.z % 0.085) < 0.014 else 0.0)          # cross checks
# the knot and roll at the waist
roll = []
top = verts[:SEG]
rv = [v + (v - Vector((0, cy, v.z))).normalized() * o + Vector((0, 0, dz))
      for o, dz in ((0.0, -0.06), (0.024, -0.03), (0.0, 0.012)) for v in top]
rf = [[r * SEG + k, r * SEG + (k + 1) % SEG, (r + 1) * SEG + (k + 1) % SEG, (r + 1) * SEG + k]
      for r in range(2) for k in range(SEG)]
roll = h.new_object("roll", rv, rf, [ws[k % SEG] for k in range(len(rv))])
roll.data.materials.append(lungi_m)
h.mask_attr(roll)
for o in (lungi, roll):
    for p in o.data.polygons:
        p.use_smooth = True

h.decimate(vest, 1500)
h.decimate(skin, 6200)

# ---------------------------------------------------------------- hair fringe, shoulder towel
head0 = bones["head"]["head"]
hair_ids = lambda i: dom(i) == "head" and co[i].z > head0.z + 0.045 and co[i].y > head0.y - 0.005 \
    and co[i].z < head0.z + 0.17
hair = h.shell("hair", co, body, W, every(hair_ids), lambda i: 0.006, hair_m, NRM)
h.mask_attr(hair)
h.decimate(hair, 260)
towel_ids = lambda i: dom(i) in ("clavicle", "spine", "breast", "upperarm") and 0.055 < co[i].x < 0.17 \
    and co[i].z > NECK.z - 0.30
towel = h.shell("towel", co, body, W, every(towel_ids), lambda i: 0.030, towel_m, NRM)
h.smooth(towel, 0.5, 8)
h.mask_attr(towel)
h.decimate(towel, 320)

# ---------------------------------------------------------------- cleaver (right) and ladle (left)


def hand_frame(s):
    hd = bones["hand_" + s]["head"]
    mid = bones["middle_01_" + s]["head"]
    across = (bones["index_01_" + s]["head"] - bones["pinky_01_" + s]["head"]).normalized()
    along = (mid - hd).normalized()
    palm = along.cross(across).normalized()
    if palm.x * (1 if s == "l" else -1) > 0:      # palms face the thighs in the rest pose
        palm.negate()
    grip = hd.lerp(mid, 0.85) + palm * 0.028
    return grip, across, along, palm


def slab(name, pts, thick, n, bone, mat):
    m = len(pts)
    vs = [p + n * thick for p in pts] + [p - n * thick for p in pts]
    faces = [list(range(m)), list(range(m, 2 * m))]
    faces += [[k, (k + 1) % m, m + (k + 1) % m, m + k] for k in range(m)]
    return h.rigid(name, vs, faces, bone, mat)


props = []
g, across, along, palm = hand_frame("r")
props.append(h.rod("handle", g - across * 0.07, g + across * 0.075, 0.017, "hand_r", wood_m))
b0 = g + across * 0.07
props.append(slab("blade", [b0 - along * 0.025, b0 + across * 0.25 - along * 0.035,
                            b0 + across * 0.27 + along * 0.11, b0 + across * 0.02 + along * 0.11],
                  0.004, palm, "hand_r", steel_m))
g, across, along, palm = hand_frame("l")
end = g + across * 0.36
props.append(h.rod("shaft", g - across * 0.08, end, 0.009, "hand_l", steel_m, 7))
bowl = end + along * 0.02
for k, (r0, r1) in enumerate(((0.030, 0.062), (0.062, 0.070))):
    props.append(h.rod("bowl%d" % k, bowl + along * 0.030 * (1 - k) * 1.0, bowl - along * 0.028 * k,
                       r0, "hand_l", steel_m, 10, r1))

rig, mesh = h.finish([vest, skin, lungi, roll, hair, towel, *props], bones, "mess", SRC)

# ---------------------------------------------------------------- animation
PALM = {s: hand_frame(s)[3] for s in ("l", "r")}
REST_ACROSS = {s: hand_frame(s)[1] for s in ("l", "r")}


def curl(s, amount):
    """Close the fingers round the handle: bend each joint about the knuckle line, towards the palm."""
    hb = rig.pose.bones["hand_" + s]
    q = hb.matrix.to_3x3() @ hb.bone.matrix_local.to_3x3().inverted()
    axis, palm = q @ REST_ACROSS[s], q @ PALM[s]
    d = hb.matrix.to_3x3() @ Vector((0, 1, 0))
    sign = 1.0 if (Matrix.Rotation(0.3, 3, axis) @ d - d).dot(palm) > 0 else -1.0
    for f in ("index", "middle", "ring", "pinky"):
        for j in ("01", "02", "03"):
            h.turn(rig, "%s_%s_%s" % (f, j, s), axis, sign * amount)
    for j in ("02", "03"):
        h.turn(rig, "thumb_%s_%s" % (j, s), axis, sign * amount * 0.5)


def stand(breathe=0.0):
    for s, x in (("l", 1), ("r", -1)):
        h.aim(rig, "thigh_" + s, (x * 0.07, -0.12, -1))
        h.aim(rig, "calf_" + s, (x * 0.02, 0.14, -1))
        h.aim(rig, "foot_" + s, (x * 0.30, -1, -0.45))
    h.turn(rig, "spine_01", (1, 0, 0), 0.20)
    h.turn(rig, "spine_02", (1, 0, 0), 0.30 + 0.03 * breathe)
    h.turn(rig, "spine_03", (1, 0, 0), 0.30)
    h.turn(rig, "neck", (1, 0, 0), 0.28)
    h.turn(rig, "head", (1, 0, 0), -0.22)


def arms(r_up, r_low, r_hand, l_up=(0.30, -0.12, -1), l_low=(0.10, -0.25, -1)):
    h.aim(rig, "upperarm_r", r_up)
    h.aim(rig, "lowerarm_r", r_low)
    h.aim(rig, "hand_r", r_hand)
    h.aim(rig, "upperarm_l", l_up)
    h.aim(rig, "lowerarm_l", l_low)
    h.aim(rig, "hand_l", l_low)
    curl("r", 0.75)
    curl("l", 0.75)


DOWN = ((-0.30, -0.12, -1), (-0.08, -0.35, -1), (0.0, -0.35, -1))


def mix(a, b, k):
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def step_(t, table):
    v = table[0][1]
    for at, val in table:
        if t >= at:
            v = val
    return v


def p_idle(t):
    stand(math.sin(t * math.tau))
    arms(*DOWN)
    h.turn(rig, "head", (0, 0, 1), step_(t, [(0, 0.0), (0.55, 0.10), (0.85, 0.0)]))


UP = ((-1.0, 0.10, 0.45), (-0.25, -0.30, 1), (0.10, -0.60, 0.8))       # elbow out: the blade shows past him
HIT = ((-0.55, -0.55, -0.60), (0.05, -1, -0.45), (0.10, -1, -0.25))


def p_chop(t):
    k = step_(t, [(0, 1.0), (0.14, 0.75), (0.24, 0.40), (0.32, 0.0), (0.58, 0.05), (0.68, 0.35),
                  (0.78, 0.70), (0.88, 1.0)])          # 1 = raised
    stand()
    h.turn(rig, "spine_03", (0, 0, 1), -0.14 * k)
    h.turn(rig, "spine_02", (1, 0, 0), 0.10 * (1.0 - k))
    arms(*[mix(HIT[i], UP[i], k) for i in range(3)])


def p_search(t):
    """Blind: he stops and turns an ear, in small jerks."""
    y = step_(t, [(0, 0.0), (0.12, 0.35), (0.20, 0.62), (0.45, 0.70), (0.55, -0.20), (0.62, -0.66), (0.9, 0.0)])
    stand()
    arms(*DOWN)
    h.turn(rig, "head", (0, 0, 1), y)
    h.turn(rig, "head", (0, 1, 0), y * 0.7)
    h.turn(rig, "spine_03", (0, 0, 1), y * 0.15)


def p_walk(t):
    stand()
    s, c = math.sin(t * math.tau), math.cos(t * math.tau)
    for side, ph in (("l", 1), ("r", -1)):
        h.turn(rig, "thigh_" + side, (1, 0, 0), -0.24 * s * ph)
        h.turn(rig, "calf_" + side, (1, 0, 0), max(0.0, c * ph) * 0.35)
    h.turn(rig, "spine_01", (0, 1, 0), 0.07 * s)
    arms(*DOWN)


def p_catch(t):
    k = min(1.0, t / 0.4)
    stand()
    h.turn(rig, "spine_02", (1, 0, 0), -0.55 * k)          # he straightens to full height
    arms(*[mix(DOWN[i], UP[i], k) for i in range(3)],
         l_up=mix((0.30, -0.12, -1), (0.9, 0.0, 0.2), k), l_low=mix((0.10, -0.25, -1), (0.4, -0.2, 1), k))


seq = lambda n: list(range(1, n + 1, 3))
for name, frames, fn in (("idle", seq(91), p_idle), ("chop", seq(37), p_chop), ("search", seq(76), p_search),
                         ("walk", seq(37), p_walk), ("catch", seq(31), p_catch)):
    h.action(rig, name, frames, fn)
h.clear_pose(rig)
rig.animation_data.action = None
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC, "char_mess_count.blend"))
h.export(rig, mesh, os.path.join(h.ROOT, "assets", "models", "char_mess_count.glb"))
