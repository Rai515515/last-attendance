"""Low-poly human figures (original work, CC0), built from primitives in Blender:
    blender -b --factory-startup -P tools/blender_figures.py
  figure_stand.glb   standing person (guard, Kavin's echo, the double, students in the courtyard)
  figure_sit.glb     seated person (students on benches, the silent class, roll-call silhouettes)
  guard.glb          night guard: khaki uniform, dark cap, torch belt
Materials are named so the game can recolour them: 'skin', 'cloth_top', 'cloth_bottom', 'hair', 'shoes'.
Feet at the origin, facing -Y in Blender (= +Z in Godot).
"""
import bpy, math, os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "models")


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, color, rough=0.8):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = color
    b.inputs["Roughness"].default_value = rough
    return m


def part(kind, name, size, loc, material, rot=(0, 0, 0), segs=10):
    if kind == "box":
        bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
        o = bpy.context.active_object
        o.scale = size
    elif kind == "cyl":
        bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=size[0], depth=size[1], location=loc, rotation=rot)
        o = bpy.context.active_object
    else:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=max(6, segs // 2), radius=size[0], location=loc, rotation=rot)
        o = bpy.context.active_object
        if len(size) == 3:
            o.scale = (1, size[1] / size[0], size[2] / size[0])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.name = name
    o.data.materials.append(material)
    bpy.ops.object.shade_smooth()
    return o


def person(seated=False, top=(0.85, 0.85, 0.82, 1), bottom=(0.15, 0.16, 0.2, 1), cap=False):
    skin = mat("skin", (0.45, 0.3, 0.22, 1))
    shirt = mat("cloth_top", top)
    pants = mat("cloth_bottom", bottom)
    hair = mat("hair", (0.03, 0.03, 0.03, 1), 0.6)
    shoes = mat("shoes", (0.05, 0.04, 0.04, 1), 0.5)
    hip = 0.45 if seated else 0.92
    # legs
    for s in (-1, 1):
        x = s * 0.1
        if seated:
            part("cyl", "thigh", (0.075, 0.44), (x, -0.2, hip), pants, rot=(math.radians(90), 0, 0))
            part("cyl", "shin", (0.065, 0.42), (x, -0.42, 0.23), pants)
            part("box", "foot", (0.1, 0.24, 0.07), (x, -0.48, 0.035), shoes)
        else:
            part("cyl", "leg", (0.075, 0.86), (x, 0, 0.5), pants)
            part("box", "foot", (0.1, 0.24, 0.07), (x, -0.06, 0.035), shoes)
    # torso, neck, head
    part("cyl", "pelvis", (0.17, 0.16), (0, 0, hip + 0.04), pants, segs=12)
    part("sph", "torso", (0.2, 0.13, 0.3), (0, 0, hip + 0.36), shirt, segs=12)
    part("cyl", "neck", (0.05, 0.1), (0, 0, hip + 0.67), skin, segs=8)
    part("sph", "head", (0.105, 0.12, 0.125), (0, -0.01, hip + 0.82), skin, segs=12)
    part("sph", "hairtop", (0.11, 0.125, 0.09), (0, 0.02, hip + 0.89), hair, segs=12)
    if cap:
        part("cyl", "cap", (0.12, 0.07), (0, 0, hip + 0.94), mat("capm", (0.12, 0.1, 0.08, 1)), segs=12)
        part("box", "peak", (0.2, 0.12, 0.02), (0, -0.12, hip + 0.91), mat("capm", (0.12, 0.1, 0.08, 1)))
        part("box", "belt", (0.36, 0.26, 0.05), (0, 0, hip + 0.1), mat("belt", (0.08, 0.06, 0.04, 1)))
    # arms hanging (seated: forearms forward on the desk)
    for s in (-1, 1):
        x = s * 0.25
        part("cyl", "upperarm", (0.055, 0.32), (x, 0, hip + 0.42), shirt, rot=(0, math.radians(s * 6), 0))
        if seated:
            part("cyl", "forearm", (0.048, 0.28), (x * 0.9, -0.15, hip + 0.26), skin, rot=(math.radians(80), 0, 0))
        else:
            part("cyl", "forearm", (0.048, 0.3), (x * 1.04, 0, hip + 0.12), skin)


def export(name):
    bpy.ops.object.select_all(action="SELECT")
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True)
    n = 0
    for o in bpy.context.scene.objects:
        if o.type == "MESH":
            o.data.calc_loop_triangles()
            n += len(o.data.loop_triangles)
    print(f"FIG {name}: {n} tris, {os.path.getsize(path) // 1024} KB")


def main():
    reset(); person(False); export("figure_stand")
    reset(); person(True); export("figure_sit")
    reset(); person(False, top=(0.55, 0.48, 0.32, 1), bottom=(0.45, 0.4, 0.27, 1), cap=True); export("guard")


main()
