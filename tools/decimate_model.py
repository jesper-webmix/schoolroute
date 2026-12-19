# Gebruik: blender -b -P tools/decimate_model.py -- <in.gltf> <out.glb> <doel_driehoeken>
import bpy, sys
src, dst, target = sys.argv[sys.argv.index("--") + 1:][:3]
target = int(target)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
total = sum(len(o.data.polygons) for o in meshes)
print("DECIMATE before tris~", total)
ratio = min(1.0, target / max(total, 1))
for o in meshes:
    bpy.context.view_layer.objects.active = o
    m = o.modifiers.new("dec", "DECIMATE")
    m.ratio = max(ratio, 0.0005)
    bpy.ops.object.modifier_apply(modifier=m.name)
print("DECIMATE after tris~", sum(len(o.data.polygons) for o in meshes))
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=80)
