"""Shared character pipeline: MakeHuman/MPFB CC0 *data* (base mesh, targets, rig, weights) read by
our own code, plus clothing shells, posing, atlas baking and GLB export. Blender 5.2, headless."""
import gzip, json, math, os
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DATA = os.path.join(ROOT, "_downloads", "mpfb2", "src", "mpfb", "data")
RENAME = {"neck_01": "neck", "Root": "root"}   # names skinned_figure.gd looks for


def V(x, y, z):   # MakeHuman obj (Y up, decimetres) -> Blender (Z up, metres, faces -Y)
    return Vector((x, -z, y)) * 0.1


def load_base(targets):
    """targets: [(path relative to targets/, weight)]. Returns (co, faces_by_group, groups)."""
    co, faces, groups, g = [], {}, {}, ""
    for ln in open(os.path.join(DATA, "3dobjs", "base.obj")):
        if ln.startswith("v "):
            co.append([float(x) for x in ln.split()[1:4]])
        elif ln.startswith("g "):
            g = ln[2:].strip()
        elif ln.startswith("f "):
            f = [int(p.split("/")[0]) - 1 for p in ln.split()[1:]]
            faces.setdefault(g, []).append(f)
            groups.setdefault(g, set()).update(f)
    for rel, w in targets:
        with gzip.open(os.path.join(DATA, "targets", rel + ".target.gz"), "rt") as fh:
            for ln in fh:
                p = ln.split()
                if len(p) == 4 and not ln.startswith("#"):
                    i = int(p[0])
                    for k in range(3):
                        co[i][k] += w * float(p[k + 1])
    return [V(*c) for c in co], faces, groups


def load_rig(co, groups):
    rj = json.load(open(os.path.join(DATA, "rigs/standard/rig.game_engine.json")))
    rj = rj.get("bones", rj)
    wj = json.load(open(os.path.join(DATA, "rigs/standard/weights.game_engine.json")))["weights"]

    def pos(e):
        s = e["strategy"]
        if s == "CUBE":
            ids = groups[e["cube_name"]]
        elif s == "MEAN":
            ids = e["vertex_indices"]
        else:
            ids = [e["vertex_index"]]
        return sum((co[i] for i in ids), Vector()) / len(ids)

    bones = {RENAME.get(n, n): {"head": pos(b["head"]), "tail": pos(b["tail"]), "roll": b.get("roll", 0.0),
                                "parent": RENAME.get(b.get("parent") or "", b.get("parent") or "")}
             for n, b in rj.items()}
    weights = {}
    for n, lst in wj.items():
        for i, w in lst:
            weights.setdefault(i, {})[RENAME.get(n, n)] = w
    return bones, weights


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_armature(bones):
    arm = bpy.data.armatures.new("Rig")
    ob = bpy.data.objects.new("Rig", arm)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.mode_set(mode="EDIT")
    for n, b in bones.items():
        e = arm.edit_bones.new(n)
        e.head, e.tail, e.roll = b["head"], b["tail"], b["roll"]
    for n, b in bones.items():
        if b["parent"]:
            arm.edit_bones[n].parent = arm.edit_bones[b["parent"]]
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob


def new_object(name, verts, faces, weights):
    """weights: per-vertex {bone: w}."""
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    vg = {}
    for i, ws in enumerate(weights):
        for b, w in ws.items():
            if b not in vg:
                vg[b] = ob.vertex_groups.new(name=b)
            vg[b].add([i], w, "REPLACE")
    for p in me.polygons:
        p.use_smooth = True
    return ob


def shell(name, co, faces, weights, keep, offset, mat, normals, shape=None):
    """Sub-surface of the body where keep(vertex indices) is true, pushed `offset(i)` along normals."""
    sel = [f for f in faces if keep(f)]
    idx = sorted({i for f in sel for i in f})
    remap = {i: k for k, i in enumerate(idx)}
    verts = []
    for i in idx:
        v = co[i] + normals[i] * offset(i)
        verts.append(shape(i, v) if shape else v)
    ob = new_object(name, verts, [[remap[i] for i in f] for f in sel], [weights.get(i, {}) for i in idx])
    ob.data.materials.append(mat)
    return ob


def normals_of(co, faces):
    n = {}
    for f in faces:
        a, b, c = co[f[0]], co[f[1]], co[f[2]]
        fn = (b - a).cross(co[f[-1]] - a)
        for i in f:
            n[i] = n.get(i, Vector()) + fn
    return {i: v.normalized() for i, v in n.items()}


