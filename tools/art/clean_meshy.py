# blender -b --python tools/art/clean_meshy.py -- <name> <height_m>
# Raw Meshy GLB -> <=12k tris, one material (1024 albedo + normal), feet at origin.
# Writes art_source/cleaned/<name>.glb and four turntable renders in docs/art/turntable/.
import bpy, sys, os, math, resource
from mathutils import Vector

name, height = sys.argv[sys.argv.index('--') + 1:][:2]
height = float(height)
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=f'{ROOT}/art_source/downloads/meshy/{name}.glb')
scene = bpy.context.scene
meshes = [o for o in scene.objects if o.type == 'MESH']
bpy.ops.object.select_all(action='DESELECT')
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
bpy.ops.object.join()
ob = bpy.context.view_layer.objects.active
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.remove_doubles(threshold=1e-5)
bpy.ops.mesh.normals_make_consistent(inside=False)
bpy.ops.object.mode_set(mode='OBJECT')

def tris():
    ob.data.calc_loop_triangles()
    return len(ob.data.loop_triangles)

before = tris()
if before > 11800:
    mod = ob.modifiers.new('dec', 'DECIMATE')
    mod.ratio = 11800 / before
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)

pts = [v.co for v in ob.data.vertices]
lo = Vector([min(p[i] for p in pts) for i in range(3)])
hi = Vector([max(p[i] for p in pts) for i in range(3)])
s = height / (hi.z - lo.z)
for v in ob.data.vertices:
    v.co = (v.co - Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))) * s

# per-model fixes (coordinates after scaling)
import bmesh
STRAY = {
    'rollcaller': lambda c: c.x < -0.74 and c.z < 1.45,           # lump made from a neighbouring view in the input
    'monitor': lambda c: abs(c.x) > 0.40 and c.y < -0.11,         # needle-like chalk sticking out of the hand
}
if name in STRAY:
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if STRAY[name](v.co)], context='VERTS')
    bm.to_mesh(ob.data)
    bm.free()
    xs = [v.co.x for v in ob.data.vertices]
    mid = (min(xs) + max(xs)) / 2
    for v in ob.data.vertices:
        v.co.x -= mid

# keep only albedo and normal
mat = ob.data.materials[0]
ob.data.materials.clear()
ob.data.materials.append(mat)
mat.name = f'mat_{name}'
nodes, links = mat.node_tree.nodes, mat.node_tree.links
bsdf = next(n for n in nodes if n.type == 'BSDF_PRINCIPLED')
for socket in ('Metallic', 'Roughness', 'Emission Color'):
    for link in list(bsdf.inputs[socket].links):
        links.remove(link)
bsdf.inputs['Metallic'].default_value = 0.0
bsdf.inputs['Roughness'].default_value = 0.85
bsdf.inputs['Emission Strength'].default_value = 0.0

def source(socket):
    stack = [l.from_node for l in bsdf.inputs[socket].links]
    while stack:
        n = stack.pop()
        if n.type == 'TEX_IMAGE':
            return n.image
        stack += [l.from_node for i in n.inputs for l in i.links]

kept = [i for i in (source('Base Color'), source('Normal')) if i]
for n in list(nodes):
    if n.type == 'TEX_IMAGE' and n.image not in kept:
        nodes.remove(n)
for img in kept:
    img.scale(1024, 1024)
    img.pack()

os.makedirs(f'{ROOT}/art_source/cleaned', exist_ok=True)
bpy.ops.export_scene.gltf(filepath=f'{ROOT}/art_source/cleaned/{name}.glb', export_format='GLB',
                          use_selection=True, export_image_format='JPEG', export_jpeg_quality=90)

# turntable
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 16
scene.render.resolution_x, scene.render.resolution_y = 540, 540
scene.world = bpy.data.worlds.new('w')
scene.world.use_nodes = True
bg = scene.world.node_tree.nodes['Background']
bg.inputs[0].default_value = (0.18, 0.18, 0.19, 1)
bg.inputs[1].default_value = 1.0
sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN'))
sun.data.energy = 3.5
scene.collection.objects.link(sun)
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam'))
cam.data.type = 'ORTHO'
cam.data.ortho_scale = max(height, max(ob.dimensions.x, ob.dimensions.y)) * 1.08
scene.collection.objects.link(cam)
scene.camera = cam
os.makedirs(f'{ROOT}/docs/art/turntable', exist_ok=True)
for i, yaw in enumerate((0, 90, 180, 270)):
    a = math.radians(yaw)
    cam.location = (5 * math.sin(a), -5 * math.cos(a), height / 2)
    cam.rotation_euler = (math.radians(90), 0, a)
    sun.rotation_euler = (math.radians(50), 0, a + math.radians(30))
    scene.render.filepath = f'{ROOT}/docs/art/turntable/{name}_{i}.png'
    bpy.ops.render.render(write_still=True)

peak = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss // 1024
print(f'RESULT {name} tris {before}->{tris()} textures {len(kept)} peak_ram {peak}MB')
