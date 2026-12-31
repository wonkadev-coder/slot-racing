# Prepara el monoplaza para Godot: zonas de material (carrocería, carbono, neumático, llanta), las cuatro ruedas
# separadas (rueda_di, rueda_dd, rueda_ti, rueda_td, con el origen en el buje para que giren) y simplificación
import bpy,sys
import numpy as np
src,out,ratio=sys.argv[-3],sys.argv[-2],float(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
o=[x for x in bpy.context.scene.objects if x.type=='MESH'][0]
o.name='carroceria'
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
# ruedas aparte: caras de neumático y llanta de cada eje y lado
from mathutils import Matrix,Vector
import bmesh
names_w=['rueda_di','rueda_dd','rueda_ti','rueda_td']
groups=[]
for k in range(4):
    x,z,r=[F,F,R,R][k];d=np.hypot(C[:,0]-x,C[:,2]-z)
    groups.append((np.abs(C[:,1])>0.255)&(d<r*1.02)&((C[:,1]<0) if k%2==0 else (C[:,1]>0)))
def keep_faces(ob,mask):
    bm=bmesh.new();bm.from_mesh(ob.data);bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if not mask[f.index]],context='FACES')
    bm.to_mesh(ob.data);bm.free();ob.data.update()
objs=[o]
for k in range(4):
    nw=o.copy();nw.data=o.data.copy();nw.name=names_w[k];bpy.context.scene.collection.objects.link(nw)
    keep_faces(nw,groups[k]);nw['eje']=[F,F,R,R][k][:2]
    objs.append(nw)
keep_faces(o,~(groups[0]|groups[1]|groups[2]|groups[3]))
for q in objs:
    md=q.modifiers.new('d','DECIMATE');md.ratio=ratio
    bpy.ops.object.select_all(action='DESELECT');q.select_set(True);bpy.context.view_layer.objects.active=q;bpy.ops.object.modifier_apply(modifier='d')
    bpy.ops.object.shade_auto_smooth(angle=0.6) if hasattr(bpy.ops.object,'shade_auto_smooth') else None
# el buje de cada rueda: centro del eje en largo y alto, y mitad del ancho del neumático (ya simplificado)
for q in objs[1:]:
    x,z=q['eje'];vv=np.zeros(len(q.data.vertices)*3);q.data.vertices.foreach_get('co',vv);VV=vv.reshape(-1,3)
    L=q.location.copy();T=np.abs(VV[:,1]+L.y);cy=(T.min()+T.max())/2*(-1 if q.name.endswith('i') else 1)
    c=Vector((x,cy,z));q.data.transform(Matrix.Translation(L-c));q.location=c;del q['eje']
    print('rueda',q.name,'buje',tuple(round(v,3) for v in c))
print('tris finales',sum(len(p.vertices)-2 for q in objs for p in q.data.polygons))
bpy.ops.export_scene.gltf(filepath=out,export_format='GLB',use_selection=False,export_apply=True)
