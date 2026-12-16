"""Builds every 3D prop the game uses, as .glb files in assets/models/ (run with Blender 5.x, no GUI):

    blender -b --factory-startup -P tools/blender_props.py

1) Poly Haven (CC0) models from _downloads/ph/<id>/<id>_1k.gltf are cleaned up for phones:
   unwanted parts removed, decimated to a triangle budget, textures shrunk to 512 px.
2) India-specific props that no free library has are modelled here from scratch with ambientCG (CC0) photo
   textures from _downloads/acg: long wooden bench-desk, steel water cooler, fire-bucket stand, tube light,
   school bags, biometric machine, turnstile.
"""
import bpy, bmesh, glob, math, os, shutil, subprocess

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
PH = os.path.join(ROOT, "_downloads", "ph")
ACG = os.path.join(ROOT, "_downloads", "acg")
OUT = os.path.join(ROOT, "assets", "models")
TMP = os.path.join(ROOT, "_downloads", "tmp_tex")
os.makedirs(OUT, exist_ok=True)
os.makedirs(TMP, exist_ok=True)

# id: (keep-mesh filter or None, triangle budget, texture px)
PH_MODELS = {
    "ceiling_fan": (None, 1600, 512),
    "security_camera_02": (None, 900, 256),
    "wall_clock": (None, 1400, 512),
    "korean_fire_extinguisher_01": (None, 700, 256),
    "plastic_monobloc_chair_01": (None, 1400, 512),
    "painted_wooden_table": (None, 600, 512),
    "wooden_bookshelf_worn": (None, 1600, 512),
    "binder_notebook": (["binder_notebook_closed"], 900, 512),
    "clipboard": (None, 600, 256),
    "cardboard_box_01": (None, 300, 256),
    "drawer_cabinet": (None, 2200, 512),
    "rollershutter_door": (["rollershutter_door"], 1104, 512),
    "book_encyclopedia_set_01": (None, 3000, 256),
}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def tri_count():
    n = 0
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            o.data.calc_loop_triangles()
            n += len(o.data.loop_triangles)
    return n


def shrink_images(px):
    for img in bpy.data.images:
        if img.size[0] > px:
            img.scale(px, px)
            p = os.path.join(TMP, img.name.replace("/", "_"))
            if not p.lower().endswith((".jpg", ".png")):
                p += ".png"
            img.filepath_raw = p
            img.file_format = "PNG" if p.endswith(".png") else "JPEG"
            img.save()


def export(name):
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_image_format="JPEG",
                              export_jpeg_quality=82, export_apply=True, export_yup=True)
    print(f"PROP {name}: {tri_count()} tris, {os.path.getsize(path) // 1024} KB")


def process_ph(mid, keep, budget, px):
    reset()
    # work on a copy whose texture files are already shrunk (the glTF exporter re-reads image files from disk)
    work = os.path.join(TMP, "ph_" + mid)
    shutil.rmtree(work, ignore_errors=True)
    shutil.copytree(os.path.join(PH, mid), work)
    for img in glob.glob(os.path.join(work, "textures", "*")):
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", img, "-vf", f"scale={px}:{px}", "-q:v", "4",
                        img + ".s.jpg"], check=True)
        os.replace(img + ".s.jpg", img)
    bpy.ops.import_scene.gltf(filepath=os.path.join(work, f"{mid}_1k.gltf"))
    # phones: keep only the colour photo; drop normal / roughness-metal-AO / spec / emissive maps
    for mat in bpy.data.materials:
        if not mat.use_nodes:
            continue
        nt = mat.node_tree
        bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is None:
            continue
        for inp in ("Normal", "Roughness", "Metallic", "Specular IOR Level", "Emission Color", "Coat Normal"):
            if inp in bsdf.inputs:
                for l in list(bsdf.inputs[inp].links):
                    nt.links.remove(l)
        bsdf.inputs["Roughness"].default_value = 0.65
        bsdf.inputs["Metallic"].default_value = 0.0
        if "Emission Strength" in bsdf.inputs:
            bsdf.inputs["Emission Strength"].default_value = 0.0
    if keep:
        for o in list(bpy.context.scene.objects):
            if o.type == "MESH" and o.name not in keep:
                bpy.data.objects.remove(o, do_unlink=True)
    total = tri_count()
    if total > budget:
        ratio = budget / total
        for o in bpy.context.scene.objects:
            if o.type == "MESH":
                m = o.modifiers.new("dec", "DECIMATE")
                m.ratio = max(ratio, 0.02)
                bpy.context.view_layer.objects.active = o
                bpy.ops.object.modifier_apply(modifier="dec")
    export(mid)


