"""Studio views of a character .blend: blender -b file.blend -P tools/art/preview.py -- out_prefix [action frame]"""
import math, sys
import bpy
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
sc = bpy.context.scene
rig = bpy.data.objects["Rig"]
if len(a) > 2:
    act = bpy.data.actions[a[1]]
    rig.animation_data.action = act
    rig.animation_data.action_slot = act.slots[0]
    sc.frame_set(int(a[2]))
sc.render.engine = "CYCLES"
sc.cycles.samples = 16
sc.render.resolution_x, sc.render.resolution_y = 420, 700
sc.view_settings.view_transform = "Standard"
w = bpy.data.worlds.new("p")
sc.world = w
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.12, 0.13, 0.15, 1)
for rot, e in (((0.9, 0, 0.7), 3.0), ((1.2, 0, -2.4), 2.0)):
    l = bpy.data.lights.new("s", "SUN")
    l.energy = e
    o = bpy.data.objects.new("s", l)
    o.rotation_euler = rot
    sc.collection.objects.link(o)
cam = bpy.data.cameras.new("c")
cam.lens = 70
c = bpy.data.objects.new("c", cam)
sc.collection.objects.link(c)
sc.camera = c
for i, (yaw, dist, z, tz) in enumerate(((0, 4.3, 1.1, 1.0), (40, 4.3, 1.1, 1.0), (90, 4.3, 1.1, 1.0), (15, 1.7, 1.65, 1.6))):
    y = math.radians(yaw + (float(a[3]) if len(a) > 3 else 0))
    c.location = (math.sin(y) * dist, -math.cos(y) * dist, z)
    c.rotation_euler = (Vector((0, 0, tz)) - c.location).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = "%s%d.png" % (a[0], i)
    bpy.ops.render.render(write_still=True)
