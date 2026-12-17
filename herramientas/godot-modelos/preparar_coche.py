# Prepara el monoplaza para Godot: zonas de material (carrocería, carbono, neumático, llanta) y simplificación
import bpy,sys
import numpy as np
src,out,ratio=sys.argv[-3],sys.argv[-2],float(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
o=[x for x in bpy.context.scene.objects if x.type=='MESH'][0]
me=o.data;n=len(me.vertices);a=np.zeros(n*3);me.vertices.foreach_get('co',a);V=a.reshape(-1,3)
def axle(x0,x1):
    q=(np.abs(V[:,1])>0.36)&(V[:,0]>x0)&(V[:,0]<x1)
    W=V[q];return (W[:,0].min()+W[:,0].max())/2,(W[:,2].min()+W[:,2].max())/2,(W[:,2].max()-W[:,2].min())/2
F=axle(-0.75,-0.4);R=axle(0.45,0.9);print('ejes',F,R)
names=['body','carbon','tyre','rim']
me.materials.clear()  # sin el material original: los índices 0-3 son las cuatro zonas
for nm in names:
    m=bpy.data.materials.new(nm);me.materials.append(m)
P=len(me.polygons);c=np.zeros(P*3);me.polygons.foreach_get('center',c);C=c.reshape(-1,3)
mi=np.zeros(P,dtype=np.int32)
mi[C[:,2]<-0.185]=1
for ax,ay_lo in [(F,0.255),(R,0.255)]:
    x,z,r=ax;d=np.hypot(C[:,0]-x,C[:,2]-z);w=(np.abs(C[:,1])>ay_lo)&(d<r*1.02)
    mi[w&(d>r*0.62)]=2;mi[w&(d<=r*0.62)&(np.abs(C[:,1])>ay_lo+0.03)]=3
me.polygons.foreach_set('material_index',mi);me.update()
print('caras por material',[int((mi==k).sum()) for k in range(4)])
md=o.modifiers.new('d','DECIMATE');md.ratio=ratio
bpy.context.view_layer.objects.active=o;bpy.ops.object.modifier_apply(modifier='d')
bpy.ops.object.shade_auto_smooth(angle=0.6) if hasattr(bpy.ops.object,'shade_auto_smooth') else None
print('tris finales',sum(len(p.vertices)-2 for p in o.data.polygons))
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',use_selection=False,export_apply=True)