# ------------------------------------------------------------------ own models

def tex_material(name, acg_id, px=512, tint=(1, 1, 1, 1), rough=0.7, metal=0.0, scale=1.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if acg_id:
        img = bpy.data.images.load(os.path.join(ACG, acg_id, f"{acg_id}_1K-JPG_Color.jpg"))
        img.scale(px, px)
        p = os.path.join(TMP, f"{name}.jpg")
        img.filepath_raw = p
        img.file_format = "JPEG"
        img.save()
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = img
        if tint != (1, 1, 1, 1):
            mix = nt.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs["Factor"].default_value = 1.0
            nt.links.new(tex.outputs["Color"], mix.inputs[6])
            mix.inputs[7].default_value = tint
            nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
        else:
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        bsdf.inputs["Base Color"].default_value = tint
    return mat


def flat_material(name, color, rough=0.6, metal=0.0, emit=None):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit:
        bsdf.inputs["Emission Color"].default_value = emit
        bsdf.inputs["Emission Strength"].default_value = 3.0
    return mat


def box(name, size, loc, mat, rot=(0, 0, 0), bevel=0.0):
    """Blender is Z-up; size/loc are (x, y, z) in Blender axes. Exported as Y-up."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel > 0:
        m = o.modifiers.new("bev", "BEVEL")
        m.width = bevel
        m.segments = 1
        bpy.ops.object.modifier_apply(modifier="bev")
    o.data.materials.append(mat)
    uv_cube(o)
    return o


def cyl(name, r, depth, loc, mat, rot=(0, 0, 0), verts=12, r2=None):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=depth, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.data.materials.append(mat)
    uv_cube(o)
    return o


def uv_cube(o):
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=1.0)
    bpy.ops.object.mode_set(mode="OBJECT")


def join_all(name):
    bpy.ops.object.select_all(action="SELECT")
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = name
    return o


def bench_desk():
    """Long Indian college bench-desk for 3 students: sloped desk + book shelf + attached bench, iron frame.
    Origin = floor centre under the desk; students face -Y (Blender) = -Z (Godot) ... sits on +Y side."""
    reset()
    wood = tex_material("bench_wood", "Wood066", 512, rough=0.55)
    iron = flat_material("bench_iron", (0.08, 0.1, 0.09, 1), rough=0.5, metal=0.6)
    L = 1.8
    # sloped desk top (front edge lower, toward the student)
    box("top", (L, 0.46, 0.035), (0, 0.0, 0.76), wood, rot=(math.radians(-8), 0, 0), bevel=0.006)
    box("lip", (L, 0.08, 0.035), (0, -0.26, 0.795), wood)
    box("front", (L, 0.022, 0.42), (0, -0.22, 0.52), wood)            # panel facing the row in front
    box("shelf", (L - 0.04, 0.34, 0.02), (0, -0.04, 0.56), wood)
    # bench seat + back rail of the bench (students sit on +Y side)
    box("seat", (L, 0.3, 0.04), (0, 0.52, 0.45), wood, bevel=0.006)
    # iron frame: two side frames
    for sx in (-L / 2 + 0.05, L / 2 - 0.05):
        box("legf", (0.035, 0.035, 0.76), (sx, -0.2, 0.38), iron)
        box("legb", (0.035, 0.035, 0.45), (sx, 0.62, 0.225), iron)
        box("legm", (0.035, 0.035, 0.45), (sx, 0.42, 0.225), iron)
        box("runner", (0.03, 0.86, 0.03), (sx, 0.21, 0.06), iron)
        box("arm", (0.03, 0.62, 0.03), (sx, 0.21, 0.43), iron)
    box("midleg", (0.035, 0.035, 0.45), (0, 0.52, 0.225), iron)
    join_all("bench_desk")
    export("bench_desk")


def water_cooler():
    """Stainless-steel drinking water cooler with three push taps and a drip tray (Indian institution style)."""
    reset()
    steel = tex_material("cooler_steel", "Metal009", 512, tint=(1.0, 1.0, 1.05, 1), rough=0.4, metal=0.25)
    dark = flat_material("cooler_dark", (0.05, 0.05, 0.05, 1), rough=0.6)
    box("body", (0.75, 0.55, 1.25), (0, 0, 0.625), steel, bevel=0.01)
    box("top", (0.78, 0.58, 0.04), (0, 0, 1.27), steel)
    box("recess", (0.62, 0.06, 0.32), (0, -0.25, 0.86), dark)
    box("tray", (0.66, 0.16, 0.04), (0, -0.33, 0.70), steel)
    for i, x in enumerate((-0.2, 0.0, 0.2)):
        cyl(f"tap{i}", 0.022, 0.1, (x, -0.31, 0.99), steel, rot=(math.radians(90), 0, 0), verts=10)
        cyl(f"spout{i}", 0.012, 0.06, (x, -0.36, 0.96), steel, verts=8)
        box(f"knob{i}", (0.05, 0.03, 0.03), (x, -0.36, 1.01), dark)
    box("plate", (0.3, 0.005, 0.08), (0, -0.276, 1.12), flat_material("cooler_plate", (0.1, 0.25, 0.55, 1)))
    join_all("water_cooler")
    export("water_cooler")


def fire_buckets():
    """Red wall stand with four sand buckets marked FIRE."""
    reset()
    red = flat_material("fire_red", (0.62, 0.04, 0.03, 1), rough=0.45, metal=0.3)
    white = flat_material("fire_white", (0.95, 0.95, 0.92, 1), rough=0.5)
    sand = tex_material("fire_sand", "Concrete034", 256, tint=(0.85, 0.72, 0.5, 1), rough=0.95)
    box("rail", (1.3, 0.05, 0.05), (0, 0.02, 1.15), red)
    box("rail2", (1.3, 0.05, 0.05), (0, 0.02, 0.55), red)
    box("post1", (0.05, 0.05, 1.2), (-0.62, 0.02, 0.6), red)
    box("post2", (0.05, 0.05, 1.2), (0.62, 0.02, 0.6), red)
    box("roof", (1.36, 0.36, 0.03), (0, -0.14, 1.38), red)
    for i, x in enumerate((-0.45, -0.15, 0.15, 0.45)):
        cyl(f"bucket{i}", 0.13, 0.28, (x, -0.16, 1.0), red, verts=14, r2=0.1)
        cyl(f"sand{i}", 0.125, 0.01, (x, -0.16, 1.13), sand, verts=14)
        bpy.ops.object.text_add(location=(x, -0.29, 0.99), rotation=(math.radians(90), 0, 0))
        t = bpy.context.active_object
        t.data.body = "FIRE"
        t.data.size = 0.07
        t.data.align_x = "CENTER"
        t.data.extrude = 0.002
        bpy.ops.object.convert(target="MESH")
        t.data.materials.append(white)
    join_all("fire_buckets")
    export("fire_buckets")


def tube_light():
    """Plain batten tube light (1.2 m). Origin = ceiling mount point; tube hangs below. The tube itself is a
    separate material named 'tube_glow' so the game can make it glow / switch it off."""
    reset()
    batten = flat_material("batten", (0.9, 0.9, 0.88, 1), rough=0.4, metal=0.2)
    glow = flat_material("tube_glow", (1, 1, 0.96, 1), rough=0.2, emit=(1, 1, 0.95, 1))
    box("batten", (1.24, 0.07, 0.045), (0, 0, -0.03), batten)
    box("cap1", (0.03, 0.06, 0.06), (-0.61, 0, -0.07), batten)
    box("cap2", (0.03, 0.06, 0.06), (0.61, 0, -0.07), batten)
    cyl("tube", 0.016, 1.18, (0, 0, -0.08), glow, rot=(0, math.radians(90), 0), verts=8)
    bpy.ops.object.select_all(action="DESELECT")
    export("tube_light")


def school_bag(name, color):
    reset()
    cloth = tex_material(name + "_cloth", "Cork002", 256, tint=color, rough=0.9)
    dark = flat_material(name + "_strap", (0.05, 0.05, 0.06, 1), rough=0.8)
    body = box("body", (0.32, 0.16, 0.42), (0, 0, 0.21), cloth, bevel=0.05)
    box("pocket", (0.26, 0.07, 0.18), (0, -0.1, 0.14), cloth, bevel=0.03)
    box("strap1", (0.04, 0.03, 0.4), (-0.09, 0.1, 0.2), dark)
    box("strap2", (0.04, 0.03, 0.4), (0.09, 0.1, 0.2), dark)
    box("handle", (0.1, 0.02, 0.03), (0, 0, 0.44), dark)
    join_all(name)
    export(name)


def biometric():
    """Wall-mounted biometric attendance terminal (screen + fingerprint pad). Origin at the wall plate centre."""
    reset()
    shell = flat_material("bio_shell", (0.12, 0.12, 0.13, 1), rough=0.4)
    screen = flat_material("bio_screen", (0.02, 0.05, 0.08, 1), rough=0.15)
    pad = flat_material("bio_pad", (0.25, 0.55, 0.9, 1), rough=0.2, emit=(0.15, 0.4, 0.8, 1))
    box("body", (0.2, 0.05, 0.28), (0, -0.025, 0), shell, bevel=0.012)
    box("screen", (0.15, 0.004, 0.1), (0, -0.052, 0.06), screen)
    box("pad", (0.05, 0.006, 0.06), (0, -0.052, -0.07), pad)
    join_all("biometric")
    export("biometric")


def turnstile():
    """Waist-high steel tripod turnstile. Origin = floor centre; passage runs along Blender Y."""
    reset()
    steel = tex_material("turn_steel", "Metal009", 256, rough=0.35, metal=0.25)
    dark = flat_material("turn_top", (0.1, 0.1, 0.1, 1), rough=0.4)
    box("cabinet", (0.28, 0.7, 0.95), (0, 0, 0.475), steel, bevel=0.02)
    box("lid", (0.3, 0.72, 0.03), (0, 0, 0.965), dark)
    join_all("turnstile")
    export("turnstile")


def turnstile_arms():
    reset()
    steel = tex_material("arm_steel", "Metal009", 256, rough=0.35, metal=0.25)
    cyl("hub", 0.06, 0.08, (0, 0, 0), steel, rot=(0, math.radians(90), 0), verts=12)
    for k in range(3):
        a = math.radians(120 * k)
        cyl(f"arm{k}", 0.018, 0.5, (0.04, 0.25 * math.cos(a), 0.25 * math.sin(a)), steel,
            rot=(a - math.radians(90), 0, 0), verts=8)
    join_all("turnstile_arms")
    export("turnstile_arms")


def main():
    for mid, (keep, budget, px) in PH_MODELS.items():
        if os.path.exists(os.path.join(PH, mid, f"{mid}_1k.gltf")):
            process_ph(mid, keep, budget, px)
    bench_desk()
    water_cooler()
    fire_buckets()
    tube_light()
    school_bag("bag_red", (0.75, 0.08, 0.06, 1))
    school_bag("bag_navy", (0.12, 0.16, 0.35, 1))
    biometric()
    turnstile()
    turnstile_arms()


main()
