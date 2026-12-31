# Niveles de detalle lejanos de un coche con Blender. Uso: python -I lod_blender.py entrada.glb salida.glb caras_carroceria caras_rueda
import bpy,sys
src,out,a,b=sys.argv[-4:]
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.gltf(filepath=src)
for o in [x for x in bpy.context.scene.objects if x.type=='MESH']:
    want=int(b if 'rueda' in o.name else a);bpy.context.view_layer.objects.active=o
    m=o.modifiers.new('w','WELD');m.merge_threshold=0.0008;bpy.ops.object.modifier_apply(modifier='w')
    m=o.modifiers.new('d','DECIMATE');m.ratio=min(1,want/len(o.data.polygons));m.use_collapse_triangulate=True;bpy.ops.object.modifier_apply(modifier='d')
    for p in o.data.polygons:p.use_smooth=True
    if o.data.has_custom_normals:
        with bpy.context.temp_override(object=o):bpy.ops.mesh.customdata_custom_splitnormals_clear()
    print('LOD',o.name,len(o.data.polygons))
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_image_format='NONE')