def smooth(ob, factor=0.5, repeat=6):
    bpy.context.view_layer.objects.active = ob
    # keep open edges (hems, cuffs) where they are, or the shell pulls back and opens gaps
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    inner = [v.index for v in bm.verts if not v.is_boundary]
    bm.free()
    g = ob.vertex_groups.new(name="_inner")
    g.add(inner, 1.0, "REPLACE")
    md = ob.modifiers.new("s", "SMOOTH")
    md.factor, md.iterations = factor, repeat
    md.vertex_group = "_inner"
    bpy.ops.object.modifier_apply(modifier="s")
    ob.vertex_groups.remove(ob.vertex_groups["_inner"])


def decimate(ob, tris):
    ob.data.calc_loop_triangles()
    have = len(ob.data.loop_triangles)
    if have > tris:
        bpy.context.view_layer.objects.active = ob
        md = ob.modifiers.new("d", "DECIMATE")
        md.ratio = tris / have
        md.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier="d")


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    objs[0].name = name
    return objs[0]


def bind(mesh, rig):
    mesh.parent = rig
    md = mesh.modifiers.new("Armature", "ARMATURE")
    md.object = rig


# ------------------------------------------------------------------------------------ posing
def clear_pose(rig):
    for pb in rig.pose.bones:
        pb.matrix_basis = Matrix()
    bpy.context.view_layer.update()


def aim(rig, bone, direction, twist=0.0):
    """Point a bone along `direction` (armature space), keeping its head where the parent put it."""
    pb = rig.pose.bones[bone]
    bpy.context.view_layer.update()
    m = pb.matrix.copy()
    cur = (m.to_3x3() @ Vector((0, 1, 0))).normalized()
    d = Vector(direction).normalized()
    rot = cur.rotation_difference(d).to_matrix()
    if twist:
        rot = Matrix.Rotation(twist, 3, d) @ rot
    new = (rot @ m.to_3x3()).to_4x4()
    new.translation = m.translation
    pb.matrix = new
    bpy.context.view_layer.update()


def turn(rig, bone, axis, angle):
    """Rotate a bone about an armature-space axis, around its own head, on top of its current pose."""
    pb = rig.pose.bones[bone]
    bpy.context.view_layer.update()
    m = pb.matrix.copy()
    new = (Matrix.Rotation(angle, 3, Vector(axis)) @ m.to_3x3()).to_4x4()
    new.translation = m.translation
    pb.matrix = new
    bpy.context.view_layer.update()


def action(rig, name, frames, pose_fn):
    """Keys pose_fn(t in 0..1) on the given frames with CONSTANT interpolation (stepped, ~10 fps)."""
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    rig.animation_data_create()
    rig.animation_data.action = act
    last = frames[-1]
    for f in frames:
        clear_pose(rig)
        pose_fn((f - 1) / max(1, last - 1))
        for pb in rig.pose.bones:
            pb.rotation_mode = "QUATERNION"
            pb.keyframe_insert("rotation_quaternion", frame=f)
            if pb.name in ("root", "pelvis"):
                pb.keyframe_insert("location", frame=f)
    for layer in act.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                for fc in bag.fcurves:
                    for k in fc.keyframe_points:
                        k.interpolation = "CONSTANT"
    return act


