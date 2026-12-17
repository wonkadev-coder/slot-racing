# Separa las cuatro ruedas de un coche ya simplificado (con sus texturas originales) para que giren en Godot.
# Uso: python -I separar_ruedas.py entrada.glb salida.glb '[[x,z,r,y0,y1],[x,z,r,y0,y1]]'
#   eje delantero y trasero en coordenadas de Blender (morro hacia -X): centro x/z, radio, |y| interior y exterior
import bpy,sys,json,bmesh
import numpy as np
from mathutils import Matrix,Vector
src,out,E=sys.argv[-3],sys.argv[-2],json.loads(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
o=[x for x in bpy.context.scene.objects if x.type=='MESH'][0]
bpy.context.view_layer.objects.active=o;o.select_set(True)
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
o.name='carroceria'
me=o.data;P=len(me.polygons);c=np.zeros(P*3);me.polygons.foreach_get('center',c);C=c.reshape(-1,3)
names=['rueda_di','rueda_dd','rueda_ti','rueda_td']
groups=[]
for k in range(4):
    x,z,r,y0,y1=E[k//2];d=np.hypot(C[:,0]-x,C[:,2]-z);ay=np.abs(C[:,1])
    side=(C[:,1]<0) if k%2==0 else (C[:,1]>0)
    groups.append((d<r*1.03)&(ay>y0)&(ay<y1+0.01)&side)
def keep_faces(ob,mask):
    bm=bmesh.new();bm.from_mesh(ob.data);bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if not mask[f.index]],context='FACES')
    bm.to_mesh(ob.data);bm.free();ob.data.update()
for k in range(4):
    nw=o.copy();nw.data=o.data.copy();nw.name=names[k];bpy.context.scene.collection.objects.link(nw)
    keep_faces(nw,groups[k])
    x,z,r,y0,y1=E[k//2];cy=(y0+y1)/2*(-1 if k%2==0 else 1)
    cen=Vector((x,cy,z));nw.data.transform(Matrix.Translation(-cen));nw.location=cen
    # las ruedas llevan su propio material (sin la pintura del equipo)
    m=nw.data.materials[0].copy();m.name='rueda';nw.data.materials[0]=m
    print('rueda',names[k],'caras',int(groups[k].sum()),'buje',tuple(round(v,3) for v in cen))
keep_faces(o,~(groups[0]|groups[1]|groups[2]|groups[3]))
o.data.materials[0].name='carroceria'
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',export_image_format='JPEG',export_jpeg_quality=88)
