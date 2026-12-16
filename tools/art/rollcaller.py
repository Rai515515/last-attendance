"""The Roll-Caller: tall clerk in a 1990s half-sleeve shirt, an open attendance register for a face.
   blender -b --factory-startup -P tools/art/rollcaller.py
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.noise import noise
import human as h

S = 1.13        # overall scale: 1.89 m before the register
TEX = 1024
OUTGLB = os.path.join(h.ROOT, "assets", "models", "char_rollcaller.glb")
SRC = os.path.join(h.ROOT, "assets", "source", "blender", "characters")
random.seed(1996)

h.reset()
co, faces, groups = h.load_base([("macrodetails/universal-male-young-averagemuscle-minweight", 0.85),
                                 ("macrodetails/universal-male-old-averagemuscle-minweight", 0.15)])
bones, W = h.load_rig(co, groups)
body_faces = faces["body"]
floor = min(co[i].z for i in groups["body"])
co = [(c - Vector((0, 0, floor))) * S for c in co]
for b in bones.values():
    b["head"] = (b["head"] - Vector((0, 0, floor))) * S
    b["tail"] = (b["tail"] - Vector((0, 0, floor))) * S

# --------------------------------------------------------------- proportions: long neck, arms, fingers
STRETCH = {"neck": 1.28, "upperarm": 1.06, "lowerarm": 1.17, "hand": 1.12, "thumb": 1.2, "index": 1.34,
           "middle": 1.34, "ring": 1.34, "pinky": 1.34, "thigh": 1.02, "calf": 1.02}
order, todo = [], list(bones)
while todo:
    for n in list(todo):
        if not bones[n]["parent"] or bones[n]["parent"] in order:
            order.append(n)
            todo.remove(n)
T = {}
for n in order:
    b = bones[n]
    a = b["head"].copy()
    par = bones[n]["parent"]
    new_a = T[par](a) if par else a
    k = STRETCH.get(n.split("_")[0], 1.0)
    d = (b["tail"] - b["head"]).normalized()
    T[n] = (lambda p, a=a, na=new_a, d=d, k=k: na + (p - a) + d * ((k - 1.0) * (p - a).dot(d)))
new_co = list(co)
for i in groups["body"]:
    ws = W.get(i, {})
    tot = sum(ws.values())
    if tot > 0:
        new_co[i] = sum((T[n](co[i]) * (w / tot) for n, w in ws.items() if n in T), Vector())
for n, b in bones.items():
    b["head"], b["tail"] = T[n](b["head"]), T[n](b["tail"])
co = new_co
lift = -min(co[i].z for i in groups["body"])
co = [c + Vector((0, 0, lift)) for c in co]
for b in bones.values():
    b["head"].z += lift
    b["tail"].z += lift
NRM = h.normals_of(co, body_faces)

head0, head1 = bones["head"]["head"], bones["head"]["tail"]
HC = Vector((0, head0.y - 0.035, head0.z + 0.085 * S))       # head centre
WAIST = bones["pelvis"]["head"].z + 0.085
SHOE_Z = bones["foot_l"]["head"].z + 0.015


def dom(i):
    ws = W.get(i)
    return max(ws, key=ws.get) if ws else ""


def arm_t(i):
    """0 at shoulder, 1 at elbow, for upper-arm vertices."""
    s = "l" if co[i].x > 0 else "r"
    a, b = bones["upperarm_" + s]["head"], bones["upperarm_" + s]["tail"]
    return (co[i] - a).dot(b - a) / (b - a).length_squared


def is_torso(i):
    return dom(i).split("_")[0] in ("pelvis", "spine", "clavicle", "Root", "root")


def shirt_v(i):
    d = dom(i)
    if d.startswith("upperarm"):
        return arm_t(i) < 0.74
    if d.startswith("thigh"):
        return co[i].z > WAIST - 0.05
    return (is_torso(i) or d.startswith("breast")) and co[i].z > WAIST - 0.075


def trouser_v(i):
    d = dom(i).split("_")[0]
    return d in ("pelvis", "spine", "thigh", "calf") and co[i].z < WAIST + 0.015 and co[i].z > SHOE_Z - 0.045


def skin_v(i):
    d = dom(i).split("_")[0]
    if d == "upperarm":
        return arm_t(i) > 0.62
    if d in ("lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky"):
        return True
    if d == "head":   # the face is gone: the register sits there
        return not (co[i].y < HC.y + 0.022 and co[i].z > HC.z - 0.175)
    return d == "neck"


def all_(fn):
    return lambda f: all(fn(i) for i in f)


skin_m = h.material("skin", (0.19, 0.145, 0.12), 0.62, noise=[(9, (0.10, 0.075, 0.07), 0.8),
                    (40, (0.30, 0.25, 0.21), 0.35)], bump=0.006, bump_scale=60, attr=("mk", (0.62, 0.61, 0.58)))
shirt_m = h.material("shirt", (0.50, 0.47, 0.37), 0.9, stripes=(0.022, (0.17, 0.20, 0.24)),
                     noise=[(3.5, (0.22, 0.17, 0.09), 0.75), (14, (0.55, 0.54, 0.50), 0.5)],
                     bump=0.012, bump_scale=16, attr=("mk", (0.16, 0.14, 0.10)))
trou_m = h.material("trousers", (0.052, 0.043, 0.036), 0.92, noise=[(4, (0.11, 0.10, 0.085), 0.55),
                    (18, (0.30, 0.29, 0.27), 0.25)], bump=0.016, bump_scale=11, attr=("mk", (0.028, 0.016, 0.008)))
shoe_m = h.material("shoe", (0.014, 0.011, 0.009), 0.6, noise=[(8, (0.09, 0.075, 0.06), 0.6)])
cover_m = h.material("cover", (0.13, 0.018, 0.012), 0.6, noise=[(20, (0.035, 0.008, 0.006), 0.9),
                     (60, (0.28, 0.20, 0.12), 0.3)], bump=0.004, bump_scale=80)
paper_m = h.material("paper", (0.55, 0.50, 0.38), 0.95, noise=[(16, (0.30, 0.23, 0.12), 0.8)])


def mask_attr(ob, fn):
    a = ob.data.attributes.new("mk", "FLOAT", "POINT")
    for v in ob.data.vertices:
        a.data[v.index].value = fn(v.co)


def wrinkle(ob, amp, scale):
    me = ob.data
    ns = [v.normal.copy() for v in me.vertices]
    for v, n in zip(me.vertices, ns):
        p = v.co
        v.co = p + n * amp * noise(Vector((p.x * scale, p.y * scale, p.z * scale * 2.4)))


def shirt_off(i):
    z = co[i].z
    sag = max(0.0, 1.0 - abs(z - WAIST - 0.09) / 0.14)        # cloth bunches above the belt
    return 0.020 + 0.022 * sag + (0.008 if dom(i).startswith("upperarm") else 0.0)


def trou_off(i):
    return 0.018 + (0.016 if co[i].z < 0.62 else 0.0)


shirt = h.shell("shirt", co, body_faces, W, all_(shirt_v), shirt_off, shirt_m, NRM)
h.smooth(shirt, 0.62, 45)
shirt.data.update()
_n = [v.normal.copy() for v in shirt.data.vertices]
for v, n in zip(shirt.data.vertices, _n):   # smoothing shrinks: hang the cloth back off the body
    v.co += n * 0.014
# a shirt hangs from its furthest point: flatten the chest anatomy into one front panel
_front = [v.co.copy() for v in shirt.data.vertices if v.co.y < 0]
for v in shirt.data.vertices:
    p = v.co
    if p.y < 0 and abs(p.x) < 0.17 and WAIST < p.z < WAIST + 0.46:
        near = [q.y for q in _front if abs(q.z - p.z) < 0.035 and abs(q.x - p.x) < 0.09]
        k = min(1.0, (0.17 - abs(p.x)) / 0.05) * min(1.0, (WAIST + 0.46 - p.z) / 0.08)
        p.y += (min(near) - p.y) * 0.8 * k
h.smooth(shirt, 0.5, 4)
wrinkle(shirt, 0.007, 17)
mask_attr(shirt, lambda p: 1.0 if (abs(p.x) < 0.014 and p.y < 0) or
          (0.05 < p.x < 0.15 and abs(p.z - (bones["spine_03"]["head"].z + 0.12)) < 0.008 and p.y < 0) else 0.0)
trou = h.shell("trousers", co, body_faces, W, all_(trouser_v), trou_off, trou_m, NRM)
h.smooth(trou, 0.55, 12)
wrinkle(trou, 0.008, 13)
mask_attr(trou, lambda p: 1.0 if p.z > WAIST - 0.035 else 0.0)
skin = h.shell("skin", co, body_faces, W, all_(skin_v), lambda i: 0.0, skin_m, NRM)
_hands = [bones["hand_l"]["head"], bones["hand_r"]["head"]]
mask_attr(skin, lambda p: max(0.0, min(1.0, 1.0 - (min((p - q).length for q in _hands) - 0.07) / 0.16))
          * (0.55 + 0.45 * noise(p * 45.0)))

shoes = []
for side, sx in (("l", 1), ("r", -1)):
    ids = [i for i in groups["body"] if co[i].x * sx > 0 and co[i].z < SHOE_Z + 0.02]
    me = bpy.data.meshes.new("shoe_" + side)
    import bmesh
    bm = bmesh.new()
    for i in ids:
        bm.verts.new(co[i])
    r = bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=[g for g in r["geom_interior"] if isinstance(g, bmesh.types.BMVert)],
                     context="VERTS")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * 0.010
        v.co.z = max(v.co.z, 0.002)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("shoe_" + side, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.vertex_groups.new(name="foot_" + side).add(range(len(me.vertices)), 1.0, "REPLACE")
    me.materials.append(shoe_m)
    mask_attr(ob, lambda p: 0.0)
    h.decimate(ob, 320)
    for q in me.polygons:
        q.use_smooth = True
    shoes.append(ob)


def poly(name, verts, fs, bone, mat, uvs=None, page=False):
    ob = h.new_object(name, verts, fs, [{bone: 1.0} for _ in verts])
    ob.data.materials.append(mat)
    for p in ob.data.polygons:
        p.use_smooth = False
    uv = ob.data.uv_layers.new(name="UVMap")
    if uvs:
        for p in ob.data.polygons:
            for li in p.loop_indices:
                uv.data[li].uv = uvs[ob.data.loops[li].vertex_index]
    at = ob.data.attributes.new("page", "FLOAT", "FACE")
    for d in at.data:
        d.value = 1.0 if page else 0.0
    mask_attr(ob, lambda p: 0.0)
    return ob


# --------------------------------------------------------------- the register
SPINE = Vector((0, HC.y - 0.055, HC.z - 0.005))
BW, BH = 0.205, 0.37          # half width, height
book = []
for side, sx in (("l", 1), ("r", -1)):
    bone = "page_" + side
    ang = math.radians(20)                                    # covers swept toward the viewer
    out = Vector((sx * math.cos(ang), -math.sin(ang), 0))
    fwd = Vector((-sx * math.sin(ang), -math.cos(ang), 0))    # page normal
    up = Vector((0, 0, 1))

    def box(o, w, hh, th, z_off, mat, name):
        vs = [o + out * a + fwd * c + up * (b + z_off) for a in (0, w) for b in (-hh / 2, hh / 2) for c in (-th, 0)]
        fs = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [1, 5, 7, 3], [0, 2, 6, 4]]
        ob = poly(name, vs, fs, bone, mat)
        bm_ = bmesh.new()
        bm_.from_mesh(ob.data)
        bmesh.ops.recalc_face_normals(bm_, faces=bm_.faces)
        bm_.to_mesh(ob.data)
        bm_.free()
        return ob
    book.append(box(SPINE, BW, BH, 0.016, 0.0, cover_m, "cover_" + side))
    book.append(box(SPINE + fwd * 0.018, BW - 0.016, BH - 0.026, 0.018, 0.0, paper_m, "block_" + side))
    # the written page: a slightly curled sheet, UVs in the reserved strip (rotated 90 degrees)
    vs, uvs, fs = [], [], []
    NU = 5
    u0 = 0.010 if side == "l" else 0.505
    for k in range(NU + 1):
        t = k / NU
        curl = 0.014 * math.sin(math.pi * min(1.0, t * 1.15))
        for zz in (0, 1):
            vs.append(SPINE + out * (t * (BW - 0.018)) + fwd * (0.0195 + curl) + up * ((zz - 0.5) * (BH - 0.030)))
            across = t if side == "l" else 1.0 - t            # viewer's left to right
            across = 1.0 - across
            uvs.append((u0 + zz * 0.485, 0.748 + (1.0 - across) * 0.247))
    for k in range(NU):
        a = k * 2
        f = [a, a + 2, a + 3, a + 1]
        if (vs[f[1]] - vs[f[0]]).cross(vs[f[3]] - vs[f[0]]).dot(fwd) < 0:
            f.reverse()
        fs.append(f)
    book.append(poly("page_" + side, vs, fs, bone, paper_m, uvs, page=True))
    bones[bone] = {"head": SPINE - Vector((0, 0, 0.12)), "tail": SPINE + Vector((0, 0, 0.12)), "roll": 0.0,
                   "parent": "head"}
# a collar, two stiff flaps
nb = bones["neck"]["head"]
for sx in (1, -1):
    pts = [Vector((sx * 0.006, nb.y - 0.085, nb.z + 0.012)), Vector((sx * 0.062, nb.y - 0.050, nb.z + 0.045)),
           Vector((sx * 0.105, nb.y - 0.090, nb.z - 0.010)), Vector((sx * 0.050, nb.y - 0.128, nb.z - 0.048))]
    book.append(poly("collar", pts, [[0, 1, 2, 3] if sx < 0 else [3, 2, 1, 0]], "spine_03", shirt_m))

h.decimate(shirt, 3600)
h.decimate(trou, 2600)
h.decimate(skin, 6200)
for ob in (shirt, trou, skin, *shoes):
    at = ob.data.attributes.new("page", "FLOAT", "FACE")
    ob.data.uv_layers.new(name="UVMap")
mesh = h.join([shirt, trou, skin, *shoes, *book], "RollCaller")
h.unwrap(mesh, "page", 0.26)
maps = h.bake(mesh, TEX, SRC, "rc_")

# --------------------------------------------------------------- paint the pages over the bake


def page_art(pw, ph, seed):
    """Ruled register page: names as ink scrawl, a column of red absent marks."""
    rng = random.Random(seed)
    a = np.zeros((ph, pw, 3), np.float32) + (0.80, 0.75, 0.60)
    yy, xx = np.mgrid[0:ph, 0:pw]
    a *= (1.0 - 0.30 * (((xx / pw - 0.5) ** 2 + (yy / ph - 0.5) ** 2) * 1.7))[..., None]
    rows = 17
    rh = (ph - 56) / rows

    def dot(x, y, c, r=1):
        x, y = int(x), int(y)
        a[max(0, y - r):y + r + 1, max(0, x - r):x + r + 1] = c
    for k in range(rows + 1):
        a[int(30 + k * rh):int(30 + k * rh) + 2, 8:pw - 8] = (0.28, 0.34, 0.45)
    for x in (30, int(pw * 0.66), int(pw * 0.80)):
        a[14:ph - 12, x:x + 2] = (0.45, 0.14, 0.10)
    for k in range(rows):
        y = 30 + k * rh + rh * 0.55
        x, end = 38.0, pw * rng.uniform(0.36, 0.62)
        ph0 = rng.random() * 6
        while x < end:
            dot(x, y + math.sin(x * 0.75 + ph0) * rh * 0.26 + rng.uniform(-1.5, 1.5), (0.04, 0.05, 0.11))
            x += 0.8
            if rng.random() < 0.02:
                x += 9
        red = (0.55, 0.03, 0.02)
        for col in (0.69, 0.83):
            cx = pw * col + 8
            if rng.random() < 0.72:
                for t in range(10):
                    dot(cx + t * 0.6, y + 5 - t, red)
                    dot(cx + 6 + t * 0.6, y - 4 + t, red)
                dot(cx + 6, y + 1, red, 2)
    a[8:20, int(pw * 0.2):int(pw * 0.55)] *= 0.35     # heading smudge
    return a


N = TEX
glow = np.zeros((N, N), np.float32)
alb = maps["albedo"]
for side, u0 in (("l", 0.010), ("r", 0.505)):
    x0, x1 = int(u0 * N), int((u0 + 0.485) * N)
    y0, y1 = int(0.748 * N), int(0.995 * N)
    art = page_art(y1 - y0, x1 - x0, 7 if side == "l" else 11)   # (rows = down page, cols = across)
    # atlas x runs bottom->top of the page, atlas y runs right->left as seen by the viewer
    block = np.transpose(art[::-1, :], (1, 0, 2))
    alb[y0:y1, x0:x1, :3] = block
    glow[y0:y1, x0:x1] = (block.mean(axis=2) ** 2)

ao = maps["ao"][..., 0]
alb[..., :3] *= (0.35 + 0.65 * ao)[..., None]
alb[..., 3] = 1.0
orm = np.ones((N, N, 4), np.float32)
orm[..., 0] = ao
orm[..., 1] = maps["rough"][..., 0]
orm[..., 2] = glow          # blue channel = self-glow of the pages (the material is not metal)
os.makedirs(SRC, exist_ok=True)
ia = h.save_png(os.path.join(SRC, "rc_albedo.png"), alb)
inr = h.save_png(os.path.join(SRC, "rc_normal.png"), maps["normal"], True)
iorm = h.save_png(os.path.join(SRC, "rc_orm.png"), orm, True)
mesh.data.materials.clear()
mesh.data.materials.append(h.final_material("rollcaller", ia, inr, iorm))
for a in ("mk", "page"):
    if a in mesh.data.attributes:
        mesh.data.attributes.remove(mesh.data.attributes[a])

rig = h.make_armature(bones)
h.bind(mesh, rig)

# --------------------------------------------------------------- animation (stepped, ~10 fps)


def stand(t=0.0, hunch=1.0):
    for s, x in (("l", 1), ("r", -1)):
        h.aim(rig, "thigh_" + s, (x * 0.035, -0.005, -1))
        h.aim(rig, "calf_" + s, (x * 0.005, 0.025, -1))
        h.aim(rig, "foot_" + s, (x * 0.16, -1, -0.50))
    h.turn(rig, "spine_01", (1, 0, 0), 0.05 * hunch)
    h.turn(rig, "spine_02", (1, 0, 0), 0.09 * hunch)
    h.turn(rig, "spine_03", (1, 0, 0), 0.08 * hunch)
    h.turn(rig, "neck", (1, 0, 0), 0.20 * hunch)
    h.turn(rig, "head", (1, 0, 0), -0.30 * hunch)
    for s, x in (("l", 1), ("r", -1)):
        h.aim(rig, "upperarm_" + s, (x * 0.13, 0.03, -1))
        h.aim(rig, "lowerarm_" + s, (x * 0.05, -0.08, -1))
        h.aim(rig, "hand_" + s, (x * -0.02, -0.12, -1))
        for f in ("index", "middle", "ring", "pinky"):
            k = {"index": 0.0, "middle": 0.06, "ring": 0.12, "pinky": 0.2}[f]
            h.turn(rig, f + "_02_" + s, (0, x, 0), 0.18 + k)
            h.turn(rig, f + "_03_" + s, (0, x, 0), 0.25 + k)


def head(yaw=0.0, roll=0.0, pitch=0.0):
    h.turn(rig, "head", (0, 0, 1), yaw)
    h.turn(rig, "head", (0, 1, 0), roll)
    h.turn(rig, "head", (1, 0, 0), pitch)


def pages(a):
    """a > 0 opens the register flatter / wider, a < 0 closes it."""
    h.turn(rig, "page_l", (0, 0, 1), a)
    h.turn(rig, "page_r", (0, 0, 1), -a)


def step_(t, table):
    v = table[0][1]
    for at, val in table:
        if t >= at:
            v = val
    return v


def mixv(a, b, k):
    return tuple(a[i] + (b[i] - a[i]) * k for i in range(3))


def p_still(t):
    stand()


def p_idle(t):
    br = math.sin(t * math.tau)
    stand(t, 1.0 + 0.10 * br)
    head(roll=step_(t, [(0, 0.0), (0.55, 0.16), (0.62, 0.19), (0.80, 0.0)]))
    pages(step_(t, [(0, 0.0), (0.30, 0.05), (0.36, -0.04), (0.42, 0.0)]))
    h.turn(rig, "index_01_r", (0, 1, 0), step_(t, [(0, 0.0), (0.7, -0.3), (0.76, 0.0), (0.82, -0.3), (0.88, 0.0)]))


def p_scan(t):
    stand(t)
    y = step_(t, [(0, 0.0), (0.10, 0.12), (0.16, 0.30), (0.22, 0.46), (0.55, -0.55), (0.62, -0.62), (0.90, 0.0)])
    head(yaw=y, roll=y * 0.45)


def p_call(t):
    stand(t)
    k = min(1.0, t / 0.25) if t < 0.75 else max(0.0, (1.0 - t) / 0.25)
    h.aim(rig, "upperarm_r", mixv((-0.13, 0.03, -1), (-0.35, -0.55, -0.70), k))
    h.aim(rig, "lowerarm_r", mixv((-0.05, -0.08, -1), (0.10, -0.75, 0.55), k))
    h.aim(rig, "hand_r", mixv((0.02, -0.12, -1), (0.05, -0.35, 0.9), k))
    head(pitch=0.14 * k)
    pages(step_(t, [(0, 0.0), (0.30, 0.16), (0.36, -0.06), (0.42, 0.16), (0.75, 0.0)]))


def p_accuse(t):
    k = min(1.0, t / 0.12) if t < 0.8 else max(0.0, (1.0 - t) / 0.2)
    stand(t, 1.0 + 0.8 * k)
    h.aim(rig, "upperarm_r", mixv((-0.13, 0.03, -1), (-0.12, -1, 0.02), k))
    h.aim(rig, "lowerarm_r", mixv((-0.05, -0.08, -1), (-0.02, -1, 0.06), k))
    h.aim(rig, "hand_r", mixv((0.02, -0.12, -1), (0.0, -1, 0.02), k))
    for j in ("01", "02", "03"):
        h.turn(rig, "index_%s_r" % j, (0, 1, 0), 0.22 * k)
    head(roll=0.38 * k, pitch=-0.10 * k)
    pages(0.30 * k + (0.04 * ((int(t * 24) % 2) * 2 - 1) if 0.12 < t < 0.6 else 0.0))


def p_walk(t):
    stand(t)
    s = math.sin(t * math.tau)
    c = math.cos(t * math.tau)
    for side, x, ph in (("l", 1, 1), ("r", -1, -1)):
        h.turn(rig, "thigh_" + side, (1, 0, 0), -0.42 * s * ph)
        h.turn(rig, "calf_" + side, (1, 0, 0), max(0.0, c * ph) * 0.55)
        h.turn(rig, "upperarm_" + side, (1, 0, 0), 0.10 * s * ph)


def p_catch(t):
    k = min(1.0, t / 0.35)
    stand(t, 1.0 + 3.2 * k)
    for side, x in (("l", 1), ("r", -1)):
        h.aim(rig, "upperarm_" + side, mixv((x * 0.13, 0.03, -1), (x * 0.45, -1, 0.05), k))
        h.aim(rig, "lowerarm_" + side, mixv((x * 0.05, -0.08, -1), (x * -0.20, -1, 0.10), k))
        h.aim(rig, "hand_" + side, mixv((0, -0.12, -1), (x * -0.55, -1, 0.0), k))
    head(pitch=-0.45 * k)
    pages(step_(t, [(0, 0.0), (0.2, 0.25), (0.35, 0.55), (0.75, -0.55)]))


every3 = lambda n: list(range(1, n + 1, 3))
for name, frames, fn in (("still", [1, 31], p_still), ("idle", every3(121), p_idle), ("scan", every3(91), p_scan),
                         ("call", every3(61), p_call), ("accuse", every3(61), p_accuse),
                         ("walk", every3(37), p_walk), ("catch", every3(46), p_catch)):
    h.action(rig, name, frames, fn)
h.clear_pose(rig)
rig.animation_data.action = None
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC, "char_rollcaller.blend"))
h.export(rig, mesh, OUTGLB)