# ------------------------------------------------------------------------------------ materials + bake
def material(name, color, rough=0.8, noise=None, stripes=None, bump=0.0, bump_scale=14.0, attr=None):
    """Procedural source material, only used to bake the atlas.
    noise=(scale, colour, amount) grime; stripes=(period_m, colour); attr=(name, colour) vertex mask."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    N = nt.nodes.new
    L = nt.links.new
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    geo = N("ShaderNodeNewGeometry")

    def mix(a, b, fac):
        nd = N("ShaderNodeMix")
        nd.data_type = "RGBA"
        for sock, val in ((nd.inputs[6], a), (nd.inputs[7], b), (nd.inputs[0], fac)):
            if hasattr(val, "links"):
                L(val, sock)
            else:
                sock.default_value = val if not isinstance(val, tuple) else (*val, 1.0)
        return nd.outputs[2]

    def math_(op, a, b):
        nd = N("ShaderNodeMath")
        nd.operation = op
        for sock, val in ((nd.inputs[0], a), (nd.inputs[1], b)):
            if hasattr(val, "links"):
                L(val, sock)
            else:
                sock.default_value = val
        return nd.outputs[0]

    col = color
    if stripes:
        sep = N("ShaderNodeSeparateXYZ")
        L(geo.outputs["Position"], sep.inputs[0])
        frac = math_("FRACT", math_("MULTIPLY", sep.outputs["X"], 1.0 / stripes[0]), 0.0)
        col = mix(col, stripes[1], math_("LESS_THAN", frac, 0.22))
    if noise:
        for scale, c, amount in noise:
            nz = N("ShaderNodeTexNoise")
            nz.inputs["Scale"].default_value = scale
            nz.inputs["Detail"].default_value = 6.0
            L(geo.outputs["Position"], nz.inputs["Vector"])
            mr = N("ShaderNodeMapRange")
            mr.inputs["From Min"].default_value = 0.48
            mr.inputs["From Max"].default_value = 0.72
            mr.inputs["To Max"].default_value = amount
            L(nz.outputs["Fac"], mr.inputs["Value"])
            col = mix(col, c, mr.outputs[0])
    if attr:
        at = N("ShaderNodeAttribute")
        at.attribute_name = attr[0]
        col = mix(col, attr[1], at.outputs["Fac"])
    if hasattr(col, "links"):
        L(col, bsdf.inputs["Base Color"])
    else:
        bsdf.inputs["Base Color"].default_value = (*col, 1.0)
    if bump > 0.0:
        nz = N("ShaderNodeTexNoise")
        nz.inputs["Scale"].default_value = bump_scale
        nz.inputs["Detail"].default_value = 3.0
        nz.inputs["Distortion"].default_value = 0.6
        L(geo.outputs["Position"], nz.inputs["Vector"])
        bp = N("ShaderNodeBump")
        bp.inputs["Distance"].default_value = bump
        L(nz.outputs["Fac"], bp.inputs["Height"])
        L(bp.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def unwrap(ob, strip_attr=None, strip=0.0):
    """Smart-project everything into [0,1] x [0,1-strip]; faces in `strip_attr` keep their preset UVs."""
    bpy.context.view_layer.objects.active = ob
    me = ob.data
    uv = me.uv_layers.get("UVMap") or me.uv_layers.new(name="UVMap")
    keep = set()
    if strip_attr and strip_attr in me.attributes:
        keep = {i for i, d in enumerate(me.attributes[strip_attr].data) if d.value > 0.5}
    bpy.ops.object.mode_set(mode="EDIT")
    bm = bmesh.from_edit_mesh(me)
    for f in bm.faces:
        f.select = f.index not in keep
    bmesh.update_edit_mesh(me)
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.006)
    bpy.ops.object.mode_set(mode="OBJECT")
    uv = me.uv_layers["UVMap"]
    for p in me.polygons:
        if p.index not in keep:
            for li in p.loop_indices:
                uv.data[li].uv.y *= (1.0 - strip)


def bake(ob, size, outdir, prefix):
    """Bakes albedo / normal / roughness / AO of all material slots into numpy arrays."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 24
    sc.render.bake.margin = 6
    if sc.world is None:
        sc.world = bpy.data.worlds.new("w")
    sc.world.light_settings.distance = 0.25
    out = {}
    for kind, bt in (("albedo", "DIFFUSE"), ("normal", "NORMAL"), ("rough", "ROUGHNESS"), ("ao", "AO")):
        img = bpy.data.images.new(prefix + kind, size, size, alpha=True)
        if kind != "albedo":
            img.colorspace_settings.name = "Non-Color"
        for slot in ob.material_slots:
            nt = slot.material.node_tree
            tn = nt.nodes.get("BAKE") or nt.nodes.new("ShaderNodeTexImage")
            tn.name = "BAKE"
            tn.image = img
            nt.nodes.active = tn
        bpy.ops.object.select_all(action="DESELECT")
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        kw = {"type": bt}
        if bt == "DIFFUSE":
            kw["pass_filter"] = {"COLOR"}
        bpy.ops.object.bake(**kw)
        a = np.empty(size * size * 4, np.float32)
        img.pixels.foreach_get(a)
        out[kind] = a.reshape(size, size, 4)
    return out


def save_png(path, arr, data=False):
    h, w = arr.shape[:2]
    img = bpy.data.images.new(os.path.basename(path), w, h, alpha=True)
    if data:
        img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(np.ascontiguousarray(arr, np.float32).ravel())
    img.filepath_raw = path
    img.file_format = "PNG"
    img.save()
    return img


