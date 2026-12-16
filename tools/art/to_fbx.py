# blender -b --python tools/art/to_fbx.py -- name...   (cleaned GLB -> FBX with textures, for Mixamo)
import bpy, sys, os
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
os.makedirs(f'{ROOT}/art_source/mixamo/upload', exist_ok=True)
for name in sys.argv[sys.argv.index('--') + 1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f'{ROOT}/art_source/cleaned/{name}.glb')
    bpy.ops.export_scene.fbx(filepath=f'{ROOT}/art_source/mixamo/upload/{name}.fbx', path_mode='COPY',
                             embed_textures=True, object_types={'MESH'})
    print('RESULT', name)
