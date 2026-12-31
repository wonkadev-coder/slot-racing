# Uso: python -I simplificar.py entrada.glb salida.glb TRIANGULOS TAMAÑO_TEXTURA
# importa un glb de Meshy, lo simplifica a N triángulos (conservando UV) y reduce las texturas a T px
import bpy,sys
src,out,target,tex=sys.argv[-4],sys.argv[-3],int(sys.argv[-2]),int(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
o=[x for x in bpy.context.scene.objects if x.type=='MESH'][0]
tris=sum(len(p.vertices)-2 for p in o.data.polygons)
bpy.context.view_layer.objects.active=o;o.select_set(True)
# fusiona vértices duplicados (los modelos IA vienen con costuras abiertas) antes de simplificar
md=o.modifiers.new('d','DECIMATE');md.ratio=min(1.0,target/tris);md.use_collapse_triangulate=True
bpy.ops.object.modifier_apply(modifier='d')
for im in bpy.data.images:
    if im.size[0]>tex: im.scale(tex,tex)
print('RES',src.split('/')[-1],tris,'->',sum(len(p.vertices)-2 for p in o.data.polygons))
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_image_format='JPEG',export_jpeg_quality=88)