def final_material(name, albedo, normal, orm):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]

    def tex(img):
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = img
        return t
    nt.links.new(tex(albedo).outputs["Color"], b.inputs["Base Color"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tex(normal).outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(tex(orm).outputs["Color"], sep.inputs["Color"])
    nt.links.new(sep.outputs["Green"], b.inputs["Roughness"])
    return m


def export(rig, mesh, path):
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    mesh.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                              export_animations=True, export_animation_mode="ACTIONS",
                              export_anim_slide_to_zero=True, export_skins=True,
                              export_image_format="AUTO")
    mesh.data.calc_loop_triangles()
    print("CHAR %s tris=%d bones=%d kb=%d" % (os.path.basename(path), len(mesh.data.loop_triangles),
                                             len(rig.data.bones), os.path.getsize(path) // 1024))


# ------------------------------------------------------------------------------------ whole-character steps
def load_character(targets, scale=1.13, stretch=None):
    """Base mesh + rig, feet on the floor, scaled and re-proportioned (bone lengthening, weighted)."""
    co, faces, groups = load_base(targets)
    bones, W = load_rig(co, groups)
    body = faces["body"]
    floor = min(co[i].z for i in groups["body"])
    co = [(c - Vector((0, 0, floor))) * scale for c in co]
    for b in bones.values():
        b["head"] = (b["head"] - Vector((0, 0, floor))) * scale
        b["tail"] = (b["tail"] - Vector((0, 0, floor))) * scale
    stretch = stretch or {}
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
        new_a = T[b["parent"]](a) if b["parent"] else a
        k = stretch.get(n.split("_")[0], 1.0)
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
    lift = Vector((0, 0, -min(new_co[i].z for i in groups["body"])))
    co = [c + lift for c in new_co]
    for b in bones.values():
        b["head"] += lift
        b["tail"] += lift
    return co, body, groups, bones, W, normals_of(co, body)


def mask_attr(ob, fn=lambda p: 0.0):
    a = ob.data.attributes.get("mk") or ob.data.attributes.new("mk", "FLOAT", "POINT")
    for v in ob.data.vertices:
        a.data[v.index].value = fn(v.co)


def rigid(name, verts, faces, bone, mat, smooth_=False):
    """A prop piece that follows one bone."""
    ob = new_object(name, verts, faces, [{bone: 1.0} for _ in verts])
    ob.data.materials.append(mat)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()
    for p in ob.data.polygons:
        p.use_smooth = smooth_
    mask_attr(ob)
    return ob


def rod(name, a, b, r, bone, mat, seg=8, r2=None):
    d = (b - a).normalized()
    u = d.orthogonal().normalized()
    v = d.cross(u)
    ring = lambda c, rr: [c + (u * math.cos(k / seg * math.tau) + v * math.sin(k / seg * math.tau)) * rr
                          for k in range(seg)]
    verts = ring(a, r) + ring(b, r if r2 is None else r2)
    fs = [[k, (k + 1) % seg, seg + (k + 1) % seg, seg + k] for k in range(seg)]
    fs += [list(range(seg)), list(range(seg, 2 * seg))]
    return rigid(name, verts, fs, bone, mat, False)


def finish(objs, bones, name, src, size=1024, ao_mix=0.65):
    """Join, unwrap, bake one atlas, swap in one material. Returns (rig, mesh)."""
    for ob in objs:
        if "mk" not in ob.data.attributes:
            mask_attr(ob)
        if not ob.data.uv_layers:
            ob.data.uv_layers.new(name="UVMap")
    mesh = join(objs, name)
    unwrap(mesh)
    os.makedirs(src, exist_ok=True)
    maps = bake(mesh, size, src, name + "_")
    ao = maps["ao"][..., 0]
    alb = maps["albedo"]
    alb[..., :3] *= (1.0 - ao_mix + ao_mix * ao)[..., None]
    alb[..., 3] = 1.0
    orm = np.ones((size, size, 4), np.float32)
    orm[..., 0], orm[..., 1], orm[..., 2] = ao, maps["rough"][..., 0], 0.0
    pre = name.lower()
    ia = save_png(os.path.join(src, pre + "_albedo.png"), alb)
    inr = save_png(os.path.join(src, pre + "_normal.png"), maps["normal"], True)
    io = save_png(os.path.join(src, pre + "_orm.png"), orm, True)
    mesh.data.materials.clear()
    mesh.data.materials.append(final_material(name.lower(), ia, inr, io))
    mesh.data.attributes.remove(mesh.data.attributes["mk"])
    rig = make_armature(bones)
    bind(mesh, rig)
    return rig, mesh


def relax_edges(ob, repeat=8):
    """Even out the jagged open edges left by cutting a shell along the body's face loops."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    for _ in range(repeat):
        new = {}
        for v in bm.verts:
            if v.is_boundary:
                nb = [e.other_vert(v).co for e in v.link_edges if e.is_boundary]
                if len(nb) == 2:
                    new[v] = v.co * 0.4 + (nb[0] + nb[1]) * 0.3
        for v, c in new.items():
            v.co = c
    bm.to_mesh(ob.data)
    bm.free()
