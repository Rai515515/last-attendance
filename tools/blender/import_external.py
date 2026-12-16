"""Import curated CC0 Poly Haven blends, optimise, and export game GLBs.

Run:  blender -b --factory-startup --python tools/blender/import_external.py
Sources stay editable under assets/source/external/<category>/<id>/; the exported
GLBs land flat in assets/models/ exactly like the authored props.
"""
import bpy
import os
import json
import math

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
EXT = os.path.join(ROOT, "assets", "source", "external")
OUT = os.path.join(ROOT, "assets", "models")

# name, source blend, objects to keep (empty = every mesh), target tris, texture px, alpha
SPECS = [
    ("clock_telephone", "props/vintage_telephone_wall_clock/vintage_telephone_wall_clock.blend",
     [], 6000, 512, False),
    ("shelf_steel", "furniture/steel_frame_shelves_01/steel_frame_shelves_01.blend",
     [], 4500, 512, False),
    ("pipes_records", "architecture/modular_industrial_pipes_01/modular_industrial_pipes_01.blend",
     ["modular_industrial_pipes_01_pipe02", "modular_industrial_pipes_01_pipe04",
      "modular_industrial_pipes_01_pipe06", "modular_industrial_pipes_01_pipe08"], 5000, 512, False),
    ("bench_painted", "furniture/painted_wooden_bench/painted_wooden_bench.blend",
     [], 1200, 512, False),
    ("grass_clump", "vegetation/grass_medium_01/grass_medium_01.blend",
     ["grass_medium_01_large_a_LOD2"], 1100, 256, True),
    ("grass_tuft", "vegetation/grass_medium_01/grass_medium_01.blend",
     ["grass_medium_01_mid_a_LOD2"], 700, 256, True),
    ("nettle_clump", "vegetation/nettle_plant/nettle_plant.blend",
     ["nettle_plant_medium_a_LOD2"], 900, 256, True),
]


def tri_count(obj):
    me = obj.data
    me.calc_loop_triangles()
    return len(me.loop_triangles)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def export(spec):
    name, rel, keep, target, tex_px, alpha = spec
    reset()
    bpy.ops.wm.open_mainfile(filepath=os.path.join(EXT, rel))
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    if keep:
        meshes = [o for o in meshes if o.name in keep]
        for o in meshes:                    # some packs hide LOD variants in excluded collections
            if o.name not in bpy.context.view_layer.objects:
                bpy.context.scene.collection.objects.link(o)
            o.hide_set(False)
            o.hide_viewport = False
    if not meshes:
        raise RuntimeError("no meshes for " + name)
    # join into one object so the runtime is one node with one or two material slots
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

    tris = tri_count(obj)
    if tris > target:
        ratio = target / float(tris)
        mod = obj.modifiers.new("Optimise", "DECIMATE")
        mod.ratio = max(0.05, ratio)
        mod.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=mod.name)
        tris = tri_count(obj)

    # Re-pivot: the base of the bbox at the origin, centred in plan, node transform identity.
    # Without this the exported node kept the Blender object location and every instance of a
    # batched model was silently offset by it (grass lands off the kerb).
    import mathutils
    bb = [obj.matrix_world @ mathutils.Vector(c) for c in obj.bound_box]
    cx = (min(v.x for v in bb) + max(v.x for v in bb)) / 2.0
    cy = (min(v.y for v in bb) + max(v.y for v in bb)) / 2.0
    zmin = min(v.z for v in bb)
    obj.location -= mathutils.Vector((cx, cy, zmin))
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # one material per surface is fine; make foliage cut out instead of blending
    for slot in obj.material_slots:
        mat = slot.material
        if mat is None:
            continue
        if alpha:
            # A cut-out needs albedo + alpha only: the normal/roughness maps are invisible at
            # night and add ~2 MB per clump to the web build.
            nt = mat.node_tree
            if nt is not None:
                bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
                if bsdf is not None:
                    for socket in ("Normal", "Roughness"):
                        inp = bsdf.inputs.get(socket)
                        if inp is not None:
                            for link in list(inp.links):
                                nt.links.remove(link)
                    if bsdf.inputs.get("Roughness") is not None:
                        bsdf.inputs["Roughness"].default_value = 0.9
            try:
                mat.surface_render_method = "DITHERED"      # Blender 4.2+: closest to alpha clip
            except Exception:
                pass
            mat.use_backface_culling = False
        else:
            mat.blend_method = "OPAQUE"
            mat.use_backface_culling = True

    for img in bpy.data.images:
        if img.size[0] > tex_px:
            img.scale(tex_px, tex_px)

    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    out = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(
        filepath=out, export_format="GLB", use_selection=True,
        export_apply=True, export_yup=True, export_animations=False,
        export_materials="EXPORT", export_cameras=False, export_lights=False,
        export_image_format="AUTO" if alpha else "JPEG",
    )
    zb = [obj.matrix_world @ v.co for v in obj.data.vertices]
    minz = min(v.z for v in zb)
    return dict(name=name, tris=tris, size=os.path.getsize(out), minz=round(minz, 3),
                materials=[s.material.name if s.material else "" for s in obj.material_slots])


def main():
    report = []
    for spec in SPECS:
        try:
            report.append(export(spec))
            print("EXPORTED", report[-1])
        except Exception as exc:  # keep going; the report shows what failed
            print("FAILED", spec[0], repr(exc))
    print("EXTERNAL_EXPORT_JSON " + json.dumps(report))


main()
